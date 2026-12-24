# SkyTV 产品约定（AGENTS.md）

## 一、产品定位
`SkyTV` 是把 `/home/whole/data/src/skyphone`（上游 `https://github.com/qybaihe/skyphone.git`，v0.3.1，MIT）改造成**用国内合适的大模型、在国内的电视上运行**的产品；**电视系统代码可修改**，因此可在系统侧自行实现屏幕采集、输入控制与运行时集成，不依赖境外服务与境外账号体系。

- **代码仓库**：`git@github.com:aadnapp/skytv.git`（`https://github.com/aadnapp/skytv`，`Productfile.yaml` 的 `source.git` 用 ssh）。
- **本地工作目录**：`/home/whole/data/src/skytv`（`~/data/src/skytv`；2026-12-24 用户确认从 `https://github.com/aadnapp/skytv` 克隆初始化代码仓，当前 `main` 为 `756ea8f`）。
- **目标电视与系统**（用户 2026-12-24 定）：Android 12、**2 GB 内存**、**1080p**、系统源码可刷写（不关注具体型号，可刷写系统镜像、构建在别处）；交互为**遥控器焦点导航**（不开指针模式）；**语音只通过 BLE 设备控制，电视不用远场语音**（2026-12-24 用户决定，取代了先前「复用电视已有远场拾音」的做法，以 BLE 设备为唯一语音入口）。**已被 2026-12-24 的第三次拍板（语音入口改为取电视本机 ASR 结果、BLE 设备传语音改为待定）取代**；原因：已在电视上用 `demos/speechprobe/` 实测取到本机 ASR 文本；以本节「语音入口」条与 `docs/research-2026-12-24.md` 第六节为准。**电视 ASR 的物理拾音路径不追究**（2026-12-24 第四次拍板）：直接把电视语音栈当黑盒，按 `demos/speechprobe/` 的方式取结果即可。
- **语音入口（2026-12-24 第三次拍板，已定；同日真机实测通过）**：用 `/home/whole/data/src/skytv/demos/speechprobe/` 已实测的方式取得**电视本机语音识别（ASR）文本结果**，作为会话的语音输入来源。原型接的是电视 `com.keylab.speech.core.vidaa` 语音栈，两个已实测的接入面：AIDL 绑定 `com.hisense.keylab.speech.core.CoreService`（`ICoreInterface.onRegister` 成功；`ICoreListener.onAsrResult` 回调接口在 AIDL 中有定义，回调取结果尚未验证）；tail `/sdcard/speech/logs/YYYYMMDD.log` 中 `I AsrLiteManager: 识别结果为：{json}`，解析 `result` 的 `rec`/`nlu_rec`/`nlu_var`/`var`/`allText` 与 `eof`/`conf`（需 `READ_EXTERNAL_STORAGE` + `MANAGE_EXTERNAL_STORAGE`）。**真机实测结论（Hisense_TV / Android 12）**：日志 tail 这条路可行，走「所有文件访问」即可读到；厂商 JSON 不严格（`rec:今天天气` 未加引号），解析须开 lenient 模式。实测输出见 `demos/speechprobe/asr_capture.log`，做法与字段见 `docs/research-2026-12-24.md` 7.7 节、真机事实见 7.8 节。
- **语音输入形态与会话触发（2026-12-24 第四次拍板，已定）**：ASR 结果以**文本**送百炼 Realtime（`conversation.item.create` 的 user 消息 `input_text`），**不再走 `input_audio_buffer.append` 音频上行**；会话生命周期按**ASR 结果驱动 + 短会话窗口**：电视端不做独立唤醒词监听，ASR 给出 `eof=1` 的最终文本即建立（或复用）百炼 Realtime 会话，窗口内后续 ASR 结果直接入会话，空闲 30–60 s 自动关闭并释放资源；ASR 新结果到达即视为新一轮输入（无音频上行，`server_vad` 不参与打断）。
- **BLE 设备传送语音暂不启用（2026-12-24 第四次拍板答复）**：第三次拍板列出的「BLE 设备传送语音是否启用」已答复为**暂不用**——现阶段语音输入全部来自电视本机 ASR 文本，BLE 只保留控制通道；`docs/ble-protocol.md` 的音频承载条款保留在协议里，需要时再启用，启用前不改契约。
- **BLE 角色与语音**（用户 2026-12-24 定）：**BLE 设备做 GATT Server，电视做 GATT Client（Central）**连接并通信；通过 BLE 设备控制电视。**BLE 链路传 Opus 低码率语音**（16 kHz PCM 256 kbps 超出 BLE 带宽）；**设备侧本地唤醒词**触发会话，唤醒词与会话生命周期按调研文档 7.3 节执行。skyphone 源码无 BLE 实现，BLE 通道为 SkyTV 新增。**已被 2026-12-24 的第三次拍板改为待定**：`BLE 链路传 Opus 低码率语音` 与 `设备侧本地唤醒词触发会话`；原因：语音入口改为电视本机 ASR 结果；以本节「语音入口」条和「BLE 设备传送语音暂不启用」条为准。**第四次拍板已定**：BLE 语音暂不启用，设备侧本地唤醒词随之不实现，会话触发改由 ASR 结果驱动。
- **BLE GATT 协议**（用户 2026-12-24 选方案 A）：自定义 128-bit 私有服务，3 个特征 `audio_opus`（Notify，设备→电视，Opus 帧）、`ctrl`（Write + Notify，双向控制/状态）、`version`（Read，协议版本）；指令为紧凑二进制帧 `[type:1][len:1][payload]`；配对用 Just Works + 应用级 MAC/IRK 白名单绑定，绑定信息存本机不入仓。**完整契约（含三个特征 UUID 取值、帧类型与会话时序）见 `docs/ble-protocol.md`**，协议变更先改该文档，再分别改固件侧与电视端。**状态注**：`audio_opus` 与 `OPUS_FRAME` 等音频承载条款按第四次拍板**暂不启用**（契约保留）；`ctrl`/`version`/`KEY`/配对绑定等控制通道条款仍为已定。
- **按键注入与权限边界（2026-12-24 真机实测）**：遥控器按键走 `InputManager.injectInputEvent` 隐藏接口，反射能拿到入口，但 `INJECT_EVENTS` 是**签名级权限**，普通安装拿不到，权限判定发生在系统 `InputDispatcher` 分发阶段（`Asynchronous input event injection permission denied.`），**「反射可用」不等于「按键能注进去」**。因此：实现里 `inject()` 的返回值语义是「已提交给系统」而非「注入成功」，并用 `hasInjectEventsPermission()` 显式暴露权限状态；**这条路要落地必须走平台签名 / `priv-app`（系统构建预授予权限）或系统侧 Framework 注入接口**。真机自检入口必须走**前台 Activity**（Android 12 禁止后台启动清单 receiver）。
- **ASR 日志读取的硬约束（2026-12-24 真机实测）**：读 `/sdcard/speech/logs/YYYYMMDD.log` 有三条硬约束，改动这块前必须知道——① 权限上文件属主 `media_rw`、权限 660、目录 770，要「所有文件访问」或进程在 `media_rw` 组；② **字节偏移是脆的**，日志被截短或轮转时偏移会失效，不能靠偏移判断新旧，要靠厂商每行日志自带的 `yyyy-MM-dd HH:mm:ss.SSS` 时间戳（`AsrLogFreshness` 判定，早于「监听起点 − 5 分钟」的结果丢弃）；③ 厂商轮转是「当天 log 改名成 `.log.1`、同名文件重建」，用文件身份（inode）识别；**先删再建时 inode 可能被复用，身份只能判轮转、不能判截断**。踩过的坑：截断后偏移归零会把当天历史结果整段重放（实测 65 条、其中 11 条 `eof=1`），按会话触发口径会凭空建 11 次会话——修法与回归见 `evidence/0003_tv_asr_log_replay_fix/`。
- **接入路线与模型**（用户 2026-12-24 定）：先走云端托管 Realtime API 跑通端到端，具体模型定为阿里云百炼 **`qwen3.8-omni-flash-realtime`**（华北2北京地域）；再按合规 / 成本 / 离线要求决定是否转自建 Qwen3-Omni（外部 GPU 服务器）。目标电视 2 GB 内存无法本地运行大模型，路线 C（端侧小模型）在目标电视上不可行；模型始终在云端或外部服务器，电视端只做采集、注入与会话客户端。
- **启动调研结论**：`docs/research-2026-12-24.md`（skyphone 模型能力要求、国内开源/托管全模态模型盘点、接入路线、Android 12 电视采集与输入接口评估、BLE 通道评估；第七节含已定技术选型与唤醒/会话生命周期、模块改造、主流程测试的建议）。
- **改造对象（只读参考源码）**：`/home/whole/data/src/skyphone`。按现状核对，它是 Rust 项目，核心是经 ChatGPT Skydive 用语音/文字实时控制 Android 手机：`src/auth.rs` 走 `auth.openai.com` OAuth 且要求付费 ChatGPT 订阅，`src/skydive/` 用 WebRTC 实时音视频会话，`src/scrcpy/` + `src/adb.rs` 做屏幕采集与输入控制，`android/` 是独立 App（无障碍服务 + 投屏），`app/` 是 Tauri 桌面端，`src/mcp.rs` 提供 MCP 工具。SkyTV 需按国内电视与国内大模型重新设计后端与设备侧，不照搬境外鉴权与付费链路。

## 二、事实来源与隔离
- 产品目录规则以本目录 `AGENTS.md` 为唯一来源；元数据见 `Productfile.yaml`。
- **与其它产品完全隔离**：按公司准则第二十二节，不读取、不参考、不引用、不复制公司内其它产品（`products/` 下）的规则、任务、进度、证据、代码与做法；本产品的决定与验收口径只来自公司准则、改造对象源码（`/home/whole/data/src/skyphone`，MIT 开源，保留许可证与署名合规）与本产品自己的事实（真实代码、真实电视与大模型实测、自己的编号证据）。
- **BLE 设备固件与电视端两侧隔离**（参照公司准则第九节「固件与手机端代码完全隔离」的口径）：BLE 设备固件与 Android 12 电视端代码不得交叉引用，契约只靠 `docs/ble-protocol.md` 文档对接，两侧各自实现与单测、构建与测试独立；**一次提交只改一侧的代码**（文档与证据除外），联调所需的两侧改动分成两个提交并在提交说明里互相写明对应提交号。`demos/speechprobe/` 属于电视端一侧。
- **适用条款**：公司准则第九节（两侧代码隔离与提交不跨侧，按上条映射）、第十六节（设备与电视端运行日志只在 debug 构建记录，release 构建编译期关闭；敏感值写 `****`）、第十七节（主流程测试）、第二十一节（不向 GitHub 推送超过 5 MB 的大文件，固件镜像、录屏、模型文件留本机，提交与推送前按该节自查命令核对）、第二十二节（产品间不互相参考引用）。
- 写本产品对外行为现状前先对照源码，不直接引用旧进度文件句子（公司准则第十一节）。

## 三、已确认的实施方案与待定项
- **已确认**（2026-12-24 用户确认调研文档 7.4 节）：模块改造按「可复用 / 重写 / 删除不移植 / 新增」四类执行，电视端初版 Kotlin/Java 单栈；主流程测试分 18:00 定时的主机端单测与手动真机端到端两部分。
- **已确认**（2026-12-24 第三次拍板）：语音入口用 `demos/speechprobe/` 的方式取电视本机 ASR 结果；BLE 设备传送语音改为待定；BLE 控制电视的其余部分不变。按公司准则第十一节，旧决定保留并注明取代/待定，以本节及第一节对应条目为准。
- **已确认**（2026-12-24 第四次拍板，答复第三次拍板遗留的四项待定）：BLE 设备传送语音**暂不启用**；会话触发按**ASR 结果驱动 + 短会话窗口**；ASR 以**文本**送百炼 Realtime（`conversation.item.create`）；电视 ASR 的**物理拾音路径不追究**，直接取结果。旧条目保留并注明答复，以第一节对应条目与 `docs/research-2026-12-24.md` 第六节为准。
- **百炼开通与凭据**（2026-12-24 已到位并验证通过）：华北2（北京）地域已开通，凭据存 `~/.config/skytv/env`（权限 600），变量 `DASHSCOPE_API_KEY` / `BAILIAN_WORKSPACE_ID`；仓库内只写变量名与 `****`，不写真实值。连通性已验证：`compatible-mode/v1/models` 返回 200，Realtime WebSocket 返回 101 并收到 `session.created`（`model=qwen3.8-omni-flash-realtime`）。开通与获取步骤见调研文档 7.6 节。
- **电视端工程**（2026-12-24 已建立）：`tv/` Gradle 工程，分 `:core` 纯 JVM（BLE 帧编解码、遥控器键码映射、ASR 日志解析与访问分级、百炼 Realtime 事件与会话状态机、WebSocket 客户端）与 `:app` Android 12 系统应用（常驻前台服务、ASR 日志监听、`MediaProjection` 采集、按键注入、BLE GATT 控制通道、权限引导页）；工程说明见 `tv/README.md`。电视端包结构统一在 `com.skytv.tv` 下（子包 `asr`/`ble`/`capture`/`input`/`log`/`session`），清单用相对名，与类包严格一致——真机首装曾因清单相对名与类包不符直接 `ClassNotFoundException`。已在分支 `feature/tv-m1-core` 提交四次：`c2db11a`（工程骨架与主机端单测基线）、`2a0f0d2`（包结构统一 + 真机权限/时序/注入边界修正，含 `demos/speechprobe/` 源码入库）、`04354f7`（工程说明补真机结论）、`1d8ea7d`（修 ASR 日志截断导致的历史结果重放）；合并回 `main` 需用户确认。
- **主流程测试固定命令**（2026-12-24 已固定）：分支合并前跑工作树路径，分支合并回 `main` 后跑主仓路径，两条命令等价：
  - 分支未合并（当前）：`cd /home/whole/data/src/skytv-wt/tv-m1/tv && ./gradlew --no-daemon :core:test :app:testDebugUnitTest`
  - 合并后：`cd /home/whole/data/src/skytv/tv && ./gradlew --no-daemon :core:test :app:testDebugUnitTest`
  覆盖 BLE 帧编解码、遥控器键码映射、电视本机 ASR 日志解析与访问分级与新鲜度判定、百炼 Realtime 事件编解码与会话状态机（离线 mock），共 **55 项**（`:core` 53 + `:app` 2），全绿；证据见 `evidence/0001_tv_host_unit_tests/`、`evidence/0002_tv_device_verification/`、`evidence/0003_tv_asr_log_replay_fix/`。`scripts/cron/daily-main-flow.sh` 的登记仍未执行（CodeBuddy 不修改 `scripts/cron/`，登记动作交由用户或 Kiro 侧执行）。
- **待定项**：目标电视的具体刷写镜像与构建方式；平台签名构建下按键注入的实际效果（普通安装已被系统拒绝）；BLE 设备固件的实际硬件与开发板（仅控制通道所需）；值班任务文件与主流程测试的 cron 登记。

## 四、沟通语言
按公司准则第五节，中文回复用户；代码、路径、命令与专有名词保留原文。
