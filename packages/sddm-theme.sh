#!/usr/bin/env bash
# Install the login screen that matches the lock screen (apps/sddm) and select
# it. Run with sudo; run again after editing apps/sddm.
#   sudo packages/sddm-theme.sh [picture]   default: the current login picture
#   sudo packages/sddm-theme.sh --remove    back to the theme used before
# The theme itself belongs to root. Only its colour file belongs to you, so `ds`
# can recolour it without sudo: /var/lib/ds-sddm/theme.conf.user
set -euo pipefail
ROOT="${DS_ROOT:-}"                                  # tests: install under this directory
[ -n "$ROOT" ] || [ "$(id -u)" = 0 ] || { echo "run with sudo: sudo $0 $*" >&2; exit 1; }
REPO="$(cd "$(dirname "$0")/.." && pwd)"
OWNER="${SUDO_USER:-$(id -un)}"
HOME_DIR="$(getent passwd "$OWNER" | cut -d: -f6)"
THEMES="$ROOT/usr/share/sddm/themes"
DEST="$THEMES/ds"
DATA="$ROOT/var/lib/ds-sddm"
CONF="$ROOT/etc/sddm.conf"                           # read last: it wins over sddm.conf.d
FONTS="$HOME_DIR/.local/share/fonts/ds"

current() { sed -n 's/^Current=//p' "$CONF" 2>/dev/null | tail -1; }
select_theme() {
    if grep -q '^Current=' "$CONF" 2>/dev/null; then sed -i "s|^Current=.*|Current=$1|" "$CONF"
    else printf '\n[Theme]\nCurrent=%s\n' "$1" >> "$CONF"; fi
}

if [ "${1-}" = --remove ]; then
    [ -f "$DATA/previous" ] && select_theme "$(cat "$DATA/previous")"
    rm -rf "$DEST" "$DATA"
    echo "removed; login theme: $(current)"
    exit 0
fi

was="$(current)"
picture="${1-}"
if [ -z "$picture" ]; then                           # keep the picture of the theme in use
    if [ "$was" = ds ]; then picture="$DEST/background.jpg"
    else
        rel="$(sed -n 's/^Background=//p' "$THEMES/$was/theme.conf" 2>/dev/null | tail -1 | tr -d '"')"
        picture="$THEMES/$was/$rel"
    fi
fi
[ -f "$picture" ] || { echo "no picture found; give one: sudo $0 picture.jpg" >&2; exit 1; }
for f in "SpaceGrotesk[wght].ttf" ChakraPetch-Regular.ttf ChakraPetch-Medium.ttf; do
    [ -f "$FONTS/$f" ] || { echo "font missing: $f (run packages/fonts.sh first)" >&2; exit 1; }
done
[ -f "$HOME_DIR/.local/state/ds/sddm.conf" ] || { echo "run \`ds\` once first" >&2; exit 1; }

new="$(mktemp -d "$THEMES/.ds.XXXXXX")"              # build aside, then swap in
trap 'rm -rf "$new"' EXIT
install -Dm644 -t "$new" "$REPO"/apps/sddm/{Main.qml,NoKeyboard.qml,metadata.desktop,theme.conf} \
    "$REPO/apps/quickshell/LucideIcons.js" "$REPO/apps/quickshell/LICENSE-lucide.txt"
install -m644 "$picture" "$new/background.jpg"
install -Dm644 "$FONTS/SpaceGrotesk[wght].ttf" "$new/fonts/SpaceGrotesk.ttf"
install -m644 -t "$new/fonts" "$FONTS"/ChakraPetch-{Regular,Medium}.ttf
for f in "$FONTS"/*OFL.txt; do [ -f "$f" ] && install -m644 -t "$new/fonts" "$f"; done
ln -s /var/lib/ds-sddm/theme.conf.user "$new/theme.conf.user"
chmod 755 "$new"

install -d -m755 "$DATA"
install -m644 -o "$OWNER" "$HOME_DIR/.local/state/ds/sddm.conf" "$DATA/theme.conf.user"
[ "$was" = ds ] || printf '%s\n' "$was" > "$DATA/previous"
rm -rf "$DEST"; mv "$new" "$DEST"
[ -f "$CONF" ] && [ ! -f "$CONF.pre-ds" ] && cp -p "$CONF" "$CONF.pre-ds"
select_theme ds
echo "login theme: $(current) (before: $was). Preview: sddm-greeter-qt6 --test-mode --theme $DEST"
