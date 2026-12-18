#!/usr/bin/env python3
"""Fetch Lucide icons (https://lucide.dev, ISC licence) and convert them to
SVG path strings for Icon.qml, written to ../LucideIcons.js.

Lucide icons are 24×24 outlines with a 2px round stroke, built from <path>,
<circle>, <rect>, <line>, <polyline>, <polygon> and <ellipse>; every element is
turned into path data so one QML ShapePath can draw the whole icon.

    tools/lucide.py                 # fetch the ICONS below
Add a name to ICONS (see lucide.dev for names) and re-run to add an icon.
"""
import json
import re
import sys
import urllib.error
import urllib.request
import xml.etree.ElementTree as ET
from pathlib import Path

ICONS = [
    "bell", "sun-moon", "sun", "volume", "volume-1", "volume-2", "volume-x", "headphones",
    "speaker", "battery", "battery-low", "battery-medium", "battery-full",
    "battery-charging", "plug-zap", "wifi", "wifi-low",
    "wifi-high", "wifi-zero", "wifi-off", "ethernet-port", "bluetooth",
    "bluetooth-connected", "bluetooth-off", "cpu", "memory-stick", "thermometer",
    "gpu", "fan", "zap", "activity", "gauge", "calendar", "clock",
    # workspace app icons
    "square-terminal", "globe", "code", "folder", "file-text", "message-circle",
    "gamepad-2", "image", "play", "app-window", "settings", "pen-tool",
    # lockscreen
    "lock", "lock-keyhole", "keyboard",
    # login screen
    "moon", "rotate-cw", "power",
    # screen recording
    "circle-dot",
]
URL = "https://raw.githubusercontent.com/lucide-icons/lucide/main/icons/{}.svg"
OUT = Path(__file__).resolve().parent.parent / "LucideIcons.js"


def num(v):
    return float(v) if v is not None else 0.0


def f(x):
    return f"{x:g}"


NUM = re.compile(r"[-+]?(?:\d*\.\d+|\d+\.?)(?:[eE][-+]?\d+)?")
ARGS = {"M": 2, "L": 2, "H": 1, "V": 1, "C": 6, "S": 4, "Q": 4, "T": 2, "A": 7, "Z": 0}


def normalise(d):
    """Re-emit path data with every number separated: Qt's parser misreads
    Lucide's compact form (".624-.147.97.66", arc flags run together)."""
    out, i = [], 0
    for m in re.finditer(r"([MmLlHhVvCcSsQqTtAaZz])([^MmLlHhVvCcSsQqTtAaZz]*)", d):
        cmd, body = m.group(1), m.group(2)
        n = ARGS[cmd.upper()]
        if n == 0:
            out.append(cmd)
            continue
        nums, pos = [], 0
        body = body.replace(",", " ")
        while pos < len(body):
            if body[pos].isspace():
                pos += 1
                continue
            k = len(nums) % n
            if cmd.upper() == "A" and k in (3, 4):          # arc flags: one digit each
                nums.append(body[pos]); pos += 1
                continue
            mm = NUM.match(body, pos)
            if not mm:
                raise ValueError(f"bad path data near {body[pos:pos + 12]!r}")
            nums.append(mm.group()); pos = mm.end()
        nums = [f(float(x)) for x in nums]
        if cmd in "Mm" and len(nums) > 2:
            # extra pairs after a moveto are implicit linetos (relative after m)
            line = "l" if cmd == "m" else "L"
            out.append(f"{'M' if not out else cmd} {nums[0]} {nums[1]} {line} " + " ".join(nums[2:]))
            continue
        if not out and cmd == "m":
            cmd = "M"           # a path's first moveto is absolute even in lowercase
        out.append(cmd + " " + " ".join(nums))
    return " ".join(out)


def to_path(el):
    tag = el.tag.split("}")[-1]
    a = el.attrib
    if tag == "path":
        return a["d"]
    if tag == "line":
        return f"M{f(num(a.get('x1')))} {f(num(a.get('y1')))}L{f(num(a.get('x2')))} {f(num(a.get('y2')))}"
    if tag in ("polyline", "polygon"):
        pts = re.findall(r"-?[\d.]+", a["points"])
        xy = [f"{pts[i]} {pts[i + 1]}" for i in range(0, len(pts), 2)]
        return "M" + "L".join(xy) + ("Z" if tag == "polygon" else "")
    if tag in ("circle", "ellipse"):
        cx, cy = num(a.get("cx")), num(a.get("cy"))
        rx = num(a.get("r", a.get("rx")))
        ry = num(a.get("r", a.get("ry")))
        return (f"M{f(cx - rx)} {f(cy)}a{f(rx)} {f(ry)} 0 1 0 {f(2 * rx)} 0"
                f"a{f(rx)} {f(ry)} 0 1 0 {f(-2 * rx)} 0Z")
    if tag == "rect":
        x, y, w, h = num(a.get("x")), num(a.get("y")), num(a["width"]), num(a["height"])
        r = num(a.get("rx", a.get("ry")))
        if not r:
            return f"M{f(x)} {f(y)}h{f(w)}v{f(h)}h{f(-w)}Z"
        r = min(r, w / 2, h / 2)
        return (f"M{f(x + r)} {f(y)}h{f(w - 2 * r)}a{f(r)} {f(r)} 0 0 1 {f(r)} {f(r)}"
                f"v{f(h - 2 * r)}a{f(r)} {f(r)} 0 0 1 {f(-r)} {f(r)}h{f(-(w - 2 * r))}"
                f"a{f(r)} {f(r)} 0 0 1 {f(-r)} {f(-r)}v{f(-(h - 2 * r))}"
                f"a{f(r)} {f(r)} 0 0 1 {f(r)} {f(-r)}Z")
    raise ValueError(f"unsupported element <{tag}>")


def main():
    icons = {}
    for name in ICONS:
        try:
            with urllib.request.urlopen(URL.format(name), timeout=20) as r:
                root = ET.fromstring(r.read())
        except urllib.error.HTTPError as e:
            print(f"  {name}: {e.code}, skipped (renamed upstream?)", file=sys.stderr)
            continue
        icons[name] = " ".join(normalise(to_path(el)) for el in root.iter() if el is not root)
        print(f"  {name}", file=sys.stderr)
    OUT.write_text(
        "// Generated by tools/lucide.py from Lucide (https://lucide.dev), ISC licence.\n"
        "// 24×24 outline icons as SVG path data; drawn by Icon.qml. Don't edit by hand.\n"
        ".pragma library\n\n"
        f"var paths = {json.dumps(icons, indent=1, sort_keys=True)}\n"
    )
    print(f"wrote {len(icons)} icons to {OUT.name}", file=sys.stderr)


if __name__ == "__main__":
    main()
