"""Targets: one generated config per app (targets.toml).

Rendering is pure: `produce()` returns the new file content and never writes.
"""
from __future__ import annotations

import os
import re
import tomllib
from dataclasses import dataclass
from pathlib import Path

from . import DSError
from .paths import TARGETS_FILE, TEMPLATES
from .template import render


@dataclass(frozen=True)
class Target:
    name: str
    template: str
    output: Path
    mode: str = "file"                 # "file" | "region"
    region: str | None = None          # marker name for mode = "region"
    reload: str | None = None          # shell command (may contain tokens)
    always_reload: bool = False
    early: bool = False                # reload first, in the background (timed effects)
    enabled: bool = True

    @classmethod
    def from_toml(cls, t: dict) -> "Target":
        return cls(name=t["name"], template=t["template"],
                   output=Path(os.path.expanduser(t["output"])),
                   mode=t.get("mode", "file"), region=t.get("region"),
                   reload=t.get("reload"), always_reload=bool(t.get("always_reload")),
                   early=bool(t.get("early")),
                   enabled=t.get("enabled", True))

    def reload_command(self, tok: dict) -> str | None:
        return render(self.reload, tok, f"{self.name}.reload") if self.reload else None


def all_targets() -> list[Target]:
    """Every target, including disabled ones (for `ds list`)."""
    return [Target.from_toml(t) for t in tomllib.loads(TARGETS_FILE.read_text())["target"]]


def load_targets(only: list[str] | None = None) -> list[Target]:
    """Enabled targets, optionally only the named ones."""
    targets = [t for t in all_targets() if t.enabled]
    if only:
        unknown = sorted(set(only) - {t.name for t in targets})
        if unknown:
            raise DSError(f"unknown target(s): {', '.join(unknown)}")
        targets = [t for t in targets if t.name in only]
    return targets


def _splice_region(target: Target, body: str) -> str:
    """Replace the lines between `ds:begin <region>` / `ds:end <region>`."""
    out, region = target.output, target.region
    if not out.exists():
        raise DSError(f"{target.name}: {out} missing (region mode needs an existing file)")
    text = out.read_text()
    pattern = re.compile(rf"(^[^\n]*ds:begin {re.escape(region)}[^\n]*\n)(.*?)"
                         rf"(^[^\n]*ds:end {re.escape(region)})", re.S | re.M)
    if not pattern.search(text):
        raise DSError(f"{target.name}: markers 'ds:begin/end {region}' not found in {out}")
    if not body.endswith("\n"):
        body += "\n"
    return pattern.sub(lambda m: m.group(1) + body + m.group(3), text, count=1)


def produce(target: Target, tok: dict) -> str:
    """The full new content of the target's output file."""
    body = render((TEMPLATES / target.template).read_text(), tok, target.template)
    return body if target.mode == "file" else _splice_region(target, body)
