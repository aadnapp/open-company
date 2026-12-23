# Weband 当前目标

- 产品：Weband（`incubating`），对标参考设备的 SF32LB52 硬件产品，本阶段只做固件。
- 代码仓库：`/home/whole/data/reawork/weband`，远端 `git@github.com:aadnapp/weband.git`（私有）；`codebaseId` 待建公开仓库后补。
- **开发版与正式版（2026-11-20 用户定）：两者唯一的差异是广播的设备名**。开发版用参考设备的名字前缀（原版 App 认的那个，值只放在仓库外 `~/.config/weband/adv_name`，按红线 3 不入库），正式版用 `Weband`。其它行为一律相同：都只用按键配对（`button_confirm`），都不允许输码配对，都把配对码打到串口（用户 2026-11-20 定：打印两个版本都留着）。
  - 已落实（待办17，2026-11-20）：开发版环境变量改为 `WEBAND_DEV_BUILD=1`，只换广播名；`WEBAND_LOG_PAIR_CODE` 与开发版提示已删；`WEBAND_KEY_DEBUG=1` 仍另加按键调试日志。
- 硬件（2026-11-17 用户确认）：**主力是参考设备 V1 实物，刷 Weband，板级 `sf32lb52-weband-v1`**。SF32LB52-DevKit-Nano-R16N16（板级 `sf32lb52-weband`）只作开发板用，下文标「仅 Nano」的限制不适用于 V1。
- **每日主流程测试的端到端用例（2026-12-15 完成，待办78）**：主机仿真「按键 → 录音 → 封存 → 传输 → App 接收」，固件 `8c2361f`、App `4f61880`，证据 `evidence/0211_task_e2e-main-flow/`，已在每日 18:00 主流程测试范围内。遗留：没接板子，没测真实 BLE 与手机；两个发现见 `handoff.md` 待办79、80。
- **休眠线抬高与 App 低电推送提醒（2026-12-18 用户要求，分支 `low-battery-raise`，待审阅，未合入 main）**：固件 `81ba344` 把休眠线 3400→3500 mV、开机下限 3500→3650 mV（`boards/sf32lb52-weband-v1/Kconfig.board` 的 `WEBAND_V1_SHUTDOWN_MV`、`WEBAND_V1_BOOT_FLOOR_MV`）(2026-12-18 用户授权改定为 3550 mV(23%),取代 81ba344 的 3650;新提交 ea52661,与 App f943ad8 无依赖)；App `f943ad8` 在电量 ≤30% 与 ≤22% 各推送一次（`LowBatteryPolicy.kt`）。证据 `evidence/0221_task_low-battery-raise/`。未烧录、未装机、未上板。遗留：V1 电池无法断开、休眠后仍有漏电（待办84）。此前 3400/3500 mV 的取值（里程碑 `1263e2a`、`0141` 实物触发）已被本条取代。 2026-12-18 真机核对（`evidence/0222_lowbatt_ota_realtest/`）：已经 App OTA 烧入白壳 Weband-44BS（固件 `ea52661`，`batt` 报 `floor=3550 shutdown=3500`，与 `Kconfig.board` 一致）并装 OPPO（App `f943ad8`），录音与重连正常；休眠线与开机下限的真实行为、低电提醒真实触发都没测（待办83）；发现后台同步关闭时不提醒（待办85）。仍未合入 main、未推送。 2026-12-18 用户定后台同步关闭时也照发（待办85）：分支 `lowbatt-notify-sync-off` 提交 `ea250c6`（仅 `mobile/`，固件无改动）把低电判定搬到进程级 `LowBatteryNotifier`，单测与 `assembleDebug` 通过、评审 APPROVED，证据 `evidence/0225_task_lowbatt-notify-sync-off/`；限制：App 被杀或无连接时拿不到电量不发；真机未测、未合入 main、未推送。 2026-12-18 待办83 越线事件（用户选定理解 B）：固件分支 `batt-cross-events` `317374b`（基线 `ea52661`）放电越过 30%/22%/3500 mV 时往 `batt.csv` 写事件 `batt cross <点>`，主机测试与固件构建通过、评审 APPROVED，证据 `evidence/0226_task_batt-cross-events/`；未上板、未合入 main、未推送。 2026-12-18 待办82/83/85 已合入本地 main（`f672aac`、`6819a8f`，未推送、未打 tag；上面「未合入 main」是合入前写的）：固件 `afbbdfe`（main 加仅改 `VERSION`=2.15.45，debug）经 App OTA 烧入白壳 Weband-44BS，`batt` 报 `floor=3550 shutdown=3500`，OPPO 装 App，同步开关开关正常，证据 `evidence/0227_merge_ota_realtest/`；真实越线事件（30%/22%/3500 mV）、真实低电提醒、休眠线真实触发没测（待办83、85）；同步关闭后 id=1001 通知记录残留原因未查。

- **手机端录音与转写合到同一视图、点转写文字跳转音频位置（2026-12-23，已合入 Weband 本地 `main`，合并区代码 `0f06a0f`，只改 `mobile/`，未推送）**：底栏四页（今天/录音/记忆/设置），录音详情上播放下转写。代码与单测完成、评审 APPROVED，证据 `evidence/0246_task_mobile-transcript-seek/`、`evidence/0252_task_mobile-merged-recording-transcript/`。华为真机补测（`evidence/0251_hw_mobile_merged_recording_transcript/`，提交 `fb2a687`）同区显示、往回跳、按字定位、高亮、就地 seek、切换录音通过；缺文件真机提示、转写按钮、听辨比对未测（`handoff.md` 待办102）；读屏只能从句首播放。
## 当前阶段目标：阶段 1（Phase 1）原版 App 互通（2026-11-18 用户提出）

**内容**：在参考设备 V1 实物上刷我们自己的固件（Weband），能和参考设备的原版 App 正常通信和交互。
（层级说明：「阶段」是比 M0–M5 里程碑更高一层的目标，M0–M5 是实现它的功能块；阶段 1 不占用 M 编号，与 `AGENTS.md` 的 M1 无关。）

**结案条件（2026-11-18 用户定）**：用原版 App 在真机上完成：发现并连接 → 配对 → 鉴权 → 状态显示 → 录音同步 → 解绑，全程无报错，串口日志与 App 现象留证。验收用 oppo 手机 + App 1.4.0。

**状态：结案条件已全部通过（2026-11-18，Weband `evidence/0046_v1_app_interop/`）**，但板上跑的是台架版，见遗留。重新绑定后"正在验证设备"循环约 10 分钟的问题已修（App 1.4.0 鉴权后等 `device_features`），关开蓝牙后约 1.4 s 进入已连接。
- 用户决定：`hw`=1；`fw_version`（`1.15.35`）与电量字段同参考设备（**已被取代**：同日 Weband `68a9010` 把默认改为 `hw`=2、`fw_version` 取自 `VERSION`（2.15.35 起），原因是原版 App 只对 `hw`=2 且 `caps` 含 `button_pair` 走按键配对，`hw`=1 一律要输码而 Weband 无屏；2026-12-02 用户再次确认 `hw`=2 表示参考设备 v2。以代码 `app/src/mb_proto.h` 为准）；App 下载到升级包后设备不升级（App 发的 `arm_ota` 回 `denied`，升级包开头即被拒）。
- 为互通补的固件改动（已推送 Weband `origin/main` = `73447b6`，含后来补的 `device_features`）：`device_status`；广播带服务 UUID `…ef0`；新增 App 写命令用的控制特征 `…ef2`；广播名前缀可由本地构建覆盖（用户要求用参考设备的名字前缀，名字不入库）。
- 遗留：
  1. 板上现跑正式版 Weband `5b192fd`（2026-11-23，`0090_v1_no_link_enc_repair_over_idea/`，广播 `Weband-XXXX`，已推送 `origin/main`）。此前（2026-11-18）跑的是开发版 main.bin `7c8be8e9…`（`0050_v1_dev_hw2_default/`）。
  2. **无屏配对：已定（2026-11-18 用户）采用按键配对（`button_confirm`），开发阶段支持从串口看配对码**。标签码、LED 报码不做。**正式版收到输码配对回明确拒绝**（用户定）：Weband `6db9588`，回 `{"type":"pair_result","status":"unsupported_method"}`（V1 固件里的状态串），不生成码；开发版照旧输码。V1 现跑开发版 main.bin `7c8be8e9…`（`0050_v1_dev_hw2_default/`；`0047` 的 `a85f04e5…` 是之前一版）。
     - 构建（Weband `948150c`，2026-11-20 待办17 改）：两个版本都把配对码打到串口，都只用按键配对；`WEBAND_DEV_BUILD=1` 编开发版，只换广播名。正式版 V1 编译确认镜像里没有配对码字符串。命令见 `docs/operator-manual.md` 6.2。
     - 影响（2026-11-19 更正）：原版 App 的配对方式由 `hw` 与 `caps` 决定。`hw=1` 时只发输码，所以报 `hw=1` 的正式版不能用原版 App 配对；现在默认报 `hw=2` 且 `caps` 含 `button_pair`，原版 App 发 `button_confirm`，已实测配对通过（`evidence/0048_v1_hw2_button_pair/`、`0049_v1_hw2_full_check/`），jadx 核对了判定逻辑（见阶段 2 差异分析）。输码配对现在两个版本都不支持（2026-11-20）。
     - BLE 链路加密（2026-11-23 用户定方案 A）：不要求加密、连接时不发安全请求，与原厂 V1 一致（`evidence/0089_v1_factory_no_link_encryption/`）；此前每部没有系统绑定的新手机都会弹 Android 配对框、不点就超时。Weband `5b192fd`，V1 实测新手机按键配对通过、不弹框（`0090`）。同一提交里双击清配对改为优先于灵感录音。
     - 已定：正式版收到输码方式的 `pair_begin` 回明确拒绝（`unsupported_method`），见上，`6db9588`。
  2b. **待办：设备能力（`device_features` 的 `caps`）（2026-11-18 用户加入）**。2026-11-19 已核对三项协议与工作量（`refdevice-files/analysis/caps-night-storage-skip.md`）：`transfer_skip` 小、`storage_clear` 中、`night_schedule` 大；`transfer_skip` 已做完（Nano 台架通过、V1 小时队列台架 20/20，待合入 `main`）；用户 2026-11-19 定 `storage_clear`、`night_schedule` 都做，2026-11-20 都已在 V1 真机验证通过（见 `handoff.md`、Weband `evidence/0062_v1_name_clear_night/`）；`caps` 现含 `button_pair`、`transfer_skip`、`storage_clear`、`night_schedule`，`wallpaper_persist` 不做；`ota_session` 固件侧 2026-12-03 完成（待办50），App 侧待办49 进行中（见 `handoff.md`）。现在回空列表 `[]`（App 1.4.0 没有 `transfer_skip` 时直接放行）。V1 固件声明 5 项：`night_schedule`（夜间计划）、`storage_clear`（清空存储）、`transfer_skip`（跳过传输）、`wallpaper_persist`（壁纸保存，Weband 无屏，可能不做）、`ota_session`（OTA 会话）。每项做完再加进列表；各自的命令格式要从 V1 固件字符串与 App 1.4.0 核对。依据：V1 `{"type":"device_features","protocol_version":2,"caps":%s}`；App 缺 `transfer_skip` 时提示"当前固件无法恢复跳过记录"。
  3. App 升级入口未实测（App 内置 v1 包 `1.15.31` < `1.15.35`，预期提示"已是最新"；现在 `hw`=2，App 比较的是它自带的 v2 包 2.15.35，`fw_version` 不低于它才显示"已是最新"）。
  3b. 录音按小时一个文件（2026-11-19 用户要求，与参考设备一致）：已合入 `main`（`01a195e` + 修复 `6ce68e5`，2026-11-23 核对已推送），主机单测与 V1 正式版编译通过。**Nano 实测通过（2026-11-19，Weband `evidence/0057_nano_hourly_rec/`）**：原版 App 1.4.0 一次连接收下 217 个文件（旧 `.ogg` 与小时文件，含 `file_spans`），0 error，文件间空档 6–32 ms（原约 3.4 s）；跨整点封口、热重启续写、清理正常。实测中修了两个缺陷：`file_spans` 帧类型错（App 回 error 并反复重连）、一个旧文件读失败就停传全部旧文件；缺陷期间空间不足，删了 10 个未同步的旧录音。未测：安静小时的空文件、App 同步时状态是否还跳（用户暂不看）、V1 上的 SD NAND、断电续写与休眠保时（Nano 复位即断电）。V1 未烧这一版。
  4. `runtime_hours`（开机小时）、`rec_gap_ms`（固定 0）、电量曲线是自有定义。

## 阶段 2（Phase 2）复现参考设备 App（2026-11-18 用户提出）

**内容**：复现参考设备的 Android App。参考安装包都在本机只读目录 `/home/whole/data/reawork/refdevice-files/`：1.3.1、1.4.0（2026-11-18 从 `refdevice-v1/` 移来）、1.5.0（最新，2026-11-18 加入）。阶段 1 用 1.4.0 验收。做出我们自己的 App，与 Weband 固件配合，补上原版 App 不支持的部分（例如按键确认配对 `button_confirm`、莫斯码配对）。

**起点**：阶段 1 的互通结论，加上本机只读资料里已有的 1.3.1 逆向资料（`refdevice-files/` 与 `refdevice` 下的 APK 分析、协议文档）。

**差异分析 1.3.1 → 1.4.0 → 1.5.0（2026-11-18 用户要求先做，已完成原生模块部分）**：报告在仓库外 `/home/whole/data/reawork/refdevice-files/analysis/app-diff-1.3.1-1.4.0-1.5.0.md`（只读资料，不入库）。方法：`dexdump` 反汇编原生 BLE 模块，三版对比 `const-string`；界面层在 Hermes 字节码里，没有反编译器，只粗看了关键词。要点：
- 不变：GATT（`…ef0/ef1/ef2`）、鉴权、录音传输（MBF1）、`device_status` 字段、按 `hw` 选升级包。
- 1.4.0 新增：能力协商 `device_features`/`caps`（鉴权后最多等约 9 s）；**配对方式由 App 按 `hw` 和 `caps` 选：`hw=1` 一律输码，`hw=2` 且 `caps` 含 `button_pair` 才走按键**；夜间定时关机、清空存储（先 `storage_info` 再带快照校验的 `storage_clear`）、跳过传输记录、壁纸持久化；新上报 `device_settings` / `device_diag` / `device_event`；一批新状态串。内置 v1 包 1.15.31。
- 1.5.0 新增：OTA 会话（能力 `ota_session`，`arm_ota` 带包描述，回 `ota_result`，可 `ota_cancel`）；提示音档位 `buzzer_config`；**在线检查更新**（从参考设备的 GitHub Release 拉清单，下载 APK 与按 `hw` 分的固件包，新增安装权限）。内置 v1 包 1.15.35。App 自身多了声纹/说话人复核、转写重试、技能定时、整机备份恢复等。
- 对 Weband 的影响：
  1. **`hw=2` + `caps` 含 `button_pair`：开发版实测通过（2026-11-18，Weband `evidence/0048_v1_hw2_button_pair/`）**。原版 App 1.4.0 改发 `button_confirm`，单击电源键后 `paired ok method=button_confirm`，App 显示已连接、已加密。为此固件改了：`caps` 声明 `button_pair`（所有构建）；`device_features` 先于 `device_status`；按键的 `pair_ready` / `ok` / `expired` 带 `method` 与 `request_id`，`pair_ready` 带 `confirm_ms`；`request_id` 上限 64；按键窗口 60 s → 30 s（App 上限）。`hw` / `fw_version` 默认仍 1 / 1.15.35，实验用本地变量 `WEBAND_HW_ID=2 WEBAND_FW_VERSION=2.15.35`。
     - **已定（2026-11-18 用户）：正式版与开发版都默认报 `hw=2`、`fw_version` `2.15.35`（`68a9010`）**。代价：App 把设备当方屏版，升级选 v2 包（固件拒装），`fw_version` 按 2.x 比较，壁纸等按方屏处理。
     - **`hw=2` 下其余步骤复测通过（2026-11-18，`evidence/0049_v1_hw2_full_check/`）**：重连鉴权（3 次）、录音同步（38 段）、状态显示（充电中 55%、`v2.15.35`）、升级入口（只显示"已是最新"，内置包更旧）、解绑、按键重新配对（一次单击即成）。
     - 按键：加了调试日志（抖动、40 ms 以下按压、`WEBAND_KEY_DEBUG=1` 时记每次按下松开）。复测 5 次单击（180–360 ms）全部识别，1 次 20 ms 回弹被正确忽略；上次"第一次单击没反应"未复现。App 不显示按键提示文案，原因未查。
     - **新发现缺陷（未修）**：单击开灵感录音偶发立即被判超时关闭。推断是主循环先取时间、开录时再取时间，`now - start` 为负后无符号回绕。
  2. 1.5.0 能在线拿到比 1.15.35 新的固件并发起 OTA；固件对 App 的 `arm_ota`（不带 `"client":"weband"`）一律回 `denied`，已能挡住；`ota_session` 已由待办50（FW-2）完成并合入 main（2026-12-03），固件声明 `ota_session`；原版 App 的 `arm_ota` 不带 `"client":"weband"`，仍回 `denied`。建议在 1.5.0 上实测升级入口。
  3. `storage_clear`、`transfer_skip`、`night_schedule` 不声明时原版 App 对应功能不可用，按需排期（遗留 2b）；`buzzer_config` 因无蜂鸣器不做。

**结案条件（草案，待用户确认）**：自制 App 在真机上完成：发现并连接 → 配对（按键确认）→ 鉴权 → 状态显示 → 录音同步与播放 → 解绑 → OTA，全程无报错，串口日志与 App 现象留证（`evidence/NNNN_app_repro/`）。

**约束**：按 `AGENTS.md` 红线 1 净室实现。APK 与反编译代码只读，不入库，不进 Release；按协议行为和公开 API 重写，不复制代码、名称与图标；App 对外名只用 Weband。`AGENTS.md` 里「本阶段不做手机端 App」已改写为阶段 2 在 `mobile/` 的表述（用户 2026-12-01 定，open-company `d7d9e05`，待办46 ④）。

**已定（2026-11-30 用户）**：② 技术栈 Kotlin Multiplatform，先做 Android，iOS 之后再加（协议与会话逻辑放共用 Kotlin 模块，BLE 各平台原生实现；iOS 需要 Mac、Xcode、iPhone，目前都没有）；③ 代码放 Weband 仓库顶层 `mobile/`，与固件代码完全隔离、不得交叉引用，只靠 `docs/` 协议文档对接（公司准则第九节）。
**已定（2026-11-30 用户）**：① 复现范围只做设备核心流程（结案条件那一串）加备份；转写、声纹、技能等后面再做。「备份」具体指什么（原版 1.5.0 的整机备份恢复，还是只备份录音文件）由 workflow 设计阶段向用户确认。已开 workflow 做设计与实现。
**已定（2026-11-30 用户，原文 `evidence/0123_task_mobile-app/answers.md`）**：备份选对齐原版 1.5.0 的整机便携备份恢复，转写、声纹也要做；本期做每块校验（线协议自有定义，固件走独立分支 FW-1，见 handoff 待办38）；OTA 做完整版（固件先实现 `ota_session` 与 SiFli DFU）；与阶段 1 完全并行，真机联调再协调板子；同意拆期，第一期 = 设备核心流程加块校验，备份、转写声纹、OTA 各自另开 workflow。
**已定（2026-12-02 用户，第三期转写与声纹，待办48）****【2026-12-03 用户改定：模型打包进 APK，不再首次下载】** 原因：国内网络下 App 内下载 GitHub/Hugging Face 模型不可行；原厂就是随包（`assets/models/`，`MODEL_MANIFEST.json`）。取代本条里「模型首次下载、`INTERNET` 只用于下载、下载源 Q1/Q5、断点续传与仅 Wi-Fi」等表述（旧文字不删，以本句为准）；CAM++ 也随包。`INTERNET` 权限随之不再需要，已在实现里不声明（Weband `6176136`，证据 `evidence/0161_task_todo48-bundle-models/`）。 ：端上转写、录音不离开手机；申请 `INTERNET` 只用于首次下载模型（模型不随包）[已被 2026-12-03 的随包决定取代:国内网络下 App 内下载不可行;以 `mobile/docs/transcribe-design.md` §0.1 与 `evidence/0161_task_todo48-bundle-models/` 为准]；转写模型同原厂 X-ASR int8；转写文本进备份、声纹模板不进，`format_version` 保持 1；样本集 AISHELL-1 test + 自录三组，验收线先测基线再定；设备 `spans` 作分段边界，无 spans 的旧文件回退自己跑 VAD。第一期设计 N1「不声明 `INTERNET`（已被 2026-12-22 的待办89 取代：为聊天助手与技能系统声明 `INTERNET`；代码已于 2026-12-23 在分支 `todo89-90-llm-daily-memory` 声明（`baa654f`；已合入本地 main `0f873ee`，变基后提交号已变））」只适用于第一期，第三期起因下载模型而改（已被 2026-12-02 的本条取代）[已被 2026-12-03 的随包决定取代:国内网络下 App 内下载不可行;以 `mobile/docs/transcribe-design.md` §0.1 与 `evidence/0161_task_todo48-bundle-models/` 为准]；现在清单里不声明 `INTERNET` 与 `ACCESS_NETWORK_STATE`（核对于 `mobile/androidApp/src/main/AndroidManifest.xml`），N1 在第三期也成立。（已被 2026-12-22 的声明 `INTERNET` 与 `ACCESS_NETWORK_STATE` 取代：待办89 要联网调模型接口；分支 `todo89-90-llm-daily-memory` 的清单已声明，已合入本地 main `0f873ee`，以该清单为准）详见 handoff 待办48。
**第三期进度（2026-12-04 更新：随包改动已合入本地 main `43a22cd`（代码 `6176136`，归档 `evidence/0161_task_todo48-bundle-models/`，未推送）：四个模型打进 APK `assets/models/`，构建期与首次使用时校验字节数与 SHA-256，下载状态机、仅 Wi-Fi、断点续传、`INTERNET` 全部取消；debug 包（不含 sherpa AAR）262,838,127 字节。**没测，blocked 等用户真机**：AAR 在 App 里的加载与推理、sherpa 经 AssetManager 读 assets、真实转写 RTF 与耗电、首次校验耗时；release 包（离线缺 `lint-gradle`）与加入 AAR 后的最终 APK 体积也没测。下面的「App 内 HF 下载 CAM++ 没测」已被随包决定取代。）
**第三期进度（2026-12-03，Weband 本地 main `bacc7e7`，未推送，归档 `evidence/0159_task_todo48-transcribe/`）**：转写、声纹、备份扩段、模型下载[已被 2026-12-03 的随包决定取代:国内网络下 App 内下载不可行;以 `mobile/docs/transcribe-design.md` §0.1 与 `evidence/0161_task_todo48-bundle-models/` 为准]与界面的代码与 PC 单测已完成并合入；X-ASR 四文件与 Silero 清单按实测值记（与原厂清单不符，用户定）。**没做**：真机验证、App 内 HF 下载 CAM++[已被 2026-12-03 的随包决定取代:国内网络下 App 内下载不可行;以 `mobile/docs/transcribe-design.md` §0.1 与 `evidence/0161_task_todo48-bundle-models/` 为准]、AISHELL-1 PC 基线（blocked，无 CER 数字，验收线未定）、自录三组样本与声纹正确率。结案条件：基线与自录样本的准确率数字写入编号证据，验收线经用户确认，真机清单 ①–⑨ 通过。
**待办48 进展补记（2026-12-07）**：AISHELL-1 test PC 基线已跑完（CER 2.763%，RTF 0.124，`evidence/0164_task_todo48-aishell-baseline/`），验收线待用户定；SEA-AL10 真机转写与声纹注册流程通过，汉字间空格缺陷已修 `67e5604`（`evidence/0165_task_todo48-device-verify/`）；BLE 并发、跨机备份恢复、Android 14+ 前台服务、声纹准确率未测。新增待办64（板内控制台日志，固件 `6cd341e`，等烧录）、待办65（App 输码配对，未提交）。
**V1 板内日志（待办64，2026-12-07）**：除电池日志外，固件 `6cd341e` 把 ulog 控制台日志也落盘到 SD NAND（`/weband/rec/console.log`，1 MB 轮转），`battlog_pull.py --timeline` 按 epoch 合成时间线；已在新参考设备（原厂固件状态的 V1，整片备份后烧入）上首测通过，轮转与休眠前落盘未测，证据 `evidence/0167_new_refdevice_backup_and_flash/`。
**第一期进度（2026-11-30，Weband main `336c199`，`mobile/`）**：Android 设备核心流程已完成并真机验证，**只在华为 SEA-AL10 这一台手机上**：发现连接、按键确认配对、鉴权、冷启动重连、状态显示（M4）、录音同步与播放（M5）、后台前台服务（M6）、解绑；D1（断开后状态不更新）已修并复测。没测：chunk_crc 真机段（blocked，等 FW-1）、续传真机、OTA、备份、转写声纹、iOS、其它手机。证据 `evidence/0121_mobile_ble_auth/`、`0122_mobile_realdevice_round2/`、`0123_task_mobile-app/`、`0124_mobile_repair_retry/`。结案条件里的 OTA 与备份仍未完成，所以阶段 2 未结案。
**设备设置界面（待办51，2026-12-02，Weband 本地 main `e8bd094`，未推送）**：App 设置页已加夜间关机计划与清空存储（二次确认），PC 单测与 assembleDebug 通过，评审 APPROVED（`evidence/0145_task_todo51-device-settings/`）。蜂鸣器（硬件没有）、`idea_config`、`vad_config` 用户定不做。真机实测未做（清空存储会删数据，需用户配合，待办55）。
**第二期进度（2026-12-01，Weband 本地 main，未推送）**：整机便携备份与恢复手动版已真机通过（`5879a75`，`0130`）；按日期范围备份（今天、近 7 天、近 30 天、全部）与每天一次仅充电的自动增量备份（WorkManager）已做完（`aaff5cf`、`18a7cb7`，口径按用户答复「按推荐」记录在 `0135`，评审 `0139`），PC 单测与隔离检查通过，**真机段 blocked**（周期调度、SAF 后台写入、仅充电触发，要手机与充电器）；真机补测与锁释放小项见 handoff 待办46。chunk_crc 块校验与断链续传：固件 FW-1 与 App 侧已做，真机通过（`0131`–`0133`）。转写与声纹、完整 OTA、iOS 未做。

**第四期（完整 OTA）进度（2026-12-03，Weband 分支 `app-ota-session` 已变基并合入本地 main（2026-12-03，main head `1199e59`，未推送；变基前 head `ad46f32`））**：App 侧 OTA 已实现，Nano 真机通过好包、坏 SHA、坏长度、降级包被拒、传输中断电重传（`evidence/0152_todo49_app_nano_ota/`，评审 `0153_task_app-ota/`），同次开机断链按 `completed_count` 续传也已通过（`0154_todo49_resume_nano/`，设备 `resume at 103`）。重连中取消、续传途中二次断链、每包一批的批次边界断链三个边界路径也已通过（`0155_todo49_resume_edge_nano/`），真机修了 2 处 App 缺陷（`703317a`、`db4cb05`；补评审 `0156` 修 2 个阻塞项（`e179965`、`34263ed`）后 APPROVED，界面未真机复测）。Nano 现为 2.15.43-dirty。未测：Hisense、V1、原版 App 升级入口、`response_frequency`=10 路径（App 走不到）；联网下载与自有签名未做（量产前）[自有签名已被 2026-12-22 的待办57 实现取代:升级包随 APK、清单 Ed25519 签名、App 与固件两侧验签，已合入本地 main、未推送，真机 V1 台架板 + 华为 debug 通过（`evidence/0238_ota_weband_device/`、`evidence/0239_task_todo57-ota-sign/`）；固件侧直接拒绝 2026-12-22 已真机实测通过（`evidence/0240_todo57_fw_reject/`，缺签、错签、篡改、降级均被固件拒绝），没测 release，台架重新配对后华为手机待重新配对，验签栈超预算待用户定；联网下载另列待办88，低优先级；量产换密钥见待办10]。合入 main 待用户确认。对外取值核对：`hw`=2（`app/src/mb_proto.h` `MB_HW_ID`）、`weband_fw_version` 与 `fw_version` 口径同 `docs/protocol.md` 第 9 节，无冲突。
**界面按 Apple HIG（待办56，2026-12-04，Weband 本地 main `dec6113`，未推送，证据 `evidence/0160_task_app-hig-ui/`）**：App 界面已按 HIG 走查并修改（只改 `mobile/`，功能与协议不变），PC 单测与 assembleDebug 通过；没测：深色渲染、动态色、TalkBack、变基后转写页真机（待办58）；走查的 11 个待决项已按用户 2026-12-21 逐条决定全做（待办59，代码 `291b7e8`（原 `5088b87` rebase 后）、仅 mobile/、已合入本地 main、未推送；2026-12-22 华为 SEA-AL10 真机 D1–D11 全通过（D11 空态临时移走录音文件验证、已无损还原），证据 `evidence/0236_todo59_hig_ui/device-verify.md`）。
**界面按钮与控件按 HIG（待办60，2026-12-04，Weband 本地 main `e6cc4fd`，未推送，证据 `evidence/0162_task_app-hig-controls/`）**：全 App 按钮、分段选择器、开关与对话框按钮统一（只改 `mobile/` 表现与布局），PC 单测 509 项 0 失败、assembleDebug 通过；没测：深色（blocked）、TalkBack、有副作用按钮未点击（待办61）；红色恢复按钮与大字体折行待用户定（待办62）。 「从备份恢复」按钮 2026-12-04 用户定改回次要样式(`720f487`,证据 `evidence/0163_task_restore-button-secondary/`)。
**待用户定**：设计第四版的分期与 §0 (a)–(e)；FW-1 何时开。（④ 先后顺序已定：并行。）（⑤ 差异分析已按用户要求先做，范围扩到 1.5.0，见上。）

**App 联网与 AI 层（待办89、90，2026-12-23 已实现并真机验证，已快进合入本地 main，head `0f873ee`（2026-12-23，变基到 `5fd45fb` 后提交号已变，下列分支提交号为变基前，以 main 上 `git log --grep 待办89` 为准），未推送，只改 `mobile/`，debug 构建，证据 `evidence/0248_task_todo89-90-impl/`，设计 `evidence/0242_task_todo89-90-design/`）**：声明 `INTERNET` 与 `ACCESS_NETWORK_STATE`（出处 `mobile/androidApp/src/main/AndroidManifest.xml`）、OpenAI 兼容网关、DeepSeek 预设加自定义、Key 存 Keystore、仅 Wi-Fi 开关与排队、同意面板，以及按天汇总当日记忆与卡片、「记忆」标签；评审 APPROVED。2026-12-23 补测（`evidence/0253_hw_todo89-90-retest/`，debug，OPPO 与华为）通过：编辑卡片后重新生成保留更正、备份恢复后记忆为空、Doze 下前台生成、华为深色模式。**未测**：VPN 四组（无 VPN）、release 包运行时无日志（离线缺 `lint-gradle`）、一天 ≥7 时段真实生成耗时与 `finish_reason`（用户未同意发送私人转写）、Worker `Yield`、读屏（用户决定不测）。发现 3 条（补发后「已排队」状态文字陈旧、更换 Key 第一次保存界面仍在编辑态、删除墓碑按文本哈希匹配）记入待办103。待办状态以合入步成功为准。 2026-12-23 补：两处小修（测试连接不显示 Key 末 4 位、WaitForWifi 日志只在状态变化时写）已合入本地 main `28d205e`，未推送，真机复测已通过（2026-12-23，OPPO，`evidence/0253_hw_todo89-90-retest/`），证据 `evidence/0249_task_todo89-key-tail-log-dedup/`。
旧文字（2026-12-22 设计阶段，已被 2026-12-23 的实现取代）：**App 联网与 AI 层（待办89、90，2026-12-22 用户已确认设计、等 Agent 实现，只写文档，未改代码，`evidence/0242_task_todo89-90-design/`）**：设计第 4 版（`design.md`，基线 `7ffb029`）覆盖待办89（声明 `INTERNET` 与 `ACCESS_NETWORK_STATE`、OpenAI 兼容网关、Key 存 Keystore、仅 Wi-Fi 上传开关与排队、同意面板、release 不记日志）与待办90（按天汇总当日记忆与卡片、用户更正不被覆盖、失败重试）。评审四轮均 CHANGES_REQUESTED（无 HIGH），前三轮已全部回应，第 4 轮 MEDIUM 9、NIT 10 未回应。**用户答复（2026-12-22）取代此前「待用户定 9 项」**：全按设计暂按的默认——自动汇总手动加开关默认关；仅 Wi-Fi 下蜂窝不放行；底部新增「记忆」标签；栏目摘要/今日新鲜事/待办/时间线、文案沿用；当日记忆与更正不进备份；自定义接口仅 `https://`；发给模型的文字带「我/对方」；release 日志缺陷另立待办100、暂不保留最小诊断信息；不回溯历史天；强制同意面板保留。开工前先处理第 4 轮评审遗留 MEDIUM 9、NIT 10（`design.md` §8.2）；待办状态不是完成。

## P0（已完成，只靠 DevKit-Nano 即可验收）

| 里程碑 | 内容 | 结案条件 | 状态 |
|---|---|---|---|
| M0 | 构建烧录基线 | 编译 → 烧录 → 回读一致 → 串口出现 `Hello world!` 且 `msh />` 可交互 | 已完成（2026-11-09） |
| M1 | 板级工程与外设清点 | `sf32lb52-weband` 编译通过并上板启动；`docs/hardware-inventory.md` 写清实有与缺失外设；分区核对 | 已完成（2026-11-10） |
| M2 | BLE 控制协议 | 主机单测通过；上板后经 BLE 联调走通 `pair → auth → ok` | 已完成（2026-11-11，已合入 main `57d10b1`；2026-11-12 鉴权改为与原版 App 一致的 `mac`） |

## 之后（P1，需要外设到位）
**2026-11-17 用户确认：硬件采用参考设备 V1，固件刷 `sf32lb52-weband-v1`；P1 外设采购事项关闭（SD NAND、片内充电都在 V1 上）。**
硬件对标参考设备 **V1 圆屏**（2026-11-10 决定），外设以 V1 为准，详见 `AGENTS.md` 第一节。

- M3 音频链：模拟 MEMS 麦 → 片内 audcodec ADC。**硬件链路已实测通过（2026-11-10）**：3037 模拟麦接 `VCC`→J1-5（MIC_BIAS）、`OUT`→J1-4（MIC_ADC，板上已有 2.2 µF 隔直）、`GND`→J1-1。用 SDK `audprc` 例程录音，出声时比安静时高 10–28 dB（−51 → −23 dBFS）。导出 WAV 试听正常（音调、语速无异常，2026-11-11 用户确认）。MIC_BIAS 电压本身没实测（没有万用表），但麦能正常拾音。剩下的是固件：VAD + Opus 编码录音。
  - **M3 固件已完成（2026-11-13）**：已合入 Weband `main` 并推送（`f83c252`）。结案条件：WebRTC VAD 门控 + Opus（SILK 16 kHz 24 kbit/s）分段录到 fs_region；已用超过 2/3 自动裁剪（先删已传到手机的）；5 分钟落盘；按原版 App 1.3.1 协议经 BLE 传给手机，大小与 CRC 一致、可解码、丢块重传、断线续传。以上均已真机实测通过。
  - 已知遗留（用户决定不阻塞 M3，单独立项）：桌面敲击等短促声响仍会开段（敲击 1 分钟开 4 段）。
- **Weband 不要屏幕**（2026-11-13 用户决定）：V1 的圆形反射屏（LPM012M134B）不做，不再采购屏和转接。
- V1 器件（开源硬件页，2026-11-13）：主控 SF32LB525UC6；录音存 128 MB SD NAND（MKDV1GCL-ABF）；程序 16 MB SPI NOR（PY25Q128HA）；电池 502525。
- **待办：主控降配评估（2026-11-16 用户提出）**。依据（Nano 实测，Weband `evidence/digest.md` 2026-11-16 三节；V1 固件多了 SD NAND 驱动与迁移，内存数据需在 V1 上复核）：固件不用 PSRAM（静态段 0、无 PSRAM 堆）；SRAM 系统堆最高 116,152 / 351,868 B（约 33%，OTA 收包与录音叠加时）。单从内存看，525（8 MB PSRAM）偏宽裕，换 523（4 MB），甚至不带 PSRAM 的型号也够用。
  - 约束：要片内充电，只能选 `SF32LB52x`（DS5201：520/523/525/527，有 VBUS/VBAT/VSYS 脚）；`SF32LB52X`（DS5202：B/D/E/G/J，只有 PVDD/VBATS）不带充电。依据：SDK `tools/SiliconSchema/chips/` 两份 `chip.yaml`。
  - 不带 PSRAM 又带充电的只有 SF32LB520U36（封装内 1 MB NOR，在 MPI1）。待核实：启动和分区怎么放（片内 1 MB 放不下现有固件 733 KB + DFU 区，需仍用外部 NOR）；SDK 没有用 520U36 的官方板，没有参考配置；价格差多少。
  - 523UB6 与 525 同系列同封装、只差 PSRAM 容量，改动最小（PSRAM 配置与分区表），风险最低。
  - 若重新接屏（V1 的 JDI 屏，240×240，RGB565 一帧 115,200 B，只能整行刷新）：估算（未实测，图形库堆按 48 KB 假设）两帧完整缓冲放 SRAM 会超出 344 KB 堆；523 可把显示缓冲和壁纸缓存放 PSRAM，适合；520 只能用部分行缓冲（约 50% 堆），壁纸缓存、双缓冲、大动画做不了，不推荐。定型号前要在 Nano 上跑屏幕驱动和界面实测峰值。
  - 不阻塞当前打样（`weband_hw` 5ba782a 仍按 525）。
- M4 电源（不含显示）：电源键语义 + 片内充电。**充电在 V1 上已实测（2026-11-16 至 17，`0027_v1_batt/`）**：恒流、恒压、低电休眠、电源键与充电器唤醒都走通；遗留见下方「充电报充满」待办。**电源键部分已完成（2026-11-13，合入 main `868654a`）**：单击灵感录音（带超时）、双击重新配对（录灵感时延后）、长按 6 s 重启。（仅 Nano：SF32LB52JUD6 不带充电，充电在 Nano 上做不了；已改在 V1 上做，不再另购板子和 LGS4056。）
- IMU（LSM6DS3TR-C）：V1 原理图有，但 V1 固件反汇编确认不访问（2026-11-10），不对标、不排期。
- 门控误触发（新工作项，2026-11-13 立项）：区分敲击类短响与说话，结案条件为安静房间敲击测试 0 段，且说话录音（950 / 806）覆盖率不低于现状。 **2026-11-18 已合入 main 并推送**：密度门 15/38 + 预录 1.2 s；V1 敲击 0 段（嘈杂背景）、950/806 覆盖不降（rec_sim）、单字 7/10。安静房间敲击复测 2026-11-18 通过（0045：敲击单独开段 0 次，咳嗽开 1 段属设计），结案条件的敲击部分达成；说话覆盖为 rec_sim 结果。
- 录音存储对齐 V1：**已在 V1 上改存 SD NAND（2026-11-17，`0032`–`0035`），断电前封口已做；突然复位实测丢失上限为当前段 ≤60 s（`0036`），`ACKED.txt` 改原子替换（未上板）；按小时文件、sidecar 用户决定不做。**（仅 Nano：NOR 的 FAT 问题（掉电丢目录，2026-11-12 实测；FAT 表扇区磨损，推断）只是开发板的问题，只做小缓解。
- 低电休眠实物触发（待办11 的一项，2026-12-02 完成）：V1 正式版 05:08 低电（vbat 连续 3 次 <3400 mV）封口并休眠，09:11 接充电器唤醒；休眠前后录音数据完整无异常（Weband `49fe05a`，`evidence/0141_hibernate_prod_data_check/`）。掉电类仍未测五项（`ACKED.txt` 原子替换掉电、迁移改名中途掉电、文件数裁剪、真断电后小时文件续写、`ftruncate` 在 ELM-FAT）见 `handoff.md` 待办11。
- 壁纸帧 `MBWP`（无屏后）：**已定（2026-11-17 用户）照收丢弃**，不回不支持。固件现状：`mb_proto.c` 对 MBWP 只记日志、不存储，已等同照收丢弃。
- **无屏配对：按键确认（2026-11-13 用户决定）**。真实用户通过按键完成配对，替代"屏上显示 6 位码、手机输入"。V1 固件里有现成的方式名 `button_confirm`（`pair_begin` 的 `method`，另有 `pair_result` 状态 `stale` / `cancelled` 和 `request_id` 字段），但原版 App 1.3.1 只发输码方式，所以要我们自己的 App 配合。**固件侧已完成（2026-11-14，合入 main `726f78e`）**：App 发 `pair_begin` + `method:"button_confirm"`，60 s 内单击电源键即配对；过期回 `expired`；`pair_cancel` 按 V1 回 `cancelled` / `stale` / `invalid_request`。
- **待办：莫斯码配对（2026-11-13 用户提出）**。用敲击，或"敲击 + 划动"组成的莫斯码完成配对。识别方式已定（2026-11-13 用户）：**IMU（LSM6DS3TR-C）加麦克风**，识别敲击声和划动的摩擦声。注意：V1 固件不访问 IMU，这部分是 Weband 自己的功能；V1 板上有 IMU（仅 Nano 没有，需外接模块）。待定：码由谁生成、谁比对，以及与按键确认的关系。
- **待办：充电时不报充满（2026-11-17 发现）**。2026-11-20 回充采样 `0053_v1_recharge/` 已收尾（恒流 76 min、恒压 25 min，`full` 在恒压后置位，不用复位；回充阈值未测出）；另发现 App 电量百分比在充电时偏高约 20 个百分点（电压查表，充电压降 65–70 mV），补偿在分支 `batt-pct-comp`，待上板。V1 上充电，恒流 3.1 h 后进入恒压，4.2 V 恒压近 2 小时，`full` 标志始终为 0（证据 `0027_v1_batt/batt.csv`）。推测原因：录音和广播让系统一直耗约 40 mA，充电电流降不到终止值（SDK 默认 `CHARGE_DEFAULT_EOC_CC` 10）。要验证：充电时让 V1 停止录音，再看是否报充满；再决定是否调高终止电流、或充电时降功耗。App 上报「充满」依赖这个标志。
  - 进展（2026-11-17 17:36，`0037_v1_charge_full/`）：录音没停也读到 `full=1`（`charging=0`、4164 mV），"40 mA 负载降不到终止电流"推测不成立或不完整。15:03（`full=0`）到 17:36 之间无采样，期间两次复位，转为充满的时刻和原因未知。下一步：放掉一些电后回充，全程采样记录 `full` 何时置位，看是否要复位才会置位。
  - 2026-11-18 `0051_v1_charge_full/`：插着充电器 18:26 报充满（`charging` 1→0、`full` 0→1，4170 mV），不用复位就能置位；回充采样因电脑 18:55 重启中断，回充行为与拔掉后 `full` 的变化未测。
  - 2026-11-17 18:12–18:21 开始回充采样（`0038_v1_recharge/`）：18:15 拔充电器，`full` 拔掉后也不清零（仍为 1）；用户叫停，明天继续（放电到 ~4.0 V 后插回、全程采样不复位）。
  - 18:24 用户短暂插拔充电器（`0039_v1_overnight_discharge/` 第一行）：插上 `full` 立即变 0、拔掉 10 s 内回到 1。推断 `full=1` 只表示"没在充电"，要和 `vbus=1` 一起才算充满；App 上报「充满」需按此组合判断。明天回充时验证：插回后 `full` 应先为 0，充满时再变 1。
- **已完成（2026-11-25）：功耗偏高（2026-11-17 放电实测）**。放电 10.4 h，平均约 37–41 mA（按标称 450 mAh 推算，未实测电流）。构建里没有 `RT_USING_PM`，大核常开 240 MHz。降功耗要单独立项；先用电流表实测平均电流。 **2026-11-25 结论**：照原厂放宽空闲 BLE 连接间隔后（本地 main `033675b`），同负载下电压下降比原厂慢（白天 4.09 h vs 原厂 3.15 h，后段 5.14 h vs 约 3.85 h），不再继续放电采样；证据 `evidence/0099_ble_slow_link`。
- **待办：无蜂鸣器（2026-11-16 用户提出）**。2026-11-25：weband_hw 已按参考设备 V2 加入蜂鸣器（MLT-5030，`BUZZER_CTL` 接 PA04），原理图、PCB（DRC 通过）和固件板级定义都已完成，未做板、未实测；2026-11-26 用户定：不加续流二极管，满电过压照 V2（固件 4 kHz、50%、单次 ≤400 ms，不改硬件）；剩上板实测（handoff 待办32）。Weband 板上没有蜂鸣器（V1 原理图也没有），固件不能靠声音提示。配对确认、录音开关、重新配对、低电量、OTA 等需要用户感知的状态，要改用 LED（PA31/PA32）闪烁模式表达；各状态的闪法和是否需要其它反馈方式（如振动）待定。
- **M5 OTA / DFU：已完成（2026-11-13，合入 main `d3b0d9b`）**。结案条件：经 BLE 把新固件装上（构建标识变化、回读一致），未开窗或窗口过期时拒收，断线可续传，录音与配对跨升级保持。以上均已实测。

里程碑定义与红线以本目录 `AGENTS.md` 为准；本文件只记录当前要推进到哪。
