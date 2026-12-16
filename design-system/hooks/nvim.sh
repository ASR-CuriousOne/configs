#!/usr/bin/env bash
# Re-apply the `ds` colorscheme in every running Neovim (each one listens on a
# socket in $XDG_RUNTIME_DIR). Called by `ds` after nvim targets change.
for sock in "${XDG_RUNTIME_DIR:-/run/user/$UID}"/nvim.*; do
    [ -S "$sock" ] || continue
    nvim --server "$sock" --remote-expr 'execute("colorscheme ds")' >/dev/null 2>&1
done
exit 0
