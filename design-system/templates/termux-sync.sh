# ds:generated — DO NOT EDIT. Source: ~/.config/design-system/templates/termux-sync.sh
# Palette: {{ meta.name }}, mode: {{ mode.name }}.
#
# Runs inside Termux, sourced from ~/.bashrc at the start of every session.
# The desktop's design system (hooks/android.py) pushes a themed bundle to
# {{ android.staging }}/termux/ over adb, because adb can't write into Termux's own
# storage. When the bundle's stamp changes, this copies it into place:
#   always:   ~/.termux/colors.properties, ~/.termux/font.ttf,
#             ~/.config/bash/ds-theme.sh (prompt, ls colours, ble.sh colours)
#   if installed: fastfetch, btop, yazi; Neovim colours if ~/.config/nvim exists
# then reloads Termux, and sets up the themed prompt for this session.
#
# One-time setup in Termux (see the design-system README, "Android"):
#   termux-setup-storage
#   mkdir -p ~/.config/ds && cp {{ android.staging }}/termux/.config/ds/sync.sh ~/.config/ds/sync.sh
#   echo '[ -f ~/.config/ds/sync.sh ] && . ~/.config/ds/sync.sh' >> ~/.bashrc

_ds_src="{{ android.staging }}/termux"
_ds_stamp="$HOME/.config/ds/stamp"

_ds_put() {   # _ds_put <path relative to the bundle / $HOME>
    [ -f "$_ds_src/$1" ] || return 0
    mkdir -p "$(dirname "$HOME/$1")" && cp -f "$_ds_src/$1" "$HOME/$1"
}

if [ -r "$_ds_src/stamp" ] && ! cmp -s "$_ds_src/stamp" "$_ds_stamp" 2>/dev/null; then
    _ds_put .termux/colors.properties
    _ds_put .termux/font.ttf
    _ds_put .config/bash/ds-theme.sh
    _ds_put .config/ds/sync.sh            # updates this script for the next session
    command -v fastfetch >/dev/null && _ds_put .config/fastfetch/config.jsonc
    command -v yazi >/dev/null && _ds_put .config/yazi/theme.toml
    if command -v btop >/dev/null; then
        _ds_put .config/btop/themes/ds.theme
        _ds_conf="$HOME/.config/btop/btop.conf"
        if [ -f "$_ds_conf" ]; then
            sed -i "s|^color_theme = .*|color_theme = \"$HOME/.config/btop/themes/ds.theme\"|; s|^theme_background = .*|theme_background = false|" "$_ds_conf"
        else
            mkdir -p "$(dirname "$_ds_conf")"
            printf 'color_theme = "%s"\ntheme_background = false\n' "$HOME/.config/btop/themes/ds.theme" > "$_ds_conf"
        fi
        unset _ds_conf
    fi
    if [ -d "$HOME/.config/nvim" ]; then
        _ds_put .config/nvim/colors/ds.lua
        _ds_put .config/nvim/lua/lualine/themes/ds.lua
        _ds_put .config/nvim/lua/ds.lua
    fi
    mkdir -p "$(dirname "$_ds_stamp")" && cp -f "$_ds_src/stamp" "$_ds_stamp"
    command -v termux-reload-settings >/dev/null && termux-reload-settings
fi

# themed prompt: keep the last exit status, rebuild the prompt before each one
if [ -f "$HOME/.config/bash/ds-theme.sh" ]; then
    . "$HOME/.config/bash/ds-theme.sh"
    _ds_precmd() {
        _ds_status=$?
        declare -F _ds_prompt >/dev/null && _ds_prompt
        return 0
    }
    case "$PROMPT_COMMAND" in *_ds_precmd*) ;; *) PROMPT_COMMAND="_ds_precmd${PROMPT_COMMAND:+; $PROMPT_COMMAND}" ;; esac
fi
unset _ds_src _ds_stamp
unset -f _ds_put
