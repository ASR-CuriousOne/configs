#!/usr/bin/env bash
# ═════════════════════════════════════════════════════════════════════════════
#  install.sh — set up these dotfiles on a machine
#
#  What it does (idempotent: safe to re-run any time):
#    1. checks / installs packages          (packages/*.txt, only with --deps)
#    2. symlinks every config into $HOME    (anything in the way is backed up)
#    3. seeds machine-local files           (apps/hypr/machine.example.lua → ~/.config/hypr/machine.lua)
#    4. installs the `ds` command + tmux plugin manager
#    5. builds the design system            (generates all theme files)
#
#  Usage:
#    ./install.sh              link + build
#    ./install.sh --deps       also install missing packages (pacman + yay/paru)
#    ./install.sh --dry-run    show what would happen, change nothing
# ═════════════════════════════════════════════════════════════════════════════
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP="${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles-backup/$(date +%Y%m%d-%H%M%S)"
DRY=0
DEPS=0

# ── what goes where: "<path in repo>:<path relative to $HOME>" ───────────────
# Whole directories are linked when the repo owns everything in them; single
# files are linked when the app's directory also holds generated/local files.
LINKS=(
    "design-system:.config/design-system"          # tokens, palettes, templates, ds
    "apps/quickshell:.config/quickshell"                # top bar
    "apps/nvim:.config/nvim"                            # editor
    "apps/clangd/config.yaml:.config/clangd/config.yaml" # C++ hints
    "apps/hypr/hyprland.lua:.config/hypr/hyprland.lua"
    "apps/hypr/themeSwitcher.sh:.config/hypr/themeSwitcher.sh"
    "apps/hypr/record.sh:.config/hypr/record.sh"        # screen recording
    "apps/hypr/clipboard.sh:.config/hypr/clipboard.sh"  # clipboard history
    "apps/hypr/night.sh:.config/hypr/night.sh"          # night light
    "apps/hypr/dim.sh:.config/hypr/dim.sh"              # dims the screen when idle
    "apps/kitty/kitty.conf:.config/kitty/kitty.conf"
    "apps/rofi/config.rasi:.config/rofi/config.rasi"
    "apps/wlogout/layout:.config/wlogout/layout"
    "apps/tmux/tmux.conf:.tmux.conf"
    "apps/tmux/bell.sh:.tmux/bell.sh"
    "apps/bash/bashrc:.bashrc"
    "apps/bash/bash_profile:.bash_profile"
    "apps/alacritty/alacritty.toml:.config/alacritty/alacritty.toml"
    "apps/waybar/config.jsonc:.config/waybar/config.jsonc"  # fallback bar
    "apps/waybar/style.css:.config/waybar/style.css"
    "apps/waybar/launch.sh:.config/waybar/launch.sh"
)

# ── output helpers ───────────────────────────────────────────────────────────
if [ -t 1 ]; then B=$'\e[1m' DIM=$'\e[2m' G=$'\e[32m' Y=$'\e[33m' R=$'\e[31m' C=$'\e[36m' N=$'\e[0m'
else B="" DIM="" G="" Y="" R="" C="" N=""; fi
step() { printf '\n%s==>%s %s%s%s\n' "$C" "$N" "$B" "$*" "$N"; }
ok()   { printf '  %s✓%s %s\n' "$G" "$N" "$*"; }
info() { printf '  %s·%s %s\n' "$DIM" "$N" "$*"; }
warn() { printf '  %s!%s %s\n' "$Y" "$N" "$*"; }
die()  { printf '%serror:%s %s\n' "$R" "$N" "$*" >&2; exit 1; }
run()  { if [ "$DRY" = 1 ]; then info "would run: $*"; else "$@"; fi; }

usage() { sed -n '2,17p' "$0" | sed 's/^# \{0,1\}//'; exit 0; }

while [ $# -gt 0 ]; do
    case "$1" in
        --deps)        DEPS=1 ;;
        -n|--dry-run)  DRY=1 ;;
        -h|--help)     usage ;;
        *)             die "unknown option: $1 (see --help)" ;;
    esac
    shift
done

# ── 1. packages ──────────────────────────────────────────────────────────────
read_pkgs() { sed 's/#.*//' "$1" | awk 'NF {print $1}'; }

step "Packages"
if ! command -v pacman >/dev/null; then
    warn "pacman not found — install the packages in packages/*.txt manually"
else
    missing=() missing_aur=()
    for p in $(read_pkgs "$REPO/packages/pacman.txt"); do pacman -Qq "$p" >/dev/null 2>&1 || missing+=("$p"); done
    for p in $(read_pkgs "$REPO/packages/aur.txt");    do pacman -Qq "$p" >/dev/null 2>&1 || missing_aur+=("$p"); done

    if [ ${#missing[@]} -eq 0 ] && [ ${#missing_aur[@]} -eq 0 ]; then
        ok "all packages installed"
    elif [ "$DEPS" = 1 ]; then
        if [ ${#missing[@]} -gt 0 ]; then
            # pacman refuses the whole list if one name is unknown: drop those first
            known=() unknown=()
            for p in "${missing[@]}"; do
                if pacman -Si "$p" >/dev/null 2>&1; then known+=("$p"); else unknown+=("$p"); fi
            done
            [ ${#unknown[@]} -gt 0 ] && warn "not in the repos (skipped): ${unknown[*]}"
            [ ${#known[@]} -gt 0 ] && { run sudo pacman -S --needed --noconfirm "${known[@]}" \
                || warn "pacman failed; install the rest by hand: ${known[*]}"; }
        fi
        if [ ${#missing_aur[@]} -gt 0 ]; then
            helper=$(command -v yay || command -v paru || true)
            if [ -z "$helper" ]; then
                info "no AUR helper found: bootstrapping yay"
                tmp=$(mktemp -d)
                if run git clone -q --depth 1 https://aur.archlinux.org/yay-bin.git "$tmp/yay-bin" \
                    && (cd "$tmp/yay-bin" && run makepkg -si --noconfirm); then
                    helper=$(command -v yay || true)
                fi
                rm -rf "$tmp"
            fi
            if [ -n "$helper" ]; then
                run "$helper" -S --needed --noconfirm "${missing_aur[@]}" \
                    || warn "some AUR packages failed: ${missing_aur[*]}"
            else
                warn "no AUR helper (yay/paru); install by hand: ${missing_aur[*]}"
            fi
        fi
    else
        [ ${#missing[@]} -gt 0 ]     && warn "missing: ${missing[*]}"
        [ ${#missing_aur[@]} -gt 0 ] && warn "missing (AUR): ${missing_aur[*]}"
        info "re-run with --deps to install them"
    fi
    # UI fonts that aren't packaged (Space Grotesk, Chakra Petch)
    [ "$DEPS" = 1 ] && { "$REPO/packages/fonts.sh" || warn "some fonts failed to download"; }
fi

python3 -c 'import sys; sys.exit(sys.version_info < (3, 11))' 2>/dev/null \
    || die "python >= 3.11 is required for the design system (tomllib)"

# ── 2. symlinks ──────────────────────────────────────────────────────────────
step "Linking configs  ${DIM}(backups → ${BACKUP/#$HOME/\~})${N}"
backed_up=0
for entry in "${LINKS[@]}"; do
    src="$REPO/${entry%%:*}"
    rel="${entry#*:}"
    dst="$HOME/$rel"
    [ -e "$src" ] || { warn "missing in repo: ${entry%%:*}"; continue; }

    if [ -L "$dst" ] && [ "$(readlink -f "$dst")" = "$(readlink -f "$src")" ]; then
        info "$rel"
        continue
    fi
    if [ -e "$dst" ] || [ -L "$dst" ]; then
        run mkdir -p "$BACKUP/$(dirname "$rel")"
        run mv "$dst" "$BACKUP/$rel"
        backed_up=1
    fi
    run mkdir -p "$(dirname "$dst")"
    run ln -s "$src" "$dst"
    ok "$rel"
done
[ "$backed_up" = 1 ] && [ "$DRY" = 0 ] && info "previous files saved in ${BACKUP/#$HOME/\~}"

# ── 3. machine-local files ───────────────────────────────────────────────────
step "Machine-local files"
if [ -f "$HOME/.config/hypr/machine.lua" ]; then
    info "hypr/machine.lua exists (untouched)"
else
    run cp "$REPO/apps/hypr/machine.example.lua" "$HOME/.config/hypr/machine.lua"
    ok "created ~/.config/hypr/machine.lua — edit it for this machine's monitors/devices"
fi

# ── 4. commands & plugins ────────────────────────────────────────────────────
step "Tools"
run mkdir -p "$HOME/.local/bin"
run ln -sfn "$HOME/.config/design-system/ds.py" "$HOME/.local/bin/ds"
ok "ds → ~/.local/bin/ds"
run ln -sfn "$REPO/omen-kbd/omen-kbd" "$HOME/.local/bin/omen-kbd"
ok "omen-kbd → ~/.local/bin/omen-kbd (driver: sudo omen-kbd/install.sh)"
case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) warn "~/.local/bin is not on PATH (open a new shell)";; esac

if [ -d "$HOME/.tmux/plugins/tpm" ]; then
    info "tpm already installed"
else
    run git clone -q --depth 1 https://github.com/tmux-plugins/tpm "$HOME/.tmux/plugins/tpm"
    ok "tpm cloned (in tmux: prefix + I to install plugins)"
fi

# ── 5. design system ─────────────────────────────────────────────────────────
step "Design system"
if [ "$DRY" = 1 ]; then
    run python3 "$REPO/design-system/ds.py" check
else
    python3 "$REPO/design-system/ds.py" build
fi

step "Done"
info "log out and back in (or start Hyprland) to see everything together"
info "change the look: edit ~/.config/design-system/tokens.toml, then run: ds"
