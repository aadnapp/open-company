---
name: task-l2-large-dir-load
description: 运行大文件夹加载性能测试（L2）；用户提到 #task-l2-large-dir-load、大目录加载或扫描/哈希/缓存/IPC/树渲染性能测试时使用。
---

# 大文件夹加载性能测试（CodeBuddy 适配）

1. 任务原文 `companies/open-source-software/products/open-compare/projects/github/tasks/l2-large-dir-load.md` 是唯一来源；运行适配读 `.kiro/steering/task-l2-large-dir-load.md`（只读）。
2. 工作目录：`companies/open-source-software/products/open-compare/projects/github`。仅在改动触及扫描、哈希、缓存、IPC、树渲染或取消路径时运行。
3. 计时期间独占机器，不叠加其它高负载任务；没有条件就记 `blocked`。
4. `skill(...)` 忽略；`needsOwner: true` 改为在对话里请示；只写本场 `digest.md` 与任务授权文件。
5. 用 `log_activity.py --source codebuddy --kind start|progress|done|blocked "<一句话>"` 记进展。
