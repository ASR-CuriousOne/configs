"""Resolve a palette + tokens.toml into one flat token dict.

  {"meta.name": "fuji", "color.bg": "#05080e", "shape.radius_md": 3, ...}

Sections and where their values come from:
  meta.*     the palette's [meta] table, plus computed root/home/
             wallpaper_path/accent2_source
  palette.*  the palette's raw slots
  color.* syntax.*   roles in tokens.toml, each naming a palette slot (or #hex)
  ansi.*     the palette's [ansi] table (slot names or #hex)
  shape.* space.* font.* effect.* motion.*   plain values from tokens.toml,
             overridden by the active mode's file (modes/<name>.toml)
  mode.*     the mode's [mode] table (mode.name, labels, gauge style, ...)
"""
from __future__ import annotations

import tomllib
from pathlib import Path

from . import DSError, modes, palettes
from .color import is_hex
from .paths import ROOT, TOKENS_FILE, expand

ROLE_SECTIONS = ("color", "syntax")
VALUE_SECTIONS = ("shape", "space", "font", "effect", "motion")


def _resolve(section: str, table: dict, raw: dict) -> dict:
    """Role table -> hex values: each entry is a palette slot name or a #hex."""
    out = {}
    for key, value in table.items():
        if is_hex(value):
            out[key] = value.lower()
        elif isinstance(value, str) and value in raw:
            out[key] = raw[value].lower()
        else:
            raise DSError(f"{section}.{key} = {value!r}: not a palette key or #rrggbb")
    return out


def _meta_tokens(meta: dict) -> dict:
    wall = meta.get("wallpaper", "")
    return {
        **{f"meta.{k}": v for k, v in meta.items()},
        "meta.root": str(ROOT),
        "meta.home": str(Path.home()),         # for configs that can't expand ~
        "meta.wallpaper_path": str(expand(wall)) if wall else "",
        # "real" if accent2 was found in the wallpaper, else "invented" (omen-kbd)
        "meta.accent2_source": "real" if meta.get("accent2_from_image", True) else "invented",
    }


def load_tokens(palette: str | None = None, mode: str | None = None) -> dict:
    """Tokens for `palette` and `mode` (default: the active ones)."""
    tokens = tomllib.loads(TOKENS_FILE.read_text())
    mode_name = mode or modes.current()
    style = modes.load(mode_name) if mode_name else {"mode": {}}
    pal = palettes.get(palette or palettes.current()).load()
    raw = pal["palette"]
    for key, value in raw.items():
        if not is_hex(value):
            raise DSError(f"palette.{key} = {value!r} is not #rrggbb")

    flat: dict[str, object] = _meta_tokens(pal.get("meta", {}))
    flat.update({f"palette.{k}": v.lower() for k, v in raw.items()})
    for section, table in ((s, tokens[s]) for s in ROLE_SECTIONS):
        flat.update({f"{section}.{k}": v for k, v in _resolve(section, table, raw).items()})
    flat.update({f"ansi.{k}": v for k, v in _resolve("ansi", pal["ansi"], raw).items()})
    for section in VALUE_SECTIONS:
        values = {**tokens.get(section, {}), **style.get(section, {})}   # mode wins
        flat.update({f"{section}.{k}": v for k, v in values.items()})
    flat.update({f"mode.{k}": v for k, v in style["mode"].items()})
    return flat
