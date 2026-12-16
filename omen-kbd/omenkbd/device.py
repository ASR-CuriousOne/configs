"""The omen_kbd driver's sysfs interface (see driver/omen_kbd.c)."""
from __future__ import annotations

from pathlib import Path

from . import KbdError

SYSFS = Path("/sys/devices/platform/omen-kbd")
ZONE_NAMES = ("left", "middle", "right", "wasd")


def present() -> bool:
    return SYSFS.exists()


def _require() -> None:
    if not present():
        raise KbdError("driver not loaded (omen_kbd module)", 2)


def read_zones() -> list[str]:
    _require()
    return (SYSFS / "zones").read_text().split()


def write_zones(colors: list[str]) -> None:
    """Four colours in driver order (left, middle, right, WASD)."""
    _require()
    try:
        (SYSFS / "zones").write_text(" ".join(colors) + "\n")
    except PermissionError:
        raise KbdError("no permission for /sys/devices/platform/omen-kbd/zones "
                       "(install the udev rule: sudo omen-kbd/install.sh)", 3)
