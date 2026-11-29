# Sail Admin 首期架构

本工程采用 JDK 21、Spring Boot 4 的 Maven 模块化单体，普通 Controller → Service → Mapper 三层架构。

## 已确认范围

- system：登录、会话、用户、角色、菜单及按钮权限、部门、岗位、数据权限、字典、配置、审计。
- message：模板、站内消息、已读状态、未读统计、WebSocket 提醒。
- file：上传下载、元数据、私有访问；多个本地、MinIO、阿里云 OSS 配置，按类型分组；默认本地，可切换默认配置。文件保存原配置编号。

## 依赖方向

启动模块装配业务 Server；Server 只通过其他模块 API 调用业务。API 只放跨模块 Java 契约，HTTP Controller、Entity、Mapper 均留在 Server。首期没有远程 RPC、注册中心或外部任务调度中心。

```mermaid
graph TD
  server[sail-server] --> system[sail-system-server]
  server --> message[sail-message-server]
  server --> file[sail-file-server]
  system --> security[sail-framework-security]
  message --> security
  file --> security
  file --> oss[sail-framework-oss]
  system --> db[sail-framework-mybatis]
  message --> db
  file --> db
  security --> redis[sail-framework-redis]
```

## 关键边界

数据库是业务事实来源。Redis 保存登录状态和临时票据。权限以服务端校验为准。


用户资料与密码凭据物理分表：`sys_user` 保存账号资料与锁定状态，`sys_user_credential` 单独保存标准 BCrypt 完整编码和盐前缀。普通账号及后续改密通过 SecureRandom 生成 128 位随机盐；开发初始管理员使用 YAML 中专属随机盐，盐唯一键防止两个凭据复用同一盐；成本参数为 12。盐列与完整哈希前缀必须一致，认证不从用户资料表读取任何密码材料。用户创建、重置、删除与凭据变更共用事务，并发改密以原哈希条件更新检测冲突；响应视图不暴露凭据。AES 主密钥不作为用户密码盐。

## 环境与验证


## 后续拆分

先将目标业务 Server 作为独立启动应用部署，再为已有 Java API 增加 HTTP 适配和鉴权；只在届时引入远程调用与网关。拆分前处理跨模块事务、数据归属、幂等和失败补偿，不直接共享 Mapper。

## API、HTTP 与自动配置


HTTP DTO 和 Controller 留在业务 Server；Controller 处理校验、鉴权和响应，查询写入均通过 Service，Mapper 仅在所属业务内部使用。启动模块初始化管理员时调用系统模块的初始化服务，不直接访问业务表。

framework 的 web、security、mybatis、redis、log、oss 各自通过 `META-INF/spring/org.springframework.boot.autoconfigure.AutoConfiguration.imports` 注册自动配置。单体扫描 `sail` 装配业务实现；以后独立应用引入基础设施 JAR 时也能加载其自动配置。当前没有为了公共服务接口机械增加一组无差别的 Service/Impl。

## 权限和配置边界

用户数据范围为：1 全部、2 自定义部门、3 本部门、4 本部门及下级、5 本人；有效角色取并集，无范围时拒绝全部记录。列表、详情及关系读取执行相同范围；组织/角色授权等全局写入由超级管理员控制。数据范围不是自动作用于任意新业务表的通用 SQL 插件，新模块必须根据自己的数据归属显式接入。




消息在数据库事务提交后通过 Redis Pub/Sub 推送变化信号。票据只用一次、有效期 30 秒，并绑定当前令牌；数据库收件箱用于断线补读。客户端重连需重新取得票据并查询未读/消息列表，推送不是保证送达的消息队列。




## 环境和后续验收设计

公共配置只保留框架参数，local / test / prod 分别配置连接、主密钥和管理员初始化值；开发 YAML 直接写值，测试资源不进入生产 JAR；prod profile 禁止循环引用和 Bean 覆盖，不返回异常堆栈。JVM 按上海时区启动，数据库连接使用相同业务时区。多实例使用共享 MySQL/Redis 和相同加密主密钥；使用 LOCAL 文件时需共享同一个存储目录，或先切换云存储。


## Maven 模块明细

当前共 28 份 POM；下表由源码声明整理，不包含传递依赖和测试运行结果。

| 模块 | 直接内部依赖 / 聚合职责 |
| --- | --- |
| `sail-admin` | ；聚合：sail-dependencies, sail-common, sail-framework, sail-modules, sail-server, sail-gateway |
| `sail-common` | ；聚合：sail-common-core, sail-common-web, sail-common-test |
| `sail-common-core` | 仅自身契约/基础类型，无内部模块运行依赖 |
| `sail-common-test` | 仅自身契约/基础类型，无内部模块运行依赖 |
| `sail-common-web` | 依赖：sail-common-core |
| `sail-dependencies` | 管理第三方 BOM 与内部模块版本，本身不继承根 POM，避免 BOM 继承循环 |
| `sail-framework` | ；聚合：sail-framework-web, sail-framework-security, sail-framework-mybatis, sail-framework-redis, sail-framework-log, sail-framework-oss |
| `sail-framework-log` | 依赖：sail-common-web |
| `sail-framework-mybatis` | 依赖：sail-common-core |
| `sail-framework-oss` | 依赖：sail-common-core |
| `sail-framework-redis` | 依赖：sail-common-core |
| `sail-framework-security` | 依赖：sail-common-web, sail-framework-redis |
| `sail-framework-web` | 依赖：sail-common-web |
| `sail-gateway` | 仅 POM 设计位置，无网关运行依赖 |
| `sail-file` | ；聚合：sail-file-api, sail-file-server |
| `sail-file-api` | 依赖：sail-common-core |
| `sail-file-server` | 依赖：sail-file-api, sail-framework-security, sail-framework-web, sail-framework-mybatis, sail-framework-log, sail-framework-oss |
| `sail-message` | ；聚合：sail-message-api, sail-message-server |
| `sail-message-api` | 依赖：sail-common-core |
| `sail-message-server` | 依赖：sail-message-api, sail-framework-security, sail-framework-web, sail-framework-mybatis, sail-framework-log, sail-system-api |
| `sail-system` | ；聚合：sail-system-api, sail-system-server |
| `sail-system-api` | 依赖：sail-common-core |
| `sail-system-server` | 依赖：sail-system-api, sail-framework-security, sail-framework-web, sail-framework-mybatis, sail-framework-log |
