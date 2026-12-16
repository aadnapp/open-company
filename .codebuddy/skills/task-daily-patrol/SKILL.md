---
name: task-daily-patrol
description: 运行 Open Company 晚间进度盘点与经验总结；用户提到 #task-daily-patrol、晚间盘点或每日进度复盘时使用。
---

# 晚间进度盘点（CodeBuddy 适配）

1. 任务原文 `companies/open-source-software/projects/daily-patrol/tasks/daily-patrol.md` 是唯一来源；运行适配读 `.kiro/steering/task-daily-patrol.md`（只读）。
2. 工作目录：`companies/open-source-software/projects/daily-patrol`。本场 `digest.md` 写在该目录；其余写操作必须在任务 `writes` 声明内。
3. CodeBuddy 适配：手动触发，没有 Kiro 的定时调度；Munk 运行时文件缺失就记「无数据」，不全仓搜索；`needsOwner: true` 改为停下来向用户请示。
4. 进度读取 `~/.local/state/open-company/digests/<当天日期>/*.md`；Weband 证据只读核对 `~/.local/state` 之外的产品仓库 `evidence/NNNN_*/README.md`。对公司级 `AGENTS.md` 的修改只写进 digest 作候选。
5. 用 `log_activity.py --source codebuddy --role 晚间复盘 --kind start|progress|done|waiting "<一句话>"` 记进展；停止前在对话中请示用户。
6. 收尾核对 `goal.md` / `handoff.md` 是否需要同步，并重建报告：

```bash
cd /home/whole/data/src/open-company/scripts/report
python3 build_digests.py >/dev/null && python3 build_report.py >/dev/null
```
