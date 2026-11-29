package sail.system.service;
import org.springframework.context.annotation.*;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.web.servlet.FilterRegistrationBean;
import org.springframework.core.Ordered;
import tools.jackson.databind.ObjectMapper;
/** 先恢复业务正文再进入追踪过滤器，日志由现有脱敏器统一处理。 */
@Configuration
public class TransportConfiguration {
    @Bean
    public FilterRegistrationBean<TransportFilter> transportFilter(TransportService service, ObjectMapper mapper, @Value("${sail.demo.enabled:false}") boolean demo) {
        // 高于审计、权限和控制器，演示写操作不会触达业务。
        var bean = new FilterRegistrationBean<>(new TransportFilter(service, mapper, demo));
        bean.setOrder(Ordered.HIGHEST_PRECEDENCE + 5);
        return bean;
    }
}
