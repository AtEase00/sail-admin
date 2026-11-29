package sail.system.api;

import java.util.Map;

/** 系统分组配置读取契约，配置值以 JSON 分组持久化。 */
public interface SystemConfigReader {
    /** 按业务键读取已发布的字符串值，缺失值保持为空。 */
    String value(String key);

    /** 读取一个分组的全部字符串配置，缺失分组返回空集合。 */
    Map<String, String> group(String key);
}
