# Binary artifact placement policy

Decision date: 2026-11-25.

Device-functional binaries that are legitimately distributable belong in the
repository/layer that uses them. For Surface Duo 1 system integration that is
normally `devices/surface-duo1/overlay/` in this repository:

- `usr/bin/iptsd` — touch/pens userspace daemon binary currently used by the
  device overlay.
- `usr/lib/ladspa/ZaMaximX2-ladspa.so` — audio DSP plugin currently used by
  the device audio path.

These files are therefore in the correct functional directories. Placement is
not license clearance: provenance, upstream source, copyright and
redistribution terms still require review before public distribution. Do not
move them into the UI or boot repositories.

WowType is different: it is optional third-party input-method software, not a
required hardware-enablement binary, and remains non-distributed/quarantined.
