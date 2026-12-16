---
name: task-firmware-port
description: 运行 Weband 固件功能移植任务；用户提到 #task-firmware-port、移植里程碑功能或参考固件行为对齐时使用。
---

# 固件功能移植（CodeBuddy 适配）

1. 任务原文 `companies/open-source-software/products/weband/projects/firmware/tasks/firmware-port.md` 是唯一来源；运行适配读 `.kiro/steering/task-firmware-port.md`（只读）。
2. 工作目录：`/home/whole/data/reawork/weband`；brief 必须写清里程碑编号、目标板名和要实现的具体行为。只读参考资料目录 `/home/whole/data/reawork/refdevice`。
3. 上板验证需要真实开发板，不挂自动化；没有板子记 `blocked`。`skill(...)` 忽略，`needsOwner: true` 改为向用户请示。
4. 遵循产品准则「动手前先查参考设备」：改动说明写清出处（日志/地址/类行号）或「原厂没有，用户 <日期> 定」。
5. 用 `log_activity.py --source codebuddy --role 固件研发与实测 --kind start|progress|done|blocked|waiting "<一句话>"` 记进展；收尾同步 `goal.md` / `handoff.md`。
