package sail.system.service;

import cn.hutool.core.codec.Base32;
import cn.hutool.core.util.StrUtil;
import cn.dev33.satoken.stp.StpUtil;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.data.redis.core.script.DefaultRedisScript;
import sail.common.core.BusinessException;
import sail.framework.security.SecretCipher;
import java.nio.ByteBuffer;
import java.nio.charset.StandardCharsets;
import java.net.URLEncoder;
import java.security.*;
import java.time.Duration;
import java.util.*;
import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;

/** TOTP 绑定、验证与解绑，数据库原子更新时间步，多个实例不能重放同一码。 */
@Service
@RequiredArgsConstructor
public class TotpService {
    private final JdbcTemplate jdbc;
    private final StringRedisTemplate redis;
    private final SecretCipher cipher;
    private final UserCredentialService credentials;
    @org.springframework.beans.factory.annotation.Value("${sail.redis.namespace:sail}")
    private String namespace;

    /** 仅返回绑定状态，不向客户端返回已有密钥。 */
    public boolean enabled(long userId) {
        return Boolean.TRUE.equals(jdbc.queryForObject("SELECT COUNT(*) > 0 FROM sys_user_totp WHERE user_id=?", Boolean.class, userId));
    }

    /** 首次密码登录时生成限时、一次性兑换的 TOTP 绑定挑战，不创建登录会话。 */
    public Map<String, Object> beginLoginEnrollment(long userId) {
        if (enabled(userId)) throw new BusinessException(409, "验证器已绑定，请重新登录");
        limit(userId);
        String username = jdbc.queryForObject("SELECT username FROM sys_user WHERE id=? AND deleted=0", String.class, userId);
        byte[] secretBytes = new byte[20];
        byte[] challengeBytes = new byte[32];
        SecureRandom random = new SecureRandom();
        random.nextBytes(secretBytes);
        random.nextBytes(challengeBytes);
        String secret = Base32.encode(secretBytes).replace("=", "");
        String enrollmentToken = Base64.getUrlEncoder().withoutPadding().encodeToString(challengeBytes);
        String key = loginEnrollmentKey(enrollmentToken);
        redis.opsForHash().putAll(key, Map.of("userId", Long.toString(userId), "secretCipher", cipher.encrypt(secret)));
        redis.expire(key, Duration.ofSeconds(AccountSecurityConstants.SETUP_SECONDS));
        String label = URLEncoder.encode(AccountSecurityConstants.ISSUER + ":" + username, StandardCharsets.UTF_8).replace("+", "%20");
        String uri = "otpauth://totp/" + label + "?secret=" + secret + "&issuer=Sail%20Admin&algorithm=SHA1&digits=6&period=30";
        return Map.of("requiresTotpEnrollment", true, "enrollmentToken", enrollmentToken, "secret", secret, "otpauthUri", uri);
    }

    /** 在签发正式会话前校验挑战归属和账号状态所需的用户编号。 */
    public long enrollmentUserId(String enrollmentToken) {
        Object value = redis.opsForHash().get(loginEnrollmentKey(enrollmentToken), "userId");
        if (value == null) throw new BusinessException("首次绑定已过期，请重新登录获取二维码");
        return Long.parseLong(value.toString());
    }

    /** 一次性挑战须提交有效验证码；成功后落库加密种子并立即删除挑战。 */
    public void completeLoginEnrollment(String enrollmentToken, String code) {
        String key = loginEnrollmentKey(enrollmentToken);
        Map<Object, Object> pending = redis.opsForHash().entries(key);
        if (pending.isEmpty()) throw new BusinessException("首次绑定已过期，请重新登录获取二维码");
        long userId = Long.parseLong(pending.get("userId").toString());
        limit(userId);
        String encrypted = pending.get("secretCipher").toString();
        long step = match(cipher.decrypt(encrypted), code);
        if (step < 0) throw new BusinessException("验证码错误或已过期");
        int inserted = jdbc.update(
                "INSERT INTO sys_user_totp(user_id,secret_cipher,last_step) VALUES(?,?,?) ON CONFLICT (user_id) DO NOTHING",
                userId,
                encrypted,
                step);
        if (inserted != 1) throw new BusinessException(409, "验证器已绑定，请重新登录");
        redis.delete(key);
    }

    /** 校验当前密码后生成短期密钥，确认验证码之前不改变登录策略。 */
    public Map<String, String> setup(long userId, String password) {
        checkPassword(userId, password);
        if (enabled(userId)) throw new BusinessException("已绑定验证器，请先解绑");
        byte[] bytes = new byte[20];
        new SecureRandom().nextBytes(bytes);
        String secret = Base32.encode(bytes).replace("=", "");
        redis.opsForValue().set(pendingKey(userId), cipher.encrypt(secret), Duration.ofSeconds(AccountSecurityConstants.SETUP_SECONDS));
        String username = jdbc.queryForObject("SELECT username FROM sys_user WHERE id=? AND deleted=0", String.class, userId);
        String uri = "otpauth://totp/" + URLEncoder.encode(AccountSecurityConstants.ISSUER + ":" + username, StandardCharsets.UTF_8).replace("+", "%20")
                + "?secret=" + secret + "&issuer=Sail%20Admin&algorithm=SHA1&digits=6&period=30";
        return Map.of("secret", secret, "otpauthUri", uri);
    }

    /** 使用当前会话的待绑定密钥校验，数据库唯一键阻止重复绑定。 */
    public void bind(long userId, String password, String code) {
        checkPassword(userId, password);
        String encrypted = redis.opsForValue().get(pendingKey(userId));
        if (encrypted == null) throw new BusinessException("绑定已过期，请重新生成密钥");
        long step = match(cipher.decrypt(encrypted), code);
        if (step < 0) throw new BusinessException("验证码错误或已过期");
        int inserted = jdbc.update(
                "INSERT INTO sys_user_totp(user_id,secret_cipher,last_step) VALUES(?,?,?) ON CONFLICT (user_id) DO NOTHING",
                userId,
                encrypted,
                step);
        if (inserted != 1) throw new BusinessException(409, "已绑定验证器，请刷新状态");
        redis.delete(pendingKey(userId));
    }

    /** 密码和验证码同时通过才能关闭二次验证，关闭后撤销全部会话。 */
    public void unbind(long userId, String password, String code) {
        checkPassword(userId, password);
        verify(userId, code);
        jdbc.update("DELETE FROM sys_user_totp WHERE user_id=?", userId);
        StpUtil.kickout(userId);
    }

    /** 所有验证入口共享次数上限和时间步消费，不接受已经使用过的验证码。 */
    public void verify(long userId, String code) {
        limit(userId);
        var records = jdbc.queryForList("SELECT secret_cipher FROM sys_user_totp WHERE user_id=?", String.class, userId);
        if (records.isEmpty()) throw new BusinessException("尚未绑定验证器");
        long step = match(cipher.decrypt(records.getFirst()), code);
        if (step < 0 || jdbc.update("UPDATE sys_user_totp SET last_step=? WHERE user_id=? AND last_step<?", step, userId, step) != 1)
            throw new BusinessException("验证码错误、已过期或已使用，请等待下一组验证码");
    }

    /** 账号维度限制所有绑定及校验尝试，Redis 脚本原子设置首次过期时间。 */
    private void limit(long userId) {
        Long attempts = redis.execute(new DefaultRedisScript<Long>("local n=redis.call('INCR',KEYS[1]); if n==1 then redis.call('EXPIRE',KEYS[1],300) end; return n", Long.class), List.of(namespace + ":totp:attempts:" + userId));
        if (attempts == null || attempts > AccountSecurityConstants.MAX_ATTEMPTS)
            throw new BusinessException(429, "验证次数过多，请五分钟后重试");
    }

    /** 敏感设置要求重新确认密码，失败也计入验证次数。 */
    private void checkPassword(long userId, String password) {
        limit(userId);
        if (StrUtil.isBlank(password) || !credentials.matches(userId, password)) throw new BusinessException("当前密码错误");
    }

    /** 待绑定材料隔离到具体登录会话，缓存中也仅保存加密密钥。 */
    private String pendingKey(long userId) {
        try {
            String tokenHash = HexFormat.of().formatHex(MessageDigest.getInstance("SHA-256").digest(StpUtil.getTokenValue().getBytes(StandardCharsets.UTF_8)));
            return namespace + ":totp:pending:" + userId + ":" + tokenHash;
        } catch (NoSuchAlgorithmException ex) { throw new IllegalStateException("SHA-256 算法不可用", ex); }
    }

    /** Redis 仅以挑战摘要定位绑定数据，原始兑换令牌不持久保存。 */
    private String loginEnrollmentKey(String enrollmentToken) {
        if (enrollmentToken == null || !enrollmentToken.matches("[A-Za-z0-9_-]{43}"))
            throw new BusinessException("首次绑定已过期，请重新登录获取二维码");
        try {
            String hash = HexFormat.of().formatHex(MessageDigest.getInstance("SHA-256").digest(enrollmentToken.getBytes(StandardCharsets.US_ASCII)));
            return namespace + ":totp:login-enrollment:" + hash;
        } catch (NoSuchAlgorithmException ex) { throw new IllegalStateException("SHA-256 算法不可用", ex); }
    }

    /** 允许前后一个时间步的时钟偏差，按常量时间比较六位验证码。 */
    private long match(String secret, String code) {
        if (code == null || !code.matches("[0-9]{6}")) return -1;
        try {
            Mac mac = Mac.getInstance("HmacSHA1");
            mac.init(new SecretKeySpec(Base32.decode(secret), "HmacSHA1"));
            long now = System.currentTimeMillis() / 1000 / AccountSecurityConstants.STEP_SECONDS;
            for (long step = now - 1; step <= now + 1; step++) {
                byte[] hash = mac.doFinal(ByteBuffer.allocate(8).putLong(step).array());
                int offset = hash[hash.length - 1] & 15;
                int number = ByteBuffer.wrap(hash, offset, 4).getInt() & 0x7fffffff;
                String expected = String.format(Locale.ROOT, "%06d", number % 1000000);
                if (MessageDigest.isEqual(expected.getBytes(StandardCharsets.US_ASCII), code.getBytes(StandardCharsets.US_ASCII))) return step;
            }
            return -1;
        } catch (GeneralSecurityException ex) { throw new IllegalStateException("TOTP 加密算法不可用", ex); }
    }
}
