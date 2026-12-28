# 0010 · 本地唤醒词「你好小信」（命中后才请求云端）

时间：2026-12-28
代码提交：`/home/whole/data/src/skytv` `main` `090e60b` + `7c49b22` + `359ab18`

## 需求与约束
用户要求「添加本地唤醒词限制，识别到特定关键词触发请求云端」，并选定 sherpa-onnx 离线模型 + 唤醒词「你好小信」两段式（唤醒后再说指令）。电视本机 ASR 日志 `/sdcard/speech/logs/YYYYMMDD.log` 已确认不是常开监听（最后写入停在 09:50），不能做唤醒检测。

## 实现
- `:core`：`WakeWordGate` 纯 JVM 状态机（唤醒前消费全部 PCM、命中后静默 384 ms 尾音再上行、云端关闭/故障后退回监听、45 s 唤醒窗口超时收口）+ 5 条单测。
- `:app`：`kws/SherpaOnnxWakeWordDetector` 接 sherpa-onnx `v1.13.8`（JitPack，含 `armeabi-v7a`）；模型 `sherpa-onnx-kws-zipformer-wenetspeech-3.3M-2024-01-01` int8（Apache-2.0，单文件最大 4.6 MB），放在 `assets/kws/`，`keywords.txt` 为 `n ǐ h ǎo x iǎo x ìn @你好小信`。
- `SkyTvService` 接线，新增 `WAKE:<path>`（独立检测器）与 `WAKELIVE:<path>`（在线闸门）自检入口；模型加载失败 fail closed。
- 踩坑：① `OnlineStream.acceptWaveform(samples, sampleRate)` 第二参是采样率，误传帧长 512 导致 native 层把 512 Hz 重采样到 16000 Hz；② `isReady` 表示「还有缓冲块可解码」，须 `while` 排空后再 `getResult`；③ 根 `.gitignore` 的 `*.onnx` 曾排除模型文件，已加白名单例外；④ 持续上行环境音会刷新云端 45 s 空闲计时，故本地补 45 s 唤醒窗口强制收口。
- 主机 Python `sherpa_onnx` 用相同模型与关键词离线复现命中「你好小信」，确认模型与词表无误。

## 验证
- `logcat-wake-word.log`：真机 `192.168.1.8:5555` 待唤醒 12 s 内零 `Session established`；`WAKE:/data/local/tmp/wake_hello_pad.pcm` 输出 `Wake word detected keyword=你好小信`、`awake=true`；`WAKELIVE` 输出命中后 `Audio direct: establishing session` → `Session established (audio direct)`，随后 45 s 窗口到期 `Wake window ended; closing cloud session and returning to wake listening` / `Session closed: wake window ended`。
- `core-test-results/` + `app-test-results/`：113 项测试，0 失败 0 错误 0 跳过。
