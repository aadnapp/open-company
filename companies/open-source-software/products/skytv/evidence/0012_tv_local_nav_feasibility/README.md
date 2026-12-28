# 0012 · 本地四向树导航替代云端大模型 · 可行性评估

时间：2026-12-28
评估文档：`docs/feasibility-local-nav-2026-12-28.md`
代码提交：无（只做测量与评估，未改产品代码）

## 评估对象
去掉云端大模型，改成「电视端本地语音识别 → 按四向树导航关系执行按键动作」。

## 测量结果

### 1. 设备约束（`device-constraints.txt`）
- CPU：6 核 ARMv8；`ro.product.cpu.abilist=armeabi-v7a,armeabi`（32 位）。
- 内存：`MemTotal` 1.92 GB，`MemAvailable` **163 MB**，`dalvik.vm.heapsize=512m`。
- skytv 进程 `RES` 96 MB / 92% CPU（KWS 在跑）。

### 2. 线程级 CPU 归因（`skytv-thread-cpu.txt`）
```
  TID   %CPU  THREAD
 5112   92.3  skytv-oboe-capt
```
采集回调线程承担 48 kHz/8ch → 16 kHz/12ch FIR 重采样（`core/audio/AudioResampler.kt:65-66`，每帧对 8 通道各 new 一次数组）+ 12→1 下混 + KWS 解码；KWS 推理占比很小，**瓶颈在 Kotlin 音频管线**。

### 3. 节点树与四向关系（`home-node-dump.xml`、`node-fourway-stats.txt`）
- `uiautomator dump` 在电视首页成功：94 节点 / 36 可聚焦 / 33 可点击 / 12 个带文本标签，单包 `com.jamdeo.tv.vod`。
- 「同轴最近可聚焦节点」推断邻居的可解析率：left 28/36 (77%)、right 28/36 (77%)、up 20/36 (55%)、down 22/36 (61%) → **几何四向树有孤岛节点，不能直接当导航真值**，需「几何推断 + 焦点移动实测校正」。
- 带文本的节点多数 `focusable=false`（12 个里仅 1 个自身可聚焦）→ 做「按名称操作邻居」需要「标签 → 可聚焦祖先」映射。
- 方向动作本身不需要树：厂商扩展全局动作 16/17/18/19 可用，实测焦点轨迹与 adb 真键逐项相同。

### 4. 离线 ASR 模型体积（实测仓库文件大小）
| 模型 | int8 体积 | 判定 |
|---|---|---|
| `streaming-zipformer-zh-14M-2023-02-23` | 25.3 MB（enc 21.6 + dec 1.9 + joiner 1.8） | 装得下，首选 |
| `streaming-zipformer-small-ctc-zh-int8-2025-04-01` | 26.3 MB | 装得下，备选 |
| `streaming-zipformer-ctc-multi-zh-hans-int8-2023-12-13` | 71.3 MB | 超预算 |
| `streaming-zipformer-bilingual-zh-en-2023-02-20` | ~198 MB | 超预算（可用内存 163 MB） |

### 5. 锚点稳定性与 OCR 条件（`anchor-stability-stats.txt`）
- 首页 94 节点里 **37 个有 resource-id，全部属于插件框架 `com.ju.juui.Plugin_Plat`**；`content-desc` **0 个**（只有 12 个 `text`）。
- id 天然分两类：**稳定结构位 10 个**（`homepage_layout_home`、`homepage_header_container`、`homepage_tab_viewpager`、`rv_tab_list`、`header_icon`、`normal_title`、`normal_msg`…）与**运营模板位 10 个**（`template_dynamic_single_card_1/2`、`template_multi_first..eighth_card`，首页「年终大促！赠移动端月卡10选1」就挂在这类位上）；其余 17 个是内容相关的半稳定 id。
- 结论：运营位「位置会变」可按 id 前缀隔离——路径只走稳定锚点，运营位不作路径依赖。
- **无 GMS**（`pm list packages` 无 GMS/Play 服务）→ ML Kit OCR 的按需下载不可用；系统无 Tesseract/OCR 库 → 视觉兜底只能自带 ONNX OCR（约 15 MB）+ 1080p 帧（约 6 MB），在 163 MB 可用内存下需重算，且 `MediaProjection` 令牌尚未验证。

### 5. 干扰层实测：登录墙是原生界面，广告未观察到（`login-wall-node-dump.xml`、`shot-login-wall.png`、`shot-content-detail.png`、`shot-home-page.png`）
- 点首页「登录同步账号历史」→ **原生**登录页（54 节点，全属 `com.jamdeo.tv.vod`）：`account_select_list_layout` 内「手机验证码登录」「微信扫码登录」；右侧 `phone_num_edit`/`edit_text` + **自绘数字键盘** `keyboard_grid`/`focus_layout`/`content_text`（1-9、清空、0、删除）；底部「获取验证码」「账号密码登录」。
- 结论：登录墙**可识别**（用结构 id 断言），但**不可自动过**（需手机号+验证码/扫码）→ 交用户；且本机输入是自绘键盘，第 7.4 节的 `ACTION_SET_TEXT` 不适用，应按 `content_text` 节点逐个点数字。
- 内容详情页有「开通影视VIP」按钮 → 付费墙同理交用户。点内容卡 2 s 内直接进详情页，**未观察到开屏广告**（机制仍要留）。
- **意外发现**：我们自己的状态悬浮球浮在页面顶部中间，遮挡了登录页标题与详情页顶部 → 做视觉兜底（截图+OCR）前必须临时隐藏 overlay 或裁掉顶部。

## 结论
技术上可行，但只适合做「确定性指令的本地快通道」，不宜整体替代云端大模型：
1. 离线 ASR 装得下（25–26 MB），但要把音频管线的 CPU/内存开销压下去才腾得出推理余量；
2. 四向树不能纯几何推导（55–77% 可解析），且方向动作本来就不需要树；
3. 固定命令集只覆盖确定性遥控动作，开放意图（「找那个纪录片」）无法覆盖；
4. 运营位变化靠 **resource-id 前缀分级 + 运行时页面模型 + 页面指纹自愈** 隔离；跨应用多步靠 **步骤 DSL + 逐步断言 + 失败降级链**，机制见评估文档第 7 节。

推荐形态是分层：本地 KWS → 本地确定性通道 → 云端语义通道兜底。决定性实验 E1（ASR 上机测 RTF/内存）、E2（音频管线 native 化后的 CPU）、E3（邻接表正确率）见评估文档第 5 节。

## 未做
- 未把 ASR 模型装到电视实测 RTF（E1、E2 未做）；
- 未在多应用上验证邻接表正确率（E3 未做）；
- 未做 OCR 视觉兜底的可行性实测；
- 未改任何产品代码。
