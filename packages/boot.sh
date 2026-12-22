#!/usr/bin/env bash
# Start faster, without failed services. Run once with sudo.
#   - nothing waits for the network at boot (Docker used to, about 8 s)
#   - PostgreSQL no longer starts by itself (used through containers; data stays)
#   - wifi-rfkill-fix no longer fails: it set up the Wi-Fi card before it existed,
#     which NetworkManager does anyway
#   - GRUB: a command pasted into the kernel options goes; the menu waits 2 s
#     instead of 5, if it starts Linux by default
# The GRUB menu is edited, not rebuilt, so its entries and default stay the same.
# Undo: sudo ./boot.sh --remove
set -euo pipefail
ROOT=${ROOT-}                                       # another folder, to try it on copies
DEFAULTS=$ROOT/etc/default/grub
MENU=$ROOT/boot/grub/grub.cfg
WIFI=$ROOT/etc/systemd/system/wifi-rfkill-fix.service
KEPT=.before-boot-sh                                # the originals, next to each file
PASTED=' *sudo grub-mkconfig -o /boot/grub/grub\.cfg'
[ -n "$ROOT" ] || [ "$(id -u)" = 0 ] || { echo "run with sudo: sudo $0 $*" >&2; exit 1; }

sys() { if [ -n "$ROOT" ]; then echo "(would run) systemctl $*"; else systemctl "$@"; fi; }
has() { [ -n "$ROOT" ] || systemctl cat "$1" >/dev/null 2>&1; }
keep() { [ -e "$1$KEPT" ] || cp -p "$1" "$1$KEPT"; }

if [ "${1-}" = --remove ]; then
    for file in "$DEFAULTS" "$MENU" "$WIFI"; do
        [ -e "$file$KEPT" ] && mv "$file$KEPT" "$file" && echo "restored $file"
    done
    sys daemon-reload
    has NetworkManager-wait-online.service && sys enable NetworkManager-wait-online.service
    has postgresql.service && sys enable postgresql.service
    exit 0
fi

# ── services ─────────────────────────────────────────────────────────────────
has NetworkManager-wait-online.service && sys disable NetworkManager-wait-online.service
if has postgresql.service; then
    sys disable postgresql.service
    sys reset-failed postgresql.service || true
fi
if [ -e "$WIFI" ]; then
    keep "$WIFI"
    sed -i '\#^ExecStart=.*/ip link set wlo1 up$#d' "$WIFI"
    sys daemon-reload
    sys restart wifi-rfkill-fix.service
fi

# ── GRUB ─────────────────────────────────────────────────────────────────────
[ -e "$MENU" ] || exit 0
new=$(mktemp "$MENU.XXXXXX")
trap 'rm -f "$new"' EXIT
sed "/^[[:space:]]*linux/s#$PASTED##" "$MENU" >"$new"

# what the menu starts by itself: the default is a position, counted from 0
default=$(sed -nE 's/^[[:space:]]*set default="?([0-9]+)"?$/\1/p' "$new" | tail -n 1)
entries=$(sed -nE "s/^(menuentry|submenu) '([^']*)'.*/\2/p" "$new")
name=$(sed -n "$((${default:-0} + 1))p" <<<"$entries")
quick=
case $name in
    *Arch*|*Linux*) quick=1; sed -i -E 's/^([[:space:]]*set timeout=)5$/\12/' "$new" ;;
esac

grub-script-check "$new"                            # stops here if the menu is broken
keep "$MENU"; keep "$DEFAULTS"
chmod --reference="$MENU" "$new"
mv "$new" "$MENU"
sed -i "/^GRUB_CMDLINE/s#$PASTED##" "$DEFAULTS"
[ -z "$quick" ] || sed -i 's/^GRUB_TIMEOUT=5$/GRUB_TIMEOUT=2/' "$DEFAULTS"
sync

echo
echo "GRUB menu:"
nl -v 0 -w 3 -s '  ' <<<"$entries"
echo "starts by itself: ${name:-unknown (default ${default:-not a number})}"
[ -n "$quick" ] || echo "menu wait left at 5 s, because that isn't Linux"
