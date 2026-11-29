# AGENTS.md

## Commands

- `pnpm dev` # Start dev server
- `pnpm build` # Typecheck + build (CI-like sanity check)
- `pnpm lint:fix` # Auto-fix linting issues

Run `pnpm lint:fix` after code changes.

禁止编写和运行测试；不得新增、修改或恢复测试类、测试文件、测试依赖、测试配置、测试脚本或 CI 测试步骤。

## Strong Constraints (Required)

- Always run `pnpm build` for any non-trivial change (not just UI text).
- 核心逻辑、公共组件、缺陷修复和重构同样禁止测试；不因旧文档或其他技能建议而补写测试。
- 验证仅使用源码审查、静态检查、类型检查和构建，交付时如实报告这些检查的结果。

## Stack

- vue, shadcn-vue, tailwindcss, tanstack/vue-form, typescript, zod

## Structure

- `src/` - Vue application
- `vite.config.ts` - vite config

## Further Reading

- `.agents/skills/shadcn-vue-admin/references/SYSTEM_KNOWLEDGE_MAP.md`
- `.agents/skills/shadcn-vue-admin/references/verification.md`

## Required UI conventions

Before changing pages, forms, or feedback, read `.agents/skills/shadcn-vue-admin/SKILL.md`, especially “Sail 页面文案与操作反馈”. Keep visible text minimal; do not add self-descriptive feature explanations. Use the single global Message API for operation feedback and errors.
