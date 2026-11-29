package sail.job;

import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.boot.quartz.autoconfigure.SchedulerFactoryBeanCustomizer;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

/** 演示实例不启动 Quartz 调度线程，不消费已有任务触发器。 */
@Configuration
@ConditionalOnProperty(name = "sail.demo.enabled", havingValue = "true")
public class DemoSchedulerConfiguration {
    @Bean
    public SchedulerFactoryBeanCustomizer demoScheduler() {
        // 即使通用调度开关为 true，演示实例也始终保持待机。
        return factory -> factory.setAutoStartup(false);
    }
}
