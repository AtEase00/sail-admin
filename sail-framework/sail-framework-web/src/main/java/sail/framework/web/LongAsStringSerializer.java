package sail.framework.web;

import tools.jackson.core.JacksonException;
import tools.jackson.core.JsonGenerator;
import tools.jackson.databind.SerializationContext;
import tools.jackson.databind.ValueSerializer;

/** 将 Java 长整型统一序列化为十进制字符串，避免浏览器数字精度损失。 */
public class LongAsStringSerializer extends ValueSerializer<Long> {
    /** 输出原始十进制文本，不经过浮点数字转换。 */
    @Override
    public void serialize(Long value, JsonGenerator generator, SerializationContext context)
            throws JacksonException {
        generator.writeString(value.toString());
    }
}
