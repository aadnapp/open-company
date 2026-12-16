---
name: task-github-issue-pr-actions
description: 运行 OpenCompare GitHub Issue 与构建报错盯盘任务；用户提到 #task-github-issue-pr-actions、GitHub 盯盘或 issue/PR 事件处理时使用。
---

# GitHub Issue 与构建报错盯盘（CodeBuddy 适配）

1. 任务原文 `companies/open-source-software/products/open-compare/projects/github/tasks/github-issue-pr-actions.md` 是唯一来源；运行适配读 `.kiro/steering/task-github-issue-pr-actions.md`（只读）。
2. 工作目录：`companies/open-source-software/products/open-compare/projects/github`。本产品只作参考模板，不实际运营；手动触发时仍按任务原文执行。
3. 预检：先运行 `node guards/github-sentinel.mjs`。退出码 0 = 有新事件继续；1 = 无新事件直接收工；2 = 脚本出错向用户报告。
4. 对外写操作一律走 `node guards/gh.mjs`，不用个人 `gh` 登录；回帖、关单前仍按公司准则向用户确认。
5. `needsOwner: true` 改为在对话里请示；做不了的步骤记 blocked，不伪造结果。
6. 用 `log_activity.py --source codebuddy --kind start|progress|done|blocked|waiting "<一句话>"` 记进展；角色按活动日志规则选。
