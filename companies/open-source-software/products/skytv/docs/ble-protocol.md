# SkyTV BLE 线协议说明（ble-protocol.md）

本文件是 BLE 设备固件与 Android 12 电视端之间的**唯一契约**（公司准则第九节「契约只靠文档」的口径）。两侧代码各自独立实现与单测，不得 `#include` / `import` / 链接对方文件，也不得从本文件生成代码；协议变更先改本文件，再分别改两侧。定稿日期 2026-12-24，方案 A（自定义私有服务）。

> **状态注（2026-12-24 第三次拍板，2026-12-24 第四次拍板答复）**：语音入口已改为用 `demos/speechprobe/` 取电视本机 ASR 文本结果，BLE 设备传送语音**暂不启用**（按公司准则第十一节，旧条目不删，在此注明并以 `docs/research-2026-12-24.md` 第六节「第三次拍板」「第四次拍板」块与 7.7 节为准）。因此本文中 `audio_opus` 特征、`OPUS_FRAME` 帧、Opus 编码参数、PCM 转 `input_audio_buffer.append`、`WAKE`/会话就绪后发音频等**音频承载条款保留在契约里但状态为暂不启用**；**契约内容本轮不改，需要时再启用，启用前不改本文件**。`ctrl`/`version`/`KEY`/`STATUS`/配对绑定等控制通道条款仍为已定，本轮照此实现。原因：电视本机 ASR 已实测可取到文本，语音输入不需要 BLE 设备承载。

## 一、角色与承载
- **BLE 设备 = GATT Server（Peripheral）**：本地唤醒词检测、Opus 编码、按键/唤醒指令发起。**状态注（第四次拍板）**：本地唤醒词与 Opus 编码对应 BLE 语音承载，暂不实现；按键指令发起仍有效。
- **电视 = GATT Client（Central）**：`BluetoothGatt` 扫描并连接 BLE 设备，发现服务/特征，订阅 Notify、写 `ctrl`；承担屏幕采集、遥控器 `KeyEvent` 注入，以及**（暂不启用）**语音上行转发至云端 Realtime 服务。
- **承载内容**：BLE 链路只传 Opus 低码率语音与按键/会话控制，不传屏幕画面（画面由电视侧采集上送云端）；模型播报初版由电视本机扬声器输出。**状态注（第四次拍板）**：Opus 语音承载暂不启用；按键/会话控制、不传屏幕画面、电视扬声器播报仍有效。

## 二、GATT 服务与特征（128-bit UUID，已固定）

| 项目 | UUID | 属性 | 方向 | 说明 |
|---|---|---|---|---|
| 服务 | `f2a90010-5b3e-4c7a-9d81-6e0f2c8a4b00` | Primary Service | — | SkyTV 私有服务 |
| `audio_opus` | `f2a90010-5b3e-4c7a-9d81-6e0f2c8a4b01` | Notify（需启用 CCCD） | 设备 → 电视 | Opus 语音帧，见第四节（暂不启用） |
| `ctrl` | `f2a90010-5b3e-4c7a-9d81-6e0f2c8a4b02` | Write + Notify | 双向 | 控制与状态帧，见第五节 |
| `version` | `f2a90010-5b3e-4c7a-9d81-6e0f2c8a4b03` | Read | 电视读设备 | ASCII 协议版本串，如 `"skytv-ble/1.0"` |

连接建立后电视先读 `version` 确认版本一致（不一致记 `ERROR` 并停止会话），再订阅 `ctrl` 的 Notify。**状态注（第四次拍板）**：`audio_opus` 的 Notify 暂不订阅，音频承载整段暂不启用。

## 三、帧格式
所有特征上的载荷统一为紧凑二进制帧：

```text
+--------+--------+------------------+
| type:1 | len:1  | payload:len      |
+--------+--------+------------------+
```

- `type`：1 字节无符号整数，取值见第四、五节；未知 type 忽略并回 `STATUS(UNKNOWN_TYPE)`。
- `len`：1 字节无符号整数，payload 长度（0–242）。
- 单帧总长 ≤ 244 字节；连接建立后协商 ATT MTU（建议 247，payload 上限 242；降级到默认 MTU 23 时 `len` ≤ 20）。一帧 Opus 不跨 GATT 分包，`audio_opus` 每次 Notify 发一帧。**状态注（第四次拍板）**：本节的 MTU 与分包规则属音频承载，暂不启用；控制帧 payload 远小于此上限。

## 四、音频帧（`audio_opus`）

> 本节及 `OPUS_FRAME`、`WAKE` 后发音频的时序**状态为暂不启用**（2026-12-24 第四次拍板答复：BLE 设备传送语音暂不用），条款保留在契约里不改；以本文件开头「状态注」与 `docs/research-2026-12-24.md` 7.7 节为准。
- **编码**：Opus，16 kbps 目标码率，20 ms 帧长，单声道；设备算力不足时可降至 8–12 kbps（双方按 `version` 约定档位，本版默认 16 kbps）。
- **`type = 0x04`（OPUS_FRAME）**：`payload` 为一帧 Opus 数据，`len` 为字节数（16 kbps / 20 ms 约 40 字节）。
- 电视侧把 Opus 解码为 16 kHz、16-bit、单声道 PCM，按 100 ms 分块 base64 后经 `input_audio_buffer.append` 送云端 Realtime 服务；若后续确认云端语音服务支持 opus 输入则可直接透传。
- 会话未启动时设备不发送 `audio_opus`；电视收到非会话期音频帧直接丢弃并回 `STATUS(NO_SESSION)`。

## 五、控制帧（`ctrl`）

> 控制通道条款仍为已定；表中 `OPUS_FRAME` 与 `WAKE` 触发音频上行的说明随 BLE 语音暂不启用，以本文件开头「状态注」为准。**会话触发已改为 ASR 结果驱动**（2026-12-24 第四次拍板），电视不再依赖 `WAKE` 建立会话；`WAKE` 保留为候选控制命令，需要时再启用。

| type | 名称 | 方向 | payload | 说明 |
|---|---|---|---|---|
| `0x01` | WAKE | 设备 → 电视 | 空 | 设备侧本地唤醒词命中，请求建立会话（暂不启用） |
| `0x02` | SESSION_START | 设备 → 电视 | 空 | 电视确认会话已就绪（回 `STATUS(SESSION_READY)`） |
| `0x03` | SESSION_STOP | 双方 | 1 字节原因码 | 结束会话并释放资源 |
| `0x04` | OPUS_FRAME | 设备 → 电视 | Opus 帧 | 仅用于 `audio_opus` 特征（暂不启用） |
| `0x05` | KEY | 设备 → 电视 | 1 字节键码 | 遥控器键码，见第六节 |
| `0x06` | STATUS | 双方 | 1 字节状态码 + 可选信息 | 会话状态回执 |
| `0x07` | ERROR | 双方 | 1 字节错误码 | 协议或会话错误 |

- 电视收到 `WAKE` 后建立云端语音服务 WebSocket 会话，成功后向 `ctrl` 写 `STATUS(SESSION_READY)`；设备收到就绪后才开始发 `OPUS_FRAME`。**状态注（第四次拍板）**：`WAKE`→`OPUS_FRAME` 音频上行时序暂不启用；`WAKE`/`SESSION_START`/`STATUS(SESSION_READY)` 作为控制通道语义保留，实际会话建立改由 ASR 结果驱动。
- 会话结束条件（任一触发）：`SESSION_STOP`、空闲 30–60 s 无语音/无动作、连续错误 ≥2 次。错误重试不超过 2 次，之后写根因换方案（公司准则第二节第 4 条「禁止跑到绿为止」）。

## 六、遥控器键码（`KEY` 的 payload）
与电视端 `KeyEvent` 执行器一一对应，纯遥控器焦点导航，不传屏幕坐标：

| 键码 | 含义 | 对应 Android KeyEvent |
|---|---|---|
| `0x10` | 上 | `KEYCODE_DPAD_UP` |
| `0x11` | 下 | `KEYCODE_DPAD_DOWN` |
| `0x12` | 左 | `KEYCODE_DPAD_LEFT` |
| `0x13` | 右 | `KEYCODE_DPAD_RIGHT` |
| `0x14` | OK / 确认 | `KEYCODE_ENTER` |
| `0x15` | 返回 | `KEYCODE_BACK` |
| `0x16` | 主页 | `KEYCODE_HOME` |
| `0x17` | 音量+ | `KEYCODE_VOLUME_UP` |
| `0x18` | 音量- | `KEYCODE_VOLUME_DOWN` |
| `0x19` | 菜单 | `KEYCODE_MENU` |
| `0x1A` | 设置 | `KEYCODE_SETTINGS` |
| `0x1B` | 麦克风 | 设备自定义键 1330（`GLOBAL_ACTION_MIC`） |
| `0x1C` | 设备自定义键 4293 | 设备自定义键 4293（`GLOBAL_ACTION_KEY_4293`） |
| `0x1D` | 设备自定义键 4388 | 设备自定义键 4388（`GLOBAL_ACTION_KEY_4388`） |
| `0x1E` | 数字 1 | `KEYCODE_1` |
| `0x1F` | 数字 6 | `KEYCODE_6` |
| `0x20` | 数字 9 | `KEYCODE_9` |

`STATUS` 状态码、`ERROR` 错误码与原因码的具体取值在实现阶段按本文件扩展并同步更新（改协议先改本文件）。

## 七、配对与绑定
- BLE 配对用 **Just Works**；配对成功后电视保存设备 MAC（及可用时的 IRK）到本地白名单，后续按白名单自动重连，不接受白名单外设备。
- 绑定信息、令牌存电视系统安全存储或本机私有位置，仓库内只写变量名与 `****`（公司准则第六节），不写真实值。

## 八、两侧测试与提交边界
- 固件侧与电视端各自带本协议的编解码单测（含帧边界、MTU 降级、未知 type、键码映射），一侧测试失败不影响另一侧；联调在真机做，证据写进代码仓 `/home/whole/data/src/skytv/evidence/NNNN_`。**状态注（第四次拍板）**：音频承载相关用例（Opus 帧、MTU 降级、音频上行时序）随该部分暂不启用，本轮只做控制通道用例。
- 一次提交只改一侧的代码（文档与证据除外）；联调所需的两侧改动分两个提交，提交说明互相写明对应提交号（公司准则第九节口径）。
