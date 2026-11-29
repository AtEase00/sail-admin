package sail.message.mapper;

import org.apache.ibatis.annotations.*;

import sail.message.entity.UserMessage;

import java.util.List;

/** 站内消息使用单次批量写入，避免逐个接收人往返数据库。 */
@Mapper
public interface MessageBatchMapper {
    /** 对批量消息逐条赋予应用生成的雪花主键后一次写入。 */
    default int insertAll(List<UserMessage> messages) {
        messages.forEach(message -> message.setId(com.baomidou.mybatisplus.core.toolkit.IdWorker.getId()));
        return insertWithIds(messages);
    }

    @Insert(
            "<script>INSERT INTO"
                + " message_record(id,recipient_id,sender_id,template_code,title,content,read_flag,created_at,updated_at)"
                + " VALUES <foreach collection='messages' item='m'"
                + " separator=','>(#{m.id},#{m.recipientId},#{m.senderId},#{m.templateCode},#{m.title},#{m.content},FALSE,CURRENT_TIMESTAMP,CURRENT_TIMESTAMP)</foreach></script>")
    int insertWithIds(@Param("messages") List<UserMessage> messages);
}
