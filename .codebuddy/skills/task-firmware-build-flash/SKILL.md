---
name: task-firmware-build-flash
description: 运行 Weband 固件构建与烧录基线任务；用户提到 #task-firmware-build-flash、烧录固件或上板基线验证时使用。
---

# 固件构建与烧录基线（CodeBuddy 适配）

1. 任务原文 `companies/open-source-software/products/weband/projects/firmware/tasks/firmware-build-flash.md` 是唯一来源；运行适配读 `.kiro/steering/task-firmware-build-flash.md`（只读）。
2. 工作目录：`/home/whole/data/reawork/weband`，证据放 `evidence/NNNN_<主题>/`。brief 必须写清目标板名、串口设备、应用目录和 SDK 路径。
3. 烧录会改写设备 Flash：执行前必须向用户确认端口与板型；找不到串口设备记 `blocked`，不伪造烧录或串口结果。
4. `skill(...)` 忽略；`digest.md` 当普通文件写；`needsOwner: true` 改为在对话里直接请示用户。
5. 用 `log_activity.py --source codebuddy --role 固件研发与实测 --kind start|progress|done|blocked|waiting "<一句话>"` 记进展，证据路径写到 `--ref`。
6. 收尾同步产品 `goal.md` / `handoff.md` 的状态与证据编号。
