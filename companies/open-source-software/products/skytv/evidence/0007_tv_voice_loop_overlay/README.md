# 0007 语音闭环落地 + 电视顶部透明悬浮球显示会话状态

日期：2026-12-25
代码仓：`git@github.com:aadnapp/skytv.git`（本地 `/home/whole/data/src/skytv`）
分支：`feature/tv-m1-core`（独立工作树 `/home/whole/data/src/skytv-wt/tv-m1`）
提交：`98a413e` feat(tv): 语音闭环落地并用顶部透明悬浮球显示会话状态
真机：Hisense_TV，Android 12（SDK 31），`192.168.1.8:5555`，普通安装（uid 10070）

## 起因与口径变更

用户要求「待办 7 的完整语音闭环执行」，随后改口径：

> 「不用 TTS 播放，先做个透明的悬浮球在电视顶部中间，显示状态」

即**取消「模型语音由电视扬声器播报」这一环**，会话状态改由电视顶部中间的透明悬浮球显示：
会话阶段、模型听到的语音、工具调用与执行结果。本轮提交按此口径实现，不含任何 TTS 播放。

## 语音闭环（待办 7）

链路：PCM 音频上行 → 服务端 VAD 断句 → 语音识别文本 → 模型工具调用 → 遥控器动作 → 焦点变化。

### 注入音频代替真人拾音

没有真人在电视前说话时，用一段预生成的语音素材当作麦克风输入，走完全相同的上行路径
（`input_audio_buffer.append`），保证验证的是**真实链路**而不是模拟事件：

- 素材 `tts-down.pcm`：16 kHz / 单声道 / 16 bit 小端，87 040 字节（2.72 s），
  文本「请按一下遥控器的下方向键。」。
- 生成方式：百炼 CosyVoice HTTP 合成（`cosyvoice-v3-flash`，voice `longanyang`），
  再转成 16 kHz 单声道 PCM。合成用的 API Key 走环境变量 `DASHSCOPE_API_KEY`（值不入库）。
  素材与校验值在 `tts-down.pcm`、`tts-down.pcm.sha256`。
- 入口：`SkyTvService` 的自检命令 `AUDIO:<path>`（`injectAudioFile`）——
  读 16 kHz 单声道 PCM，前后补 500 ms / 1200 ms 静音，注入期间**停掉麦克风采集**
  （避免环境噪音与注入音频混流），结束后恢复采集。
- 上行节奏：`SessionCoordinator.injectMonoPcm` 按 1024 字节（512 点 @16 kHz = 32 ms）切片，
  按 32 ms 节奏 `session.onAudio()` 上行；首片静音用于触发建连，会话 ACTIVE 后才发。

### 真机跑通结果

`device-loop.log`（本次归档）：

```
注入音频 87040 字节 → 补静音后 141440 字节
已停止采集
注入音频 138 片（每片 1024 字节）
取消未完成的动作
检测到语音开始，打断未完成动作
检测到语音结束
识别到用户语音: 请按一下遥控器的下方向键。
厂商全局动作 key=DOWN action=17 结果=true
本轮回复结束
模型回复文本: 下方向键已经按下了。
注入结束，恢复麦克风采集
```

- 服务端 VAD 正常断句（`speech_started` → `speech_stopped`），识别文本与注入素材一致。
- 模型给出 `press(DOWN)` 工具调用 → 无障碍厂商全局动作 17 注入成功（`结果=true`）。
- 焦点确实移动：`focus.txt` 记录起点 `[66,272][670,679]` → 终点 `[66,283][670,703]`
  （点播首页列表向下滚动一格）。
- 注入结束后麦克风采集自动恢复（`api=AAudio rate=48000 ch=8 format=I16`）。

## 透明悬浮球（顶部中间）

`:app` 新增 `StatusOverlay`：

- 窗口类型 `TYPE_APPLICATION_OVERLAY`，`FLAG_NOT_FOCUSABLE | FLAG_NOT_TOUCHABLE`
  ——只看状态，不抢焦点、不吃遥控器按键，否则会破坏按键注入的验证。
- 顶部中间一个 36 dp 半透明状态球（描边颜色即状态）+ 三行文字：
  标题（会话阶段）、`听到「…」`、`工具 …→结果`。
- 工具参数用 `ToolArguments.summary` 压缩成 `press(DOWN)` 这类短摘要，不显示长 JSON。
- 文案组装放在 `:core` 的 `StatusText`（纯 JVM、可离线单测）。
- 需要「显示在其他应用上层」权限，调试授权：
  `adb shell appops set com.skytv.tv SYSTEM_ALERT_WINDOW allow`。

实测显示（`overlay-after-fix.png` 全屏截图、`overlay-crop.png` 放大裁剪）：

```
会话中
听到「请按一下遥控器的下方向键。」
工具 press(DOWN)→ok
```

## 真机缺陷：WRAP_CONTENT 悬浮窗的「收缩回环」

初版悬浮窗用 `WRAP_CONTENT` 窗口，文字末尾**始终有省略号**，明明文字不长。

### 现象

- 文字内容完整（「听到「请按一下遥控器的下方向键。」」共 17 字），但显示成
  `听到「请按一下遥…`，两行都在同一像素宽度处被截断。
- 放宽字符上限（60 字符）与控件宽度（2000 dp）**均无效**——说明不是字符截断，是测量宽度受限。

### 诊断（探针法）

在窗口的每一层容器与文字控件里插入打印 `MeasureSpec` 的探针，测得：

```
探针[root]  收到 spec=AT_MOST 880     → 测得 371x124
探针[column]收到 spec=AT_MOST 748     → 测得 239x100
探针[tool]  收到 spec=EXACTLY 239     → 测得 239x34  layout=239
探针[root]  收到 spec=AT_MOST 371     ← 第二次测量被自己上一帧的宽度卡住
探针[column]收到 spec=AT_MOST 239
```

同时 `Paint.measureText()` 给出文字自然宽度 436 px，而布局宽度只有 239 px。

### 成因

AOSP 对 `WRAP_CONTENT` 窗口的测量是「收缩回环」：

1. 首帧按内容量出窗口宽度 371 px（文字列 239 px），窗口管理器把窗口定成这个宽度；
2. 下一帧窗口管理器只给 `AT_MOST(上一帧窗口宽度)`=371 px；
3. 列容器于是只给文字 `AT_MOST 239`（371 − 气泡内边距 132），文字按 239 px 排版，
   `ellipsize` 生效，末尾冒出省略号；
4. 量出的窗口宽度还是 371 px，循环自我维持——**文字再也长不回去**。

### 修法

1. 窗口改成 `MATCH_PARENT` 整屏透明窗口（`fillxfill`），气泡自己在屏内顶部居中，
   彻底断掉回环：`window-info.txt` 里现在是 `mAttrs={(0,0)(fillxfill) …}`、
   `Requested w=1920 h=1080`、`mFrame=[0,0][1920,1080]`。
2. 文字控件按 `Paint.measureText()` 算出的自然宽度**显式定宽**，不再依赖 `wrap_content`
   的测量结果，父级规格再窄也不会把字排成省略号。

对照图：`overlay-before-fix-zoom.png`（修复前，末尾带省略号）vs `overlay-crop.png`（修复后，文字完整）。

## 本轮代码改动

| 文件 | 改动 |
|---|---|
| `tv/core/.../realtime/RealtimeEventParser.kt` | 补 `SPEECH_STOPPED`/`INPUT_TRANSCRIPT_COMPLETED`/`AUDIO_TRANSCRIPT_DONE`/`TEXT_DELTA` 四类事件；`transcript` 兼容 `transcript` 与 `text`+`stash` 两种字段 |
| `tv/core/.../realtime/RealtimeSession.kt` | 新增 `onStatus` 回调，在语音起止、识别文本、工具调用与结果、回复文本、`response.done`、失败等节点发状态快照 |
| `tv/core/.../realtime/RealtimeEvents.kt` | 补 `input_audio_transcription.model=qwen3-asr-flash-realtime` 与 `audio.output.format`（pcm/24000） |
| `tv/core/.../realtime/ToolArguments.kt` | 新增 `summary()`：`{"key":"DOWN"}` → `DOWN` |
| `tv/core/.../realtime/StatusUpdate.kt`（新） | 状态快照：`state`/`heard`/`reply`/`tool`/`toolResult`/`note` |
| `tv/core/.../realtime/StatusText.kt`（新） | 悬浮球文案组装（标题、听到/工具分行、截断），放在 `:core` 便于主机端单测 |
| `tv/app/.../overlay/StatusOverlay.kt`（新） | 顶部中间透明悬浮球 |
| `tv/app/.../session/SessionCoordinator.kt` | 新增 `onStatus` 透传与 `injectMonoPcm`（32 ms 切片上行） |
| `tv/app/.../SkyTvService.kt` | 接线悬浮球与状态回调；新增 `AUDIO:<path>` 自检分支 |
| `tv/app/src/main/AndroidManifest.xml` | 补 `SYSTEM_ALERT_WINDOW` 权限 |

## 验证

- 主机端单测 **103 项全绿**（`:core` 101 + `:app` 2；本轮新增 `StatusTextTest` 5 项、
  `ToolArgumentsTest` 4 项），XML 见 `core-test-results/`、`app-test-results/`，
  构建日志见 `build-and-test.log`。
- 真机：语音闭环跑通（见上），悬浮球三行文字完整显示。

## 证据清单

| 文件 | 内容 |
|---|---|
| `device-loop.log` | 真机闭环全量日志（语音起止、识别文本、工具调用、注入结果、模型回复、采集恢复） |
| `focus.txt` | 注入前后焦点 bounds |
| `overlay-after-fix.png` | 修复后悬浮球全屏截图 |
| `overlay-crop.png` | 修复后悬浮球放大裁剪（文字完整） |
| `overlay-before-fix-zoom.png` | 修复前放大裁剪（末尾省略号），用于对照 |
| `window-info.txt` | 悬浮窗窗口属性（`fillxfill`、`Requested w=1920 h=1080`） |
| `package-info.txt` | 真机安装版本与更新时间 |
| `build-and-test.log` | 构建与测试日志 |
| `core-test-results/`、`app-test-results/` | 103 项单测 XML |
| `tts-down.pcm`、`tts-down.pcm.sha256` | 测试语音素材与校验值 |

## 未决

- 待办 7 的最后一段「模型语音播报」按用户新口径**取消**，本轮不实现。
- 闭环用注入音频验证；真人对着电视说话的自然路径（麦克风采集 → VAD → 工具调用）
  在同一代码路径上，但拾音环节未经真人验证。
- 悬浮球依赖 `SYSTEM_ALERT_WINDOW`，普通安装需用户手动授权或 adb `appops` 授权；
  `priv-app`/系统签名安装可静态授予。
- `feature/tv-m1-core` 合并回 `main` 并推送远端仍待用户确认（对外操作）。
