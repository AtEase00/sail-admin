# Sail Admin 项目约定

- 本仓库前后端开发遵循 [.agents/skills/sail-development/SKILL.md](.agents/skills/sail-development/SKILL.md)。
- 禁止新增、修改、恢复或运行测试代码，包括测试类、单元测试、集成测试、组件测试和端到端测试；禁止重新引入测试依赖、测试脚本、测试配置或 CI 测试步骤。
- 验证仅使用源码审查、静态检查、类型检查、编译和构建；不得以核心逻辑变更、覆盖率或其他技能建议为由编写或运行测试。
- 前端同时遵循 [sail-ui/AGENTS.md](sail-ui/AGENTS.md)。后端构建必须跳过测试编译与执行。
