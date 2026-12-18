---
description: 更新产品 goal.md/handoff.md、归档任务产物或临时定位修复测试产物、在 weband worktree 分支改代码、提交 Weband 固件或手机端改动时使用，核对交接卡、证据编号与提交分侧
alwaysApply: false
enabled: true
---

# 收尾核对清单

改 `handoff.md` 的任何一处都要同一次编辑回看「## 待办」：做完的连同编号移到「## 已完成功能」；状态变化的改第一行；顶部「最近更新」改成今天。格式、排序与分类规则读 `.kiro/steering/activity-log.md` 末节（只读）。自查命令：

```bash
grep -n '^|[0-9]' handoff.md
```

任务产物写在产品仓库 `.agents/tasks/<任务>/` 时，完成后搬入 `evidence/NNNN_task_<任务>/`（编号取当前最大加一，搬前 `ls evidence`）；写 README 记内容与提交号，令牌写 `****`，旧路径改新路径，删除空目录，并同步 `goal.md` / `handoff.md`。

在 weband 做定位、修复或测试后，即使产物不是从 `.agents/tasks/<任务>/` 搬来的，也要新建 `evidence/NNNN_/` 并写 `README.md`，记录定位过程、根因、修改方案、验证结果与未做项；编号取当前最大加一，并同步 `evidence/digest.md`。

在 weband 改代码前，先用 `git worktree add /home/whole/data/reawork/weband/.worktrees/<分支名> -b <分支名> main` 新建分支工作树，在该分支工作树里修改、测试并提交；不要在主工作树的 `main` 分支上直接改代码。`docs/`、`evidence/`、`.agents/` 是中立文件，可直接写在主工作树；证据 README 里写明 worktree 分支名与提交号。

提交 Weband 改动前核对：

```bash
cd /home/whole/data/reawork/weband
python3 mobile/tools/check_commit_sides.py main..HEAD
```

同一提交不得同时改 `mobile/` 与固件侧；`docs/`、`evidence/`、`.agents/` 为中立。端到端样例 README 里写明两侧提交号。
