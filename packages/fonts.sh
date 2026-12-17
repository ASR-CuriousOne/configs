#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
#  UI fonts that aren't packaged for Arch: fetched from the Google Fonts repo
#  (SIL Open Font License) into ~/.local/share/fonts/ds. Safe to re-run: files
#  already there are skipped.
#    Space Grotesk — the bar in zen mode
#    Chakra Petch  — the bar in sport mode
# ─────────────────────────────────────────────────────────────────────────────
set -u
BASE="https://raw.githubusercontent.com/google/fonts/main/ofl"
DEST="${XDG_DATA_HOME:-$HOME/.local/share}/fonts/ds"
FILES=(
    "spacegrotesk/SpaceGrotesk[wght].ttf"
    "spacegrotesk/OFL.txt:SpaceGrotesk-OFL.txt"
    "chakrapetch/ChakraPetch-Regular.ttf"
    "chakrapetch/ChakraPetch-Medium.ttf"
    "chakrapetch/ChakraPetch-SemiBold.ttf"
    "chakrapetch/ChakraPetch-Bold.ttf"
    "chakrapetch/OFL.txt:ChakraPetch-OFL.txt"
)

command -v curl >/dev/null || { echo "fonts: curl is needed" >&2; exit 1; }
mkdir -p "$DEST"
new=0
for entry in "${FILES[@]}"; do
    src="${entry%%:*}"
    name="${entry#*:}"; [ "$name" = "$entry" ] && name="$(basename "$src")"
    [ -s "$DEST/$name" ] && continue
    url="$BASE/${src//[/%5B}"; url="${url//]/%5D}"
    if curl -fsSL "$url" -o "$DEST/$name.part"; then
        mv "$DEST/$name.part" "$DEST/$name"; new=1
        echo "  ✓ $name"
    else
        rm -f "$DEST/$name.part"
        echo "  ! could not download $name" >&2
    fi
done
[ "$new" = 1 ] && command -v fc-cache >/dev/null && fc-cache -f "$DEST" >/dev/null
exit 0
