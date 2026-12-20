#!/bin/sh
# A bell in tmux -> a desktop notification, unless you are looking at that window.
# Run by tmux.conf's alert-bell hook.   usage: bell.sh WINDOW_ID
window=$1
gap=3                        # seconds: a window that keeps beeping notifies once

tmux list-clients -F '#{window_id} ,#{client_flags},' | grep -q "^$window .*,focused," && exit

now=$(date +%s)
last=$(tmux show -wqv -t "$window" @belled)
[ $((now - ${last:-0})) -lt $gap ] && exit
tmux set -w -t "$window" @belled "$now"

show() { tmux display -p -t "$window" "$1"; }
exec notify-send -a "$(show '#{pane_current_command}')" -- \
	"$(show '#{?#{==:#{pane_title},#{host}},#W,#{pane_title}}')" "$(show 'tmux #S:#I')"
