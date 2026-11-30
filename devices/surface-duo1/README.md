# Surface Duo 1 (SM8150 / `epsilon`) — device adapter

Hardware status for OpenDuo1 on the Microsoft Surface Duo 1 (duo / duo-att,
Snapdragon 855, 2x AMOLED 1350x1800, hinge posture sensor, HID-over-SPI
touch, WCN3990 Wi-Fi/BT, SDX55-class modem).

Status claims only what ran on the real device. Kernel:
`../../../linux-sm8150-epsilon` — Linux v6.19 + linuxduobench duo-safety
series (92 patches), ABL `fastboot boot` (RAM only).

| Subsystem | State | Evidence / note |
|---|---|---|
| Boot (ABL RAM) | works | 2026-11-19: `fastboot boot` image → kernel 6.19.0-00092 up, no writes |
| USB net + SSH | works | RNDIS 169.254.66.1, dropbear |
| Left panel (DSI-1) | works | connected, console rendered (fb0 capture) |
| Right panel (DSI-2) | works | connected, backlight on; per-panel content TBD |
| Backlight x2 | works | ae94000/ae96000.dsi.0, 1023 steps |
| Touch (HID-over-SPI) | works | 2 hidraws (0C01 right/0C02 left), iptsd x2 → MT verified both screens (user test) |
| Keys | enumerated | gpio-keys up |
| UFS storage | works RO | GPT read; super/vendor mapped read-only |
| Wi-Fi (ath10k WCN3990) | works | wlan0, api 5, 18-BSS scan verified 2026-11-19 |
| Bluetooth (hci_qca) | enumerated | hci0 up, addr from own persist, bluetoothd; not functionally tested |
| ADSP | works | up + APR audio svcs (vendor_sector fix) |
| SLPI (sensor DSP) | works | slpi up; fastrpc-sdsp + patched hexagonrpcd + libssc 0.4.4 live |
| Audio (WCD934x/WSA881x) | card registers | ALSA "Surface-Duo" exists; I/O paths untested |
| Hinge/posture events | works | hinge live 0-132° (sweep-verified); posture enums 0=closed/2@34°/3=open; accel/gyro/mag/ALS/prox/hall all open — docs/drivers/sensors.md |
| Cameras | off | imx351 module not built (by design, later) |
| GNSS | not tested | — |
| Battery/charging | works | bq27742 x2 + pm8150b-charger + typec live |
| Sleep/suspend | not tested | disabled in bench cmdline |

## Adapter contents

- `device.conf` — verified hardware facts (sources of truth for ports)
- `duo-wc.conf` — compositor config for Duo 1 panels (draft; hinge gap TBD)

## Shared vs adapted (from OpenDuo docs/DEVICES.md proposal)

Shared as-is (planned): compositor `duo-wc`, `duo-shell`, `duo-settings`,
duo-screencast, posture/brightness policy, keyboard, hotspot/firewall/
homecrypt/maint/devmode, most telephony, helper scripts.

Adapted for SM8150 (this dir + separate repos): kernel series, firmware
recipe (`qcom/sm8150/microsoft/`, WCN3990), touch runtime (iptsd on HID
045E:0C01 — no libsurfacetouch), sensor registry from own dsp/vendor,
UCM2 audio routes, udev glue names, ABL boot path (no UEFI/ESP/systemd-boot),
power/battery quirks, no pen stack (Duo 1 pen differs), no Duo 2 camera
tables.

> Public alpha note: the vendored aarch64 `iptsd` and `ZaMaximX2` binaries used
> during early private bring-up are intentionally not redistributed here. Build or
> install them from their upstream projects before expecting touch and tuned
> speaker output from this overlay.
