-- Sail Admin PostgreSQL 当前完整基线，由 Liquibase 自动构建和更新数据库结构。
-- 逻辑删除统一为 deleted=0；删除时 SET deleted=id，不使用布尔值或时间戳代替。
-- 系统主键由应用侧雪花算法生成；逻辑删除值由应用删除语句保证。
-- Sail Admin 初始业务结构；用户密码由首次启动参数生成，不在脚本内提供默认密码。

CREATE TABLE sys_audit (
    id BIGINT PRIMARY KEY,
    created_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    updated_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    user_id BIGINT,
    action VARCHAR(255),
    success BOOLEAN,
    trace_id VARCHAR(255),
    operation_type VARCHAR(32),
    request_method VARCHAR(16),
    request_url VARCHAR(512),
    request_params TEXT,
    request_body TEXT,
    response_body TEXT,
    http_status INT,
    response_code INT,
    duration_ms BIGINT,
    error_message TEXT,
    deleted BIGINT NOT NULL DEFAULT 0 
);
COMMENT ON COLUMN sys_audit.id IS '主键编号';
COMMENT ON COLUMN sys_audit.created_at IS '创建时间，上海时区';
COMMENT ON COLUMN sys_audit.updated_at IS '最近更新时间，上海时区';
COMMENT ON COLUMN sys_audit.user_id IS '用户编号';
COMMENT ON COLUMN sys_audit.action IS '操作名称，不包含敏感请求参数';
COMMENT ON COLUMN sys_audit.success IS '操作是否成功';
COMMENT ON COLUMN sys_audit.trace_id IS '服务端请求追踪编号';
COMMENT ON COLUMN sys_audit.operation_type IS '操作业务类型，字典sys_operation_type';
COMMENT ON COLUMN sys_audit.request_method IS 'HTTP请求方式，字典sys_request_method';
COMMENT ON COLUMN sys_audit.request_url IS '请求路径，不包含认证头和查询串';
COMMENT ON COLUMN sys_audit.request_params IS '脱敏查询参数，最多8192字符并标明截断';
COMMENT ON COLUMN sys_audit.request_body IS '脱敏JSON请求正文，文件及二进制内容不记录';
COMMENT ON COLUMN sys_audit.response_body IS '脱敏业务响应快照，最多8192字符并标明截断';
COMMENT ON COLUMN sys_audit.http_status IS '最终HTTP响应状态码';
COMMENT ON COLUMN sys_audit.response_code IS '统一业务响应码，无业务响应时为空';
COMMENT ON COLUMN sys_audit.duration_ms IS '请求处理耗时，单位毫秒';
COMMENT ON COLUMN sys_audit.error_message IS '可定位的业务或参数错误说明，不含秘密';
COMMENT ON COLUMN sys_audit.deleted IS '逻辑删除标记：0未删除，删除后等于本行主键id';
COMMENT ON TABLE sys_audit IS '登录与操作审计记录';

CREATE TABLE sys_config (
    id BIGINT PRIMARY KEY,
    created_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    updated_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    config_key VARCHAR(255),
    config_value JSON NOT NULL,
    description VARCHAR(255),
    deleted BIGINT NOT NULL DEFAULT 0 
);
COMMENT ON COLUMN sys_config.id IS '主键编号';
COMMENT ON COLUMN sys_config.created_at IS '创建时间，上海时区';
COMMENT ON COLUMN sys_config.updated_at IS '最近更新时间，上海时区';
COMMENT ON COLUMN sys_config.config_key IS '系统参数键';
COMMENT ON COLUMN sys_config.config_value IS '按系统分组保存的 JSON 配置';
COMMENT ON COLUMN sys_config.description IS '配置分组说明';
COMMENT ON COLUMN sys_config.deleted IS '逻辑删除标记：0未删除，删除后等于本行主键id';
COMMENT ON TABLE sys_config IS '系统非敏感参数';

CREATE TABLE sys_dept (
    id BIGINT PRIMARY KEY,
    created_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    updated_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    parent_id BIGINT,
    name VARCHAR(255),
    sort_order INT,
    status INT,
    deleted BIGINT NOT NULL DEFAULT 0 
);
COMMENT ON COLUMN sys_dept.id IS '主键编号';
COMMENT ON COLUMN sys_dept.created_at IS '创建时间，上海时区';
COMMENT ON COLUMN sys_dept.updated_at IS '最近更新时间，上海时区';
COMMENT ON COLUMN sys_dept.parent_id IS '父节点编号，根节点为空';
COMMENT ON COLUMN sys_dept.name IS '名称';
COMMENT ON COLUMN sys_dept.sort_order IS '显示排序号，升序';
COMMENT ON COLUMN sys_dept.status IS '部门状态：1启用0停用';
COMMENT ON COLUMN sys_dept.deleted IS '逻辑删除标记：0未删除，删除后等于本行主键id';
COMMENT ON TABLE sys_dept IS '部门组织树';

CREATE TABLE sys_dictionary_type (
    id BIGINT PRIMARY KEY,
    created_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    updated_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    code VARCHAR(64) NOT NULL,
    name VARCHAR(64) NOT NULL,
    status INT NOT NULL DEFAULT 1,
    built_in BOOLEAN NOT NULL DEFAULT FALSE,
    remark VARCHAR(255),
    deleted BIGINT NOT NULL DEFAULT 0,
    CONSTRAINT uk_dictionary_type_code UNIQUE (code,deleted)
);
COMMENT ON COLUMN sys_dictionary_type.id IS '字典类型主键编号';
COMMENT ON COLUMN sys_dictionary_type.created_at IS '创建时间，上海时区';
COMMENT ON COLUMN sys_dictionary_type.updated_at IS '更新时间，上海时区';
COMMENT ON COLUMN sys_dictionary_type.code IS '稳定字典类型编码';
COMMENT ON COLUMN sys_dictionary_type.name IS '字典类型中文名称';
COMMENT ON COLUMN sys_dictionary_type.status IS '类型状态：1启用0停用';
COMMENT ON COLUMN sys_dictionary_type.built_in IS '系统类型保护标记，编码不可修改删除';
COMMENT ON COLUMN sys_dictionary_type.remark IS '字典类型用途说明';
COMMENT ON COLUMN sys_dictionary_type.deleted IS '逻辑删除标记：0有效，删除后等于主键id';
COMMENT ON TABLE sys_dictionary_type IS '系统字典类型';

CREATE TABLE sys_dictionary (
    id BIGINT PRIMARY KEY,
    created_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    updated_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    color VARCHAR(32) NOT NULL DEFAULT 'default',
    remark VARCHAR(255),
    is_default BOOLEAN NOT NULL DEFAULT FALSE,
    built_in BOOLEAN NOT NULL DEFAULT FALSE,
    type_code VARCHAR(255),
    label VARCHAR(255),
    value VARCHAR(255),
    sort_order INT,
    status INT,
    deleted BIGINT NOT NULL DEFAULT 0 
);
COMMENT ON COLUMN sys_dictionary.id IS '主键编号';
COMMENT ON COLUMN sys_dictionary.created_at IS '创建时间，上海时区';
COMMENT ON COLUMN sys_dictionary.updated_at IS '最近更新时间，上海时区';
COMMENT ON COLUMN sys_dictionary.color IS '标签色：default、success、warning、error、processing';
COMMENT ON COLUMN sys_dictionary.remark IS '字典数据说明';
COMMENT ON COLUMN sys_dictionary.is_default IS '是否为此类型的默认项';
COMMENT ON COLUMN sys_dictionary.built_in IS '内置业务值保护标记，标签可维护';
COMMENT ON COLUMN sys_dictionary.type_code IS '字典类型编码';
COMMENT ON COLUMN sys_dictionary.label IS '字典展示名称';
COMMENT ON COLUMN sys_dictionary.value IS '字典业务值';
COMMENT ON COLUMN sys_dictionary.sort_order IS '显示排序号，升序';
COMMENT ON COLUMN sys_dictionary.status IS '字典状态：1启用0停用';
COMMENT ON COLUMN sys_dictionary.deleted IS '逻辑删除标记：0未删除，删除后等于本行主键id';
COMMENT ON TABLE sys_dictionary IS '系统字典项';

CREATE TABLE sys_menu (
    id BIGINT PRIMARY KEY,
    created_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    updated_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    parent_id BIGINT,
    icon VARCHAR(64),
    name VARCHAR(255),
    permission VARCHAR(255),
    path VARCHAR(255),
    type VARCHAR(32),
    sort_order INT,
    status INT,
    deleted BIGINT NOT NULL DEFAULT 0 
);
COMMENT ON COLUMN sys_menu.id IS '主键编号';
COMMENT ON COLUMN sys_menu.created_at IS '创建时间，上海时区';
COMMENT ON COLUMN sys_menu.updated_at IS '最近更新时间，上海时区';
COMMENT ON COLUMN sys_menu.parent_id IS '父节点编号，根节点为空';
COMMENT ON COLUMN sys_menu.icon IS 'Lucide图标名称，由菜单管理配置';
COMMENT ON COLUMN sys_menu.name IS '名称';
COMMENT ON COLUMN sys_menu.permission IS '接口权限标识';
COMMENT ON COLUMN sys_menu.path IS '前端路由路径';
COMMENT ON COLUMN sys_menu.type IS '节点类型：DIRECTORY目录、MENU菜单、BUTTON按钮';
COMMENT ON COLUMN sys_menu.sort_order IS '显示排序号，升序';
COMMENT ON COLUMN sys_menu.status IS '菜单状态：1启用0停用';
COMMENT ON COLUMN sys_menu.deleted IS '逻辑删除标记：0未删除，删除后等于本行主键id';
COMMENT ON TABLE sys_menu IS '菜单及按钮权限';

CREATE TABLE sys_role (
    id BIGINT PRIMARY KEY,
    created_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    updated_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    name VARCHAR(255),
    code VARCHAR(255),
    status INT,
    data_scope INT,
    remark VARCHAR(255) NULL,
    built_in BOOLEAN NOT NULL DEFAULT FALSE,
    deleted BIGINT NOT NULL DEFAULT 0 
);
COMMENT ON COLUMN sys_role.id IS '主键编号';
COMMENT ON COLUMN sys_role.created_at IS '创建时间，上海时区';
COMMENT ON COLUMN sys_role.updated_at IS '最近更新时间，上海时区';
COMMENT ON COLUMN sys_role.name IS '名称';
COMMENT ON COLUMN sys_role.code IS '稳定业务编码';
COMMENT ON COLUMN sys_role.status IS '角色状态：1启用0停用';
COMMENT ON COLUMN sys_role.data_scope IS '数据范围：1全部2自定义部门3本部门4本部门及下级5本人';
COMMENT ON COLUMN sys_role.remark IS '角色备注';
COMMENT ON COLUMN sys_role.built_in IS '是否内置角色，内置角色不可修改删除';
COMMENT ON COLUMN sys_role.deleted IS '逻辑删除标记：0未删除，删除后等于本行主键id';
COMMENT ON TABLE sys_role IS '角色与数据范围';

CREATE TABLE sys_user (
    id BIGINT PRIMARY KEY,
    created_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    updated_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    username VARCHAR(255),
    nickname VARCHAR(255),
    dept_id BIGINT,
    status INT,
    failed_attempts INT NOT NULL DEFAULT 0,
    locked_until TIMESTAMP(6),
    deleted BIGINT NOT NULL DEFAULT 0 
);
COMMENT ON COLUMN sys_user.id IS '主键编号';
COMMENT ON COLUMN sys_user.created_at IS '创建时间，上海时区';
COMMENT ON COLUMN sys_user.updated_at IS '最近更新时间，上海时区';
COMMENT ON COLUMN sys_user.username IS '登录账号';
COMMENT ON COLUMN sys_user.nickname IS '用户显示名称';
COMMENT ON COLUMN sys_user.dept_id IS '部门编号，可为空';
COMMENT ON COLUMN sys_user.status IS '账号状态：1启用0停用';
COMMENT ON COLUMN sys_user.failed_attempts IS '连续登录失败次数';
COMMENT ON COLUMN sys_user.locked_until IS '登录锁定截止时间，为空表示未锁定';
COMMENT ON COLUMN sys_user.deleted IS '逻辑删除标记：0未删除，删除后等于本行主键id';
COMMENT ON TABLE sys_user IS '系统用户';

CREATE TABLE sys_user_credential (
    id BIGINT PRIMARY KEY,
    created_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    updated_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    user_id BIGINT NOT NULL,
    password_hash VARCHAR(60)  NOT NULL,
    password_salt CHAR(29)  NOT NULL,
    deleted BIGINT NOT NULL DEFAULT 0,
    CONSTRAINT uk_user_credential_active UNIQUE (user_id,deleted),
    CONSTRAINT uk_user_credential_salt UNIQUE (password_salt),
    CONSTRAINT fk_credential_user FOREIGN KEY (user_id) REFERENCES sys_user(id)
);
COMMENT ON COLUMN sys_user_credential.id IS '凭据主键编号';
COMMENT ON COLUMN sys_user_credential.created_at IS '创建时间，上海时区';
COMMENT ON COLUMN sys_user_credential.updated_at IS '凭据最近更新时间，上海时区';
COMMENT ON COLUMN sys_user_credential.user_id IS '关联用户编号';
COMMENT ON COLUMN sys_user_credential.password_hash IS '标准BCrypt完整编码，包含算法参数和盐，不存储明文';
COMMENT ON COLUMN sys_user_credential.password_salt IS 'BCrypt前29位：版本、成本和每次设密独立生成的128位随机盐';
COMMENT ON COLUMN sys_user_credential.deleted IS '逻辑删除标记：0未删除，删除后等于本行凭据主键id';
COMMENT ON TABLE sys_user_credential IS '用户密码凭据，密码哈希和独立随机盐与用户资料分表存储';

CREATE TABLE file_storage_config (
    id BIGINT PRIMARY KEY,
    created_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    updated_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    name VARCHAR(255),
    type VARCHAR(32),
    endpoint VARCHAR(255),
    bucket VARCHAR(255),
    access_key_cipher TEXT,
    secret_key_cipher TEXT,
    region VARCHAR(255),
    enabled BOOLEAN,
    deleted BIGINT NOT NULL DEFAULT 0 
);
COMMENT ON COLUMN file_storage_config.id IS '主键编号';
COMMENT ON COLUMN file_storage_config.created_at IS '创建时间，上海时区';
COMMENT ON COLUMN file_storage_config.updated_at IS '最近更新时间，上海时区';
COMMENT ON COLUMN file_storage_config.name IS '名称';
COMMENT ON COLUMN file_storage_config.type IS '存储类型：LOCAL本地、MINIO、ALIYUN阿里云OSS';
COMMENT ON COLUMN file_storage_config.endpoint IS '对象存储服务地址，本地存储为空';
COMMENT ON COLUMN file_storage_config.bucket IS '对象存储桶名称，本地存储为空';
COMMENT ON COLUMN file_storage_config.access_key_cipher IS '访问标识的AES-GCM密文';
COMMENT ON COLUMN file_storage_config.secret_key_cipher IS '访问密钥的AES-GCM密文';
COMMENT ON COLUMN file_storage_config.region IS '对象存储区域，MinIO必须明确配置';
COMMENT ON COLUMN file_storage_config.enabled IS '是否启用，停用不影响历史数据读取';
COMMENT ON COLUMN file_storage_config.deleted IS '逻辑删除标记：0未删除，删除后等于本行主键id';
COMMENT ON TABLE file_storage_config IS '文件存储实例配置';

CREATE TABLE file_storage_default (
    id BIGINT PRIMARY KEY,
    created_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    updated_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    config_id BIGINT,
    deleted BIGINT NOT NULL DEFAULT 0 
);
COMMENT ON COLUMN file_storage_default.id IS '主键编号';
COMMENT ON COLUMN file_storage_default.created_at IS '创建时间，上海时区';
COMMENT ON COLUMN file_storage_default.updated_at IS '最近更新时间，上海时区';
COMMENT ON COLUMN file_storage_default.config_id IS '当前默认存储实例编号';
COMMENT ON COLUMN file_storage_default.deleted IS '逻辑删除标记：0未删除，删除后等于本行主键id';
COMMENT ON TABLE file_storage_default IS '当前默认文件存储';

CREATE TABLE file_object (
    id BIGINT PRIMARY KEY,
    created_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    updated_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    owner_id BIGINT,
    storage_id BIGINT,
    object_key VARCHAR(255),
    original_name VARCHAR(255),
    content_type VARCHAR(255),
    size BIGINT,
    public_read BOOLEAN NOT NULL DEFAULT FALSE,
    status VARCHAR(32),
    deleted BIGINT NOT NULL DEFAULT 0 
);
COMMENT ON COLUMN file_object.id IS '主键编号';
COMMENT ON COLUMN file_object.created_at IS '创建时间，上海时区';
COMMENT ON COLUMN file_object.updated_at IS '最近更新时间，上海时区';
COMMENT ON COLUMN file_object.owner_id IS '所属用户编号';
COMMENT ON COLUMN file_object.storage_id IS '实际上传时的存储配置编号，切换默认不改变此值';
COMMENT ON COLUMN file_object.object_key IS '服务端生成的对象键';
COMMENT ON COLUMN file_object.original_name IS '上传时原始文件名，仅用于展示';
COMMENT ON COLUMN file_object.content_type IS '检测得到的媒体类型';
COMMENT ON COLUMN file_object.size IS '文件字节数';
COMMENT ON COLUMN file_object.public_read IS '是否允许通过公开下载接口匿名读取';
COMMENT ON COLUMN file_object.status IS '文件业务状态：READY，删除使用deleted字段';
COMMENT ON COLUMN file_object.deleted IS '逻辑删除标记：0未删除，删除后等于本行主键id';
COMMENT ON TABLE file_object IS '文件元数据';

CREATE TABLE message_template (
    id BIGINT PRIMARY KEY,
    created_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    updated_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    code VARCHAR(255),
    name VARCHAR(255),
    title VARCHAR(255),
    content TEXT,
    enabled BOOLEAN,
    deleted BIGINT NOT NULL DEFAULT 0 
);
COMMENT ON COLUMN message_template.id IS '主键编号';
COMMENT ON COLUMN message_template.created_at IS '创建时间，上海时区';
COMMENT ON COLUMN message_template.updated_at IS '最近更新时间，上海时区';
COMMENT ON COLUMN message_template.code IS '稳定业务编码';
COMMENT ON COLUMN message_template.name IS '名称';
COMMENT ON COLUMN message_template.title IS '消息标题模板，支持命名变量';
COMMENT ON COLUMN message_template.content IS '消息正文模板，支持命名变量';
COMMENT ON COLUMN message_template.enabled IS '是否启用，停用不影响历史数据读取';
COMMENT ON COLUMN message_template.deleted IS '逻辑删除标记：0未删除，删除后等于本行主键id';
COMMENT ON TABLE message_template IS '站内消息模板';

CREATE TABLE message_record (
    id BIGINT PRIMARY KEY,
    created_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    updated_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    recipient_id BIGINT,
    sender_id BIGINT,
    template_code VARCHAR(255),
    title VARCHAR(255),
    content TEXT,
    read_flag BOOLEAN NOT NULL DEFAULT FALSE,
    read_at TIMESTAMP(6),
    deleted BIGINT NOT NULL DEFAULT 0 
);
COMMENT ON COLUMN message_record.id IS '主键编号';
COMMENT ON COLUMN message_record.created_at IS '创建时间，上海时区';
COMMENT ON COLUMN message_record.updated_at IS '最近更新时间，上海时区';
COMMENT ON COLUMN message_record.recipient_id IS '接收用户编号';
COMMENT ON COLUMN message_record.sender_id IS '真实发送用户编号，系统内部调用可为空';
COMMENT ON COLUMN message_record.template_code IS '发送时使用的模板编码';
COMMENT ON COLUMN message_record.title IS '消息标题';
COMMENT ON COLUMN message_record.content IS '消息正文';
COMMENT ON COLUMN message_record.read_flag IS '是否已读';
COMMENT ON COLUMN message_record.read_at IS '首次标记已读时间';
COMMENT ON COLUMN message_record.deleted IS '逻辑删除标记：0未删除，删除后等于本行主键id';
COMMENT ON TABLE message_record IS '站内消息收件记录';

CREATE TABLE sys_user_role (
    id BIGINT PRIMARY KEY,
    user_id BIGINT NOT NULL,
    role_id BIGINT NOT NULL,
    deleted BIGINT NOT NULL DEFAULT 0,
    CONSTRAINT uk_sys_user_role_active UNIQUE (user_id,role_id,deleted)
);
COMMENT ON COLUMN sys_user_role.id IS '主键编号';
COMMENT ON COLUMN sys_user_role.user_id IS '用户编号';
COMMENT ON COLUMN sys_user_role.role_id IS '角色编号';
COMMENT ON COLUMN sys_user_role.deleted IS '逻辑删除标记：0未删除，删除后等于本行主键id';
COMMENT ON TABLE sys_user_role IS '用户角色授权关系';
CREATE TABLE sys_role_menu (
    id BIGINT PRIMARY KEY,
    role_id BIGINT NOT NULL,
    menu_id BIGINT NOT NULL,
    deleted BIGINT NOT NULL DEFAULT 0,
    CONSTRAINT uk_sys_role_menu_active UNIQUE (role_id,menu_id,deleted)
);
COMMENT ON COLUMN sys_role_menu.id IS '主键编号';
COMMENT ON COLUMN sys_role_menu.role_id IS '角色编号';
COMMENT ON COLUMN sys_role_menu.menu_id IS '菜单编号';
COMMENT ON COLUMN sys_role_menu.deleted IS '逻辑删除标记：0未删除，删除后等于本行主键id';
COMMENT ON TABLE sys_role_menu IS '角色菜单授权关系';
CREATE TABLE sys_role_dept (
    id BIGINT PRIMARY KEY,
    role_id BIGINT NOT NULL,
    dept_id BIGINT NOT NULL,
    deleted BIGINT NOT NULL DEFAULT 0,
    CONSTRAINT uk_sys_role_dept_active UNIQUE (role_id,dept_id,deleted)
);
COMMENT ON COLUMN sys_role_dept.id IS '主键编号';
COMMENT ON COLUMN sys_role_dept.role_id IS '角色编号';
COMMENT ON COLUMN sys_role_dept.dept_id IS '部门编号';
COMMENT ON COLUMN sys_role_dept.deleted IS '逻辑删除标记：0未删除，删除后等于本行主键id';
COMMENT ON TABLE sys_role_dept IS '角色自定义部门数据范围';
CREATE SEQUENCE sail_seed_id_seq START WITH 1000;
CREATE UNIQUE INDEX uk_user_username ON sys_user(username,deleted);
CREATE UNIQUE INDEX uk_role_code ON sys_role(code,deleted);
CREATE UNIQUE INDEX uk_dictionary_value ON sys_dictionary(type_code,value,deleted);
CREATE UNIQUE INDEX uk_config_key ON sys_config(config_key,deleted);
CREATE UNIQUE INDEX uk_template_code ON message_template(code,deleted);
CREATE INDEX idx_message_recipient_read ON message_record(recipient_id,read_flag,id);
CREATE INDEX idx_file_owner_status ON file_object(owner_id,status,id);
CREATE INDEX idx_file_storage ON file_object(storage_id);
CREATE INDEX idx_audit_created ON sys_audit(created_at);
INSERT INTO sys_role(id,name,code,status,data_scope,built_in) VALUES (1,'超级管理员','SUPER_ADMIN',1,1,TRUE);
INSERT INTO file_storage_config(id,name,type,enabled) VALUES (1,'默认本地磁盘','LOCAL',TRUE);
INSERT INTO file_storage_default(id,config_id) VALUES (1,1);
INSERT INTO sys_config(id,config_key,config_value,description) VALUES
(nextval('sail_seed_id_seq'),'general',json_build_object('website.title','Sail Admin','website.logo',''),'站点配置'),
(nextval('sail_seed_id_seq'),'security',json_build_object('login.max_attempts','5','login.lock_minutes','15'),'登录安全配置');
INSERT INTO sys_menu(id,name,permission,type,sort_order,status) VALUES (1,'system:user:query','system:user:query','BUTTON',1,1);
INSERT INTO sys_menu(id,name,permission,type,sort_order,status) VALUES (2,'system:user:write','system:user:write','BUTTON',2,1);
INSERT INTO sys_menu(id,name,permission,type,sort_order,status) VALUES (3,'system:role:query','system:role:query','BUTTON',3,1);
INSERT INTO sys_menu(id,name,permission,type,sort_order,status) VALUES (4,'system:role:write','system:role:write','BUTTON',4,1);
INSERT INTO sys_menu(id,name,permission,type,sort_order,status) VALUES (5,'system:menu:query','system:menu:query','BUTTON',5,1);
INSERT INTO sys_menu(id,name,permission,type,sort_order,status) VALUES (6,'system:dept:query','system:dept:query','BUTTON',6,1);
INSERT INTO sys_menu(id,name,permission,type,sort_order,status) VALUES (8,'system:dictionary:query','system:dictionary:query','BUTTON',8,1);
INSERT INTO sys_menu(id,name,permission,type,sort_order,status) VALUES (9,'system:config:query','system:config:query','BUTTON',9,1);
INSERT INTO sys_menu(id,name,permission,type,sort_order,status) VALUES (10,'system:audit:query','system:audit:query','BUTTON',10,1);
INSERT INTO sys_menu(id,name,permission,type,sort_order,status) VALUES (11,'file:upload','file:upload','BUTTON',11,1);
INSERT INTO sys_menu(id,name,permission,type,sort_order,status) VALUES (12,'file:query','file:query','BUTTON',12,1);
INSERT INTO sys_menu(id,name,permission,type,sort_order,status) VALUES (13,'file:delete','file:delete','BUTTON',13,1);
INSERT INTO sys_menu(id,name,permission,type,sort_order,status) VALUES (14,'file:manage','file:manage','BUTTON',14,1);
INSERT INTO sys_menu(id,name,permission,type,sort_order,status) VALUES (15,'message:template:query','message:template:query','BUTTON',15,1);
INSERT INTO sys_menu(id,name,permission,type,sort_order,status) VALUES (16,'message:template:write','message:template:write','BUTTON',16,1);
INSERT INTO sys_menu(id,name,permission,type,sort_order,status) VALUES (17,'message:send','message:send','BUTTON',17,1);

ALTER TABLE sys_role ADD CONSTRAINT ck_role_scope CHECK(data_scope BETWEEN 1 AND 5);
ALTER TABLE sys_user_role ADD CONSTRAINT fk_user_role_user FOREIGN KEY(user_id) REFERENCES sys_user(id);
ALTER TABLE sys_user_role ADD CONSTRAINT fk_user_role_role FOREIGN KEY(role_id) REFERENCES sys_role(id);
ALTER TABLE sys_role_menu ADD CONSTRAINT fk_role_menu_role FOREIGN KEY(role_id) REFERENCES sys_role(id);
ALTER TABLE sys_role_menu ADD CONSTRAINT fk_role_menu_menu FOREIGN KEY(menu_id) REFERENCES sys_menu(id);
ALTER TABLE sys_role_dept ADD CONSTRAINT fk_role_dept_role FOREIGN KEY(role_id) REFERENCES sys_role(id);
ALTER TABLE sys_role_dept ADD CONSTRAINT fk_role_dept_dept FOREIGN KEY(dept_id) REFERENCES sys_dept(id);
ALTER TABLE file_storage_default ADD CONSTRAINT fk_storage_default FOREIGN KEY(config_id) REFERENCES file_storage_config(id);
ALTER TABLE file_object ADD CONSTRAINT fk_file_storage FOREIGN KEY(storage_id) REFERENCES file_storage_config(id);

INSERT INTO sys_menu(id,name,permission,type,sort_order,status) VALUES (22,'消息记录','message:query','BUTTON',22,1);

-- 内置导航目录及页面，按钮权限编号保持不变。
INSERT INTO sys_menu(id,name,path,icon,type,sort_order,status) SELECT nextval('sail_seed_id_seq'), '工作空间','/workspace','house','DIRECTORY',1,1 WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE path='/workspace' AND deleted=0);
INSERT INTO sys_menu(id,name,path,icon,type,sort_order,status) SELECT nextval('sail_seed_id_seq'), '系统管理','/system','settings-2','DIRECTORY',2,1 WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE path='/system' AND deleted=0);
INSERT INTO sys_menu(id,name,path,icon,type,sort_order,status) SELECT nextval('sail_seed_id_seq'), '文件与消息','/content','folder','DIRECTORY',3,1 WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE path='/content' AND deleted=0);
INSERT INTO sys_menu(id,parent_id,name,path,icon,permission,type,sort_order,status) SELECT nextval('sail_seed_id_seq'), (SELECT id FROM sys_menu WHERE path='/workspace' AND deleted=0),'工作台','/dashboard','house',NULL,'MENU',1,1 WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE path='/dashboard' AND deleted=0);
INSERT INTO sys_menu(id,parent_id,name,path,icon,permission,type,sort_order,status) SELECT nextval('sail_seed_id_seq'), (SELECT id FROM sys_menu WHERE path='/system' AND deleted=0),'用户管理','/system/users','users','system:user:query','MENU',2,1 WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE path='/system/users' AND deleted=0);
INSERT INTO sys_menu(id,parent_id,name,path,icon,permission,type,sort_order,status) SELECT nextval('sail_seed_id_seq'), (SELECT id FROM sys_menu WHERE path='/system' AND deleted=0),'角色授权','/system/roles','shield-check','system:role:query','MENU',3,1 WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE path='/system/roles' AND deleted=0);
INSERT INTO sys_menu(id,parent_id,name,path,icon,permission,type,sort_order,status) SELECT nextval('sail_seed_id_seq'), (SELECT id FROM sys_menu WHERE path='/system' AND deleted=0),'菜单权限','/system/menus','list-tree','system:menu:query','MENU',4,1 WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE path='/system/menus' AND deleted=0);
INSERT INTO sys_menu(id,parent_id,name,path,icon,permission,type,sort_order,status) SELECT nextval('sail_seed_id_seq'), (SELECT id FROM sys_menu WHERE path='/system' AND deleted=0),'部门管理','/system/depts','building-2','system:dept:query','MENU',5,1 WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE path='/system/depts' AND deleted=0);
INSERT INTO sys_menu(id,parent_id,name,path,icon,permission,type,sort_order,status) SELECT nextval('sail_seed_id_seq'), (SELECT id FROM sys_menu WHERE path='/system' AND deleted=0),'数据字典','/system/dictionaries','book-open','system:dictionary:query','MENU',7,1 WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE path='/system/dictionaries' AND deleted=0);
INSERT INTO sys_menu(id,parent_id,name,path,icon,permission,type,sort_order,status) SELECT nextval('sail_seed_id_seq'), (SELECT id FROM sys_menu WHERE path='/system' AND deleted=0),'系统配置','/system/configs','settings-2','system:config:query','MENU',8,1 WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE path='/system/configs' AND deleted=0);
INSERT INTO sys_menu(id,parent_id,name,path,icon,permission,type,sort_order,status) SELECT nextval('sail_seed_id_seq'), (SELECT id FROM sys_menu WHERE path='/system' AND deleted=0),'操作审计','/system/audit','clipboard-list','system:audit:query','MENU',9,1 WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE path='/system/audit' AND deleted=0);
INSERT INTO sys_menu(id,parent_id,name,path,icon,permission,type,sort_order,status) SELECT nextval('sail_seed_id_seq'), (SELECT id FROM sys_menu WHERE path='/content' AND deleted=0),'文件管理','/files','folder','file:query','MENU',10,1 WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE path='/files' AND deleted=0);
INSERT INTO sys_menu(id,parent_id,name,path,icon,permission,type,sort_order,status) SELECT nextval('sail_seed_id_seq'), (SELECT id FROM sys_menu WHERE path='/content' AND deleted=0),'消息模板','/messages/templates','file-text','message:template:query','MENU',11,1 WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE path='/messages/templates' AND deleted=0);
INSERT INTO sys_menu(id,parent_id,name,path,icon,permission,type,sort_order,status) SELECT nextval('sail_seed_id_seq'), (SELECT id FROM sys_menu WHERE path='/content' AND deleted=0),'消息发送','/messages/send','send','message:send','MENU',12,1 WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE path='/messages/send' AND deleted=0);
INSERT INTO sys_menu(id,parent_id,name,path,icon,permission,type,sort_order,status) SELECT nextval('sail_seed_id_seq'), (SELECT id FROM sys_menu WHERE path='/content' AND deleted=0),'消息记录','/messages/history','mail','message:query','MENU',13,1 WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE path='/messages/history' AND deleted=0);
UPDATE sys_menu SET parent_id=(SELECT id FROM (SELECT id,path,deleted FROM sys_menu) menu_parent WHERE path='/system/users' AND deleted=0) WHERE type='BUTTON' AND permission='system:user:query' AND parent_id IS NULL AND deleted=0;
UPDATE sys_menu SET parent_id=(SELECT id FROM (SELECT id,path,deleted FROM sys_menu) menu_parent WHERE path='/system/users' AND deleted=0) WHERE type='BUTTON' AND permission='system:user:write' AND parent_id IS NULL AND deleted=0;
UPDATE sys_menu SET parent_id=(SELECT id FROM (SELECT id,path,deleted FROM sys_menu) menu_parent WHERE path='/system/roles' AND deleted=0) WHERE type='BUTTON' AND permission='system:role:query' AND parent_id IS NULL AND deleted=0;
UPDATE sys_menu SET parent_id=(SELECT id FROM (SELECT id,path,deleted FROM sys_menu) menu_parent WHERE path='/system/roles' AND deleted=0) WHERE type='BUTTON' AND permission='system:role:write' AND parent_id IS NULL AND deleted=0;
UPDATE sys_menu SET parent_id=(SELECT id FROM (SELECT id,path,deleted FROM sys_menu) menu_parent WHERE path='/system/menus' AND deleted=0) WHERE type='BUTTON' AND permission='system:menu:query' AND parent_id IS NULL AND deleted=0;
UPDATE sys_menu SET parent_id=(SELECT id FROM (SELECT id,path,deleted FROM sys_menu) menu_parent WHERE path='/system/depts' AND deleted=0) WHERE type='BUTTON' AND permission='system:dept:query' AND parent_id IS NULL AND deleted=0;
UPDATE sys_menu SET parent_id=(SELECT id FROM (SELECT id,path,deleted FROM sys_menu) menu_parent WHERE path='/system/dictionaries' AND deleted=0) WHERE type='BUTTON' AND permission='system:dictionary:query' AND parent_id IS NULL AND deleted=0;
UPDATE sys_menu SET parent_id=(SELECT id FROM (SELECT id,path,deleted FROM sys_menu) menu_parent WHERE path='/system/configs' AND deleted=0) WHERE type='BUTTON' AND permission='system:config:query' AND parent_id IS NULL AND deleted=0;
UPDATE sys_menu SET parent_id=(SELECT id FROM (SELECT id,path,deleted FROM sys_menu) menu_parent WHERE path='/system/audit' AND deleted=0) WHERE type='BUTTON' AND permission='system:audit:query' AND parent_id IS NULL AND deleted=0;
UPDATE sys_menu SET parent_id=(SELECT id FROM (SELECT id,path,deleted FROM sys_menu) menu_parent WHERE path='/files' AND deleted=0) WHERE type='BUTTON' AND permission='file:upload' AND parent_id IS NULL AND deleted=0;
UPDATE sys_menu SET parent_id=(SELECT id FROM (SELECT id,path,deleted FROM sys_menu) menu_parent WHERE path='/files' AND deleted=0) WHERE type='BUTTON' AND permission='file:query' AND parent_id IS NULL AND deleted=0;
UPDATE sys_menu SET parent_id=(SELECT id FROM (SELECT id,path,deleted FROM sys_menu) menu_parent WHERE path='/files' AND deleted=0) WHERE type='BUTTON' AND permission='file:delete' AND parent_id IS NULL AND deleted=0;
UPDATE sys_menu SET parent_id=(SELECT id FROM (SELECT id,path,deleted FROM sys_menu) menu_parent WHERE path='/files' AND deleted=0) WHERE type='BUTTON' AND permission='file:manage' AND parent_id IS NULL AND deleted=0;
UPDATE sys_menu SET parent_id=(SELECT id FROM (SELECT id,path,deleted FROM sys_menu) menu_parent WHERE path='/messages/templates' AND deleted=0) WHERE type='BUTTON' AND permission='message:template:query' AND parent_id IS NULL AND deleted=0;
UPDATE sys_menu SET parent_id=(SELECT id FROM (SELECT id,path,deleted FROM sys_menu) menu_parent WHERE path='/messages/templates' AND deleted=0) WHERE type='BUTTON' AND permission='message:template:write' AND parent_id IS NULL AND deleted=0;
UPDATE sys_menu SET parent_id=(SELECT id FROM (SELECT id,path,deleted FROM sys_menu) menu_parent WHERE path='/messages/send' AND deleted=0) WHERE type='BUTTON' AND permission='message:send' AND parent_id IS NULL AND deleted=0;
UPDATE sys_menu SET parent_id=(SELECT id FROM (SELECT id,path,deleted FROM sys_menu) menu_parent WHERE path='/messages/history' AND deleted=0) WHERE type='BUTTON' AND permission='message:query' AND parent_id IS NULL AND deleted=0;
-- 可维护中文标签的系统字典，内置业务值保持稳定。
INSERT INTO sys_dictionary_type(id,code,name,status,built_in,remark) SELECT nextval('sail_seed_id_seq'), 'sys_status','启停状态',1,TRUE,'系统组件展示与筛选' WHERE NOT EXISTS (SELECT 1 FROM sys_dictionary_type WHERE code='sys_status' AND deleted=0);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) SELECT nextval('sail_seed_id_seq'), 'sys_status','启用','1',0,1,'success',FALSE,TRUE WHERE NOT EXISTS (SELECT 1 FROM sys_dictionary WHERE type_code='sys_status' AND value='1' AND deleted=0);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) SELECT nextval('sail_seed_id_seq'), 'sys_status','停用','0',1,1,'default',FALSE,TRUE WHERE NOT EXISTS (SELECT 1 FROM sys_dictionary WHERE type_code='sys_status' AND value='0' AND deleted=0);
INSERT INTO sys_dictionary_type(id,code,name,status,built_in,remark) SELECT nextval('sail_seed_id_seq'), 'sys_result','操作结果',1,TRUE,'系统组件展示与筛选' WHERE NOT EXISTS (SELECT 1 FROM sys_dictionary_type WHERE code='sys_result' AND deleted=0);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) SELECT nextval('sail_seed_id_seq'), 'sys_result','成功','true',0,1,'success',FALSE,TRUE WHERE NOT EXISTS (SELECT 1 FROM sys_dictionary WHERE type_code='sys_result' AND value='true' AND deleted=0);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) SELECT nextval('sail_seed_id_seq'), 'sys_result','失败','false',1,1,'error',FALSE,TRUE WHERE NOT EXISTS (SELECT 1 FROM sys_dictionary WHERE type_code='sys_result' AND value='false' AND deleted=0);
INSERT INTO sys_dictionary_type(id,code,name,status,built_in,remark) SELECT nextval('sail_seed_id_seq'), 'sys_request_method','请求方式',1,TRUE,'系统组件展示与筛选' WHERE NOT EXISTS (SELECT 1 FROM sys_dictionary_type WHERE code='sys_request_method' AND deleted=0);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) SELECT nextval('sail_seed_id_seq'), 'sys_request_method','GET','GET',0,1,'processing',FALSE,TRUE WHERE NOT EXISTS (SELECT 1 FROM sys_dictionary WHERE type_code='sys_request_method' AND value='GET' AND deleted=0);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) SELECT nextval('sail_seed_id_seq'), 'sys_request_method','POST','POST',1,1,'processing',FALSE,TRUE WHERE NOT EXISTS (SELECT 1 FROM sys_dictionary WHERE type_code='sys_request_method' AND value='POST' AND deleted=0);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) SELECT nextval('sail_seed_id_seq'), 'sys_request_method','PUT','PUT',2,1,'processing',FALSE,TRUE WHERE NOT EXISTS (SELECT 1 FROM sys_dictionary WHERE type_code='sys_request_method' AND value='PUT' AND deleted=0);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) SELECT nextval('sail_seed_id_seq'), 'sys_request_method','PATCH','PATCH',3,1,'processing',FALSE,TRUE WHERE NOT EXISTS (SELECT 1 FROM sys_dictionary WHERE type_code='sys_request_method' AND value='PATCH' AND deleted=0);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) SELECT nextval('sail_seed_id_seq'), 'sys_request_method','DELETE','DELETE',4,1,'processing',FALSE,TRUE WHERE NOT EXISTS (SELECT 1 FROM sys_dictionary WHERE type_code='sys_request_method' AND value='DELETE' AND deleted=0);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) SELECT nextval('sail_seed_id_seq'), 'sys_request_method','HEAD','HEAD',5,1,'processing',FALSE,TRUE WHERE NOT EXISTS (SELECT 1 FROM sys_dictionary WHERE type_code='sys_request_method' AND value='HEAD' AND deleted=0);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) SELECT nextval('sail_seed_id_seq'), 'sys_request_method','OPTIONS','OPTIONS',6,1,'processing',FALSE,TRUE WHERE NOT EXISTS (SELECT 1 FROM sys_dictionary WHERE type_code='sys_request_method' AND value='OPTIONS' AND deleted=0);
INSERT INTO sys_dictionary_type(id,code,name,status,built_in,remark) SELECT nextval('sail_seed_id_seq'), 'sys_operation_type','操作类型',1,TRUE,'系统组件展示与筛选' WHERE NOT EXISTS (SELECT 1 FROM sys_dictionary_type WHERE code='sys_operation_type' AND deleted=0);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) SELECT nextval('sail_seed_id_seq'), 'sys_operation_type','新增','INSERT',0,1,'success',FALSE,TRUE WHERE NOT EXISTS (SELECT 1 FROM sys_dictionary WHERE type_code='sys_operation_type' AND value='INSERT' AND deleted=0);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) SELECT nextval('sail_seed_id_seq'), 'sys_operation_type','修改','UPDATE',1,1,'processing',FALSE,TRUE WHERE NOT EXISTS (SELECT 1 FROM sys_dictionary WHERE type_code='sys_operation_type' AND value='UPDATE' AND deleted=0);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) SELECT nextval('sail_seed_id_seq'), 'sys_operation_type','删除','DELETE',2,1,'error',FALSE,TRUE WHERE NOT EXISTS (SELECT 1 FROM sys_dictionary WHERE type_code='sys_operation_type' AND value='DELETE' AND deleted=0);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) SELECT nextval('sail_seed_id_seq'), 'sys_operation_type','查询','QUERY',3,1,'default',FALSE,TRUE WHERE NOT EXISTS (SELECT 1 FROM sys_dictionary WHERE type_code='sys_operation_type' AND value='QUERY' AND deleted=0);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) SELECT nextval('sail_seed_id_seq'), 'sys_operation_type','授权','GRANT',4,1,'warning',FALSE,TRUE WHERE NOT EXISTS (SELECT 1 FROM sys_dictionary WHERE type_code='sys_operation_type' AND value='GRANT' AND deleted=0);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) SELECT nextval('sail_seed_id_seq'), 'sys_operation_type','登录','LOGIN',5,1,'success',FALSE,TRUE WHERE NOT EXISTS (SELECT 1 FROM sys_dictionary WHERE type_code='sys_operation_type' AND value='LOGIN' AND deleted=0);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) SELECT nextval('sail_seed_id_seq'), 'sys_operation_type','退出登录','LOGOUT',6,1,'default',FALSE,TRUE WHERE NOT EXISTS (SELECT 1 FROM sys_dictionary WHERE type_code='sys_operation_type' AND value='LOGOUT' AND deleted=0);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) SELECT nextval('sail_seed_id_seq'), 'sys_operation_type','上传','UPLOAD',7,1,'processing',FALSE,TRUE WHERE NOT EXISTS (SELECT 1 FROM sys_dictionary WHERE type_code='sys_operation_type' AND value='UPLOAD' AND deleted=0);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) SELECT nextval('sail_seed_id_seq'), 'sys_operation_type','密码维护','PASSWORD',8,1,'warning',FALSE,TRUE WHERE NOT EXISTS (SELECT 1 FROM sys_dictionary WHERE type_code='sys_operation_type' AND value='PASSWORD' AND deleted=0);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) SELECT nextval('sail_seed_id_seq'), 'sys_operation_type','强制下线','FORCE_LOGOUT',9,1,'error',FALSE,TRUE WHERE NOT EXISTS (SELECT 1 FROM sys_dictionary WHERE type_code='sys_operation_type' AND value='FORCE_LOGOUT' AND deleted=0);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) SELECT nextval('sail_seed_id_seq'), 'sys_operation_type','其他','OTHER',10,1,'default',FALSE,TRUE WHERE NOT EXISTS (SELECT 1 FROM sys_dictionary WHERE type_code='sys_operation_type' AND value='OTHER' AND deleted=0);
INSERT INTO sys_dictionary_type(id,code,name,status,built_in,remark) SELECT nextval('sail_seed_id_seq'), 'sys_menu_type','菜单类型',1,TRUE,'系统组件展示与筛选' WHERE NOT EXISTS (SELECT 1 FROM sys_dictionary_type WHERE code='sys_menu_type' AND deleted=0);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) SELECT nextval('sail_seed_id_seq'), 'sys_menu_type','目录','DIRECTORY',0,1,'default',FALSE,TRUE WHERE NOT EXISTS (SELECT 1 FROM sys_dictionary WHERE type_code='sys_menu_type' AND value='DIRECTORY' AND deleted=0);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) SELECT nextval('sail_seed_id_seq'), 'sys_menu_type','菜单','MENU',1,1,'processing',FALSE,TRUE WHERE NOT EXISTS (SELECT 1 FROM sys_dictionary WHERE type_code='sys_menu_type' AND value='MENU' AND deleted=0);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) SELECT nextval('sail_seed_id_seq'), 'sys_menu_type','按钮','BUTTON',2,1,'warning',FALSE,TRUE WHERE NOT EXISTS (SELECT 1 FROM sys_dictionary WHERE type_code='sys_menu_type' AND value='BUTTON' AND deleted=0);
INSERT INTO sys_dictionary_type(id,code,name,status,built_in,remark) SELECT nextval('sail_seed_id_seq'), 'sys_data_scope','数据范围',1,TRUE,'系统组件展示与筛选' WHERE NOT EXISTS (SELECT 1 FROM sys_dictionary_type WHERE code='sys_data_scope' AND deleted=0);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) SELECT nextval('sail_seed_id_seq'), 'sys_data_scope','全部数据','1',0,1,'warning',FALSE,TRUE WHERE NOT EXISTS (SELECT 1 FROM sys_dictionary WHERE type_code='sys_data_scope' AND value='1' AND deleted=0);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) SELECT nextval('sail_seed_id_seq'), 'sys_data_scope','自定义部门','2',1,1,'processing',FALSE,TRUE WHERE NOT EXISTS (SELECT 1 FROM sys_dictionary WHERE type_code='sys_data_scope' AND value='2' AND deleted=0);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) SELECT nextval('sail_seed_id_seq'), 'sys_data_scope','本部门','3',2,1,'default',FALSE,TRUE WHERE NOT EXISTS (SELECT 1 FROM sys_dictionary WHERE type_code='sys_data_scope' AND value='3' AND deleted=0);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) SELECT nextval('sail_seed_id_seq'), 'sys_data_scope','本部门及下级','4',3,1,'default',FALSE,TRUE WHERE NOT EXISTS (SELECT 1 FROM sys_dictionary WHERE type_code='sys_data_scope' AND value='4' AND deleted=0);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) SELECT nextval('sail_seed_id_seq'), 'sys_data_scope','仅本人','5',4,1,'success',FALSE,TRUE WHERE NOT EXISTS (SELECT 1 FROM sys_dictionary WHERE type_code='sys_data_scope' AND value='5' AND deleted=0);
INSERT INTO sys_dictionary_type(id,code,name,status,built_in,remark) SELECT nextval('sail_seed_id_seq'), 'file_storage_type','文件存储类型',1,TRUE,'系统组件展示与筛选' WHERE NOT EXISTS (SELECT 1 FROM sys_dictionary_type WHERE code='file_storage_type' AND deleted=0);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) SELECT nextval('sail_seed_id_seq'), 'file_storage_type','本地磁盘','LOCAL',0,1,'default',FALSE,TRUE WHERE NOT EXISTS (SELECT 1 FROM sys_dictionary WHERE type_code='file_storage_type' AND value='LOCAL' AND deleted=0);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) SELECT nextval('sail_seed_id_seq'), 'file_storage_type','MinIO','MINIO',1,1,'processing',FALSE,TRUE WHERE NOT EXISTS (SELECT 1 FROM sys_dictionary WHERE type_code='file_storage_type' AND value='MINIO' AND deleted=0);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) SELECT nextval('sail_seed_id_seq'), 'file_storage_type','阿里云 OSS','ALIYUN',2,1,'processing',FALSE,TRUE WHERE NOT EXISTS (SELECT 1 FROM sys_dictionary WHERE type_code='file_storage_type' AND value='ALIYUN' AND deleted=0);
INSERT INTO sys_dictionary_type(id,code,name,status,built_in,remark) SELECT nextval('sail_seed_id_seq'), 'message_read_status','消息阅读状态',1,TRUE,'系统组件展示与筛选' WHERE NOT EXISTS (SELECT 1 FROM sys_dictionary_type WHERE code='message_read_status' AND deleted=0);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) SELECT nextval('sail_seed_id_seq'), 'message_read_status','未读','false',0,1,'warning',FALSE,TRUE WHERE NOT EXISTS (SELECT 1 FROM sys_dictionary WHERE type_code='message_read_status' AND value='false' AND deleted=0);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) SELECT nextval('sail_seed_id_seq'), 'message_read_status','已读','true',1,1,'default',FALSE,TRUE WHERE NOT EXISTS (SELECT 1 FROM sys_dictionary WHERE type_code='message_read_status' AND value='true' AND deleted=0);
-- 演示组织及角色目录：不创建演示账号，不自动授予任何现有用户权限。
INSERT INTO sys_dept(id,parent_id,name,sort_order,status) VALUES
(1,NULL,'示例企业',1,1),(2,1,'综合管理部',1,1),(3,1,'技术研发部',2,1),(4,1,'业务运营部',3,1),(5,3,'平台开发组',1,1),(6,3,'质量保障组',2,1);
INSERT INTO sys_role(id,name,code,status,data_scope,remark,built_in) VALUES
(2,'部门负责人','DEPT_MANAGER',1,4,'示例角色，管理本部门及下级数据',FALSE),
(3,'业务运营','BUSINESS_OPERATOR',1,3,'示例角色，处理本部门业务',FALSE),
(4,'审计查看','AUDIT_VIEWER',1,5,'示例角色，只读操作审计',FALSE);
INSERT INTO sys_role_menu(id,role_id,menu_id) VALUES (nextval('sail_seed_id_seq'),2,1),(nextval('sail_seed_id_seq'),2,6),(nextval('sail_seed_id_seq'),2,12),(nextval('sail_seed_id_seq'),3,12),(nextval('sail_seed_id_seq'),4,10);
CREATE INDEX idx_audit_trace ON sys_audit(trace_id);
CREATE INDEX idx_audit_type_time ON sys_audit(operation_type,created_at);

-- 消息中心完整表结构和初始数据。
CREATE TABLE message_task (
 id BIGINT PRIMARY KEY,
 sender_id BIGINT NOT NULL,
 request_key VARCHAR(64) NOT NULL,
 version INT NOT NULL DEFAULT 0,
 title VARCHAR(200) NOT NULL,
 content TEXT NOT NULL,
 summary VARCHAR(500),
 category VARCHAR(32) NOT NULL,
 priority VARCHAR(32) NOT NULL,
 require_confirmation BOOLEAN NOT NULL DEFAULT FALSE,
 pinned BOOLEAN NOT NULL DEFAULT FALSE,
 action_path VARCHAR(500),
 template_code VARCHAR(64),
 audience_json TEXT NOT NULL,
 snapshot_hash VARCHAR(64),
 status VARCHAR(32) NOT NULL,
 scheduled_at TIMESTAMP(6),
 expires_at TIMESTAMP(6),
 published_at TIMESTAMP(6),
 withdrawn_at TIMESTAMP(6),
 attempts INT NOT NULL DEFAULT 0,
 next_attempt_at TIMESTAMP(6),
 last_error VARCHAR(1000),
 created_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
 updated_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
 deleted BIGINT NOT NULL DEFAULT 0,
 CONSTRAINT uk_message_task_request UNIQUE (sender_id,request_key,deleted)
);
COMMENT ON COLUMN message_task.id IS '消息发布任务主键';
COMMENT ON COLUMN message_task.sender_id IS '真实发布用户编号';
COMMENT ON COLUMN message_task.request_key IS '客户端创建幂等键，同一发送人唯一';
COMMENT ON COLUMN message_task.version IS '编辑乐观版本，发布确认与预览必须一致';
COMMENT ON COLUMN message_task.title IS '消息标题，草稿允许空白';
COMMENT ON COLUMN message_task.content IS '服务端白名单净化的富文本内容快照';
COMMENT ON COLUMN message_task.summary IS '正文纯文本摘要';
COMMENT ON COLUMN message_task.category IS '消息分类：NOTICE通知、BUSINESS业务、SYSTEM系统';
COMMENT ON COLUMN message_task.priority IS '重要程度：NORMAL普通、IMPORTANT重要、URGENT紧急';
COMMENT ON COLUMN message_task.require_confirmation IS '是否要求接收人显式确认';
COMMENT ON COLUMN message_task.pinned IS '是否在接收箱置顶';
COMMENT ON COLUMN message_task.action_path IS '允许的系统内部业务页面路径';
COMMENT ON COLUMN message_task.template_code IS '使用的模板编码，直接编写时为空';
COMMENT ON COLUMN message_task.audience_json IS '接收范围规则快照，用户部门角色并集后排除';
COMMENT ON COLUMN message_task.snapshot_hash IS '发布时接收人及内容版本指纹';
COMMENT ON COLUMN message_task.status IS '发布生命周期状态，与个人阅读状态分离';
COMMENT ON COLUMN message_task.scheduled_at IS '计划发送时间，上海时区';
COMMENT ON COLUMN message_task.expires_at IS '内容有效期截止时间，上海时区';
COMMENT ON COLUMN message_task.published_at IS '接收范围冻结及确认发布时间';
COMMENT ON COLUMN message_task.withdrawn_at IS '撤回时间，不清除历史阅读事实';
COMMENT ON COLUMN message_task.attempts IS '后台失败重试次数';
COMMENT ON COLUMN message_task.next_attempt_at IS '后台下次可投递时间';
COMMENT ON COLUMN message_task.last_error IS '最近投递失败或结束原因';
COMMENT ON COLUMN message_task.created_at IS '创建时间，上海时区';
COMMENT ON COLUMN message_task.updated_at IS '更新时间，上海时区';
COMMENT ON COLUMN message_task.deleted IS '逻辑删除：0有效，删除后等于本行id';
COMMENT ON TABLE message_task IS '消息内容及发布任务';
CREATE TABLE message_recipient (
 id BIGINT PRIMARY KEY,
 task_id BIGINT NOT NULL,
 user_id BIGINT NOT NULL,
 username VARCHAR(64) NOT NULL,
 nickname VARCHAR(100),
 dept_name VARCHAR(100),
 status VARCHAR(32) NOT NULL DEFAULT 'PENDING',
 error_message VARCHAR(1000),
 delivered_at TIMESTAMP(6),
 notified BOOLEAN NOT NULL DEFAULT FALSE,
 created_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
 updated_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
 deleted BIGINT NOT NULL DEFAULT 0,
 CONSTRAINT uk_message_recipient UNIQUE (task_id,user_id,deleted)
);
COMMENT ON COLUMN message_recipient.id IS '接收人快照主键';
COMMENT ON COLUMN message_recipient.task_id IS '发布任务编号';
COMMENT ON COLUMN message_recipient.user_id IS '发布时冻结的真实接收人编号';
COMMENT ON COLUMN message_recipient.username IS '接收人账号快照';
COMMENT ON COLUMN message_recipient.nickname IS '接收人名称快照';
COMMENT ON COLUMN message_recipient.dept_name IS '接收人部门快照，无部门为空';
COMMENT ON COLUMN message_recipient.status IS '投递状态：PENDING待发送DELIVERED成功SKIPPED跳过FAILED失败';
COMMENT ON COLUMN message_recipient.error_message IS '投递失败或跳过的具体原因';
COMMENT ON COLUMN message_recipient.delivered_at IS '收件记录实际持久化时间';
COMMENT ON COLUMN message_recipient.notified IS '是否已完成实时变化事件通知，离线仍可补读';
COMMENT ON COLUMN message_recipient.created_at IS '创建时间，上海时区';
COMMENT ON COLUMN message_recipient.updated_at IS '更新时间，上海时区';
COMMENT ON COLUMN message_recipient.deleted IS '逻辑删除：0有效，删除后等于本行id';
COMMENT ON TABLE message_recipient IS '消息接收快照及可靠投递事件';
CREATE TABLE message_attachment (
 id BIGINT PRIMARY KEY,
 task_id BIGINT NOT NULL,
 file_id BIGINT NOT NULL,
 name VARCHAR(200) NOT NULL,
 content_type VARCHAR(200) NOT NULL,
 file_size BIGINT NOT NULL,
 created_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
 updated_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
 deleted BIGINT NOT NULL DEFAULT 0,
 CONSTRAINT uk_message_attachment UNIQUE (task_id,file_id,deleted)
);
COMMENT ON COLUMN message_attachment.id IS '消息附件关联主键';
COMMENT ON COLUMN message_attachment.task_id IS '消息发布任务编号';
COMMENT ON COLUMN message_attachment.file_id IS '原文件模块对象编号';
COMMENT ON COLUMN message_attachment.name IS '附件名称快照';
COMMENT ON COLUMN message_attachment.content_type IS '附件内容类型快照';
COMMENT ON COLUMN message_attachment.file_size IS '附件大小，字节';
COMMENT ON COLUMN message_attachment.created_at IS '创建时间，上海时区';
COMMENT ON COLUMN message_attachment.updated_at IS '更新时间，上海时区';
COMMENT ON COLUMN message_attachment.deleted IS '逻辑删除：0有效，删除后等于本行id';
COMMENT ON TABLE message_attachment IS '消息附件快照及访问授权引用';
ALTER TABLE message_template ALTER COLUMN content TYPE TEXT;
COMMENT ON COLUMN message_template.content IS '消息模板富文本正文，变量仅作文本替换';
ALTER TABLE message_record ADD COLUMN task_id BIGINT;
COMMENT ON COLUMN message_record.task_id IS '新发布任务编号，旧消息保持空值';
ALTER TABLE message_record ADD COLUMN archived BOOLEAN NOT NULL DEFAULT FALSE;
COMMENT ON COLUMN message_record.archived IS '接收人个人归档标记，不改变发布和阅读事实';
ALTER TABLE message_record ADD COLUMN confirmed_at TIMESTAMP(6);
COMMENT ON COLUMN message_record.confirmed_at IS '用户明确确认时间，打开消息不视为确认';
CREATE UNIQUE INDEX uk_message_record_task_user ON message_record(task_id,recipient_id,deleted);
CREATE INDEX idx_message_task_schedule ON message_task(status,next_attempt_at,scheduled_at);
CREATE INDEX idx_message_task_sender ON message_task(sender_id,created_at);
CREATE INDEX idx_message_recipient_delivery ON message_recipient(task_id,status,id);
CREATE INDEX idx_message_recipient_event ON message_recipient(notified,id);
CREATE INDEX idx_message_attachment_file ON message_attachment(file_id);
INSERT INTO sys_config(id,config_key,config_value,description) VALUES
 (nextval('sail_seed_id_seq'),'message',json_build_object('message.max_recipients','20000','message.schedule_days','90','message.max_attachments','10','message.recall_minutes','1440','message.reminder_enabled','1'),'消息设置');

-- 独立消息目录复用原页面和权限编号，保留既有角色分配。
INSERT INTO sys_menu(id,name,path,icon,type,sort_order,status) SELECT nextval('sail_seed_id_seq'), '消息管理','/messages/manage','mail','DIRECTORY',4,1 WHERE NOT EXISTS(SELECT 1 FROM sys_menu WHERE path='/messages/manage' AND deleted=0);
UPDATE sys_menu SET name='文件管理' WHERE path='/content' AND deleted=0;
UPDATE sys_menu SET parent_id=(SELECT id FROM (SELECT id,path,deleted FROM sys_menu) p WHERE path='/messages/manage' AND deleted=0) WHERE path IN ('/messages/send','/messages/history','/messages/templates') AND deleted=0;
UPDATE sys_menu SET name='发布消息' WHERE path='/messages/send' AND deleted=0;
UPDATE sys_menu SET name='发布记录' WHERE path='/messages/history' AND deleted=0;
INSERT INTO sys_menu(id,parent_id,name,permission,type,sort_order,status) SELECT nextval('sail_seed_id_seq'), id,'向全体用户发送','message:send:all','BUTTON',20,1 FROM sys_menu WHERE path='/messages/send' AND deleted=0;
INSERT INTO sys_menu(id,parent_id,name,permission,type,sort_order,status) SELECT nextval('sail_seed_id_seq'), id,'定时发布消息','message:schedule','BUTTON',21,1 FROM sys_menu WHERE path='/messages/send' AND deleted=0;
INSERT INTO sys_menu(id,parent_id,name,permission,type,sort_order,status) SELECT nextval('sail_seed_id_seq'), id,'查询全部发布','message:query:all','BUTTON',22,1 FROM sys_menu WHERE path='/messages/history' AND deleted=0;
INSERT INTO sys_menu(id,parent_id,name,permission,type,sort_order,status) SELECT nextval('sail_seed_id_seq'), id,'查看接收回执','message:receipt:query','BUTTON',23,1 FROM sys_menu WHERE path='/messages/history' AND deleted=0;
INSERT INTO sys_menu(id,parent_id,name,permission,type,sort_order,status) SELECT nextval('sail_seed_id_seq'), id,'导出接收回执','message:receipt:export','BUTTON',24,1 FROM sys_menu WHERE path='/messages/history' AND deleted=0;
INSERT INTO sys_menu(id,parent_id,name,permission,type,sort_order,status) SELECT nextval('sail_seed_id_seq'), id,'取消消息发布','message:cancel','BUTTON',25,1 FROM sys_menu WHERE path='/messages/history' AND deleted=0;
INSERT INTO sys_menu(id,parent_id,name,permission,type,sort_order,status) SELECT nextval('sail_seed_id_seq'), id,'撤回已发消息','message:withdraw','BUTTON',26,1 FROM sys_menu WHERE path='/messages/history' AND deleted=0;
INSERT INTO sys_menu(id,parent_id,name,permission,type,sort_order,status) SELECT nextval('sail_seed_id_seq'), id,'重试失败消息','message:retry','BUTTON',27,1 FROM sys_menu WHERE path='/messages/history' AND deleted=0;
INSERT INTO sys_menu(id,parent_id,name,permission,type,sort_order,status) SELECT nextval('sail_seed_id_seq'), id,'删除消息模板','message:template:delete','BUTTON',28,1 FROM sys_menu WHERE path='/messages/templates' AND deleted=0;

INSERT INTO sys_dictionary_type(id,code,name,status,built_in,remark) VALUES (nextval('sail_seed_id_seq'),'message_delivery_status','消息投递状态',1,TRUE,'消息中心内置业务字典');
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) VALUES (nextval('sail_seed_id_seq'),'message_delivery_status','待投递','PENDING',0,1,'processing',FALSE,TRUE);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) VALUES (nextval('sail_seed_id_seq'),'message_delivery_status','已投递','DELIVERED',1,1,'success',FALSE,TRUE);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) VALUES (nextval('sail_seed_id_seq'),'message_delivery_status','已跳过','SKIPPED',2,1,'default',FALSE,TRUE);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) VALUES (nextval('sail_seed_id_seq'),'message_delivery_status','投递失败','FAILED',3,1,'error',FALSE,TRUE);
INSERT INTO sys_dictionary_type(id,code,name,status,built_in,remark) VALUES (nextval('sail_seed_id_seq'),'message_task_status','消息发布状态',1,TRUE,'消息中心内置业务字典');
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) VALUES (nextval('sail_seed_id_seq'),'message_task_status','草稿','DRAFT',0,1,'default',FALSE,TRUE);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) VALUES (nextval('sail_seed_id_seq'),'message_task_status','待定时发送','SCHEDULED',1,1,'processing',FALSE,TRUE);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) VALUES (nextval('sail_seed_id_seq'),'message_task_status','排队中','QUEUED',2,1,'processing',FALSE,TRUE);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) VALUES (nextval('sail_seed_id_seq'),'message_task_status','发送中','SENDING',3,1,'processing',FALSE,TRUE);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) VALUES (nextval('sail_seed_id_seq'),'message_task_status','已发送','SENT',4,1,'success',FALSE,TRUE);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) VALUES (nextval('sail_seed_id_seq'),'message_task_status','部分失败','PARTIAL_FAILED',5,1,'warning',FALSE,TRUE);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) VALUES (nextval('sail_seed_id_seq'),'message_task_status','发送失败','FAILED',6,1,'error',FALSE,TRUE);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) VALUES (nextval('sail_seed_id_seq'),'message_task_status','已取消','CANCELLED',7,1,'default',FALSE,TRUE);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) VALUES (nextval('sail_seed_id_seq'),'message_task_status','已撤回','WITHDRAWN',8,1,'default',FALSE,TRUE);
INSERT INTO sys_dictionary_type(id,code,name,status,built_in,remark) VALUES (nextval('sail_seed_id_seq'),'message_priority','消息重要程度',1,TRUE,'消息中心内置业务字典');
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) VALUES (nextval('sail_seed_id_seq'),'message_priority','普通','NORMAL',0,1,'default',FALSE,TRUE);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) VALUES (nextval('sail_seed_id_seq'),'message_priority','重要','IMPORTANT',1,1,'warning',FALSE,TRUE);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) VALUES (nextval('sail_seed_id_seq'),'message_priority','紧急','URGENT',2,1,'error',FALSE,TRUE);
INSERT INTO sys_dictionary_type(id,code,name,status,built_in,remark) VALUES (nextval('sail_seed_id_seq'),'message_category','消息分类',1,TRUE,'消息中心内置业务字典');
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) VALUES (nextval('sail_seed_id_seq'),'message_category','通知公告','NOTICE',0,1,'processing',FALSE,TRUE);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) VALUES (nextval('sail_seed_id_seq'),'message_category','业务消息','BUSINESS',1,1,'success',FALSE,TRUE);
INSERT INTO sys_dictionary(id,type_code,label,value,sort_order,status,color,is_default,built_in) VALUES (nextval('sail_seed_id_seq'),'message_category','系统消息','SYSTEM',2,1,'default',FALSE,TRUE);

-- 仅供已经完成 message-center 升级的已有库执行一次，保留所有原消息。
ALTER TABLE message_task ADD COLUMN display_mode VARCHAR(16) NOT NULL DEFAULT 'INBOX';
COMMENT ON COLUMN message_task.display_mode IS '展示方式：INBOX收件箱、POPUP主动弹窗公告';
ALTER TABLE message_record ADD COLUMN popup_seen_at TIMESTAMP(6) NULL;
COMMENT ON COLUMN message_record.popup_seen_at IS '弹窗公告首次成功展示时间，不替代阅读和主动确认';
CREATE INDEX idx_message_popup_pending ON message_record(recipient_id,popup_seen_at,archived,deleted);


-- Quartz 2.5.2 JDBC schema，使用 PostgreSQL 支持的标准字段类型。


CREATE TABLE QRTZ_JOB_DETAILS(
SCHED_NAME VARCHAR(120) NOT NULL,
JOB_NAME VARCHAR(190) NOT NULL,
JOB_GROUP VARCHAR(190) NOT NULL,
DESCRIPTION VARCHAR(250) NULL,
JOB_CLASS_NAME VARCHAR(250) NOT NULL,
IS_DURABLE VARCHAR(1) NOT NULL,
IS_NONCONCURRENT VARCHAR(1) NOT NULL,
IS_UPDATE_DATA VARCHAR(1) NOT NULL,
REQUESTS_RECOVERY VARCHAR(1) NOT NULL,
JOB_DATA BYTEA NULL,
PRIMARY KEY (SCHED_NAME,JOB_NAME,JOB_GROUP));

CREATE TABLE QRTZ_TRIGGERS (
SCHED_NAME VARCHAR(120) NOT NULL,
TRIGGER_NAME VARCHAR(190) NOT NULL,
TRIGGER_GROUP VARCHAR(190) NOT NULL,
JOB_NAME VARCHAR(190) NOT NULL,
JOB_GROUP VARCHAR(190) NOT NULL,
DESCRIPTION VARCHAR(250) NULL,
NEXT_FIRE_TIME BIGINT NULL,
PREV_FIRE_TIME BIGINT NULL,
PRIORITY INTEGER NULL,
TRIGGER_STATE VARCHAR(16) NOT NULL,
TRIGGER_TYPE VARCHAR(8) NOT NULL,
START_TIME BIGINT NOT NULL,
END_TIME BIGINT NULL,
CALENDAR_NAME VARCHAR(190) NULL,
MISFIRE_INSTR SMALLINT NULL,
JOB_DATA BYTEA NULL,
PRIMARY KEY (SCHED_NAME,TRIGGER_NAME,TRIGGER_GROUP),
FOREIGN KEY (SCHED_NAME,JOB_NAME,JOB_GROUP)
REFERENCES QRTZ_JOB_DETAILS(SCHED_NAME,JOB_NAME,JOB_GROUP));

CREATE TABLE QRTZ_SIMPLE_TRIGGERS (
SCHED_NAME VARCHAR(120) NOT NULL,
TRIGGER_NAME VARCHAR(190) NOT NULL,
TRIGGER_GROUP VARCHAR(190) NOT NULL,
REPEAT_COUNT BIGINT NOT NULL,
REPEAT_INTERVAL BIGINT NOT NULL,
TIMES_TRIGGERED BIGINT NOT NULL,
PRIMARY KEY (SCHED_NAME,TRIGGER_NAME,TRIGGER_GROUP),
FOREIGN KEY (SCHED_NAME,TRIGGER_NAME,TRIGGER_GROUP)
REFERENCES QRTZ_TRIGGERS(SCHED_NAME,TRIGGER_NAME,TRIGGER_GROUP));

CREATE TABLE QRTZ_CRON_TRIGGERS (
SCHED_NAME VARCHAR(120) NOT NULL,
TRIGGER_NAME VARCHAR(190) NOT NULL,
TRIGGER_GROUP VARCHAR(190) NOT NULL,
CRON_EXPRESSION VARCHAR(120) NOT NULL,
TIME_ZONE_ID VARCHAR(80),
PRIMARY KEY (SCHED_NAME,TRIGGER_NAME,TRIGGER_GROUP),
FOREIGN KEY (SCHED_NAME,TRIGGER_NAME,TRIGGER_GROUP)
REFERENCES QRTZ_TRIGGERS(SCHED_NAME,TRIGGER_NAME,TRIGGER_GROUP));

CREATE TABLE QRTZ_SIMPROP_TRIGGERS
  (
    SCHED_NAME VARCHAR(120) NOT NULL,
    TRIGGER_NAME VARCHAR(190) NOT NULL,
    TRIGGER_GROUP VARCHAR(190) NOT NULL,
    STR_PROP_1 VARCHAR(512) NULL,
    STR_PROP_2 VARCHAR(512) NULL,
    STR_PROP_3 VARCHAR(512) NULL,
    INT_PROP_1 INT NULL,
    INT_PROP_2 INT NULL,
    LONG_PROP_1 BIGINT NULL,
    LONG_PROP_2 BIGINT NULL,
    DEC_PROP_1 NUMERIC(13,4) NULL,
    DEC_PROP_2 NUMERIC(13,4) NULL,
    BOOL_PROP_1 VARCHAR(1) NULL,
    BOOL_PROP_2 VARCHAR(1) NULL,
    PRIMARY KEY (SCHED_NAME,TRIGGER_NAME,TRIGGER_GROUP),
    FOREIGN KEY (SCHED_NAME,TRIGGER_NAME,TRIGGER_GROUP)
    REFERENCES QRTZ_TRIGGERS(SCHED_NAME,TRIGGER_NAME,TRIGGER_GROUP));

CREATE TABLE QRTZ_BLOB_TRIGGERS (
SCHED_NAME VARCHAR(120) NOT NULL,
TRIGGER_NAME VARCHAR(190) NOT NULL,
TRIGGER_GROUP VARCHAR(190) NOT NULL,
BLOB_DATA BYTEA NULL,
PRIMARY KEY (SCHED_NAME,TRIGGER_NAME,TRIGGER_GROUP),
FOREIGN KEY (SCHED_NAME,TRIGGER_NAME,TRIGGER_GROUP)
REFERENCES QRTZ_TRIGGERS(SCHED_NAME,TRIGGER_NAME,TRIGGER_GROUP));

CREATE TABLE QRTZ_CALENDARS (
SCHED_NAME VARCHAR(120) NOT NULL,
CALENDAR_NAME VARCHAR(190) NOT NULL,
CALENDAR BYTEA NOT NULL,
PRIMARY KEY (SCHED_NAME,CALENDAR_NAME));

CREATE TABLE QRTZ_PAUSED_TRIGGER_GRPS (
SCHED_NAME VARCHAR(120) NOT NULL,
TRIGGER_GROUP VARCHAR(190) NOT NULL,
PRIMARY KEY (SCHED_NAME,TRIGGER_GROUP));

CREATE TABLE QRTZ_FIRED_TRIGGERS (
SCHED_NAME VARCHAR(120) NOT NULL,
ENTRY_ID VARCHAR(95) NOT NULL,
TRIGGER_NAME VARCHAR(190) NOT NULL,
TRIGGER_GROUP VARCHAR(190) NOT NULL,
INSTANCE_NAME VARCHAR(190) NOT NULL,
FIRED_TIME BIGINT NOT NULL,
SCHED_TIME BIGINT NOT NULL,
PRIORITY INTEGER NOT NULL,
STATE VARCHAR(16) NOT NULL,
JOB_NAME VARCHAR(190) NULL,
JOB_GROUP VARCHAR(190) NULL,
IS_NONCONCURRENT VARCHAR(1) NULL,
REQUESTS_RECOVERY VARCHAR(1) NULL,
PRIMARY KEY (SCHED_NAME,ENTRY_ID));

CREATE TABLE QRTZ_SCHEDULER_STATE (
SCHED_NAME VARCHAR(120) NOT NULL,
INSTANCE_NAME VARCHAR(190) NOT NULL,
LAST_CHECKIN_TIME BIGINT NOT NULL,
CHECKIN_INTERVAL BIGINT NOT NULL,
PRIMARY KEY (SCHED_NAME,INSTANCE_NAME));

CREATE TABLE QRTZ_LOCKS (
SCHED_NAME VARCHAR(120) NOT NULL,
LOCK_NAME VARCHAR(40) NOT NULL,
PRIMARY KEY (SCHED_NAME,LOCK_NAME));

CREATE INDEX IDX_QRTZ_J_REQ_RECOVERY ON QRTZ_JOB_DETAILS(SCHED_NAME,REQUESTS_RECOVERY);
CREATE INDEX IDX_QRTZ_J_GRP ON QRTZ_JOB_DETAILS(SCHED_NAME,JOB_GROUP);

CREATE INDEX IDX_QRTZ_T_J ON QRTZ_TRIGGERS(SCHED_NAME,JOB_NAME,JOB_GROUP);
CREATE INDEX IDX_QRTZ_T_JG ON QRTZ_TRIGGERS(SCHED_NAME,JOB_GROUP);
CREATE INDEX IDX_QRTZ_T_C ON QRTZ_TRIGGERS(SCHED_NAME,CALENDAR_NAME);
CREATE INDEX IDX_QRTZ_T_G ON QRTZ_TRIGGERS(SCHED_NAME,TRIGGER_GROUP);
CREATE INDEX IDX_QRTZ_T_STATE ON QRTZ_TRIGGERS(SCHED_NAME,TRIGGER_STATE);
CREATE INDEX IDX_QRTZ_T_N_STATE ON QRTZ_TRIGGERS(SCHED_NAME,TRIGGER_NAME,TRIGGER_GROUP,TRIGGER_STATE);
CREATE INDEX IDX_QRTZ_T_N_G_STATE ON QRTZ_TRIGGERS(SCHED_NAME,TRIGGER_GROUP,TRIGGER_STATE);
CREATE INDEX IDX_QRTZ_T_NEXT_FIRE_TIME ON QRTZ_TRIGGERS(SCHED_NAME,NEXT_FIRE_TIME);
CREATE INDEX IDX_QRTZ_T_NFT_ST ON QRTZ_TRIGGERS(SCHED_NAME,TRIGGER_STATE,NEXT_FIRE_TIME);
CREATE INDEX IDX_QRTZ_T_NFT_MISFIRE ON QRTZ_TRIGGERS(SCHED_NAME,MISFIRE_INSTR,NEXT_FIRE_TIME);
CREATE INDEX IDX_QRTZ_T_NFT_ST_MISFIRE ON QRTZ_TRIGGERS(SCHED_NAME,MISFIRE_INSTR,NEXT_FIRE_TIME,TRIGGER_STATE);
CREATE INDEX IDX_QRTZ_T_NFT_ST_MISFIRE_GRP ON QRTZ_TRIGGERS(SCHED_NAME,MISFIRE_INSTR,NEXT_FIRE_TIME,TRIGGER_GROUP,TRIGGER_STATE);

CREATE INDEX IDX_QRTZ_FT_TRIG_INST_NAME ON QRTZ_FIRED_TRIGGERS(SCHED_NAME,INSTANCE_NAME);
CREATE INDEX IDX_QRTZ_FT_INST_JOB_REQ_RCVRY ON QRTZ_FIRED_TRIGGERS(SCHED_NAME,INSTANCE_NAME,REQUESTS_RECOVERY);
CREATE INDEX IDX_QRTZ_FT_J_G ON QRTZ_FIRED_TRIGGERS(SCHED_NAME,JOB_NAME,JOB_GROUP);
CREATE INDEX IDX_QRTZ_FT_JG ON QRTZ_FIRED_TRIGGERS(SCHED_NAME,JOB_GROUP);
CREATE INDEX IDX_QRTZ_FT_T_G ON QRTZ_FIRED_TRIGGERS(SCHED_NAME,TRIGGER_NAME,TRIGGER_GROUP);
CREATE INDEX IDX_QRTZ_FT_TG ON QRTZ_FIRED_TRIGGERS(SCHED_NAME,TRIGGER_GROUP);

-- 通用任务定义与执行历史。时间均为 epoch 毫秒，Cron 时区另存。
CREATE TABLE sys_job (
 id BIGINT PRIMARY KEY,
 name VARCHAR(100) NOT NULL,
 group_name VARCHAR(64) NOT NULL,
 handler VARCHAR(64) NOT NULL,
 parameters VARCHAR(4000) NOT NULL,
 schedule_type VARCHAR(16) NOT NULL,
 cron VARCHAR(120),
 interval_seconds INT,
 zone_id VARCHAR(64) NOT NULL,
 misfire_policy VARCHAR(16) NOT NULL,
 timeout_seconds INT NOT NULL,
 max_retries INT NOT NULL DEFAULT 0,
 retry_delay_seconds INT NOT NULL DEFAULT 30,
 retention_days INT NOT NULL DEFAULT 30,
 status VARCHAR(16) NOT NULL DEFAULT 'PAUSED',
 version BIGINT NOT NULL DEFAULT 1,
 synced_version BIGINT NOT NULL DEFAULT 0,
 sync_status VARCHAR(16) NOT NULL DEFAULT 'PENDING',
 sync_error VARCHAR(500),
 active_run_id BIGINT,
 next_fire_at BIGINT,
 last_started_at BIGINT,
 last_status VARCHAR(16),
 created_at BIGINT NOT NULL,
 updated_at BIGINT NOT NULL
);
CREATE INDEX idx_job_status ON sys_job(status, id);
CREATE INDEX idx_job_sync ON sys_job(sync_status, id);
CREATE TABLE sys_job_execution (
 id BIGINT PRIMARY KEY,
 job_id BIGINT NOT NULL,
 job_name VARCHAR(100) NOT NULL,
 job_version BIGINT NOT NULL,
 handler VARCHAR(64) NOT NULL,
 parameters VARCHAR(4000) NOT NULL,
 config_snapshot TEXT NOT NULL,
 source VARCHAR(16) NOT NULL,
 actor_id BIGINT,
 actor_name VARCHAR(64),
 status VARCHAR(16) NOT NULL,
 attempt INT NOT NULL DEFAULT 0,
 parent_run_id BIGINT,
 scheduled_at BIGINT NOT NULL,
 started_at BIGINT,
 finished_at BIGINT,
 heartbeat_at BIGINT,
 duration_ms BIGINT,
 instance_id VARCHAR(200),
 trace_id VARCHAR(64) NOT NULL,
 succeeded BIGINT NOT NULL DEFAULT 0,
 failed BIGINT NOT NULL DEFAULT 0,
 summary VARCHAR(1000),
 resolution VARCHAR(500),
 created_at BIGINT NOT NULL
);
CREATE INDEX idx_job_execution_job ON sys_job_execution(job_id, created_at, id);
CREATE INDEX idx_job_execution_state ON sys_job_execution(status, heartbeat_at);
CREATE INDEX idx_job_execution_end ON sys_job_execution(finished_at, id);
CREATE INDEX idx_job_execution_queue ON sys_job_execution(status, scheduled_at);
INSERT INTO sys_menu(id,parent_id,name,path,permission,icon,type,sort_order,status)
 SELECT nextval('sail_seed_id_seq'), id,'定时任务','/system/jobs','system:job:query','clock','MENU',30,1 FROM sys_menu WHERE path='/system' AND deleted=0;
INSERT INTO sys_menu(id,parent_id,name,path,permission,icon,type,sort_order,status)
 SELECT nextval('sail_seed_id_seq'), id,'执行记录','/system/job-executions','system:job:log:query','list-checks','MENU',31,1 FROM sys_menu WHERE path='/system' AND deleted=0;
INSERT INTO sys_menu(id,parent_id,name,permission,type,sort_order,status)
 SELECT nextval('sail_seed_id_seq'), id,'新增任务','system:job:create','BUTTON',1,1 FROM sys_menu WHERE path='/system/jobs' AND deleted=0;
INSERT INTO sys_menu(id,parent_id,name,permission,type,sort_order,status)
 SELECT nextval('sail_seed_id_seq'), id,'编辑任务','system:job:update','BUTTON',2,1 FROM sys_menu WHERE path='/system/jobs' AND deleted=0;
INSERT INTO sys_menu(id,parent_id,name,permission,type,sort_order,status)
 SELECT nextval('sail_seed_id_seq'), id,'控制任务','system:job:control','BUTTON',3,1 FROM sys_menu WHERE path='/system/jobs' AND deleted=0;
INSERT INTO sys_menu(id,parent_id,name,permission,type,sort_order,status)
 SELECT nextval('sail_seed_id_seq'), id,'执行与重试任务','system:job:run','BUTTON',4,1 FROM sys_menu WHERE path='/system/jobs' AND deleted=0;

-- 合并工作流入口，保留菜单 ID、权限标识和角色授权关系；可重复执行。

UPDATE sys_menu
SET parent_id=(SELECT id FROM (SELECT id,path,deleted FROM sys_menu) destination WHERE path='/messages/history' AND deleted=0)
WHERE parent_id IN (SELECT id FROM (SELECT id,path,deleted FROM sys_menu) old_entry WHERE path='/messages/send' AND deleted=0)
  AND deleted=0
  AND EXISTS (SELECT id FROM (SELECT id,path,deleted FROM sys_menu) destination WHERE path='/messages/history' AND deleted=0);

UPDATE sys_menu
SET parent_id=(SELECT id FROM (SELECT id,path,deleted FROM sys_menu) destination WHERE path='/messages/history' AND deleted=0),
    type='BUTTON', path=NULL, name='发布消息'
WHERE path='/messages/send' AND deleted=0
  AND EXISTS (SELECT id FROM (SELECT id,path,deleted FROM sys_menu) destination WHERE path='/messages/history' AND deleted=0);

UPDATE sys_menu
SET parent_id=(SELECT id FROM (SELECT id,path,deleted FROM sys_menu) destination WHERE path='/system/jobs' AND deleted=0),
    type='BUTTON', path=NULL
WHERE path='/system/job-executions' AND deleted=0
  AND EXISTS (SELECT id FROM (SELECT id,path,deleted FROM sys_menu) destination WHERE path='/system/jobs' AND deleted=0);


-- Liquibase 在新数据库中自动创建账号验证器凭据表。
CREATE TABLE IF NOT EXISTS sys_user_totp (
  user_id BIGINT PRIMARY KEY,
  secret_cipher VARCHAR(512) NOT NULL,
  last_step BIGINT NOT NULL DEFAULT -1,
  created_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) 
);
COMMENT ON COLUMN sys_user_totp.user_id IS '绑定账号编号';
COMMENT ON COLUMN sys_user_totp.secret_cipher IS '环境主密钥加密的TOTP密钥';
COMMENT ON COLUMN sys_user_totp.last_step IS '最后消费的时间步，原子防重放';
COMMENT ON COLUMN sys_user_totp.created_at IS '绑定时间';
COMMENT ON TABLE sys_user_totp IS '账号验证器凭据';
INSERT INTO sys_config(id,config_key,config_value,description) VALUES
 (nextval('sail_seed_id_seq'),'encryption',json_build_object('api.encryption.enabled','0','api.encryption.window_seconds','300'),'接口加密配置');
DROP SEQUENCE sail_seed_id_seq;
