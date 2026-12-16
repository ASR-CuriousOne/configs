#!/usr/bin/env bash
# Install the omen_kbd keyboard-backlight driver system-wide (run with sudo).
#   - DKMS: rebuilt automatically for every new kernel
#   - loaded at boot (modules-load.d)
#   - udev rule: members of group "wheel" may set colours without sudo
# Undo: sudo ./install.sh --remove
set -euo pipefail
NAME=omen-kbd VER=1.0
SRC=/usr/src/$NAME-$VER
HERE=$(cd "$(dirname "$0")" && pwd)
[ "$(id -u)" = 0 ] || { echo "run with sudo: sudo $0 $*" >&2; exit 1; }

remove() {
    modprobe -r omen_kbd 2>/dev/null || rmmod omen_kbd 2>/dev/null || true
    dkms remove -m $NAME -v $VER --all 2>/dev/null || true
    rm -rf "$SRC" /etc/modules-load.d/omen-kbd.conf /etc/udev/rules.d/90-omen-kbd.rules
}

if [ "${1-}" = --remove ]; then remove; echo "removed"; exit 0; fi

# Only HP laptops have this firmware interface; stop before installing anything.
GUID=5FB7F034-2C63-45E9-BE91-3D44E2C707E4
if ! ls /sys/bus/wmi/devices/ 2>/dev/null | grep -qi "^$GUID"; then
    echo "no HP BIOS WMI interface found: this is not an OMEN/Victus laptop; nothing installed" >&2
    exit 1
fi
for need in dkms make; do
    command -v $need >/dev/null || { echo "missing $need (sudo pacman -S dkms base-devel linux-headers)" >&2; exit 1; }
done

remove                                   # clean re-install
mkdir -p "$SRC"
cp "$HERE"/driver/{omen_kbd.c,Makefile,dkms.conf} "$SRC"/
dkms install -m $NAME -v $VER
echo omen_kbd > /etc/modules-load.d/omen-kbd.conf
cat > /etc/udev/rules.d/90-omen-kbd.rules <<'RULE'
# Let group wheel write keyboard colours without sudo.
ACTION=="add", SUBSYSTEM=="platform", KERNEL=="omen-kbd", RUN+="/bin/sh -c 'cd /sys%p && chgrp wheel zones zone0 zone1 zone2 zone3 brightness && chmod g+w zones zone0 zone1 zone2 zone3 brightness'"
RULE
udevadm control --reload
if ! modprobe omen_kbd; then
    # e.g. an HP laptop without a four-zone keyboard: the driver refuses to load
    remove
    echo "the driver would not load (see: journalctl -k | grep omen_kbd); nothing left installed" >&2
    exit 1
fi
echo "installed: $(cat /sys/devices/platform/omen-kbd/zones)"
