---
name: task-computer
description: 运行 Open Company 桌面系统图形界面操作任务；用户提到 #task-computer 或需要原生桌面操作步骤清单时使用。
---

# 桌面系统图形界面操作（CodeBuddy 适配）

1. 任务原文 `companies/open-source-software/projects/computer/tasks/computer.md` 是唯一来源；运行适配读 `.kiro/steering/task-computer.md`（只读）。
2. 用户必须提供 brief；没有 brief 就记 `waiting` 并停下。
3. 原任务依赖 Munk 的 `computer` 场。CodeBuddy 不模拟鼠标键盘，也不通过 bash / osascript 代替真实桌面操作；只把 brief 整理成用户可手动执行的操作步骤清单。
4. 把步骤清单和待用户回填的结果写进本场 `digest.md`；用户未执行前不要把结果写成已完成。
5. 用 `log_activity.py --source codebuddy --kind done|waiting "<一句话>"` 记进展；角色按 `.kiro/steering/activity-log.md` 选。
