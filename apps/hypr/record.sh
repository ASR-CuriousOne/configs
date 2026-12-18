#!/usr/bin/env bash
# Screen recording, with the computer's sound (never the microphone).
#
#   record.sh screen     the screen you are on
#   record.sh window     click a window (records that spot: it doesn't follow the window)
#   record.sh region     drag a rectangle
#   record.sh stop
#
# While recording, any of them stops it. Videos go to ~/Videos/Recordings, and the
# finished file is on the clipboard, ready to paste. The bar shows the running time
# (apps/quickshell/Record.qml), also clickable to stop.
set -u

folder="${XDG_VIDEOS_DIR:-$HOME/Videos}/Recordings"
state="${XDG_RUNTIME_DIR:-/tmp}/screen-recording"   # "<wf-recorder's pid> <start time>"

say() { notify-send -a "Screen recording" "$@"; }

# ── already recording: stop ──────────────────────────────────────────────────
if read -r pid _ 2>/dev/null <"$state" && [ "$(cat "/proc/$pid/comm" 2>/dev/null)" = wf-recorder ]; then
    kill -INT "$pid"                                # the run below finishes the file
    exit
fi
[ "${1:-}" = stop ] && exit

exec 9>"$state.lock"
flock -n 9 || exit 0                                # still choosing an area, or saving

# ── what to record ───────────────────────────────────────────────────────────
monitor=$(hyprctl monitors -j | jq -r '.[] | select(.focused)')
case "${1:-}" in
    screen)
        area=(-o "$(jq -r .name <<<"$monitor")")
        size=$(jq -r '"\(.width)x\(.height)"' <<<"$monitor") ;;
    window)
        # the visible windows, each cut to its monitor (zen's strip runs past the edges)
        box=$(jq -nr --argjson monitors "$(hyprctl monitors -j)" --argjson windows "$(hyprctl clients -j)" '
            $monitors[] as $m | $windows[]
            | select(.monitor == $m.id and (.workspace.id | IN($m.activeWorkspace.id, $m.specialWorkspace.id)))
            | ([.at[0], $m.x] | max) as $x | ([.at[1], $m.y] | max) as $y
            | ([.at[0] + .size[0], $m.x + $m.width / $m.scale] | min | floor) as $right
            | ([.at[1] + .size[1], $m.y + $m.height / $m.scale] | min | floor) as $bottom
            | select($right - $x > 8 and $bottom - $y > 8)
            | "\($x),\($y) \($right - $x)x\($bottom - $y)"' | slurp -r) || exit 0 ;;
    region)
        box=$(slurp -d) || exit 0 ;;                # Esc: never mind
    *)
        sed -n '2,/^set/{/^#/s/^# \{0,1\}//p}' "$0"; exit 1 ;;
esac
if [ -n "${box:-}" ]; then
    area=(-g "$box")
    size=${box#* }
    sleep 0.3                                       # let the selection fade away
fi

# ── how ──────────────────────────────────────────────────────────────────────
# The AMD or Intel graphics chip encodes: ~5% of one core, and NVIDIA stays asleep.
# It can't do areas under 128 pixels; the processor does those.
colours="out_range=tv:out_color_matrix=bt709"       # the HD standard, so players agree
encoder=(-c libx264 -p preset=veryfast
    -F "scale=trunc(iw/2)*2:trunc(ih/2)*2:$colours,format=yuv420p")
for gpu in /dev/dri/renderD*; do
    case "$(cat "/sys/class/drm/${gpu##*/}/device/vendor" 2>/dev/null)" in
        0x1002 | 0x8086)
            [ "${size%x*}" -ge 128 ] && [ "${size#*x}" -ge 128 ] \
                && encoder=(-c h264_vaapi -d "$gpu" -F "scale_vaapi=format=nv12:$colours")
            break ;;
    esac
done
sound=()
speakers=$(pactl get-default-sink 2>/dev/null) && sound=(--audio="$speakers.monitor")

mkdir -p "$folder"
name="$folder/$(date +%Y-%m-%d-%H%M%S)"
log="$state.log"

# .mkv while recording: it stays playable even if the laptop dies half-way
wf-recorder -y "${area[@]}" "${encoder[@]}" "${sound[@]}" -r 60 --no-damage \
    -p color_range=tv -p colorspace=bt709 -p color_primaries=bt709 -p color_trc=bt709 \
    -f "$name.mkv" >"$log" 2>&1 9>&- &
pid=$!
started=$(date +%s)
echo "$pid $started" >"$state"
quickshell ipc call record started "$started" >/dev/null 2>&1 9>&-

wait "$pid"
rm -f "$state"
quickshell ipc call record stopped >/dev/null 2>&1 9>&-

# ── finish: .mp4, which every app and website takes (nothing is re-encoded) ──
if ! [ -s "$name.mkv" ]; then
    rm -f "$name.mkv"
    say -u critical "Recording failed" "$(grep -iE 'error|fail|not support' "$log" | head -2)"
    exit 1
fi
file="$name.mkv"
if ffmpeg -v error -y -i "$name.mkv" -c copy -movflags +faststart "$name.mp4" 2>>"$log"; then
    rm -f "$name.mkv"
    file="$name.mp4"
else
    rm -f "$name.mp4"
fi
printf 'file://%s\r\n' "$file" | wl-copy -t text/uri-list 9>&-
say "Recording saved" "${file/#$HOME/\~}"
