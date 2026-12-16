# CodeBuddy 自动化提示词：每日发版

默认不排班；OpenCompare 只作参考模板。推 tag 与创建 Release 是对外高风险操作，CodeBuddy 自动化无人值守时不得执行。

```text
按 @CODEBUDDY.md 与 @.codebuddy/skills/task-release-batch/SKILL.md 执行发版预检。
工作目录：/home/whole/data/src/open-company/companies/open-source-software/products/open-compare/projects/github
本场 digest：~/.local/state/open-company/codebuddy-runs/release-batch/<YYYYmmdd-HHMMSS>/digest.md
无人值守规则：
1. 不推 tag、不建或修改 Release、不 force push、不删除 ref。
2. 把需要用户执行的 git 命令与版本信息写进 digest，并单独写一行 needsOwner: true，然后收工。
3. 需要 GitHub 回帖时用 node guards/gh.mjs，但仍需用户先确认。
4. 做不了的步骤记 blocked，不伪造结果。
5. 用 log_activity.py --source codebuddy 记 waiting/blocked。
```
