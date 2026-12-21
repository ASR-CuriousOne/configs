"""Snapshots of everything ds generates, as sha256 digests.

Machine-specific paths are replaced (the design-system dir -> {ROOT}, the
home dir -> ~) so the snapshots are the same on every machine.

After an *intended* change to a template, palette or tokens.toml, refresh them:

    python3 -m tests.snapshot --update      (from the design-system directory)
"""
from __future__ import annotations

import hashlib
import json
import sys
from pathlib import Path

from dskit import modes, palettes
from dskit.paths import ROOT, WALLPAPERS
from dskit.targets import all_targets, produce
from dskit.tokens import load_tokens

GOLDEN = Path(__file__).with_name("golden.json")


def _portable(text: str) -> str:
    return text.replace(str(ROOT), "{ROOT}").replace(str(Path.home()), "~")


def _digest(text: str) -> str:
    return hashlib.sha256(_portable(text).encode()).hexdigest()[:16]


def render_snapshot() -> dict[str, str]:
    """render/<palette>/<target> digests + reload/<palette>/<target> commands."""
    out = {}
    for pal in palettes.all_palettes():
        tok = load_tokens(pal.name, modes.DEFAULT)
        for target in all_targets():          # switched-off ones too, so they stay checked
            if target.mode != "file":
                continue                    # region targets depend on a local file
            out[f"render/{pal.name}/{target.name}"] = _digest(produce(target, tok))
            if target.reload:
                out[f"reload/{pal.name}/{target.name}"] = _portable(target.reload_command(tok))
    # every other mode, with the default palette: render@<mode>/<target>
    for mode in modes.names():
        if mode == modes.DEFAULT:
            continue
        tok = load_tokens("fuji", mode)
        for target in all_targets():          # switched-off ones too, so they stay checked
            if target.mode == "file":
                out[f"render@{mode}/{target.name}"] = _digest(produce(target, tok))
    return out


def generator_snapshot() -> dict[str, str]:
    """gen/<image> digests of the palette generated from each wallpaper."""
    from dskit import generator
    return {f"gen/{img.name}": _digest(generator.generate(img, img.stem, f"wallpapers/{img.name}"))
            for img in sorted(WALLPAPERS.iterdir())}


def load_golden() -> dict[str, str]:
    return json.loads(GOLDEN.read_text()) if GOLDEN.exists() else {}


if __name__ == "__main__":
    if "--update" not in sys.argv:
        sys.exit(__doc__)
    snap = render_snapshot()
    try:
        snap.update(generator_snapshot())
    except ImportError:
        old = load_golden()
        snap.update({k: v for k, v in old.items() if k.startswith("gen/")})
        print("Pillow missing: generator snapshots kept as they were")
    GOLDEN.write_text(json.dumps(snap, indent=1, sort_keys=True) + "\n")
    print(f"wrote {len(snap)} snapshots to {GOLDEN.name}")
