# Third-party notices and provenance

This repository integrates or refers to multiple upstream projects. Project-authored
OpenDuo1 integration is MIT-licensed, but third-party material remains under its own
license.

## OpenDuo upstream userspace

- Project: Andy1210/OpenDuo
- Use: device-independent compositor/shell/settings/system components staged into the rootfs.
- License: upstream licenses apply; the downstream UI repository preserves its upstream history and notices.

## iptsd

- Project: https://github.com/linux-surface/iptsd
- Use: userspace touch processing daemon for Surface touch HID devices.
- License: GPL-2.0-or-later according to upstream.
- Current repository state: the binary is intentionally not vendored in the public repository. The rootfs build flow must build/install it from upstream source or a distribution package before touch support can work.

## zam-plugins / ZaMaximX2

- Project: https://github.com/zamaudio/zam-plugins
- Use: ZaMaximX2 LADSPA limiter in the speaker tuning filter chain.
- License: GPL-2.0-or-later according to upstream.
- Current repository state: the binary is intentionally not vendored in the public repository. The rootfs build flow must build/install it from upstream source or a distribution package before the tuned speaker profile can work.

## Firmware and stock device data

This project must not redistribute private firmware, calibration data, device backups,
IMEI/serial-bearing partitions, or stock-proprietary blobs. Runtime firmware import
mechanisms must read required material from the user's own device or require the user
to obtain it through legitimate channels.

## WowType

WowType is optional third-party input-method software used in local experimentation.
It is not distributed by OpenDuo1. Do not copy its `.deb` or extracted proprietary files
into this repository or release artifacts.
