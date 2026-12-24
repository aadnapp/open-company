# 0001 电视端工程与主机端单测基线

日期：2026-12-24
代码仓：`git@github.com:aadnapp/skytv.git`（本地 `/home/whole/data/src/skytv`）
分支：`feature/tv-m1-core`（独立工作树 `/home/whole/data/src/skytv-wt/tv-m1`）
提交：`c2db11a` feat(tv): 电视端 Kotlin 工程与主机端单测基线

## 做了什么
建立电视端 Kotlin 工程 `tv/`，分两个模块：

- `:core` 纯 JVM（无 Android 依赖，可主机端离线单测）：BLE 帧编解码、遥控器键码映射、
  电视本机 ASR 日志解析、百炼 Realtime 事件编解码、ASR 结果驱动的会话状态机、WebSocket 客户端；
- `:app` Android 12 系统应用：常驻前台服务、ASR 日志监听、`MediaProjection` 屏幕采集、
  遥控器按键注入、BLE GATT 客户端（控制通道）、会话编排。

## 为什么这样做
按 2026-12-24 第四次拍板：语音入口取电视本机 ASR 文本、BLE 不传语音、触发方式为
ASR 结果驱动 + 短会话窗口。把协议与状态机放进不依赖 Android 的 `:core`，才能在主机上
跑可重复的主流程单测（第 17 条），也让电视端与 BLE 固件侧保持两侧隔离（第 9 条）。

## 验证结果
命令（在 `tv/` 目录执行）：

```bash
./gradlew --console=plain --rerun-tasks :core:test :app:testDebugUnitTest :app:assembleDebug
```

结果：`BUILD SUCCESSFUL`，39 项单测全绿（`:core` 37 项 + `:app` 2 项），debug APK 构建成功。

| 测试类 | 用例数 | 覆盖点 |
|---|---|---|
| `AsrLogParserTest` | 7 | 实测日志格式解析、`rec`/`nlu_rec`/`var` 优先级、`eof`/`conf`、非法 JSON |
| `BleFrameCodecTest` | 8 | 帧排列、往返、载荷上限、MTU 降级 20 字节、截断帧、未知 type |
| `RemoteKeyTest` | 4 | 契约第六节键码 0x10–0x19、反查与载荷取键、Android 常量名 |
| `RealtimeEventsTest` | 7 | `session.update`、`conversation.item.create`（`input_text`）、`input_image_buffer.append`、`function_call_output`、工具集只含遥控器动作 |
| `RealtimeSessionTest` | 8 | ASR 触发建会话、连接前排队、窗口内复用、新输入打断、空闲超时关闭、function call 往返、失败上限 2 次后 FAILED、reset |
| `BailianRealtimeClientTest` | 3 | MockWebServer 验证握手带 `Authorization`、凭据文件解析、端点为业务空间专属域名 |
| `AndroidKeyCodesTest` | 2 | 键名到 `KeyEvent` 常量映射一致、码值互不相同 |

原始产物：`build-and-test.log`（构建与测试日志）、`core-test-results/`、`app-test-results/`（JUnit XML）。

## 未做项
- 未上真机：ASR 日志权限、`MediaProjection` 令牌、系统签名下的 `InputManager.injectInputEvent`
  （当前用反射兜底）都未验证；
- 百炼 `conversation.item.create` 文本事件的真实字段未在真机实测（只测过 `101` + `session.created`），
  实施第一步要先验证；
- BLE 固件侧未开工（另一侧，另一次提交）；
- `demos/speechprobe/` 原型仍在仓库外未跟踪，未随本次提交入库；
- 分支尚未合并回 `main`、未推送（对外操作需用户确认）。
