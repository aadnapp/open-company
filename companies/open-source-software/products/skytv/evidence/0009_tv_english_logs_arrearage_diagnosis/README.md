# 0009 · 日志英文化 + 百炼欠费错误帧识别

时间：2026-12-28
代码提交：`/home/whole/data/src/skytv` `main` `c36ebff`

## 现象
用户报「现在为什么一直在会话中和故障，来回切换」「日志乱码，改用英文」。
真机 logcat 中文被终端显示成 `????`，且会话每约 2 秒 `EOFException`、连续 3 次进 FAILED 冷却 10 s，循环往复。

## 根因
主机 WebSocket 复现拿到百炼原始错误帧：
`{"code":"Arrearage","message":"Access denied, please make sure your account is in good standing.","request_id":"..."}`
随后约 2 s 服务端 `CLOSE 1006`。应用 `RealtimeEventParser.parse()` 只认带 `type` 的事件，把无 `type` 的错误帧静默丢弃，日志里只剩 `EOFException`。
另外 FAILED 态下迟到连接的 `onFailure` 会继续累加 `failureCount` 并重置 `failedAt`，推迟冷却恢复。

## 改动
- `RealtimeEventParser`：新增 `errorDetail`；无 `type` 但有 `code`+`message` 的帧按 `Types.ERROR` 识别。
- `RealtimeSession`：ERROR 分支上报 `errorDetail`；FAILED 态忽略迟到 `onFailure`，不推迟冷却。
- Kotlin / Oboe native 运行日志统一改为英文 ASCII；保留中文悬浮球 UI 与权限引导页文案。
- 新增 2 条单测，共 108 项全绿。

## 验证
`logcat-english-arrearage.log`：真机 `192.168.1.8:5555`，进程 6194，日志中文字符数 0；明确显示
`Connection failed (attempt 1): Arrearage: Access denied, please make sure your account is in good standing.`，
3 次后进 FAILED，10 s 后 `Failure cooldown ended (10000 ms); rebuilding session`，无迟到失败刷屏。

`core-test-results/`（18 XML）+ `app-test-results/`（1 XML）：108 项测试，0 失败 0 错误 0 跳过。

## 未决
百炼账户欠费/状态异常需用户充值或恢复，否则会话仍按 10 s 周期重建并失败；GitHub 远端推送仍需凭据。
