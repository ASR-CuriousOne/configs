#!/usr/bin/env bash
# Reload the generated tmux theme into a running tmux server, if any.
tmux info >/dev/null 2>&1 && tmux source-file "$HOME/.tmux/ds-theme.conf"
exit 0
