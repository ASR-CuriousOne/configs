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
modprobe omen_kbd
echo "installed: $(cat /sys/devices/platform/omen-kbd/zones)"
