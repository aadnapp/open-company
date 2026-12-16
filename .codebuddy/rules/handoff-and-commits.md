---
description: 更新产品 goal.md/handoff.md、归档任务产物、提交 Weband 固件或手机端改动时使用，核对交接卡、证据编号与提交分侧
alwaysApply: false
enabled: true
---

# 收尾核对清单

改 `handoff.md` 的任何一处都要同一次编辑回看「## 待办」：做完的连同编号移到「## 已完成功能」；状态变化的改第一行；顶部「最近更新」改成今天。格式、排序与分类规则读 `.kiro/steering/activity-log.md` 末节（只读）。自查命令：

```bash
grep -n '^|[0-9]' handoff.md
```

任务产物写在产品仓库 `.agents/tasks/<任务>/` 时，完成后搬入 `evidence/NNNN_task_<任务>/`（编号取当前最大加一，搬前 `ls evidence`）；写 README 记内容与提交号，令牌写 `****`，旧路径改新路径，删除空目录，并同步 `goal.md` / `handoff.md`。

提交 Weband 改动前核对：

```bash
cd /home/whole/data/reawork/weband
python3 mobile/tools/check_commit_sides.py main..HEAD
```

同一提交不得同时改 `mobile/` 与固件侧；`docs/`、`evidence/`、`.agents/` 为中立。端到端样例 README 里写明两侧提交号。
