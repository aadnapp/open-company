---
description: 运行或询问 Open Company 值班任务（#task-*、晚间盘点、固件构建烧录、GitHub issue 盯盘、发版等）时使用，给出 CodeBuddy Skill 映射与执行约定
alwaysApply: false
enabled: true
---

# 值班任务映射

Kiro 的 `#task-<id>` 在 CodeBuddy 中改为调用 `.codebuddy/skills/task-<id>/SKILL.md`。映射表见根目录 `CODEBUDDY.md`，任务正文仍读 `companies/**/tasks/*.md`，运行适配可读 `.kiro/steering/task-<id>.md`（只读）。

执行约定：

1. 开工前跑 `env -u NODE_OPTIONS ~/.nvm/versions/node/v24.16.0/bin/node scripts/validate-tasks.mjs --check-steering`。
2. 用户没提供 brief 时先问；brief 缺失而任务需要它，记 `waiting` 并停下。
3. `needsOwner: true` 在 CodeBuddy 会话里等价于停下来向用户请示，不自动执行对外写操作。
4. `skill(...)`、`munk_task_publish`、`computer` 场：按各 Skill 中的替代说明处理，不假装具备这些运行时能力。
5. 写本场 `digest.md`；其它写操作必须在任务 `writes` 声明内。
6. 收尾用 `log_activity.py --source codebuddy` 记结果，并核对 `goal.md` / `handoff.md` 是否需要同步。
