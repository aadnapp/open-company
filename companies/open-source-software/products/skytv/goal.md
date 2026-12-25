# SkyTV 目标（goal.md）

最近更新：2026-12-25

## 当前目标
把 `/home/whole/data/src/skyphone`（v0.3.1，MIT）改造成在**国内 Android 12 电视（2 GB 内存、1080p、系统源码可刷写）**上运行、由**国内大模型**驱动、通过**BLE 设备语音与按键控制**的语音操控电视产品。代码仓 `git@github.com:aadnapp/skytv.git`，本地工作目录 `/home/whole/data/src/skytv`。**已被 2026-12-24 的第三次拍板（语音入口改为取电视本机 ASR 结果、BLE 设备传语音改为待定）取代**：语音输入改由电视本机语音识别结果提供，BLE 设备仍负责按键控制；原因：已在电视上用 `demos/speechprobe/` 实测取到 ASR 文本；以本节「已定技术选型」的「语音入口」条、`handoff.md` 交接卡和 `docs/research-2026-12-24.md` 第六节为准。

## 已定技术选型（2026-12-24）
- 模型与接入：阿里云百炼 `qwen3.8-omni-flash-realtime`（华北2北京地域），WebSocket Realtime 事件流；先托管 API 跑通，再按合规/成本/离线决定是否转自建 Qwen3-Omni（外部 GPU 服务器）。2 GB 电视本地不跑模型。
- 交互：遥控器焦点导航（DPAD/OK/返回/Home/音量/菜单，不开指针模式）；屏幕画面由电视侧 `MediaProjection` 采集上送。
- 语音与 BLE：BLE 设备做 GATT Server、电视做 GATT Client（Central），设备侧本地唤醒词触发会话，BLE 传 Opus 低码率语音；电视不用远场语音。GATT 方案 A，完整契约见 `docs/ble-protocol.md`。**已被 2026-12-24 的第三次拍板取代/改为待定**：「设备侧本地唤醒词触发会话、BLE 传 Opus 低码率语音、电视不用远场语音」不再作为已定的语音入口，其中 BLE 语音上行与设备侧唤醒词改为待定；原因：语音入口改为电视本机 ASR 结果；以本节「语音入口」条与「语音与 BLE 决策」条为准。BLE GATT 角色、方案 A 的控制通道、键码映射与白名单绑定仍为已定。**第四次拍板已定**：BLE 语音暂不启用，设备侧本地唤醒词不实现。
- **语音入口（2026-12-24 第三次拍板，已定）**：用 `/home/whole/data/src/skytv/demos/speechprobe/` 已实测的方式取得**电视本机语音识别（ASR）文本结果**：绑定 `com.keylab.speech.core.vidaa` 的 AIDL `ICoreInterface`（绑定与 `onRegister` 已验证；`onAsrResult` 回调接口有定义，回调取结果尚未验证），或 tail `/sdcard/speech/logs/YYYYMMDD.log` 的 `识别结果为：{json}` 解析 `rec`/`eof`/`conf`；实测输出 `demos/speechprobe/asr_capture.log`，细节见 `docs/research-2026-12-24.md` 7.7 节。**已被 2026-12-25 的 Oboe PCM 音频直驱取代**，以本节「语音输入形态与会话触发（2026-12-25 音频直驱）」条为准；本条按第十一节保留为历史决定。
- **语音输入形态与会话触发（2026-12-24 第四次拍板，已定）**：ASR 文本经 `conversation.item.create`（user 消息 `input_text`）送百炼 Realtime，不走 `input_audio_buffer.append` 音频上行；会话按 **ASR 结果驱动 + 短会话窗口**——电视端不做独立唤醒词监听，ASR 出 `eof=1` 最终文本即建立或复用会话，窗口内后续 ASR 结果直接入会话，空闲 30–60 s 自动关闭并释放资源，ASR 新结果到达即视为新一轮输入。
- **语音与 BLE 决策（2026-12-24 第四次拍板，答复第三次拍板遗留四项）**：BLE 设备传送语音**暂不启用**（契约保留，需要时再启用）；会话触发方式 = ASR 结果驱动 + 短会话窗口；ASR 接入百炼的输入形态 = **文本**；电视 ASR 的**物理拾音路径不追究**，直接按 `demos/speechprobe/` 取结果。**已被 2026-12-25 拍板取代**：不再从 ASR 日志取识别结果，改为 Oboe 采集原始 PCM 音频直驱百炼 Realtime（见下条）；本条按第十一节保留为历史决定。
- **语音输入形态与会话触发（2026-12-25 音频直驱，已定，取代 12-24 文本驱动）**：用 Oboe 打开系统声卡输入取 PCM 声音，按 48000 Hz / 8 ch / I16 采集，应用侧重采样并映射成 16000 Hz / 12 ch / 512 帧 / 12288 字节，取 mic `[0,1,2,3]` 平均下混成 16000 Hz 单声道 16 bit PCM，以 `input_audio_buffer.append` 持续上行；`server_vad` 自动断句触发响应，`speech_started` 打断未完成动作，首帧音频建立会话，音频停止后空闲 45 s 自动关闭。放弃直接打开 `/dev/snd/pcmC0D0c`（普通安装无节点权限、驱动只接受 48000 Hz、Android 12 `libcore.io.Os` 无通用 `ioctl`）。细节见 `evidence/0005_tv_oboe_audio_realtime/`。
- 实现：电视端初版 Kotlin/Java 单栈（Android 12 系统应用），不照搬 skyphone 的境外鉴权与付费链路。

## 里程碑
- **M0 调研与选型**（2026-12-24 完成）：模型能力、国内模型盘点、接入路线、Android 12 电视接口、BLE 协议全部定稿；`docs/research-2026-12-24.md`、`docs/ble-protocol.md`、`AGENTS.md`、`goal.md`、`handoff.md` 就位；百炼凭据验证通过；代码仓已克隆初始化。同日第三次拍板追加语音入口变更与 `demos/speechprobe/` 实测原型，第四次拍板答复四项语音待定。
- **M1 电视端骨架与主流程单测**：电视端工程建立，电视本机 ASR 结果接入（文本）、百炼 WebSocket 客户端、BLE GATT Client（控制通道）、遥控器按键执行器、会话状态机（ASR 结果驱动 + 短会话窗口）落地；主机端单测命令固定并登记 `scripts/cron/daily-main-flow.sh`。**进度（2026-12-24）**：电视端工程 `tv/`（`:core` + `:app`）已在分支 `feature/tv-m1-core` 提交七次——`c2db11a`（工程与主机端单测基线）、`2a0f0d2`（包结构统一 + 真机权限/时序/注入边界修正，含 `demos/speechprobe/` 入库）、`04354f7`（工程说明补真机结论）、`1d8ea7d`（修 ASR 日志截断导致的历史结果重放）、`79fb86f`（补 ASR 日志三条硬约束说明）、`a0a89c8`（按键注入改用 AccessibilityService + 百炼凭据搜索路径）、`e47d47d`（补无障碍路线与凭据落法说明，代码仓建 `evidence/digest.md`）、`9ae6439`（Oboe 采集 PCM + 音频直驱百炼 Realtime）、`dd3c4ed`（移除暂停的 ALSA ioctl 反射实现）、`7239a18`（修入口页点开即退回桌面并显示权限与服务状态）；主机端单测 **88 项全绿**（`:core` 86 + `:app` 2；`evidence/0001_tv_host_unit_tests/`、`evidence/0002_tv_device_verification/`、`evidence/0003_tv_asr_log_replay_fix/`、`evidence/0004_tv_accessibility_key_injection/`、`evidence/0005_tv_oboe_audio_realtime/`）；命令固定为 `cd /home/whole/data/src/skytv-wt/tv-m1/tv && ./gradlew --no-daemon :core:test :app:testDebugUnitTest`（分支未合并时的可跑路径），合并回 `main` 后改为 `cd /home/whole/data/src/skytv/tv && ./gradlew --no-daemon :core:test :app:testDebugUnitTest`；**cron 登记已执行**（2026-12-24 用户明确要求，`scripts/cron/daily-main-flow.sh` 增 skytv 段，默认 `WANT` 为 `weband skytv`，合并后每天 18:00 与 weband 同跑，结果写代码仓 `evidence/digest.md`）；**真机（Hisense_TV / Android 12）已验证**：ASR 日志可读可解析（`rec`/`eof`/`conf` 正确，端到端可回滚复现）、服务稳定存活、日志截断重放缺陷已修（重放 65 条→0 条）、**按键注入改走 AccessibilityService 后 `HOME`/`BACK`/`OK`/方向键在有节点树的应用上生效**（触摸手势被系统取消、音量走 `AudioManager` 成功）、**百炼凭据已落到应用私有目录** `/data/user/0/com.skytv.tv/files/skytv-env`（权限 600，不依赖外部存储授权）；**Oboe 采集与音频直驱真机已跑通**（AAudio 48000 Hz / 8 ch / I16 → 16000 Hz / 12 ch / 12288 字节 → 单声道上行，WebSocket 会话已建、约 6.5 分钟连续上行无错误，`evidence/0005_tv_oboe_audio_realtime/`）；未做：对着电视说话触发 `speech_started` → 工具调用 → 焦点变化的完整语音闭环、无障碍落键的深度验证（按用户指示延后）、`MediaProjection` 令牌、平台签名构建下的按键注入效果、BLE 固件侧（低优先级）、合并回 `main`。
- **M2 BLE 设备固件侧**：按 `docs/ble-protocol.md` 实现 GATT Server、本地唤醒词与 Opus 编码（独立提交，不与电视端同一次提交跨侧）。**已被 2026-12-24 的第四次拍板收缩**：BLE 语音暂不启用，本地唤醒词与 Opus 编码暂不实现，M2 只做控制通道（`ctrl`/`version`/`KEY`/配对绑定）所需固件；以「语音与 BLE 决策」条为准。
- **M3 端到端联调与真机验收**：电视本机 ASR 文本（`eof=1`）→ 建立或复用百炼 Realtime 会话 → 屏幕帧 → 动作执行 → 电视焦点变化 → 语音播报；证据归入 `evidence/NNNN_`，按公司准则第二节真实 I/O 闭环验收。**已被 2026-12-24 的第三次拍板取代**：链路起点改为「电视本机 ASR 结果 → 屏幕帧 → 百炼 Realtime → 动作执行 → 电视焦点变化 → 播报」；**第四次拍板**进一步确认触发方式为 ASR 结果驱动、会话窗口 30–60 s；以本节 M3 新链路与 `handoff.md` 待办表为准。

## 结案条件
1. 真机跑通 M3 全链路，无内置样本充数，证据落 `evidence/NNNN_` 并更新 `handoff.md` 待办状态；
2. 主机端主流程单测有固定命令并按第十七节定时执行；
3. 两侧代码隔离、提交不跨侧，日志按第十六节 debug/release 分离，无大文件入库（第二十一节）。

## 主要依据
`docs/research-2026-12-24.md`、`docs/ble-protocol.md`、`AGENTS.md`、`Productfile.yaml`；语音入口实测原型 `/home/whole/data/src/skytv/demos/speechprobe/`（含 `asr_capture.log`）。
