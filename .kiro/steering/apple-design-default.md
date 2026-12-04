---
inclusion: always
---
# 界面工作默认激活 apple-design

来源:公司准则第十四节(`companies/open-source-software/AGENTS.md`)。

任何涉及用户可见界面的工作(新建、修改、评审、截图或源码走查,含桌面、Web、手机端),在动手和给出结论之前,先用 `disclose_context` 激活技能 `apple-design`(本机 `~/.kiro/skills/apple-design/`)。本会话已激活过就不重复激活。

- 激活后按其 `SKILL.md` 读对应的 `references/hig/*.md`,再下结论。
- 纯固件、脚本、无界面的改动不用激活。
- 技能不存在时(`ls ~/.kiro/skills/apple-design/SKILL.md` 失败),在对话里告知用户,不静默跳过。
