# Open Company 仓库 · Agent 入口

本文件是**可检查的命令与约束**入口，不复制准则正文。源文件唯一，按就近原则读取：

- 公司准则（唯一事实来源）：`companies/open-source-software/AGENTS.md`
- 产品准则：`companies/open-source-software/products/<产品>/AGENTS.md`
- 任务原文：`companies/**/tasks/*.md`（frontmatter 定义排班与写权限）
- Kiro 运行映射：` .kiro/steering/open-company-index.md`（Kiro 自动加载；本文件与它对齐，改一处同步另一处）

## 开工前必做（可检查）

```bash
# 校验所有任务定义 + Kiro 配对。本机 node 10 有注入 shim,用 nvm 的 v24 并清 NODE_OPTIONS;
# CI 里是 Node 22,直接 node 即可。
cd /home/whole/data/src/open-company
env -u NODE_OPTIONS ~/.nvm/versions/node/v24.16.0/bin/node scripts/validate-tasks.mjs --check-steering
```

退出码非 0 说明任务定义或双工具配对坏了，先修再动手。谁改了 `tasks/*.md` 或 `.kiro/steering/task-*.md`，收工前都要重跑这条。

## 硬约束（只保留可核对项）

- **受控写**：缺省只读。只允许写本场 `digest.md` 与任务正文点名的证据文件；`writes` 声明之外的仓库/对外写操作不做，需要就把完整命令交给用户。作用域：repo / release / external / evidence / docs。
- **对外操作先确认**：推 tag、发 Release、GitHub 回帖/关单、向上游提 issue、推送，一律先向用户确认，不看原厂有没有先例。
- **密钥写 `****`**：令牌、口令、key 在仓库任何文件都写 `****`，只留变量名与存放位置。
- **证据按 `NNNN_` 编号且唯一归属**：同一产品只有一处 `evidence/`（位置见公司准则第二十四节与产品 `AGENTS.md`）；除 `digest.md` 外都用四位编号目录，编号不改不复用；引用写含编号路径。
- **固件与 App 代码隔离**：不交叉 include/import/link，契约只靠 `docs/` 文档，一次提交只改一侧。
- **交接卡四字段**：产品 `handoff.md` 顶部 `## 交接卡` 只写「做了什么 / 证据路径 / 未决项 / 下一步」。
- **活动流 append-only**：`activity/<日期>.jsonl` 只追加，写错追加更正行，不回改；复盘只从它取数。
- **中文回复**：对用户的说明、提问、总结都用中文；代码、路径、命令、专有名词保留原文，厂商名字按公司准则第二十五节中性化。
- **不带厂商名字**：规则、过程文件、证据说明、代码注释与对用户的说明不出现任何厂商名字，改用中性口径（见公司准则第二十五节）。

每一条的起因、例外与核对办法见公司/产品 `AGENTS.md` 对应章节；本文件不复制，避免两处漂移。
