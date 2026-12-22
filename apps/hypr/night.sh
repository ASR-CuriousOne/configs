#!/usr/bin/env bash
# Set the screen's warmth: night.sh <kelvin>   (6500 = no tint)
# apps/quickshell/Night.qml decides when and how warm.
#
# A warm tint removes blue and some green, so it also darkens the screen (white
# keeps 69% of its light at 4000 K). The backlight is raised to make up for it,
# as far as it goes, and lowered again by the same share afterwards.
set -u
export LC_ALL=C

kelvin=${1:?kelvin}
state="${XDG_STATE_HOME:-$HOME/.local/state}"
raised="$state/night-light-raised"                  # how much the backlight is raised now (1 = not)
dimmed="$state/brightness-before-dim"               # exists while dim.sh has the screen dimmed

# hyprsunset may still be starting at login
for _ in {1..20}; do
    [[ $(hyprctl hyprsunset temperature 2>/dev/null) =~ ^[0-9]+ ]] && break
    sleep 0.25
done
hyprctl hyprsunset temperature "$kelvin" >/dev/null || exit 1
[ "$kelvin" -lt 6500 ] || hyprctl hyprsunset identity >/dev/null   # exactly no tint

# ── backlight ────────────────────────────────────────────────────────────────
max=$(brightnessctl -c backlight max 2>/dev/null) || exit 0
if [ -s "$dimmed" ]; then now=$(<"$dimmed"); else now=$(brightnessctl -c backlight get); fi
was=1; [ -s "$raised" ] && was=$(<"$raised")

# the light left in white, with the same colour curve as hyprsunset
read -r new share < <(awk -v k="$kelvin" -v now="$now" -v was="$was" -v max="$max" 'BEGIN {
    t = int(k / 100)
    g = (99.4708 * log(t) - 161.1196) / 255
    b = t > 19 ? (138.5177 * log(t - 10) - 305.0448) / 255 : 0
    light = k >= 6500 ? 1 : 0.2126 + 0.7152 * g ^ 2.2 + 0.0722 * b ^ 2.2
    base = now / was
    new = base / light; if (new > max) new = max
    printf "%d %.4f\n", new + 0.5, new / base
}')
mkdir -p "$state"
if [ -s "$dimmed" ]; then echo "$new" >"$dimmed"; else brightnessctl -q -c backlight set "$new"; fi &&
    echo "$share" >"$raised"
