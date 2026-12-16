#!/usr/bin/env bash
# btop rewrites btop.conf itself, so it is not tracked in git. Instead the few
# settings the design system cares about are patched in place (or seeded on a
# fresh machine; btop fills in every other option on first run).
#   $1 = rounded_corners value (true|false), from shape.term_rounded
conf="$HOME/.config/btop/btop.conf"
theme="$HOME/.config/btop/themes/ds.theme"
mkdir -p "$(dirname "$conf")"
[ -f "$conf" ] || printf 'color_theme = ""\ntheme_background = false\nrounded_corners = true\n' > "$conf"
set_opt() {  # set_opt <key> <value>; append when the key is missing
    if grep -q "^$1 = " "$conf"; then
        sed -i "s|^$1 = .*|$1 = $2|" "$conf"
    else
        echo "$1 = $2" >> "$conf"
    fi
}
set_opt color_theme "\"$theme\""
set_opt theme_background false
set_opt rounded_corners "${1:-false}"
