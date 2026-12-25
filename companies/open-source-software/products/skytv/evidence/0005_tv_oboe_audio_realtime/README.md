# 0005 Oboe 采集 PCM 与音频直驱百炼 Realtime

日期：2026-12-25
代码仓：`git@github.com:aadnapp/skytv.git`（本地 `/home/whole/data/src/skytv`）
分支：`feature/tv-m1-core`（独立工作树 `/home/whole/data/src/skytv-wt/tv-m1`）
提交：`9ae6439` feat(tv): 改用 Oboe 采集 PCM 并让音频直驱百炼 Realtime、
`dd3c4ed` chore(tv): 移除暂停的 ALSA ioctl 反射实现、
`7239a18` fix(tv): 修入口页点开即退回桌面并显示权限与服务状态
真机：Hisense_TV，Android 12（SDK 31），`192.168.1.8:5555`，普通安装，已禁用 `com.aispeech.dui.dds.tvassistant`

## 起因与口径变更

用户先要求「不要从日志文件获取识别结果了，从 `/dev/snd/pcmC0D0c` 获取声音数据吧」，
并给出 App 期望格式（16000 Hz / 12 ch / 16 bit / 512 帧 / 12288 字节）与硬件侧 PDM
采集格式（48000 Hz / 8 ch / 1536 帧 / 24576 字节）；随后明确「JNI-AIAudioRecord 不用管，
照着 app 侧格式拿声音」，再拍板「暂停当前活动，用 oboe 打开声卡取声音数据」，
最后要求「SessionCoordinator 去掉 ASR 文本驱动会话，不上行音频，直接用音频吧」。
按公司准则第十一节，2026-12-24 第四次拍板的「ASR 文本驱动 + 不上行音频」保留为历史决定，
以本节及 `goal.md` / `handoff.md` / `AGENTS.md` 当前条目为准。

## 为什么放弃直接打开 `/dev/snd/pcmC0D0c`

真机逐项核对后确认直接打开节点不可行：

1. 节点属 `system:audio`、权限 0660，普通安装应用打开返回 `Permission denied`；
   即使临时 `chmod 666`，普通 untrusted_app 仍会遇到 SELinux `audio_device` 拒绝。
2. `tinycap` 参数扫描表明驱动**只接受 48000 Hz**，请求 16000 Hz 报 `cannot set hw params`；
   `-c 8` / `-c 12` 均可打开但有效通道集合不同，不能把厂商 JNI 的 mic/ref/noise 索引当作固定映射。
3. ALSA 读数据前必须用 `SNDRV_PCM_IOCTL_HW_PARAMS`（604 字节）/ `SW_PARAMS`（104 字节）/
   `PREPARE` / `START` 配置硬件参数（strace `tinycap` 已确认）。Android 公开 `android.system.Os`
   没有通用 `ioctl`；把设备 `/apex/com.android.art/javalib/core-libart.jar` 用 `dexdump` 核对，
   确认 Android 12 的 `libcore.io.Os` **只有** `ioctlFlags` / `ioctlInt` / `ioctlInetAddress` /
   `ioctlMTU`，没有通用 `ioctl(FileDescriptor, long, byte[])`，故纯 Java 反射路线走不通。

按用户指示暂停该路线，改用 **Oboe 1.11.2**（Google Maven Prefab + NDK r27d + CMake，
仅 `armeabi-v7a`），`RECORD_AUDIO` 运行时权限下普通安装即可采集。

## 实现链路

```text
Oboe AAudio 输入流 48000 Hz / 8 ch / I16 / sharing=Shared / burst=960
  → AudioResampler 48000→16000（Kaiser β=8.6、48 taps、6800 Hz 截止，86.4 dB 混叠抑制）
  → AudioChannelMapper 8→12（应用侧契约：512 帧 / 12288 字节）
  → AudioDownmix mic[0..3] 平均 → 16 kHz / 1 ch / 16 bit 小端 PCM
  → input_audio_buffer.append（base64），server_vad 自动断句触发响应
```

- `:core` 新增 `core/audio/`：`AudioPcmContract`、`AudioResampler`、`AudioChannelSelection`、
  `AudioChannelMapper`、`AudioDownmix`，纯 JVM 可离线单测。
- `:app` 新增 `cpp/oboe_capture.cpp` + `cpp/CMakeLists.txt` + `capture/OboePcm.kt`：
  最小 JNI 桥 `libskytv_oboe.so`，阻塞 `read()` 输出交错 I16 采样；`PcmAudioCapture` 按实际
  流参数自适应后输出应用侧契约帧。
- `RealtimeEvents`：`sessionUpdate` 显式声明 `audio.input.format = pcm / 16000`；新增
  `audioAppend`、`sessionFinish`，删除 `userText`。
- `RealtimeSession`：`onAsrText` → `onAudio(base64)`；首帧音频建连、连接期间有界缓存 20 帧、
  `speech_started` 打断未完成动作、工具结果回传后显式 `response.create`，关闭前发 `session.finish`。
- `SessionCoordinator`：`onAsrResult` → `onPcmFrame(frame)`，下混后上行；`SkyTvService` 把
  PCM 帧同时喂给 `coordinator` 并保留每 2 秒诊断日志。

## 电视上的百炼凭据（私有目录方案）

`/sdcard/skytv/env` 依赖 `MANAGE_EXTERNAL_STORAGE`，电视重启后该授权会落回 `default` 并拒绝读取。
2026-12-25 按用户要求改用应用私有目录，已删除外部存储副本并恢复 `MANAGE_EXTERNAL_STORAGE` 为 `default`：

```bash
adb root
adb push ~/.config/skytv/env /data/user/0/com.skytv.tv/files/skytv-env
adb shell chown u0_a70:u0_a70 /data/user/0/com.skytv.tv/files/skytv-env
adb shell chmod 600 /data/user/0/com.skytv.tv/files/skytv-env
```

服务日志：`百炼凭据来源=/data/user/0/com.skytv.tv/files/skytv-env workspace=****`、`百炼配置就绪`。
令牌与 workspace id 均写 `****`，不入库。

## 验证结果

构建与单测（日志见 `build-and-test.log`，JUnit XML 见 `core-test-results/` 与 `app-test-results/`）：

```bash
cd /home/whole/data/src/skytv-wt/tv-m1/tv
./gradlew --no-daemon :core:test :app:testDebugUnitTest :app:assembleDebug
```

`BUILD SUCCESSFUL`，**88 项单测全绿**（`:core` 86 + `:app` 2），比 0004 多 21 项
（音频契约/重采样/通道选取/映射/下混 19 项 + 会话与事件改动 2 项净增）。

真机日志（`device-logs.txt`，已脱敏）：

```text
SkyTvOboe: 已打开输入流 api=AAudio rate=48000 ch=8 format=I16 sharing=Shared burst=960
SkyTV/Audio: 开始采集: api=AAudio rate=48000 ch=8 format=I16 sharing=Shared burst=960 state=Started 输出=16000Hz/12ch/512帧/12288字节
SkyTV/Service: 百炼凭据来源=/data/user/0/com.skytv.tv/files/skytv-env workspace=****
SkyTV/Session: 音频直驱：建立会话
SkyTV/Session: 会话已建立（音频直驱）
SkyTV/Service: PCM采集 帧数=12441 帧长=6144字节=12288 峰值=31~170 累计=2s
```

约 6.5 分钟连续采集与音频上行，无 `error` / 断连 / 重启；帧长 6144 shorts = 12288 字节，
符合 `512 × 12 × 2` 契约。

## 入口页「应用无法打开」修复（2026-12-25，`7239a18`）

真机点桌面图标后一闪退回桌面。logcat 定位：`PermissionActivity.onCreate` 在蓝牙权限已授予时立刻
`finish()`，随后仍执行 `requestAllFilesAccess()` 跳 `Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION`，
这台电视没有对应设置 Activity，抛 `ActivityNotFoundException: No Activity found to handle Intent`。
音频直驱后凭据在应用私有目录，**「所有文件访问」已不再需要**。

改为常驻状态页：按需申请 `RECORD_AUDIO` + 蓝牙权限，显示录音/蓝牙/无障碍/常驻服务/音频采集/百炼凭据状态，
提供「申请权限」「启动服务」按钮并每秒刷新；自检入口 `runSelfTestIfRequested` 保留。真机从桌面启动后
`mResumedActivity=com.skytv.tv/.PermissionActivity` 稳定停留，点「启动服务」后状态全部变为「已就绪」
（截图 `app-entry.png`），88 项单测仍全绿。

## 未做项

- 真机对着电视说话触发 `speech_started` → 工具调用 → 焦点变化的完整语音闭环未验证（WebSocket 会话已建立、音频持续上行无报错）。
- `MediaProjection` 令牌未验证。
- 平台签名构建下的按键注入实际效果；无障碍落键深度验证（待办 12）。
- BLE 设备固件侧（低优先级，另一次提交）。
- 分支 `feature/tv-m1-core` 未合并回 `main`、未推送远端（属对外操作，等用户确认）。

## 产物

- `build-and-test.log`：构建与 88 项单测日志。
- `core-test-results/`、`app-test-results/`：JUnit XML。
- `device-logs.txt`：真机 Oboe 流信息、会话建立与连续 PCM 采集日志（workspace id 已脱敏为 `****`）。
- `app-entry.png`：入口页真机截图（权限与状态全部「已就绪」）。
