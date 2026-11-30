#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-or-later
# OpenDuo1 rootfs stages — runs INSIDE a privileged debian:trixie arm64
# container (native on Apple Silicon, no qemu). Nothing here touches a phone.
#   env: R=<root tree> K=<kernel build dir> KEYS=<authorized_keys> STAGED=<staged dir>
# Stages are marked in $R/.duo1-stage-* so a failed run resumes.
set -e
export DEBIAN_FRONTEND=noninteractive LANG=C
R=${R:?} MODULES=${MODULES:?} KEYS=${KEYS:?} STAGED=${STAGED:?}
# PROFILE=dev (default): developer key for duo/duoadmin, NOPASSWD sudoers
# drop-in for the admin account, sshd + Developer mode on.
# PROFILE=release: none of those — no dev keys, no NOPASSWD, sshd off,
# devmode off. See rootfs-provisioning/reports/rootfs/02-*.
PROFILE=${PROFILE:-dev}
stage() { [ -f "$R/.duo1-stage-$1" ]; }
done_() { touch "$R/.duo1-stage-$1"; echo "== stage $1 done"; }

if ! stage base; then
    debootstrap --arch=arm64 --variant=minbase \
        --include=systemd-sysv,udev,dbus,kmod,ca-certificates,apt-utils,locales \
        trixie "$R" http://deb.debian.org/debian > /root/debootstrap.log 2>&1 \
        || { tail -5 /root/debootstrap.log; exit 1; }
    done_ base
fi
cat > "$R/etc/apt/sources.list" <<EOF
deb http://deb.debian.org/debian trixie main contrib non-free non-free-firmware
deb http://deb.debian.org/debian trixie-updates main contrib non-free non-free-firmware
deb http://security.debian.org/debian-security trixie-security main contrib non-free non-free-firmware
deb http://deb.debian.org/debian trixie-backports main contrib non-free non-free-firmware
EOF
mnt() { for m in proc sys dev dev/pts; do mountpoint -q "$R/$m" || mount --bind "/$m" "$R/$m"; done; }
umnt() { for m in dev/pts dev sys proc; do umount -l "$R/$m" 2>/dev/null || true; done; }
trap umnt EXIT; mnt
printf '#!/bin/sh\nexit 101\n' > "$R/usr/sbin/policy-rc.d"; chmod 755 "$R/usr/sbin/policy-rc.d"
rm -f "$R/etc/resolv.conf"; cp /etc/resolv.conf "$R/etc/resolv.conf"
printf 'Dpkg::Options { "--force-confdef"; "--force-confold"; };\n' > "$R/etc/apt/apt.conf.d/90duo-confold"

if ! stage packages; then
    chroot "$R" apt-get -q update > /dev/null
    # base system (OpenDuo rootfs/Dockerfile, Duo-1 trim: no systemd-boot, no
    # pciutils, no cameras/telephony/waydroid/browsers/gnome-suite yet)
    chroot "$R" apt-get -q -y --no-install-recommends install \
        systemd-resolved systemd-timesyncd iproute2 iputils-ping iw wpasupplicant wireless-regdb \
        bluez upower openssh-server sudo less nano qrtr-tools tqftpserv rmtfs \
        libprotobuf-c1 polkitd python3 evtest usbutils e2fsprogs dosfstools parted libinput-tools \
        > /root/apt-base.log 2>&1 || { tail -8 /root/apt-base.log; exit 1; }
    # desktop: duo-wc runtime + duo-shell's GTK4/layer-shell side
    chroot "$R" apt-get -q -y --no-install-recommends install \
        seatd libseat1 libdisplay-info2 foot xwayland \
        libgl1-mesa-dri libegl-mesa0 kmscube mesa-utils evemu-tools wev libqmi-utils \
        python3-gi python3-gi-cairo python3-cairo python3-cffi-backend python3-pywayland \
        gir1.2-gtk-4.0 gir1.2-gtk4layershell-1.0 libgtk4-layer-shell0 gir1.2-graphene-1.0 \
        gir1.2-pango-1.0 gir1.2-gdkpixbuf-2.0 gir1.2-adw-1 librsvg2-common \
        squeekboard phosh-osk-stub libpresage-data \
        dconf-gsettings-backend dconf-cli adwaita-icon-theme \
        dbus-daemon dbus-user-session at-spi2-core libglib2.0-bin libnotify-bin wayland-protocols \
        xdg-desktop-portal xdg-desktop-portal-gtk grim gnome-text-editor wayland-utils \
        fonts-cantarell fonts-noto-color-emoji sound-theme-freedesktop \
        > /root/apt-desktop.log 2>&1 || { tail -8 /root/apt-desktop.log; exit 1; }
    # audio + misc services
    chroot "$R" apt-get -q -y --no-install-recommends install \
        alsa-utils alsa-ucm-conf pipewire pipewire-pulse pipewire-alsa wireplumber \
        libspa-0.2-bluetooth pulseaudio-utils rtkit \
        hostapd geoclue-2.0 rsync gdisk nftables iio-sensor-proxy \
        > /root/apt-misc.log 2>&1 || { tail -8 /root/apt-misc.log; exit 1; }
    # Wi-Fi firmware: only WCN3990 firmware-5.bin out of firmware-atheros
    # (the generic board-2.bin crashes this device — verified on bench);
    # plus the WCN3990 Bluetooth pair (crbtfw21/crnv21) the UART setup needs.
    chroot "$R" sh -c 'cd /tmp && rm -rf fwa && mkdir fwa && cd fwa && apt-get -q download firmware-atheros > /dev/null 2>&1 &&
        dpkg-deb -x firmware-atheros_*.deb x && mkdir -p /lib/firmware/ath10k/WCN3990/hw1.0 /lib/firmware/qca &&
        cp x/usr/lib/firmware/ath10k/WCN3990/hw1.0/firmware-5.bin* /lib/firmware/ath10k/WCN3990/hw1.0/ &&
        cp x/usr/lib/firmware/qca/crbtfw21.tlv x/usr/lib/firmware/qca/crnv21.bin /lib/firmware/qca/ &&
        rm -rf /lib/firmware/ath10k/WCN3990/hw1.0/board-2.bin* /tmp/fwa' || echo "WARNING: firmware-5.bin fetch failed (offline?)"
    done_ packages
fi

if ! stage modules; then
    # our 6.19 module set (build/artifacts/modules-6.19.tar.gz, strip already
    # applied by the kernel build)
    # NOTE: the tarball's `lib/` entry is a real dir — extracting straight
    # into $R would clobber the usrmerge /lib -> usr/lib symlink.
    mkdir -p /tmp/modx
    tar -xzf "$MODULES" -C /tmp/modx
    mkdir -p "$R/usr/lib/modules"
    cp -a /tmp/modx/lib/modules/. "$R/usr/lib/modules/"
    rm -rf /tmp/modx
    REL=$(basename "$R"/usr/lib/modules/*/); REL=${REL##*/}
    rm -f "$R/lib/modules/$REL/build" "$R/lib/modules/$REL/source"
    chroot "$R" depmod "$REL"
    echo "modules: $(find "$R/lib/modules/$REL" -name '*.ko*' | wc -l) for $REL"; done_ modules
fi

if ! stage users; then
    # must exist BEFORE components: their installers usermod -aG / chown to it
    chroot "$R" useradd -m -s /bin/bash -G video,render,input,audio,netdev,sudo duo
    chroot "$R" useradd -m -s /bin/bash -G sudo duoadmin
    chroot "$R" usermod -L duo; chroot "$R" usermod -L duoadmin
    # root keeps its UID 0 identity but ships locked: remote access is
    # public-key only via the normal users, and a local break-glass
    # password is set by the owner interactively — never by this script.
    chroot "$R" usermod -L root
    # duo's user manager must run from boot (upstream session reads
    # /run/user/UID for the bus + pipewire/pulse sockets); without linger
    # that dir never exists and the session falls back to a private bus.
    mkdir -p "$R/var/lib/systemd/linger"; touch "$R/var/lib/systemd/linger/duo"
    done_ users
fi

if ! stage components; then
    # OpenDuo shared components (device-agnostic install-files.sh scripts).
    # USER = the GUI user (created in stage finalize, but installers only use
    # the name). Components needing no user: duo-screencast, firewall, sensors.
    mkdir -p "$R/tmp/comp"
    mountpoint -q "$R/tmp/comp" || mount --bind "$STAGED" "$R/tmp/comp"
    for c in duo-wc duo-shell duo-apps duo-settings duo-screencast battery power maint hotspot firewall devmode sensors; do
        d=$STAGED/$c
        [ -d "$d" ] || { echo "component $c not staged"; exit 1; }
        case $c in
            duo-screencast|firewall|sensors)
                chroot "$R" sh -c "cd /tmp/comp/$c && sh install-files.sh" ;;
            devmode)
                # its installer keys /etc/duo-devmode.conf (+sshd enable) off
                # DEVELOPER_MODE; on for the dev image, off for release.
                DMODE=off; [ "$PROFILE" = dev ] && DMODE=on
                chroot "$R" sh -c "cd /tmp/comp/$c && DEVELOPER_MODE=$DMODE sh install-files.sh duo" ;;
            *)
                chroot "$R" sh -c "cd /tmp/comp/$c && sh install-files.sh duo" ;;
        esac
        echo "  $c installed"
    done
    umount -l "$R/tmp/comp" || true
    done_ components
fi

if ! stage overlay && [ -d /overlay ]; then
    tar -C /overlay -cf - . | tar -C "$R" -xf -
    done_ overlay
fi

# resolv.conf above is the build container's (needed for apt in chroot); the
# shipped rootfs must resolve through systemd-resolved instead.
if ! stage resolvconf; then
    ln -sf /run/systemd/resolve/stub-resolv.conf "$R/etc/resolv.conf"
    done_ resolvconf
fi

if ! stage finalize; then
    echo "duo1" > "$R/etc/hostname"
    echo "en_US.UTF-8 UTF-8" > "$R/etc/locale.gen"
    chroot "$R" locale-gen > /dev/null
    rm -f "$R/etc/localtime"; ln -sf /usr/share/zoneinfo/Etc/UTC "$R/etc/localtime"
    if [ "$PROFILE" = dev ]; then
        # dev image: the shared dev *public* key for the normal users only.
        # root gets no authorized_keys — PermitRootLogin no means none is
        # ever used, and none ships in the image.
        for u in duo duoadmin; do
            install -m 0700 -d "$R/home/$u/.ssh"
            install -m 0600 "$KEYS" "$R/home/$u/.ssh/authorized_keys"
            chroot "$R" chown -R "$u:$u" "/home/$u/.ssh"
        done
        # the dev-only NOPASSWD drop-in comes from the overlay; enforce mode.
        [ -f "$R/etc/sudoers.d/90-openduo1-development" ] && chmod 0440 "$R/etc/sudoers.d/90-openduo1-development"
        printf '# Developer mode (dev image).\ndeveloper_mode = on\nusb_network = on\n' > "$R/etc/duo-devmode.conf"
    else
        # release image: no developer credentials, no remote-debug paths.
        rm -rf "$R"/root/.ssh "$R"/home/*/.ssh
        rm -f "$R/etc/sudoers.d/90-openduo1-development"
        printf '# Developer mode (release image).\ndeveloper_mode = off\nusb_network = off\n' > "$R/etc/duo-devmode.conf"
    fi
    # services (systemctl enable inside chroot works: policy-rc.d only blocks starts)
    chroot "$R" sh -c 'for s in duo-wc.service duo-posed.service duo-brightness.service \
        seatd.service ssh.service systemd-networkd.service systemd-resolved.service \
        bluetooth.service duo1-stock-import.service duo1-speaker-tuning.service duo1-remoteproc.service duo1-touch.service \
        duo1-sensors.service duo1-bt-addr.service duo1-factory-addr.service wpa_supplicant@wlan0.service duo-firewall.service \
        systemd-time-wait-sync.service; do systemctl enable $s 2>/dev/null && echo "en $s" || echo "MISS $s"; done'
    # release: remote debugging is off by default (devmode off + no sshd).
    [ "$PROFILE" = dev ] || chroot "$R" systemctl disable ssh.service 2>/dev/null || true
    # root partition: the initramfs mounted it already; tell systemd to fsck+remount
    chroot "$R" systemctl disable wpa_supplicant.service 2>/dev/null; chmod 600 "$R/etc/wpa_supplicant/wpa_supplicant-wlan0.conf" 2>/dev/null; grep -q " / ext4" "$R/etc/fstab" || printf '/dev/disk/by-partlabel/linux / ext4 noatime,x-systemd.device-timeout=15 0 1\n' >> "$R/etc/fstab"
    rm -f "$R/usr/sbin/policy-rc.d"
    : > "$R/etc/machine-id"   # systemd regenerates on first boot
    done_ finalize
fi

if ! stage pack; then
    umnt   # the proc/sys/dev bind mounts must not be in the tarball
    # ssh host keys must be unique per device: Debian's sshd-keygen.service
    # (ConditionFirstBoot, Before=ssh.service, already enabled) regenerates
    # them on first boot — never ship them in an image.
    rm -f "$R"/etc/ssh/ssh_host_*
    rm -rf "$R/var/cache/apt" "$R/var/lib/apt/lists"/* "$R/tmp/*" "$R/var/log/apt"/* 2>/dev/null || true
    mkdir -p /out
    # build markers stay on the volume for resume but never ship in the image
    tar -C "$R" --exclude='./.duo1-stage-*' --numeric-owner -cf - . | gzip -1 > "/out/duo1-rootfs-${PROFILE}-$(date +%Y%m%d).tar.gz"
    (cd /out && sha256sum duo1-rootfs-*.tar.gz | tee hashes.txt)
    du -sh "$R"; ls -lh /out/
    done_ pack
fi
