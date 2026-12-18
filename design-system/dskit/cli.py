"""`ds` command line: argument parsing and terminal output only.

Every command is a small function taking the parsed args and returning an exit
status; the work itself happens in the other dskit modules.
"""
from __future__ import annotations

import argparse
import sys
import tomllib

from . import DSError, modes, palettes, power, switch, wallpapers
from .build import BuildReport, build, render_all
from .checks import contrast_report
from .color import hex_to_rgb
from .targets import all_targets
from .tokens import VALUE_SECTIONS, load_tokens


# ── output helpers ───────────────────────────────────────────────────────────
def swatch(hex_colour: str, bg: str) -> str:
    r, g, b = hex_to_rgb(hex_colour)
    br, bgg, bb = hex_to_rgb(bg)
    return (f"\x1b[48;2;{r};{g};{b}m      \x1b[0m "
            f"\x1b[38;2;{r};{g};{b}m\x1b[48;2;{br};{bgg};{bb}m Aa \x1b[0m")


def print_build(report: BuildReport) -> None:
    for name in report.unchanged:
        print(f"  · {name:<16} unchanged")
    for backup in report.backups:
        print(f"  ↳ backed up hand-written {backup}")
    for name, path in report.written:
        print(f"  ✓ {name:<16} {path}")
    if report.reloads:
        print(f"  ⟳ reloaded {len(report.reloads)} app(s)")


def print_power(report: power.PowerReport) -> None:
    parts = ["on AC" if report.on_ac else "on battery"]
    if report.profile:
        parts.append(report.profile)
    print(f"  ⚡ {' · '.join(parts)}")
    for note in report.notes:
        print(f"  ! {note}")


# ── commands ─────────────────────────────────────────────────────────────────
def cmd_build(args) -> int:
    print_build(build(args.targets or None, reload=not args.no_reload))
    return 0


def cmd_check(args) -> int:
    tok = load_tokens()
    print(f"✓ {render_all()} targets render cleanly with palette '{tok['meta.name']}'")
    print("\ncontrast (WCAG):")
    results = contrast_report(tok)
    for r in results:
        print(f"  {'✓' if r.ok else '✗'} {r.fg:<18} on {r.bg:<16} {r.ratio:5.2f}  (≥{r.need})")
    bad = sum(not r.ok for r in results)
    print(f"\n{'all good' if not bad else f'{bad} pair(s) below target'}")
    return 1 if bad else 0


def cmd_show(args) -> int:
    tok = load_tokens(args.palette)
    print(f"palette '{tok['meta.name']}' — {tok.get('meta.description', '')}\n")
    for prefix in ("color.", "syntax.", "ansi."):
        for key, value in tok.items():
            if key.startswith(prefix):
                print(f"  {swatch(value, tok['color.bg'])}  {key:<22} {value}")
        print()
    for section in VALUE_SECTIONS:
        values = ", ".join(f"{k.split('.', 1)[1]}={v}" for k, v in tok.items()
                           if k.startswith(section + "."))
        print(f"  {section:<7} {values}")
    return 0


def cmd_list(args) -> int:
    cur = palettes.current()
    print("palettes:")
    for p in palettes.all_palettes():
        wall = p.wallpaper.name if p.wallpaper else "—"
        if p.wallpaper and not p.wallpaper.exists():
            wall += " (missing!)"
        kind = "generated" if p.generated else "hand-made"
        print(f"  {'●' if p.name == cur else '○'} {p.name:<20} {kind:<10} {wall}")
    print("modes:")
    for name in modes.names():
        print(f"  {'●' if name == modes.current() else '○'} {name}")
    print("targets:")
    for t in all_targets():
        print(f"  [{'on ' if t.enabled else 'off'}] {t.name:<16} -> {t.output}")
    return 0


def _use(name: str) -> int:
    palettes.get(name)                     # fail before printing anything
    print(f"palette → {name}")
    report, wall = switch.use(name)
    print_build(report)
    if wall:
        print(f"  ⟳ wallpaper -> {wall}")
    else:
        print("  · wallpaper not changed (needs awww and ~/.config/hypr/themeSwitcher.sh)")
    return 0


def cmd_use(args) -> int:
    return _use(args.palette)


def cmd_next(args) -> int:
    return _use(switch.neighbour(+1))


def cmd_prev(args) -> int:
    return _use(switch.neighbour(-1))


def cmd_pick(args) -> int:
    name = wallpapers.pick()
    return _use(name) if name else 0


def cmd_sync(args) -> int:
    report = wallpapers.sync(force=args.force)
    for img, name in report.kept:
        print(f"  · {img:<28} -> {name}")
    for img, name, regenerated in report.made:
        print(f"  ✓ {img:<28} -> {name}  {'(regenerated)' if regenerated else '(new)'}")
    for name, wall in report.missing:
        print(f"  ! palette {name}: wallpaper {wall} is missing")
    made = len(report.made)
    print(f"{made} palette(s) written" if made else "everything already has a palette")
    return 0


def cmd_extract(args) -> int:
    name, copied = wallpapers.extract(args.image, args.name)
    if copied:
        print(f"  ✓ copied to wallpapers/")
    print(f"  ✓ palette '{name}' generated — try it: ds use {name}")
    return 0


def cmd_mode(args) -> int:
    cur = modes.current()
    if not args.mode:                          # list
        for name in modes.names():
            desc = modes.load(name)["mode"].get("description", "")
            print(f"  {'●' if name == cur else '○'} {name:<12} {desc}")
        return 0
    name = modes.toggle() if args.mode == "toggle" else args.mode
    modes.set_current(name)
    print(f"mode → {name}")
    print_power(power.apply(load_tokens()))
    print_build(build())
    return 0


def cmd_power(args) -> int:
    print_power(power.apply(load_tokens()))
    return 0


def cmd_rename(args) -> int:
    r = wallpapers.rename(args.old, args.new)
    print(f"  ✓ palette {r.old} -> {r.new}")
    if r.image:
        print(f"  ✓ wallpapers/{r.image[0]} -> wallpapers/{r.image[1]}")
    if r.was_current:                      # generated files carry the palette name
        print_build(build())
    return 0


# ── parser ───────────────────────────────────────────────────────────────────
DESCRIPTION = """\
desktop design system: render app configs from tokens.toml + a palette.
Run without a command to build every target and live-reload apps."""

EPILOG = """\
wallpapers: every image in wallpapers/ has a palette, so switching wallpaper
switches the whole theme (ds pick, ds next/prev, SUPER + W)."""


def parser() -> argparse.ArgumentParser:
    p = argparse.ArgumentParser(prog="ds", description=DESCRIPTION, epilog=EPILOG,
                                formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = p.add_subparsers(dest="command", metavar="command")

    def add(name, fn, help):
        sp = sub.add_parser(name, help=help, description=help)
        sp.set_defaults(func=fn)
        return sp

    b = add("build", cmd_build, "write every enabled target (or only some) and reload apps")
    b.add_argument("targets", nargs="*", help="target names (see ds list)")
    b.add_argument("--no-reload", action="store_true", help="write files, don't reload apps")
    add("check", cmd_check, "render everything in memory and report WCAG contrast")
    s = add("show", cmd_show, "print the resolved tokens as terminal swatches")
    s.add_argument("palette", nargs="?", help="palette to show (default: the active one)")
    add("list", cmd_list, "list palettes and targets")
    u = add("use", cmd_use, "switch palette (and its wallpaper), then build")
    u.add_argument("palette")
    add("next", cmd_next, "switch to the next wallpaper/palette")
    add("prev", cmd_prev, "switch to the previous wallpaper/palette")
    add("pick", cmd_pick, "choose a wallpaper from a rofi thumbnail grid")
    y = add("sync", cmd_sync, "generate palettes for new images in wallpapers/")
    y.add_argument("--force", action="store_true",
                   help="regenerate generated palettes too (hand-made ones are never touched)")
    m = add("mode", cmd_mode, "switch the style mode (zen, sport, …), then build; no argument: list")
    m.add_argument("mode", nargs="?", help="a mode name, or 'toggle' for the next one")
    add("power", cmd_power, "set the power profile for the mode and charger")
    r = add("rename", cmd_rename, "rename a palette (and its wallpaper file)")
    r.add_argument("old")
    r.add_argument("new", help="lowercase letters, digits and '-'")
    e = add("extract", cmd_extract, "copy an image into wallpapers/ and generate its palette")
    e.add_argument("image")
    e.add_argument("name", nargs="?", help="palette name (default: from the file name)")
    return p


def main(argv: list[str] | None = None) -> int:
    argv = sys.argv[1:] if argv is None else argv
    args = parser().parse_args(argv or ["build"])
    if not getattr(args, "func", None):
        parser().print_help()
        return 2
    try:
        return args.func(args)
    except DSError as e:
        print(f"ds: {e}", file=sys.stderr)
        return 1
    except (tomllib.TOMLDecodeError, KeyError) as e:
        print(f"ds: config error: {e}", file=sys.stderr)
        return 1
