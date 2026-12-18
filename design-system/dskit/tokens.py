"""Resolve a palette + tokens.toml into one flat token dict.

  {"meta.name": "fuji", "color.bg": "#05080e", "shape.radius_md": 3, ...}

Sections and where their values come from:
  meta.*     the palette's [meta] table, plus computed root/home/
             wallpaper_path/accent2_source
  palette.*  the palette's raw slots
  color.* syntax.*   roles in tokens.toml, each naming a palette slot (or #hex)
  ansi.*     the palette's [ansi] table (slot names or #hex)
  shape.* space.* font.* effect.* motion.* android.* power.*   plain values from tokens.toml,
             overridden by the active mode's file (modes/<name>.toml)
  mode.*     the mode's [mode] table (mode.name, labels, gauge style, ...)
"""
from __future__ import annotations

import re
import tomllib
from pathlib import Path

from . import DSError, modes, palettes
from .color import hex_to_oklch, hue_dist, is_hex, oklch_to_hex
from .paths import ROOT, TOKENS_FILE, expand

ROLE_SECTIONS = ("color", "syntax")
VALUE_SECTIONS = ("shape", "space", "font", "effect", "motion", "android", "power")


BAR_FAINT_MIN = 2.0         # the bar's faintest labels (fg_faint) reach this contrast …


def bar_glass(base: float, bg: str, faint: str, backdrop: str | None) -> float:
    """… over the wallpaper's top strip seen through the bar: the smallest bar
    alpha (from `base` up, 0.05 steps) where fg_faint on bg-over-backdrop
    reaches BAR_FAINT_MIN. Dark wallpapers keep `base`; light skies thicken it."""
    if not backdrop:
        return base
    from .color import contrast, hex_to_rgb
    b, d = hex_to_rgb(bg), hex_to_rgb(backdrop)
    alpha = base
    while alpha < 0.95:
        mix = "#{:02x}{:02x}{:02x}".format(*(round(alpha * x + (1 - alpha) * y) for x, y in zip(b, d)))
        if contrast(faint, mix) >= BAR_FAINT_MIN:
            break
        alpha = round(alpha + 0.05, 2)
    return alpha


DERIVED = re.compile(r"^([a-z0-9_]+)\s*([+-]\d+(?:\.\d+)?)$")
DERIVED_MIN_L = 0.72        # rotated colours are lifted to at least this OKLCH lightness
DERIVED_MIN_SEP = 18        # degrees: rotated roles of one family (icon_*) stay this far apart
DERIVED_MAX_PUSH = 30       # … by nudging the later one, at most this many degrees


def derive(base: str, degrees: float, lift: float = 0.0) -> str:
    """`base` with its OKLCH hue turned by `degrees`; same chroma, and at least
    DERIVED_MIN_L lightness so it stays readable on the dark surfaces
    (`lift` raises it further: see _separate)."""
    L, C, h = hex_to_oklch(base)
    return oklch_to_hex(min(0.92, max(L, DERIVED_MIN_L) + lift), C, (h + degrees) % 360)


def _alike(a: str, b: str) -> bool:
    la, _, ha = hex_to_oklch(a)
    lb, _, hb = hex_to_oklch(b)
    return hue_dist(ha, hb) < DERIVED_MIN_SEP and abs(la - lb) < 0.08


def _separate(base: str, degrees: float, taken: list[str]) -> str:
    """derive(base, degrees), nudged (5° steps either way, the smallest that
    works, up to DERIVED_MAX_PUSH) when it looks like a colour already in
    `taken`. Two signature colours close in hue make their rotated fans
    overlap; this keeps e.g. the CPU and memory icons apart without touching
    roles that don't clash. When the hues are too crowded for any nudge to
    clear (a palette whose colours all sit in one region), it is made lighter
    instead, keeping its hue. A base colour itself (±0) never moves."""
    out = derive(base, degrees)
    if degrees == 0 or not any(_alike(out, t) for t in taken):
        return out
    for extra in range(5, DERIVED_MAX_PUSH + 1, 5):
        for d in (extra, -extra):
            c = derive(base, degrees + d)
            if not any(_alike(c, t) for t in taken):
                return c
    for lift in (0.08, 0.12, 0.16):
        c = derive(base, degrees, lift)
        if not any(_alike(c, t) for t in taken):
            return c
    return out


def _resolve(section: str, table: dict, raw: dict) -> dict:
    """Role table -> hex values. Each entry is a palette slot name, a #hex, or
    a slot with a hue rotation ("accent +40"): a colour that is new for every
    wallpaper but always related to its signature colours. Rotated roles of
    one family (the name up to the first `_`, e.g. icon_*) are kept apart in
    declaration order: see _separate."""
    out = {}
    # the family's base colours (±0) are fixed, so they are reserved first and
    # the rotated ones make room around them
    family: dict[str, list[str]] = {}
    for key, value in table.items():
        m = DERIVED.match(value) if isinstance(value, str) else None
        if m and m.group(1) in raw and float(m.group(2)) == 0:
            family.setdefault(key.split("_")[0], []).append(derive(raw[m.group(1)], 0))
    for key, value in table.items():
        m = DERIVED.match(value) if isinstance(value, str) else None
        if is_hex(value):
            out[key] = value.lower()
        elif isinstance(value, str) and value in raw:
            out[key] = raw[value].lower()
        elif m and m.group(1) in raw:
            taken = family.setdefault(key.split("_")[0], [])
            out[key] = _separate(raw[m.group(1)], float(m.group(2)), taken)
            if float(m.group(2)) != 0:                 # bases are already reserved
                taken.append(out[key])
        else:
            raise DSError(f"{section}.{key} = {value!r}: not a palette key, #rrggbb or 'key +deg'")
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
    for section in ROLE_SECTIONS:
        table = {**tokens[section], **style.get(section, {})}         # a mode can re-point roles
        flat.update({f"{section}.{k}": v for k, v in _resolve(section, table, raw).items()})
    flat.update({f"ansi.{k}": v for k, v in _resolve("ansi", pal["ansi"], raw).items()})
    for section in VALUE_SECTIONS:
        values = {**tokens.get(section, {}), **style.get(section, {})}   # mode wins
        flat.update({f"{section}.{k}": v for k, v in values.items()})
    flat.update({f"mode.{k}": v for k, v in style["mode"].items()})
    flat["effect.bar_glass"] = bar_glass(flat["effect.bar_glass"], flat["color.bg"],
                                         flat["color.fg_faint"], pal.get("meta", {}).get("bar_backdrop"))
    return flat
