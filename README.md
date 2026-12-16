<div align="center">

# configs

**An Arch + Hyprland desktop that themes itself from the wallpaper.**

Pick a wallpaper and the bar, terminal, editor, launcher, notifications, shell
and even the keyboard backlight all switch to colours taken from it.

</div>

- **One design system.** A single token file sets colour, corners, spacing,
  type and glass effects; every app's config is generated from it.
- **Wallpaper → theme.** Drop in an image and a readable palette (WCAG
  contrast checked) is generated from it. `SUPER + W` switches both together.
- **Keyboard too.** A small driver colours the HP OMEN four-zone keyboard to
  match, with no need to boot Windows.
- **Portable.** One script sets up a fresh machine; machine-specific values
  stay out of git.

## Quick start

```sh
git clone git@github.com:ASR-CuriousOne/configs.git ~/Programs/configs
cd ~/Programs/configs && ./install.sh --deps
```

Then log into Hyprland, and press `SUPER + W` to pick a wallpaper.

## Docs

| | |
|---|---|
| [Guide](docs/README.md) | install, daily use, keybindings, development |
| [Design system](design-system/README.md) | tokens, palettes, templates, the `ds` command |
| [Keyboard](omen-kbd/README.md) | the OMEN backlight driver and `omen-kbd` |
