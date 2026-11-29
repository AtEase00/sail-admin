package sail.system.controller;

import cn.dev33.satoken.stp.StpUtil;
import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;
import jakarta.servlet.http.HttpServletResponse;
import sail.common.core.ApiResult;
import sail.system.service.AuthService;
import sail.system.service.TotpService;
import java.util.Map;

/** 当前账号验证器管理，仅验证码验证接口属于演示环境认证例外。 */
@RestController
@RequestMapping("/api/system/auth/totp")
@RequiredArgsConstructor
public class TotpController {
    private final TotpService totp;
    private final AuthService auth;
    /** 安全操作输入，密钥不由客户端指定。 */
    public record Verify(@NotBlank @Pattern(regexp="[0-9]{6}") String code, @Size(max=128) String password) {}
    /** 申请绑定需要当前密码。 */
    public record Setup(@NotBlank @Size(max=128) String password) {}
    /** 首次登录绑定挑战只允许配合六位验证码兑换正式会话。 */
    public record Enrollment(@NotBlank @Size(max=128) String enrollmentToken, @NotBlank @Pattern(regexp="[0-9]{6}") String code) {}
    @PostMapping("/enroll")
    public ApiResult<?> enroll(@Valid @RequestBody Enrollment input, HttpServletResponse response) {
        // 首次绑定材料与刚签发的登录会话禁止被浏览器或代理缓存。
        response.setHeader("Cache-Control", "no-store");
        return ApiResult.ok(auth.completeLoginEnrollment(input.enrollmentToken(), input.code()));
    }
    @GetMapping
    public ApiResult<?> status() { /* 只公开启用状态。 */ return ApiResult.ok(Map.of("enabled", totp.enabled(StpUtil.getLoginIdAsLong()))); }
    @PostMapping("/setup")
    public ApiResult<?> setup(@Valid @RequestBody Setup input) { /* 待确认密钥限时保存。 */ return ApiResult.ok(totp.setup(StpUtil.getLoginIdAsLong(), input.password())); }
    @PostMapping("/bind")
    public ApiResult<?> bind(@Valid @RequestBody Verify input) { /* 确认后才正式启用。 */ totp.bind(StpUtil.getLoginIdAsLong(), input.password(), input.code()); return ApiResult.ok(null); }
    @PostMapping("/verify")
    public ApiResult<?> verify(@Valid @RequestBody Verify input) { /* 消费当前验证码，防止重复认证。 */ totp.verify(StpUtil.getLoginIdAsLong(), input.code()); return ApiResult.ok(null); }
    @DeleteMapping
    public ApiResult<?> unbind(@Valid @RequestBody Verify input) { /* 双重验证后撤销全部会话。 */ totp.unbind(StpUtil.getLoginIdAsLong(), input.password(), input.code()); return ApiResult.ok(null); }
}
