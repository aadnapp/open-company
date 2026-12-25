# SkyTV 交接（handoff.md）

最近更新：2026-12-25（语音入口改为 Oboe 采集 PCM 并音频直驱百炼 Realtime，提交 `9ae6439`/`dd3c4ed`/`7239a18`；百炼凭据改落应用私有目录；88 项单测全绿、真机连续采集与音频上行约 6.5 分钟无错误；证据 `evidence/0005_tv_oboe_audio_realtime/`；分支 `feature/tv-m1-core` 未合并未推送）

## 交接卡
- **做了什么**：按 2026-12-25 拍板，语音入口从「读 ASR 日志文本」改为 **Oboe 采集原始 PCM 声音并音频直驱百炼 Realtime**——真机核对确认普通安装打不开 `/dev/snd/pcmC0D0c`、驱动只接受 48000 Hz、Android 12 `libcore.io.Os` 无通用 `ioctl`，故用 Oboe 1.11.2（AAudio）+ 最小 JNI 桥，应用侧重采样到 16000 Hz / 12 ch / 512 帧 / 12288 字节后下混成 16 kHz 单声道，以 `input_audio_buffer.append` 上行、`server_vad` 自动断句；`SessionCoordinator` 去掉 ASR 文本驱动；百炼凭据改落应用私有目录 `/data/user/0/com.skytv.tv/files/skytv-env`（权限 600）。提交 `9ae6439`（功能与单测）+ `dd3c4ed`（移除暂停的 ALSA ioctl 反射实现）。
- **证据路径**：`evidence/0005_tv_oboe_audio_realtime/`（本轮：Oboe 与音频直驱实现说明、入口页修复截图、构建与 88 项单测日志/XML、脱敏真机日志）；沿用 `evidence/0001_tv_host_unit_tests/`、`evidence/0002_tv_device_verification/`、`evidence/0003_tv_asr_log_replay_fix/`、`evidence/0004_tv_accessibility_key_injection/`。
- **未决项**：等用户：确认把 `feature/tv-m1-core`（`c2db11a`…`dd3c4ed`）合并回 `main` 并推送、确认目标电视刷写镜像与平台签名构建方式、提供 BLE 设备固件硬件（**低优先级**）；等 Agent：真机说话触发 `speech_started` → 工具调用 → 焦点变化的完整语音闭环、无障碍落键的深度验证（方向键焦点轨迹与真键的差异、触摸手势被系统取消的原因）。
- **下一步**：用户确认后合并回 `main`（合并前先清理主工作树的 `.gitignore` 与 `demos/`），cron 即随 18:00 定时跑 skytv；随后对着电视说话跑「PCM → 百炼 Realtime → 遥控器动作 → 焦点变化」全链路，并补无障碍落键的深度验证。

## 现状
- 代码仓 `git@github.com:aadnapp/skytv.git` 已克隆到 `/home/whole/data/src/skytv`，`main` 为 `756ea8f`；主工作树有未跟踪 `demos/` 与未提交的 `.gitignore` 改动（同一份改动已在分支里入库，合并前需先清理，否则 merge 会被拒）。
- 电视端工程在独立工作树 `/home/whole/data/src/skytv-wt/tv-m1`、分支 `feature/tv-m1-core`、提交 `c2db11a` + `2a0f0d2` + `04354f7` + `1d8ea7d` + `79fb86f` + `a0a89c8` + `e47d47d` + `9ae6439` + `dd3c4ed` + `7239a18`：`:core` 纯 JVM（BLE 帧编解码、遥控器键码映射、无障碍落键策略表、PCM 契约/重采样/通道映射/下混、ASR 日志解析/访问分级/新鲜度判定、凭据搜索路径、百炼 Realtime 事件与音频直驱会话状态机、WebSocket 客户端），`:app` Android 12 系统应用（常驻前台服务、Oboe PCM 采集与 JNI 桥、`MediaProjection` 采集、按键注入（无障碍主路 + 反射回落）、BLE GATT 控制通道、权限引导页、无障碍服务）；工程说明 `tv/README.md`。
- 主流程测试命令已固定：分支未合并时 `cd /home/whole/data/src/skytv-wt/tv-m1/tv && ./gradlew --no-daemon :core:test :app:testDebugUnitTest`（已实测 `BUILD SUCCESSFUL`），合并回 `main` 后改为 `cd /home/whole/data/src/skytv/tv && ./gradlew --no-daemon :core:test :app:testDebugUnitTest`；共 **88 项全绿**（`:core` 86 + `:app` 2），证据 `evidence/0001_tv_host_unit_tests/`、`evidence/0002_tv_device_verification/`、`evidence/0003_tv_asr_log_replay_fix/`、`evidence/0004_tv_accessibility_key_injection/`、`evidence/0005_tv_oboe_audio_realtime/`。
- **cron 已登记**（2026-12-24 用户明确要求）：`scripts/cron/daily-main-flow.sh` 增 skytv 段（Open Company 仓提交 `7f09f97`），默认 `WANT` 改为 `weband skytv`；合并回 `main` 后每天 18:00 与 weband 一同跑，结果追加到代码仓 `evidence/digest.md`；合并前 `tv/` 目录不在 `main` 工作树上，脚本安静跳过并记一行日志（不误判失败）。已用测试副本模拟合并后场景实跑通过（`skytv: 通过 tv=通过(21s)`）。同一次提交顺带修掉 watchdog 继承 flock 导致的「跑完后 90 分钟内无法补跑」缺陷。
- **真机结论（Hisense_TV，Android 12 / SDK 31，`192.168.1.8:5555`，普通安装 uid 10073）**：ASR 日志 tail 路线**可行**（「所有文件访问」即可读到，解析出 `rec`/`eof`/`conf` 正确）；服务可稳定存活；后台启动清单 receiver 在 Android 12 被禁；厂商 JSON 不严格（`rec:今天天气` 未加引号），解析须开 lenient；**日志被截短时按偏移读取会重放当天历史结果**（实测 65 条、11 条 `eof=1`），已改为「文件身份判轮转 + 行时间戳判新旧」，回归重放 0 条。
- **按键注入（2026-12-24 用户拍板改用 AccessibilityService）**：`INJECT_EVENTS` 是签名级权限，普通安装下反射入口可拿到但系统 `InputDispatcher` 拒绝分发，故主路换成无障碍（按键由系统代为投递，不需要该权限），反射保留为回落。**设备 framework 事实**（拉 `framework.jar` 用 `dexdump` 核对）：`GestureDescription.StrokeDescription` 无 `onKeyDown`/`onKeyUp`，`AccessibilityService` 上无任何按键注入方法（`onKeyEvent` 是入向接收），故改为把十个契约键映射到无障碍原语：`BACK`/`HOME` → `performGlobalAction`；`OK` → 焦点节点 `ACTION_CLICK`（落空补定点触摸）；方向键 → `ACTION_FOCUS`；音量 → `AudioManager.adjustStreamVolume`；`MENU` → 如实报不支持。**实测（部分，深度验证按用户指示延后）**：`HOME` 生效（焦点从天气应用回到桌面）、`BACK` 返回 true、`OK`/方向键在有节点树的应用上成功（焦点 bounds 有变化），触摸手势被系统取消，音量成功；已知差异：连续按 `DOWN` 焦点停在同一节点，与 adb 真键轨迹不一致，原因待查。启用方式暂用 adb 手工开（`settings put secure enabled_accessibility_services …` + `settings put secure accessibility_enabled 1`），注意 `am force-stop` 会连带关掉无障碍服务。
- 决策口径已按 **2026-12-25 音频直驱**定稿（取代 12-24 第四次拍板的文本驱动，旧决定按第十一节保留）：语音入口改用 Oboe 采集 PCM 原始声音，12→1 下混后 `input_audio_buffer.append` 上行、`server_vad` 自动断句、首帧音频建连、音频停止后空闲 45 s 自动关闭；BLE 只做控制通道。
- **Oboe 与音频直驱（2026-12-25 真机验证）**：放弃直接打开 `/dev/snd/pcmC0D0c`（普通安装无节点权限、驱动只接受 48000 Hz、Android 12 `libcore.io.Os` 无通用 `ioctl`），改用 Oboe 1.11.2（AAudio / OpenSL ES）+ `RECORD_AUDIO`；真机流 `api=AAudio rate=48000 ch=8 format=I16 sharing=Shared burst=960`，输出 `16000 Hz / 12 ch / 512 帧 / 12288 字节`，下混为 16 kHz 单声道后持续上行，WebSocket 会话已建立并连续运行约 6.5 分钟无错误；对着电视说话触发 `speech_started` → 工具调用 → 焦点变化的闭环未验证（`evidence/0005_tv_oboe_audio_realtime/`）。
- 百炼华北2（北京）已开通，`~/.config/skytv/env`（权限 600）含 `DASHSCOPE_API_KEY` / `BAILIAN_WORKSPACE_ID`；`compatible-mode/v1/models` 200、Realtime WebSocket 101 + `session.created` 已验证；**凭据已在电视上落应用私有目录** `/data/user/0/com.skytv.tv/files/skytv-env`（`chown u0_a70:u0_a70`、`chmod 600`，服务日志 `百炼凭据来源=/data/user/0/com.skytv.tv/files/skytv-env workspace=****`、`百炼配置就绪`），已删除 `/sdcard/skytv/env` 并恢复 `MANAGE_EXTERNAL_STORAGE` 为 `default`（外部存储授权重启会失效，不作首选）。
- 电视本机 ASR 原型 `demos/speechprobe/` 的源码与 `asr_capture.log` 已随 `2a0f0d2` 入库（构建产物排除）。
- 本产品暂无值班任务文件；主流程测试的 cron 登记已完成。

## 已完成功能
### 功能
- 2026-12-25 **Oboe 采集 PCM 并音频直驱百炼 Realtime，提交 `9ae6439` + `dd3c4ed`**：用户拍板「用 oboe 打开声卡取声音数据」「SessionCoordinator 去掉 ASR 文本驱动会话，直接用音频」；真机核对 `/dev/snd/pcmC0D0c` 权限、驱动格式与 Android 12 `libcore.io.Os` 无通用 `ioctl` 后放弃该路线，改用 Oboe 1.11.2（AAudio）+ 最小 JNI 桥；`:core` 新增 48→16 kHz 重采样、通道选取、8→12 映射、12→1 下混，`SessionCoordinator` 改为 `input_audio_buffer.append` 上行 + `server_vad`；百炼凭据改落应用私有目录避免重启掉授权；88 项单测全绿，真机连续采集与音频上行约 6.5 分钟无错误（`evidence/0005_tv_oboe_audio_realtime/`）。
- 2026-12-24 **按键注入改用 AccessibilityService 并提交 `a0a89c8` + `e47d47d`**：真机核对 `framework.jar` 确认设备无按键手势接口、无障碍侧无按键注入方法，故把十个契约键映射到无障碍原语（全局动作 / 节点点击 / 节点焦点 / 触摸兜底 / `AudioManager` 音量），菜单键如实报不支持；新增 `core/input/RemoteKeyStrategy` 策略表（纯数据、可离线单测）、`accessibility/` 无障碍服务与进程内桥、`AccessibilityKeyInjector`（主路）、`KeyInjectorRouter`（回落反射）、`KeySelfTest`（服务侧自检）、清单注册与 adb 启用命令注释；`BailianConfig.resolve` 按「环境变量 → 私有目录 → 外部存储 → 开发机」搜凭据；实测 `HOME`/`BACK`/`OK`/方向键生效，**百炼凭据已在电视上落地**（`adb push` 到 `/sdcard/skytv/env`），主机端单测增至 67 项全绿（`evidence/0004_tv_accessibility_key_injection/`）。
- 2026-12-24 **主流程测试登记进 cron（Open Company 仓 `7f09f97`）**：`scripts/cron/daily-main-flow.sh` 增 skytv 段、默认 `WANT` 改为 `weband skytv`，合并回 `main` 后每天 18:00 与 weband 同跑；合并前安静跳过不误判失败；已用测试副本模拟合并后场景实跑通过；同次修掉 watchdog 继承 flock 导致的「跑完后 90 分钟内无法补跑」缺陷。
- 2026-12-24 **修 ASR 日志截断导致的历史结果重放并提交 `1d8ea7d`**（待办8，历史路线，2026-12-25 被音频直驱取代）：真机回归发现日志变短时偏移归零会把当天 65 条历史结果整段重放（11 条 `eof=1`，按会话触发口径会凭空建 11 次百炼会话）；改为「文件身份判轮转、行时间戳判新旧」，回归重放 0 条；新增 `AsrLogFreshness`、`AsrLogFile.fileKey` 与 10 项单测（`evidence/0003_tv_asr_log_replay_fix/`）。
- 2026-12-24 **真机验证并提交 `2a0f0d2` + `04354f7`**：包结构统一到 `com.skytv.tv`（修真机首装崩溃）、BLE 运行时权限与扫描保护、通知渠道先于 `startForeground`、Service 惰性构造修真机 NPE；按键注入按真机事实改为「已提交」语义并暴露 `INJECT_EVENTS` 权限状态；新增权限引导页与 ASR 访问分级；`demos/speechprobe/` 源码入库（`evidence/0002_tv_device_verification/`）。
- 待办9（2026-12-24 完成）：第四次拍板答复四项语音待定——BLE 设备传送语音暂不启用、触发方式 = ASR 结果驱动 + 短会话窗口、ASR 接入百炼的输入形态 = 文本、电视 ASR 物理拾音路径不追究；结论已回写 `AGENTS.md`、`goal.md`、`docs/research-2026-12-24.md` 与 `docs/ble-protocol.md`，旧条目按第十一节保留并注明。
- 2026-12-24 电视端工程 `tv/` 建立并提交 `c2db11a`（分支 `feature/tv-m1-core`）：`:core` 协议与会话层、`:app` Android 12 系统应用；主机端单测 39 项全绿（`evidence/0001_tv_host_unit_tests/`）；主流程测试命令已固定并写入产品 `AGENTS.md`。
- 2026-12-24 第三次拍板语音入口变更并按第十一节全量回写；`demos/speechprobe/` 电视 ASR 原型实测取到 `eof=1` 识别文本。
- 2026-12-24 启动调研、模型与接入路线选型、BLE 方案 A 与协议契约、产品约定与目标/交接文档、百炼凭据连通性验证、代码仓初始化。

## 待办

### 电视端
|id|内容|
|---|---|
|1|等 Agent：建立 Android 12 电视端 Kotlin/Java 工程与常驻系统服务骨架。<br>[高][进行中] 工程已在分支 `feature/tv-m1-core` 提交 `c2db11a` + `2a0f0d2` + `a0a89c8`（`tv/` 的 `:core` + `:app`，`SkyTvService` 常驻前台服务，无障碍服务）；**真机已验证**：服务稳定存活、ASR 日志可读可解析、按键注入改走无障碍后 `HOME`/`BACK`/`OK`/方向键生效；未做：`MediaProjection` 采集实测、BLE 真机连接、无障碍落键深度验证（待办 12）；证据 `evidence/0001_tv_host_unit_tests/`、`evidence/0002_tv_device_verification/`、`evidence/0004_tv_accessibility_key_injection/`。|
|2|等 Agent：实现百炼 `qwen3.8-omni-flash-realtime` WebSocket 客户端与会话状态机。<br>[高][进行中] `BailianRealtimeClient`、`RealtimeSession`（**2026-12-25 改为音频直驱 + 45 s 空闲关闭**）与事件编解码已实现并离线单测通过；凭据已落电视应用私有目录 `/data/user/0/com.skytv.tv/files/skytv-env`（权限 600，服务日志 `百炼凭据来源=…`、`百炼配置就绪`）；**真机 WebSocket 会话已建立并持续上行音频约 6.5 分钟无错误**（`evidence/0005_tv_oboe_audio_realtime/`）；未做：对着电视说话触发 `speech_started` → `response.function_call_arguments.done` 工具往返与焦点变化。|
|3|等 Agent：实现 BLE GATT Client（`BluetoothGatt`）与 `docs/ble-protocol.md` 电视侧编解码。<br>[高][进行中] 帧编解码与遥控器键码映射已实现并单测通过（`:core`），电视侧 GATT 客户端已写（白名单扫描、读 `version`、订阅 `ctrl`、`KEY` 帧回调）；真机已修 `BLUETOOTH_SCAN` 运行时权限崩溃与扫描异常外抛，白名单为空时按设计跳过扫描；未做：真机连接与固件侧联调，BLE 音频承载 `audio_opus` 按第四次拍板暂不启用。|
|8|~~等 Agent：按 `demos/speechprobe/` 方式把电视本机 ASR 文本结果接入会话主链路。~~<br>[高][已完成（历史路线，2026-12-25 被音频直驱取代）] `AsrLogWatcher` 与 `AsrLogParser` 已实现并真机端到端验证，截断重放缺陷已修（`1d8ea7d`，`evidence/0003_tv_asr_log_replay_fix/`）；2026-12-25 用户拍板改为 Oboe 采集 PCM 原始声音直驱，`AsrLogWatcher` 已从 `SkyTvService` 主链路摘除，旧 ASR 解析代码保留供历史参考；新链路见 `evidence/0005_tv_oboe_audio_realtime/`。|
|11|等用户：确认平台签名 / 系统构建方式。<br>[高][未开始] 真机实测确认 `INJECT_EVENTS` 是签名级权限，普通安装下反射能拿到 `injectInputEvent` 入口但系统 `InputDispatcher` 拒绝分发（`Asynchronous input event injection permission denied.`）。**状态更新（2026-12-24）**：按键注入主路已改用 `AccessibilityService`（不需要 `INJECT_EVENTS`），普通安装下 `HOME`/`BACK`/`OK`/方向键实测生效，故本条从「让按键注入真正生效」降为「让反射回落路径与平台签名可用的那部分真正生效」；落地仍需系统构建把应用做成 `priv-app` 预授予权限，或系统侧改用 Framework 注入接口——需与待办 6 的刷写镜像一起确认。|
|4|~~等用户：把主流程测试命令登记到 `scripts/cron/daily-main-flow.sh`。~~<br>[中][已完成] 2026-12-24 用户明确要求后已执行：`scripts/cron/daily-main-flow.sh` 增 skytv 段、默认 `WANT` 改为 `weband skytv`，命令写的是合并后的路径 `cd /home/whole/data/src/skytv/tv && ./gradlew --no-daemon :core:test :app:testDebugUnitTest`；合并前 `tv/` 目录不在 `main` 工作树上，脚本安静跳过并记一行日志（不误判失败）；已用测试副本模拟合并后场景实跑通过（`skytv: 通过 tv=通过(21s)`）。Open Company 仓提交 `7f09f97`。剩余尾巴：值班任务文件待补。|
|10|等用户：确认把 `feature/tv-m1-core` 合并回 `main` 并推送远端。<br>[中][未开始] 本地已有 `c2db11a`、`2a0f0d2`、`04354f7`、`1d8ea7d`、`79fb86f`、`a0a89c8`、`e47d47d`、`9ae6439`、`dd3c4ed`、`7239a18` 十个电视端一侧提交；合并与推送属对外操作，按公司准则需先确认；**合并前主工作树有两个拦路项**（`/home/whole/data/src/skytv`，`.gitignore` 有未提交改动、`demos/` 未跟踪但内容已进分支，会导致 merge 被拒），先执行：<br>`cd /home/whole/data/src/skytv && git checkout -- .gitignore && mv demos /tmp/skytv-demos-backup && git merge feature/tv-m1-core`<br>合并后再推远端；合并后 cron 的 skytv 段即生效。|
|12|等 Agent：补无障碍落键的深度验证。<br>[中][未开始] 2026-12-24 用户指示「改用 AccessibilityService 做按键注入，后面再验证」，本轮只做实现与初步实测（`HOME`/`BACK`/`OK`/方向键生效）。待查两点：① 连续按 `DOWN` 时焦点停在同一节点，与 adb 真键轨迹不一致（节点打分策略 vs 系统焦点算法）；② 定点触摸手势被系统取消的原因（是否与目标窗口类型或手势时长有关）。方法：uiautomator dump 对比焦点 bounds，服务侧自检入口 `am startservice -n com.skytv.tv/.SkyTvService --es selftest <KEY>`（不弹界面，焦点留在被测应用）。|

### BLE 设备固件
|id|内容|
|---|---|
|5|等用户：提供 BLE 设备固件实际硬件与开发板。<br>[低][未开始] **优先级已下调（2026-12-24 用户指示「BLE 固件硬件，低优先级待办」）**：控制通道的固件侧不阻塞语音主链路，先不推进。只需支持 BLE GATT Server 的板子即可；按 `docs/ble-protocol.md` 独立实现 GATT Server 与控制通道（`ctrl`/`version`/`KEY`/配对绑定），一次提交只改一侧。状态注：BLE 语音暂不启用，固件侧本轮不实现本地唤醒词与 Opus 编码（第四次拍板）。|

### 通用
|id|内容|
|---|---|
|6|等用户：确认目标电视的具体刷写镜像与构建方式。<br>[中][未开始] 不关注具体型号，系统构建在别处；真机端到端验收前需可用镜像；与待办 11 的平台签名要求合并确认。|
|7|等 Agent：真机端到端联调与证据归档。<br>[中][进行中] 已完成：电视本机 ASR 文本读取与解析、日志截断重放缺陷修复（`evidence/0002_tv_device_verification/`、`evidence/0003_tv_asr_log_replay_fix/`）、按键注入改走无障碍并在有节点树的应用上实测生效（`evidence/0004_tv_accessibility_key_injection/`）、Oboe PCM 采集与音频直驱百炼会话建立并持续上行（`evidence/0005_tv_oboe_audio_realtime/`）；未做：对着电视说话 → `speech_started` → 百炼 Realtime 工具调用 → 遥控器动作 → 焦点变化 → 播报（`MediaProjection` 令牌未验证）；证据落 `evidence/NNNN_` 并按第十节更新本表状态。原「BLE 唤醒 → 语音上行」起点已被 2026-12-24 第三次拍板取代，第四次拍板进一步确认 BLE 语音暂不启用，2026-12-25 改为 Oboe 音频直驱。|

> 待办编号已用到 12；新条目取 13。
