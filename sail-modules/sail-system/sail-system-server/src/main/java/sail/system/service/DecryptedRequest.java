package sail.system.service;
import jakarta.servlet.*;
import jakarta.servlet.http.*;
import java.io.*;
import java.nio.charset.StandardCharsets;
import java.util.*;
/** 解密后恢复标准 Servlet JSON 与查询参数接口，业务控制器无需感知协议。 */
public class DecryptedRequest extends HttpServletRequestWrapper {
    private final byte[] body;
    private final Map<String, String[]> parameters;
    public DecryptedRequest(HttpServletRequest request, byte[] body, Map<String, String[]> parameters) {
        super(request);
        // 不合并明文参数，防止同名覆盖绕过认证。
        this.body = body;
        this.parameters = Collections.unmodifiableMap(parameters);
    }
    @Override public String getContentType() { /* 恢复 JSON 类型。 */ return "application/json"; }
    @Override public String getCharacterEncoding() { /* 协议固定 UTF-8。 */ return StandardCharsets.UTF_8.name(); }
    @Override public int getContentLength() { /* 返回明文长度。 */ return body.length; }
    @Override public long getContentLengthLong() { /* 与字节流一致。 */ return body.length; }
    @Override public String getHeader(String name) { /* 消息转换器读取真实明文元数据。 */ return "Content-Type".equalsIgnoreCase(name) ? getContentType() : "Content-Length".equalsIgnoreCase(name) ? String.valueOf(body.length) : super.getHeader(name); }
    @Override public Enumeration<String> getHeaders(String name) {
        // Spring 枚举头字段时也使用明文元数据，保持单值和多值读取一致。
        if ("Content-Type".equalsIgnoreCase(name) || "Content-Length".equalsIgnoreCase(name))
            return Collections.enumeration(List.of(getHeader(name)));
        return super.getHeaders(name);
    }
    @Override public Map<String, String[]> getParameterMap() { /* 只使用认证后参数。 */ return parameters; }
    @Override public String[] getParameterValues(String name) { /* 保留多值语义。 */ return parameters.get(name); }
    @Override public String getParameter(String name) { /* Servlet 单值语义取首值。 */ String[] values=parameters.get(name); return values == null || values.length == 0 ? null : values[0]; }
    @Override public Enumeration<String> getParameterNames() { /* 绑定器枚举实际字段。 */ return Collections.enumeration(parameters.keySet()); }
    @Override public String getQueryString() { /* 不记录密文信封。 */ return null; }
    @Override public BufferedReader getReader() { /* 文本与字节使用同一正文。 */ return new BufferedReader(new InputStreamReader(getInputStream(), StandardCharsets.UTF_8)); }
    @Override public ServletInputStream getInputStream() {
        // 独立只读流兼容审计缓存包装器与 MVC 消息转换器。
        ByteArrayInputStream input = new ByteArrayInputStream(body);
        return new ServletInputStream() {
            @Override public int read() { /* 同步读取。 */ return input.read(); }
            @Override public boolean isFinished() { /* 实际结束状态。 */ return input.available() == 0; }
            @Override public boolean isReady() { /* 内存流立即可读。 */ return true; }
            @Override public void setReadListener(ReadListener listener) { /* 此协议只支持同步 JSON。 */ throw new UnsupportedOperationException("JSON 接口采用同步读取"); }
        };
    }
}
