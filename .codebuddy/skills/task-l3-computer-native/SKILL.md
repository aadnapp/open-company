---
name: task-l3-computer-native
description: 运行桌面系统窗口实测（L3 · 原生）；用户提到 #task-l3-computer-native、原生系统面板或桌面窗口验收时使用。
---

# 桌面系统窗口实测（L3 · 原生，CodeBuddy 适配）

1. 任务原文 `companies/open-source-software/products/open-compare/projects/github/tasks/l3-computer-native.md` 是唯一来源；运行适配读 `.kiro/steering/task-l3-computer-native.md`（只读）。
2. 工作目录：`companies/open-source-software/products/open-compare/projects/github`。brief 本场挑 2 条路径。
3. 原任务依赖桌面操作场（点鼠标、敲键盘）。CodeBuddy 不模拟真实桌面操作；可完成的部分是整理验收清单、检查打包态启动参数解析代码与测试、汇总用户回填结果。
4. 需要真实桌面操作的步骤列清单交用户手动执行，结果记 `blocked`，不写“通过”。
5. `needsOwner: true` 改为在对话里请示；用 `log_activity.py --source codebuddy --kind start|progress|done|blocked|waiting "<一句话>"` 记进展。
