"""Fade the zones from their current colours to new ones (theme switches).

LEDs blend like light, so the steps are a linear mix (color.mix) along an
ease-out curve, matching the wallpaper transition. A newer fade stops an older
one still running (pid file), so quick theme switches never fight.
"""
from __future__ import annotations

import os
import signal
import time
from pathlib import Path

from . import device
from .color import mix

FPS = 60
PIDFILE = Path(os.environ.get("XDG_RUNTIME_DIR", "/tmp")) / "omen-kbd-fade.pid"


def ease_out(t: float) -> float:
    return 1 - (1 - t) ** 4          # fast start, gentle landing (≈ the wallpaper's bezier)


def _take_over() -> None:
    """Stop a fade that is still running, then record ourselves."""
    try:
        old = int(PIDFILE.read_text())
        if old != os.getpid():
            os.kill(old, signal.SIGTERM)
    except (FileNotFoundError, ValueError, ProcessLookupError, PermissionError):
        pass
    PIDFILE.write_text(str(os.getpid()))


def fade(target: list[str], seconds: float) -> None:
    _take_over()
    try:
        start = device.read_zones()
        if [c.upper() for c in start] == [c.upper() for c in target]:
            return                       # nothing changes (e.g. a mode switch)
        steps = max(1, round(seconds * FPS))
        t0 = time.monotonic()
        for i in range(1, steps + 1):
            k = ease_out(i / steps)
            device.write_zones([mix(a, b, k) for a, b in zip(start, target)])
            # keep to the clock, not the step count: slow writes skip ahead
            time.sleep(max(0.0, t0 + i / FPS - time.monotonic()))
        device.write_zones(target)
    finally:
        try:
            if PIDFILE.read_text() == str(os.getpid()):
                PIDFILE.unlink()
        except FileNotFoundError:
            pass
