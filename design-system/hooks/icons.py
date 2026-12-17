#!/usr/bin/env python3
"""Write theme-coloured Lucide icons as SVG files, for apps that can't draw the
bar's vector icons themselves (the lockscreen, …).

The spec (rendered from templates/icons.json) names each icon and its colour;
the outlines come from the bar's apps/quickshell/LucideIcons.js. Output:
~/.local/share/ds/icons/<file>.svg, rewritten on every theme / mode switch.
Usage: icons.py <spec.json>
"""
import json
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
LUCIDE = REPO / "apps" / "quickshell" / "LucideIcons.js"
OUT = Path.home() / ".local" / "share" / "ds" / "icons"

SVG = ('<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" viewBox="0 0 24 24" '
       'fill="none" stroke="{colour}" stroke-width="2" stroke-linecap="{cap}" '
       'stroke-linejoin="{join}"><path d="{d}"/></svg>\n')


def main(spec_file: str) -> int:
    spec = json.loads(Path(spec_file).read_text())
    js = LUCIDE.read_text()
    paths = json.loads(js[js.index("{"):js.rindex("}") + 1])
    cap = spec.get("cap", "round")
    join = "miter" if cap == "square" else "round"
    OUT.mkdir(parents=True, exist_ok=True)
    for file, (icon, colour) in spec["icons"].items():
        if icon not in paths:
            print(f"icons: no Lucide icon {icon!r} (add it to tools/lucide.py)", file=sys.stderr)
            continue
        (OUT / f"{file}.svg").write_text(SVG.format(size=spec.get("size", 96), colour=colour,
                                                    cap=cap, join=join, d=paths[icon]))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
