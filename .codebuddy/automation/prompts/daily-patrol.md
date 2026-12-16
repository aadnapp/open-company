# CodeBuddy 自动化提示词：晚间进度盘点

仅在 Kiro 的 21:00 cron 不可用、且用户明确要求由 CodeBuddy 顶班时使用；否则不要创建这个自动化，避免和 Kiro 重复盘点。

```text
按 @CODEBUDDY.md 与 @.codebuddy/skills/task-daily-patrol/SKILL.md 执行晚间进度盘点。
工作目录：/home/whole/data/src/open-company/companies/open-source-software/projects/daily-patrol
本场 digest：~/.local/state/open-company/codebuddy-runs/daily-patrol/<YYYYmmdd-HHMMSS>/digest.md（先创建目录）
无人值守规则：
1. 没有人可以回答。凡需用户确认的地方，把原因和待人执行的完整命令写进 digest，并单独写一行 needsOwner: true，然后收工。
2. 不改 .kiro/、scripts/cron/ 或 Kiro 采集脚本；不改公司级 AGENTS.md（只写候选）。
3. 做不了的步骤记 blocked 并写明原因，不伪造进度。
4. 用 log_activity.py --source codebuddy --role 晚间复盘 记 start/done/waiting/blocked。
5. 收尾重建 ~/.local/state/open-company/report/index.html。
```

CodeBuddy 自动化本身没有 guard、防重入或 needsOwner 协议；上面第 1 条是约定，需要 Hook 或脚本另行核对才能变成强制拦截。当前 Kiro cron 已有这些护栏，不重复实现。
