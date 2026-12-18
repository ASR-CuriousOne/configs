"""Power follows the mode and the charger (`ds power`).

Each mode's [power] table says which platform profile (fans, power limits) to
use on AC and on battery. `ds mode` applies it on a switch; the bar runs
`ds power` at start and whenever the charger changes
(apps/quickshell/Power.qml). The panel's refresh rate is never touched:
changing it blanks the screen for a second.

Nothing here may stop a theme switch: what can't be set is reported as a note.
Writing the profile needs the udev rule from packages/power-access.sh.
"""
from __future__ import annotations

from dataclasses import dataclass, field
from pathlib import Path

SYS = Path("/sys")
# the CPU's energy preference that goes with each platform profile
EPP = {"low-power": "balance_power", "balanced": "balance_performance", "performance": "performance"}


@dataclass
class PowerReport:
    on_ac: bool
    profile: str = ""                       # what is active now
    notes: list[str] = field(default_factory=list)


def _read(path: Path) -> str:
    try:
        return path.read_text().strip()
    except OSError:
        return ""


def _set(path: Path, value: str) -> bool:
    """Write a sysfs attribute unless it already has the value."""
    if _read(path) == value:
        return True
    try:
        path.write_text(value)
    except OSError:
        return False
    return True


def on_ac(sys: Path = SYS) -> bool:
    """Charger connected? Machines without a battery always count as on AC."""
    supplies = list((sys / "class/power_supply").glob("*"))
    if any(_read(s / "type") in ("Mains", "USB") and _read(s / "online") == "1" for s in supplies):
        return True
    return not any(_read(s / "type") == "Battery" and _read(s / "scope") != "Device" for s in supplies)


def wanted(tok: dict, ac: bool) -> str:
    """The platform profile for the mode in `tok`."""
    return str(tok["power.profile_ac" if ac else "power.profile_battery"])


def set_profile(profile: str, report: PowerReport, sys: Path = SYS) -> None:
    handlers = sorted((sys / "class/platform-profile").glob("*"))
    epp = sorted((sys / "devices/system/cpu/cpufreq").glob("policy*/energy_performance_preference"))
    denied = False
    for h in handlers:
        if profile not in _read(h / "choices").split():
            report.notes.append(f"{_read(h / 'name') or h.name} has no '{profile}' profile")
        else:
            denied |= not _set(h / "profile", profile)
    for path in epp:
        if EPP.get(profile) in _read(path.with_name("energy_performance_available_preferences")).split():
            denied |= not _set(path, EPP[profile])
    if denied:
        report.notes.append("power profile not changed: no write access "
                            "(once: sudo packages/power-access.sh)")
    report.profile = _read(handlers[0] / "profile") if handlers else ""


def apply(tok: dict) -> PowerReport:
    """Set the power profile for the mode in `tok` and the charger."""
    report = PowerReport(on_ac())
    set_profile(wanted(tok, report.on_ac), report)
    return report
