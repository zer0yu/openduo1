# Surface Duo 1 — hardware support matrix

Legend: **works** = verified on the real device with evidence · **partial** =
works with caveats listed · **planned** = not yet attempted/integrated ·
**won't** = confirmed unavailable.

Status originally recorded on 2026-11-20 and updated for public alpha on
2026-11-30. Current experimental installed kernel is `6.19.0-00114-stabcu`;
short UFS/native-GPU validation passed, but Waydroid, suspend/resume and
long-term stability remain open. Evidence was originally collected in the
private development workspace and is being progressively distilled into public docs.

## Core platform

| Item | Status | Notes |
|---|---|---|
| Kernel 6.19 | **works** | reproducible Docker build, duo-safety patches, CONFIG_NFT_LIMIT added (00093) |
| Boot path | **works** | persistent OpenDuo1 UEFI boot manager installed+verified 2026-11-24; tethered ABL `fastboot boot` remains a test/recovery path |
| Persistent rootfs | **works** | ext4 `linux` partition (~76 GiB), systemd, SSH; Android shrunk to 28 GiB |
| Safe exit to Android | **works** | `/dev/mem` write 0→0x0c264000 cold-boot; plain reboot is unsafe (documented) |
| Recovery | **works** | stock BMR package verified (sha256 + fingerprint match) |
| USB tethered net | **works** | usb0 169.254.66.1 static (networkd), ssh key-only; local break-glass credentials are owner-private and are not documented here |

## Displays and input

| Item | Status | Notes |
|---|---|---|
| Both AMOLED 1350×1800 | **works** | DSI-1 + DSI-2, msmdrmfb |
| Backlights | **works** | ae94000 + ae96000, both lit |
| duo-wc compositor | **works** | renders shell on both panels (bar/home/dock/ambient); screenshots captured |
| duo-shell | **works** | GTK4 layer-shell surfaces up on both outputs; OSK (squeekboard) verified |
| Touch (multitouch) | **works** | iptsd per hidraw (0C01→DSI-2, 0C02→DSI-1); ~2500 MT events/screen, no flicker |
| Touch→compositor | **works** | WL_OUTPUT + calibration via generated udev rules; user typed on OSK + drove Settings |
| Virtual stylus | disabled | ignored via udev for now |
| Hinge gap compensation | **partial** | `hinge_gap = off`; Duo 1 mask = **84 px** (Android `config_mainBuiltInHingeMaskWidth`, overlay `hinge-[1350,0,1434,1800]`); duo-wc constant patch queued |

## Sensors (SSC via SLPI)

| Item | Status | Notes |
|---|---|---|
| SLPI + FastRPC | **works** | /dev/fastrpc-sdsp, patched hexagonrpcd serving |
| Accelerometer | **works** | lsm6dso, streaming (iio-sensor-proxy + duo-posed) |
| Gyroscope | **works** | lsm6dso |
| Magnetometer | **works** | ak0991x |
| Ambient light | **works** | PA22A, live lux |
| Proximity | **works** | PA22A |
| Hall | **works** | ROHM |
| Hinge angle | **works** | Microsoft; smooth 0-154° sweep captured |
| Posture | **works** | Microsoft classifier; duo-posed decodes open/peek/compose/closed → duo-wc `set_posture`/`set_rotation` live |
| Rotation | **partial** | single accel (Duo 2 has two); accel-based rotation per upstream config |
| Auto-brightness | **works** | duo-brightness active on ALS |

## Wireless

| Item | Status | Notes |
|---|---|---|
| Wi-Fi | **works** | wpa_supplicant@wlan0 + `duo` in netdev + rfkill unblock; Settings UI lists 27 BSSes; factory MAC from persist |
| Wi-Fi join/internet | **works** | user joined via Settings; DHCP + internet ping verified |
| Bluetooth | **works** | qca/crbtfw21+crnv21 loaded, `QCA setup on UART completed`, factory BD_ADDR restored from persist |
| Modem | **partial** | remoteproc `modem` running; telephony stack not integrated |
| GNSS | **planned** | — |

## Power

| Item | Status | Notes |
|---|---|---|
| Battery gauges | **works** | dual bq27742, upower reports % |
| USB-C charging | **works** | pm8150b-charger + typec |
| Suspend | **broken** | s2idle instability documented in workspace `docs/drivers/power-suspend.md`; do not claim support |
| Auto-sleep policy | **disabled mitigation** | `duo2-autosleep.service` disabled as a live-crash mitigation until suspend is fixed |

## Audio

| Item | Status | Notes |
|---|---|---|
| ALSA card | **works** | `Surface-Duo` (sdm845, WCD934x + WSA8815) registered |
| UCM | **works** | linuxduobench UCM tree installed; HiFi + Speaker verbs exposed |
| PipeWire | **works** | real `Built-in Audio Speaker` sink + `Microphones` source; `duo_speaker_tuned` filter-chain (ZaMaximX2 LADSPA) |
| Speaker DSP tuning | **works** | ACDB-derived `avcs-topologies`/`speaker-copp`/`speaker-afe` generated on-device (region `b`); kernel logs `custom topologies (3436 bytes): 0` |
| Audible playback | **works** | user-verified audible speaker-test (2026-11-20, kernel 00092). Root cause of earlier silence: WSA8815 autosuspend cache-only window dropped DAPM's DAC/PA power-up writes (ASoC -16 on 0x311c/0x311b); DAPM recorded them on anyway → powered, streaming, silent. Fixed by duo1-speaker-dac (boot service + resume hook, linuxduobench script); kernel-side fix queued as series-local 0094 |
| Mic capture | **works** | PipeWire `HiFi__Mic` source records real audio (arecord + parecord verified on 00095, DMIC3+DMIC2). Root cause of earlier `EINVAL`: DT declared q6asmdai children out of order (dai@0,dai@2,dai@1) — index-based `sound-dai` resolution bound the MM2 link to the MM3 session; fixed in series-local 0096 |
| HDMI/DP audio | **partial** | plumbing in place: mm3 FE (PCM 1) → DISPLAY_PORT_RX BE → msm-dp hdmi-codec; `card0-DP-1` connector + `duo1-hdmi-audio` udev rule flips the DP mixer and loads a PipeWire sink on connect. AFE port start reaches the DSP but returns -22/-110 with no display attached (expected — `msm_dp_audio_prepare` gates on powered DP). Needs a real-display test |

## Firewall

| Item | Status | Notes |
|---|---|---|
| duo-firewall | **works** | full `inet duo_firewall` ruleset loaded since kernel 00093 (CONFIG_NFT_LIMIT) |

## Telephony & camera

| Item | Status | Notes |
|---|---|---|
| Calls/SMS/data | **planned** | telephony component not staged; linuxduobench `duo-modem` + qmapmux references exist |
| Cameras | **planned** | imx351 OOT driver exists in kernel series; not tested |
| Pen | **planned** | Duo 1 pen path differs from Duo 2; not investigated |

## Userland apps

| Item | Status | Notes |
|---|---|---|
| Firefox / Chromium | **works** | firefox-esr 153.7 + chromium 156 via apt (Wi-Fi internet live) |
| VS Code | **works** | official arm64 .deb installed |
| Clash Verge | **works** | v2.5.10 arm64 .deb installed |
| Ghostty | **works** | v1.4.0 community Debian trixie arm64 package installed |
| Google Chrome | **won't** | Google ships no arm64 Linux build; Chromium instead |

## Services status (last clean boot)

| Item | Status | Reason |
|---|---|---|
| duo1-touch.service | **works** | waits for BOTH hidraws (045E:0C01/0C02); 2 iptsd procs, correct DSI bindings |
| duo1-factory-addr | **works** | retries persist mount, runs before wpa_supplicant; Wi-Fi MAC restored |
| duo1-bt-addr | **works** | restores factory BD_ADDR from persist/.bt_nv.bin |
| duo1-speaker-tuning | **works** | oneshot ACDB → firmware blobs under /lib/firmware/qcom/sm8150/microsoft/ |
| duo1-speaker-dac | **works** | repairs WSA8815 DAC/PA power-up dropped in the cache-only window; runs at boot + after resume |
| duo1-hdmi-audio | **partial** | udev rule on `card0-DP-1` + boot service; sets DP mixer + loads `module-alsa-sink` on connect, unloads on disconnect. Verified script/udev/service paths on-device; real HDMI audio untested (no display attached) |
