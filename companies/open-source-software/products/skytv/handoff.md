# SkyTV 交接（handoff.md）

最近更新：2026-12-24（电视端真机验证完成并连做三次提交 `2a0f0d2`/`04354f7`/`1d8ea7d`：ASR 日志读取与解析端到端通过、按键注入权限边界已由系统日志证实、真机回归发现的「日志截断重放历史结果」缺陷已修（65 条→0 条）、主机端单测 55 项全绿，证据 `evidence/0002_tv_device_verification/` 与 `evidence/0003_tv_asr_log_replay_fix/`；分支 `feature/tv-m1-core` 未合并未推送）

## 交接卡
- **做了什么**：2026-12-24 第三次拍板把语音入口改为取电视本机 ASR 文本、第四次拍板答复四项遗留（BLE 语音暂不启用、ASR 结果驱动 + 短会话窗口、文本入百炼、拾音路径不追究），均已按公司准则第十一节回写 `AGENTS.md`、`goal.md`、`docs/`；同日建立电视端 Kotlin 工程 `tv/`（`:core` 纯 JVM + `:app` Android 12 系统应用）并提交 `c2db11a`；**随后上真机（Hisense_TV / Android 12）验证并连做三次提交**——`2a0f0d2` 电视端包结构统一到 `com.skytv.tv`（修真机首装 `ClassNotFoundException`）、修 BLE 运行时权限、通知渠道时序、Service 构造期 NPE，并按真机事实纠正按键注入的权限边界（反射入口可用，但普通安装被系统 `InputDispatcher` 拒绝）；`04354f7` 补工程说明；`1d8ea7d` 修真机回归发现的 ASR 日志截断重放缺陷（重放 65 条→0 条）；主机端单测增至 55 项全绿。
- **证据路径**：`evidence/0001_tv_host_unit_tests/`（工程与单测基线）、`evidence/0002_tv_device_verification/`（真机验证：构建日志 + JUnit XML + `device-logs.txt`）、`evidence/0003_tv_asr_log_replay_fix/`（截断重放缺陷与回归：构建日志 + JUnit XML + `regression-device-log.txt`）。
- **未决项**：等用户：确认把 `feature/tv-m1-core`（`c2db11a`、`2a0f0d2`、`04354f7`、`1d8ea7d`）合并回 `main` 并推送、登记 `scripts/cron/daily-main-flow.sh`、提供 BLE 设备固件硬件（仅控制通道）、确认目标电视刷写镜像与平台签名构建方式、给电视配置百炼凭据；等 Agent：拿到凭据后在真机上验证 `conversation.item.create` 文本事件与端到端联动。
- **下一步**：把电视端工程合并回 `main`（需用户确认），随后在真机上跑「ASR 文本 → 百炼 Realtime → 遥控器动作 → 焦点变化」全链路；按键注入要真正落地，需平台签名 / `priv-app` 预授予 `INJECT_EVENTS`，或改走系统侧 Framework 接口。

## 现状
- 代码仓 `git@github.com:aadnapp/skytv.git` 已克隆到 `/home/whole/data/src/skytv`，`main` 为 `756ea8f`；主工作树有未跟踪 `demos/` 与未提交的 `.gitignore` 改动（同一份改动已在分支里入库，合并前需先清理，否则 merge 会被拒）。
- 电视端工程在独立工作树 `/home/whole/data/src/skytv-wt/tv-m1`、分支 `feature/tv-m1-core`、提交 `c2db11a` + `2a0f0d2` + `04354f7` + `1d8ea7d`：`:core` 纯 JVM（BLE 帧编解码、遥控器键码映射、ASR 日志解析/访问分级/新鲜度判定、百炼 Realtime 事件与会话状态机、WebSocket 客户端），`:app` Android 12 系统应用（常驻前台服务、ASR 日志监听、`MediaProjection` 采集、按键注入、BLE GATT 控制通道、权限引导页）；工程说明 `tv/README.md`。
- 主流程测试命令已固定：分支未合并时 `cd /home/whole/data/src/skytv-wt/tv-m1/tv && ./gradlew --no-daemon :core:test :app:testDebugUnitTest`（已实测 `BUILD SUCCESSFUL`），合并回 `main` 后改为 `cd /home/whole/data/src/skytv/tv && ./gradlew --no-daemon :core:test :app:testDebugUnitTest`；共 **55 项全绿**（`:core` 53 + `:app` 2），证据 `evidence/0001_tv_host_unit_tests/`、`evidence/0002_tv_device_verification/`、`evidence/0003_tv_asr_log_replay_fix/`。
- **真机结论（Hisense_TV，Android 12 / SDK 31，`192.168.1.8:5555`，普通安装 uid 10073）**：ASR 日志 tail 路线**可行**（「所有文件访问」即可读到，解析出 `rec`/`eof`/`conf` 正确）；服务可稳定存活；按键注入**反射入口可用但普通安装被拒**（`INJECT_EVENTS` 是签名级权限，系统 `InputDispatcher` 打印 `Asynchronous input event injection permission denied.`）；后台启动清单 receiver 在 Android 12 被禁，自检只能走前台 Activity；厂商 JSON 不严格（`rec:今天天气` 未加引号），解析须开 lenient；**日志被截短时按偏移读取会重放当天历史结果**（实测 65 条、11 条 `eof=1`），已改为「文件身份判轮转 + 行时间戳判新旧」，回归重放 0 条。
- 决策口径已按 2026-12-24 第四次拍板定稿：语音入口取电视本机 ASR 文本、文本经 `conversation.item.create` 下发、ASR 结果驱动 + 短会话窗口（空闲 30–60 s 自动关闭）、BLE 只做控制通道、拾音路径不追究。
- 百炼华北2（北京）已开通，`~/.config/skytv/env`（权限 600）含 `DASHSCOPE_API_KEY` / `BAILIAN_WORKSPACE_ID`；`compatible-mode/v1/models` 200、Realtime WebSocket 101 + `session.created` 已验证；`conversation.item.create` 文本事件未实测（**电视上还没有凭据**）。
- 电视本机 ASR 原型 `demos/speechprobe/` 的源码与 `asr_capture.log` 已随 `2a0f0d2` 入库（构建产物排除）。
- 本产品暂无值班任务文件；`scripts/cron/daily-main-flow.sh` 未登记本产品（CodeBuddy 不改 `scripts/cron/`）。

## 已完成功能
### 功能
- 2026-12-24 **修 ASR 日志截断导致的历史结果重放并提交 `1d8ea7d`**：真机回归发现日志变短时偏移归零会把当天 65 条历史结果整段重放（11 条 `eof=1`，按会话触发口径会凭空建 11 次百炼会话）；改为「文件身份判轮转、行时间戳判新旧」，回归重放 0 条；新增 `AsrLogFreshness`、`AsrLogFile.fileKey` 与 10 项单测，55 项全绿（`evidence/0003_tv_asr_log_replay_fix/`）。
- 2026-12-24 **真机验证并提交 `2a0f0d2` + `04354f7`**：包结构统一到 `com.skytv.tv`（修真机首装崩溃）、BLE 运行时权限与扫描保护、通知渠道先于 `startForeground`、Service 惰性构造修真机 NPE；按键注入按真机事实改为「已提交」语义并暴露 `INJECT_EVENTS` 权限状态；新增权限引导页与 ASR 访问分级；`demos/speechprobe/` 源码入库（`evidence/0002_tv_device_verification/`）。
- 待办9（2026-12-24 完成）：第四次拍板答复四项语音待定——BLE 设备传送语音暂不启用、触发方式 = ASR 结果驱动 + 短会话窗口、ASR 接入百炼的输入形态 = 文本、电视 ASR 物理拾音路径不追究；结论已回写 `AGENTS.md`、`goal.md`、`docs/research-2026-12-24.md` 与 `docs/ble-protocol.md`，旧条目按第十一节保留并注明。
- 2026-12-24 电视端工程 `tv/` 建立并提交 `c2db11a`（分支 `feature/tv-m1-core`）：`:core` 协议与会话层、`:app` Android 12 系统应用；主机端单测 39 项全绿（`evidence/0001_tv_host_unit_tests/`）；主流程测试命令已固定并写入产品 `AGENTS.md`。
- 2026-12-24 第三次拍板语音入口变更并按第十一节全量回写；`demos/speechprobe/` 电视 ASR 原型实测取到 `eof=1` 识别文本。
- 2026-12-24 启动调研、模型与接入路线选型、BLE 方案 A 与协议契约、产品约定与目标/交接文档、百炼凭据连通性验证、代码仓初始化。

## 待办

### 电视端
|id|内容|
|---|---|
|1|等 Agent：建立 Android 12 电视端 Kotlin/Java 工程与常驻系统服务骨架。<br>[高][进行中] 工程已在分支 `feature/tv-m1-core` 提交 `c2db11a` + `2a0f0d2`（`tv/` 的 `:core` + `:app`，`SkyTvService` 常驻前台服务）；**真机已验证**：服务稳定存活、ASR 日志可读可解析；未做：`MediaProjection` 采集实测、按键注入实际生效（普通安装被系统拒绝，见待办 11）、BLE 真机连接；证据 `evidence/0001_tv_host_unit_tests/`、`evidence/0002_tv_device_verification/`。|
|2|等 Agent：实现百炼 `qwen3.8-omni-flash-realtime` WebSocket 客户端与会话状态机。<br>[高][进行中] `BailianRealtimeClient`、`RealtimeSession`（ASR 结果驱动 + 短会话窗口）与事件编解码已实现并离线单测通过；未做：真机连真百炼，验证 `conversation.item.create`（`input_text`）真实字段与 `response.function_call_arguments.done` 往返（**电视上还没有凭据**）；音频上行 `input_audio_buffer.append` 按第四次拍板不用，`server_vad` 不参与打断。|
|3|等 Agent：实现 BLE GATT Client（`BluetoothGatt`）与 `docs/ble-protocol.md` 电视侧编解码。<br>[高][进行中] 帧编解码与遥控器键码映射已实现并单测通过（`:core`），电视侧 GATT 客户端已写（白名单扫描、读 `version`、订阅 `ctrl`、`KEY` 帧回调）；真机已修 `BLUETOOTH_SCAN` 运行时权限崩溃与扫描异常外抛，白名单为空时按设计跳过扫描；未做：真机连接与固件侧联调，BLE 音频承载 `audio_opus` 按第四次拍板暂不启用。|
|8|等 Agent：按 `demos/speechprobe/` 方式把电视本机 ASR 文本结果接入会话主链路。<br>[高][进行中] `AsrLogWatcher` 与 `AsrLogParser` 已实现（tail `/sdcard/speech/logs/YYYYMMDD.log`，解析 `rec`/`eof`/`conf`），解析层 7 项单测通过；**真机端到端已验证**：追加同格式日志行 → 解析出 `rec=skytv端到端自检 eof=true conf=0.93` → 按原字节数回滚，文件字节级一致；**真机回归发现并修掉了截断重放缺陷**（偏移归零把当天 65 条历史结果整段重放，其中 11 条 `eof=1`，会凭空建 11 次百炼会话），改为「文件身份判轮转 + 行时间戳判新旧」后重放 0 条（`1d8ea7d`，`evidence/0003_tv_asr_log_replay_fix/`）；未做：`eof=1` 触发真实百炼建会话与 30–60 s 空闲关闭（等凭据）；需「所有文件访问」（`MANAGE_EXTERNAL_STORAGE`）或进程在 `media_rw` 组；做法见 `docs/research-2026-12-24.md` 7.7 / 7.8 节。|
|11|等用户：确认平台签名 / 系统构建方式，让按键注入真正生效。<br>[高][未开始] 真机实测确认 `INJECT_EVENTS` 是签名级权限，普通安装下反射能拿到 `injectInputEvent` 入口但系统 `InputDispatcher` 拒绝分发（`Asynchronous input event injection permission denied.`）；落地只有两条路：系统构建把应用做成 `priv-app` 并预授予权限，或系统侧改用 Framework 注入接口——需与待办 6 的刷写镜像一起确认。|
|4|等用户：把主流程测试命令登记到 `scripts/cron/daily-main-flow.sh`。<br>[中][进行中] 命令已固定并写入产品 `AGENTS.md`，证据 `evidence/0001_tv_host_unit_tests/`、`evidence/0002_tv_device_verification/`；**路径有两条等价写法**：分支未合并时跑 `cd /home/whole/data/src/skytv-wt/tv-m1/tv && ./gradlew --no-daemon :core:test :app:testDebugUnitTest`（当前可跑，已实测 BUILD SUCCESSFUL），合并回 `main` 后跑 `cd /home/whole/data/src/skytv/tv && ./gradlew --no-daemon :core:test :app:testDebugUnitTest`；cron 登记应写合并后的那条，否则分支一合并就失效；CodeBuddy 不改 `scripts/cron/`，登记交用户或 Kiro 侧；值班任务文件待登记后补。|
|10|等用户：确认把 `feature/tv-m1-core` 合并回 `main` 并推送远端。<br>[中][未开始] 本地已有 `c2db11a`、`2a0f0d2`、`04354f7` 三个电视端一侧提交；合并与推送属对外操作，按公司准则需先确认；**合并前主工作树有两个拦路项**（`/home/whole/data/src/skytv`，`.gitignore` 有未提交改动、`demos/` 未跟踪但内容已进分支，会导致 merge 被拒），先执行：<br>`cd /home/whole/data/src/skytv && git checkout -- .gitignore && mv demos /tmp/skytv-demos-backup && git merge feature/tv-m1-core`<br>合并后再推远端。|

### BLE 设备固件
|id|内容|
|---|---|
|5|等用户：提供 BLE 设备固件实际硬件与开发板。<br>[高][未开始] 只需支持 BLE GATT Server 的板子即可；按 `docs/ble-protocol.md` 独立实现 GATT Server 与控制通道（`ctrl`/`version`/`KEY`/配对绑定），一次提交只改一侧。状态注：BLE 语音暂不启用，固件侧本轮不实现本地唤醒词与 Opus 编码（第四次拍板）。|

### 通用
|id|内容|
|---|---|
|6|等用户：确认目标电视的具体刷写镜像与构建方式。<br>[中][未开始] 不关注具体型号，系统构建在别处；真机端到端验收前需可用镜像；与待办 11 的平台签名要求合并确认。|
|7|等 Agent：真机端到端联调与证据归档。<br>[中][进行中] 已完成：电视本机 ASR 文本读取与解析、日志截断重放缺陷修复（`evidence/0002_tv_device_verification/`、`evidence/0003_tv_asr_log_replay_fix/`）；未做：ASR 文本（`eof=1`）→ 建立或复用百炼 Realtime 会话 → 屏幕帧 → 动作执行 → 焦点变化 → 播报（等凭据、平台签名）；证据落 `evidence/NNNN_` 并按第十节更新本表状态。原「BLE 唤醒 → 语音上行」起点已被 2026-12-24 第三次拍板取代，第四次拍板进一步确认 BLE 语音暂不启用。|

> 待办编号已用到 11；新条目取 12。
