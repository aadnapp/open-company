# Open Company · CodeBuddy 入口

@AGENTS.md

若根目录 `AGENTS.md` 不存在，改读 `companies/open-source-software/AGENTS.md`，不要复制准则正文。

本仓库同时运行 Kiro 与 CodeBuddy。CodeBuddy 只做等价映射，**不修改** `.kiro/`、`scripts/cron/`、`scripts/report/capture_chat.py`、`log_activity.py`、`build_report.py`、`build_digests.py`；Kiro 的排班、hook、报告和源文件保持原样。

## 事实来源与配置

- 公司准则：`companies/open-source-software/AGENTS.md`
- 产品准则：`companies/open-source-software/products/<产品>/AGENTS.md`
- 任务原文：`companies/**/tasks/*.md`（frontmatter 定义排班与写权限）
- Kiro 运行映射：`.kiro/steering/open-company-index.md`（只读，不为 CodeBuddy 改动）
- CodeBuddy 项目规则：`.codebuddy/rules/`
- CodeBuddy 技能：`.codebuddy/skills/`
- CodeBuddy Hook：`.codebuddy/settings.json`
- CodeBuddy 自动化提示词：`.codebuddy/automation/prompts/`

## 开工前必做

```bash
cd /home/whole/data/src/open-company
env -u NODE_OPTIONS ~/.nvm/versions/node/v24.16.0/bin/node scripts/validate-tasks.mjs --check-steering
```

退出码非 0 说明任务定义或双工具配对坏了，先修再动手。不得为了让校验通过而改 `.kiro/steering/` 或任务原文来迁就 CodeBuddy。

## 任务调用映射

Kiro 用 `#task-<id>` 手动触发；在 CodeBuddy 中说“运行 task-<id>”或描述同一任务，加载 `.codebuddy/skills/task-<id>/SKILL.md`。Skill 只写 CodeBuddy 适配，任务正文仍以 `companies/**/tasks/*.md` 为唯一来源。

| Kiro 任务 | CodeBuddy Skill | 工作目录 / 触发要点 |
|---|---|---|
| `#task-daily-patrol` | `task-daily-patrol` | `companies/open-source-software/projects/daily-patrol`；手动；写本场 `digest.md` |
| `#task-computer` | `task-computer` | 只整理用户可手动执行的操作步骤，不模拟鼠标键盘 |
| `#task-firmware-build-flash` | `task-firmware-build-flash` | `/home/whole/data/reawork/weband`；烧录前确认端口与板型 |
| `#task-firmware-port` | `task-firmware-port` | `/home/whole/data/reawork/weband`；上板验证需真板 |
| `#task-github-issue-pr-actions` | `task-github-issue-pr-actions` | `companies/.../products/open-compare/projects/github`；先跑 guard；对外写走 `guards/gh.mjs` |
| `#task-issue-closeout` | `task-issue-closeout` | 同上；回帖关单前确认 Issue 列表 |
| `#task-l1-package-smoke` | `task-l1-package-smoke` | 同上；非 macOS 步骤记 blocked |
| `#task-l2-large-dir-load` | `task-l2-large-dir-load` | 同上；仅在相关改动时运行，计时期间独占机器 |
| `#task-l3-cdp-ui` | `task-l3-cdp-ui` | 同上；用 CDP 或浏览器类 MCP，无工具则 blocked |
| `#task-l3-computer-native` | `task-l3-computer-native` | 同上；真实桌面操作列清单交用户 |
| `#task-release-batch` | `task-release-batch` | 同上；推 tag / 建 Release 前必须确认 |

## 活动与报告

- 在哪个终端活动就走哪个终端的采集：Kiro 继续由 Kiro Stop hook 与 `capture_chat.py` 采集；CodeBuddy 由 `.codebuddy/settings.json` 中的 hook 调 `codebuddy_chat_hook.py` 采集，并用 `log_activity.py --heartbeat` 记会话心跳。
- 在 CodeBuddy 会话里替角色干活时，用 `log_activity.py --source codebuddy --role <角色> --kind <类型> "<一句话>"` 记进展；细则读 `.kiro/steering/activity-log.md`（只读）。
- 每次改 `handoff.md` 都要回看「## 待办」；收尾核对 `goal.md`、`handoff.md`、证据编号和报告是否更新。规则详见 `.codebuddy/rules/handoff-and-commits.md`。

## 定时自动化

Kiro 的 cron 与 `scripts/cron/run-task.sh` 保持原样，是排班的权威来源。CodeBuddy 的「定时任务」保存在工作台本地，不随仓库共享，需要工作台窗口打开，且没有内置 guard、防重入或 `needsOwner: true` 协议；因此默认不创建 CodeBuddy 自动化，避免重复盘点、重复发版或重复主流程测试。

确需由 CodeBuddy 顶班时，使用 `.codebuddy/automation/prompts/` 中的提示词模板，并把 guard、防重入、`needsOwner` 写进提示词与人工核对步骤。创建或修改 CodeBuddy 定时任务前必须向用户确认任务、工作区、频率和权限；创建后在工作台「自动化 → 运行记录」核对执行结果。
