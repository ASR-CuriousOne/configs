"""Accessibility check: WCAG contrast of the colour pairs that matter."""
from __future__ import annotations

from dataclasses import dataclass

from .color import contrast

# (foreground, background, minimum ratio): 4.5 body text, 3.0 large/UI text,
# 2.0 decorative (faint hints that are not meant to be read at a glance)
PAIRS = [
    ("color.fg", "color.bg", 4.5), ("color.fg", "color.surface", 4.5),
    ("color.fg_muted", "color.bg", 4.5), ("color.fg_faint", "color.bg", 2.0),
    ("color.fg", "color.selection", 4.5), ("color.on_accent", "color.accent", 4.5),
    ("color.on_accent", "color.accent_alt", 4.5), ("color.accent", "color.bg", 3.0),
    ("color.accent_alt", "color.bg", 3.0), ("color.error", "color.bg", 3.0),
    ("color.warning", "color.bg", 3.0), ("syntax.comment", "color.bg", 3.0),
    ("syntax.string", "color.bg", 4.5), ("syntax.keyword", "color.bg", 4.5),
    ("syntax.func", "color.bg", 4.5), ("syntax.type", "color.bg", 4.5),
]


@dataclass(frozen=True)
class ContrastResult:
    fg: str
    bg: str
    ratio: float
    need: float

    @property
    def ok(self) -> bool:
        return self.ratio >= self.need


def contrast_report(tok: dict) -> list[ContrastResult]:
    return [ContrastResult(fg, bg, contrast(tok[fg], tok[bg]), need) for fg, bg, need in PAIRS]
