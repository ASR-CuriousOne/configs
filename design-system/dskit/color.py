"""Colour maths shared by the whole design system.

Hex colours are "#rrggbb" strings throughout. OKLCH is a perceptual space
(lightness, chroma, hue in degrees) where equal steps look equal; the palette
generator does all of its work there.
"""
from __future__ import annotations

import math
import re

HEX = re.compile(r"^#[0-9a-fA-F]{6}$")


def is_hex(value: object) -> bool:
    return isinstance(value, str) and bool(HEX.match(value))


def hex_to_rgb(h: str) -> tuple[int, int, int]:
    return int(h[1:3], 16), int(h[3:5], 16), int(h[5:7], 16)


# ── WCAG 2 contrast ──────────────────────────────────────────────────────────
def luminance(h: str) -> float:
    def channel(c: int) -> float:
        c /= 255
        return c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4
    r, g, b = hex_to_rgb(h)
    return 0.2126 * channel(r) + 0.7152 * channel(g) + 0.0722 * channel(b)


def contrast(a: str, b: str) -> float:
    """WCAG contrast ratio, 1 (none) .. 21 (black on white)."""
    la, lb = sorted((luminance(a), luminance(b)), reverse=True)
    return (la + 0.05) / (lb + 0.05)


# ── OKLab / OKLCH ────────────────────────────────────────────────────────────
def _to_linear(c: float) -> float:
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def _to_srgb(c: float) -> float:
    return 12.92 * c if c <= 0.0031308 else 1.055 * c ** (1 / 2.4) - 0.055


def rgb_to_oklch(r8: int, g8: int, b8: int) -> tuple[float, float, float]:
    r, g, b = (_to_linear(x / 255) for x in (r8, g8, b8))
    l = (0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b) ** (1 / 3)
    m = (0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b) ** (1 / 3)
    s = (0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b) ** (1 / 3)
    L = 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s
    A = 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s
    B = 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s
    return L, math.hypot(A, B), math.degrees(math.atan2(B, A)) % 360


def _oklch_to_linear(L: float, C: float, h: float) -> tuple[float, float, float]:
    a, b = C * math.cos(math.radians(h)), C * math.sin(math.radians(h))
    l = (L + 0.3963377774 * a + 0.2158037573 * b) ** 3
    m = (L - 0.1055613458 * a - 0.0638541728 * b) ** 3
    s = (L - 0.0894841775 * a - 1.2914855480 * b) ** 3
    return (4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
            -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
            -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s)


def _in_gamut(rgb: tuple[float, float, float]) -> bool:
    return all(-1e-4 <= x <= 1 + 1e-4 for x in rgb)


def oklch_to_hex(L: float, C: float, h: float) -> str:
    """OKLCH -> #rrggbb, reducing chroma (keeping hue/lightness) to fit sRGB."""
    L = min(max(L, 0.0), 1.0)
    rgb = _oklch_to_linear(L, C, h)
    if not _in_gamut(rgb):
        lo, hi = 0.0, C                 # binary search for the largest chroma that fits
        for _ in range(24):
            mid = (lo + hi) / 2
            if _in_gamut(_oklch_to_linear(L, mid, h)):
                lo = mid
            else:
                hi = mid
        rgb = _oklch_to_linear(L, lo, h)
    return "#" + "".join(f"{round(min(max(_to_srgb(max(x, 0)), 0), 1) * 255):02x}" for x in rgb)


def hex_to_oklch(h: str) -> tuple[float, float, float]:
    return rgb_to_oklch(*hex_to_rgb(h))


# ── hue helpers ──────────────────────────────────────────────────────────────
def hue_dist(a: float, b: float) -> float:
    """Shortest distance between two hues, in degrees (0..180)."""
    d = abs(a - b) % 360
    return min(d, 360 - d)


def circular_mean(hues_weights) -> float:
    """Weighted mean of (hue, weight) pairs, respecting the 360° wrap."""
    x = sum(w * math.cos(math.radians(h)) for h, w in hues_weights)
    y = sum(w * math.sin(math.radians(h)) for h, w in hues_weights)
    return math.degrees(math.atan2(y, x)) % 360
