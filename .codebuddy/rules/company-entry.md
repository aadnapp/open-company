---
alwaysApply: true
enabled: true
---

# CodeBuddy 开工约束

根目录 `AGENTS.md` 与 `CODEBUDDY.md` 已把公司准则入口注入上下文；每次任务先按其中的路径读取源文件，源文件唯一，不复制准则正文。

- 缺省只读；写权限按任务 frontmatter 的 `writes` 声明。
- 推 tag、发 Release、GitHub 回帖/关单、提 issue、推送，一律先向用户确认。
- 令牌、口令、key 写成 `****`；证据目录用 `NNNN_` 编号；活动流 append-only。
- 固件与手机端一次提交只改一侧；`mobile/tools/check_commit_sides.py` 是核对办法。
- 中文回复；代码、路径、命令、专有名词保留原文。
- 不得为 CodeBuddy 修改 `.kiro/`、`scripts/cron/` 或 Kiro 的四个核心采集脚本；两边并行、互不影响。
