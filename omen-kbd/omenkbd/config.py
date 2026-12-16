"""led-colors.toml: the colour ranges checked by eye on the keys, the whites,
and the tuning values. See that file for what each one means."""
from __future__ import annotations

import os
import tomllib
from dataclasses import dataclass
from pathlib import Path

from . import KbdError
from .color import hue_dist, mix, norm

DEFAULT_FILE = Path(os.path.realpath(__file__)).parent.parent / "led-colors.toml"

Anchor = tuple[float, str]      # (hue position, LED colour)


@dataclass(frozen=True)
class Range:
    """A path of LED colours by hue. Positions may exceed 360 to wrap past red."""
    name: str
    anchors: tuple[Anchor, ...]

    @property
    def lo(self) -> float:
        return self.anchors[0][0]

    @property
    def hi(self) -> float:
        return self.anchors[-1][0]

    def place(self, hue: float) -> float:
        """Screen hue -> position on this range; outside hues go to the nearer end."""
        hue %= 360
        for candidate in (hue, hue + 360, hue - 360):
            if self.lo <= candidate <= self.hi:
                return candidate
        return self.lo if hue_dist(hue, self.lo) <= hue_dist(hue, self.hi) else self.hi

    def at(self, pos: float) -> str:
        """LED colour at a position: blend of the two nearest anchors."""
        pos = min(max(pos, self.lo), self.hi)
        for (h0, c0), (h1, c1) in zip(self.anchors, self.anchors[1:]):
            if pos <= h1:
                return mix(c0, c1, (pos - h0) / (h1 - h0) if h1 > h0 else 0)
        return self.anchors[-1][1]

    def sweep(self, step: float = 10):
        """(position, colour) every `step` degrees, for previews."""
        pos = self.lo
        while pos <= self.hi:
            yield pos, self.at(pos)
            pos += step


@dataclass(frozen=True)
class Tuning:
    soften: float = 0.12        # warm/cold colours mixed toward neutral white
    wasd_white: float = 0.85    # WASD: how far its tint is mixed toward white
    min_separation: float = 0.25  # WASD must look at least this different
    split: float = 30           # split-complement offset (images with no warm colour)


@dataclass(frozen=True)
class Config:
    cool: Range
    warm: Range
    cold_white: str
    neutral_white: str
    tuning: Tuning

    @property
    def ranges(self) -> tuple[Range, Range]:
        return self.cool, self.warm


def _range(data: dict, name: str) -> Range:
    anchors = tuple(sorted((float(h), norm(c)) for h, c in data.get(name, {}).items()))
    if not anchors:
        raise KbdError(f"led-colors.toml: [{name}] needs at least one anchor")
    return Range(name, anchors)


def load(path: Path = DEFAULT_FILE) -> Config:
    data = tomllib.loads(path.read_text())
    white = data.get("white", {})
    known = Tuning.__dataclass_fields__
    tuning = {k: float(v) for k, v in data.get("tuning", {}).items() if k in known}
    return Config(cool=_range(data, "cool"), warm=_range(data, "warm"),
                  cold_white=norm(white.get("cold", "FFFFFF")),
                  neutral_white=norm(white.get("neutral", "FFFFFF")),
                  tuning=Tuning(**tuning))
