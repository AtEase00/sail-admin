# Sail Admin

Sail Admin 是一套企业内部用的管理后台。管理员在这里管账号、部门和权限，也可以发站内消息、管文件、看扫码收款。普通同事登录后，只能看到自己被授权的菜单和数据。

前后端都在这个仓库里：后端是 Java，前端是 Vue。在自己电脑上可以跑起来做开发和验证。微信支付、支付宝、MinIO、阿里云 OSS 要填真实账号才能联调，没有商户资料时，支付页面只能看配置和记录。

**想直接动手：** [在自己电脑上跑](#在自己电脑上跑) · [部署到服务器](#部署到服务器)

## 能做的事

### 账号、组织和权限

登录后可以维护用户、角色、部门、岗位、字典和系统参数。角色页面上勾选能看的菜单和能点的按钮，并规定这个角色能看到多少数据：全部、指定部门、本部门、本部门及下级，或仅本人。

没权限的菜单，侧栏里不出现。接口还会再查一次，不能靠改前端地址绕过去。连续登录失败会锁账号，管理员也可以把某个会话踢下线。登录和关键操作会留审计记录。

### 站内消息

可以存草稿、套模板、写富文本，并带上只有收件人能打开的附件。接收范围按部门、角色等来圈，也能排除个别人。发布前能看到实际会发给多少人，可以马上发，也可以定时发。

对方在线时，右上角会收到提醒；断线没关系，收件箱在数据库里，下次打开还能看到。需要当公告的消息会在页面上弹出来。发布记录里能看到送达、已读和确认，也可以导出、撤回、归档，失败的可以重试。

### 文件

有权限的人可以上传、预览、下载和删除。图片全屏看；PDF、Word、Excel、Markdown 按各自的格式打开。普通文件默认是私有的，只有上传时勾成公开的才能匿名访问。单个文件最大 20 MiB。

存储可以配多套：本机磁盘、MinIO、阿里云 OSS。新上传的文件进你选中的那一套默认存储。换默认存储不会把旧文件搬走，旧文件仍从当初那套配置里读。

### 扫码收款

支持微信 Native 和支付宝当面付：下单、查单、关掉未支付的单、整单退款。回调会先验签。网络抖动时有定时补偿，支付结果会记下来，业务侧用 `PaymentEventHandler` 按事件编号消费，重复通知不会处理两次。

金额单位是人民币的「分」。钱包、分账、部分退款这次没有做。没有真实商户号时，不能完成真实付款。

### 定时任务

用 Cron 或固定间隔跑任务，可以启用、停用、立刻执行一次，并查看每次的执行记录。失败会有限重试。任务存在 MySQL 里（Quartz JDBC）。装好之后默认没有启用中的任务。这不是一套跨应用的调度平台。

### 个人使用

右上角进「个人中心」，可以看自己的组织和账号资料，改昵称和密码。界面有中文和英文，手机上侧栏会收成抽屉。弹窗可以拖动，也可以全屏。

一个人从头用起来，大致是：初始化管理员 → 建部门、岗位和用户 → 给角色配菜单和数据范围 → 业务人员上传文件或发消息 → 在工作台、消息回执和操作审计里看结果。支付可以后接，挂到具体业务订单上。

## 技术栈

| | |
| --- | --- |
| 后端 | JDK 21、Spring Boot 4.0.9、Maven 3.9.11、MyBatis-Plus 3.5.18、Sa-Token 1.46.0 |
| 数据 | MySQL 8.4、Redis 7。开发环境可以开旧版 Redis 兼容 |
| 前端 | Vue 3、TypeScript、Vite 8、Tailwind CSS 4、shadcn-vue、Pinia。Node.js >= 22.15，pnpm 11.28.6 |

后端是一个进程，入口 `sail.server.SailApplication`，打出来的包是 `sail-server/target/sail-server-1.0.0.jar`。开发时监听 **8081**，生产镜像里监听 **8080**。数据库存业务数据；Redis 存登录会话、一次性票据和实时通知。`sail-gateway` 只留了目录，现在不用单独启动。

模块怎么拆、权限和支付在边界上怎么处理，见 [架构说明](docs/architecture.md)。

```text
sail-admin/
├── sail-dependencies/     依赖版本
├── sail-common/           公共工具
├── sail-framework/        Web、安全、MyBatis、Redis、日志、对象存储
├── sail-modules/          系统、消息、文件、支付、定时任务
├── sail-server/           启动入口、环境配置、基础 SQL
├── sail-gateway/          预留，当前不部署
├── sail-ui/               管理前端
├── scripts/               本地启动、已有库的增量 SQL
├── deploy/app/            拷到服务器 /app 的 Compose 和脚本
├── docs/                  接口和架构说明
└── mvnw.ps1               固定使用 Maven 3.9.11
```

## 在自己电脑上跑

在仓库根目录用 PowerShell 7。MySQL 和 Redis 要自己装好、自己启动。程序不会建库，也不会自动导 SQL。

先准备好这些：

- JDK 21，并且 `JAVA_HOME` 指向它
- PowerShell 7
- 一个空的 MySQL 库，名叫 `sail_admin`（目标版本 MySQL 8.4；别的版本要自己试过才算数）
- Redis（目标版本 7）

**1. 只在全新空库里导入基础表**

导入 [`base.sql`](sail-server/src/main/resources/db/base.sql)。里面有 41 张表，以及基础角色、权限、配置和一套默认的本地存储。

已经有数据的库不要再导这个文件，按[数据库升级](#数据库升级)处理。应用配置了 `spring.sql.init.mode=never`，启动时不会建表。

**2. 改本地配置**

打开 [`application-local.yaml`](sail-server/src/main/resources/application-local.yaml)，把 MySQL、Redis、初始管理员、AES 主密钥、本地存储目录改成你自己的。开发配置只读这个 YAML，不读 `.env`，也不读 `SAIL_*` 环境变量。

里面的初始管理员只在这个账号还不存在时创建，不会覆盖已经改过的密码。

**3. 启动后端**

```powershell
.\mvnw.ps1 '-Dmaven.test.skip=true' clean package
.\scripts\run-local.ps1
```

第一次跑 `mvnw.ps1` 会下载 Maven 3.9.11。启动脚本把 JVM 时区设成 `Asia/Shanghai`。这次只想用某个 JDK 时：

```powershell
.\scripts\run-local.ps1 -JavaHome 'C:\path\to\jdk-21'
```

Windows 上如果 JAR 正被占用，先停掉旧进程再打包。

**4. 另开一个终端，启动前端**

```powershell
if (-not (Test-Path sail-ui/.env.local)) { Copy-Item sail-ui/.env.example sail-ui/.env.local }
Set-Location sail-ui
corepack pnpm install --frozen-lockfile
corepack pnpm dev --host localhost
```

示例配置把接口代理到 `http://127.0.0.1:8081`。页面在 `http://localhost:5173`，`/api` 和 `/ws` 会转到后端。如果你已经有自己的 `.env.local`，先看一眼代理地址，别直接覆盖。改完环境文件要重启 Vite。浏览器实际打开的地址，还要和后端的 `sail.websocket.allowed-origins` 对得上，不然消息连不上。

**5. 登录**

打开 `http://localhost:5173/auth/sign-in`。用户名和首次密码在本地 YAML 的 `sail.bootstrap` 里。

后端健康检查：`http://127.0.0.1:8081/actuator/health`，正常返回 `UP`。

登录接口是 `POST /api/system/auth/login`。之后的请求带 `Authorization: Bearer <tokenValue>`。普通接口的 JSON 是 `code`、`message`、`data`、`traceId`，列表从 `page=1` 开始。字段和权限的完整说明在[接口文档](docs/api.md)。文档里的示例地址要改成你本机实际端口。

本机如果同时开着 IDE 里的后端和旧 JAR，先确认前端代理指的是哪一个。两个进程连同一个库时，后台任务会跑两份。

## 配置

| 环境 | 文件 | 怎么用 |
| --- | --- | --- |
| 开发 | `sail-server/src/main/resources/application-local.yaml` | 默认就是这个 |
| 测试 | `sail-server/src/test/resources/application-test.yaml` | 只在跑测试时用，不会打进生产包 |
| 生产 | `sail-server/src/main/resources/application-prod.yaml` | 要显式打开。仓库里的是空模板，不能直接拿去上线 |

有三件事后面改起来很痛：

- **AES 主密钥**（`sail.security.master-key`）用来加密支付和存储的密钥。已经产生密文之后，不能直接换成另一把，否则旧配置解不开。换之前先把数据库、文件和这把密钥一起备份。
- **用户密码**在 `sys_user_credential` 里，是 BCrypt，和上面这把 AES 密钥无关。
- **本地文件**默认写到 `./storage/<存储配置编号>/`。切换默认存储不移动旧文件。

站点名称、登录失败几次会锁账号，这些和支付、存储的密钥是分开配的。逻辑删除的约定：`deleted=0` 表示还在，删掉时写成这一行自己的 `id`。

## 数据库升级

[`base.sql`](sail-server/src/main/resources/db/base.sql) 只给空库用，里面已经是当前结构。已有的库先备份，看实际缺哪几张表、哪几列，再只跑缺的那一份脚本，而且只跑一次。MySQL 的 DDL 失败了不能靠「再执行一遍整个文件」补救，先看库现在长什么样。

| 脚本 | 什么时候用 |
| --- | --- |
| [`20261103-job-scheduler.sql`](scripts/migrations/20261103-job-scheduler.sql) | 还没有定时任务和 Quartz 的表 |
| [`20261104-merge-workflow-pages.sql`](scripts/migrations/20261104-merge-workflow-pages.sql) | 消息和定时任务已经迁过，要把「发布消息」「执行记录」收进对应工作流。原有权限和角色授权会保留 |
| [`20261101-role-remark.sql`](scripts/migrations/20261101-role-remark.sql) | `sys_role` 还没有 `remark` |
| [`20261101-admin-management.sql`](scripts/migrations/20261101-admin-management.sql) | 旧库缺字典类型、审计扩展或菜单图标 |
| [`20261101-message-center.sql`](scripts/migrations/20261101-message-center.sql) | 还没有消息发布任务、接收快照这些表 |
| [`20261101-message-preview.sql`](scripts/migrations/20261101-message-preview.sql) | 消息中心已经升过，但还没有弹窗公告的字段 |

这些脚本不是「从任意旧版本挨个跑一遍」的升级器。更老的库如果密码还在 `sys_user` 里，要先做凭据分表，仓库里没有这份迁移脚本，靠上表解决不了。

升级前备份数据库、存储目录和 AES 主密钥。

## 开发和自测

```powershell
# 仓库根目录
.\mvnw.ps1 test
.\mvnw.ps1 '-DskipTests' package

# sail-ui 目录
corepack pnpm lint
corepack pnpm test:run
corepack pnpm build
```

`-Dmaven.test.skip=true` 连测试代码都不编译，只为了快点出包。`-DskipTests` 仍会编译测试。前端 `build` 会先做 `vue-tsc` 类型检查。

仓库里有自动测试和本地页面验收记录。真实的微信/支付宝交易、MinIO、阿里云 OSS，以及正式环境的 MySQL 8.4 / Redis 7，还需要各自再验一遍。

## 部署到服务器

目标机器是 Debian 或 Ubuntu，x86_64。服务器上只装 Docker。MySQL 8.4、Redis 7、Nginx 和后端都由 [Compose](deploy/app/projects/compose.yaml) 拉起来。Java 运行时在镜像里（`eclipse-temurin:21-jre-jammy`），不用在机器上装 JDK、Maven、Node.js。

公网 IP 或域名都可以先用 HTTP 打开。HTTP 下账号和密码是明文传输的，防火墙里应只放行管理人员的来源 IP，不要把它当成正式入口。要加密再上 HTTPS。

### 服务器上的目录

把仓库的 `deploy/app/` 拷到目标机的 `/app/`。这个目录里是配置和脚本。数据、证书、密钥、JAR 和前端文件留在服务器上，不要提交到 Git。

```text
/app
├── docker/daemon.json                 Docker 数据目录样例，指向 /app/data
├── data/                              镜像、容器、运行日志
├── projects/
│   ├── .env                           用 http 还是 https，以及对外的 IP 或域名
│   ├── compose.yaml
│   ├── nginx/                         入口和反代
│   ├── mysql/conf.d/
│   ├── redis/                         配置；密码在 redis/secrets/
│   └── sailadmin/
│       ├── sail-server-1.0.0.jar      本地打好后上传
│       ├── dist/                      前端构建结果，里面直接是 index.html
│       ├── base.sql                   只有第一次初始化空库才需要
│       └── secrets/                   AES 主密钥、管理员首次密码
├── volumes/
│   ├── mysql/data/
│   ├── redis/data/                    dump.rdb 和 appendonlydir/ 要整套留着
│   ├── nginx/certs/                   只有 HTTPS 才放 fullchain.pem、privkey.pem
│   └── sailadmin/storage/             用户上传的文件
├── logs/
└── backups/sailadmin/
```

MySQL 和 Redis 不映射到宿主机端口，只有后端能连到它们。Nginx 对外：HTTP 模式用 80，HTTPS 模式把 80 跳到 443。`/api/` 和 `/ws/` 原样转到后端 8080。`/actuator/` 不对公网开放。

Redis 7 的 AOF 是一个目录里的多份文件。恢复时要用同一次备份里的 `appendonlydir/`，不要把不同时间的 AOF 和 `dump.rdb` 拼在一起。

### 装 Docker

新机器按 [Debian](https://docs.docker.com/engine/install/debian/) 或 [Ubuntu](https://docs.docker.com/engine/install/ubuntu/) 的官方步骤，装上 Docker Engine、`docker-buildx-plugin`、`docker-compose-plugin`，另外还要有 `openssl` 和 `util-linux`。装完确认：

```bash
sudo docker compose version
```

机器上如果已经有 Docker，先看现有的 `/etc/docker/daemon.json` 和数据目录，不要直接覆盖。全新环境、且这个文件还不存在时，用仓库里的样例，把数据根目录指到 `/app/data`：

```bash
sudo install -D -m 0644 /app/docker/daemon.json /etc/docker/daemon.json
sudo systemctl restart docker
sudo docker info --format '{{.DockerRootDir}}'
```

最后一行应是 `/app/data`。

### 第一次上线

**1. 在自己电脑上打包**（PowerShell 7，JDK 21，Node.js >= 22.15）

生产前端走同源的 `/api`。`SAIL_BACKEND_URL` 只给开发时代理用。

```powershell
.\mvnw.ps1 '-DskipTests' package
Push-Location sail-ui
corepack pnpm install --frozen-lockfile
$env:VITE_SERVER_API_URL = ''
$env:VITE_SERVER_API_PREFIX = '/api'
corepack pnpm build
Pop-Location
tar -czf sailadmin-deploy.tar.gz -C deploy/app .
tar -czf sailadmin-dist.tar.gz -C sail-ui/dist .
```

**2. 传到服务器的 `/tmp/`**

把 `$Server` 换成你的 SSH 地址。`base.sql` 只在第一次建空库时传。以后更新只传有变化的 JAR、前端包，以及确实要执行的增量 SQL。服务器不需要拉源码。

```powershell
$Server = '<SSH用户>@<服务器地址>'
scp .\sailadmin-deploy.tar.gz "${Server}:/tmp/"
scp .\sailadmin-dist.tar.gz "${Server}:/tmp/"
scp .\sail-server\target\sail-server-1.0.0.jar "${Server}:/tmp/"
scp .\sail-server\src\main\resources\db\base.sql "${Server}:/tmp/"
```

**3. 解压部署包，生成密码和密钥**

```bash
sudo mkdir -p /app
sudo tar -xzf /tmp/sailadmin-deploy.tar.gz -C /app
sudo bash /app/projects/sailadmin/manage.sh prepare
sudoedit /app/projects/.env
```

`prepare` 只在文件还不存在时生成这些东西：MySQL 的 root 和业务账号密码、Redis 密码、32 字节 AES 主密钥、管理员首次密码，以及对应目录。再跑一次不会更换它们。

然后在 `/app/projects/.env` 里选定一种访问方式。`SAIL_PUBLIC_HOST` 只填 IP 或域名，不要带 `http://` 和端口。

| 怎么访问 | `SAIL_SCHEME` | `SAIL_PUBLIC_HOST` | 证书 |
| --- | --- | --- | --- |
| 公网 IP | `http` | 这台机器的公网 IPv4 | 不用 |
| 域名，先不加密 | `http` | 实际域名 | 不用 |
| 域名 HTTPS | `https` | 实际域名 | 要，放到下面说的路径 |

管理员首次密码在 `/app/projects/sailadmin/secrets/admin_password`。登录后马上改掉。以后重启不会把它改回去。

**4. 放上 JAR、前端和基础 SQL**

`dist` 解压之后，`index.html` 应该直接在 `dist/` 下面，不要再套一层 `dist/dist/`。JAR 如果已经在目标位置，不必再拷一次。

```bash
sudo install -d -m 0755 /app/projects/sailadmin/dist
sudo install -m 0644 /tmp/sail-server-1.0.0.jar /app/projects/sailadmin/sail-server-1.0.0.jar
sudo install -m 0644 /tmp/base.sql /app/projects/sailadmin/base.sql
sudo tar -xzf /tmp/sailadmin-dist.tar.gz -C /app/projects/sailadmin/dist
```

**5. 检查、建库、启动**

```bash
sudo bash /app/projects/sailadmin/manage.sh check
sudo bash /app/projects/sailadmin/manage.sh init-db
sudo bash /app/projects/sailadmin/manage.sh deploy
sudo docker compose --env-file /app/projects/.env -f /app/projects/compose.yaml ps
sudo docker compose --env-file /app/projects/.env -f /app/projects/compose.yaml logs --tail=200 sailadmin nginx
```

`check` 看目录、密钥和 `.env`。HTTPS 时还会看证书域名、有效期和私钥是否配对。`init-db` 先拉起 MySQL 和 Redis，并且只往空库导入 `base.sql`。失败后库里可能已经有半截表，不要直接再跑一遍。`deploy` 用上传的 JAR 打出一个带 JRE 21 的镜像，先起后端，再起 Nginx。第一次不要单独先起 Nginx。

浏览器打开 `<SAIL_SCHEME>://<SAIL_PUBLIC_HOST>/`。进来后看一遍登录、权限、发消息、断线重连、上传和预览。支付和云存储的公网回调，要等有 HTTPS 域名和真实商户资料再联调。

生产配置在 [`application-prod.yaml`](deploy/app/projects/sailadmin/application-prod.yaml)。数据库和 Redis 用 Compose 内部的主机名，密码从 Docker secrets 注入。WebSocket 允许的来源由 `SAIL_SCHEME` 和 `SAIL_PUBLIC_HOST` 拼出来，所以改了对外地址之后要重建后端和 Nginx。密钥、密码、证书和 `/app/projects/.env` 都不要提交到 Git。

`prepare` 还会把 MySQL 配置改成 `0644`。权限太宽时 MySQL 会直接忽略这份配置。改过权限后，已经在跑的 MySQL 容器要重启才读得到。

### 中文变成乱码、而且库可以清空时

旧配置如果因为权限太宽被 MySQL 忽略，种子数据里的中文可能已经是乱码。先确认库里没有要留的业务数据。更新部署包、确认 `/app/projects/sailadmin/base.sql` 是对的，然后：

```bash
sudo bash /app/projects/sailadmin/manage.sh prepare
sudo bash /app/projects/sailadmin/manage.sh reset-db --confirm-empty
```

这条命令会先备份当前库、Redis 和上传文件，然后删掉并重建 **只有 `sail_admin` 这一个库**，用 utf8mb4 重新导入基础 SQL，清掉这台 Redis 的 0 号库，再启动应用。有需要保留的数据时不要用。做完重新登录，看岗位名称和菜单中文是否正常。

### 用 GitHub Actions 部署

推到 `master` 会跑测试并打包前后端。仓库变量 `SAIL_DEPLOY_ENABLED=true` 时，打包成功就更新服务器。Pull Request 只测试和打包，不部署。

新服务器先按上面的[第一次上线](#第一次上线)准备好。本地那一步的打包，可以改用 Actions 产物 `sailadmin.tar.gz`。然后把新版 [manage.sh](deploy/app/projects/sailadmin/manage.sh) 上传到 `/tmp/manage.sh`：

```bash
sudo install -o root -g root -m 0755 /tmp/manage.sh /app/projects/sailadmin/manage.sh
sudo visudo -f /etc/sudoers.d/sailadmin-ci
```

服务器要有 `python3`，并允许 GitHub 的 runner SSH 进来。把专用公钥放进部署账号的 `authorized_keys`。sudoers 里加一行，把 `sail-deploy` 换成实际账号。这个账号只能跑发布，脚本和配置仍归 root：

```sudoers
sail-deploy ALL=(root) NOPASSWD: /app/projects/sailadmin/manage.sh release
```

在 GitHub 的 **Settings → Environments → production** 填写：

| 类型 | 名称 | 填什么 |
| --- | --- | --- |
| Variable | `SAIL_DEPLOY_HOST` | SSH 地址 |
| Variable | `SAIL_DEPLOY_USER` | SSH 账号 |
| Variable | `SAIL_DEPLOY_PORT` | SSH 端口，默认 `22` |
| Secret | `SAIL_DEPLOY_SSH_KEY` | 不需要交互输入的 SSH 私钥 |
| Secret | `SAIL_DEPLOY_KNOWN_HOSTS` | 核对过的主机公钥。不是 22 端口时写成 `[地址]:端口` |

再到 **Settings → Secrets and variables → Actions → Variables**，加上 `SAIL_DEPLOY_ENABLED=true`。打开 **Actions → Sail Admin CI/CD → Run workflow**，选 `master`。`deploy` 成功后，打开站点看登录页。

这次改动如果带数据库变更，先按[数据库升级](#数据库升级)在服务器上执行增量 SQL，再发版。应用起不来或健康检查失败时，脚本会试着切回上一版应用。

### 换成域名，或打开 HTTPS

三种入口选一种。切换只重建后端和 Nginx，不重新导库，也不用重新打包。浏览器会把它当成另一个网站，需要重新登录。

只是把 IP 换成域名、仍然走 HTTP：DNS 的 A 记录指向这台机器，确认解析生效、80 端口放行。`.env` 保持 `SAIL_SCHEME=http`，把 `SAIL_PUBLIC_HOST` 改成域名，然后：

```bash
sudo bash /app/projects/sailadmin/manage.sh check
sudo bash /app/projects/sailadmin/manage.sh switch-origin
```

打开 `http://<域名>/`。消息连接是同域名的 `ws://`。HTTP 不加密。

从域名改回 IP 也是这两条命令，`.env` 改回 `SAIL_SCHEME=http` 和公网 IPv4。

以后要上 HTTPS：先拿到这张域名的证书，放好，并在防火墙放开 443。

```bash
sudo install -m 0644 /实际证书链文件路径 /app/volumes/nginx/certs/fullchain.pem
sudo install -m 0600 /实际私钥文件路径 /app/volumes/nginx/certs/privkey.pem
```

`.env` 改成 `SAIL_SCHEME=https`、`SAIL_PUBLIC_HOST=<域名>`，再跑上面的 `check` 和 `switch-origin`。然后看 `https://<域名>/` 的登录和接口，以及 `wss://<域名>/ws/messages`。支付回调这类外部地址也要改成新域名。80 端口的访问会被跳到 443。

### 以后更新、以及回滚

更新前先备份：

```bash
sudo bash /app/projects/sailadmin/manage.sh backup
```

脚本会暂停入口和后端写入，导出 MySQL，停掉 Redis 后复制整套 RDB/AOF、上传文件、当前 JAR、`dist/`、密钥和配置，放到 `/app/backups/sailadmin/<备份目录名>/`，然后把服务拉起来。备份目录里有密码和密钥，只给 root 看，并另外拷到别的机器上。恢复要定期演练一次，不要等出事才第一次试。

本地重新打包有变化的部分，传到 `/tmp/`。替换文件前先停 Nginx 和后端，避免浏览器拿到一半新、一半旧的页面：

```bash
sudo docker compose --env-file /app/projects/.env -f /app/projects/compose.yaml stop nginx sailadmin
sudo install -m 0644 /tmp/sail-server-1.0.0.jar /app/projects/sailadmin/sail-server-1.0.0.jar
sudo tar -xzf /tmp/sailadmin-dist.tar.gz -C /app/projects/sailadmin/dist
sudo bash /app/projects/sailadmin/manage.sh check
sudo bash /app/projects/sailadmin/manage.sh deploy
```

只改了一侧，就删掉另一侧那行。`deploy` 不会再跑 `init-db`。这次如果改了表结构，按[数据库升级](#数据库升级)先执行对应脚本。

要退回某个备份：

```bash
sudo bash /app/projects/sailadmin/manage.sh rollback <备份目录名>
```

脚本会先留下当前状态，再恢复那次备份的 JAR 和 `dist`，并重建容器。它不会自动恢复数据库。退回之前要确认旧程序还认得现在的表结构。

真的要把数据也退回去时，先停写，再把同一次备份里的 SQL、上传文件、Redis 目录和 AES 主密钥一起恢复。那个时间点之后写入的内容会丢掉。

## 代码从哪来

- 后端的模块划分参考了 [RuoYi Office](https://github.com/yuqing2026/ruoyi-office) 的 `master-jdk17`（提交 `ad56d726368d8c321644d47898a76d3e86f1b548`）。业务是按本项目的范围重写的。上游 MIT 文本在 `licenses/ruoyi-office-MIT.txt`。
- 前端基于 [shadcn-vue-admin](https://github.com/Whbbit1999/shadcn-vue-admin) 的 `main`（快照 `31a71ec84d8154486f32755a9e2ab761031a242c`）。上游说明在 `sail-ui/README.upstream.md`。`sail-ui/LICENSE` 保留了 `Copyright (c) 2024 Whbbit1999` 和 MIT 原文，分发时要带上。
- 登录页背景 GhostFibers 来自 [Vue Bits](https://vue-bits.dev/)，版权 David Haz（2025），协议是 **MIT + Commons Clause License Condition v1.0**，原文在 `licenses/vue-bits-LICENSE.md`。可以放在这个应用里用，但不能单独把这个组件拿去卖、再许可或再分发。如果要把本仓库当成框架或模板对外发，先核对这份授权。背景用到的 `ogl` 遵循它自己的许可证。
- 文件预览用了 PDF.js（Apache-2.0）、Mammoth（BSD-2-Clause）、ExcelJS（MIT）、Marked（MIT）、Apache POI（Apache-2.0）、vue-easy-lightbox（MIT）。富文本是 Tiptap（MIT）。Spring、MyBatis-Plus、Sa-Token 以及支付、对象存储的 SDK 各随其发布包。对外发行前，按最终依赖清单再对一遍版权、许可证和 NOTICE。

## 还想看细节

- [接口文档](docs/api.md)
- [架构说明](docs/architecture.md)
- [本地配置里的账号、密码和凭据迁移](docs/local-setup.md)
- [定时任务怎么用、怎么运维](docs/job-scheduler.md)
- [消息连不上时怎么区分实时通道和补读](docs/message-connection-diagnosis-20261103.md)
