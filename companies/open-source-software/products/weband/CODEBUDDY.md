# Weband 产品说明（CodeBuddy）

@AGENTS.md

产品目录规则以本目录 `AGENTS.md` 为唯一来源；Kiro 的 `.kiro/steering/weband-product.md` 是只读适配，不为 CodeBuddy 改动。

- 固件与手机端代码分侧隔离；一次提交只改一侧，用 `mobile/tools/check_commit_sides.py` 核对。
- 任务原文在 `projects/firmware/tasks/*.md`；CodeBuddy 对应 Skill 在仓库根 `.codebuddy/skills/task-firmware-*/SKILL.md`。
- 活动记录同时覆盖 Kiro 与 CodeBuddy；在哪个终端干活就用哪个终端的采集方式，详见根 `CODEBUDDY.md`。
