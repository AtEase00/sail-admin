-- 由操作者在已有数据库手工执行；应用不自动迁移。
CREATE TABLE IF NOT EXISTS sys_user_totp (
  user_id BIGINT PRIMARY KEY COMMENT '绑定账号编号',
  secret_cipher VARCHAR(512) NOT NULL COMMENT '环境主密钥加密的TOTP密钥',
  last_step BIGINT NOT NULL DEFAULT -1 COMMENT '最后消费的时间步，原子防重放',
  created_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) COMMENT '绑定时间'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='账号验证器凭据';
INSERT INTO sys_config(config_key,config_value,description)
SELECT 'api.encryption.enabled','0','接口双向加密开关' WHERE NOT EXISTS (SELECT 1 FROM sys_config WHERE config_key='api.encryption.enabled' AND deleted=0);
INSERT INTO sys_config(config_key,config_value,description)
SELECT 'api.encryption.window_seconds','300','加密请求有效期，秒' WHERE NOT EXISTS (SELECT 1 FROM sys_config WHERE config_key='api.encryption.window_seconds' AND deleted=0);
