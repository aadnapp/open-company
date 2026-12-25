# 0008 会话故障后自动恢复（不再卡在 FAILED 只能杀进程）

日期：2026-12-25
代码仓：`git@github.com:aadnapp/skytv.git`（本地 `/home/whole/data/src/skytv`）
分支：`feature/tv-m1-core`（独立工作树 `/home/whole/data/src/skytv-wt/tv-m1`）
提交：`0548b33` fix(tv): 会话故障后可自动恢复，不再卡在 FAILED 只能杀进程
真机：Hisense_TV，Android 12（SDK 31），`192.168.1.8:5555`，普通安装

## 故障现象（用户报告）

用户报告：「1308 的进程，在执行过程中遇到故障，没法恢复继续响应命令」，并说明 1308 是自己手动杀掉的。

查 `dumpsys activity exit-info com.skytv.tv` 确认 1308 的退出是 `reason=2 (SIGNALED) status=15`
（SIGTERM，即手动 kill），**不是崩溃**；真正的问题在被杀之前：会话已经卡死。

卡死期的真机日志（1308，2026-12-25 18:41:30，每 32 ms 一条、连续刷屏）：

```
I SkyTV/Session: 会话处于 FAILED，需人工 reset 后再试；已忽略音频帧
I SkyTV/Session: 会话处于 FAILED，需人工 reset 后再试；已忽略音频帧
I SkyTV/Session: 会话处于 FAILED，需人工 reset 后再试；已忽略音频帧
（…… 持续刷屏，与「PCM采集」日志交错）
```

即：**会话进 FAILED 后，麦克风采集照常跑、音频帧照常到达，但每一帧都被丢弃，
产品再也不响应任何语音命令**，唯一出路是杀进程重启。

## 根因

`:core` 的 `RealtimeSession` 把 `FAILED` 做成了**没有出口的终态**：

1. `onFailure()` 里 `failureCount > MAX_FAILURES`（上限 2，即第 3 次失败）→ `state = FAILED`；
2. `onAudio()` 的 `FAILED` 分支只做一件事：`onLog("会话处于 FAILED，需人工 reset 后再试")` 然后
   `return false` —— 音频帧被丢弃，**不会重连**；
3. `reset()` 虽然实现了，但**全仓没有任何调用方**（只有单测调），产品侧没有 UI、
   没有定时器、没有自检命令能触发它；
4. 附带问题：FAILED 分支**每帧都打一条日志**（32 ms 一条），把 logcat 淹了；
5. 再附带：`onClosed()`（迟到的连接关闭回调）会把状态无条件改回 `IDLE`，
   覆盖 FAILED 语义。

两种根因都会收敛到同一条 `onFailure` 路径：服务端 `error` 事件（如
`response_idle_timeout`：服务端 300 s 无响应即关闭会话）、以及连接本身失败。

## 修法

`:core` `RealtimeSession`：

- **FAILED 改为「冷却 + 自动重建」**：进入 FAILED 记录时间戳；冷却期（默认 10 s）内丢弃音频帧，
  但**日志只记一条**；冷却期满后由下一帧音频或 `onTick()` 自动重建会话。
  → 故障后**不需要杀进程**，产品自行恢复响应。
- `onTick()` 参与恢复：冷却期满即 `reset()` 回 IDLE，悬浮球状态自动从「故障」回「待机」。
- 迟到的 `onClosed()` 不再覆盖故障态。
- **保留连续失败上限**（`MAX_FAILURES`）：持续故障（如凭据失效）时每 10 s 才试一次，
  既不刷屏也不打爆服务端；一次成功即恢复。
- `reset()` 补 `emitStatus()`，人工 reset 后悬浮球状态同步更新。

`:app`：新增人工恢复入口 —— 自检命令 `RESET`：

```bash
adb shell am startservice -n com.skytv.tv/.SkyTvService --es selftest RESET
```

## 真机验证

故障注入方式：`iptables -I OUTPUT -p tcp --dport 443 -j REJECT` 阻断出站 443
（adb 走 5555，不受影响）。**顺序很关键**：必须先阻断再让服务建连——
已建立的 TCP 连接不受新加的 iptables 规则影响（第一次验证就踩了这个坑，
阻断后服务照旧连着，phase1 日志为空）。

### 故障期（`phase1-failure.log`）

```
音频直驱：建立会话
连接失败（第 1 次）: Failed to connect to ws-fmvrgouu1vnl65hi.cn-beijing.maas.aliyuncs.com/47.94.20.201:443
音频直驱：建立会话
连接失败（第 2 次）: Failed to connect to …
音频直驱：建立会话
连续失败 3 次（上限 2），进入故障态，10000 ms 后自动重试: Failed to connect to …
会话处于 FAILED，9995 ms 后自动重试；已忽略音频帧
```

「已忽略音频帧」在 10 秒内**只出现 1 次**（修复前是每 32 ms 一条）。

### 恢复期（`phase2-recovery.log`）

```
故障冷却结束（10000 ms），自动重建会话
音频直驱：建立会话
会话已建立（音频直驱）
```

**进程号未变**（故障期 pid=5829，恢复后仍是 5829）——确认是原地自愈，不是重启。

### 恢复后整条链路仍可用（`phase3-loop.log`）

```
注入音频 138 片（每片 1024 字节）
检测到语音开始，打断未完成动作
检测到语音结束
识别到用户语音: 请按一下遥控器的下方向键。
厂商全局动作 key=DOWN action=17 结果=true
本轮回复结束
模型回复文本: 下方向键已按下。
```

焦点随之移动（`focus.txt`）：`[66,171][966,531]` → `[96,375][492,534]`。

### 验证脚本

`scripts/tv_fail_recovery.sh`（本机 `/tmp/tv_fail_recovery.sh`）六步：阻断 443 → 重启服务
（首帧建连即失败）→ 等进 FAILED → 解除阻断（**不重启进程**）→ 等冷却自动恢复 →
注入语音复验闭环。脚本用 `trap` 兜底删除 iptables 规则，避免把设备网络留在阻断状态。

## 单测

`RealtimeSessionTest` 由 9 条增到 12 条，新增：

| 用例 | 断言 |
|---|---|
| `故障冷却期内丢弃音频帧且只记一条日志` | 5 帧全被丢弃；「已忽略音频帧」日志只 1 条；不重连 |
| `冷却期满后自动重建会话` | 推进时钟越过冷却期 → 自动建连（`connectCount` 2）、状态 ACTIVE、失败计数清零 |
| `tick 在冷却期满后自动恢复会话` | 冷却期内 `onTick` 保持 FAILED；期满后 `onTick` 回 IDLE |

主机端单测 **106 项全绿**（`:core` 104 + `:app` 2），XML 见 `core-test-results/`、
`app-test-results/`，构建日志见 `build-and-test.log`。

## 证据清单

| 文件 | 内容 |
|---|---|
| `phase1-failure.log` | 故障期：连续 3 次连接失败 → 进故障态 → 忽略音频帧日志只 1 条 |
| `phase2-recovery.log` | 恢复期：冷却结束自动重建会话并建立成功 |
| `phase3-loop.log` | 恢复后注入语音：识别 → 工具调用 → 按键注入 → 模型回复 |
| `focus.txt` | 恢复后闭环前后的焦点 bounds |
| `overlay-after-recovery.png` | 恢复后电视画面（含顶部状态悬浮球） |
| `window-info.txt` | 悬浮窗属性 |
| `build-and-test.log` | 构建与测试日志 |
| `core-test-results/`、`app-test-results/` | 106 项单测 XML |

## 未决

- 冷却时长 10 s 是折中值（既要避免反复重连打服务端，又要让用户等得起），未做参数化配置。
- 服务端 `response_idle_timeout`（300 s 无响应即关闭）与我们 45 s 的空闲窗口不一致，
  长会话被服务端提前关闭的根因未深查；本次修复保证这种关闭不再让产品失去响应。
- 真人拾音路径仍未复核（闭环用注入音频验证）。
