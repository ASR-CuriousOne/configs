#!/usr/bin/env bash
# Clipboard history in rofi (SUPER + SHIFT + V). hyprland.lua starts the two
# `wl-paste --watch` commands that record it.
#
#   Enter            copy it again, ready to paste
#   Shift + Delete   forget it (a password, for instance)
#
# Forget everything: cliphist wipe
set -u

previews=30                                         # newest images that get a thumbnail
thumbs="${XDG_RUNTIME_DIR:-/tmp}/clipboard-thumbs"  # in memory, gone at logout
image='[[][[] binary data .* (png|jpg|jpeg|webp|bmp|gif) [0-9]+x[0-9]+ ]]$'

# ── thumbnails: made once per image ──────────────────────────────────────────
mkdir -p -m 700 "$thumbs"
export thumbs
make_thumbs() {
    command -v ffmpeg >/dev/null || return 0
    cliphist list | grep -aE "$image" | head -n "$previews" | cut -f1 |
        xargs -r -P 8 -I{} sh -c '
            [ -e "$thumbs/{}.png" ] && exit
            printf "%s\t" "{}" | cliphist decode | 
                ffmpeg -v quiet -y -i - -frames:v 1 -vf scale=96:96:force_original_aspect_ratio=decrease -c:v png -f image2pipe "$thumbs/{}.part" &&
                mv "$thumbs/{}.part" "$thumbs/{}.png"'
}

# ── one row per entry: "<id> TAB <text>", images with their thumbnail ────────
rows() {
    cliphist list | gawk -F '\t' -v thumbs="$thumbs" -v image="$image" '
        $0 ~ image {
            n = split($0, w, " ")                   # … png 1920x1080 ]]
            size = w[n-1]; sub("x", " × ", size)
            printf "%s\tImage  %s\0icon\x1f%s/%s.png\n", $1, size, thumbs, $1
            next
        }
        { print }'
}

# sport names the launcher RUN//; this one is CLIP//
look=(-theme-str 'entry { placeholder: "Clipboard"; }')
grep -qs 'str:.*"RUN//' "$HOME/.config/rofi/theme.rasi" &&
    look+=(-theme-str 'textbox-prompt-colon { str: "CLIP//"; }')

make_thumbs
row=0
while :; do
    pick=$(rows | rofi -dmenu -i -show-icons -display-columns 2 -selected-row "$row" -format 'i s' \
        -kb-delete-entry "" -kb-custom-1 "Shift+Delete" "${look[@]}")
    key=$?
    [ -n "$pick" ] || exit 0
    row=${pick%% *}
    entry=${pick#* }
    case $entry in [0-9]*$'\t'*) ;; *) exit 0 ;; esac   # typed text that matches nothing
    case $key in
        0)  printf '%s' "$entry" | cliphist decode | wl-copy; exit ;;
        10) printf '%s' "$entry" | cliphist delete
            rm -f "$thumbs/${entry%%$'\t'*}.png" ;;     # and show the list again
        *)  exit 0 ;;
    esac
done
