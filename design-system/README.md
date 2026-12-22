# Desktop design system

One set of tokens → every app. Edit `tokens.toml`, run `ds`: all configs are
regenerated and running apps reload live.

## Commands

| Command | |
|---|---|
| `ds` | build every enabled target and reload apps |
| `ds build kitty rofi` | build only some targets (`--no-reload` to skip reloading) |
| `ds check` | render in memory, validate every token, WCAG contrast report |
| `ds show [palette]` | print every role as a colour swatch (any palette, without switching) |
| `ds list` | palettes and targets |
| `ds use <palette>` | switch palette (and wallpaper), then build |
| `ds sync [--force]` | generate palettes for new images in `wallpapers/` |
| `ds extract <image> [name]` | copy one image into `wallpapers/` and generate its palette |
| `ds rename <old> <new>` | rename a palette and its wallpaper file (the active palette follows) |
| `ds mode [name\|toggle]` | switch the style mode (`zen`, `sport`), then build; no argument lists them |
| `ds power` | set the power profile for the active mode and charger (the bar runs it when the charger changes) |
| `ds pick` | rofi thumbnail picker (`SUPER + W`) |
| `ds next` / `ds prev` | cycle wallpapers/palettes (`SUPER + ]` / `[`) |
| `ds --help`, `ds <command> --help` | usage |

The active palette is stored per machine in `~/.local/state/ds/palette`;
`palette` in `tokens.toml` is only the default for a fresh install.

A build is **all-or-nothing**: every template is rendered first, and nothing is
written unless all of them succeed (an unknown token fails the build).

## The three layers

1. **Palette** (`palettes/<name>.toml`): raw hexes named for what they *are*
   (`teal`, `surface0`). Every palette must define the same keys.
2. **Roles** (`tokens.toml` `[color]` / `[syntax]`): what a colour *means*
   (`accent`, `surface`, `error`, `syntax.keyword`). Templates only ever use
   roles, so `accent = "orange"` changes Hyprland borders, rofi, notifications, kitty
   tabs, the bar, lualine, Telescope and tmux together. A role can also turn a
   slot's hue: `icon_net = "accent -35"` is the accent rotated 35° (OKLCH, lifted
   to stay readable), so it is a new colour for every wallpaper; the bar icons
   use this, and btop's graphs, Neovim's mode colours and Yazi's select mode
   reuse the same `icon_*` hues. A mode can re-point roles too (zen sets
   `focus_end`).
3. **Scales**: `shape.*`, `space.*`, `font.*`, `effect.*`, `motion.*`.
4. **Mode** (`modes/<name>.toml`): a style layer on top, independent of the
   palette (any wallpaper works in any mode). It can override any scale above
   and adds `mode.*` tokens that say how the UI *reads*. Switch with
   `ds mode` / `SUPER + SHIFT + M`; the active one is per-machine state.

### Modes
| | zen (default, touring) | sport (HUD) |
|---|---|---|
| bar font | Space Grotesk | Chakra Petch |
| readouts | micro-labels: `CPU 12%`, `VOL 40%` | protocol: `SYS//06%`, `PWR ▮▮▮▯▯ 056`, `NET[82]` |
| gauges | sparklines | drawn segmented gauges (top 20% in the accent) |
| workspaces | `1 2 3`, accent line under the active one | `[01] ·02· ▶03◀` |
| nominal status | hidden: network connected, temperature < 75 °C, Bluetooth idle, battery full | always shown |
| extra stats | — | a Performance page: GPU, fan rpm, power draw |
| window layout | `scrolling`: one full-width window at a time, the others beside it on a strip you scroll | `dwindle`: windows split the screen, all visible |
| focus border | accent → a neighbouring hue, as a gradient (`color.focus_end`) | solid accent |
| window shadows | soft and wide | none: flat |
| corners | 4–6px | square (`radius_* = 0`); bar surfaces get 45° cuts on two opposite corners (`chamfer_sm` 3px, `chamfer_lg` 8px) |
| prompt | `configs ›` (the glyph turns red on failure) | `[configs] // 2.31s // E127 ▶`: run time and exit code |
| launcher / notifications | `›` prompt, app name above each notification | `RUN//` prompt, `app //` |
| notifications | held silently behind a bell and count in the bar; critical ones still show | shown at once, with any that zen held |
| lockscreen | clock, date, password | adds `SYS//LOCKED`, `T//` date, `PWR[045]`; `AUTH//` input |
| windows | all at full brightness | unfocused windows dim slightly (`effect.dim_inactive`) |
| motion | calm (bar 180–500ms, Hyprland ×1.2) | taut (bar 120–250ms, Hyprland ×0.7) |
| power, plugged in | `balanced` | `performance` |
| power, on battery | `low-power` | `balanced` |
| variable refresh | off | fullscreen apps |

Power is each mode's `[power]` table, applied by `ds power`
(`dskit/power.py`): the platform profile (fans, power limits) and the CPU's energy
preference. The refresh rate stays put, since changing it blanks the panel. Setting the profile needs write
access once: `sudo packages/power-access.sh` (or `make power`).

Both modes follow the same rules: values in the full foreground at the data
tier (fixed-width digits, so readouts never shift), labels small, uppercase and
muted, the main accent only for focus (active workspace, active window border,
hover), warning/error only for alerts. Fonts that aren't packaged come from
`packages/fonts.sh` (run by `install.sh --deps`).

The bar reads the mode from `theme.json`, which it watches, so a mode switch
restyles it in place; `Theme.qml` must stay identical across modes (a test
checks this).

### Shape rules (sharp system)
- small things (workspace cells, hover highlights, chips) → `radius_sm` (2px)
- windows, inputs, list rows, buttons → `radius_md` (3px)
- top-level surfaces (bar, launcher, dialogs, popups) → `radius_lg` (4px)
- notification cards → `radius_md`, the windows' own, so a card's corner lands on the window corner below it
- borders: focus/window `shape.border` (2px); floating outlines `shape.hairline` (1px)
- TUIs can't round corners, so `shape.term_border` picks box-drawing style (`single`/`rounded`)
- `space.gap_outer` is shared by window gaps, the bar and notifications, so all edges line up

### Surfaces
- `effect.glass`: background alpha of floating surfaces (rofi, wlogout, popups)
- notification cards are the terminal's own glass (`color.bg` at `effect.terminal`, blurred),
  set apart by a light rim and a faint wash of the app's hue behind
  the header (sport: chamfered plates outlined in the light accent); no shadow
- `effect.bar_glass` / `effect.bar_outline`: the top bar, tuned separately to melt into the wallpaper
- `effect.terminal`: kitty opacity; `effect.nvim_transparent` lets that show through Neovim
- Hyprland blurs behind all of them (layer rules in `hyprland.lua`)

## Managed apps

| Target | Output | Reload |
|---|---|---|
| kitty | `~/.config/kitty/ds-theme.conf` (included by kitty.conf) | SIGUSR1 |
| hyprland | `~/.config/hypr/ds.lua` (required by hyprland.lua) | `hyprctl reload` |
| quickshell (bar + notifications) | `~/.config/quickshell/Theme.qml` (tokens) + `theme.json` (colours) | colours fade in place (the bar watches `theme.json`); `hooks/quickshell.sh` restarts it only when `Theme.qml` changes |
| rofi | `~/.config/rofi/theme.rasi` | next launch |
| hyprlock | `~/.config/hypr/hyprlock.conf` | read each time it locks |
| fastfetch | `~/.config/fastfetch/config.jsonc`: keys in the bar's module hues; zen glyphs, sport `KRN//` labels | read each run |
| sddm | the login screen (`apps/sddm`): colours and strings in `theme.conf.user` | at the next login; needs `packages/sddm-theme.sh` once |
| android (off) | the phone over adb (`hooks/android.py`): dark mode, Material You accent, wallpaper (2 taps), Termux | in the background whenever the phone is connected; see [Android](#android) |
| cursor | the pointer theme `ds-cursors` in `~/.local/share/icons/` (Hyprland's own format + XCursor): small and quiet. Zen: Lucide icons (`assets/cursor-lucide/`; arrow, pointing hand, open/closed hand, …) in the soft grey `fg_muted` on a dark halo, no accent. Sport: a sharp notched dart with a thin accent outline, filled with the accent over links | `hooks/cursor.py` builds it, `hyprctl setcursor` shows it at once |
| icons | `~/.local/share/ds/icons/*.svg`: theme-coloured Lucide icons for apps that can't draw them (the lockscreen) | `hooks/icons.py` writes them |
| wlogout | `~/.config/wlogout/style.css` | next launch |
| nvim-colors / -lualine / -tokens | `~/.config/nvim/colors/ds.lua`, lualine theme, `lua/ds.lua` | `hooks/nvim.sh` (all open Neovims) |
| btop | `~/.config/btop/themes/ds.theme` + options | `hooks/btop.sh` |
| tmux | `~/.tmux/ds-theme.conf` (sourced by .tmux.conf) | `hooks/tmux.sh` |
| bash | `~/.config/bash/ds-theme.sh`: prompt + ble.sh highlighting | each shell re-loads at its next prompt |
| yazi | `~/.config/yazi/theme.toml` | next launch |
| cava | `~/.config/cava/config` | an open cava reloads it (`live-config`) |
| zen-chrome / zen-content / zen-prefs | `userChrome.css`, `userContent.css`, `user.js` in the Zen profile in use | `hooks/zen.py` copies them in; CSS applies live, `user.js` at next start |
| qt-colors / qt | `~/.config/qt6ct/colors/ds.conf` + `qt6ct.conf` (palette, font, Breeze style) | next launch of a Qt app |
| kde-colors | `~/.local/share/color-schemes/DesignSystem.colors` | `hooks/kde.py`: copied into `kdeglobals` and selected in `dolphinrc` |
| keyboard | `~/.config/omen-kbd/theme` (record of the inputs) | `omen-kbd theme`: HP OMEN zone colours (no-op elsewhere) |
| waybar-* | *(disabled; old bar kept as a fallback)* | SIGUSR2 |

## Android

**Off at the moment**: every target below has `enabled = false` in `targets.toml`.
Remove those lines to turn it back on.

The phone (realme Narzo 60, Android 15) follows the palette and mode like the
desktop: `ds`, `ds use`, `ds pick`, `ds mode` re-theme it **whenever it is
connected over adb** (USB preferred; the wireless pairing is the fallback). The
targets render into `~/.local/share/ds/android/`; `hooks/android.py` applies
them in the background, so `ds` never waits on the phone. An unplugged or
unauthorised phone is skipped with one line in `~/.local/state/ds/android.log`.
Each step only writes when something changed; `hooks/android.py
~/.local/share/ds/android --force` redoes everything.

| What | How | Notes |
|---|---|---|
| dark mode | `cmd uimode night yes/no` from the palette's variant | |
| accent | Material You overlay (`theme_customization_overlay_packages`): the accent as the Monet seed, style from the mode (zen `TONAL_SPOT`, sport `VIBRANT`) | the system Monet palette follows (fuji `#54ACAF` → `system_accent1_500 #278386`), so Google apps and Gboard do. **realme UI's own controls (Settings, quick-settings tiles) ignore it**: they use realme's preset accent (`color_theme_setting`, a preset index, not a colour). On realme `FIDELITY`/`CONTENT` render the same as `TONAL_SPOT`; `EXPRESSIVE` shifts the hue, so it isn't used |
| wallpaper | a 1080×2400 crop around the image's most detailed area, pushed to `Pictures/ds/`, then the system's crop-and-set screen opens (realme's wallpaper app) | **two taps** on the phone: "Lock screen and Home screen", then Apply (Android can't set it silently without root); only when the wallpaper changed; a new prompt replaces an old one |
| Termux | colours, JetBrainsMono Nerd Font Mono, the zen/sport prompt, fastfetch, btop, Yazi and Neovim colours (each only if installed) | applied at the next Termux session |

**Termux, one-time setup** (adb can't write into Termux's storage, so the bundle
goes to `/sdcard/ds/termux/` and a small script installs it). Connect the phone,
run `ds` once, then in Termux:

```sh
termux-setup-storage            # allow access to shared storage (tap Allow)
mkdir -p ~/.config/ds && cp /sdcard/ds/termux/.config/ds/sync.sh ~/.config/ds/sync.sh
echo '[ -f ~/.config/ds/sync.sh ] && . ~/.config/ds/sync.sh' >> ~/.bashrc
```

Every new Termux session then picks up the latest theme by itself.

Not possible without root: the system font, the system UI's corner radii and
shapes, and the status bar's look. Animation scales are left alone on purpose
(the phone runs at 0.5×). Settings: `[android]` in `tokens.toml` (screen
size, staging folder; `theme_style` per mode). Which phone: the serial in
`~/.local/state/ds/android-serial` (per machine, not in git: `adb devices`
shows it), or with none set, the one phone connected over USB.

## Template syntax

```
{{ color.accent }}                 #54acaf
{{ color.bg | rgba:effect.glass }} rgba(5, 8, 14, 0.78)    (CSS)
{{ color.bg | hexa:0.8 }}          #05080ecc               (rofi)
{{ color.bg | argb:0.8 }}          #cc05080e               (Qt / QML)
{{ color.accent | hypr:0.93 }}     rgba(54acafed)          (Hyprland)
{{ color.accent | rgb }}           84, 172, 175
{{ color.accent | sgr }}           84;172;175              (ANSI truecolour)
{{ color.accent | kde }}           84,172,175              (KDE .colors)
{{ shape.term_border | ratatui }}  plain                   (yazi border set)
{{ color.accent | bare }}          54acaf
{{ motion.fast | ms }}             150
{{ shape.term_border | lua }}      "single"                (quoted literal)
```

Alpha arguments can be numbers or token names. Also available:
`meta.name`, `meta.root` (this directory), `meta.home`, `meta.wallpaper_path` (absolute).

## Generated palettes

`dskit/generator.py` turns an image into a palette:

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

**New template filter.** Add a function to `dskit/template.py` and register it
with `@filter("name")` (`colour=True` if it takes a #rrggbb value). Add a case
to `tests/test_template.py`.

**New token.** Add it to the right section of `tokens.toml`; it is available as
`{{ section.key }}` straight away. Colour roles must name a palette slot, a `#rrggbb`, or a slot with a hue
turn (`"accent2 +25"`).

Hand-written files that existed before `ds` first overwrote them were saved
next to them as `*.pre-ds`.

## Architecture

`ds.py` only puts `dskit/` on the import path and calls `dskit.cli.main`.
Each module states its job in its docstring; `dskit/__init__.py` lists them
from the bottom layer up.

Design rules that keep it maintainable:
- **Pure core, thin shell.** Rendering (`tokens`, `template`, `targets`) never
  writes or runs anything, so any palette can be rendered and tested without
  switching to it (`load_tokens("moon")`).
- **Commands return data; `cli` prints it.** `build()` returns a
  `BuildReport`, `sync()` a `SyncReport`; no module below `cli` prints.
- **One home per fact.** Paths live in `paths`, colour maths in `color`, and
  user-tunable values in TOML files (`tokens.toml`, `targets.toml`).
- **All-or-nothing builds.** Everything is rendered before anything is written.

## Development

```sh
make test                                 # from the repo root: all suites
cd design-system
python3 -m unittest discover -s tests -t . # this suite only
python3 -m tests.snapshot --update         # after an intended output change
```

- `tests/test_snapshots.py` renders **every target for every palette** and
  compares digests with `tests/golden.json`, so a refactor that changes any
  generated file fails loudly, naming the palette and target. When a change
  *should* alter output (a template edit, a retuned palette), refresh the
  snapshots and commit `golden.json` along with the change.
- The generator snapshots need Pillow (`uv run --with pillow python3 -m
  unittest ...`); without it they are skipped.
- Every palette must also pass the WCAG contrast pairs in `dskit/checks.py`.
