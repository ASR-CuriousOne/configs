# Guide

Everything about installing, using and changing this setup. The short
version is in the [main README](../README.md).

## Install

```sh
git clone git@github.com:ASR-CuriousOne/configs.git ~/Programs/configs
cd ~/Programs/configs
./install.sh --deps      # installs packages, links configs, builds the theme
```

Then log into Hyprland. `install.sh` is idempotent, so re-run it after pulling
changes. Options: `--dry-run` shows what it would do, and plain `./install.sh`
skips package installation.

What it does:
1. Checks `packages/pacman.txt` + `packages/aur.txt`; `--deps` installs anything missing (pacman, plus yay/paru for the AUR).
2. Symlinks each config into `$HOME`. Anything already there is moved to
   `~/.local/state/dotfiles-backup/<timestamp>/`.
3. Creates `~/.config/hypr/machine.lua` from the example (machine-specific settings).
4. Installs the `ds` and `omen-kbd` commands (`~/.local/bin/`) and tmux's plugin manager.
5. Runs `ds` to generate every theme file.

Because configs are **symlinks into this repo**, editing a live config
(e.g. `~/.config/hypr/hyprland.lua`) edits the repo. Commit when you're happy.

## Changing the look

```sh
$EDITOR ~/.config/design-system/tokens.toml   # e.g. accent = "orange", radius_md = 0
ds            # regenerate + live-reload every app
ds check      # validate + WCAG contrast report
ds show       # colour swatches in the terminal
ds use NAME   # switch palette (and its wallpaper)
```

## Wallpapers → themes

Every image in `design-system/wallpapers/` has its own palette, so switching
wallpaper switches the whole theme.

```sh
cp ~/Pictures/new.jpg ~/.config/design-system/wallpapers/
ds sync       # generate palettes for any new images
ds pick       # thumbnail picker (also SUPER + W)
ds next/prev  # cycle (also SUPER + ] / [)
```

Generated palettes keep fuji's contrast levels and take only their hues from
the image. Hand-tune one by editing its `palettes/*.toml` and removing
`generated = true`; after that, sync won't overwrite it.

Full details: [`design-system/README.md`](../design-system/README.md).

## Keyboard backlight (HP OMEN)

`omen-kbd/` is a small kernel driver and command that set the keyboard colours
from Linux, alongside the in-kernel `hp_wmi` driver. `ds` themes the keyboard
too: warm sides, a cold middle and a white WASD, all from the wallpaper.

```sh
make driver                   # once per machine (DKMS, autoload, udev; needs sudo)
omen-kbd preview              # check the colour ranges on the keys
```

Setup, tuning and how it works: [`omen-kbd/README.md`](../omen-kbd/README.md).
On machines without this keyboard, the step does nothing.

## Keybindings

| Keys | Action |
|---|---|
| `SUPER + Return` | terminal (kitty) |
| `SUPER + R` | launcher (rofi) |
| `SUPER + SHIFT + V` | clipboard history: `Enter` copies it again, `Shift + Delete` forgets it. `cliphist wipe` forgets everything |
| `SUPER + B` / `F` | browser / file manager |
| `SUPER + X` | close window |
| `SUPER + M` | fullscreen |
| `SUPER + V` | toggle floating |
| `SUPER + 1…0` | workspace · `+ SHIFT` move window there |
| `SUPER + arrows` | move window |
| `SUPER + ALT + arrows` / wheel | move the focus (in zen this scrolls the strip) |
| `SUPER + Z` | zen: this window half width (for two side by side) / full width again |
| `SUPER + Escape` | power menu (wlogout) |
| `SUPER + W` | pick a wallpaper (switches the whole theme) |
| `SUPER + ]` / `[` | next / previous wallpaper |
| `SUPER + SHIFT + M` | switch mode: zen (touring) ↔ sport (HUD); also the power profile |
| `SUPER + N` | show the notifications zen is holding |
| `SUPER + L` | lock the screen (hyprlock) |
| `SUPER + SHIFT + W` | restart the bar |
| `SUPER + SHIFT + C` | colour picker |
| `PRINT` / `SUPER + PRINT` / `SUPER + SHIFT + PRINT` | screenshot: screen / window / region |
| the same + `CTRL` | screen recording, with sound; any of them again stops it. Saved in `~/Videos/Recordings` and copied, ready to paste |
| `SUPER + O` | screen off |
| `SUPER + CTRL + SHIFT + Q` | exit Hyprland (or use the power menu) |

## The bar

Everything happens inside the bar (the calendar is the one popup).

Icons are [Lucide](https://lucide.dev) line icons, each module in its own hue
(`icon_*` roles in `tokens.toml`, so they follow every palette); the numbers
stay neutral. In zen the icon is the label, in sport it leads the protocol
label (`AUD 065`). To add one: put its name in
`apps/quickshell/tools/lucide.py` and run it.

**Left — clock · media · telemetry strip**
- Clock: click for the calendar, right-click for the full date.
- Media (any player: Spotify, browsers, …; hover for the track): click to
  play/pause, scroll for next/previous, right-click to switch players. The
  visualizer moves with the audio (needs `cava`).
- Telemetry strip: one footprint, three pages (four in sport). Click to cycle **Idle → Hardware
  (CPU, memory, temperature) → Connectivity (network, Bluetooth)**, and in sport
  **→ Performance (GPU load and temperature, fastest fan in rpm, power draw)**; right-click
  for btop / nmtui / bluetoothctl. Idle is a single `◇ SYS` anchor that turns
  into `◆` with the most serious alert, and `+N` if there are more. Hover lists
  them all, click jumps to the page it is on, right-click dismisses them until
  they clear or get worse. Alerts: CPU ≥ 75 °C, GPU ≥ 80 °C, CPU or memory
  ≥ 90%, network down, each for 10 s; red from 85 °C, 87 °C and 96% memory. On the other pages, the tick of a page with an alert is coloured.
  Also `quickshell ipc call strip next` / `strip page N` / `strip alerts` / `strip dismiss`.
  On Performance, `BAT` is what the whole laptop draws on battery and `CHP` the
  processor plus GPU when plugged in. A sleeping NVIDIA card is never woken
  (`GPU//SLEEP`), and while the page isn't showing it is only checked every 30 s.

**Centre — workspaces**: zen shows the apps on each workspace as icons
(terminal, browser, editor, files…; an empty one is a dot) and the active one
on an accent pill that glides as you switch; hover for the number. Sport shows
`[01] ▶03◀`. Scroll to cycle. App → icon rules: `appIcons` in
`apps/quickshell/Workspaces.qml`.

**Right — recording · bell · contextual slot · battery**
- Recording: a red dot and the running time while the screen is being recorded; click to stop.
- Bell: zen holds notifications (critical ones still show) and counts them
  here; hover for the apps. Click or `SUPER + N` shows them, oldest first, three
  at a time; right-click clears them. Switching to sport shows them too. Also
  `quickshell ipc call notify release|clear|status`. The bell hides when empty.
  Apps in tmux reach it too, from any window; one that only rings the terminal bell gets
  a notification unless you are looking at it (`apps/tmux/bell.sh`).
- At rest: night light (`CCT`) and volume. Scroll them to adjust (±100K, ±1%);
  click the night light to turn it on or off, click volume for
  pavucontrol, right-click to mute. Volume goes up to 150%: past 100% a small
  `MAX` appears and the gauge refills in the warning colour.
- Any change to volume, output device, brightness or night light takes over the
  same slot for 1.5 s with a live readout and gauge, then fades back.
  (Brightness keys ping it: `quickshell ipc call slot brightness`.)
- Battery: click for the time left. It turns red, with a notification in both modes, at
  20% and 10%, and when the **voltage** drops under load (below 83% of the design
  voltage). The last one is for a worn battery, which can cut out while it still
  shows 30%. Plugging in clears them. Limits: top of `apps/quickshell/BatteryWatch.qml`.

**Night light**: the screen warms up slowly from 19:00 to 20:00 (4000K) and goes back from
6:30 to 7:00. Click it in the bar or press `SUPER + SHIFT + N` to turn it on or off until
the schedule next changes it; scroll for the warmth, which is remembered. A tint takes light away,
so the backlight goes up to make up for it, as far as it can: at full brightness there is no
room left. Times and limits: top of `apps/quickshell/Night.qml`.

**Dimming**: after 5 minutes without input (2 on battery) the screen fades to 15%; any
key or mouse move brings the brightness back. A playing video holds it off. It never
locks or turns the screen off. Times and level: top of `apps/quickshell/Idle.qml`.

**Mouse pointer**: drawn from the theme by `ds` (`design-system/hooks/cursor.py`),
so it changes with the palette and mode. It hides as soon as you type and after 3 s
without moving (`cursor` in `apps/hypr/hyprland.lua`); move the mouse to bring it back.

## What you edit vs what is generated

| App | You edit (tracked) | Generated by `ds` (untracked) |
|---|---|---|
| Hyprland | `apps/hypr/hyprland.lua` | `~/.config/hypr/ds.lua` |
| Quickshell bar | `apps/quickshell/*.qml` | `apps/quickshell/Theme.qml` + `theme.json` |
| Neovim | `apps/nvim/init.lua` (the index), `apps/nvim/lua/{config,plugins,languages,tools}/`, `apps/clangd/config.yaml` (C++ hints) | `apps/nvim/colors/ds.lua`, `apps/nvim/lua/ds.lua`, lualine theme |
| kitty | `apps/kitty/kitty.conf` | `~/.config/kitty/ds-theme.conf` |
| tmux | `apps/tmux/tmux.conf` | `~/.tmux/ds-theme.conf` |
| rofi | `apps/rofi/config.rasi` | `~/.config/rofi/theme.rasi` |
| wlogout | `apps/wlogout/layout` | `~/.config/wlogout/style.css` |
| fastfetch | — | `~/.config/fastfetch/config.jsonc` |
| hyprlock | — | `~/.config/hypr/hyprlock.conf` (+ icons in `~/.local/share/ds/icons/`) |
| login screen (SDDM) | `apps/sddm/Main.qml`, `theme.conf` (header text); then `make login` | `~/.local/state/ds/sddm.conf`, copied to `/var/lib/ds-sddm/` |
| btop | — (btop owns `btop.conf`) | `themes/ds.theme` + 3 patched options |
| bash | `apps/bash/bashrc` | `~/.config/bash/ds-theme.sh` (prompt + ble.sh) |
| yazi | — | `~/.config/yazi/theme.toml` |
| cava | — | `~/.config/cava/config` |
| Zen Browser | — | interface + browser pages via `userChrome.css`/`userContent.css`, settings via `user.js` (copied into the active profile). Websites only get their dark mode. |
| Dolphin / Qt apps | — | `~/.config/qt6ct/` (palette, font, style) + KDE colours in `kdeglobals`/`dolphinrc` |
| keyboard | `omen-kbd/led-colors.toml` | zone colours written to the driver |

Generated files start with `ds:generated — DO NOT EDIT` and name their template.

## Machine-local files (never committed)
- `~/.config/hypr/machine.lua`: monitors, paired Bluetooth devices, input quirks (template: `apps/hypr/machine.example.lua`)
- `~/.bashrc.local`: shell additions for one machine

## Development

```sh
make            # list tasks
make test       # design-system + keyboard test suites
make check      # validate the active theme (renders + WCAG contrast)
make dry-run    # what install.sh would do
```

- The design system's snapshot tests render every app for every palette and
  compare the results with `design-system/tests/golden.json`. A refactor
  can't silently change a generated file. After an intended change, refresh
  the snapshots (see [`design-system/README.md`](../design-system/README.md#development)).
- Code conventions: [`design-system/README.md`](../design-system/README.md#architecture)
  and [`omen-kbd/README.md`](../omen-kbd/README.md#development).
- Commit messages: one short line.
