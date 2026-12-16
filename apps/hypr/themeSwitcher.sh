#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
#  Set the wallpaper with awww, using a random transition each time (circle
#  from the pointer, shrinking circle, wipe or wave at a random angle);
#  1.5 s, ease-out, at the monitor's refresh rate.
#
#  Usage: themeSwitcher.sh [image]
#    - with an argument: show that image
#    - without: fall back to the active design-system palette's wallpaper
#  Called at login by hyprland.lua and by `ds use <palette>`.
# ─────────────────────────────────────────────────────────────────────────────
set -u

DEFAULT="$HOME/.config/design-system/wallpapers/fuji.jpg"
WALLPAPER="${1:-}"
[ -n "$WALLPAPER" ] && [ -f "$WALLPAPER" ] || WALLPAPER="$DEFAULT"

is_running() { pgrep -x "$1" >/dev/null 2>&1; }

command -v awww >/dev/null || { echo "themeSwitcher: awww is not installed" >&2; exit 1; }

# hyprpaper and awww would fight over the background layer
is_running hyprpaper && pkill -x hyprpaper

if ! is_running awww-daemon; then
    awww-daemon &
    sleep 0.3
fi

# transition: grow from the pointer; centre of the screen if Hyprland isn't up
# (awww positions from the bottom-left, Hyprland from the top-left)
POS=center FPS=60
if command -v hyprctl >/dev/null && geo=$(hyprctl monitors -j 2>/dev/null); then
    read -r POS FPS < <(python3 - "$(hyprctl cursorpos 2>/dev/null)" "$geo" <<'PY' 2>/dev/null || echo "center 60"
import json, sys
x, y = (float(v) for v in sys.argv[1].split(","))
for m in json.loads(sys.argv[2]):
    w, h = m["width"] / m["scale"], m["height"] / m["scale"]
    if m["x"] <= x < m["x"] + w and m["y"] <= y < m["y"] + h:
        px, py = (x - m["x"]) / w, 1 - (y - m["y"]) / h
        print(f"{px:.3f},{py:.3f} {round(m['refreshRate'])}")
        break
else:
    print("center 60")
PY
)
fi

# random transition; the angle is only used by wipe/wave, the position by grow/outer
TRANSITIONS=(grow outer wipe wave)
TYPE=${TRANSITIONS[RANDOM % ${#TRANSITIONS[@]}]}
ANGLE=$(( RANDOM % 360 ))
[ "$TYPE" = outer ] && POS=center      # shrinking toward the pointer looks odd

awww img "$WALLPAPER" \
    --transition-type "$TYPE" \
    --transition-pos "$POS" \
    --transition-angle "$ANGLE" \
    --transition-wave 30,30 \
    --transition-duration 1.5 \
    --transition-fps "$FPS" \
    --transition-bezier .22,1,.36,1
