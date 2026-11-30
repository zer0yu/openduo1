# OpenDuo1 — Surface Duo 1 Mainline Linux（中文）

English version: [`README.md`](README.md)

在 Microsoft **Surface Duo 1**（SM8150 / Snapdragon 855 / `epsilon`）上运行
mainline Linux、Debian 13 arm64 与 duo-wc 双屏桌面。

> ⚠️ **当前状态：experimental alpha。** 设备可以启动进入 Debian 桌面，双屏、
> 触控、Wi-Fi、音频、传感器等核心链路已有真机验证；但内核长期稳定性、
> suspend/resume、Waydroid、外接显示与物理外设矩阵仍不完整。本项目目前面向
> 开发者、测试者和 Linux-mainline 爱好者，不适合作为普通用户的稳定日用系统。

官方仓库与后续发布只在本 GitHub 仓库及其关联组件仓库进行。请勿相信来源不明的镜像或安装包。

## 项目路线

让 Surface Duo 1 跑 Linux 桌面有两条路：一条是沿用厂商下游内核和大量临时兼容层，
先让功能“看起来能跑”；另一条是尽量贴近上游，把硬件问题放回内核、设备树、
标准 userspace 接口和清晰的分层边界中解决。

本项目选择后者：

- 内核问题在 kernel/driver/DT 层解决，不用 userspace 猜硬件；
- compositor/shell 只做桌面与交互，不隐藏内核缺陷；
- 设备差异集中在 `devices/surface-duo1/`；
- 修复尽量记录 provenance，能 upstream 的部分未来进入 upstream；
- 安装、恢复、回滚和已知缺陷必须写清楚，不把 experimental 伪装成 stable。

代价是进度更慢，而且当前仍有很多未完成问题。我们认为这是长期可维护的唯一方式。

## 仓库地图

OpenDuo1 由四个主要仓库组成：

| 仓库 | 作用 | License |
|---|---|---|
| [`openduo1`](https://github.com/zer0yu/openduo1) | 项目主页、安装/恢复文档、Debian rootfs、device overlay、系统集成 | MIT（项目原创部分） |
| [`linux-sm8150-epsilon`](https://github.com/zer0yu/linux-sm8150-epsilon) | Surface Duo 1 kernel patch series、config、DTS、打包脚本 | GPL-2.0-only |
| [`openduo1-ui`](https://github.com/zer0yu/openduo1-ui) | duo-wc、duo-shell、duo-settings 的 Duo 1 downstream | GPL-3.0-or-later |
| [`openduo1-boot`](https://github.com/zer0yu/openduo1-boot) | UEFI boot manager、启动链、安装/回滚工具 | MIT（项目原创部分） |

本仓库是主仓库，也是 rootfs / system-integration 仓库。普通用户和开发者先读这里。

## 当前状态一句话

Surface Duo 1 已经可以从 persistent Linux rootfs 启动到 Debian + duo-wc 桌面，
并通过 hybrid boot 设计在 lid open/lid closed 路径间区分 Linux 与 stock Android；
但当前内核仍是实验性稳定状态，** suspend/resume 不可用，Waydroid 会触发系统 wedge，
长时使用可靠性未证明 **。

## 硬件支持

详细矩阵见 [`HARDWARE.md`](HARDWARE.md)。以下是当前高层摘要。

✅ 可用 · 🟡 部分支持 · ❌ 不支持/未完成 · ⚠️ 有重大稳定性限制

### 平台、显示与输入

| 功能 | 状态 | 范围与限制 |
|---|---|---|
| Mainline kernel bring-up | ✅ | 当前公开基线为 Linux 6.19 + Duo 1 patch series；Linux 7.4 forward-port 是下一阶段重点。 |
| Persistent Debian rootfs | ✅ | Debian 13 arm64，systemd，ext4 `linux` 分区。 |
| Hybrid boot / Android coexistence | ✅ | boot manager 已真机验证；lid open 进入 Linux 路径，lid closed 进入 stock Android。 |
| 双内置 AMOLED | ✅ | DSI-1/DSI-2 可初始化并驱动桌面。 |
| 触控 | ✅ | 双屏 multitouch 真机验证，使用 iptsd/HID 路径。 |
| duo-wc / duo-shell | 🟡 | 桌面可运行；Dock、触控手势、输入切换仍在积极修复。 |
| Hinge / posture / rotation | 🟡 | hinge angle、posture 与 sensor pipeline 已有验证；rotation/posture 细节仍需回归。 |
| 物理键盘/鼠标/蓝牙输入矩阵 | 🟡 | uinput 和部分真实外设验证存在；完整 USB/BT/dock 矩阵未完成。 |
| Manual OSK | 🟡 | compositor 侧部分验证；squeekboard/input-method 环境仍有缺陷。 |

### 无线、音频与传感器

| 功能 | 状态 | 范围与限制 |
|---|---|---|
| Wi-Fi | ✅ | 扫描、连接、DHCP、internet 路径已验证；factory address 恢复机制存在。 |
| Bluetooth | 🟡 | controller/factory address 路径已验证；真实键盘/音频外设矩阵未完成。 |
| 扬声器/麦克风 | ✅ | UCM、PipeWire、speaker tuning、mic capture 均有真机验证。 |
| Sensors / hinge angle | ✅ | accel/gyro/mag/ALS/proximity/hall/hinge 已有设备证据。 |
| Modem / calls / SMS / mobile data | ❌ | modem remoteproc 有基础，但 telephony stack 未集成。 |
| GNSS | ❌ | 未集成/未验证。 |
| Cameras | ❌ | 驱动/集成未完成或未验证。 |

### 电源、GPU 与扩展

| 功能 | 状态 | 范围与限制 |
|---|---|---|
| Battery / charging | ✅ | 电量、USB-C charging、基础电源信息可用。 |
| GPU / Freedreno | 🟡 | native GPU 短时间验证通过；Waydroid 相关路径会触发系统 wedge。 |
| Waydroid | ⚠️ | 已集成，但 app launch 目前可复现系统失联/wedge；不要当作可用功能。 |
| Suspend/resume | ❌ | s2idle 不稳定/会挂死；autosleep 应保持禁用。 |
| DP / external display | 🟡 | 部分链路和个体测试存在，但完整 hotplug/audio/desktop 矩阵未完成。 |
| USB host / docking | 🟡 | 有局部验证，完整 dock/peripheral matrix 未完成。 |
| 长期稳定性 | ⚠️ | `stabcu` 短时验证通过，但 runtime wedge 是否根治未证明。 |

## 获取、安装与恢复

当前还没有面向普通用户的预构建 release。安装涉及分区、boot image、UEFI boot manager、
Linux rootfs 和回滚镜像，任何一步出错都可能丢数据或让设备无法启动。

在第一个公开 alpha release 前，请把本仓库视为**开发文档和源码快照**，不要按照片段脚本盲目操作实机。

安装文档会逐步整理到：

- `docs/FLASHING.md` — 安装条件、分区、写入、恢复；
- `docs/BUILD.md` — kernel/rootfs/UI/boot 的完整构建；
- `docs/RECOVERY.md` — stock Android 与 rollback 路径；
- `docs/DEBUGGING.md` — SSH、serial、日志和证据收集。

目前这些文档仍在从内部 workspace 提炼中。设备写操作必须严格遵循
[`openduo1-boot`](https://github.com/zer0yu/openduo1-boot) 的 preflight 和 rollback 规则。

## 构建

完整构建依赖四个仓库：

1. `linux-sm8150-epsilon` 构建 kernel image/modules/DTB；
2. `openduo1-ui` 构建 duo-wc/duo-shell/settings；
3. `openduo1-boot` 构建 boot-manager/install image；
4. 本仓库把 userspace、overlay、services 和 kernel modules 组装成 Debian rootfs。

当前 rootfs 构建入口：

```sh
rootfs/build-rootfs.sh
```

它需要外部输入，包括：

- 可用的 kernel modules tarball；
- OpenDuo upstream/userspace component source；
- SSH public key；
- Docker arm64 Debian build environment。

这些输入目前正在整理为可复现的 public build flow；不要假设脚本在任意机器上可直接运行。

## 调试访问

开发设备通常通过 USB networking 提供 key-only SSH。公开文档不会包含任何私有 key、
设备 serial、MAC、calibration 或 stock backup。请使用你自己设备生成的凭据和备份。

## 已知重大问题

1. **suspend/resume broken**：s2idle 会不稳定或挂死。
2. **Waydroid wedge**：Waydroid app launch 已在当前实验内核上复现系统失联。
3. **runtime wedge 未根治**：`stabcu` 只是短时验证通过的实验性整合内核。
4. **Dock 触控冲突**：compositor bottom-edge gesture zone 与 Dock hit target 有冲突。
5. **物理外设矩阵不完整**：USB/BT keyboard/mouse/dock 还需要硬件验证。
6. **manual OSK 不完整**：squeekboard/input-method 环境仍有缺陷。
7. **7.4 forward-port 未完成**：当前公开基线仍是 6.19 系列。

## 贡献

欢迎 issue、硬件测试报告、upstream patch review、文档修正和构建复现反馈。

提交 issue 时请注意：

- 不要上传未脱敏 journal、serial、IMEI、MAC、Wi-Fi 名称、密钥或设备备份；
- 明确区分 stock Android、Linux、boot manager、kernel、UI 层问题；
- 如果涉及 boot/partition/image write，必须先读 recovery 文档；
- “能复现的最小步骤 + 日志摘要 + 当前 commit/tag” 最有价值。

## License and attribution

- 本仓库项目原创集成代码、配置、脚本和文档采用 MIT License，见 `LICENSE` 与 `LICENSE-SCOPE.md`。
- Linux kernel patches 属于 `linux-sm8150-epsilon`，遵循 GPL-2.0-only。
- `openduo1-ui` 是 Andy1210/OpenDuo 的 downstream，遵循 GPL-3.0-or-later，并保留上游 attribution。
- 第三方组件、firmware、stock images、binary artifacts 不被本项目 relicense；详见 `THIRD-PARTY-NOTICES.md`。

OpenDuo1 is not affiliated with, endorsed by or sponsored by Microsoft.
“Surface” and “Surface Duo” are trademarks of the Microsoft group of companies;
they are used here only to identify the target device.
