# 0002 电视端真机验证与包结构收敛

日期：2026-12-24
代码仓：`git@github.com:aadnapp/skytv.git`（本地 `/home/whole/data/src/skytv`）
分支：`feature/tv-m1-core`（独立工作树 `/home/whole/data/src/skytv-wt/tv-m1`）
提交：`2a0f0d2` fix(tv): 统一电视端包结构并按真机事实收敛权限与注入边界
真机：Hisense_TV，Android 12（SDK 31），`192.168.1.8:5555`，普通安装 uid 10073

## 做了什么

在真机上跑通「电视本机 ASR 取结果 → 解析 → 会话触发」这条链路的前半段，并把真机暴露的
四类问题（包名不匹配、运行时权限、通知渠道时序、服务构造期 NPE）一次修掉；同时把
按键注入的权限边界从「反射可用」纠正为「反射入口可用、系统分发阶段仍会被拒」。

## 真机实测结论

| 事项 | 结论 | 依据 |
|---|---|---|
| ASR 日志读取 | **可行**，走「所有文件访问」路线 | `监听 /sdcard/speech/logs/20261224.log size=2087779` |
| ASR 解析端到端 | **可行**，文本 / `eof` / `conf` 均正确 | `ASR rec=skytv端到端自检 eof=true conf=0.93` |
| 反射注入入口 | **可拿到**隐藏方法 | `策略=反射 InputManager.injectInputEvent 可用=true` |
| 按键注入实际效果 | **普通安装不可用**，系统分发阶段拒绝 | `INJECT_EVENTS=false` + `Asynchronous input event injection permission denied.` |
| 后台启动清单 receiver | **不可行**，Android 12 禁止 | `Background execution not allowed`，自检改由前台 Activity 触发 |
| BLE 扫描 | 权限齐备即可，白名单为空时按设计跳过 | `未配置 BLE 白名单（系统属性 skytv.ble.whitelist），跳过扫描` |
| 百炼语音链路 | **不可用**，电视上无凭据 | `未取到百炼凭据，语音链路暂不可用` |

### 关键修正：按键注入的「成功」语义

`InputManager.injectInputEvent` 是隐藏接口，反射调用**不抛异常**，方法正常返回，
因此早期实现把「提交成功」当成「注入成功」。真机系统日志证明这是错的：

```
SkyTV/Injector: 注入按键 UP(0x10) x1 已提交 INJECT_EVENTS=false
InputDispatcher: Permission denied: injecting event from pid 1902 uid 10073 to window ... owned by uid 10057
InputDispatcher: Asynchronous input event injection permission denied.
```

`INJECT_EVENTS` 是签名级权限，普通安装拿不到，权限判定发生在 `InputDispatcher` 分发阶段，
不会以异常形式回到应用。已改为：注入器新增 `hasInjectEventsPermission()`，`inject()` 的
返回值语义从「成功」改成「已提交给系统」，日志同时打出权限状态，自检结论不再失真。

**这条路要真正落地，只能走平台签名 / `priv-app`（由系统构建预授予 `INJECT_EVENTS`），
或改走系统侧 Framework 注入接口。** 2026-12-24 用户定的「按键先试反射」到此有了明确边界：
反射路线在普通安装下不可用，但不是死路——系统签名构建里同一份代码即可生效。

### 端到端验证方法（可回滚）

ASR 端到端验证没有依赖「用户对着电视说话」，而是往厂商日志尾部追加一行同格式内容，
观察应用是否解析出来，再按原字节数截断回滚：

1. 记录 `/sdcard/speech/logs/20261224.log` 原大小 `2087779`；
2. 追加一行 `识别结果为：{...,"eof":1,"conf":0.93}`；
3. 应用日志出现 `ASR rec=skytv端到端自检 eof=true conf=0.93`；
4. `truncate -s 2087779` 回滚，回滚后大小仍是 `2087779`（字节级一致），厂商日志不留痕迹。

厂商真实格式（同一台电视当日日志 72 条真实记录）：

```
2026-12-24 15:20:00.000  4663  6133 I AsrLiteManager: 识别结果为：{"recordId":"t","result":{rec:今天天气,"eof":0}}
2026-12-24 15:25:00.000  4663  6133 I AsrLiteManager: 识别结果为：{"result":{"nlu_var":"今天天气","eof":0}}
```

注意厂商 JSON **不严格**（`rec:今天天气` 未加引号），解析器必须开 lenient 模式。

> **后续更正**：本目录的「按原字节数截断回滚」这一步暴露出一个真实缺陷——回滚导致日志变短，
> 监听器把偏移重置为 0，**重放了当天 65 条历史结果（其中 11 条 `eof=1`）**。
> 缺陷、修复与回归验证见 `evidence/0003_tv_asr_log_replay_fix/`。

## 权限事实

```
drwxrwx--- media_rw media_rw /sdcard/speech/logs
-rw-rw---- media_rw media_rw /sdcard/speech/logs/20261224.log
```

文件属主 `media_rw`、权限 660、目录 770，另有 `.log.1` 滚动文件。可行路线两条：

- **所有文件访问**（`MANAGE_EXTERNAL_STORAGE`）：应用侧可自己判定与引导，本次实测有效；
- 进程加入 `media_rw` 组（系统构建侧配置）。

运行时权限：`BLUETOOTH_SCAN` / `BLUETOOTH_CONNECT` 需动态申请（缺权限直接抛
`SecurityException: Need android.permission.BLUETOOTH_SCAN ... registerScanner`）；
`INJECT_EVENTS` 是签名级，普通安装拿不到。

## 构建与测试

命令（在 `tv/` 目录执行）：

```bash
./gradlew --console=plain --rerun-tasks :core:test :app:testDebugUnitTest :app:assembleDebug
```

结果：`BUILD SUCCESSFUL`，**45 项单测全绿**（`:core` 43 项 + `:app` 2 项），debug APK 构建成功。
比 0001 增加 6 项（`AsrLogFileTest` 4 项 + `AsrLogParserTest` 补 2 项）。

原始产物：`build-and-test.log`、`core-test-results/`、`app-test-results/`（JUnit XML）、
`device-logs.txt`（本目录，真机日志摘录）。目录体积 60 KB 以内，无大文件。

## 本轮修掉的真机问题

| 问题 | 根因 | 修法 |
|---|---|---|
| 首装 `ClassNotFoundException: com.skytv.tv.SkyTvApplication` | 清单用相对名 `.SkyTvApplication`，类实际在 `com.skytv.tv.app` 包 | 电视端包结构统一收到 `com.skytv.tv`，清单相对名与类包一致 |
| `SecurityException: Need android.permission.BLUETOOTH_SCAN` | 缺运行时权限直接开扫 | 扫描前查权限、异常不外抛，白名单为空跳过扫描 |
| `invalid channel for service notification` | `startForeground` 早于建渠道 | 建渠道挪到 `startForeground` 之前 |
| 服务启动即崩 `NullPointerException ... getApplicationContext()` | Service 由 `AppComponentFactory` 反射实例化，此时还没 `attachBaseContext` | `injector` 改惰性构造 |
| 自检无法触发 | Android 12 禁止后台启动清单 receiver | 自检入口改到前台 `PermissionActivity`，debug receiver 保留但注明限制 |

## 未做项

- 百炼 `conversation.item.create` 文本事件的真实字段未在真机实测（电视上无凭据）；
- `MediaProjection` 令牌未验证（普通安装需用户授权，系统构建由平台授予）；
- 平台签名构建下的按键注入效果未验证（需系统构建环境）；
- BLE 固件侧未开工（另一侧，另一次提交）；
- 分支尚未合并回 `main`、未推送（对外操作需用户确认）；
- `demos/speechprobe/` 源码与参考日志本轮已入库，构建产物仍排除在外。
