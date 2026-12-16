---
name: task-issue-closeout
description: 运行新版本发布后回帖关单任务；用户提到 #task-issue-closeout、发布后回帖或关闭 Issue 时使用。
---

# 新版本发布后回帖关单（CodeBuddy 适配）

1. 任务原文 `companies/open-source-software/products/open-compare/projects/github/tasks/issue-closeout.md` 是唯一来源；运行适配读 `.kiro/steering/task-issue-closeout.md`（只读）。
2. 工作目录：`companies/open-source-software/products/open-compare/projects/github`。brief 必须写清版本号、Issue 编号和回帖正文。
3. 回帖、关单一律走 `node guards/gh.mjs`，回帖后复核作者；不要用个人 `gh` 登录。
4. 对外可见操作：执行前必须向用户确认 brief 点名的 Issue 列表；`needsOwner: true` 改为在对话里请示。
5. 用 `log_activity.py --source codebuddy --kind waiting|done|blocked "<一句话>"` 记进展；未确认前不发帖、不关单。
