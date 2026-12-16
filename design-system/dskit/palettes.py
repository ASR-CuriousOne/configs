"""Palette files (palettes/*.toml) and which one is active on this machine."""
from __future__ import annotations

import tomllib
from dataclasses import dataclass
from pathlib import Path

from . import DSError
from .paths import PALETTES, STATE, TOKENS_FILE, expand


@dataclass(frozen=True)
class Palette:
    name: str
    path: Path
    meta: dict
    wallpaper: Path | None      # resolved; may not exist

    @property
    def generated(self) -> bool:
        """Made by `ds sync`/`extract` (and safe for `sync --force` to redo)."""
        return bool(self.meta.get("generated"))

    @property
    def has_wallpaper(self) -> bool:
        return self.wallpaper is not None and self.wallpaper.exists()

    def load(self) -> dict:
        return tomllib.loads(self.path.read_text())


def _from_file(path: Path) -> Palette:
    meta = tomllib.loads(path.read_text()).get("meta", {})
    wall = meta.get("wallpaper")
    return Palette(path.stem, path, meta, expand(wall).resolve() if wall else None)


def all_palettes() -> list[Palette]:
    return [_from_file(p) for p in sorted(PALETTES.glob("*.toml"))]


def get(name: str) -> Palette:
    path = PALETTES / f"{name}.toml"
    if not path.exists():
        raise DSError(f"no palette palettes/{name}.toml")
    return _from_file(path)


def exists(name: str) -> bool:
    return (PALETTES / f"{name}.toml").exists()


def switchable() -> list[Palette]:
    """Palettes whose wallpaper is present: the ones `pick`/`next` offer."""
    return [p for p in all_palettes() if p.has_wallpaper]


# ── active palette (per-machine state) ───────────────────────────────────────
def current() -> str:
    """The state file's palette if valid, else tokens.toml's default."""
    if STATE.exists():
        name = STATE.read_text().strip()
        if exists(name):
            return name
    return tomllib.loads(TOKENS_FILE.read_text()).get("palette", "")


def set_current(name: str) -> None:
    get(name)                               # validate
    STATE.parent.mkdir(parents=True, exist_ok=True)
    STATE.write_text(name + "\n")
