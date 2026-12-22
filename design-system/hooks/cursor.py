#!/usr/bin/env python3
"""Build the mouse pointer theme from the palette and mode.

Small and quiet, since the keyboard does most of the work, and drawn so it
never covers much of the screen.
  zen    Lucide's icons (assets/cursor-lucide, the bar's icon set): an arrow, a
         pointing hand, open and closed hands, … in the palette's soft grey on a
         dark halo, no accent
  sport  a sharp, notched dart with square ends and a thin accent outline;
         clickable things get the dart filled with the accent

The spec (templates/cursor.json) gives the colours and the style. Output, one
theme in both formats, swapped in whole:
  ~/.local/share/icons/ds-cursors/
    manifest.hl + hyprcursors/   Hyprland's own (vector, sharp at any scale)
    cursors/ + index.theme       XCursor, for apps that load cursors themselves
then `hyprctl setcursor` shows it at once. Names it doesn't draw come from Adwaita.
Usage: cursor.py <spec.json>
"""
from __future__ import annotations

import io
import json
import shutil
import struct
import subprocess
import sys
import tempfile
import re
from pathlib import Path

THEME = "ds-cursors"
LUCIDE = Path(__file__).resolve().parents[1] / "assets" / "cursor-lucide"
ICONS = Path.home() / ".local" / "share" / "icons"
OUT = ICONS / THEME
XSIZES = (24, 36, 48)                    # XCursor sizes: scale 1, 1.5 and 2
FRAMES = 8                               # the spinner's frames
FRAME_MS = 90


# ── drawing (24 × 24 grid) ───────────────────────────────────────────────────
def svg(body: str, s: dict) -> str:
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24">'
            f'<defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1">'
            f'<stop offset="0" stop-color="{s["accent"]}"/><stop offset="1" stop-color="{s["accent_end"]}"/>'
            f'</linearGradient></defs>{body}</svg>\n')


def arrow(s: dict, filled: bool = False) -> str:
    # zen: the classic arrow with a tail, rounded; sport: a notched dart
    d = ("M5 3.5 L5 18.6 L8.9 15 L11.6 20.6 L13.8 19.6 L11.2 14.1 L16.6 13.8 Z" if s["round"]
         else "M5 3 L5 19.2 L9.2 15.2 L16.8 14.8 Z")
    fill = "url(#g)" if filled else s["bg"]
    edge = s["bg"] if filled else "url(#g)"
    return (f'<path d="{d}" fill="{fill}" fill-opacity="{1 if filled else s["body"]}" stroke="{edge}" '
            f'stroke-width="1.4" stroke-linejoin="{s["join"]}" stroke-miterlimit="8"/>')


def lines(d: str, s: dict, colour: str = "url(#g)", width: float = 1.5) -> str:
    """Thin strokes on a dark halo, so they read on light pages as well."""
    common = f'd="{d}" fill="none" stroke-linecap="{s["cap"]}" stroke-linejoin="{s["join"]}"'
    return (f'<path {common} stroke="{s["bg"]}" stroke-opacity="0.85" stroke-width="{width + 2.2}"/>'
            f'<path {common} stroke="{colour}" stroke-width="{width}"/>')


def double_arrow(angle: int, s: dict) -> str:
    d = "M5 12 H19 M8 9 L5 12 L8 15 M16 9 L19 12 L16 15"
    return f'<g transform="rotate({angle} 12 12)">{lines(d, s)}</g>'


def spinner(i: int, s: dict, cx: float = 12, cy: float = 12, r: float = 5.0) -> str:
    track = (f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="{s["bg"]}" fill-opacity="{s["body"]}" '
             f'stroke="{s["border"]}" stroke-width="1.6"/>')
    arc = (f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="url(#g)" stroke-width="1.6" '
           f'stroke-linecap="{s["cap"]}" stroke-dasharray="{r * 2.2:.2f} 100" '
           f'transform="rotate({i * 360 / FRAMES - 90} {cx} {cy})"/>')
    return track + arc


def lucide(name: str) -> str:
    """The icon's elements, without the <svg> wrapper and its styling."""
    text = (LUCIDE / f"{name}.svg").read_text()
    return "".join(re.findall(r"<(?:path|circle|line|rect|polyline|polygon|ellipse)\b[^>]*/>", text))


def icon(name: str, s: dict, at: tuple[float, float], scale: float, fill: bool = False,
         spin: float | None = None) -> str:
    """A Lucide icon shrunk around `at` (its hotspot): a dark halo, then the
    soft grey line on top. `spin` turns it (degrees) about its centre."""
    width = 1.5 / scale                              # ~1.5 px on screen at every size
    turn = f' transform="rotate({spin} 12 12)"' if spin is not None else ""
    body = lucide(name)
    under = (f'<g fill="{s["bg"]}" fill-opacity="{s["body"] if fill else 0}" stroke="{s["bg"]}" '
             f'stroke-opacity="0.85" stroke-width="{width + 2.4 / scale:.2f}" stroke-linecap="round" '
             f'stroke-linejoin="round"{turn}>{body}</g>')
    over = (f'<g fill="none" stroke="{s["line"]}" stroke-width="{width:.2f}" stroke-linecap="round" '
            f'stroke-linejoin="round"{turn}>{body}</g>')
    x, y = at
    return f'<g transform="translate({x} {y}) scale({scale}) translate({-x} {-y})">{under}{over}</g>'


def zen_shapes(s: dict) -> dict[str, tuple]:
    tip, finger, mid = (3.4, 3.4), (8, 2.2), (12, 12)
    arrow_ = icon("mouse-pointer-2", s, tip, 0.78, fill=True)
    small = lambda name, k=0.7: [icon(name, s, mid, k)]
    return {
        "default": ([arrow_], *tip, ALIASES["default"]),
        "pointer": ([icon("pointer", s, finger, 0.8, fill=True)], *finger, ALIASES["pointer"]),
        "text": (small("text-cursor", 0.75), *mid, ALIASES["text"]),
        "vertical-text": ([f'<g transform="rotate(90 12 12)">{icon("text-cursor", s, mid, 0.75)}</g>'], *mid, ""),
        "wait": ([icon("loader-circle", s, mid, 0.62, spin=i * 360 / FRAMES) for i in range(FRAMES)], *mid,
                 ALIASES["wait"]),
        "progress": ([arrow_ + f'<g transform="translate(6 6.5)">{icon("loader-circle", s, mid, 0.36, spin=i * 360 / FRAMES)}</g>'
                      for i in range(FRAMES)], *tip, ALIASES["progress"]),
        "crosshair": (small("crosshair"), *mid, ALIASES["crosshair"]),
        "not-allowed": (small("ban", 0.62), *mid, ALIASES["not-allowed"]),
        "grab": ([icon("hand", s, mid, 0.72, fill=True)], *mid, ALIASES["grab"]),
        "grabbing": ([icon("hand-grab", s, mid, 0.72, fill=True)], *mid, ALIASES["grabbing"]),
        "move": (small("move"), *mid, ALIASES["move"]),
        "ew-resize": (small("move-horizontal"), *mid, ALIASES["ew-resize"]),
        "ns-resize": (small("move-vertical"), *mid, ALIASES["ns-resize"]),
        "nwse-resize": (small("move-diagonal-2"), *mid, ALIASES["nwse-resize"]),
        "nesw-resize": (small("move-diagonal"), *mid, ALIASES["nesw-resize"]),
    }


ALIASES = {
    "default": "left_ptr arrow top_left_arrow left_arrow help question_arrow whats_this "
               "context-menu copy alias dnd-copy dnd-link dnd-ask link default",
    "pointer": "hand1 hand2 pointing_hand openhand",
    "text": "xterm ibeam",
    "wait": "watch",
    "progress": "left_ptr_watch half-busy",
    "crosshair": "cross tcross cell plus diamond_cross cross_reverse zoom-in zoom-out",
    "not-allowed": "crossed_circle forbidden no-drop circle X_cursor pirate",
    "grab": "fleur-open",
    "grabbing": "closedhand dnd-move dnd-none dnd-no-drop",
    "move": "fleur all-scroll size_all all-resize",
    "ew-resize": "sb_h_double_arrow h_double_arrow size_hor col-resize split_h e-resize w-resize left_side right_side",
    "ns-resize": "sb_v_double_arrow v_double_arrow size_ver row-resize split_v n-resize s-resize top_side bottom_side",
    "nwse-resize": "bd_double_arrow size_fdiag nw-resize se-resize top_left_corner bottom_right_corner",
    "nesw-resize": "fd_double_arrow size_bdiag ne-resize sw-resize top_right_corner bottom_left_corner",
}


def shapes(s: dict) -> dict[str, tuple]:
    """name -> (frames, hotspot x, y on the grid, the other names it answers to)."""
    if s["round"]:
        return zen_shapes(s)
    tip = (5, 3.5) if s["round"] else (5, 3)
    mid = (12, 12)
    ring = lambda r, fill: (f'<circle cx="12" cy="12" r="{r}" fill="{fill}" fill-opacity="{s["body"] if fill == s["bg"] else 0.9}" '
                            f'stroke="{s["bg"] if fill != s["bg"] else "url(#g)"}" stroke-width="1.5"/>')
    return {
        "default": ([arrow(s)], *tip, "left_ptr arrow top_left_arrow left_arrow help question_arrow whats_this "
                    "context-menu copy alias dnd-copy dnd-link dnd-ask link default"),
        "pointer": ([arrow(s, filled=True)], *tip, "hand1 hand2 pointing_hand openhand"),
        "text": ([lines("M9.5 4.5 Q12 4.5 12 7 Q12 4.5 14.5 4.5 M12 7 V17 M9.5 19.5 Q12 19.5 12 17 Q12 19.5 14.5 19.5"
                        if s["round"] else "M9 4.5 H15 M12 4.5 V19.5 M9 19.5 H15", s)], *mid, "xterm ibeam"),
        "vertical-text": ([f'<g transform="rotate(90 12 12)">{lines("M9 4.5 H15 M12 4.5 V19.5 M9 19.5 H15", s)}</g>'],
                          *mid, ""),
        "wait": ([spinner(i, s) for i in range(FRAMES)], *mid, "watch"),
        "progress": ([arrow(s) + spinner(i, s, 17.5, 18.5, 3.6) for i in range(FRAMES)], *tip,
                     "left_ptr_watch half-busy"),
        "crosshair": ([lines("M12 4 V9.5 M12 14.5 V20 M4 12 H9.5 M14.5 12 H20", s)], *mid,
                      "cross tcross cell plus diamond_cross cross_reverse zoom-in zoom-out"),
        "not-allowed": ([lines("M12 6 A6 6 0 1 1 12 18 A6 6 0 1 1 12 6 M7.8 16.2 L16.2 7.8", s, s["error"])], *mid,
                        "crossed_circle forbidden no-drop circle X_cursor pirate"),
        "grab": ([ring(4.5, s["bg"])], *mid, "fleur-open"),
        "grabbing": ([ring(4, "url(#g)")], *mid, "closedhand dnd-move dnd-none dnd-no-drop"),
        "move": ([lines("M12 4 V20 M4 12 H20 M9.5 6.5 L12 4 L14.5 6.5 M9.5 17.5 L12 20 L14.5 17.5 "
                        "M6.5 9.5 L4 12 L6.5 14.5 M17.5 9.5 L20 12 L17.5 14.5", s)], *mid,
                 "fleur all-scroll size_all all-resize"),
        "ew-resize": ([double_arrow(0, s)], *mid, "sb_h_double_arrow h_double_arrow size_hor col-resize split_h "
                      "e-resize w-resize left_side right_side"),
        "ns-resize": ([double_arrow(90, s)], *mid, "sb_v_double_arrow v_double_arrow size_ver row-resize split_v "
                      "n-resize s-resize top_side bottom_side"),
        "nwse-resize": ([double_arrow(45, s)], *mid, "bd_double_arrow size_fdiag nw-resize se-resize "
                        "top_left_corner bottom_right_corner"),
        "nesw-resize": ([double_arrow(-45, s)], *mid, "fd_double_arrow size_bdiag ne-resize sw-resize "
                        "top_right_corner bottom_left_corner"),
    }


# ── packing ──────────────────────────────────────────────────────────────────
def png(svg_text: str, size: int) -> bytes:
    return subprocess.run(["rsvg-convert", "-w", str(size), "-h", str(size)], input=svg_text.encode(),
                          capture_output=True, check=True).stdout


def xcursor(frames: list[str], hx: float, hy: float) -> bytes:
    """An XCursor file: every frame at every size, premultiplied ARGB."""
    from PIL import Image
    images = []
    for size in XSIZES:
        for f in frames:
            im = Image.open(io.BytesIO(png(f, size))).convert("RGBA")
            raw, px = im.tobytes(), bytearray()
            for i in range(0, len(raw), 4):
                r, g, b, a = raw[i:i + 4]
                px += bytes((b * a // 255, g * a // 255, r * a // 255, a))       # little-endian ARGB
            k = size / 24
            images.append((size, struct.pack("<9I", 36, 0xfffd0002, size, 1, size, size,
                                             round(hx * k), round(hy * k), FRAME_MS if len(frames) > 1 else 0) + px))
    head, toc = 16, 12 * len(images)
    out, pos = bytearray(b"Xcur" + struct.pack("<3I", head, 0x10000, len(images))), head + toc
    for size, chunk in images:
        out += struct.pack("<3I", 0xfffd0002, size, pos)
        pos += len(chunk)
    for _, chunk in images:
        out += chunk
    return bytes(out)


def build(spec: dict, root: Path) -> None:
    s = {"bg": spec["bg"], "border": spec["border"], "error": spec["error"], "accent": spec["accent"],
         "line": spec["line"],
         "accent_end": spec["accent_end"], "body": spec["body"], "round": spec["style"] == "round"}
    s.update(cap="round" if s["round"] else "square", join="round" if s["round"] else "miter")
    src, xdir = root / "src", root / THEME / "cursors"
    (src / "hyprcursors").mkdir(parents=True)
    xdir.mkdir(parents=True)
    (src / "manifest.hl").write_text(f"name = {THEME}\ndescription = ds: follows the palette and mode\n"
                                     "version = 1\ncursors_directory = hyprcursors\n")
    for name, (frames, hx, hy, aliases) in shapes(s).items():
        d = src / "hyprcursors" / name
        d.mkdir()
        meta = [f"resize_algorithm = bilinear", f"hotspot_x = {hx / 24:.4f}", f"hotspot_y = {hy / 24:.4f}",
                "nominal_size = 1.0"]
        for i, f in enumerate(frames):
            (d / f"{i}.svg").write_text(svg(f, s))
            meta.append(f"define_size = 0, {i}.svg" + (f", {FRAME_MS}" if len(frames) > 1 else ""))
        names = aliases.split()
        if names:
            meta.append("define_override = " + ";".join(names))
        (d / "meta.hl").write_text("\n".join(meta) + "\n")
        (xdir / name).write_bytes(xcursor([svg(f, s) for f in frames], hx, hy))
        for alias in names:
            if alias != name and not (xdir / alias).exists():
                (xdir / alias).symlink_to(name)
    made = root / "made"
    made.mkdir()
    subprocess.run(["hyprcursor-util", "--create", str(src), "--output", str(made)],
                   capture_output=True, check=True)
    packed = next(made.iterdir())                     # theme_<name>/
    for part in packed.iterdir():
        shutil.move(str(part), root / THEME / part.name)
    (root / THEME / "index.theme").write_text(f"[Icon Theme]\nName={THEME}\nComment=ds: follows the palette and mode\n"
                                              "Inherits=Adwaita\n")


def main(spec_file: str) -> int:
    spec = json.loads(Path(spec_file).read_text())
    ICONS.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=ICONS, prefix=".ds-cursors-") as tmp:
        build(spec, Path(tmp))
        old = Path(tmp) / "old"
        if OUT.exists():
            OUT.rename(old)
        (Path(tmp) / THEME).rename(OUT)
    default = ICONS / "default" / "index.theme"         # apps that only look at "default"
    default.parent.mkdir(exist_ok=True)
    default.write_text(f"[Icon Theme]\nInherits={THEME}\n")
    subprocess.run(["hyprctl", "setcursor", THEME, str(spec["size"])], capture_output=True)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
