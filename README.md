# OpenDuo1 — Mainline Linux for Surface Duo 1

**English** · [简体中文](README.zh-CN.md)

Run mainline Linux, Debian 13 arm64 and the duo-wc dual-screen desktop on the
Microsoft **Surface Duo 1** (`epsilon`, SM8150 / Snapdragon 855).

> ⚠️ **Experimental alpha.** The device boots into a real Debian desktop and
> several core hardware paths have device evidence, but suspend/resume,
> Waydroid, long-term kernel stability, external display and the peripheral
> matrix are still incomplete. This project is for developers, testers and
> mainline-Linux enthusiasts — not a stable daily-driver installation yet.

[![License: MIT](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)
[![Status](https://img.shields.io/badge/status-experimental%20alpha-orange.svg)](HARDWARE.md)
[![Kernel](https://img.shields.io/badge/kernel-6.19%20%E2%86%92%207.4%20planned-blue.svg)](https://github.com/zer0yu/linux-sm8150-epsilon)

## Screenshots

### Mobile Mode

![OpenDuo1 Mobile Mode on both panels](docs/images/mobile-mode-dual.webp)

Mobile Mode keeps both internal panels in the touch-first shell: status,
home surfaces, application icons and the Dock remain mobile-oriented.

### Laptop Mode

![OpenDuo1 Laptop Mode desktop and Input Deck](docs/images/laptop-mode-dual.webp)

Laptop Mode can present a desktop surface with Launcher/Dock on one side and
a conditional virtual Input Deck — full keyboard plus touchpad — on the other.
When a real physical keyboard is present, the intended adaptive design is to
promote both internal panels to normal desktop outputs instead of keeping the
virtual deck.

### Control Center

![OpenDuo1 desktop Control Center](docs/images/control-center.webp)

The desktop shell includes a Control Center/detail-surface model. The network
identifier area visible in the source evidence was already redacted.

Screenshot provenance and capture notes are in
[`docs/images/README.md`](docs/images/README.md).

## Why this project exists

Surface Duo 1 is unusual hardware: two AMOLED panels, a hinge/posture pipeline,
mobile power management and a boot chain designed around Android. OpenDuo1
tries to support it in a maintainable way:

- fix hardware problems in the kernel, device tree and standard userspace layers;
- keep compositor/shell interaction policy separate from kernel workarounds;
- concentrate device-specific integration in `devices/surface-duo1/`;
- preserve provenance so useful work can be upstreamed later;
- document broken paths honestly instead of hiding them behind demos.

## Repository map

| Repository | Role | License |
|---|---|---|
| [`openduo1`](https://github.com/zer0yu/openduo1) | Main documentation, Debian rootfs, device overlay and system integration | MIT for project-authored work |
| [`linux-sm8150-epsilon`](https://github.com/zer0yu/linux-sm8150-epsilon) | Kernel patch series, config fragments and packaging metadata | GPL-2.0-only |
| [`openduo1-ui`](https://github.com/zer0yu/openduo1-ui) | duo-wc, duo-shell and settings downstream for Duo 1 | GPL-3.0-or-later |
| [`openduo1-boot`](https://github.com/zer0yu/openduo1-boot) | UEFI boot manager, boot-chain integration and rollback tooling | MIT for project-authored work |

This repository is both the project front door and the rootfs/system-integration
repository.

## Current hardware status

The complete matrix is in [`HARDWARE.md`](HARDWARE.md). High-level summary:

✅ works · 🟡 partial · ❌ not working/not integrated · ⚠️ major stability caveat

| Area | Status | Notes |
|---|---|---|
| Persistent Debian rootfs | ✅ | Debian 13 arm64, systemd, ext4 Linux partition |
| Dual internal AMOLED panels | ✅ | DSI-1/DSI-2 initialize and drive the desktop |
| Hybrid Android/Linux boot path | ✅ | Device-verified development install; lid-open Linux path, lid-closed stock Android |
| Touch | ✅ | Dual-panel multitouch validated through the HID/iptsd path |
| Wi-Fi | ✅ | Scan/connect/DHCP/internet path validated |
| Audio speaker/microphone | ✅ | UCM, PipeWire and capture paths have device evidence |
| Sensors / hinge / posture | ✅ | Core sensor pipeline validated; behavior details still need regression tests |
| duo-wc / duo-shell desktop | 🟡 | Runs on device; Dock, gestures and adaptive input remain active work |
| Physical keyboard/mouse matrix | 🟡 | Partially validated; full USB/Bluetooth/dock matrix incomplete |
| GPU / Freedreno | 🟡 | Short native GPU validation passed; long-term and Waydroid paths unstable |
| External DisplayPort output | 🟡 | Some evidence exists; complete hotplug/audio/desktop matrix unfinished |
| Waydroid | ⚠️ | Integrated but app launch can wedge the system on the current experimental kernel |
| Suspend/resume | ❌ | Broken; keep autosleep disabled |
| Modem/calls/SMS/mobile data | ❌ | Not integrated |
| Cameras / GNSS | ❌ | Not integrated or not validated |
| Long-term stability | ⚠️ | `stabcu` passed short tests; runtime wedges are not proven fixed |

## Installation status

There is **no end-user release image yet**. The public repositories are source
and documentation snapshots. Do not flash scripts or fragments blindly: boot
and partition operations can erase data or make the device unbootable.

Planned documentation entry points:

- `docs/FLASHING.md` — installation and required backups;
- `docs/BUILD.md` — reproducible component builds;
- `docs/RECOVERY.md` — rollback and stock Android recovery;
- `docs/DEBUGGING.md` — SSH, serial and evidence collection.

Before any device write, read the safety rules in
[`openduo1-boot`](https://github.com/zer0yu/openduo1-boot).

## Build overview

A complete system combines four components:

1. kernel image/modules/DTB from `linux-sm8150-epsilon`;
2. compositor/shell/settings from `openduo1-ui`;
3. boot-manager integration from `openduo1-boot`;
4. Debian userspace, overlays and services from this repository.

The rootfs entry point is currently:

```sh
rootfs/build-rootfs.sh
```

It is not yet a self-contained public build: kernel modules, UI components,
credentials and container inputs still need a reproducible release flow.

## Known major issues

1. `s2idle` suspend/resume is broken.
2. Waydroid application launch can wedge the system.
3. `6.19.0-00114-stabcu` is an experimental short-validated kernel, not a stable release.
4. The compositor bottom-edge gesture zone can conflict with the desktop Dock.
5. Manual OSK and the input-method environment are incomplete.
6. Physical USB/Bluetooth peripheral coverage is incomplete.
7. The Linux 7.4 forward-port has not started beyond preparation work.

## Contributing

Issues, hardware test reports, upstream patch review, documentation fixes and
build reproduction notes are welcome.

Please do not attach unredacted journals, serial numbers, IMEI, MAC addresses,
Wi-Fi names, credentials, calibration data or device backups. The most useful
report is: exact commit/tag, minimal reproduction steps, relevant log excerpts
and a clear separation of boot/kernel/rootfs/UI layers.

## License and attribution

- Project-authored integration code, configuration, scripts and documentation in
  this repository: MIT; see `LICENSE` and `LICENSE-SCOPE.md`.
- Kernel patches: GPL-2.0-only in `linux-sm8150-epsilon`.
- UI downstream: GPL-3.0-or-later, preserving Andy1210/OpenDuo attribution.
- Third-party firmware, stock images and artifacts retain their own licenses;
  see `THIRD-PARTY-NOTICES.md`.

OpenDuo1 is not affiliated with, endorsed by or sponsored by Microsoft.
“Surface” and “Surface Duo” are trademarks of the Microsoft group of companies;
they are used here only to identify the target device.
