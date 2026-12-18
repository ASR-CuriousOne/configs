#!/usr/bin/env bash
# Keep Wi-Fi on when the lid opens (HP OMEN 16-xd0xxx). Run once with sudo.
# The firmware sometimes sends a fake airplane-mode key (scancode d7) on lid
# open and the kernel turns Wi-Fi off; this ignores that key. The real
# airplane-mode key probably sends the same code: use `nmcli radio wifi off`.
# Undo: sudo ./lid-wifi.sh --remove
set -euo pipefail
HWDB=/etc/udev/hwdb.d/90-omen-lid-wlan.hwdb
[ "$(id -u)" = 0 ] || { echo "run with sudo: sudo $0 $*" >&2; exit 1; }

if [ "${1-}" = --remove ]; then
    rm -f "$HWDB"
    systemd-hwdb update
    echo "removed (the key works again after a reboot)"
    exit 0
fi

# Only matches this laptop model, so it does nothing on other machines.
cat > "$HWDB" <<'R'
# OMEN 16-xd0xxx firmware sends a phantom WLAN key (scancode d7) on lid open,
# which makes the kernel rfkill handler toggle Wi-Fi off. Ignore that key.
evdev:atkbd:dmi:bvn*:bvr*:bd*:svnHP:pnOMENbyHPGamingLaptop16-xd0xxx:*
 KEYBOARD_KEY_d7=unknown
R
systemd-hwdb update
udevadm trigger --action=change --subsystem-match=input
udevadm settle
echo "installed $HWDB"
