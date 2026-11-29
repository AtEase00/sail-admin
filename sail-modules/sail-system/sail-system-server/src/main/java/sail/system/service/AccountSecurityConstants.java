package sail.system.service;

/** 账号验证共享参数，验证器按 RFC 6238 的六位、三十秒时间步兼容。 */
public final class AccountSecurityConstants {
    public static final int STEP_SECONDS = 30;
    public static final int SETUP_SECONDS = 300;
    public static final int MAX_ATTEMPTS = 5;
    public static final String ISSUER = "Sail Admin";
    private AccountSecurityConstants() { /* 常量命名空间。 */ }
}
