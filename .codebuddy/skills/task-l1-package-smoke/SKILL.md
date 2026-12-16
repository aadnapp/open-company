---
name: task-l1-package-smoke
description: 运行安装包下载与启动自检（L1）；用户提到 #task-l1-package-smoke、安装包下载校验或启动自检时使用。
---

# 安装包下载与启动自检（CodeBuddy 适配）

1. 任务原文 `companies/open-source-software/products/open-compare/projects/github/tasks/l1-package-smoke.md` 是唯一来源；运行适配读 `.kiro/steering/task-l1-package-smoke.md`（只读）。
2. 工作目录：`companies/open-source-software/products/open-compare/projects/github`。brief 必须写清版本号、下载 URL、sha256、字节数和真实双目录路径等。
3. 原任务面向 macOS（hdiutil、.app）；其它系统无法执行的步骤记 `blocked` 并写明原因，不伪造结果。
4. `needsOwner: true` 改为在对话里请示；对外写操作先确认；只写本场 `digest.md` 与任务授权文件。
5. 用 `log_activity.py --source codebuddy --kind start|progress|done|blocked "<一句话>"` 记进展。
