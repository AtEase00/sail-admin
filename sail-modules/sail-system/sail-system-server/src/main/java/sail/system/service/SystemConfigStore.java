package sail.system.service;

import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import sail.common.core.BusinessException;
import sail.system.api.SystemConfigReader;
import sail.system.entity.SysConfig;
import sail.system.mapper.SysConfigMapper;
import tools.jackson.databind.ObjectMapper;

import java.util.LinkedHashMap;
import java.util.Map;

/** 系统分组配置 JSON 读取入口，避免各模块重复拼接配置查询。 */
@Service
@RequiredArgsConstructor
public class SystemConfigStore implements SystemConfigReader {
    private final SysConfigMapper configs;
    private final ObjectMapper json;

    /** 按受控配置键读取所属分组中的实际值。 */
    @Override
    public String value(String key) {
        SystemSetting setting = SystemSetting.find(key);
        return group(setting.getGroup()).get(key);
    }

    /** 读取 JSON 对象并保留字符串语义，错误配置明确失败而不回退到其他值。 */
    @Override
    @SuppressWarnings("unchecked")
    public Map<String, String> group(String key) {
        SysConfig config = configs.selectOne(Wrappers.<SysConfig>lambdaQuery().eq(SysConfig::getConfigKey, key));
        if (config == null) return Map.of();
        try {
            Map<String, Object> values = json.readValue(config.getConfigValue(), Map.class);
            var result = new LinkedHashMap<String, String>();
            values.forEach((name, value) -> {
                if (value instanceof String text) result.put(name, text);
                else throw new BusinessException(503, "系统配置 JSON 值必须为字符串：" + name);
            });
            return Map.copyOf(result);
        } catch (tools.jackson.core.JacksonException failure) {
            throw new BusinessException(503, "系统配置 JSON 格式不合法：" + key);
        }
    }
}
