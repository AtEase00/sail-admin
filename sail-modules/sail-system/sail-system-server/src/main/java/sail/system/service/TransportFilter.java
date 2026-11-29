package sail.system.service;
import jakarta.servlet.*;
import jakarta.servlet.http.*;
import lombok.RequiredArgsConstructor;
import org.springframework.web.filter.OncePerRequestFilter;
import org.springframework.web.util.ContentCachingResponseWrapper;
import tools.jackson.databind.ObjectMapper;
import tools.jackson.databind.JsonNode;
import sail.common.core.ApiResult;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.security.*;
import java.util.*;
import javax.crypto.*;
import javax.crypto.spec.*;

/** 双向加解密、防重放及演示写保护，业务控制器不必重复处理安全协议。 */
@RequiredArgsConstructor
public class TransportFilter extends OncePerRequestFilter {
    private final TransportService transport;
    private final ObjectMapper mapper;
    private final boolean demo;
    @Override
    protected void doFilterInternal(HttpServletRequest request, HttpServletResponse response, FilterChain chain) throws ServletException, IOException {
        String path = request.getRequestURI().substring(request.getContextPath().length());
        String method = request.getMethod();
        // 演示保护覆盖所有路径，只有明确的认证 POST 可以改变认证状态。
        boolean denied = demo && !"GET".equals(method) && !("POST".equals(method) && TransportConstants.DEMO_AUTH.contains(path));
        if (!path.startsWith("/api/") || path.equals(TransportConstants.BOOTSTRAP) || TransportConstants.stream(path, method)) {
            if (denied) failure(response, 403, "演示环境仅允许查看，禁止修改操作");
            else chain.doFilter(request, response);
            return;
        }
        response.setHeader("Cache-Control", "no-store");
        boolean encrypted = "1".equals(request.getHeader(TransportConstants.HEADER));
        if (!encrypted) {
            if (transport.policy().enabled()) failure(response, TransportConstants.ENCRYPTION_REQUIRED, "接口已启用加密，请刷新页面后重试");
            else if (denied) failure(response, 403, "演示环境仅允许查看，禁止修改操作");
            else chain.doFilter(request, response);
            return;
        }
        SecretKeySpec key;
        JsonNode payload;
        String nonce;
        try {
            // 限制信封大小，拒绝额外明文参数，不允许同名参数覆盖解密后的值。
            String envelope;
            if ("GET".equals(method)) {
                envelope = request.getParameter(TransportConstants.QUERY);
                if (envelope == null || envelope.length() > 16384 || request.getParameterMap().size() != 1) throw new IllegalArgumentException();
            } else {
                if (request.getQueryString() != null || request.getContentLengthLong() > TransportConstants.MAX_BYTES) throw new IllegalArgumentException();
                byte[] raw = request.getInputStream().readNBytes(TransportConstants.MAX_BYTES + 1);
                if (raw.length > TransportConstants.MAX_BYTES) throw new IllegalArgumentException();
                envelope = new String(raw, StandardCharsets.UTF_8);
            }
            JsonNode input = mapper.readTree(envelope);
            key = transport.unwrap(input.path("key").asText());
            byte[] iv = Base64.getDecoder().decode(input.path("iv").asText());
            if (iv.length != 12) throw new IllegalArgumentException();
            Cipher aes = Cipher.getInstance("AES/GCM/NoPadding");
            aes.init(Cipher.DECRYPT_MODE, key, new GCMParameterSpec(128, iv));
            aes.updateAAD(("sail:v1:req:" + method + ":" + path).getBytes(StandardCharsets.UTF_8));
            payload = mapper.readTree(aes.doFinal(Base64.getDecoder().decode(input.path("data").asText())));
            nonce = payload.path("nonce").asText();
            int window = transport.policy().windowSeconds();
            long timestamp = payload.path("ts").asLong();
            long now = System.currentTimeMillis();
            if (!nonce.matches("[a-f0-9-]{36}") || timestamp < now - window * 1000L || timestamp > now + window * 1000L || !payload.path("query").isObject()) throw new IllegalArgumentException();
            if (!transport.acceptNonce(nonce, window)) throw new IllegalArgumentException();
        } catch (GeneralSecurityException | IllegalArgumentException | tools.jackson.core.JacksonException ex) {
            failure(response, 400, "加密请求无效、已过期或已重复使用");
            return;
        }
        var parameters = new LinkedHashMap<String, String[]>();
        for (String name : payload.path("query").propertyNames()) {
            JsonNode value = payload.path("query").get(name);
            if (value.isArray()) {
                var values = new ArrayList<String>();
                value.forEach(item -> values.add(item.asText()));
                parameters.put(name, values.toArray(String[]::new));
            } else parameters.put(name, new String[]{value.asText()});
        }
        byte[] body = payload.path("body").isNull() || payload.path("body").isMissingNode() ? new byte[0] : mapper.writeValueAsBytes(payload.get("body"));
        ContentCachingResponseWrapper cached = new ContentCachingResponseWrapper(response);
        if (denied) failure(cached, 403, "演示环境仅允许查看，禁止修改操作");
        else chain.doFilter(new DecryptedRequest(request, body, parameters), cached);
        // 响应使用独立 IV，AAD 绑定请求随机数和状态码，防止跨请求替换。
        try {
            byte[] iv = new byte[12];
            new SecureRandom().nextBytes(iv);
            Cipher aes = Cipher.getInstance("AES/GCM/NoPadding");
            aes.init(Cipher.ENCRYPT_MODE, key, new GCMParameterSpec(128, iv));
            aes.updateAAD(("sail:v1:res:" + method + ":" + path + ":" + nonce + ":" + cached.getStatus()).getBytes(StandardCharsets.UTF_8));
            byte[] encryptedBody = aes.doFinal(cached.getContentAsByteArray());
            byte[] result = mapper.writeValueAsBytes(Map.of("iv", Base64.getEncoder().encodeToString(iv), "data", Base64.getEncoder().encodeToString(encryptedBody)));
            response.setHeader(TransportConstants.HEADER, "1");
            response.setContentType("application/json;charset=UTF-8");
            response.setContentLength(result.length);
            response.getOutputStream().write(result);
        } catch (GeneralSecurityException ex) { throw new ServletException("响应加密失败", ex); }
    }
    /** 过滤器层统一响应，不泄露算法异常和密钥资料。 */
    private void failure(HttpServletResponse response, int status, String message) throws IOException {
        response.setStatus(status);
        response.setContentType("application/json;charset=UTF-8");
        response.getOutputStream().write(mapper.writeValueAsBytes(ApiResult.error(status, message)));
    }
}
