# 0011 · 唤醒词改为「小信」

时间：2026-12-28
代码提交：`/home/whole/data/src/skytv` `main` `20179b9`（前序实现见 `evidence/0010_tv_local_wake_word/`）

## 需求
用户要求「关键词换成小信」：把本地唤醒词从四字「你好小信」改成两字「小信」，其余口径（两段式、尾音静默、45 s 唤醒窗口、fail closed）不变。

## 改动
- `tv/app/src/main/assets/kws/keywords.txt`：ppinyin 行 `n ǐ h ǎo x iǎo x ìn @你好小信` → `x iǎo x ìn @小信`（`x`/`iǎo`/`ìn` 均在模型 `tokens.txt` 内，索引 48/115/105）。
- `tv/app/src/main/kotlin/com/skytv/tv/kws/SherpaOnnxWakeWordDetector.kt`：`DEFAULT_WAKE_WORD` 改为「小信」，类注释同步。
- `tv/core/.../WakeWordGate.kt`、`tv/app/.../SkyTvService.kt`、`tv/README.md`：注释与说明里的唤醒词名称同步。
- 没动模型、阈值（`keywords_score=1.0`、`keywords_threshold=0.25`、`num_trailing_blanks=1`）、尾音静默帧数与唤醒窗口。

## 验证
- **主机离线复核**（`sherpa_onnx` Python + 同一套 int8 模型与新词表）：「小信」合成音频命中 `小信`；旧词「你好小信」音频同样命中（内含「小信」，用户说全称也能唤醒）。
- **真机 `192.168.1.8:5555`**（装新包后服务日志 `Local KWS ready wakeWord=小信`）：
  - `WAKE:/data/local/tmp/wake_xiaoxin_pad.pcm` → `Wake word detected keyword=小信`、`awake=true`；
  - `WAKELIVE:` 同音频 → 命中 → `Audio direct: establishing session` → `Session established (audio direct)`；
  - 45 s 后 `Wake window ended; closing cloud session and returning to wake listening` → `Session closed: wake window ended`，`/proc/net/tcp` 中 uid 10069 无 443 连接，回到本地监听。
- **环境音误触发测量**：12:26:54–12:28:24 共 90 s 无人说话（PCM 峰值 44–69，环境安静），实时闸门 **0 次** 触发、0 次云端建连。
- `core-test-results/` + `app-test-results/`：113 项测试，0 失败 0 错误 0 跳过。

## 已知风险与未做
- **两字词约束更少，嘈杂环境误触发率待实测**：四字词需要更多 token 连续匹配，「小信」只要 4 个拼音 token 命中即可，理论上更容易被电视声/电视台词/人声误触发。本次只在安静房间测了 90 s，未在电视播放人声的环境下测。若误触发变多，可调 `SherpaOnnxWakeWordDetector` 的 `keywordsScore`（当前 1.0）上调，或改回四字词。
- **尾音静默 384 ms 未随新词重标**：「小信」比「你好小信」短，384 ms 静默可能更靠近指令开头，切到指令的风险相对变小，但真人语速差异仍需实测，见 `handoff.md` 待办 14。
- 未做：真人对着电视说「小信」的整段自然闭环（本条只验到合成音频 + 环境音误触发）；推送远端仍待 GitHub 凭据。
