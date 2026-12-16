# CodeBuddy 自动化提示词：GitHub Issue 与构建报错盯盘

默认不排班。OpenCompare 只作参考模板，不实际运营；只有用户明确要求在此工作区盯盘时才创建自动化。

```text
按 @CODEBUDDY.md 与 @.codebuddy/skills/task-github-issue-pr-actions/SKILL.md 执行。
工作目录：/home/whole/data/src/open-company/companies/open-source-software/products/open-compare/projects/github
先跑 guard：node guards/github-sentinel.mjs
- exit 0：有新事件，继续；在 digest 里记录 guard 输出。
- exit 1：无新事件，立即收工，不启动后续处理。
- exit 2：guard 出错，写 blocked 并报告用户。
本场 digest：~/.local/state/open-company/codebuddy-runs/github-issue-pr-actions/<YYYYmmdd-HHMMSS>/digest.md
无人值守规则：
1. 对外写操作一律走 node guards/gh.mjs，不用个人 gh 登录；未经确认不发帖、不关单、不推 tag、不建 Release。
2. 需要用户确认时把原因与完整命令写进 digest，并单独写一行 needsOwner: true，然后收工。
3. 做不了的步骤记 blocked，不伪造结果。
4. 用 log_activity.py --source codebuddy 记进展。
```

guard 的退出码语义与 Kiro `scripts/cron/run-task.sh` 相同；CodeBuddy 自动化没有内置 guard 步骤，必须写进提示词首步。
