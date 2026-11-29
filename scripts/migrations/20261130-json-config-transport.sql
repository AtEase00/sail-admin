-- 操作者手工执行：将系统参数合并为分组 JSON，并移除数据库 RSA 密钥表。
-- 接口 RSA 密钥改从 SAIL_API_PUBLIC_KEY / SAIL_API_PRIVATE_KEY 运行环境配置读取。
CREATE TEMPORARY TABLE tmp_sys_config_groups (
  id BIGINT NOT NULL,
  config_key VARCHAR(255) NOT NULL,
  config_value LONGTEXT NOT NULL,
  description VARCHAR(255) NOT NULL
);

INSERT INTO tmp_sys_config_groups(id,config_key,config_value,description)
SELECT COALESCE(MIN(id),UUID_SHORT()),'general',JSON_OBJECT(
  'website.title',COALESCE(MAX(CASE WHEN config_key='website.title' THEN config_value END),'Sail Admin'),
  'website.logo',COALESCE(MAX(CASE WHEN config_key='website.logo' THEN config_value END),'')), '站点配置'
FROM sys_config WHERE config_key IN ('website.title','website.logo') AND deleted=0
UNION ALL
SELECT COALESCE(MIN(id),UUID_SHORT()),'security',JSON_OBJECT(
  'login.max_attempts',COALESCE(MAX(CASE WHEN config_key='login.max_attempts' THEN config_value END),'5'),
  'login.lock_minutes',COALESCE(MAX(CASE WHEN config_key='login.lock_minutes' THEN config_value END),'15')), '登录安全配置'
FROM sys_config WHERE config_key IN ('login.max_attempts','login.lock_minutes') AND deleted=0
UNION ALL
SELECT COALESCE(MIN(id),UUID_SHORT()),'message',JSON_OBJECT(
  'message.max_recipients',COALESCE(MAX(CASE WHEN config_key='message.max_recipients' THEN config_value END),'20000'),
  'message.schedule_days',COALESCE(MAX(CASE WHEN config_key='message.schedule_days' THEN config_value END),'90'),
  'message.max_attachments',COALESCE(MAX(CASE WHEN config_key='message.max_attachments' THEN config_value END),'10'),
  'message.recall_minutes',COALESCE(MAX(CASE WHEN config_key='message.recall_minutes' THEN config_value END),'1440'),
  'message.reminder_enabled',COALESCE(MAX(CASE WHEN config_key='message.reminder_enabled' THEN config_value END),'1')), '消息设置'
FROM sys_config WHERE config_key IN ('message.max_recipients','message.schedule_days','message.max_attachments','message.recall_minutes','message.reminder_enabled') AND deleted=0
UNION ALL
SELECT COALESCE(MIN(id),UUID_SHORT()),'encryption',JSON_OBJECT(
  'api.encryption.enabled',COALESCE(MAX(CASE WHEN config_key='api.encryption.enabled' THEN config_value END),'0'),
  'api.encryption.window_seconds',COALESCE(MAX(CASE WHEN config_key='api.encryption.window_seconds' THEN config_value END),'300')), '接口加密配置'
FROM sys_config WHERE config_key IN ('api.encryption.enabled','api.encryption.window_seconds') AND deleted=0;

DELETE FROM sys_config WHERE config_key IN (
  'website.title','website.logo','login.max_attempts','login.lock_minutes',
  'message.max_recipients','message.schedule_days','message.max_attachments','message.recall_minutes','message.reminder_enabled',
  'api.encryption.enabled','api.encryption.window_seconds'
);
INSERT INTO sys_config(id,config_key,config_value,description)
SELECT id,config_key,CAST(config_value AS JSON),description FROM tmp_sys_config_groups;
DROP TEMPORARY TABLE tmp_sys_config_groups;

ALTER TABLE sys_config MODIFY COLUMN config_value JSON NOT NULL COMMENT '按系统分组保存的 JSON 配置';
DROP TABLE IF EXISTS sys_api_crypto;

-- 既有业务表保留当前主键值，仅移除数据库自增，后续新增编号由 MyBatis-Plus 雪花算法生成。
ALTER TABLE sys_audit MODIFY id BIGINT NOT NULL COMMENT '雪花主键编号';
ALTER TABLE sys_config MODIFY id BIGINT NOT NULL COMMENT '雪花主键编号';
ALTER TABLE sys_dept MODIFY id BIGINT NOT NULL COMMENT '雪花主键编号';
ALTER TABLE sys_dictionary_type MODIFY id BIGINT NOT NULL COMMENT '雪花主键编号';
ALTER TABLE sys_dictionary MODIFY id BIGINT NOT NULL COMMENT '雪花主键编号';
ALTER TABLE sys_menu MODIFY id BIGINT NOT NULL COMMENT '雪花主键编号';
ALTER TABLE sys_role MODIFY id BIGINT NOT NULL COMMENT '雪花主键编号';
ALTER TABLE sys_user MODIFY id BIGINT NOT NULL COMMENT '雪花主键编号';
ALTER TABLE sys_user_credential MODIFY id BIGINT NOT NULL COMMENT '雪花主键编号';
ALTER TABLE file_storage_config MODIFY id BIGINT NOT NULL COMMENT '雪花主键编号';
ALTER TABLE file_storage_default MODIFY id BIGINT NOT NULL COMMENT '雪花主键编号';
ALTER TABLE file_object MODIFY id BIGINT NOT NULL COMMENT '雪花主键编号';
ALTER TABLE message_template MODIFY id BIGINT NOT NULL COMMENT '雪花主键编号';
ALTER TABLE message_record MODIFY id BIGINT NOT NULL COMMENT '雪花主键编号';
ALTER TABLE sys_user_role MODIFY id BIGINT NOT NULL COMMENT '雪花主键编号';
ALTER TABLE sys_role_menu MODIFY id BIGINT NOT NULL COMMENT '雪花主键编号';
ALTER TABLE sys_role_dept MODIFY id BIGINT NOT NULL COMMENT '雪花主键编号';
ALTER TABLE message_task MODIFY id BIGINT NOT NULL COMMENT '雪花主键编号';
ALTER TABLE message_recipient MODIFY id BIGINT NOT NULL COMMENT '雪花主键编号';
ALTER TABLE message_attachment MODIFY id BIGINT NOT NULL COMMENT '雪花主键编号';
ALTER TABLE sys_job MODIFY id BIGINT NOT NULL COMMENT '雪花主键编号';
ALTER TABLE sys_job_execution MODIFY id BIGINT NOT NULL COMMENT '雪花主键编号';
