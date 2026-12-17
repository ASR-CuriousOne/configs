"""The template language: `{{ token }}` or `{{ token | filter }}` or
`{{ token | filter:arg }}`.

A filter turns a token value into the text an app's config format wants.
Colour filters (bare, rgb, kde, sgr, rgba, hexa, argb, hypr) need a #rrggbb token;
the alpha ones take an argument that is a number or a token name, e.g.
`{{ color.bg | rgba:effect.glass }}`.

To add a filter, write a function and decorate it with @filter("name").
"""
from __future__ import annotations

import re
from typing import Callable

from . import DSError
from .color import hex_to_rgb, is_hex

TAG = re.compile(r"\{\{\s*([\w.]+)\s*(?:\|\s*(\w+)(?::([\w.\-]+))?)?\s*\}\}")

Filter = Callable[[object, "str | None", dict], str]
FILTERS: dict[str, Filter] = {}


def filter(name: str, colour: bool = False):
    """Register a filter. colour=True: the value must be a #rrggbb string."""
    def register(fn: Filter) -> Filter:
        def checked(val, arg, tok):
            if colour and not is_hex(val):
                raise DSError(f"filter '{name}' needs a colour, got {val!r}")
            return fn(val, arg, tok)
        FILTERS[name] = checked
        return fn
    return register


def _alpha(arg: str | None, tok: dict) -> float:
    if arg is None:
        raise DSError("filter needs an alpha argument, e.g. rgba:0.8 or rgba:effect.glass")
    value = tok[arg] if arg in tok else arg
    try:
        a = float(value)
    except ValueError:
        raise DSError(f"bad alpha {arg!r}")
    if not 0 <= a <= 1:
        raise DSError(f"alpha {a} outside 0..1")
    return a


def _plain(val) -> str:
    if isinstance(val, bool):
        return "true" if val else "false"
    return str(val)


# ── generic ──────────────────────────────────────────────────────────────────
@filter("androidhex", colour=True)
def _androidhex(val, arg, tok):            # "#54acaf" -> "54ACAF" (Android overlay JSON)
    return val.lstrip("#").upper()


@filter("sec")
def _sec(val, arg, tok):                   # "1.2s" / "250ms" -> "1.2" / "0.25"
    v = str(val)
    return f"{float(v[:-2]) / 1000:g}" if v.endswith("ms") else f"{float(v.rstrip('s')):g}"


@filter("ms")
def _ms(val, arg, tok):                    # "0.25s" / "250ms" -> "250"
    v = str(val)
    return str(round(float(v[:-2]))) if v.endswith("ms") else str(round(float(v.rstrip("s")) * 1000))


@filter("lua")
def _lua(val, arg, tok):                   # a Lua literal
    if isinstance(val, bool):
        return _plain(val)
    return f'"{val}"' if isinstance(val, str) else str(val)


# ── colours ──────────────────────────────────────────────────────────────────
@filter("bare", colour=True)
def _bare(val, arg, tok):                  # rrggbb
    return val[1:]


@filter("rgb", colour=True)
def _rgb(val, arg, tok):                   # r, g, b
    return "{}, {}, {}".format(*hex_to_rgb(val))


@filter("kde", colour=True)
def _kde(val, arg, tok):                   # r,g,b  (KDE .colors / kdeglobals)
    return "{},{},{}".format(*hex_to_rgb(val))


@filter("ratatui")
def _ratatui(val, arg, tok):               # border style -> ratatui/yazi border set
    names = {"single": "plain", "rounded": "rounded", "double": "double", "thick": "thick"}
    if val not in names:
        raise DSError(f"filter 'ratatui': unknown border style {val!r}")
    return names[val]


@filter("sgr", colour=True)
def _sgr(val, arg, tok):                   # r;g;b  (ANSI truecolour parameters)
    return "{};{};{}".format(*hex_to_rgb(val))


@filter("rgba", colour=True)
def _rgba(val, arg, tok):                  # rgba(r, g, b, a)  (CSS)
    r, g, b = hex_to_rgb(val)
    return f"rgba({r}, {g}, {b}, {_alpha(arg, tok):g})"


@filter("hexa", colour=True)
def _hexa(val, arg, tok):                  # #rrggbbaa
    return f"{val}{round(_alpha(arg, tok) * 255):02x}"


@filter("argb", colour=True)
def _argb(val, arg, tok):                  # #aarrggbb  (Qt/QML)
    return f"#{round(_alpha(arg, tok) * 255):02x}{val[1:]}"


@filter("hypr", colour=True)
def _hypr(val, arg, tok):                  # rgba(rrggbbaa)  (Hyprland)
    return f"rgba({val[1:]}{round(_alpha(arg, tok) * 255):02x})"


# ── rendering ────────────────────────────────────────────────────────────────
def apply_filter(val, name: str | None, arg: str | None, tok: dict) -> str:
    if name is None:
        return _plain(val)
    if name not in FILTERS:
        raise DSError(f"unknown filter '{name}'")
    return FILTERS[name](val, arg, tok)


def render(template: str, tok: dict, where: str) -> str:
    """Replace every tag in `template`; `where` names the source in errors."""
    def substitute(m: re.Match) -> str:
        key, name, arg = m.groups()
        if key not in tok:
            raise DSError(f"{where}: unknown token '{key}'")
        return apply_filter(tok[key], name, arg, tok)
    return TAG.sub(substitute, template)
