# 人工操作说明书

这份说明书记录需要人来做或人来确认的关键步骤和命令。适用于本机（Ubuntu 20.04，用户 `whole`），最近整理：2026-11-11。

两个工作区：
- **Open Company 配置仓库**：`/home/whole/data/src/open-company`（团队规则、任务、cron 脚本、报告脚本）
- **Weband 固件仓库**：`/home/whole/data/reawork/weband`（板级、构建脚本、实测证据）

产品现状：
- **Weband**：实际在研，固件里程碑 M0、M1 已完成，下一步 M2（BLE 控制协议）。
- **OpenCompare**：只作参考模板，不做实际运营。它的任务文件（盯盘、发版、实测、回帖关单）保留作写法示例，不挂 cron，晚间盘点也不对账。（「只作参考模板 / 写法示例」已被 2026-12-24 公司准则第二十二节的「产品间不互相参考引用」取代，原因是不再允许把其它产品当作做法模板；仍不运营、不登记。）
- **SkyTV**（2026-12-24 新建）：把 `/home/whole/data/src/skyphone` 改造成用国内合适的大模型在国内电视上运行（电视系统代码可修改）；仓库 `https://github.com/aadnapp/skytv`，工作目录 `/home/whole/data/src/skytv`；按公司准则第二十二节与其它产品完全隔离。

---

## 1. 什么是自动的，什么要人做

| 事项 | 方式 | 时间 |
|---|---|---|
| 从上游 `munk-sh/open-company` 同步 | **人工**，按 4 节「上游同步（人工）」的 git 步骤 | 按需 |
| 晚间盘点 `daily-patrol` | cron 自动，调用 Kiro CLI | 每天 21:00 |
| 每日主流程测试 `daily-main-flow.sh` | cron 自动，纯脚本，不调用 Agent | 每天 18:00，当天主分支有新提交才跑；手动 `scripts/cron/daily-main-flow.sh --force weband` |
| 对话摘取 + 角色 digest + 图形化报告 | cron 自动，纯本地，不联网 | 每 10 分钟（第 7、17、…、57 分） |
| IDE 会话活动记录 | Agent 按 steering 规则记一句话；Stop hook 自动记心跳与对话原文 | 每轮回复 |
| Weband 构建、烧录、上板验证 | **人工触发**，需要开发板在线 | 按需 |
| 推 tag、发 Release、GitHub 回帖关单、烧录、提交代码 | **必须人确认** | — |

本机网络约 **23:30 断开、09:00 恢复**（2026-11-17 用户更正，原记 22:00）。需要联网的定时任务只能排在 09:05–23:20 之间。

---

## 2. 每天看什么

```bash
# 图形化报告，各节顺序固定（由 build_report.py 的 SECTION_ORDER 决定）：
# 每个标题前有层级编号（节 1，卡片 1.1，小节 1.1.1…，由 number_headings 自动加），对话里可以用编号指代，例如「2.1.1.2」是待办的 App 类；插入或删除一节后编号会顺延。
# 数据时间 → 各角色概览 → 产品待办与待人处理 → 今日活动 → 今日对话记录 → 历史对话
# → 今日各角色 digest → 时间线 → Agent 运行记录 → 手动任务证据
# 「产品待办」读各产品 handoff.md 的「## 待办」一节（2026-12-16 起「等待项」并入，不再单列）：每类一张两列表 `|id|内容|`，内容第一行 `等<谁>：<做什么>`，细节用 `<br>` 换行写在后面，第二行以 `[高|中|低][状态]` 开头；报告不单列「等人处理」，待办标题旁的「等用户 N」数「等用户」开头的行；
# 编号一经分配不改、不复用，新条目取最大编号加 1，对话里可以用「待办N」指代；
# 每次更新 handoff 都回看这一节，新增的补上；做完的连同编号移到「## 已完成功能」对应功能（### 标题）下。
# 报告把「已完成功能」和 goal.md 里状态为「已完成」的里程碑放在产品卡片最后，没做完的里程碑留在顶部。
# handoff.md 的「最近更新」比该产品最新一条活动记录（不含心跳）旧超过 1 天时，待办标题下显示黄色警告；
# 看到警告就回看「待办」，更新后把「最近更新」改成今天。
# 另一条警告比内容：待办标题里的 `反引号词`（不含 main、origin/main 和提交号）在「现状」里出现在写着
# 通过 / 已合入 / 已推送 / 已完成 的条目引言或同一句里（同句有「未…」「待」不算），就列出该条，提示可能该移到「已完成功能」。
# 标题含「剩余 / 遗留 / 未测 / 小项」的待办不比。规则在 build_report.py 的 done_todo_hints()。
xdg-open ~/.local/state/open-company/report/index.html

# 今天的活动日志（IDE 会话记的进展 + Stop hook 心跳），一行一条 JSON
cat ~/.local/state/open-company/activity/$(date +%F).jsonl

# 今天的对话原文（用户发的话 + Agent 实际说的话，不含工具调用/推理），一行一条 JSON
cat ~/.local/state/open-company/chat/$(date +%F).jsonl

# 今天每个角色的 digest
ls ~/.local/state/open-company/digests/$(date +%F)/
cat ~/.local/state/open-company/digests/$(date +%F)/*.md

# 需要人处理的事（Agent 写了 needsOwner: true 的场次，或 Kiro 额度用尽导致任务失败的场次）
cat ~/.local/state/open-company/needs-owner.log

# 原始运行日志
ls ~/.local/state/open-company/logs/
```

想马上看最新结果、不等整点：
```bash
cd /home/whole/data/src/open-company/scripts/report && python3 build_digests.py && python3 build_report.py
```

报告不是实时的。页面顶部「数据截至」写了生成时间、下次重建时间和各来源最近更新时间；cron 任务正在跑时，角色卡片显示「运行中」（从 `/proc` 看 `run-task.sh` 进程，不碰任务锁）。

### IDE 会话怎么进报告

角色概览、今日活动和时间线靠活动日志；对话原文靠对话日志，两者都由 Stop hook 自动写，不用 Agent 额外操作：
- **一句话进展**：Agent 按 `.kiro/steering/activity-log.md` 调用 `scripts/report/log_activity.py --role <角色> --kind <start|progress|done|blocked|waiting> "<一句话>"`。角色只接受报告里登记过的（`build_report.py` 的 `ROLES` 与 `MANUAL_ROLES`），写错会报错。人也可以手动记一条。
- **会话心跳**：`.kiro/hooks/activity-heartbeat.json`（Stop 触发）每轮回复结束调用 `log_activity.py --heartbeat`，同一工作区 10 分钟内只记一次，只记时间、工作区和 hook 输入的字段名，不记内容。心跳不区分角色。
- **对话原文**：同一个 Stop hook 还会调用 `scripts/report/capture_chat.py`，从 Kiro 会话记录（`~/.kiro/sessions/`）里摘取这轮新增的用户发言和 Agent 的实际回复文字（不含工具调用、推理过程、附件内容），按常见密钥/口令模式做粗略脱敏后写入 `~/.local/state/open-company/chat/<日期>.jsonl`；只采集工作区属于本仓库或 Weband 仓库的会话（`capture_chat.py` 的 `WORKSPACES`），避免混入这台机器上其它项目的对话。报告的「今日对话记录」小节按时间倒序展示。 同一个 hook 在摘取后立即重建角色 digest 和报告（约 0.2 s），所以每轮回复结束报告就是最新的；cron 每 10 分钟那次（先跑 `capture_chat.py`，再重建 digest 和报告）只是兜底。页面是静态文件，要看到新内容需在浏览器里刷新。
- **workflow 运行时（2026-11-19 起）**：workflow 的每一步是单独的会话，不触发 Stop hook，没有心跳，也不即时摘取对话。各步的对话靠 cron 每 10 分钟摘取进报告；一句话进展和产品状态（`goal.md` / `handoff.md`）要由各步 Agent 自己写，规则见 `.kiro/steering/activity-log.md`「workflow 运行时」一节。发起 workflow 的会话在完成通知后负责核对、补写这两个文件。
- 卡片上出现「IDE 会话最近活动…，此后没有记录进展」，说明会话在干活但没记一句话进展，回头补记或提醒 Agent；对话原文小节不受此影响，始终自动记录。
- 新增手动角色：在 `build_report.py` 的 `MANUAL_ROLES` 加一行（角色、产品、证据 digest 路径或 `None`），再在 `build_digests.py` 的 `slug()` 给它一个文件名，并同步更新 `activity-log.md` 的角色列表。

产品进度以产品目录下的两份文件为准，**里程碑或待办变化时要更新**（晚间盘点超过 3 天没更新会列入督办）：
- `companies/open-source-software/products/weband/goal.md`：目标、里程碑、结案条件
- `companies/open-source-software/products/weband/handoff.md`：现状、待办（含等人处理）、下一步、证据索引，顶部写「最近更新」日期。每次改它都要同时回看「待办」（规则见 `.kiro/steering/activity-log.md`），否则报告的产品待办会过期

晚间盘点另做证据校对（2026-12-02 起）：把待办表的状态和 Weband `evidence/` 对一遍，「证据已够、状态没改」「状态说完成、证据不支持」「说明过期」「证据没人认领」四类不一致写进 `companies/open-source-software/projects/daily-patrol/digest.md`，不自动改 `handoff.md`。看到后确认哪几条要改，再让 Agent 改。规则见公司 `AGENTS.md` 第十节。

---

## 3. 环境与凭据

### 3.1 已安装的工具（都在用户目录，不需要 sudo）

| 工具 | 位置 | 检查命令 |
|---|---|---|
| Kiro CLI 3.1.0 | `~/.local/bin/kiro-cli` | `kiro-cli --version` |
| GitHub CLI 2.103.3 | `~/.local/bin/gh` | `gh --version` |
| Node 24（guard 脚本需要 ≥18） | `~/.nvm/versions/node/v24.16.0/bin` | 系统自带 `/usr/bin/node` 是 v10，**不能用** |
| pyserial 3.5 | 用户 site-packages | `python3 -c "import serial; print(serial.__version__)"` |
| arm-none-eabi-gcc 14.2.1 | `~/.sifli/tools/arm-none-eabi-gcc/14.2.1` | 由设备厂商 SDK 安装 |
| sftool 0.2.5 | `~/.sifli/tools/sftool/0.2.5/sftool` | 由设备厂商 SDK 安装 |
| jadx 1.5.1（APK 反编译，需 Java ≥11，当前 OpenJDK 21） | `~/tools/jadx/jadx-1.5.1/bin/jadx`（安装包 zip 在 `~/tools/jadx/jadx-1.5.1.zip`） | `~/tools/jadx/jadx-1.5.1/bin/jadx --version`。反编译时加 `JAVA_OPTS="-Xmx2g"`，输出放持久目录，多版本依次跑（规则见公司 `AGENTS.md` 第七节） |
| Gradle 8.14.2 | `~/tools/gradle-8.14.2/bin/gradle` | `~/tools/gradle-8.14.2/bin/gradle --version` |
| Android NDK r27d（27.3.13750724，自建原生库用，如 sherpa-onnx AAR） | `/home/whole/data/tools/android-ndk-r27d`（`ANDROID_NDK_HOME` 指向它；旧版 `android-ndk-r21` 同目录，默认不用；`Sdk/ndk` 下没有，别去那里找） | `cat /home/whole/data/tools/android-ndk-r27d/source.properties`；`/home/whole/data/tools/android-ndk-r27d/toolchains/llvm/prebuilt/linux-x86_64/bin/clang --version` |
| Weband release 签名密钥库(PKCS12,RSA 4096,有效期 30 年,别名 weband,2026-12-04 生成) | `~/.config/weband/weband-release.jks`,密码在同目录 `signing.env`(权限 600,变量名 `WEBAND_KEYSTORE`、`WEBAND_KEY_ALIAS`、`WEBAND_KEYSTORE_PASSWORD`、`WEBAND_KEY_PASSWORD`);**丢了就无法给已装用户升级,请把这两个文件另行备份到仓库外的安全位置**;证书 SHA-256 指纹 `05735013cc081725cd8f1cd41dc98e1ce709cdd8117f3277d9e9533044bb5cac`(公开信息) | `set -a; . ~/.config/weband/signing.env; set +a` 后在 `mobile/` 下 `./gradlew --offline :androidApp:assembleRelease`(离线时需再加 `-x :shared:extractReleaseAnnotations -x :shared:lintVitalAnalyzeRelease -x :androidApp:lintVitalAnalyzeRelease -x :androidApp:lintVitalReportRelease -x :androidApp:lintVitalRelease`),再用 `apksigner verify --print-certs` 核对 |

> 工具下载不下来（网络或权限限制）时，Agent 直接告诉用户，由用户手动下载放到 `~/tools/<工具名>/`，再更新本表。

### 3.2 凭据文件 `~/.config/open-company/env`

权限必须是 600，**不要提交到任何仓库**。模板：`scripts/cron/env.example`。

| 变量 | 用途 |
|---|---|
| `KIRO_API_KEY` | Kiro CLI 无人值守模式。在 Kiro 账号设置里生成 |
| `GH_TOKEN` | GitHub 身份（当前是 aadnapp 的 fine-grained token，只授权 `aadnapp/open-company`）|
| `GITHUB_REPO` | 值班任务盯的仓库，当前 `aadnapp/open-company` |
| `NODE_DIR` | Node ≥18 所在目录，当前 `/home/whole/.nvm/versions/node/v24.16.0/bin` |

```bash
nano ~/.config/open-company/env && chmod 600 ~/.config/open-company/env

# 验证（不会打印 token 本身）
set -a; . ~/.config/open-company/env; set +a
gh api user --jq .login                           # 应输出 aadnapp
kiro-cli chat --no-interactive --trust-tools= "只回复 ok"   # 应输出 ok
```

token 过期（GH_TOKEN 设了 90 天）或换账号时，只改这个文件，不用动脚本。

---

## 4. 定时任务（cron）

```bash
crontab -l                                         # 查看当前排班
crontab /home/whole/data/src/open-company/scripts/cron/crontab.example   # 按模板整体替换
crontab -e                                         # 手动编辑，删行即停用
```

注意：`crontab <文件>` 会**整体替换**当前用户的 crontab。替换前先 `crontab -l` 确认里面没有别的条目，必要时先备份：`crontab -l > ~/crontab.bak`。

手动跑一次某个任务（和 cron 走同一条路径）：
```bash
/home/whole/data/src/open-company/scripts/cron/run-task.sh daily-patrol; echo "exit=$?"
```
`run-task.sh` 的退出码：0 正常；64 任务名不对；78 缺 `KIRO_API_KEY`；127 缺命令（`kiro-cli`、`gh`，或 Node 版本太低）；2 guard 自身出错。

cron 护栏（`scripts/cron/guardrails.sh`，两个 cron 脚本共用，被拦下的场次在日志里写 `skip:` 原因）：
- 防重叠：同一任务上一场没结束就跳过（flock）。
- 全局并发：含所有 cron 任务，默认最多 3 个同时跑；覆盖 `RUN_TASK_MAX_CONCURRENT` / `MAIN_FLOW_MAX_CONCURRENT`。
- 每日预算：同一任务每天启动次数上限，默认 6（主流程 4）；覆盖 `*_MAX_PER_DAY`。
- 休眠补跑提示：距上次启动超时记一条提示，不自动重放（覆盖 `*_EXPECTED_HOURS`）。
- 超时：单任务沿用各自 LIMIT（见 `run-task.sh` 的 case），主流程单侧 40m、全局 90m（`MAIN_FLOW_TIMEOUT`）。

任务定义校验（改了 `tasks/*.md` 或 `.kiro/steering/task-*.md` 后必跑，CI 也跑同一条）：
```bash
cd /home/whole/data/src/open-company
env -u NODE_OPTIONS ~/.nvm/versions/node/v24.16.0/bin/node scripts/validate-tasks.mjs --check-steering
```
校验 frontmatter（`title` / `period` / cron / guard 路径 / `writes` 作用域）与每个任务是否有 Kiro 配对文件。`writes` 缺省=只读，声明值：repo / release / external / evidence / docs。

每场的输出：
- 运行日志：`~/.local/state/open-company/logs/<任务>-<日期>.log`
- 每场 digest 与 Agent 输出：`~/.local/state/open-company/runs/<任务>/<时间戳>/{digest.md,agent.log}`

### 上游同步（人工）

本仓库有两个远端：`origin` 是上游 `munk-sh/open-company`（只拉不推），`fork` 是我们自己的 `aadnapp/open-company`（本地 `main` 跟踪 `fork/main`）。不自动同步，需要时按下面步骤手动做：

```bash
cd /home/whole/data/src/open-company
git status --short                     # 1. 工作区必须干净，有改动先提交
git fetch origin                       # 2. 拉上游；网络时好时坏，失败就过一会儿再试
git log --oneline HEAD..origin/main    # 3. 看上游有哪些新提交；没有输出就不用同步
git diff --stat HEAD...origin/main     #    看改了哪些文件，留意 AGENTS.md 和 tasks/*.md
git merge --no-ff origin/main          # 4. 合并；有冲突时解决后 git add <文件> && git commit，放弃用 git merge --abort
```

5. 重新生成 `catalog.json`，有变化就单独提交（否则仓库的 CI 检查会失败）：
```bash
PATH=/home/whole/.nvm/versions/node/v24.16.0/bin:$PATH node scripts/build-catalog.mjs
git diff --stat catalog.json           # 有输出才需要下一行
git commit -m "chore: rebuild catalog.json after upstream merge" catalog.json
```

6. 检查 steering 引用的源文件是否都还在（有 `MISSING` 输出，说明上游改名或删除了被引用的文件，要同步改 `.kiro/steering/` 里对应的 `#[[file:...]]`）：
```bash
for f in $(grep -ho '#\[\[file:[^]]*\]\]' .kiro/steering/*.md | sed 's/#\[\[file://;s/\]\]//' | sort -u); do [ -f "$f" ] || echo "MISSING $f"; done
```

7. 推送到自己的 fork：
```bash
git push fork main
```

### 无人值守场次的安全边界
cron 场次里 Agent 是用 `--trust-all-tools --trust-workspace` 启动的，工具调用不再逐个确认。挡住推 tag、发版、删文件这类操作的，只有 prompt 里的规则，没有技术拦截。要收紧，在 env 里设 `KIRO_TRUST_FLAGS` 只放行指定工具。

受控写（只读默认）：每个 `tasks/*.md` 的 frontmatter `writes` 字段是本次被授权的写作用域，缺省=只读（只允许写本场 digest 与任务正文点名的证据文件）。`run-task.sh` 会把这条规则注入无人值守 prompt；作用域之外（如盯盘任务去改源码、QA 任务去发版）一律不做，需要就把完整命令交给用户。校验由 `scripts/validate-tasks.mjs` 保证声明合法。注意这是流程约束而非沙箱硬隔离，仍需 `KIRO_TRUST_FLAGS` 与技术护栏配合。

### 本机内存与交换区（2026-11-19）
- 物理内存 15.9 GB（2026-12-25 `free -m` 实测 15896 MB；2026-11-19 记录的 7.7 GB 已过期，以此为准）；交换区 `/swapfile` **8 GB**（2026-11-19 从 2 GB 扩容，`/etc/fstab` 第 12 行开机自动挂载，不用改）。
- 原因：2026-11-18 18:44 内存与 2 GB 交换全满（3 个 `java` 约 4 GB、Kiro 约 1.7 GB 等），系统卡死约 10 分钟后重启，正在跑的无人值守采样中断、`/tmp` 被开机清理（证据 Weband `evidence/digest.md` 0051 一节）。
- 挂长时间无人值守任务时：不要同时在别的会话里跑 jadx 之类的大 Java 工具（要跑就加 `-Xmx2g`）；需要留到第二天看的中间文件不要放 `/tmp`。
- 扩容命令（备查）：`sudo swapoff /swapfile && sudo fallocate -l 8G /swapfile && sudo chmod 600 /swapfile && sudo mkswap /swapfile && sudo swapon /swapfile`，用 `swapon --show` 核对。

### whoopsie 占满 CPU（2026-11-19）
- 现象：`whoopsie -f` 持续 99% CPU，已累计约 17 小时（`ps -o pid,etime,time,pcpu -C whoopsie` 查看）。
- 原因：它卡在上传 `/var/crash/_usr_share_kiro_kiro.1000.crash`（30 MB，2026-11-18 15:19 Kiro 崩溃留下）。日志停在 `Uploading`，没有后续。
- 处理（需要 sudo，由人执行）：`sudo systemctl stop whoopsie`；把 `.crash` 移到 `~/` 备份，再 `sudo rm -f` 同名 `.upload`；不需要上传就 `sudo systemctl mask whoopsie`。
- 那次 Kiro 崩溃的判断：报告里 `Signal: 5` 只是 Chromium 的 `FATAL: GPU process isn't usable` 收尾退出。15:19:28 同一时刻 `ptyHost`、两个 `extensionHost`、`shared-process` 都以 code 15（SIGTERM）结束，说明整个进程树被外部终止。系统日志里没有 OOM 记录，终止者查不到。同一秒 `tracker-miner-fs` / `tracker-store` 刷 `database is locked`，机器当时负载很高。
- 之后 18:44 的 OOM 是另一次事件，见上一节。

---

## 5. 在 Kiro IDE 里手动触发任务

在对话里输入任务名，并在同一条消息里写本场 brief：

| 任务 | 触发 | brief 要给什么 |
|---|---|---|
| 晚间盘点 | `#task-daily-patrol` | 无 |
| Weband 构建烧录基线 | `#task-firmware-build-flash` | 板名、串口、应用目录 |
| Weband 功能移植 | `#task-firmware-port` | 里程碑编号、板名、要实现的行为 |

OpenCompare 的 `#task-*` 只作参考模板，不要实际触发（「参考模板」口径已被 2026-12-24 公司准则第二十二节取代）。

---

## 6. Weband 固件

### 6.1 开发板

SF32LB52-DevKit-Nano-R16N16（芯片 SF32LB52JUD6，16 MB NOR + 16 MB PSRAM），板级名 `sf32lb52-weband`。USB-C 接本机，枚举为 CH340 串口 `/dev/ttyUSB0`。

板上位置（正面，USB-C 朝自己）：
- **KEY1**：USB-C 左边的按键，PA34，按下为高。**按住 10 秒会硬件复位**。
- **KEY2**：USB-C 右边的按键，PA33，按下为高。
- **两个 LED**：右下角，丝印 `PA31`（外侧）、`PA32`（内侧），**低电平点亮**。
- 板上**没有独立复位键**。复位用 shell 命令 `reboot`，或切换一次串口的 RTS。

### 6.2 构建

```bash
cd /home/whole/data/reawork/weband
scripts/build.sh                                   # 默认编 hello_world，板 sf32lb52-weband
scripts/build.sh <工程目录> sf32lb52-weband          # 编其它 SCons 工程
```
`build.sh` 会检查 SDK 是否在固定 commit `87d5700a`，不在就拒绝编译。之后会把 Weband 仓库 `patches/sifli-sdk/*.patch` 逐个打到 SDK 工作区（已打上的跳过，打不上就停止），所以 `git -C sifli-sdk status` 会显示被补丁改过的文件，这是正常的；要还原 SDK 用 `git -C sifli-sdk apply -R <补丁>`。产物在 `<工程目录>/build_sf32lb52-weband_hcpu/`。

V1 固件（`app/project`，板 `sf32lb52-weband-v1`）有两种构建，两者唯一的差异是广播名（2026-11-20 用户定）：
```bash
scripts/build.sh app/project sf32lb52-weband-v1                      # 正式版：广播 Weband-XXXX
WEBAND_DEV_BUILD=1 scripts/build.sh app/project sf32lb52-weband-v1   # 开发版：广播原版 App 认的名字前缀
```
- 两种构建都只用按键配对（单击电源键，`button_confirm`），输码配对返回 `unsupported_method`。两种构建都把配对码打到串口（`I/mb_plat main: pair code NNNNNN`，300 秒有效、用一次失效），写进证据或文档前替换成 `****`。
- 广播名：正式版 `Weband-XXXX`；开发版用原版 App 认的前缀，名字从仓库外的 `~/.config/weband/adv_name` 读（参考设备名不入库，文件不存在时开发版退回 `Weband` 并在编译时提示）。`WEBAND_ADV_NAME=…` 可临时覆盖两者。
- 两种构建都上报 `hw=2`、`fw_version` `2.15.35`（原版 App 据此走按键配对）。
- `WEBAND_KEY_DEBUG=1`：串口记每次按键按下/松开与按住时长（开发排查用）。
- `WEBAND_SERIAL_PAIR=1`（2026-12-14 起，只用于调试版）：多一个串口命令 `pair_click`，等同于按键配对时单击一次电源键，给电源键失灵的板子用（白壳 V1，Weband `evidence/0192_serial_pair_click_flash/`）。没有待确认的配对时只打日志。正式版不要开。
- 单板改名：板上写 `/weband/adv.name`（1–20 个可见字符，msh `echo <名字> /weband/adv.name`），重启后广播名改用它；删掉文件恢复按地址起名（Weband `b7b0cca`，`evidence/0191_adv_name_override_flash/`）。

### 6.3 烧录（会改写板子 Flash，先确认）

0. **先选板子，用 by-id 别名解析出串口，不要手敲 `/dev/ttyUSB0` 或 `/dev/ttyACM0`**（2026-12-03 误烧教训，见产品 `AGENTS.md` 第十节）：
   ```bash
   ls /dev/serial/by-id/          # 先看两块板的别名都在
   # 烧 Nano 用下面这行；烧 V1 台架板改成 usb-1a86_USB_Single_Serial_5CE4144358-if00，二选一，别混
   PORT=$(readlink -f /dev/serial/by-id/usb-1a86_USB_Serial-if00-port0)   # sftool 不收 by-id，要解析成 /dev/tty*
   echo "$PORT"                   # 打印出来看一眼，并在证据 README 里记下板子名、端口、`fw` 输出
   ```
   下面所有 `$PORT` 都用这个变量；镜像构建目录也要与板子一致（V1 用 `build_sf32lb52-weband-v1_hcpu`，Nano 用 `build_sf32lb52-weband_hcpu`）。
1. 确认串口没被占用：
   ```bash
   fuser -v "$PORT"          # 没有输出才算空闲
   screen -ls                     # 不应有 screen 会话
   ```
2. 烧录。地址取自构建目录的 `sftool_param.json`，**不要手写别的地址**：
   ```bash
   cd <工程目录>/build_sf32lb52-weband_hcpu
   cat sftool_param.json          # 核对地址
   ~/.sifli/tools/sftool/0.2.5/sftool -c SF32LB52 -p "$PORT" write_flash --verify \
     bootloader/output/bootloader.bin@0x12010000 output/main.bin@0x12020000 ftab.bin@0x12000000
   ```
3. 回读校验（逐个区读回来比对 SHA-256，三行都应是 MATCH）：
   ```bash
   S=~/.sifli/tools/sftool/0.2.5/sftool
   for spec in "bootloader/output/bootloader.bin 0x12010000" "output/main.bin 0x12020000" "ftab.bin 0x12000000"; do
     set -- $spec; n=$(stat -c %s $1); o=/tmp/rb_$(basename $1)
     $S -c SF32LB52 -p "$PORT" -q read_flash $o@$2:$(printf '0x%x' $n) >/dev/null 2>&1
     [ "$(sha256sum < $1)" = "$(sha256sum < $o)" ] && echo "$2 MATCH" || echo "$2 MISMATCH"; rm -f $o
   done
   ```
   回读偶尔不生成文件（2026-12-14 V1 上连续烧录后出现 3 次，`evidence/0196`、`0197`），脚本里比对前先看文件在不在，不在就单独重读那一区，不要直接判 MISMATCH。
4. 烧录日志、哈希和回读结果放进本次的编号文件夹 `evidence/NNNN_<主题>/`（取当前最大编号加 1），判定追加到 `evidence/digest.md`。

禁止事项：不烧参考设备原厂镜像（`main.bin`、`dfu.bin`、`ftab.bin`、`bootloader.bin`）；不改 `ftab` 和 bootloader 地址。

### 6.4 串口

```bash
python3 -m serial.tools.miniterm --rts 0 --dtr 0 --eol CR /dev/serial/by-id/usb-1a86_USB_Serial-if00-port0 1000000
```
- 按回车出现 `msh />`；`help` 列命令；`version` 看版本；`reboot` 重启看启动日志。
- 退出按 `Ctrl+]`。
- **不要用 `screen`**：本板 RTS 接复位，`screen` 会把芯片一直按在复位里，表现为回车没反应。直接关终端窗口也不会退出 `screen`，它会在后台继续占着串口：
  ```bash
  screen -ls                       # 查看
  screen -S <会话id> -X quit        # 退出
  ```
- 用 `--eol CR`，不要用 `CRLF`（否则一次回车被当成两次，出现 `msh />msh />`）。
- 命令一条一条打，不要一次粘贴多行，否则会丢字符。
- **日志行首方括号里的数字是 32768 Hz 计数，不是毫秒**（如 `[95193]` 是 2.9 s）。算启动耗时时除以 32768，或用主机时钟计时；2026-11-20 曾因此误判"开机慢"。
- 同一时间只能有一个程序占用串口，**烧录前先退出 miniterm**。

### 6.5 引脚手动测试（shell 里一条一条打）

```
pin mux 31 0          # PA31 切成 GPIO
pin mode 31 0         # 设为输出
pin write 31 0        # 写 0：LED 亮
pin write 31 1        # 写 1：LED 灭
pin status 31         # 查看当前功能、电平、模式

pin mux 34 0          # KEY1
pin read 34           # 按住 KEY1 时为 1，松开为 0
```

### 6.6 还原出厂固件（未实测，只在必要时用）

出厂固件的前 4 MB 已备份（出厂内容只占 `0x12000000–0x12090000`，这份备份完整覆盖）：
```
/home/whole/data/reawork/weband/evidence/0003_factory_backup/factory_flash_first4MB.bin
SHA-256 0343fa709bf26bbeb1b1046803eb1f9236d41b72746ee0a49ada49d762913c01
```
```bash
cd /home/whole/data/reawork/weband/evidence
sha256sum 0003_factory_backup/factory_flash_first4MB.bin                # 先核对哈希
~/.sifli/tools/sftool/0.2.5/sftool -c SF32LB52 -p "$PORT" write_flash --verify 0003_factory_backup/factory_flash_first4MB.bin@0x12000000
```
这条命令没有实际执行过。写入 4 MB 需要几分钟；写完用 miniterm 确认出现出厂横幅 `SF32LB52-Nano V1.1.0`。

### 6.7 提交与分支

- 仓库 `/home/whole/data/reawork/weband`，分支 `main`，首次提交 `a6f1c46`（2026-11-10）。
- 远端 `origin` = `git@github.com:aadnapp/weband.git`（私有，2026-11-10 已推送 `main`）。之后推送前先测连通：
  ```bash
  ssh -T git@github.com                         # 正常会提示 "Hi aadnapp! ..."
  git -C /home/whole/data/reawork/weband ls-remote origin
  git -C /home/whole/data/reawork/weband push -u origin main
  ```
  本机所在网络会切断到 GitHub 的 SSH 握手（时好时坏：2026-11-10 上午多次 `Connection reset by peer`，稍后恢复），`https://github.com` 也连不上，只有 `api.github.com` 可用。这时换网络或代理再推；或者打包到别的机器推送，提交与作者原样保留：
  ```bash
  git -C /home/whole/data/reawork/weband bundle create /tmp/weband.bundle main
  git bundle verify /tmp/weband.bundle
  # 拷到能上 GitHub 的机器后：
  git clone /path/to/weband.bundle weband && cd weband
  git remote set-url origin git@github.com:aadnapp/weband.git && git push -u origin main
  ```
- 不入库：`sifli-sdk/`、构建输出、`evidence/**/*.bin`、`docs/img/`、`.vscode/`（见 `.gitignore`）。
- M2 起每个研发工作项在独立 worktree 里做，完成后再合回 `main`：
  ```bash
  git -C /home/whole/data/reawork/weband worktree add .worktrees/<名字> -b <分支名> main
  ```
- 推到远端前：把 `sifli-sdk` 子模块的 URL 改回官方地址（当前指向本地 `.git/modules`）。
- **参考设备的名称和相关标识不进远端**（2026-11-13 用户要求，两仓历史已于当天改写并强推：Weband `origin/main` `008b597`→`8085c80`，open-company `fork/main` `df29ded`→`db25849`）：
  - 本机资料目录用中性别名 `/home/whole/data/reawork/refdevice`、`refdevice-v1`、`refdevice-files/`（都是符号链接；真名与来源只记在本机 `refdevice-files/SOURCES.txt`）。文档、代码注释、提交说明一律写「参考设备」、`sf32lb52-refboard-v1`、"App 的 BLE 同步类"这类中性写法。
  - 两个仓库都装了本地 git hook，拦截含这些标识的提交内容、提交说明和推送（`--no-verify` 跳过提交检查的，推送时仍会被拦）。hook 不在仓库里，**新 clone 后要重装**：
    ```bash
    G=/home/whole/data/reawork/refdevice-files/name_guard.sh
    for n in pre-commit commit-msg pre-push; do ln -sfn $G <仓库>/.git/hooks/$n; done
    ```
  - 改写前的完整备份：`refdevice-files/backups-2026-11-13/`（两仓 `*.bundle`、ref 列表、旧→新 SHA 对照 `sha-map.txt`）。要恢复旧远端：`git clone <bundle>` 后 `git push --force origin main`（会把旧名字带回远端，非必要不要做）。
  - 改写工具 `refdevice-files/scrub.py`（`git filter-branch --tree-filter "python3 scrub.py tree" --msg-filter "python3 scrub.py msg"`），以后如再发现漏网的标识，按同样做法处理并重新核对。
  - GitHub 上旧提交页面可能在一段时间内仍能按旧 SHA 打开；要彻底清除需联系 GitHub 支持。

### 6.8 BLE 联调用的 USB 蓝牙适配器（UGREEN，需要 sudo）

本机用 UGREEN 适配器（USB `2b89:8761`，芯片 RTL8761B）当 BLE central。Ubuntu 20.04 的 5.15 内核**不认这个 ID**，不打补丁时驱动不给芯片下载固件，芯片停在 ROM，扫不到任何设备。2026-11-11 做了两件事让它可用：

1. **补丁版 btusb**：`~/src/btusb-2b89/`，源码取自 Ubuntu 内核 git 标签 `Ubuntu-hwe-5.15-5.15.0-139.149_20.04.1`（未打补丁时 srcversion 与原装模块一致），只在 `blacklist_table` 加一行 `2b89:8761 → BTUSB_REALTEK`（`ugreen-2b89-8761.patch`）。装在 `/lib/modules/5.15.0-139-generic/updates/btusb.ko`。
2. **固件**：内核要的是 `rtl8761bu_fw.bin` / `rtl8761bu_config.bin`，本机 linux-firmware 包里没有，从 linux-firmware 上游下载后手工放进 `/lib/firmware/rtl_bt/`。

检查是否正常：
```bash
modinfo -F srcversion btusb                 # 15CF02527CA99AE214C3561 = 补丁版
sudo dmesg | grep -i "RTL" | tail -4         # 应有 loading rtl8761bu_fw.bin 和 fw version 0x...
hciconfig hci0 version                       # Subversion 不是 0x8761 就说明固件已加载
```

**内核升级后适配器会失效**（新内核用回原版 btusb）。用新内核的源码重做：
```bash
cd ~/src/btusb-2b89
K=$(uname -r)                                 # 例如 5.15.0-140-generic
# 标签名按 /proc/version_signature 写，形如 Ubuntu-hwe-5.15-5.15.0-140.150_20.04.1
T="Ubuntu-hwe-5.15-<版本>_20.04.1"
B="https://git.launchpad.net/~ubuntu-kernel/ubuntu/+source/linux/+git/focal/plain/drivers/bluetooth"
for f in btusb.c btintel.h btbcm.h btrtl.h; do curl -fsS -o $f "$B/$f?h=$T"; done
make -C /lib/modules/$K/build M=$PWD modules && modinfo -F srcversion ./btusb.ko   # 先确认与 modinfo -F srcversion btusb 相同
patch -p0 btusb.c < ugreen-2b89-8761.patch && make -C /lib/modules/$K/build M=$PWD modules
sudo install -D -m 644 btusb.ko /lib/modules/$K/updates/btusb.ko && sudo depmod -a
sudo modprobe -r btusb && sudo modprobe btusb
```

撤回（恢复原版驱动，固件文件留着无害）：
```bash
sudo rm /lib/modules/$(uname -r)/updates/btusb.ko && sudo depmod -a
sudo modprobe -r btusb && sudo modprobe btusb
```

### 6.9 录音（M3）：取回、BLE 拉取、录音区修复

录音存在 fs_region（FAT，4 MB，`0x128A0000`）的 `/weband/rec/NNNNNN.ogg`。已用超过 2/3 时固件自动裁剪：先删手机已确认的（`ACKED.txt`），再删最旧的。

- **串口命令**：`rec`（状态：段数、底噪、门槛、剩余空间）、`rec ls`、`rec idea on|off`（原样连续录，测试用）、`rec clear`（一次删几百个文件会卡约 45 s 并丢音频，少用）。
- **关串口会复位板子**（CH340 RTS 接复位），正在录的那段会丢。连续测试时用常驻进程占着串口，命令写进 FIFO：
  ```bash
  cd /home/whole/data/reawork/weband          # 或 M3 的 worktree
  python3 scripts/console_daemon.py <日志> /tmp/weband_con.fifo &
  echo "rec" > /tmp/weband_con.fifo
  echo "__quit__" > /tmp/weband_con.fifo      # 停止（会复位板子）
  ```
  刚烧录完第一次打开时偶尔收不到数据：发一条 `rec`，没回应就停掉重开。
- **经 BLE 拉取（不复位板子，和原版 App 1.3.1 走同一协议）**：要 6.8 的 UGREEN 适配器；板子未配对时直接用，已配对时加 `--token <令牌hex>`。
  ```bash
  python3.10 scripts/ble_pull_check.py <输出目录>                    # 拉完所有未确认的文件，逐个校验大小/CRC 并用 ffmpeg 解码
  python3.10 scripts/ble_pull_check.py <输出目录> --drop-seq 40      # 故意丢一块，测重传
  python3.10 scripts/ble_pull_check.py <输出目录> --cut-after 20000  # 中途断线，测续传
  ```
  拉完的文件在板上记为已确认，存满时优先被删。实测约 47 KB/s。
- **经下载口整区读出**（会复位板子，先停掉 console_daemon）：`scripts/pull_recordings.sh <输出目录>`，用 mtools 取文件、ffmpeg 解码。
- **录音区损坏的修复**（2026-11-12 实际做过一次）。现象：`ls /weband/rec` 列出一串 `BAD file: ?`，`df` 显示 0 空闲。这会覆盖整个录音区，原有录音全部丢失，先问负责人。
  1. 用 `pull_recordings.sh` 或 `sftool read_flash <img>@0x128A0000:4194304` 先只读备份整区，`fsck.fat -n <img>` 看坏在哪。
  2. `fsck.fat -a` 清不掉 0xFF 的目录项时，在主机上重建：保留原引导扇区，清零 FAT 和根目录（FAT12 头 3 字节为 `F8 FF FF`），`mmd ::/weband ::/weband/rec`，再 `fsck.fat -n` 必须干净。注意 `/weband/pair.token`（配对令牌）也在这个区，若存在要先用 `mcopy` 取出、重建后放回。
  3. `sftool ... write_flash --verify <img>@0x128A0000`，再整区读回比对 SHA-256，开机看 `df` 和 `rec`。
  步骤记录在 Weband `evidence/digest.md`（2026-11-12「fs_region 修复」）和 `evidence/0018_m3_xfer/fs_corrupt/`。
- **已知风险**：NOR 上的 FAT 改目录时（删文件、建文件）如果掉电或复位，整个目录可能丢失，不只是正在写的那一段。掉电安全方案待定。

### 6.9b 电源键（M4，KEY1 = PA34，按下为高）

| 操作 | 板子做什么 |
|---|---|
| 单击 | 开始/结束一段灵感录音（不过门控、单独成段），到时自动结束：默认 60 s，App 可用 `{"type":"idea_config","timeout_s":10..600}` 设置，`{"type":"idea_toggle"}` 也能开关 |
| 双击 | 重新配对：删配对令牌、清 BLE 绑定、重启；正在录灵感时先结束并封好这段再做（2026-11-23 起，原厂是等录完） |
| 长按 6 s | 重启。Nano 上按住 10 s 是硬件复位 |

- 按得太短（< 40 ms）不算单击；开机时按着的键要先松开才识别。
- 2026-11-23 起固件不要求 BLE 链路加密、连接时也不发安全请求（与原厂 V1 一致，证据 `0089`），手机不再弹系统配对框。安全只靠 App 层令牌 + HMAC 鉴权。之前烧过旧固件的手机若系统蓝牙里还留着旧绑定，可以删掉（手机"忽略此设备"，本机 `bluetoothctl remove <地址>`），不删一般也能连。
- 台架脚本已改为"在同一次扫描里发现并连接"（`ble_m2_check.py` 的 `connect_live`），因为 Ubuntu 20.04 的 BlueZ 在扫描停止时会删掉未绑定设备的对象。

### 6.10 固件 OTA（M5，经 BLE）

走设备厂商 SDK 自带的离线包 DFU（与参考设备 V1 同一条路）：手机经设备厂商串口传输服务（UUID `00000000-0000-0000-6473-5f696c666973`）发包，板子存进 `dfu_download_region`（0x780000，1152 KB），重启进 `dfu.bin`（0x720000）安装，再重启进新固件。安装中掉电后能恢复（2026-12-02 Nano 实测五轮通过，靠 SDK 下载区安装标记，证据 Weband `evidence/0147_fw2_ota_session_nano/`；V1 掉电没测）。

- **必须先开窗**：只有已鉴权的连接发过 `{"type":"arm_ota"}`，并且在 5 分钟窗口内，板子才接收升级包。没开窗时 START 被拒（`USER_REJECT`），下载区不擦；传输中窗口过期，END 被拒、不安装。开放模式（未配对）下 `arm_ota` 也会被拒，要先配对。
- **离线包不签名、不加密**，开窗闸门是唯一防线。不要把 `arm_ota` 的鉴权要求放宽。
- **打包**（用 SDK 管理的 Python 环境，不改 SDK）：
  ```bash
  cd /home/whole/data/reawork/weband
  scripts/make_ota_pkg.sh app/project/build_sf32lb52-weband_hcpu /tmp/weband_ota.bin            # 只含主程序
  scripts/make_ota_pkg.sh app/project/build_sf32lb52-weband_hcpu /tmp/weband_ota.bin --with-dfu # 连安装器一起升级
  ```
- **台架升级**（要 6.8 的 UGREEN 适配器；串口最好由 6.9 的 console_daemon 占着，便于看板上日志）：
  ```bash
  python3.10 scripts/ble_ota_check.py /tmp/weband_ota.bin --pair-log <console_daemon 日志>   # 未配对：先配对（令牌只存 /tmp）
  python3.10 scripts/ble_ota_check.py /tmp/weband_ota.bin                                   # 用上次保存的令牌
  python3.10 scripts/ble_ota_check.py /tmp/weband_ota.bin --deny        # 不开窗，应被拒
  python3.10 scripts/ble_ota_check.py /tmp/weband_ota.bin --cut-after 100   # 中途断线后续传
  python3.10 scripts/ble_ota_check.py /tmp/weband_ota.bin --expire 310      # 开窗后等过期，应被拒
  ```
  约 11 KB/s，53 万字节的包约 46 秒。成功后板子自动重启两次，串口 `fw` 命令看构建标识；要确证，用 sftool 回读主程序区与 `output/main.bin` 比对。`ota` 命令看闸门状态（armed、剩余毫秒、接受/拒绝计数）。
- **原版 App 不会给 Weband 推包**：它按设备状态里的 `hw` 字段挑参考设备的升级包，我们的固件不报这个字段，App 会提示"尚未确认当前设备板型"。这是有意的，防止原厂固件写进 Weband。
- **自家 App 升级（待办49，分支 `app-ota-session`，未合入 main）**：App 自带升级包清单，下发前校验长度、SHA-256、CRC-32、`hw` 与版本（低于设备当前版本的拒绝），通过后才发 `arm_ota`；传输中断电后需重新点升级，从头重传。Nano 真机证据 Weband `evidence/0152_todo49_app_nano_ota/`。同次开机断链续传没测。
- **刷坏了**：随时可以用 6.3 的 UART + sftool 重新烧录，不依赖 OTA。
- 已知：板上 rt_tick 比真实时间慢约 1%（空闲实测），5 分钟窗口实际会长几秒。

---

## 7. 常见故障

| 现象 | 原因 | 处理 |
|---|---|---|
| 串口回车没反应 | 用了 `screen`，RTS 把芯片按在复位里 | 改用 6.4 的 miniterm 命令；`screen -ls` 清掉残留会话 |
| `Device or resource busy` | 串口被别的程序占用 | `fuser -v "$PORT"` 找到进程，先正常退出它 |
| 开机日志 `hard fault on thread: main` / `STKOF` | 线程栈不够（2026-11-12：main 线程 2 KB，开机裁剪时溢出） | 看故障转储里哪个线程 100%，加大栈（main 在 `proj.conf` 的 `CONFIG_RT_MAIN_THREAD_STACK_SIZE`）；重的活放到大栈线程 |
| `storage low, segment not opened` 刷屏、`rec` 显示 free=0 | 录音区满且裁剪删不掉文件，多半是目录已坏 | 见 6.9「录音区损坏的修复」 |
| 出现 `msh />msh />` | 用了 `--eol CRLF` | 改成 `--eol CR` |
| 命令被截断、`command not found` | 一次粘贴了多行 | 一条一条打 |
| guard 返回 1 但其实没检查 | 系统 node v10 跑不了 ES module，或没装 `gh` | 确认 env 里 `NODE_DIR` 正确；`run-task.sh` 会先检查，不满足时以 127 退出 |
| 夜间日志全是 `gh ETIMEDOUT` | 本机 23:30–09:00 断网 | 需要联网的任务不要排在这个时段 |
| `KIRO_API_KEY not set`（退出码 78） | env 文件没填或没权限读 | 见 3.2 |
| 烧录 `sftool` 连不上 | 串口被占用，或板子没接好 | 先查 `fuser`；重新插拔 USB-C 后看 `ls /dev/ttyUSB*` |
| 手机重启后 `adb connect <手机IP>:5555` 被拒绝 | 目标手机 目标手机 是 Android 9，没有无线调试；无线 adb 靠 USB 里 `adb tcpip 5555` 打开，手机重启后失效，改 `persist.adb.tcp.port` 需要 root | 重启后先用 USB 连一次，执行 `adb -s <序列号> tcpip 5555`，拔线后 `adb connect <手机IP>:5555`；`adb tcpip` 会重启 adbd，别在 `adb install` 或抓日志进行中执行；路由器给手机做 DHCP 固定 IP；长时间实测直接用 USB |
| `sftool` 探测后串口出现 `msh >`，有 `burn_*`、`is_driver_mode` 命令，`fw` 报 not found | `--after no_reset` 把芯片留在下载 stub，不是固件坏了 | 在 msh 里 `reboot`；以后探测一律带 `--after soft_reset`（2026-12-18，证据 `0220`） |
| 串口 0 字节、`sftool` 连不上芯片，V1 板没有指示灯 | 电池深度放电（2026-12-17 实测 3472 mV 后失联），不是固件坏 | 接充电器充约 1 小时再读串口；用 `fw`、扫描广播名判断状态，不看灯 |
| `whoopsie` 长时间 100% CPU | 卡在上传 `/var/crash` 里的大崩溃报告 | 见第 4 节「whoopsie 占满 CPU」 |
| Kiro 突然退出，崩溃报告 `Signal: 5` | 多半是子进程被外部 SIGTERM 后 GPU 进程不可用，不是 Kiro 自身 bug | 查 `journalctl` 里同一时刻的 OOM 和进程终止记录，见第 4 节 |
| 晚间盘点把产品标成 blocked | `goal.md` / `handoff.md` 缺失或太久没更新 | 更新产品目录下这两份文件 |
| 报告「产品待办」标题下有黄色「handoff.md 的最近更新…旧 N 天」警告 | `handoff.md` 比活动日志旧超过 1 天，待办可能过期 | 回看「待办」并更新「最近更新」 |
| 报告「产品待办」下有黄色「以下待办在「现状」里已写成通过或已合入」 | 「现状」写了做完，待办表没删 | 确认后删掉该条待办；是误报（比如还有剩余项）就把标题写成「…剩余验证」 |
