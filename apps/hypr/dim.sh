#!/usr/bin/env bash
# Dim the screen while nobody is using the laptop (apps/quickshell/Idle.qml
# decides when).
#
#   dim.sh down <percent>    fade down to it
#   dim.sh back              the brightness from before
set -u

# On disk, so a shutdown while dimmed doesn't leave the next start dark.
before="${XDG_STATE_HOME:-$HOME/.local/state}/brightness-before-dim"

case "${1:-}" in
    down)
        now=$(brightnessctl -c backlight get) max=$(brightnessctl -c backlight max)
        low=$((max * ${2:?percent} / 100))
        [ "$now" -gt "$low" ] || exit 0             # already that dark
        mkdir -p "${before%/*}"
        [ -s "$before" ] || echo "$now" >"$before"
        steps=25
        for ((i = 1; i <= steps; i++)); do
            brightnessctl -q -c backlight set $((now - (now - low) * i / steps))
            sleep 0.03
        done
        ;;
    back)
        [ -s "$before" ] || exit 0
        brightnessctl -q -c backlight set "$(<"$before")" && rm -f "$before"
        ;;
    *) echo "usage: dim.sh down <percent> | back" >&2; exit 2 ;;
esac
