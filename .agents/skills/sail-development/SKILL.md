---
name: sail-development
description: Apply Sail Admin project development and verification constraints when changing frontend or backend source, build configuration, or project skills in this repository.
---

# Sail Admin 开发规则

## 数据库结构变更

- 当前项目处于开发阶段且尚未上线。数据库结构或初始化数据发生变更时，直接更新 `sail-server/src/main/resources/db/base.sql`，始终保证该文件反映当前完整、最新的数据库基线。
- 禁止新增或编写数据库迁移脚本、增量升级脚本及同类 SQL 脚本；不得把本应纳入最新基线的变更留给后续迁移执行。
- 修改数据库相关代码时，同步核对并更新 `base.sql` 中对应的表、字段、索引、约束和必要的初始化数据，确保新建数据库可按该基线完整初始化。

## 数值类型与 JSON 契约

- 按字段语义和取值范围选择数值类型，不要把所有数值或整数统一声明为 Long：主键、关联编号、时间戳及可能超出 32 位范围的累计数使用 Long；有明确边界的小型计数、状态码、页码和每页条数使用 Integer/int。
- 当前后端 Long/long 会以十进制字符串序列化给前端；前端类型必须与实际 Java 字段类型及 JSON 契约一致。分页总数使用 Long/string，页码与每页条数使用 Integer/int/number。

## Markdown 文档约束

- 除非用户明确要求创建或修改 Markdown 文档，否则不得新增、修改、恢复或生成 `.md` 文档；不要为了说明实现、配置、部署或验证过程而自行编写文档。
- 用户明确要求删除文档时，删除其指定的文档；不得顺带改动其他 Markdown 文件。
- 本规则不阻止用户明确要求更新开发 skill 或其他 Markdown 规则文件。

## 禁止测试（用户明确要求，项目强制约定）

- 禁止新增、修改、恢复或运行任何测试代码，包括 Java 测试类、单元测试、集成测试、组件测试、端到端测试、测试夹具及测试专用辅助代码。
- 禁止安装或重新引入测试框架、测试依赖、测试命令、覆盖率配置及 CI 测试步骤。
- 核心逻辑、公共组件、缺陷修复和重构均遵循本规则；不得因其他技能或旧文档建议而补写测试。
- 只有用户明确变更此规则后才能调整测试政策；不能自行假定存在例外。

## 允许的验证

- 前端：源码审查、静态检查、类型检查、执行 pnpm lint:fix 和 pnpm build。
- 后端：源码审查、静态检查、编译及打包；Maven 使用 -Dmaven.test.skip=true，跳过测试编译与执行。
- 完成后如实说明实际执行的检查及其结果，不将编译或构建成功表述为测试通过。
