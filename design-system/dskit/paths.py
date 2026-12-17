"""Where things live. Everything else imports paths from here."""
from __future__ import annotations

import os
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent      # the design-system directory
TOKENS_FILE = ROOT / "tokens.toml"
TARGETS_FILE = ROOT / "targets.toml"
PALETTES = ROOT / "palettes"
MODES = ROOT / "modes"
TEMPLATES = ROOT / "templates"
WALLPAPERS = ROOT / "wallpapers"
ENTRY = ROOT / "ds.py"                             # re-exec'd through uv for Pillow

_state = Path(os.environ.get("XDG_STATE_HOME", Path.home() / ".local" / "state"))
_cache = Path(os.environ.get("XDG_CACHE_HOME", Path.home() / ".cache"))

# The active palette is per-machine state (not tracked in git); tokens.toml's
# `palette` is only the default for machines that never ran `ds use`.
STATE = _state / "ds" / "palette"
MODE_STATE = _state / "ds" / "mode"      # active mode, same idea
THUMBS = _cache / "ds" / "thumbs"
WALLPAPER_SETTER = Path.home() / ".config" / "hypr" / "themeSwitcher.sh"

IMAGE_EXT = {".jpg", ".jpeg", ".png", ".webp"}
MARK = "ds:generated"           # present in every generated file's header


def expand(path: str) -> Path:
    """~-expand; relative paths are taken relative to the design-system dir."""
    p = Path(os.path.expanduser(path))
    return p if p.is_absolute() else ROOT / p
