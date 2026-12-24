# 0004 按键注入改用 AccessibilityService 与百炼凭据在电视上落地

日期：2026-12-24
代码仓：`git@github.com:aadnapp/skytv.git`（本地 `/home/whole/data/src/skytv`）
分支：`feature/tv-m1-core`（独立工作树 `/home/whole/data/src/skytv-wt/tv-m1`）
提交：`a0a89c8` feat(tv): 按键注入改用 AccessibilityService 并补百炼凭据搜索路径、
`e47d47d` docs(tv): 补无障碍落键路线、电视端凭据落法与主流程测试登记说明
Open Company 仓：`7f09f97` feat(cron): 登记 SkyTV 电视端主流程测试并修 watchdog 持锁缺陷
真机：Hisense_TV，Android 12（SDK 31），`192.168.1.8:5555`，普通安装 uid 10073

## 起因

0002 的真机验证已经确认：遥控器按键走反射 `InputManager.injectInputEvent`，入口能拿到，
但 `INJECT_EVENTS` 是**签名级权限**，普通安装下系统 `InputDispatcher` 在分发阶段直接拒绝
（`Asynchronous input event injection permission denied.`）。用户据此拍板：**改用 AccessibilityService**，
暂时通过 adb shell 开启服务。本轮只做实现与初步实测，**深度验证按用户指示留到后面**。

## 先看设备的事实（这一步决定了方案形状）

不能假设「无障碍服务 = 能注入按键」。把设备上的 `/system/framework/framework.jar` 拉下来用
`dexdump` 逐个类核对，结论有两条，都与预期相反：

1. `GestureDescription.StrokeDescription` **没有** `onKeyDown`/`onKeyUp`——公开 SDK 与设备 framework 都没有，
   手势只支持触摸 Path。所以「用无障碍手势发按键」这条路不存在，写了也编译不过。
2. `AccessibilityService` 上**没有任何按键注入方法**。只有 `performGlobalAction`、`dispatchGesture`、
   `getWindows`；`onKeyEvent` 是**入向接收**（系统把键发给服务），不是出向注入。

于是方案不是「把按键换成手势」，而是**把十个契约键映射到无障碍确实有的原语**：

| 契约键 | 策略 | 实现 |
|---|---|---|
| `BACK` / `HOME` | `GLOBAL_ACTION` | `performGlobalAction(GLOBAL_ACTION_BACK/HOME)` |
| `OK` | `NODE_CLICK` | 焦点节点 `ACTION_CLICK`；落空则在焦点位置补一次定点触摸 |
| 上/下/左/右 | `NODE_FOCUS` | 收集可聚焦节点，按主轴距离 + 2×垂直偏移打分，取 `ACTION_FOCUS` |
| 音量 +/− | `STREAM_VOLUME` | `AudioManager.adjustStreamVolume`（不经按键注入） |
| `MENU` | `UNSUPPORTED` | 这台设备的无障碍接口没有等价能力，**如实报不支持**，不假装成功 |

映射表放在 `:core` 的 `core/input/RemoteKeyStrategy`（纯数据，不依赖 Android SDK，可离线单测），
`TouchTap` 同理。`:app` 侧分三个角色：

- `accessibility/SkyTvAccessibilityService`：无障碍服务本体，挂/摘进程内桥；
- `accessibility/AccessibilityBridge`：进程内桥，封装全局动作、节点点击、焦点移动、定点触摸；
- `input/AccessibilityKeyInjector`：按策略表分派的主路实现；
- `input/KeyInjectorRouter`：主路无障碍 → 回落反射，**主路不可用或失败都打日志**（不静默回落）；
- `input/KeySelfTest`：统一自检入口，支持契约键名 + 调试用 `TAP`（屏幕中心点一下）与 `ACTION:<n>`。

## 两个踩过的坑

1. **自检不能走前台 Activity**：走 `PermissionActivity` 会把自家界面顶到前台，
   无障碍服务作用在自己的节点树上，测的不是被测应用。改成服务侧自检
   `am startservice -n com.skytv.tv/.SkyTvService --es selftest <KEY>`，焦点留在被测应用。
2. **`am force-stop` 会连带关掉无障碍服务**：`enabled_accessibility_services` 被清空，
   表现为「刚装好能用、强停后全失效」。重装或强停后要重跑两条 `settings put secure`。

## 电视上怎么配百炼凭据

服务按「环境变量 → 应用私有目录 `<filesDir>/skytv-env` → 外部存储 `/sdcard/skytv/env` →
开发机 `~/.config/skytv/env`」顺序找凭据，日志只记来源不记密钥值。最省事的一种：

```bash
adb push ~/.config/skytv/env /sdcard/skytv/env
```

推送后设备上文件属主 `media_rw`、权限 660。更安全的是 `adb push` 到 `/data/local/tmp` 后
`run-as com.skytv.tv cp … files/skytv-env` 放进应用私有目录。实测日志见 `device-logs.txt` 末尾：
`百炼凭据来源=/sdcard/skytv/env workspace=ws-…`、`百炼配置就绪`。

## 验证结果

命令（在 `/home/whole/data/src/skytv-wt/tv-m1/tv` 执行）：

```bash
./gradlew --no-daemon --console=plain --rerun-tasks :core:test :app:testDebugUnitTest
```

结果：`BUILD SUCCESSFUL`，**67 项单测全绿**（`:core` 65 + `:app` 2），比上一轮多 12 项
（无障碍落键策略表 7 项 + 凭据搜索路径 5 项）。

真机自检（`device-logs.txt` 有完整日志）：

| 键 | 结果 | 日志 |
|---|---|---|
| `HOME` | 生效 | `全局动作 key=HOME action=2 结果=true`；焦点从天气应用回到桌面 |
| `BACK` | 生效 | `全局动作 key=BACK action=1 结果=true` |
| `OK` | 生效 | `焦点节点点击 结果=true` |
| `DOWN` | 生效 | `焦点移动 方向=DOWN 结果=true`；uiautomator 对比焦点 bounds 有变化 |
| 音量 ± | 生效 | `音量调整 key=VOLUME_UP 结果=true`（走 `AudioManager`） |
| `MENU` | 如实报不支持 | `这台设备的无障碍接口没有等价能力` → 回落到反射，反射也因无 `INJECT_EVENTS` 被系统拒绝 |

启动时服务打印的策略状态：`按键注入策略=AccessibilityService 原语落键（回落：反射 InputManager.injectInputEvent）
可用=true 无障碍已连接=true 反射INJECT_EVENTS=false`。

## cron 登记（公司准则第十七节）

主流程测试命令 `cd tv && ./gradlew --no-daemon :core:test :app:testDebugUnitTest` 已登记进
`scripts/cron/daily-main-flow.sh`（Open Company 仓 `7f09f97`）：默认 `WANT` 改为 `weband skytv`，
合并回 `main` 后每天 18:00 与 weband 一同跑，结果追加到代码仓 `evidence/digest.md`。

`tv/` 目录随 `feature/tv-m1-core` 合并回 `main` 才出现在 `main` 工作树上，合并前脚本**安静跳过**
并记一行日志（不误判失败）。已用测试副本模拟合并后场景实跑通过：`skytv: 通过 tv=通过(21s)`。

同一次提交顺带修掉一个既有缺陷：全局超时 watchdog 是后台子 shell，继承了 flock 的 fd 9，
脚本退出后它 fork 出来的 `sleep` 仍持锁，导致**当天 18:00 跑完后 90 分钟内任何补跑都被挡住**
（`skip: previous main-flow still active`）。改法两处：watchdog 不继承 fd 9；EXIT trap 连 watchdog 的子进程一起收。

## 未做项

- 无障碍落键的**深度验证**（用户指示延后）：① 连续按 `DOWN` 时焦点停在同一节点，与 adb 真键轨迹不一致；
  ② 定点触摸手势被系统取消的原因。已立为待办 12。
- 平台签名构建下反射回落路径的实际效果。
- 百炼 `conversation.item.create`（`input_text`）文本事件的真机实测（凭据已就位，下一步可做）。
- `MediaProjection` 令牌未验证。
- BLE 固件侧未实现（另一侧，另一次提交；硬件按用户指示列为低优先级）。
- 分支 `feature/tv-m1-core` 未合并回 `main`、未推送远端（属对外操作，等用户确认）。

## 产物

- `build-and-test.log`：构建与测试日志（`BUILD SUCCESSFUL`，67 项全绿）。
- `core-test-results/`、`app-test-results/`：JUnit XML。
- `device-logs.txt`：真机自检日志（两批）+ 凭据来源与策略状态日志。
