#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# OpenDuo1 rootfs orchestrator — runs on the HOST. Stages the OpenDuo shared
# components (upstream scripts/lib/stage-components.sh), then builds the
# Debian trixie arm64 rootfs inside a privileged debian:trixie arm64 container
# (native on Apple Silicon — no qemu). Output:
#   repositories/OpenDuo1/out/duo1-rootfs-<date>.tar.gz  (+ hashes.txt)
# The tarball is untarred onto the phone's `linux` partition (sda7, ext4).
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
PROJ=$(cd "$SCRIPT_DIR/.." && pwd)

workspace_root() {
    if [ -n "${OPENDUO1_WORKSPACE_ROOT:-}" ]; then
        (cd "$OPENDUO1_WORKSPACE_ROOT" && pwd)
        return
    fi
    local d=$PROJ
    while [ "$d" != / ]; do
        if [ -f "$d/AGENTS.md" ] && [ -d "$d/state" ] && [ -d "$d/references" ]; then
            printf '%s\n' "$d"
            return
        fi
        d=$(dirname "$d")
    done
    echo "OPENDUO1_WORKSPACE_ROOT is not set and no workspace root marker was found" >&2
    exit 2
}

WS=$(workspace_root)
UP=${OPENDUO1_UPSTREAM_ROOT:-$WS/references/OpenDuo-upstream}
COMP=$PROJ/out/components-staged
OUT=$PROJ/out
SSH_KEY=${OPENDUO1_SSH_KEY:-$HOME/.ssh/openduo1_ed25519}
SSH_PUB=${OPENDUO1_SSH_PUBLIC_KEY:-$SSH_KEY.pub}

[ -d "$UP" ] || { echo "missing OpenDuo upstream reference: $UP" >&2; exit 2; }
[ -r "$SSH_PUB" ] || { echo "missing SSH public key: set OPENDUO1_SSH_PUBLIC_KEY or install $SSH_PUB" >&2; exit 2; }
mkdir -p "$COMP" "$OUT"
# the root tree must live on a native Linux fs (debootstrap tar fails on
# macOS bind mounts): a named docker volume, reusable across runs.
docker volume inspect duo1-rootfs > /dev/null 2>&1 || docker volume create duo1-rootfs > /dev/null

echo "== staging components (upstream stage-components.sh)"
# device-agnostic set only: no touch (duo2-touchd), telephony, android,
# homecrypt, nibfair, plymouth, stock — see devices/surface-duo1/README.md
"$UP/scripts/lib/stage-components.sh" "$COMP" \
    duo-wc duo-shell duo-apps duo-settings duo-screencast \
    battery power maint hotspot firewall devmode sensors
ls "$COMP"

echo "== building rootfs in debian:trixie arm64 (native) — PROFILE=${PROFILE:-dev}"
docker run --rm --privileged --platform linux/arm64 \
    -e R=/rootfs -e MODULES=/inputs/modules-6.19.tar.gz \
    -e KEYS=/keys/authorized_keys -e STAGED=/components \
    -e "PROFILE=${PROFILE:-dev}" \
    -v "duo1-rootfs:/rootfs" \
    -v "$WS/build/artifacts:/inputs:ro" \
    -v "$SSH_PUB:/keys/authorized_keys:ro" \
    -v "$COMP:/components:ro" \
    -v "$PROJ/devices/surface-duo1/overlay:/overlay:ro" \
    -v "$PROJ/rootfs/stages.sh:/stages.sh:ro" \
    -v "$OUT:/out" \
    debian:trixie bash -c 'apt-get -q update && apt-get -q -y --no-install-recommends install debootstrap > /dev/null && bash /stages.sh' 2>&1 | tee "$OUT/rootfs-build.log"
echo "== done: $OUT"
