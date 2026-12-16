# Desktop design system

One set of tokens → every app. Edit `tokens.toml`, run `ds`: all configs are
regenerated and running apps reload live.

```
tokens.toml        colour roles, syntax roles, shape, spacing, type, effects, motion
palettes/*.toml    raw colours, 16 ANSI colours, wallpaper (one file per palette)
wallpapers/        images referenced by palettes
templates/         one template per app, using {{ token }} placeholders
targets.toml       template → output path → reload command (enable/disable apps)
hooks/             reload scripts too long to inline in targets.toml
ds.py              the renderer; installed as `ds` (~/.local/bin/ds)
palette_gen.py     wallpaper → palette generator (used by `ds sync` / `extract`)
```

## Commands

| Command | |
|---|---|
| `ds` | build every enabled target and reload apps |
| `ds build kitty rofi` | build only some targets (`--no-reload` to skip reloading) |
| `ds check` | render in memory, validate every token, WCAG contrast report |
| `ds show` | print every role as a colour swatch |
| `ds list` | palettes and targets |
| `ds use <palette>` | switch palette (and wallpaper), then build |
| `ds sync [--force]` | generate palettes for new images in `wallpapers/` |
| `ds extract <image> [name]` | copy one image into `wallpapers/` and generate its palette |
| `ds pick` | rofi thumbnail picker (`SUPER + W`) |
| `ds next` / `ds prev` | cycle wallpapers/palettes |

The active palette is stored per machine in `~/.local/state/ds/palette`;
`palette` in `tokens.toml` is only the default for a fresh install.

A build is **all-or-nothing**: every template is rendered first, and nothing is
written unless all of them succeed (an unknown token fails the build).

## The three layers

1. **Palette** (`palettes/<name>.toml`): raw hexes named for what they *are*
   (`teal`, `surface0`). Every palette must define the same keys.
2. **Roles** (`tokens.toml` `[color]` / `[syntax]`): what a colour *means*
   (`accent`, `surface`, `error`, `syntax.keyword`). Templates only ever use
   roles, so `accent = "orange"` changes Hyprland borders, rofi, mako, kitty
   tabs, the bar, lualine, Telescope and tmux together.
3. **Scales**: `shape.*`, `space.*`, `font.*`, `effect.*`, `motion.*`.

### Shape rules (sharp system)
- small things (workspace cells, hover highlights, chips) → `radius_sm` (2px)
- windows, inputs, list rows, buttons → `radius_md` (3px)
- top-level surfaces (bar, launcher, notifications, dialogs, popups) → `radius_lg` (4px)
- borders: focus/window `shape.border` (2px); floating outlines `shape.hairline` (1px)
- TUIs can't round corners, so `shape.term_border` picks box-drawing style (`single`/`rounded`)
- `space.gap_outer` is shared by window gaps, the bar and mako, so all edges line up

### Surfaces
- `effect.glass`: background alpha of floating surfaces (rofi, mako, wlogout, popups)
- `effect.bar_glass` / `effect.bar_outline`: the top bar, tuned separately to melt into the wallpaper
- `effect.terminal`: kitty opacity; `effect.nvim_transparent` lets that show through Neovim
- Hyprland blurs behind all of them (layer rules in `hyprland.lua`)

## Managed apps

| Target | Output | Reload |
|---|---|---|
| kitty | `~/.config/kitty/ds-theme.conf` (included by kitty.conf) | SIGUSR1 |
| hyprland | `~/.config/hypr/ds.lua` (required by hyprland.lua) | `hyprctl reload` |
| quickshell | `~/.config/quickshell/Theme.qml` (QML singleton) | `hooks/quickshell.sh` (restart) |
| rofi | `~/.config/rofi/theme.rasi` | next launch |
| mako | `~/.config/mako/config` | `makoctl reload` |
| wlogout | `~/.config/wlogout/style.css` | next launch |
| nvim-colors / -lualine / -tokens | `~/.config/nvim/colors/ds.lua`, lualine theme, `lua/ds.lua` | `hooks/nvim.sh` (all open Neovims) |
| btop | `~/.config/btop/themes/ds.theme` + options | `hooks/btop.sh` |
| tmux | `~/.tmux/ds-theme.conf` (sourced by .tmux.conf) | `hooks/tmux.sh` |
| bash | `~/.config/bash/ds-theme.sh`: prompt + ble.sh highlighting | each shell re-loads at its next prompt |
| keyboard | `~/.config/omen-kbd/theme` (record of the inputs) | `omen-kbd theme`: HP OMEN zone colours (no-op elsewhere) |
| waybar-* | *(disabled; old bar kept as a fallback)* | SIGUSR2 |

## Template syntax

```
{{ color.accent }}                 #54acaf
{{ color.bg | rgba:effect.glass }} rgba(5, 8, 14, 0.78)    (CSS)
{{ color.bg | hexa:0.8 }}          #05080ecc               (rofi, mako)
{{ color.bg | argb:0.8 }}          #cc05080e               (Qt / QML)
{{ color.accent | hypr:0.93 }}     rgba(54acafed)          (Hyprland)
{{ color.accent | rgb }}           84, 172, 175
{{ color.accent | sgr }}           84;172;175              (ANSI truecolour)
{{ color.accent | bare }}          54acaf
{{ motion.fast | ms }}             150
{{ shape.term_border | lua }}      "single"                (quoted literal)
```

Alpha arguments can be numbers or token names. Also available:
`meta.name`, `meta.root` (this directory), `meta.wallpaper_path` (absolute).

## Generated palettes

`palette_gen.py` turns an image into a palette:

1. A chroma-weighted hue histogram finds the image's most vivid dominant hue
   (`accent`) and a clearly different second one (`accent2`). If the image
   has only one real colour, `accent2` is an analogous neighbour hue instead,
   and `meta.accent2_from_image = false` records that (the keyboard uses it).
2. The neutrals (backgrounds, surfaces, text) are tinted toward the hue of the
   image's dark pixels.
3. Lightness and chroma come from the hand-tuned fuji palette, so only hues
   vary and contrast stays the same. Every colour is then checked against the
   background, and its lightness is raised until it reaches its target.
4. Red/green/blue… slots snap to an accent when close, else lean toward it.

All maths is in OKLCH (perceptual). Pillow is required; if it is missing, `ds`
re-runs itself through `uv` with Pillow provided automatically.

### Palette slots
Every palette defines: neutrals `base … bright`, `accent`, `accent_light`,
`accent_deep`, `accent2`, `accent2_light`, and hue slots `red(_light)`, `orange`,
`yellow`, `green`, `cyan(_light)`, `blue(_light)`, `purple(_light)`, plus `[ansi]`.

## Recipes

**New palette.** Drop an image in `wallpapers/` and run `ds sync`, or copy
`palettes/fuji.toml` and hand-pick the hexes. Run `ds check` for contrast.

**New app.** Add `templates/<app>.<ext>`, add a `[[target]]` to `targets.toml`.
If the app's config also has hand-written settings, either have it include the
generated file (kitty, tmux, hyprland do this) or use `mode = "region"` with
`ds:begin <name>` / `ds:end <name>` markers in that file.

**Opt an app out.** `enabled = false` on its target.

Hand-written files that existed before `ds` first overwrote them were saved
next to them as `*.pre-ds`.
