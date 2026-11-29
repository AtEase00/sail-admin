# Sail Admin

基于 Spring Boot 4 和 Vue 3 的模块化管理后台，包含用户、角色、菜单权限、部门、字典、系统配置、操作审计、文件、站内消息和定时任务。

## 环境与结构

- 后端：JDK 21、Maven 3.9.11、Spring Boot 4.0.9、MyBatis-Plus、Sa-Token。
- 数据：MySQL 8.4、Redis 7；本地可配置旧版 Redis 兼容模式。
- 前端：Node.js >= 22.15、pnpm 11.28.6、Vue 3、TypeScript、Vite、shadcn-vue。

```text
sail-dependencies/  依赖版本管理
sail-common/        公共模型与工具
sail-framework/     Web、安全、数据库、Redis、日志和对象存储
sail-modules/       system、file、message、job 各业务 API 与 Server
sail-server/        启动入口、配置、基础 SQL 与集成测试
sail-ui/            管理前端
deploy/app/         服务器 Compose、配置模板与运维脚本
scripts/            本地启动与数据库增量脚本
```

后端入口为 `sail.server.SailApplication`，产物为 `sail-server/target/sail-server-1.0.0.jar`。本地端口 8081，生产端口 8080。

## 本地运行

MySQL、Redis 由操作者安装和启动。创建空库 `sail_admin`，人工导入 [base.sql](sail-server/src/main/resources/db/base.sql)。已有库不能重复导入。

修改 [application-local.yaml](sail-server/src/main/resources/application-local.yaml) 中的数据库、Redis、初始管理员、AES 主密钥和存储目录。开发环境直接读取 YAML，不读取 `.env` 或 `SAIL_*` 环境变量。初始管理员只在账号不存在时创建。

PowerShell 7，`JAVA_HOME` 指向 JDK 21：

```powershell
.\mvnw.ps1 '-DskipTests' clean package
.\scripts\run-local.ps1
```

另开终端启动前端：

```powershell
if (-not (Test-Path sail-ui/.env.local)) { Copy-Item sail-ui/.env.example sail-ui/.env.local }
Set-Location sail-ui
corepack pnpm install --frozen-lockfile
corepack pnpm dev --host localhost
```

访问 `http://localhost:5173/auth/sign-in`，使用本地 YAML 中的管理员账号。开发代理目标应为 `http://127.0.0.1:8081`；修改现有 `.env.local` 时保留自己的配置。后端 `sail.websocket.allowed-origins` 须包含实际前端来源。健康检查为 `http://127.0.0.1:8081/actuator/health`。

## 必须保留的约定

- 应用不自动建表或迁移：`spring.sql.init.mode=never`、`spring.quartz.jdbc.initialize-schema=never`。已有库先备份，核对实际结构后人工执行 `scripts/migrations/` 中适用的脚本。
- 业务 Server 通过其他模块的 API 契约调用，禁止跨模块直接访问 Mapper。接口必须执行最终权限和数据范围校验。
- 逻辑删除采用 `deleted=0` 有效、`deleted=id` 删除；关联关系批量写入，保留历史主键。
- 用户凭据独立存于 `sys_user_credential`，使用 BCrypt；AES 主密钥仅用于敏感配置加密。已有密文依赖原主密钥，数据库、文件与密钥须一起备份。
- 本地文件按存储配置编号分目录；切换默认存储不迁移历史文件。公开访问必须显式开启。
- 消息接收范围由用户、部门和角色取并集后排除指定人员；发布前预览，发布后固定接收快照。WebSocket 使用一次性票据，重连后补查消息。
- 定时任务通过 `JobHandler` Bean 扩展，参数不得包含秘密。新任务默认暂停，重试需业务幂等；结果为 UNKNOWN 时先确认旧进程停止及业务结果，再人工解除阻塞。
- 默认关闭第三方组件日志，仅输出 `sail.*` 项目日志；本地 Mapper SQL 经过项目适配器过滤参数和结果。
- 类和方法的重要步骤使用中文注释，遵循现有风格；不使用伪代码、TODO、虚构数据或不相关参数替代缺失值。
- 前端沿用公共组件和全局 Message，页面文案只保留必要字段与操作；详细开发约定见 [sail-ui/AGENTS.md](sail-ui/AGENTS.md)。

登录接口为 `POST /api/system/auth/login`，业务请求使用 `Authorization: Bearer <tokenValue>`。JSON 响应包含 `code/message/data/traceId`；分页从 `page=1` 开始。追踪号保留在响应、日志和诊断信息中。

## 验证

本项目禁止编写和运行测试，验证仅进行静态检查、类型检查、编译及构建；详见 [项目开发技能](.agents/skills/sail-development/SKILL.md)。

```powershell
# 仓库根目录
.\mvnw.ps1 '-Dmaven.test.skip=true' package

# sail-ui 目录
corepack pnpm lint:fix
corepack pnpm build
```

## 部署与运维

部署由操作者执行。服务器使用 Docker Engine、Compose、OpenSSL 和 util-linux；CI 发布还需要 Python 3。将 `deploy/app/` 放到 `/app/`，将后端 JAR、前端 `dist/` 和首次空库用的 `base.sql` 放到 `/app/projects/sailadmin/`。`dist/` 下应直接包含 `index.html`。

```bash
sudo bash /app/projects/sailadmin/manage.sh prepare
sudoedit /app/projects/.env
sudo bash /app/projects/sailadmin/manage.sh check
sudo bash /app/projects/sailadmin/manage.sh init-db
sudo bash /app/projects/sailadmin/manage.sh deploy
```

`prepare` 只生成缺失的密码和密钥；`init-db` 只接受空库，后续发布不再执行。`.env` 中配置 `SAIL_SCHEME` 和 `SAIL_PUBLIC_HOST`；HTTPS 证书放入 `/app/volumes/nginx/certs/fullchain.pem` 与 `privkey.pem`。修改访问来源后执行 `manage.sh switch-origin`。正式入口使用 HTTPS。

数据库、Redis、存储、秘密和备份分别保存在 `/app/volumes/`、`/app/projects/sailadmin/secrets/` 和 `/app/backups/sailadmin/`；不要提交到 Git。MySQL 与 Redis 仅在容器网络内开放，Nginx 代理 `/api/` 和 `/ws/`，不对外开放 `/actuator/`。

更新前执行 `manage.sh backup`。`manage.sh rollback <备份目录名>` 恢复应用和前端，不自动恢复数据库；回滚前确认旧程序兼容现有表结构。恢复数据时使用同一次备份的 SQL、存储、Redis RDB/AOF 与 AES 主密钥。`reset-db --confirm-empty` 仅用于允许丢弃数据的初始化库。

GitHub Actions 默认执行测试与构建；启用仓库变量 `SAIL_DEPLOY_ENABLED=true` 后，`master` 可发布，PR 不部署。`production` 环境配置 `SAIL_DEPLOY_HOST/USER/PORT` 变量及 `SAIL_DEPLOY_SSH_KEY/KNOWN_HOSTS` 秘密。部署账号仅授权执行 `/app/projects/sailadmin/manage.sh release`，脚本和配置保持 root 所有。

## 来源与许可

后端模块划分参考 [RuoYi Office](https://github.com/yuqing2026/ruoyi-office)，前端基于 [shadcn-vue-admin](https://github.com/Whbbit1999/shadcn-vue-admin)。保留 `licenses/ruoyi-office-MIT.txt`、`sail-ui/LICENSE` 及 [前端上游说明](sail-ui/README.upstream.md)。登录背景 GhostFibers 来自 [Vue Bits](https://vue-bits.dev/)，适用 `licenses/vue-bits-LICENSE.md` 中的 MIT + Commons Clause 条款，分发前核对其限制。

接口加密、TOTP 验证器及演示环境的升级步骤见 [安全功能配置说明](docs/security-and-demo.md)。
