# ds:generated — DO NOT EDIT. Source: ~/.config/design-system/templates/bash-theme.sh
# Palette: {{ meta.name }}. Sourced by ~/.bashrc; open shells re-load it at the
# next prompt whenever `ds` regenerates it.

# ── prompt: [user@host dir]$  (same layout as before, theme colours) ─────────
#   brackets/user@host = muted, directory = accent, $ = secondary accent
PS1='\[\e[38;2;{{ color.fg_faint | sgr }}m\][\[\e[38;2;{{ color.fg_muted | sgr }}m\]\u@\h \[\e[1;38;2;{{ color.accent | sgr }}m\]\W\[\e[0;38;2;{{ color.fg_faint | sgr }}m\]]\[\e[38;2;{{ color.accent_alt | sgr }}m\]\$\[\e[0m\] '

# ── ls / tree colours: the same file-type colours as Yazi ───────────────────
#   folders = accent, links = hint, programs = success, images/media/archives/
#   documents = their syntax colours. Truecolour, so they follow every theme.
_ds_img='png jpg jpeg gif webp bmp svg ico tif tiff avif heic xcf'
_ds_media='mp4 mkv webm mov avi m4v mp3 flac ogg opus wav m4a aac'
_ds_arc='zip tar gz tgz xz zst bz2 7z rar lz4 lzma deb rpm pkg.tar.zst iso'
_ds_doc='pdf epub djvu doc docx odt rtf ppt pptx xls xlsx ods md'
LS_COLORS='rs=0:fi=0:di=1;38;2;{{ color.accent_soft | sgr }}:ln=38;2;{{ color.hint | sgr }}'
LS_COLORS+=':or=4;38;2;{{ color.error | sgr }}:mi=4;38;2;{{ color.error | sgr }}'
LS_COLORS+=':ex=38;2;{{ color.success | sgr }}:pi=38;2;{{ color.warning | sgr }}:so=38;2;{{ color.warning | sgr }}'
LS_COLORS+=':bd=38;2;{{ color.warning | sgr }}:cd=38;2;{{ color.warning | sgr }}'
LS_COLORS+=':su=38;2;{{ color.on_accent | sgr }};48;2;{{ color.error | sgr }}:sg=38;2;{{ color.on_accent | sgr }};48;2;{{ color.warning | sgr }}'
LS_COLORS+=':tw=1;38;2;{{ color.accent_soft | sgr }};48;2;{{ color.surface | sgr }}:ow=1;38;2;{{ color.accent_soft | sgr }};48;2;{{ color.surface | sgr }}:st=1;38;2;{{ color.accent_soft | sgr }}'
for _e in $_ds_img;   do LS_COLORS+=":*.$_e=38;2;{{ syntax.string | sgr }}"; done
for _e in $_ds_media; do LS_COLORS+=":*.$_e=38;2;{{ syntax.builtin | sgr }}"; done
for _e in $_ds_arc;   do LS_COLORS+=":*.$_e=38;2;{{ color.error | sgr }}"; done
for _e in $_ds_doc;   do LS_COLORS+=":*.$_e=38;2;{{ color.hint | sgr }}"; done
export LS_COLORS
unset _e _ds_img _ds_media _ds_arc _ds_doc

# ── ble.sh syntax highlighting (same roles as the Neovim colorscheme) ────────
if [[ ${BLE_VERSION-} ]]; then
    bleopt term_true_colors=semicolon

    # commands
    ble-face -s command_builtin       fg={{ syntax.keyword }}           # cd, echo, export…
    ble-face -s command_builtin_dot   fg={{ syntax.keyword }},bold
    ble-face -s command_keyword       fg={{ syntax.keyword }},italic    # if, for, while…
    ble-face -s command_alias         fg={{ syntax.builtin }}
    ble-face -s command_function      fg={{ syntax.func }},bold
    ble-face -s command_file          fg={{ syntax.func }}              # programs on $PATH
    ble-face -s command_jobs          fg={{ syntax.builtin }}
    ble-face -s command_directory     fg={{ color.accent_soft }},underline
    ble-face -s command_suffix        fg={{ syntax.func }}
    ble-face -s command_suffix_new    fg={{ syntax.func }},underline

    # syntax
    ble-face -s syntax_default         none
    ble-face -s syntax_command         fg={{ syntax.func }}
    ble-face -s syntax_quoted          fg={{ syntax.string }}
    ble-face -s syntax_quotation       fg={{ syntax.string }},bold
    ble-face -s syntax_escape          fg={{ syntax.special }}
    ble-face -s syntax_expr            fg={{ syntax.number }}
    ble-face -s syntax_error           fg={{ color.error }},underline
    ble-face -s syntax_varname         fg={{ syntax.property }}
    ble-face -s syntax_delimiter       fg={{ syntax.punct }},bold      # | ; && >
    ble-face -s syntax_param_expansion fg={{ syntax.parameter }}
    ble-face -s syntax_history_expansion fg={{ syntax.special }}
    ble-face -s syntax_function_name   fg={{ syntax.func }},bold
    ble-face -s syntax_comment         fg={{ syntax.comment }},italic
    ble-face -s syntax_glob            fg={{ syntax.special }},bold
    ble-face -s syntax_brace           fg={{ syntax.punct }},bold
    ble-face -s syntax_tilde           fg={{ syntax.constant }},bold
    ble-face -s syntax_document        fg={{ syntax.string }}
    ble-face -s syntax_document_begin  fg={{ syntax.string }},bold

    # arguments & file names
    ble-face -s argument_option        fg={{ syntax.attribute }}       # -la, --force
    ble-face -s argument_error         fg={{ color.error }},underline
    ble-face -s filename_directory     fg={{ color.accent_soft }},underline
    ble-face -s filename_directory_sticky fg={{ color.accent_soft }},underline,bold
    ble-face -s filename_link          fg={{ color.hint }},underline
    ble-face -s filename_orphan        fg={{ color.error }},underline
    ble-face -s filename_executable    fg={{ color.success }},underline
    ble-face -s filename_setuid        fg={{ color.warning }},underline,bold
    ble-face -s filename_setgid        fg={{ color.warning }},underline
    ble-face -s filename_other         underline
    ble-face -s filename_socket        fg={{ syntax.special }},underline
    ble-face -s filename_pipe          fg={{ syntax.special }},underline
    ble-face -s filename_character     fg={{ syntax.special }},underline
    ble-face -s filename_block         fg={{ syntax.special }},underline
    ble-face -s filename_warning       fg={{ color.warning }},underline
    ble-face -s filename_url           fg={{ color.hint }},underline
    ble-face -s filename_ls_colors     underline

    # variables
    ble-face -s varname_array          fg={{ syntax.property }}
    ble-face -s varname_empty          fg={{ color.fg_muted }}
    ble-face -s varname_export         fg={{ syntax.property }},bold
    ble-face -s varname_expr           fg={{ syntax.parameter }}
    ble-face -s varname_hash           fg={{ syntax.property }}
    ble-face -s varname_new            fg={{ syntax.property }}
    ble-face -s varname_number         fg={{ syntax.number }}
    ble-face -s varname_readonly       fg={{ syntax.constant }}
    ble-face -s varname_transform      fg={{ syntax.special }}
    ble-face -s varname_unset          fg={{ color.fg_faint }}

    # editing UI
    ble-face -s auto_complete          fg={{ color.fg_faint }},italic  # grey suggestion
    ble-face -s region                 bg={{ color.selection }}
    ble-face -s region_target          fg={{ color.fg_strong }},bg={{ color.selection }}
    ble-face -s region_match           fg={{ color.on_accent }},bg={{ color.accent_alt }}
    ble-face -s region_insert          fg={{ color.accent }},bg={{ color.surface_hi }}
    ble-face -s disabled               fg={{ color.fg_faint }}
    ble-face -s overwrite_mode         fg={{ color.on_accent }},bg={{ color.accent_alt }}
    ble-face -s prompt_status_line     fg={{ color.fg }},bg={{ color.surface }}
    ble-face -s menu_filter_fixed      bold
    ble-face -s menu_filter_input      fg={{ color.on_accent }},bg={{ color.accent_alt }}
    ble-face -s menu_complete_match    fg={{ color.accent_alt }},bold
    ble-face -s menu_complete_selected fg={{ color.fg_strong }},bg={{ color.selection }}
    ble-face -s menu_desc_default      fg={{ color.fg_muted }}
    ble-face -s menu_desc_type         fg={{ color.fg_faint }}
    ble-face -s menu_desc_quote        fg={{ syntax.string }}
fi
