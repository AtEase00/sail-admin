package sail.system.service;

import lombok.RequiredArgsConstructor;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import sail.common.core.BusinessException;
import sail.system.api.SystemConfigReader;

import javax.crypto.Cipher;
import javax.crypto.spec.OAEPParameterSpec;
import javax.crypto.spec.PSource;
import javax.crypto.spec.SecretKeySpec;
import java.security.GeneralSecurityException;
import java.security.KeyFactory;
import java.security.PrivateKey;
import java.security.spec.MGF1ParameterSpec;
import java.security.spec.PKCS8EncodedKeySpec;
import java.util.Base64;
import java.util.Map;

/** 固定 RSA 密钥从运行环境 YAML 配置读取，每次请求仍使用独立 AES 会话密钥。 */
@Service
@RequiredArgsConstructor
public class TransportService {
    private final SystemConfigReader configs;
    private final org.springframework.data.redis.core.StringRedisTemplate redis;
    @Value("${sail.redis.namespace:sail}")
    private String namespace;
    @Value("${sail.transport.public-key:}")
    private String publicKey;
    @Value("${sail.transport.private-key:}")
    private String privateKey;

    /** YAML 密钥固定到进程生命周期，启动时只校验一次编码和配对关系。 */
    @jakarta.annotation.PostConstruct
    public void validateConfiguredKeys() {
        KeyMaterial key = material();
        if (key != null) validateKeyPair(key);
    }

    /** 一次请求读取的完整策略。 */
    public record Policy(boolean enabled, int windowSeconds) {}

    /** 固定公钥只公开给前端，私钥始终留在服务端。 */
    private record KeyMaterial(String publicKey, String privateKey) {}

    /** 从 JSON 分组配置读取开关和时间窗，缺失值明确报错。 */
    public Policy policy() {
        Map<String, String> encryption = configs.group("encryption");
        String enabled = encryption.get("api.encryption.enabled");
        String seconds = encryption.get("api.encryption.window_seconds");
        if (enabled == null || seconds == null)
            throw new BusinessException(503, "接口加密配置缺失，请执行数据库升级脚本");
        SystemSetting.API_ENCRYPTION.validate(enabled);
        SystemSetting.API_WINDOW.validate(seconds);
        return new Policy("1".equals(enabled), Integer.parseInt(seconds));
    }

    /** 登录前公开固定公钥及协议参数，不缓存代理响应。 */
    public Map<String, Object> publicConfig() {
        Policy policy = policy();
        KeyMaterial key = material();
        if (policy.enabled() && key == null) throw new IllegalStateException("接口加密已启用但 YAML 配对密钥缺失");
        return Map.of("enabled", policy.enabled(), "ready", key != null, "publicKey", key == null ? "" : key.publicKey(), "algorithm", "RSA-OAEP-256 + AES-256-GCM", "windowSeconds", policy.windowSeconds(), "serverTime", System.currentTimeMillis());
    }

    /** 启用前校验固定公钥和私钥均为有效的 RSA 编码。 */
    public void requireReady() {
        KeyMaterial key = material();
        if (key == null) throw new BusinessException("请在 YAML 中配置接口加密 RSA 公钥和私钥");
        validateKeyPair(key);
    }

    /** 实际执行一次 OAEP 往返，拒绝格式正确但互不配对的 YAML 密钥。 */
    private void validateKeyPair(KeyMaterial key) {
        try {
            KeyFactory factory = KeyFactory.getInstance("RSA");
            var publicKey = factory.generatePublic(new java.security.spec.X509EncodedKeySpec(Base64.getDecoder().decode(key.publicKey())));
            PrivateKey privateKey = factory.generatePrivate(new PKCS8EncodedKeySpec(Base64.getDecoder().decode(key.privateKey())));
            byte[] probe = new byte[32];
            Cipher rsa = Cipher.getInstance("RSA/ECB/OAEPPadding");
            rsa.init(Cipher.ENCRYPT_MODE, publicKey, new OAEPParameterSpec("SHA-256", "MGF1", MGF1ParameterSpec.SHA256, PSource.PSpecified.DEFAULT));
            byte[] wrapped = rsa.doFinal(probe);
            rsa.init(Cipher.DECRYPT_MODE, privateKey, new OAEPParameterSpec("SHA-256", "MGF1", MGF1ParameterSpec.SHA256, PSource.PSpecified.DEFAULT));
            if (!java.security.MessageDigest.isEqual(probe, rsa.doFinal(wrapped)))
                throw new GeneralSecurityException("RSA key pair mismatch");
        } catch (GeneralSecurityException | IllegalArgumentException failure) {
            throw new BusinessException("YAML 中的接口加密 RSA 密钥格式不合法");
        }
    }

    /** 同一命名空间所有实例原子消费随机数，时间窗内拒绝重放请求。 */
    public boolean acceptNonce(String nonce, int windowSeconds) {
        return Boolean.TRUE.equals(redis.opsForValue().setIfAbsent(namespace + ":crypto:nonce:" + nonce, "1", java.time.Duration.ofSeconds(windowSeconds * 2L + 1)));
    }

    /** OAEP 摘要和 MGF1 显式使用 SHA-256，与 Web Crypto 参数一致。 */
    public SecretKeySpec unwrap(String encoded) throws GeneralSecurityException {
        KeyMaterial key = material();
        if (key == null) throw new GeneralSecurityException("加密密钥未在 YAML 中配置");
        PrivateKey privateKey = KeyFactory.getInstance("RSA").generatePrivate(new PKCS8EncodedKeySpec(Base64.getDecoder().decode(key.privateKey())));
        Cipher rsa = Cipher.getInstance("RSA/ECB/OAEPPadding");
        rsa.init(Cipher.DECRYPT_MODE, privateKey, new OAEPParameterSpec("SHA-256", "MGF1", MGF1ParameterSpec.SHA256, PSource.PSpecified.DEFAULT));
        byte[] raw = rsa.doFinal(Base64.getDecoder().decode(encoded));
        if (raw.length != 32) throw new GeneralSecurityException("AES 密钥长度错误");
        return new SecretKeySpec(raw, "AES");
    }

    /** 配置缺少任一密钥时保持未就绪，不从数据库或其他环境回退。 */
    private KeyMaterial material() {
        if (cn.hutool.core.util.StrUtil.hasBlank(publicKey, privateKey)) return null;
        return new KeyMaterial(publicKey.strip(), privateKey.strip());
    }
}
