# 0006 厂商扩展的无障碍全局动作（方向键与遥控器按键等价）

日期：2026-12-25
代码仓：`git@github.com:aadnapp/skytv.git`（本地 `/home/whole/data/src/skytv`）
分支：`feature/tv-m1-core`（独立工作树 `/home/whole/data/src/skytv-wt/tv-m1`）
提交：`ffab0df` feat(tv): 方向键与确认改走厂商扩展的无障碍全局动作
真机：Hisense_TV，Android 12（SDK 31），`192.168.1.8:5555`，普通安装

## 起因

用户指出：「通过无障碍 performSystemAction 执行 DOWN，和遥控器 DOWN 是一样的」，并要求确认
「电视这个版本支持 touch」。这两条都推翻了上一轮（`evidence/0005`）写进产品文档的结论：

- 上一轮结论是「这台电视的 `AccessibilityService` 只有返回/主页等标准全局动作，方向键与菜单
  没有等价能力，菜单键只能如实报不支持」。**这是错的**：那轮只查了标准 AOSP 的常量表，
  没查这台设备自己的 framework。
- 上一轮结论是「定点触摸手势被系统取消」。原因也查错了：不是系统不支持 touch，而是我们
  构造的 `Path` 只有 `moveTo`、没有任何线段，被 `InputDispatcher` 丢弃。

## 厂商扩展的全局动作（framework 实证）

从真机 `/system/framework/framework.jar` 用 `dexdump`（build-tools 35.0.0）读
`android.accessibilityservice.AccessibilityService` 的静态字段，完整清单见
`framework-global-actions.txt`。标准 AOSP 只有 1–15 号；**16 号之后是这台电视的厂商扩展**：

| 常量 | 值 | 用途 |
|---|---|---|
| `GLOBAL_ACTION_DPAD_UP` | 16 | 方向键上 |
| `GLOBAL_ACTION_DPAD_DOWN` | 17 | 方向键下 |
| `GLOBAL_ACTION_DPAD_LEFT` | 18 | 方向键左 |
| `GLOBAL_ACTION_DPAD_RIGHT` | 19 | 方向键右 |
| `GLOBAL_ACTION_DPAD_CENTER` | 20 | 确认键（OK） |
| `GLOBAL_ACTION_MENU` | 21 | 菜单键 |
| `GLOBAL_ACTION_MEDIA_PLAY_PAUSE` | 22 | 播放/暂停 |
| `GLOBAL_ACTION_VOLUME_UP` | 25 | 音量加 |
| `GLOBAL_ACTION_VOLUME_DOWN` | 26 | 音量减 |

这些常量在 android-34 SDK 里**不存在**（SDK 只到 15 号），代码里只能写数值，因此集中放在
`:core` 的 `VendorGlobalActions`，并用主机端单测把数值钉死。

## 实现

- `:core` 新增 `VendorGlobalActions`：常量 + `of(RemoteKey)` 映射（纯 JVM，可离线单测）。
- `:app` `AccessibilityKeyInjector.injectOnce` 改为**厂商全局动作优先**：
  方向键、确认、菜单、音量先走 `performGlobalAction(厂商动作号)`；动作不被系统接受时，
  回落到原有的标准原语（节点树 `ACTION_FOCUS`、焦点节点 `ACTION_CLICK`、`AudioManager` 音量）。
- `RemoteKeyStrategyTable` 语义收紧为**兜底**表（原先被当成唯一落法）。
- `KeyInjectorRouter`：反射回落没有 `INJECT_EVENTS` 权限时**如实报失败**，
  不再把「已提交」误报成「生效」（之前自检会把 `MENU` 显示成 `结果=true`）。
- `KeySelfTest` 的 `TAP` 支持坐标参数（`TAP:x,y`），便于与真触摸在同一坐标上对照。

## 同时修掉的三处真机缺陷

1. **方向键候选混入拒绝聚焦的容器节点**：电视界面的 `RelativeLayout` 容器既声明
   `ACTION_FOCUS` 又包含可聚焦子项，但 `performAction(ACTION_FOCUS)` 返回 false，
   表现为「连续按 DOWN 焦点停在同一节点」。改为按 `actionList` 再过滤一层，
   并剔除包住其它候选的容器节点。
2. **单个候选拒绝聚焦后没有重试**：改为按主轴距离依次尝试前 8 个候选。
3. **触摸手势被系统丢弃**：`Path` 只有 `moveTo`、零长度，`InputDispatcher` 报
   `no touched foreground window` 后丢弃；补一段极短线段（`lineTo(x + 0.1f, y)`）后正常派发。

## 验证结果（`device-verify.log`）

### 1. 十个契约键全部落地

```text
全局动作 key=HOME action=2 结果=true        自检结束 key=HOME 结果=true
全局动作 key=BACK action=1 结果=true        自检结束 key=BACK 结果=true
厂商全局动作 key=OK action=20 结果=true      自检结束 key=OK 结果=true
厂商全局动作 key=UP action=16 结果=true      自检结束 key=UP 结果=true
厂商全局动作 key=DOWN action=17 结果=true    自检结束 key=DOWN 结果=true
厂商全局动作 key=LEFT action=18 结果=true    自检结束 key=LEFT 结果=true
厂商全局动作 key=RIGHT action=19 结果=true   自检结束 key=RIGHT 结果=true
厂商全局动作 key=VOLUME_UP action=25 结果=true   自检结束 key=VOLUME_UP 结果=true
厂商全局动作 key=VOLUME_DOWN action=26 结果=true 自检结束 key=VOLUME_DOWN 结果=true
厂商全局动作 key=MENU action=21 结果=true    自检结束 key=MENU 结果=true
```

**菜单键从「不支持」变为可用**；不存在的动作号 `ACTION:99` 返回 `结果=false`，
证明回落逻辑有效。

### 2. 方向键轨迹与真键逐项相同（待办 12 的核心结论）

起点都是顶栏焦点，连续三次 DOWN 后的焦点 bounds 完全一致：

| 步 | 无障碍厂商动作 | 真键 `input keyevent 20` |
|---|---|---|
| 起点 | `[854,48][1008,178]` | `[854,48][1008,178]` |
| #1 | `[504,68][632,134]` | `[504,68][632,134]` |
| #2 | `[66,171][966,531]` | `[66,171][966,531]` |
| #3 | `[96,375][492,534]` | `[96,375][492,534]` |

这解决了上一轮记录的差异（「连续按 DOWN 焦点停在同一节点」）：原因是厂商全局动作走的是
系统焦点移动，与遥控器按键同一条路；自己算节点永远只能近似。

### 3. 触摸：电视支持 touch，无障碍手势与真触摸等价

电视的 touch 能力（`device-verify.log` 第 5 节）：

```text
feature:android.hardware.touchscreen
feature:android.hardware.touchscreen.multitouch
feature:android.hardware.touchscreen.multitouch.distinct
Touch Input Mapper (mode - DIRECT) / GestureMode: MULTI_TOUCH / DeviceType: TOUCH_SCREEN
```

同一坐标 `(368, 475)` 上对照：

```text
无障碍 TAP(368,475) 后窗口 = Window{... com.jamdeo.tv.vod.loader.a.ActivityN1NRNTSLS2}
真触摸 tap(368,475) 后窗口 = Window{... com.jamdeo.tv.vod.loader.a.ActivityN1NRNTSLS2}
InputDispatcher 丢弃手势条数 = 0
```

两者打开**同一个页面**，且不再有 `Dropping event`（截图 `tap-opens-detail-page.png`）。

### 4. 构建与单测

```bash
cd /home/whole/data/src/skytv-wt/tv-m1/tv
./gradlew --no-daemon :core:test :app:testDebugUnitTest :app:assembleDebug
```

`BUILD SUCCESSFUL`，**94 项单测全绿**（`:core` 92 + `:app` 2），比 0005 多 6 项
（`VendorGlobalActionsTest`）。

## 未做项

- 真机说话触发 `speech_started` → 工具调用 → 遥控器动作 → 焦点变化的完整语音闭环仍未验证
  （会话已建立、音频持续上行无报错，待办 7）。
- `MediaProjection` 令牌未验证。
- 平台签名构建下的按键注入效果。
- 分支 `feature/tv-m1-core` 未合并回 `main`、未推送远端（属对外操作，等用户确认）。

## 产物

- `framework-global-actions.txt`：真机 framework 里 `AccessibilityService` 的全局动作常量全表
  （含厂商扩展标注）。
- `device-verify.log`：十个契约键自检、动作号 99 回落、方向键轨迹对照、触摸对照、touch 能力。
- `build-and-test.log`：构建与 94 项单测日志。
- `core-test-results/`、`app-test-results/`：JUnit XML。
- `tap-opens-detail-page.png`：无障碍触摸手势打开的影片详情页。
- `launcher-focus.png`：桌面焦点位置参考。
