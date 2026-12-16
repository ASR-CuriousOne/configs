"""Theme colours -> keyboard zones. Pure: no files, no hardware.

  left + right  warm   the wallpaper's real second colour placed on the warm
                       range, or (if the image has only one colour) the
                       accent's split complement, leaning purple
  middle        cold   the theme accent placed on the cool range
  WASD          white  the cold colour washed almost to white, whiter still
                       until it is clearly apart from the other zones
"""
from __future__ import annotations

from dataclasses import dataclass

from .color import hue_of, mix, separation
from .config import Config


@dataclass(frozen=True)
class Scheme:
    warm: str
    cold: str
    wasd: str
    warm_pos: float
    cold_pos: float
    warm_from_wallpaper: bool

    @property
    def zones(self) -> list[str]:
        """Driver order: left, middle, right, WASD."""
        return [self.warm, self.cold, self.warm, self.wasd]

    def describe(self) -> str:
        source = "from wallpaper" if self.warm_from_wallpaper else "split complement"
        return (f"warm {self.warm} ({self.warm_pos % 360:.0f}°, {source}) left+right, "
                f"cold {self.cold} ({self.cold_pos % 360:.0f}°) middle, wasd {self.wasd}")


def _wasd(cold_base: str, others: list[str], cfg: Config) -> str:
    t, tint = cfg.tuning.wasd_white, mix(cold_base, cfg.cold_white, 0.5)
    wasd = mix(tint, cfg.neutral_white, t)
    while min(separation(wasd, o) for o in others) < cfg.tuning.min_separation and t < 1:
        t = min(1.0, t + 0.05)
        wasd = mix(tint, cfg.neutral_white, t)
    return wasd


def compute(accent: str, accent2: str, accent2_real: bool, cfg: Config) -> Scheme:
    h1 = hue_of(accent)
    cold_pos = cfg.cool.place(h1)
    warm_hue = hue_of(accent2) if accent2_real else (h1 + 180 - cfg.tuning.split) % 360
    warm_pos = cfg.warm.place(warm_hue)

    cold_base = cfg.cool.at(cold_pos)
    cold = mix(cold_base, cfg.neutral_white, cfg.tuning.soften)
    warm = mix(cfg.warm.at(warm_pos), cfg.neutral_white, cfg.tuning.soften)
    return Scheme(warm, cold, _wasd(cold_base, [cold, warm], cfg),
                  warm_pos, cold_pos, accent2_real)
