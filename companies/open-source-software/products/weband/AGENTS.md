# Weband 产品约定（AGENTS.md）

## 一、产品定位
「参考设备」指 Weband 所对标的那款 SF32LB52 录音配饰。它的产品名只出现在本机只读资料目录（`/home/whole/data/reawork/refdevice*` 是指向它们的中性别名），不写进任何会推送到远端的文件、路径或提交说明。

`Weband` 是对标参考设备的自有硬件产品，运行在 SiFli SF32LB52X（Cortex-M、RT-Thread）上。**硬件对标参考设备 V1（圆屏）**（2026-11-10 用户决定），不对标 V2（方屏）。**Weband 不要屏幕**（2026-11-13 用户决定）：V1 的圆屏及其驱动、显示相关功能都不做。

参考设备有两版硬件，外设不同，固件也是分开的。V2 的原理图在立创开源 `oshwhub.com/team_dklrqqse/project_jvrtvxij`（2026-11-24 用户提供；查 V2 的引脚、蜂鸣器等外围电路时以它为准，处理方式同 V1：只读不入库，只记录型号与引脚结论，使用前先看页面的授权声明）。V1 的器件型号来自其开源硬件页（立创开源 `oshwhub.com/eda_kqtkoxdx/project_bpeoomns`，CERN-OHL-W-2.0，页面注明"未经作者授权，禁止转载"，2026-11-13 阅读；只记录型号，不搬运设计文件）：

| | V1 圆屏（对标） | V2 方屏（不对标） |
|---|---|---|
| 板级名（中性写法，真名只在本机资料里） | `sf32lb52-refboard-v1` | `sf32lb52-refboard-v2` |
| 参考固件 | `1.15.35-v1-round-serial` | `2.15.12-v2-square-serial` |
| 麦克风 | 模拟 MEMS 麦（LMA2718T421-OA5-2），`MIC_BIAS` 供电、`MIC_ADC` 输入，走片内 audcodec/audprc | PDM 数字麦（pdm1） |
| 主控 | **SF32LB525UC6**（锂电版，带片内充电；开源页给出，此前只是推断） | 未核实 |
| 录音存储 | **MKDV1GCL-ABF，1 Gb（128 MB）SD NAND**，走 SD 接口（`SD_DATA0`/`SD_DATA3`/`SD_CLK`/`SD_CMD`，独立电源 `VDD33_SDCARD`）。固件里的 "TF card"、`sd_gate` 指的就是它。SD NAND 自带控制器（磨损均衡、坏块管理） | 未核实 |
| 程序存储 | PY25Q128HA-WXH-IR SPI NOR，16 MB | 未核实 |
| 显示（Weband 不做） | LPM012M134B 圆形反射屏，24P 0.5 mm FFC，TPS61099 升压供 `VDD2_LCD`；固件驱动名 `jdi387a` | JD7601 墨水屏（SPI） |
| 充电与电池 | 片内 PMU 充电（固件引用 `bf0_hal_pmu.c`，有 CC/预充/目标电压/OVP/出厂校准日志），电池 502525 | LGS4056（GPIO） |
| USB-C 与调试 | USB-C 只供电，DP/DM 引出串口（不能直连电脑）；另有 3-pin 调试口；固件支持 BLE OTA | 未核实 |
| IMU | 板上有 LSM6DS3TR-C（I2C 0x6A，`IMU_INT`），但 **1.15.35 固件不访问它**：反汇编确认 I2C1 驱动虽注册，却没有任何应用代码打开总线或以 0x6A 读写（`refdevice-v1/analysis/imu_findings.txt`）。开源页说它"提供设备状态和运动信息"，固件里没有这回事 | 无证据 |

两版共有的功能面：BLE 配对 / 鉴权 / 解绑 / OTA 窗口控制、录音（WebRTC VAD + Opus）、壁纸传输、电源键（单击 / 双击重置配对 / 长按）与充电管理。Weband 没有屏幕，所以壁纸显示不做；`MBWP` 壁纸帧在线协议上**照收丢弃**（2026-11-17 用户决定），不回"不支持"；固件只做会话与访问控制，不存不显示。V1 的录音同步方式（开源页）：每 1 小时把新增音频增量传给手机，边录边传；已回传的循环保存。BLE 协议与录音后端的逆向分析（`/home/whole/data/reawork/refdevice-files/固件反汇编分析.md` 等）是基于 V2 固件做的，用到 V1 时要用 V1 固件字符串复核。

阶段划分（2026-11-18 用户定，见 `goal.md`）：**阶段 1** 只做固件，与原版 App 互通；**阶段 2** 复现手机端 App，与 Weband 固件配合，补上原版 App 不支持的部分（如按键确认配对）。阶段 2 的代码放在 Weband 仓库顶层 `mobile/`（2026-11-30 用户定，不另建仓库），与固件代码完全隔离、不得交叉引用（公司准则第九节）；技术栈定为 Kotlin Multiplatform，先做 Android，iOS 之后再加（2026-11-30 用户定；做 iOS 需要 Mac、Xcode 和 iPhone）；范围待定，目前先做原版 App 1.3.1 → 1.4.0 → 1.5.0 的差异分析。手机端 App 同样按第四节红线净室实现，App 对外显示名为 bandwo（全小写，2026-11-30 用户定，包名 `com.bandwo`；BLE 广播名仍为 Weband，固件与硬件产品对外名仍只用 Weband）。

**手机端协议兼容原版**（已确认）：固件与原版 App 之间的线协议保持兼容，即 `MBWP` 二进制壁纸帧、JSON 控制命令（`pair_begin` / `pair_commit` / `auth` / `unpair` / `arm_ota` 等）及其已有证据的状态串。兼容只指线协议；不分发原版 App，也不使用其名称与图标。逆向资料没有给出的字段名与状态串，按 `design.md` 的做法自行定义并标 `TODO(weband)`，登记为"自有定义"，联调时若与原版 App 不符再回头修正。

中文回复用户，如果翻译不准确可以保留英文

## 二、硬件与资料

- **现有开发板**：SF32LB52-DevKit-Nano，已通过 USB Type-C 接入本机，枚举为 CH340 串口 `/dev/ttyUSB0`（`1a86:7523`，稳定别名 `/dev/serial/by-id/usb-1a86_USB_Serial-if00-port0`），当前用户在 `dialout` 组，串口下载通路已用 `sftool` 只读验证通过。
- **V1 台架板串口**（2026-12-02 核对）：V1 板现在用另一个适配器，枚举为 `/dev/ttyACM0`（`1a86:55d3`），稳定别名 `/dev/serial/by-id/usb-1a86_USB_Single_Serial_5CE4144358-if00`。V1 实测、采样脚本用这个别名；本机两块 V1 共用这个转接板：**白色外壳 `Weband-44C7`**（电源键不好用；2026-12-14 起经 `/weband/adv.name` 改名 `Weband-44BS`）、**粉色外壳 `Weband-44D1`**（2026-12-14 用户告知），当前接的是哪块以扫到的广播名为准；上面 Nano 的别名只对 Nano 有效，别名不存在时先 `ls /dev/serial/by-id/` 确认。
- **板型已确认**：`sf32lb52-nano_n16r16`（芯片 SF32LB52JUD6，16 MB NOR + 16 MB PSRAM），依据是用户购买信息。`sftool` 的地址探测不能区分容量，没有用它作判据；若上板行为与 16 MB PSRAM 不符，再以芯片丝印复核。
- **串口控制台**：`uart1`，波特率 **1000000**（构建配置 `CONFIG_RT_SERIAL_DEFAULT_BAUDRATE`），连接命令 `python3 -m serial.tools.miniterm --rts 0 --dtr 0 --eol CR /dev/serial/by-id/usb-1a86_USB_Serial-if00-port0 1000000`（pyserial 3.5，装在用户目录），退出按 `Ctrl+]`。
  - **不要用 `screen`**：本板 RTS 接复位，`screen` 打开串口时会拉有效 RTS 且无法关闭，芯片被一直按在复位里，表现为"回车没反应"（实测 RTS 有效时 0 字节输出，释放后正常出 `msh />`）。
  - 关闭终端窗口不会退出 `screen`，它会转入后台继续占着串口；用 `screen -ls` 查、`screen -S <id> -X quit` 退出。
  - 同一时间只能有一个程序占用串口，烧录前先退出终端。
- **只读资料根目录**：`/home/whole/data/reawork/refdevice`
  - `固件从源码编译成功报告.md`：已跑通的 SDK v2.5 + arm-none-eabi-gcc 14.2.1 构建流程与踩坑记录
  - `analysis/固件构建与烧录参考.md`：分区表、烧录地址、`sftool` 用法
  - `/home/whole/data/reawork/refdevice-files/固件反汇编分析.md`：BLE 协议、鉴权、配对、OTA 窗口、关键 RAM 状态
  - `/home/whole/data/reawork/refdevice-files/v2-design.md`：已有的 V2 板级与驱动设计（含"哪些引脚是假设"清单）。**这是 V2 的设计**，PDM、JD7601、LGS4056 部分不适用于 V1；BLE 应用部分仍可参考。
  - `sifli-sdk/`：SiFli-SDK `release/v2.5` 的本地副本（2.2 GB，只读使用，不在其上直接改）
  - `v2-firmware-2.15.12-square-serial.zip`（别名在 `/home/whole/data/reawork/refdevice-files/`）：V2 固件，以上逆向分析的对象。
- **V1 只读资料**：`/home/whole/data/reawork/refdevice-v1`
  - `v1-firmware-1.15.35-round-serial.zip`（别名在 `/home/whole/data/reawork/refdevice-files/`）（来源：参考设备官方 GitHub 仓库的 release `v1.5.0`，地址只记在本机 `/home/whole/data/reawork/refdevice-files/SOURCES.txt`；SHA-256 `5b28352d…de832e`），解压在 `fw/`，`firmware-manifest.json` 写明 V1 板级（中性写法 `sf32lb52-refboard-v1`）。
  - `v1_strings.txt` / `v2_strings.txt`：两版 `main.bin` 的 `strings -n 4` 输出，用来对比外设。
  - `analysis/`：V1 反汇编脚本（`python3.10` + capstone，基址 `0x12020000`）与结果。`imu_findings.txt` 记录了 I2C 调用链的定位地址（`rt_i2c_transfer` `0x1207efb4` 等）。
  - 原理图截图 `/home/whole/share/mic_imu.webp`（V1 的麦克风与 IMU 部分）。
- **工作目录**：`/home/whole/data/reawork/weband`（已确认并创建）。建仓后在 `Productfile.yaml` 补 `source.git`。
  - `sifli-sdk/`：从 `refdevice/sifli-sdk` 本地克隆，分支 `weband-base`，固定在上游 `release/v2.5` 的 `87d5700a`，**不含**原目录里 `seiyamiro` 的 4 个自有提交（参考设备板级、协议核心与主机测试）。M2 需要时从那 4 个提交里挑选移植。子模块 URL 已指向本地 `.git/modules`，推送到远端前需改回官方地址。
  - `mobile/`：阶段 2 手机端 App（2026-11-30 用户定）。与固件目录（`app/`、`boards/`、`scripts/`、`examples/`、`sifli-sdk/`）完全隔离，双方不得 include / import / 链接 / 符号链接对方的文件；协议只通过 `docs/` 里的文档对接，两侧各自实现与单测，提交不跨侧（公司准则第九节）。
  - `evidence/`：探测、备份、构建与烧录证据。按公司准则「证据目录按时间编号」组织：每一步一个 `NNNN_<主题>/` 文件夹（如 `0024_v1_probe/`），`digest.md` 不编号。2026-11-16 整理旧目录时的对照表在 `evidence/0028_evidence_renumber/rename_map.tsv`。台架脚本（`speech_session.sh`、`quiet_session.sh`、`battery_log.py` 等）的输出目录参数要传带编号的名字。
- **本机工具链**（SiFli SDK 已安装）：`~/.sifli/tools/arm-none-eabi-gcc/14.2.1`、`~/.sifli/tools/sftool/0.2.5/sftool`；`source export.sh` 即可编译。
- **出厂备份**：`evidence/0003_factory_backup/factory_flash_first4MB.bin`（SHA-256 `0343fa70…913c01`）。出厂内容只占 `0x12000000–0x12090000`，该备份已完整覆盖，可用来还原。

### 与原厂板的差异（必须先正视）
对标的 V1 原厂板（`sf32lb52-refboard-v1`）有：SF32LB525UC6、模拟 MEMS 麦（`MIC_BIAS` / `MIC_ADC`）、128 MB SD NAND（录音）、16 MB SPI NOR、片内 PMU 充电 + 502525 电池、电源键、LSM6DS3TR-C IMU，以及 Weband 不做的圆形反射屏。DevKit-Nano 板上这些器件都没有（NOR 除外）。2026-11-10 按 Nano 原理图、SiFli 硬件设计指南与 SDK 核对（纸面，未实测，详见 Weband 仓库 `docs/hardware-inventory.md` C5）：
- **模拟麦可直接接**：J1-4 = `MIC_ADC`（板上已串 2.2 µF 隔直电容 C15），J1-5 = `MIC_BIAS`（输出 1.4–2.8 V）。
- **Nano 没有 SD NAND**：M3 的录音暂存在 NOR 上的 `fs_region`（4 MB FAT）。NOR 上的 FAT 写扇区是"先擦再写"，掉电或崩溃会丢整个目录（2026-11-12 实际发生过），而且 FAT 表单扇区反复擦写有磨损问题；这些是开发板才有的问题。对齐 V1 的录音存储（SD NAND）需要外接 SD 卡 / SD NAND 模块或按 V1 开源设计的板子；Nano 是否引出 SD 接口引脚**未核实**。
- **Nano 不能做充电**：SF32LB52JUD6 是标准供电版，芯片不带充电；板上 PVDD 接 3.3 V LDO，`VBATS` 悬空。要验充电需换锂电版芯片的板子（如 SF32LB52-DevKit-LCD，SDK 中为 SF32LB525UC6 / 527UD6）。
- V1 的完整引脚表没有证据（只有原理图里的麦克风和 IMU 两块）；电源键是否同为 PA34 未在 V1 固件中核实（日志是运行期 `pin=PA%d`）。原厂 NOR 布局里 `dfu` 在 `0x12720000`，需要至少约 8 MB 的 NOR；若选到 4 MB 的 `nano_n4` 变体放不下，必须按实际容量重排分区。

## 三、里程碑与优先级

### P0（仅靠 DevKit-Nano 即可验收）
- **M0 构建烧录基线**：SDK v2.5 + 工具链 14.2.1 在 Nano 板上编译 `hello_world`，经 `sftool` 烧录，串口出现示例 `main.c` 打印的 `Hello world!`，且启动横幅的构建日期与 commit 与本次构建一致、`msh />` 可交互。（`Hello RT-Thread!` 只是镜像里的字符串指纹，示例启动时不会打印，不作判据。）
- **M1 板级工程与外设清点**：从 `nano_*` 克隆出 `weband` 板级；盘点 DevKit-Nano 实有外设，缺哪些写进文档；分区表按实际 Flash 容量核对（16 MB NOR 能原样放下参考设备的分区布局，不重排）。
  - 板级 `sf32lb52-weband` 在 Weband 仓库 `boards/` 下，**树外**，经 `--board_search_path` 接入；构建统一用 `scripts/build.sh`（会校验 SDK commit）。
  - **SDK 补丁（2026-12-02 用户定，方案 2a）**：原则上不改 SDK；确实没法在板级或应用层解决的，允许极小的补丁，放在 Weband 仓库 `patches/sifli-sdk/NNNN-<主题>.patch`，由 `scripts/build.sh` 在编译前检查并自动打上（已打上则跳过，打不上就报错停止）。SDK 仍固定在 `87d5700a`，补丁不提交进 SDK 仓库；升级 SDK 时要逐个重新核对补丁。补丁只加钩子、不改原有行为（默认实现为空），文件头写明编号与原因。现有：`0001-charger-vbat-high-hook.patch`（充电驱动在 vbat high 关掉充电器后调用板级钩子，待办18）。`0002-sd-spi-error-paths.patch`（2026-12-24 用户授权，待办111，Weband `5286854`：SD NAND SPI 错误路径四项加固，写错与短写返回错误码而不是断言；**这一项超出「只加钩子、不改原有行为」**，是用户逐项授权的例外，不作先例；台架证据 `evidence/0260_task_todo111_sd_spi_patch/`，未做 SPI 故障注入）。
  - 外设清点结果见 Weband 仓库 `docs/hardware-inventory.md`：BLE、PSRAM、电源键 PA34 板上就有。第 2 节已按 V1 改写（主控、模拟麦、SD NAND、片内充电、IMU；圆屏只作记录），V2 的 PDM / 墨水屏 / LGS4056 引脚移到 2b 只作记录；V1 待核实项见 C5。
- **M2 BLE 控制协议**：实现 `pair_begin` / `pair_commit` / `auth` / `unpair` / `arm_ota`（5 分钟窗口）与 `MBWP` 二进制壁纸帧的会话与访问控制；配对令牌持久化。

### P1（需要外设到位，不阻塞 P0）
- **M3 音频链**：模拟麦经片内 audcodec ADC 采集 → VAD → Opus 编码录音。
- **M4 电源**（2026-11-13 起不含显示）：PA34 电源键（单击 / 双击 / 长按语义）、片内 PMU 充电 + 锂电池（V1 为 502525）。充电部分在 Nano 上无法验收（芯片不带充电），需换锂电版芯片的板子，否则记 blocked。
- **录音存储对齐 V1**（待排期）：录音放 SD NAND，按 V1 做掉电防护（按小时文件、进度 sidecar、开机修复、断电前封口）；需要 SD NAND 硬件，Nano 上记 blocked。
- IMU（LSM6DS3TR-C）：V1 原理图有，V1 固件经反汇编确认不访问，不在对标范围内，不排期。
- **M5 OTA / DFU**：`dfu` 分区校验与安装。

### 明确不做
- 不把原厂镜像（`main.bin` / `dfu.bin` / `ftab.bin` / `bootloader.bin`）刷到 DevKit-Nano。
- 手机端 App 属阶段 2，代码放在 Weband 仓库 `mobile/`，与固件完全隔离（见第一节、第二节与公司准则第九节）；阶段 1 固件交付不依赖它。目前不做量产与外壳。
- 不做屏幕（2026-11-13）：不移植圆屏驱动，不做壁纸显示与其他显示功能。

## 四、红线

1. **净室实现**：原厂二进制、APK、Ghidra 反编译 C 只留在 `/home/whole/data/reawork/refdevice` 与 `/home/whole/data/reawork/refdevice-v1` 供阅读，**不得提交进 Weband 仓库，也不得出现在任何 Release**。V1 开源硬件的设计文件（原理图、PCB、BOM）同样只读不入库（页面声明未经授权禁止转载；用于产品前需另行确认授权）。代码按协议行为与 SiFli-SDK 公开 API 重写，不复制反编译代码。
2. **推断不当事实**：分析报告里标"推断"的函数名、字段名、状态变量，在 Weband 代码里一律标 `TODO(weband)` 并在 digest 登记。无证据的线格式（如鉴权的比对算法）由我们自行定义时，要明确写成"自有定义"。
3. **不用参考设备的名称与图标**：对外产品名只用 Weband（手机 App 例外，对外显示名用 bandwo，见第一节）；参考设备的产品名不写进任何会推送到远端的文件、路径或提交说明（2026-11-13 用户要求），只出现在本机只读资料目录里。
4. **烧录安全**：烧录前确认芯片型号、串口端口与板型，并先向用户确认；不手写分区地址，一律取自构建产物；不改 `ftab` / bootloader 地址，除非有证据。
   - **例外：夜间无人烧录 Nano（2026-12-02 用户定，2026-12-03 改定时段）**：只在每天 **19:00 到次日 05:00**（本机时区，Asia/Shanghai）之间，无人值守的 workflow 可以不经用户同意，向 **DevKit-Nano**（`/dev/serial/by-id/usb-1a86_USB_Serial-if00-port0`，`sf32lb52-nano_n16r16`）烧录构建产物并做 OTA 实测，范围先限于待办49、待办50。**其他时段（05:00 到 19:00）烧录一律先问用户**，没有得到答复就记 `waiting`，不烧。时间以烧录命令执行那一刻的 `date` 为准，不以 workflow 启动时间为准；跨过 05:00 时，正在进行的烧录不要中途打断，但不得再开始新的烧录。条件：① 烧录前自动核对时段、串口别名、芯片型号与板型；② 烧录只用构建产物，不手写地址，不改 `ftab` / bootloader；③ 烧录前确认 `evidence/0003_factory_backup/` 的备份和恢复路径（UART + `sftool`）可用；④ 同一个失败重试不超过 2 次（红线 6）；⑤ 每次烧录与回读结果写进 `evidence/NNNN_<主题>/` 和 `digest.md`，记活动日志。**不适用**：V1 台架板（`/dev/ttyACM0`，`0119` 采样占用）、任何其它板子、烧录原厂镜像（仍然禁止）、19:00–05:00 以外的时段、合入 main 与推送（仍先问用户）。要扩大到别的待办、别的板子或别的时段，需用户另行确认。已被取代的旧要求：原「19:00 之后不限结束时间」已被 2026-12-03 的「19:00–05:00」取代；「烧录前先向用户确认」只在上述时段与范围内不再适用。
5. **没有板子或外设就记 blocked**：不用模拟结果代替真机结果。
6. **禁止跑到绿为止**：同一个失败重试不超过 2 次，之后写出根因再换方案。
7. **固件与手机端隔离**（2026-11-30 用户定）：`mobile/` 与固件代码互不引用，细则见公司准则第九节。

## 五、交付质量底线（对公司准则的固件适配）

1. **真机闭环**：编译通过不算达标。达标 = 编译 → 烧录到真实开发板 → 串口日志证据 →（M2 起）经 BLE 联调走通 `pair → auth → ok`。
2. **构建可复现**：固定 SDK 分支 `release/v2.5` 与具体 commit、工具链 `arm-none-eabi-gcc 14.2.1`，构建命令写进文档。
3. **证据落盘**：串口日志、烧录日志、产物 SHA-256，每完成一步追加进当场 `digest.md`。
4. **能单测的先单测**：协议解析、会话状态机这类纯逻辑，先写成可在 PC 上跑的单测，再上板，不把它留给真机调试代劳。
5. **并行开发**：每个研发工作项在独立 `git worktree` 里完成，再合回主分支。

## 六、值班任务
本产品的任务都需要真实开发板在线，不适合无人值守，所以**不挂 cron，手动触发**：
1. `firmware-build-flash`（构建、烧录、串口验证）
2. `firmware-port`（按 brief 指定的里程碑移植一项功能）

建立公开 GitHub 仓库后，再按公司准则补盯盘与发版类任务。


## 七、与参考设备行为不一致时
遇到 Weband 和参考设备行为不一样的地方，一律改成和参考设备一样（2026-11-24 用户定）。参考设备的行为以原厂固件实测日志和逆向结果为准，改动的提交说明和 `evidence/digest.md` 里写明对照的证据位置。

例外（已实测，不照参考设备）：目前没有。
- 已撤销的例外：单个 BLE 通知不超过 240 字节（2026-11-24 定，2026-11-27 用户撤销，待办37）。现在照参考设备用 244 字节（`evidence/0079_v1_factory_runtime` `payload=244`），Weband main `5914c5c`。撤销依据：240 的实测全部来自 Hisense（展锐 ums9621），错误在展锐控制器交给主机时就已存在（`evidence/0116_hisense_btsnoop`）；小米 13 上 244 字节 152 次接收 0 次 CRC 错误，含 26 个 ≥500 KB 文件共 36.0 MB（`evidence/0118_notify_244_recheck`）。OPPO 上 244 未测。

## 八、需要手机确认时的测试规则（2026-11-24 用户定）
测试里凡是需要手机（App 状态、配对、同步结果、电量显示等）来确认的，按下面顺序做，前一级能确认就不进下一级：
1. **先用 `adb logcat` 抓日志确认**：看 App 的连接、配对、同步、`device_status` / `device_event` 等日志。日志里有结论就以日志为准，原始日志写进产品 `evidence/NNNN_<主题>/`。
2. **日志确认不了，再用截图识别确认**：`adb exec-out screencap -p` 截图并识别画面；画面文字能直接读时，优先用 `uiautomator dump` 读控件文本（参考 `evidence/0081_app_battery_auto/poll.sh`）。截图和识别结果放进同一个证据目录，记下截图时间。
3. **前两步都确认不了，才请求人工协助**：在对话里写清要用户做什么、看什么、记什么，并记一条 `waiting` 活动日志。
- 截图里若出现广播名前缀、配对码、令牌等，入库前遮盖或写成 `****`。
- 每次确认都在 `evidence/digest.md` 写明用的是哪一级（logcat / 截图 / 人工）。
## 九、遇到要选择时（2026-12-02 用户定）
设计或实现中出现要选的地方（参数取值、重试策略、阈值、超时、界面流程、是否做某功能等），按下面顺序处理：
1. **先查参考设备和原版 App 怎么做**：原厂固件实测日志（`evidence/`）、V1/V2 固件反编译（本机只读目录）、原版 App 反编译（`refdevice-files/analysis/`）。查到了就照做（与第七节一致），提交说明和证据里写明出处（函数地址、日志位置）；查到的是"推断"的要标明。
2. **查不到、或参考设备的做法有明显问题时，不自己拍板**（"参考设备的做法有明显问题时"已被 2026-12-14 第十五节取代：参考设备有的先照做，要偏离时再问），在对话里给用户列选项，每个选项写清：
   - 具体参数（数值、次数、时间、阈值、影响的文件或模块）；
   - 好处与代价（功耗、电池寿命、用户体验、改动范围、是否要改 SDK 或协议、测试成本、能否撤回）；
   - 已有的实测或推断依据，以及还没验证的部分；
   - 推荐哪一个和理由（可以没有推荐，但要说明为什么）。
3. 用户选定后，把决定和日期写进 `handoff.md` 对应待办，必要时补进本文件。
例:待办18 充满后插着不回充(2026-12-02)。先查到原厂做法(vbat high 后 10 s 重开、每次插电最多 3 次、拔插清零),再给出"照原厂 / 低于回充线才重开 / 不补电"和"轮询寄存器 / 独立定时器 / SDK 钩子补丁"两组选项及各自的等待时间、电池寿命影响、是否改 SDK,用户选定照原厂 + SDK 补丁 2a。

## 十、烧录前核对板子与串口（2026-12-03）
起因：2026-12-03 给 V1 烧板内电池日志固件时，照操作手册示例用了 `/dev/ttyUSB0`，那是 DevKit-Nano 的口，V1 镜像写进了 Nano，Nano 之后不启动，原来的临时版镜像也没保留（Weband `evidence/0157_batt_onboard_log/`）。
- 本机两块板的串口：**V1 台架板** `/dev/serial/by-id/usb-1a86_USB_Single_Serial_5CE4144358-if00` → `/dev/ttyACM0`；**DevKit-Nano** `/dev/serial/by-id/usb-1a86_USB_Serial-if00-port0` → `/dev/ttyUSB0`。sftool 不接受 by-id 路径，要先 `readlink -f` 解析成 `/dev/tty*` 再传。
- 烧录前先在该口发 `fw`，看构建串和开机日志确认是目标板（V1 有 `I/batt main: boot vbat=`，Nano 有 `no SD NAND (sd0)`），再烧。板子不应答时，用最近一次证据里的端口记录核对，不照手册示例默认值。
- 镜像的板级配置必须与目标板一致：V1 用 `build_sf32lb52-weband-v1_hcpu`，Nano 用 `build_sf32lb52-weband_hcpu`。
- 烧录前先在证据目录里记下这块板现在跑的版本，没有本地镜像的临时版先只读备份 `main` 区，误烧后才能还原。
- 核对办法：证据 README 的烧录段写明端口、板子、`fw` 输出三项。

## 十一、烧录前先取板内日志（2026-12-08 用户要求）
起因：V1 板内的电池日志与控制台日志（固件 `6cd341e` 起）存在板上，烧录和还原出厂可能把它们清掉；烧录前没取就等于丢了这段现场（2026-12-08 烧广播间隔阶梯固件前用户要求先取）。
- **烧录任何板子前，先把板内日志取下来**，再动 Flash。V1 用 `scripts/battlog_pull.py <端口> <OUT> --merge <ALL> --console <CON> --console-merge <CON_ALL> --timeline <TL>`，不加 `--clear`（清日志要用户另行确认）。
- 端口被 0119 `run.sh` 的采样占着时，先 `pkill -f 0119_batt` 停掉；烧录并确认板子正常后再重启 `run.sh`。串口一律用 by-id 解析（第十节）。
- 取下的日志放进新的编号证据目录 `evidence/NNNN_<主题>/`（`battlog.csv`、`conlog.log`、`timeline.log`、README），并并入 `evidence/0157_batt_onboard_log/hourly/` 下的 `*_all` 文件。README 写明板子、端口、固件版本、行数。令牌与配对码按公司准则第六节写 `****`，保存前 `grep -i "pair code\|token"` 检查一遍。
- 没有板内日志的固件（`6cd341e` 之前）或 Nano 板，在 README 里写明"无板内日志"，改用串口日志留痕。
- 烧完后再拉一次，确认日志能续上；烧录前后两次取下的结果在同一份证据 README 里互相引用。
- 核对办法：烧录证据 README 里要有"烧录前日志"一行，指向取下的目录。

## 十二、引用功耗、续航数字以最新结论为准（2026-12-08）
起因：2026-12-08 估算广播间隔耗电时，引用了 `evidence/0099_ble_slow_link/` 起因段里修改前的"原厂约 8–9 mA、Weband 约 25 mA"，而待办8 已在 2026-11-25 完成，修改后 Weband 同负载比原厂省；那两个数也只是放电曲线推算，不是电流表读数，被用户指出。
- 引用功耗、电流、续航、放电时间这类数字前，先看 `handoff.md`「## 已完成功能」里对应条目（如「功耗偏高（待办8）」）的最新结论，再按其中的证据编号去读证据的**结果段**，不引用起因段或改前数据当现状。
- 写数字时同时写口径：电流表实测、电压斜率推算还是纸面估算，以及证据编号和日期。本机没有电流表（待办13），所以目前的整机电流都只能写"推算"。
- 需要比较时，Weband 与原厂用同一份证据、同一种口径的数字。
- 核对办法：回复里每个功耗数字后面都有"口径 + 证据编号"；`grep -n "功耗\|mA" handoff.md` 确认没有引用到已被取代的旧值。

## 十三、活动记录采集与 CodeBuddy 并行（2026-12-09）

Weband 的活动记录同时来自 Kiro 与 CodeBuddy 两个终端。Kiro 的采集与报告生成照常运行，不因 CodeBuddy 改动；CodeBuddy 会话由 `scripts/report/capture_codebuddy_chat.py` 采集，两者各用独立 offsets，在哪个终端活动就执行哪个采集。细则见公司准则第十五节。

## 十四、按键与引脚配置改动必须上板手测（2026-12-14）
起因：`88786b6`（2026-12-11，"电源键 PA34 轮询加下拉"）把 PA34 改成 `PIN_MODE_INPUT_PULLDOWN`，依据是一条没在实物上验证的推断（"不带下拉一直读 0"）。它从 2026-12-10 起随待办73 的工作区烧在 V1 上（`evidence/0178`、`0185`），这两份证据里没有一次按键记录，没人发现两块 V1 的电源键从此完全失灵。2026-12-14 用户说白壳"电源键不好用"，我先当硬件坏了，做了串口 `pair_click` 绕过（`0192`）；粉壳也一样失灵后才怀疑固件，刷回原厂确认按键硬件正常（`0194`），去掉下拉后单击恢复（`0195`）。之后又查出轮询每 10 ms 一次会把快速双击合成一次按下，照原厂改成 PA34 双边沿中断（`0196`），判定常量对齐原厂（`0197`），并修了开机蓝牙未就绪时双击的断言崩溃（`0198`，代码早就有）。
- **按键、引脚复用、上下拉、中断、唤醒脚的改动，合入 main 前必须上板手测**：单击、快速双击（两下间隔 < 300 ms）、轻点、长按 6 s、开机后 3 s 内双击。按键调试构建 `WEBAND_KEY_DEBUG=1` 下记每个边沿，结果写进证据 README。只有编译通过或主机单测通过不算。
- **顺带烧上去的改动也算**：别的待办的工作区里夹带了这类改动（像 `88786b6` 夹在待办73 里），烧录证据里同样要有按键手测一行，否则在 README 写明"按键未测"。
- **怀疑硬件坏之前先排除固件**：先 `git log` 看按键相关文件（`app/src/main.c` 的 `key_*`、`app/src/mb_key.*`、`boards/*/bsp_pinmux.c`）最近的改动，再用已知能用的版本对照（原厂整片备份或更早的 Weband 镜像，先整片备份当前状态）。两块板同时出同一种故障时，默认是固件问题。
- **外设与引脚配置照原厂反编译**（第七节）：管脚设置、上下拉、中断方式、按键常量以原厂 `main.bin` 为准，在提交说明里写函数地址；不凭 SDK 行为推断，改动说明里的推断要标"未上板验证"。
- **整片写回原厂备份会覆盖 NOR 上的 `/weband`**（配对令牌 `pair.token`、夜间计划 `night.a`/`night.b`、`adv.name`；录音和板内日志在 SD NAND 的 `/weband/rec`，不受影响）：动手前先告诉用户会清掉哪些，并按第十一节先取板内日志。2026-12-14 刷粉壳时没提醒（`0194`、`0195`）。
- **认板子看板子自己的输出**：串口上是哪块板，用 `fw`、`cat /weband/adv.name` 和开机日志确认，不用"电脑连某个广播名时串口正好打出连接"这种巧合判断（2026-12-14 因此把白壳误认成 44D1，`0191`）。
- **提交号、哈希写给用户前先看命令输出**：工具输出没显示提交结果时，先 `git log --oneline -1` 再写（2026-12-14 报过一个不存在的提交号）。
- 核对办法：涉及上述文件的提交，`git log -p` 对应证据 README 里有按键手测表；`grep -n '按键' evidence/<编号>/README.md` 能找到结果或"按键未测"。

## 十五、改动先照参考设备，参考设备没有的停下来问（2026-12-14 用户定）
起因：2026-12-14 电源键失灵，根子是 `88786b6` 凭推断改了 PA34 的上下拉，没有对照原厂（第十四节）。用户定：所有改动和逻辑，原厂参考设备有的，先和参考设备一样；参考设备没有的，停下来问。
- **适用范围**：固件与 App 的所有改动和逻辑，不限于"行为不一致"（第七节）或"要选择时"（第九节）：引脚与外设配置、时序与常量、状态机、线程与中断结构、错误处理、协议字段、界面流程、文件格式都算。
- **动手前先查参考设备**：原厂固件实测日志（`evidence/`）、V1/V2 固件反编译、原版 App 反编译（第九节第 1 条列的来源）。查到就照做，提交说明写出处（函数地址、日志位置、类与行）。只查到一部分的，有的部分照做，没有的部分按下一条处理。
- **参考设备有的，先一样**：即使看起来参考设备的做法有问题，也先照做；要偏离时停下来问，给出偏离理由和证据。第九节第 2 条里"参考设备的做法有明显问题时"自己列选项的口径，被本节取代为"先照做，再问是否偏离"（第十一节写法，旧句保留）。
- **参考设备没有的，停下来问**：在对话里列选项（第九节第 2 条的格式），用户定了再做，决定和日期写进 `handoff.md`。用户当场直接指定做法的（例如 2026-12-14 的单板改名 `/weband/adv.name`、调试构建串口 `pair_click`），算已定，证据里写"原厂没有，用户指定"。
- **找不到出处就当"参考设备没有"**（公司准则第十三节）：不凭 SDK 行为、注释或经验推断"原厂应该是这样"。
- **对外操作照旧先确认**：推送、发布、回帖等不因本节放宽（公司准则第十三节最后两条）。
- 核对办法：提交说明或证据 README 里，每项改动标"照原厂（出处）"或"原厂没有，用户 <日期> 定"；两者都没有的改动不合入 main。

## 十六、每日主流程测试（2026-12-14，公司准则第十七节）

- **固件侧命令**：`cd /home/whole/data/reawork/weband/app/test/host && make clean check`（主机端协议、录音、传输、OTA、按键、夜间窗口等测试，ASan/UBSan，约 15 秒）。
- **App 侧命令**：`cd /home/whole/data/reawork/weband/mobile && JAVA_HOME=/home/whole/data/tools/jdk21 ./gradlew --offline --no-build-cache cleanJvmTest cleanTestDebugUnitTest :shared:jvmTest :androidApp:testDebugUnitTest -q`（约 20 秒；`--no-build-cache` 和 clean 是为了不被 Gradle 缓存跳过测试）。
- **两侧独立执行**，一侧失败不影响另一侧（第九节）。
- **定时**：`scripts/cron/daily-main-flow.sh`，每天 18:00，当天 `main` 有新提交才跑；手动重跑加 `--force weband`。结果一行追加到 `evidence/digest.md`，原始日志在 `~/.local/state/open-company/main-flow/weband/<日期>/`，失败写 `needs-owner.log`。
- **没覆盖的部分**：不接板子。上板冒烟、BLE 配对与同步、录音与回放仍按第十四节和手动触发的任务做，digest 里不把"主机测试通过"写成"上板通过"。
- 首次验证 2026-12-14：提交 `217f47f`，固件 14 s、App 17 s 均通过（`evidence/digest.md` 末行）。
- **端到端用例（2026-12-15，待办78）**：固件 `app/test/host/test_e2e.c`（E2E1–E2E4，已含在 `make check`），App `mobile/shared/src/jvmTest/kotlin/com/bandwo/shared/e2e/ProtocolSampleFlowTest.kt`（含在 `:shared:jvmTest`），两侧读同一份样例 `docs/protocol-samples/`（`.frames`/`.expect`，格式见该目录 README）。`make check` 会把生成结果与入库样例逐字节比对，不同则失败。有意改了行为或协议时，重新生成样例：`cd /home/whole/data/reawork/weband/app/test/host && make e2e-regen`，再更新样例 README，并让 App 侧测试通过。样例里的令牌写 `****`。

## 十七、台架升级测试要改 `VERSION` 文件，不要只设 `WEBAND_FW_VERSION`（2026-12-16）
- 起因：2026-12-15 经 bandwo App 升级粉壳，构建时只设 `WEBAND_FW_VERSION=2.15.36`。它只改设备上报的 `fw_version`（对参考设备兼容的字段，`app/src/SConscript`），不改 `weband_fw_version`（Weband 自己的版本，来自 `VERSION`，`mb_proto.h` 的 `MB_WEBAND_FW_VERSION`）。App 的升级流程比的是 `weband_fw_version`：升级后设备仍报 2.15.35，App 判「安装后设备版本与目标不符」，设置页「当前固件版本」一直是 2.15.35，「可升级 2.15.35 → 2.15.37」一直在。当时我把它当成 App 的缓存与误报，说错了，App 判得对。
- 规则：做 OTA 台架测试时，要升到的新版本写进升级包清单的 `weband_fw_version`，同时在**测试构建的工作区里临时改 `VERSION`**（构建后还原，不提交），两个字段一起变。不要只用 `WEBAND_FW_VERSION`。
- 核对办法：升级后 App 设置页「设备」卡的「固件版本」（`fw_version`）与「固件升级」卡的「当前固件版本」（`weband_fw_version`）应是同一个数；不一致说明构建用错了。

- **V1 板无指示灯**（2026-12-18 用户告知）：Weband V1 与参考设备 V1 一样没有任何指示灯，不能用灯判断供电、充电或开机。判断板子状态靠串口输出、扫描到的广播名、手机 bandwo 日志；串口 0 字节时按「断电或低电休眠」排查。证据 `evidence/0220_oppo_no_adv_check/`。

## 十八、在 worktree 构建 App 必须带 sherpa AAR，装机前验证（2026-12-21）
- 起因：2026-12-21 09:5x 华为、18:5x OPPO 两次提示「转写组件未安装」。两次都是在干净 worktree 里构建 APK 后 `adb install -r` 覆盖安装；`mobile/androidApp/libs/sherpa-onnx-notts-1.13.4.aar` 在 `.gitignore`（`androidApp/libs/`）里，不入库，worktree 里没有，APK 就没带转写运行时（263 MB，带 AAR 的是 271 MB 以上）。前一次见 `evidence/0231_huawei_log_soak_analysis/`，第二次见 `evidence/0234_todo77_ota_2_15_47/`（方案同 0231 修复）。
- 规则：任何在 worktree 里构建、要装到手机的 APK，构建前先把主工作区的 `mobile/androidApp/libs/sherpa-onnx-notts-1.13.4.aar`（SHA-256 `70bc9045…eabd`）复制进该 worktree 的 `mobile/androidApp/libs/`；装机前核对 APK 带运行时，不带不装。
- 核对办法：`unzip -l <apk> | grep libsherpa-onnx-jni.so` 有一行；APK 体积约 271 MB 以上；装机后转写页没有「转写组件未安装」。OTA 构建的临时 assets（`assets/ota/`）与此无关，构建后照旧清理。

## 十九、设备只有一个 Type-C：充电与串口二选一，接串口时不能判断充电（2026-12-25）
- 起因：2026-12-25 白壳 V1 接着串口读 `batt` 报 `vbus=0 charging=0`，被记成待办115「充电线或接口可能有问题」。用户指出：设备只有一个 Type-C，要么充电要么接串口，没有单独焊串口线，接串口时本来就没有 VBUS。待办115 已删除。
- 规则：判断充电是否正常，不要在接串口时读 `batt` 的 `vbus`；用板内电池日志 `batt.csv` 的 `E` 事件（`charger plugged in`、`charger unplugged`、`boot ... vbus=1`），它们经蓝牙传到手机（`docs/protocol.md` 第 10 节，手机 `/sdcard/Android/data/com.bandwo/files/logs/device-batt-*.csv`）或用 `scripts/battlog_pull.py` 拉回。需要串口同时看日志时，接串口前先用充电器充，拔掉充电器再接串口，记下时间对照日志。
- 核对办法：`grep -a 'charger\|vbus=' device-batt-*.csv` 看充电事件和开机时 `vbus`；证据 `evidence/0269_todo83_batt_cross_hibernate_oppo_devlog/`。
