"""Switch the active palette: remember it, rebuild, change the wallpaper."""
from __future__ import annotations

import subprocess
from pathlib import Path

from . import DSError, palettes
from .build import BuildReport, build
from .paths import WALLPAPER_SETTER
from .tokens import load_tokens


def set_wallpaper(path: str) -> bool:
    if not (path and WALLPAPER_SETTER.exists() and Path(path).exists()):
        return False
    result = subprocess.run([str(WALLPAPER_SETTER), path], stdout=subprocess.DEVNULL,
                            stderr=subprocess.DEVNULL)
    return result.returncode == 0           # e.g. 1 when awww is not installed


def use(name: str) -> tuple[BuildReport, str | None]:
    """Make `name` active. Returns the build report and the wallpaper set."""
    palettes.set_current(name)
    # wallpaper first: awww animates it in the background, so the apps recolour
    # while the new image grows in instead of before it
    wall = str(load_tokens().get("meta.wallpaper_path") or "")
    wall_set = set_wallpaper(wall)
    report = build()
    return report, (wall if wall_set else None)


def neighbour(step: int) -> str:
    """The palette `step` places away from the active one (wrapping)."""
    names = [p.name for p in palettes.switchable()]
    if not names:
        raise DSError("no palettes with wallpapers (run: ds sync)")
    cur = palettes.current()
    i = names.index(cur) if cur in names else -step
    return names[(i + step) % len(names)]
