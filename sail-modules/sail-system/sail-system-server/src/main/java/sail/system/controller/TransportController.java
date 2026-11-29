package sail.system.controller;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;
import org.springframework.beans.factory.annotation.Value;
import sail.common.core.ApiResult;
import sail.system.service.TransportService;
/** 向客户端公开固定公钥，私钥永不离开服务端。 */
@RestController
@RequiredArgsConstructor
public class TransportController {
    private final TransportService transport;
    @Value("${sail.demo.enabled:false}") private boolean demo;
    @GetMapping("/api/system/auth/transport")
    public ApiResult<?> config(jakarta.servlet.http.HttpServletResponse response) {
        // 禁止代理缓存历史开关或公钥。
        response.setHeader("Cache-Control", "no-store");
        var result = new java.util.LinkedHashMap<>(transport.publicConfig());
        result.put("demo", demo);
        return ApiResult.ok(result);
    }
}
