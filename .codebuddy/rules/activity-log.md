---
alwaysApply: true
enabled: true
---

# CodeBuddy 会话活动记录

对话采集由 `.codebuddy/settings.json` 的 Stop / SessionEnd hook 自动完成，不需要手工复制对话。

在 CodeBuddy 会话里替团队角色干活时，按下面的方式记一句话进展：

```bash
cd /home/whole/data/src/open-company
python3 scripts/report/log_activity.py --source codebuddy --role <角色> --kind <类型> "<一句话结果>"
```

角色、类型、什么时候记、不要写什么的细则，读取 `.kiro/steering/activity-log.md`（只读适配说明，不要为 CodeBuddy 改动它）。workflow 的每一步都是独立会话，不触发 Stop hook，必须自己记 `start` / `progress` / `done` / `waiting`，收尾重建报告。

纯问答、没有动手做事的回复不记。不要写密钥、口令、对话原文或没有发生的事。
