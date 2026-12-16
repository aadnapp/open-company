---
name: task-release-batch
description: 运行每日定时发版任务；用户提到 #task-release-batch、发版、推 tag 或创建 Release 时使用。
---

# 每日定时发版（CodeBuddy 适配）

1. 任务原文 `companies/open-source-software/products/open-compare/projects/github/tasks/release-batch.md` 是唯一来源；运行适配读 `.kiro/steering/task-release-batch.md`（只读）。
2. 工作目录：`companies/open-source-software/products/open-compare/projects/github`；代码仓为 OpenCompare 的 main 分支。本产品只作参考模板，不实际运营。
3. 推 tag、创建 Release 属高风险操作：执行前必须向用户确认具体版本与操作；未确认前只给出待执行的 git 命令。
4. `munk_task_publish` 无对应工具，改为给出命令并请用户确认；对外写操作走 `node guards/gh.mjs`；`needsOwner: true` 改为在对话里请示。
5. 用 `log_activity.py --source codebuddy --kind waiting|done|blocked "<一句话>"` 记进展；未获确认不得推 tag、建 Release 或发贴。
