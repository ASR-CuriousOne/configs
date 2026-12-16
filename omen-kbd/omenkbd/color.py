"""LED colour maths. Colours are "RRGGBB" strings (no '#', upper case), which
is what the driver reads and writes."""
from __future__ import annotations

import colorsys

from . import KbdError

GAMMA = 2.2          # how bright a PWM value looks: LEDs are bright at low values


def norm(c: str) -> str:
    """Accept '#54acaf' / '54ACAF' -> '54ACAF'."""
    c = c.strip().lstrip("#").upper()
    if len(c) != 6 or any(ch not in "0123456789ABCDEF" for ch in c):
        raise KbdError(f"not a colour: {c!r} (want RRGGBB)")
    return c


def rgb(c: str) -> tuple[float, float, float]:
    return tuple(int(c[i:i + 2], 16) / 255 for i in (0, 2, 4))


def to_hex(channels) -> str:
    return "".join(f"{round(255 * max(0.0, min(1.0, x))):02X}" for x in channels)


def mix(a: str, b: str, t: float) -> str:
    """Blend two LED colours (t = 0 -> a, 1 -> b). PWM values add like light,
    so a linear blend is the physically right one."""
    return to_hex(x + (y - x) * t for x, y in zip(rgb(a), rgb(b)))


def perceived(c: str) -> tuple[float, ...]:
    """Roughly how bright each channel *looks*."""
    return tuple(v ** (1 / GAMMA) for v in rgb(c))


def separation(a: str, b: str) -> float:
    """Perceived difference between two LED colours (0 = identical)."""
    return sum((x - y) ** 2 for x, y in zip(perceived(a), perceived(b))) ** 0.5


def hue_of(c: str) -> float:
    """HSV hue in degrees (theme colours are screen colours, so plain HSV)."""
    return colorsys.rgb_to_hsv(*rgb(c))[0] * 360


def hue_dist(a: float, b: float) -> float:
    d = abs(a - b) % 360
    return min(d, 360 - d)
