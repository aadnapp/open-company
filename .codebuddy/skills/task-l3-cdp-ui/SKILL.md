---
name: task-l3-cdp-ui
description: 运行软件界面交互实测（L3 · CDP）；用户提到 #task-l3-cdp-ui、CDP 界面实测或渲染层交互验收时使用。
---

# 软件界面交互实测（L3 · CDP，CodeBuddy 适配）

1. 任务原文 `companies/open-source-software/products/open-compare/projects/github/tasks/l3-cdp-ui.md` 是唯一来源；运行适配读 `.kiro/steering/task-l3-cdp-ui.md`（只读）。
2. 工作目录：`companies/open-source-software/products/open-compare/projects/github`。brief 本场挑 2–3 条验收项。
3. 用 `--remote-debugging-port` 驱动被测应用渲染层；CodeBuddy 可用终端脚本或已配置的浏览器类 MCP / 内置浏览器工具。没有可用工具就记 `blocked`，不伪造界面结果。
4. 涉及用户可见界面时先加载 `apple-design` Skill，再按验收项走查。
5. `needsOwner: true` 改为在对话里请示；只写本场 `digest.md` 与任务授权文件。
6. 用 `log_activity.py --source codebuddy --kind start|progress|done|blocked "<一句话>"` 记进展。
