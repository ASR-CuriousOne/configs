"""dskit: the engine behind the `ds` command.

Modules, from the bottom up:

  paths       where everything lives (repo files, per-machine state, cache)
  color       colour maths shared by everything: hex, WCAG contrast, OKLCH
  palettes    palette files on disk and which one is active
  tokens      palette + tokens.toml -> one flat {"color.bg": "#05080e", ...} dict
  template    the {{ token | filter:arg }} template language
  targets     targets.toml entries, rendered into (path, content) pairs
  build       write rendered targets to disk and reload the apps
  checks      WCAG contrast report
  generator   wallpaper image -> palette .toml (needs Pillow)
  wallpapers  wallpapers/ folder: sync, extract, thumbnails, rofi picker
  switch      change the active palette (and wallpaper)
  cli         argument parsing and terminal output for `ds`

Pure logic (color, tokens, template, targets, generator) never writes files
or runs programs, so it can be tested without touching the desktop.
"""


class DSError(Exception):
    """A user-facing error: printed as `ds: <message>`, exit status 1."""
