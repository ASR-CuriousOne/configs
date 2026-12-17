"""Modes: a style layer on top of the palette (`ds mode`).

The palette decides the colours (per wallpaper); the mode decides how the UI
*reads*: icon style, labels, gauges, bar font, corners. Any palette works in
any mode. A mode file (modes/<name>.toml) has a [mode] table (exposed as
mode.* tokens) and may override any value section of tokens.toml
([shape], [font], [effect], ...).
"""
from __future__ import annotations

import tomllib

from . import DSError
from .paths import MODE_STATE, MODES, TOKENS_FILE

DEFAULT = "zen"


def names() -> list[str]:
    return sorted(p.stem for p in MODES.glob("*.toml")) if MODES.is_dir() else []


def load(name: str) -> dict:
    path = MODES / f"{name}.toml"
    if not path.exists():
        raise DSError(f"no mode '{name}' (have: {', '.join(names()) or 'none'})")
    data = tomllib.loads(path.read_text())
    data.setdefault("mode", {})["name"] = name
    return data


def current() -> str:
    """The state file's mode if valid, else tokens.toml's `mode`, else DEFAULT."""
    have = names()
    if MODE_STATE.exists():
        name = MODE_STATE.read_text().strip()
        if name in have:
            return name
    name = tomllib.loads(TOKENS_FILE.read_text()).get("mode", DEFAULT)
    return name if name in have else (have[0] if have else "")


def set_current(name: str) -> None:
    load(name)                                  # validate
    MODE_STATE.parent.mkdir(parents=True, exist_ok=True)
    MODE_STATE.write_text(name + "\n")


def toggle() -> str:
    """The next mode after the current one (with two modes: the other one)."""
    have = names()
    if not have:
        raise DSError("no modes in modes/")
    cur = current()
    return have[(have.index(cur) + 1) % len(have)] if cur in have else have[0]
