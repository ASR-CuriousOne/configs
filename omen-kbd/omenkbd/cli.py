"""`omen-kbd` command line."""
from __future__ import annotations

import argparse
import sys
import time

from . import KbdError, config, device, fade, scheme
from .color import norm


def swatch(c: str) -> str:
    if not sys.stdout.isatty():
        return ""
    r, g, b = (int(c[i:i + 2], 16) for i in (0, 2, 4))
    return f"\x1b[48;2;{r};{g};{b}m      \x1b[0m"


def cmd_get(args) -> int:
    for i, (name, c) in enumerate(zip(device.ZONE_NAMES, device.read_zones())):
        print(f"  zone{i} {name:<7} {c} {swatch(c)}")
    return 0


def cmd_set(args) -> int:
    if len(args.colors) not in (1, 4):
        raise KbdError("set takes 1 or 4 colours")
    device.write_zones([norm(c) for c in args.colors] * (4 // len(args.colors)))
    return 0


def cmd_colors(args) -> int:
    cfg = config.load()
    for rng in cfg.ranges:
        print(f"  [{rng.name}]")
        for pos, c in rng.anchors:
            print(f"    {pos % 360:>4.0f}°  {c} {swatch(c)}")
    print("  [white]")
    for name, c in (("cold", cfg.cold_white), ("neutral", cfg.neutral_white)):
        print(f"    {name:<8}{c} {swatch(c)}")
    return 0


def cmd_preview(args) -> int:
    cfg = config.load()
    steps = [(f"{rng.name} {pos % 360:>3.0f}°", c) for rng in cfg.ranges for pos, c in rng.sweep()]
    steps += [("white cold", cfg.cold_white), ("white neutral", cfg.neutral_white)]
    before = device.read_zones()
    try:
        for label, c in steps:
            print(f"  {label:<14} {c} {swatch(c)}", flush=True)
            device.write_zones([c] * 4)
            time.sleep(args.seconds)
    except KeyboardInterrupt:
        print()
    finally:
        device.write_zones(before)
    return 0


def cmd_theme(args) -> int:
    if not device.present():
        return 0            # not an OMEN / driver absent: nothing to do, no error
    s = scheme.compute(norm(args.accent), norm(args.accent2), args.source == "real", config.load())
    if args.fade > 0:
        fade.fade(s.zones, args.fade)          # blocks for `--fade` seconds
    else:
        device.write_zones(s.zones)
    print(f"  keyboard: {s.describe()}")
    return 0


def parser() -> argparse.ArgumentParser:
    p = argparse.ArgumentParser(
        prog="omen-kbd", description="HP OMEN four-zone keyboard backlight "
        "(zones: left, middle, right, WASD). Without a command: get.")
    sub = p.add_subparsers(dest="command", metavar="command")

    def add(name, fn, help):
        sp = sub.add_parser(name, help=help, description=help)
        sp.set_defaults(func=fn)
        return sp

    add("get", cmd_get, "show the current zone colours")
    s = add("set", cmd_set, "set one colour for all zones, or four (left middle right wasd)")
    s.add_argument("colors", nargs="+", metavar="RRGGBB")
    add("colors", cmd_colors, "show the colour ranges from led-colors.toml")
    v = add("preview", cmd_preview, "sweep every colour range on the keys, then restore")
    v.add_argument("seconds", nargs="?", type=float, default=1.0, help="per colour (default 1)")
    t = add("theme", cmd_theme, "apply a theme (used by ds): warm sides, cold middle, white WASD")
    t.add_argument("accent", help="theme accent (becomes the cold middle zone)")
    t.add_argument("accent2", help="theme second accent (warm sides, if real)")
    t.add_argument("source", choices=("real", "invented"),
                   help="whether accent2 is a real colour of the wallpaper")
    t.add_argument("--fade", type=float, default=0, metavar="SECONDS",
                   help="fade from the current colours (ds: with the wallpaper transition)")
    return p


def main(argv: list[str] | None = None) -> int:
    argv = sys.argv[1:] if argv is None else argv
    args = parser().parse_args(argv or ["get"])
    try:
        return args.func(args)
    except KbdError as e:
        print(f"omen-kbd: {e}", file=sys.stderr)
        return e.code
