"""Write rendered targets to disk and reload the affected apps."""
from __future__ import annotations

import shutil
import subprocess
from dataclasses import dataclass, field

from .paths import MARK
from .targets import Target, load_targets, produce
from .tokens import load_tokens


@dataclass
class BuildReport:
    palette: str
    written: list[tuple[str, str]] = field(default_factory=list)    # (target, path)
    unchanged: list[str] = field(default_factory=list)
    backups: list[str] = field(default_factory=list)
    reloads: list[str] = field(default_factory=list)


def _backup_hand_written(target: Target, old: str | None, report: BuildReport) -> None:
    """The first time ds replaces a file it did not generate, keep a copy."""
    if old is None or target.mode != "file" or MARK in old:
        return
    bak = target.output.with_name(target.output.name + ".pre-ds")
    if not bak.exists():
        shutil.copy2(target.output, bak)
        report.backups.append(f"{target.output.name} -> {bak.name}")


def build(only: list[str] | None = None, reload: bool = True,
          palette: str | None = None) -> BuildReport:
    tok = load_tokens(palette)
    targets = load_targets(only)
    # render everything before writing anything: a broken template changes nothing
    rendered = [(t, produce(t, tok)) for t in targets]
    report = BuildReport(str(tok["meta.name"]))
    early: list[str] = []

    for target, content in rendered:
        path = target.output
        old = path.read_text() if path.exists() else None
        changed = old != content
        if changed:
            path.parent.mkdir(parents=True, exist_ok=True)
            _backup_hand_written(target, old, report)
            path.write_text(content)
            report.written.append((target.name, str(path)))
        else:
            report.unchanged.append(target.name)
        cmd = target.reload_command(tok) if (changed or target.always_reload) else None
        if cmd and cmd not in report.reloads:
            report.reloads.append(cmd)
            if target.early:
                early.append(cmd)

    if reload:
        # early reloads (the keyboard fade) start first and run alongside the
        # rest, so they line up with the wallpaper transition whatever else
        # has to reload; the others run in order and are waited for
        for cmd in early:
            subprocess.Popen(cmd, shell=True, stdout=subprocess.DEVNULL,
                             stderr=subprocess.DEVNULL, start_new_session=True)
        for cmd in report.reloads:
            if cmd not in early:
                subprocess.run(cmd, shell=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    else:
        report.reloads.clear()
    return report


def render_all(palette: str | None = None) -> int:
    """Render every enabled target in memory (validation); returns the count."""
    tok = load_tokens(palette)
    return len([produce(t, tok) for t in load_targets()])
