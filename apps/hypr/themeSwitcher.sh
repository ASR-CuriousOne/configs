#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
#  Set the wallpaper with awww (fade transition).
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

awww img "$WALLPAPER" --transition-type fade
