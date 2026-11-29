package sail.system.service;
/** 双向加密协议与演示环境精确白名单。 */
public final class TransportConstants {
    public static final String BOOTSTRAP = "/api/system/auth/transport";
    public static final String HEADER = "X-Sail-Encrypted";
    public static final String QUERY = "__sail";
    public static final int ENCRYPTION_REQUIRED = 426;
    public static final int MAX_BYTES = 2 * 1024 * 1024;
    public static final java.util.Set<String> DEMO_AUTH = java.util.Set.of("/api/system/auth/login", "/api/system/auth/logout", "/api/system/auth/totp/verify", "/api/system/auth/totp/enroll");
    private TransportConstants() { /* 协议常量命名空间。 */ }
    /** 文件内容和上传保留流协议，禁止通过伪造 Content-Type 绕过 JSON 加密。 */
    public static boolean stream(String path, String method) {
        if ("POST".equals(method)) return path.equals("/api/file/objects") || path.equals("/api/file/website-logo");
        return "GET".equals(method) && (path.matches("/api/file/(public/[0-9]+|objects/[0-9]+/download)") || path.matches("/api/messages/tasks/[0-9]+/(attachments/[0-9]+|receipts/export)"));
    }
}
