#!/usr/bin/env python3
"""ds — desktop design system: render app configs from tokens.toml.

  ds                 build every enabled target and live-reload apps
  ds build [names]   same, optionally only some targets (--no-reload)
  ds check           render everything in memory, validate, report contrast
  ds show            print the resolved palette/roles as terminal swatches
  ds list            list palettes and targets
  ds use <palette>   switch palette (and its wallpaper), then build

Wallpapers (each image in wallpapers/ has a palette; switching one switches both):
  ds sync [--force]  make palettes for new images in wallpapers/ (--force:
                     regenerate generated ones too; hand-made ones are never touched)
  ds extract <image> [name]
                     add one image (copied into wallpapers/) and generate its palette
  ds pick            choose a wallpaper from a rofi thumbnail grid (SUPER + W)
  ds next | prev     cycle through wallpapers/palettes
"""
from __future__ import annotations

import os
import re
import shutil
import subprocess
import sys
import tomllib
from pathlib import Path

ROOT = Path(__file__).resolve().parent
WALLS = ROOT / "wallpapers"
THUMBS = Path(os.environ.get("XDG_CACHE_HOME", Path.home() / ".cache")) / "ds" / "thumbs"
IMAGE_EXT = {".jpg", ".jpeg", ".png", ".webp"}
# The active palette is per-machine state (not tracked in git); tokens.toml's
# `palette` is only the default for machines that never ran `ds use`.
STATE = Path(os.environ.get("XDG_STATE_HOME", Path.home() / ".local" / "state")) / "ds" / "palette"
MARK = "ds:generated"
TAG = re.compile(r"\{\{\s*([\w.]+)\s*(?:\|\s*(\w+)(?::([\w.\-]+))?)?\s*\}\}")
HEX = re.compile(r"^#[0-9a-fA-F]{6}$")


class DSError(Exception):
    pass


# ── token loading ────────────────────────────────────────────────────────────
def load_tokens() -> dict:
    tokens = tomllib.loads((ROOT / "tokens.toml").read_text())
    pname = current_palette()
    ppath = ROOT / "palettes" / f"{pname}.toml"
    if not ppath.exists():
        raise DSError(f"palette '{pname}' not found at {ppath}")
    pal = tomllib.loads(ppath.read_text())
    raw = pal["palette"]
    for k, v in raw.items():
        if not HEX.match(v):
            raise DSError(f"palette.{k} = {v!r} is not #rrggbb")

    def resolve(section: str, table: dict) -> dict:
        out = {}
        for k, v in table.items():
            if isinstance(v, str) and HEX.match(v):
                out[k] = v.lower()
            elif isinstance(v, str) and v in raw:
                out[k] = raw[v].lower()
            else:
                raise DSError(f"{section}.{k} = {v!r}: not a palette key or #rrggbb")
        return out

    flat: dict[str, object] = {}
    flat.update({f"meta.{k}": v for k, v in pal.get("meta", {}).items()})
    flat["meta.root"] = str(ROOT)
    # "real" if accent2 was found in the wallpaper, else "invented" (used by omen-kbd)
    flat["meta.accent2_source"] = "real" if pal.get("meta", {}).get("accent2_from_image", True) else "invented"
    # wallpaper: relative paths are resolved against this directory
    wall = pal.get("meta", {}).get("wallpaper", "")
    if wall:
        wp = Path(os.path.expanduser(wall))
        flat["meta.wallpaper_path"] = str(wp if wp.is_absolute() else ROOT / wp)
    else:
        flat["meta.wallpaper_path"] = ""
    flat.update({f"palette.{k}": v.lower() for k, v in raw.items()})
    for section, table in (("color", tokens["color"]), ("syntax", tokens["syntax"]),
                           ("ansi", pal["ansi"])):
        flat.update({f"{section}.{k}": v for k, v in resolve(section, table).items()})
    for section in ("shape", "space", "font", "effect", "motion"):
        for k, v in tokens.get(section, {}).items():
            flat[f"{section}.{k}"] = v
    return flat


# ── filters ──────────────────────────────────────────────────────────────────
def rgb(h: str) -> tuple[int, int, int]:
    return int(h[1:3], 16), int(h[3:5], 16), int(h[5:7], 16)


def alpha_arg(arg: str | None, tok: dict) -> float:
    if arg is None:
        raise DSError("filter needs an alpha argument, e.g. rgba:0.8 or rgba:effect.glass")
    v = tok[arg] if arg in tok else arg
    try:
        a = float(v)
    except ValueError:
        raise DSError(f"bad alpha {arg!r}")
    if not 0 <= a <= 1:
        raise DSError(f"alpha {a} outside 0..1")
    return a


def apply_filter(val, name, arg, tok):
    if name is None:
        if isinstance(val, bool):
            return "true" if val else "false"
        return str(val)
    if name == "ms":  # "0.25s" / "250ms" -> 250
        v = str(val)
        return str(round(float(v[:-2]))) if v.endswith("ms") else str(round(float(v.rstrip("s")) * 1000))
    if name == "lua":  # lua literal
        if isinstance(val, bool):
            return "true" if val else "false"
        return f'"{val}"' if isinstance(val, str) else str(val)
    if not (isinstance(val, str) and HEX.match(val)):
        raise DSError(f"filter '{name}' needs a colour, got {val!r}")
    r, g, b = rgb(val)
    if name == "bare":
        return val[1:]
    if name == "rgb":
        return f"{r}, {g}, {b}"
    if name == "sgr":  # ANSI truecolour parameters: r;g;b
        return f"{r};{g};{b}"
    a = alpha_arg(arg, tok)
    if name == "rgba":
        return f"rgba({r}, {g}, {b}, {a:g})"
    if name == "hexa":
        return f"{val}{round(a * 255):02x}"
    if name == "argb":  # Qt/QML: #aarrggbb
        return f"#{round(a * 255):02x}{val[1:]}"
    if name == "hypr":
        return f"rgba({val[1:]}{round(a * 255):02x})"
    raise DSError(f"unknown filter '{name}'")


def render(template: str, tok: dict, where: str) -> str:
    def sub(m):
        key, filt, arg = m.groups()
        if key not in tok:
            raise DSError(f"{where}: unknown token '{key}'")
        return apply_filter(tok[key], filt, arg, tok)
    return TAG.sub(sub, template)


# ── targets ──────────────────────────────────────────────────────────────────
def load_targets(only: list[str] | None = None) -> list[dict]:
    ts = tomllib.loads((ROOT / "targets.toml").read_text())["target"]
    ts = [t for t in ts if t.get("enabled", True)]
    if only:
        names = {t["name"] for t in ts}
        bad = [n for n in only if n not in names]
        if bad:
            raise DSError(f"unknown target(s): {', '.join(bad)}")
        ts = [t for t in ts if t["name"] in only]
    return ts


def produce(t: dict, tok: dict) -> tuple[Path, str]:
    """Return (path, full new file content) without writing anything."""
    out = Path(os.path.expanduser(t["output"]))
    body = render((ROOT / "templates" / t["template"]).read_text(), tok, t["template"])
    if t.get("mode", "file") == "file":
        return out, body
    region = t["region"]
    if not out.exists():
        raise DSError(f"{t['name']}: {out} missing (region mode needs an existing file)")
    text = out.read_text()
    pat = re.compile(rf"(^[^\n]*ds:begin {re.escape(region)}[^\n]*\n)(.*?)(^[^\n]*ds:end {re.escape(region)})",
                     re.S | re.M)
    if not pat.search(text):
        raise DSError(f"{t['name']}: markers 'ds:begin/end {region}' not found in {out}")
    if not body.endswith("\n"):
        body += "\n"
    return out, pat.sub(lambda m: m.group(1) + body + m.group(3), text, count=1)


def build(only=None, reload=True, dry=False) -> int:
    tok = load_tokens()
    targets = load_targets(only)
    results = [(t, *produce(t, tok)) for t in targets]  # render all first: all-or-nothing
    if dry:
        print(f"✓ {len(results)} targets render cleanly with palette '{tok['meta.name']}'")
        return 0
    reloads: list[str] = []
    for t, path, content in results:
        old = path.read_text() if path.exists() else None
        if old == content:
            print(f"  · {t['name']:<16} unchanged")
            if t.get("always_reload") and t.get("reload"):
                cmd = render(t["reload"], tok, f"{t['name']}.reload")
                if cmd not in reloads:
                    reloads.append(cmd)
            continue
        path.parent.mkdir(parents=True, exist_ok=True)
        if old is not None and t.get("mode", "file") == "file" and MARK not in old:
            bak = path.with_name(path.name + ".pre-ds")
            if not bak.exists():
                shutil.copy2(path, bak)
                print(f"  ↳ backed up hand-written {path.name} -> {bak.name}")
        path.write_text(content)
        print(f"  ✓ {t['name']:<16} {path}")
        cmd = render(t["reload"], tok, f"{t['name']}.reload") if t.get("reload") else None
        if cmd and cmd not in reloads:
            reloads.append(cmd)
    if reload:
        for cmd in reloads:
            subprocess.run(cmd, shell=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        if reloads:
            print(f"  ⟳ reloaded {len(reloads)} app(s)")
    return 0


# ── checks ───────────────────────────────────────────────────────────────────
def luminance(h: str) -> float:
    def ch(c):
        c /= 255
        return c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4
    r, g, b = rgb(h)
    return 0.2126 * ch(r) + 0.7152 * ch(g) + 0.0722 * ch(b)


def contrast(a: str, b: str) -> float:
    la, lb = sorted((luminance(a), luminance(b)), reverse=True)
    return (la + 0.05) / (lb + 0.05)


PAIRS = [  # (fg, bg, minimum) — 4.5 body text, 3.0 large/UI, 2.0 decorative
    ("color.fg", "color.bg", 4.5), ("color.fg", "color.surface", 4.5),
    ("color.fg_muted", "color.bg", 4.5), ("color.fg_faint", "color.bg", 2.0),
    ("color.fg", "color.selection", 4.5), ("color.on_accent", "color.accent", 4.5),
    ("color.on_accent", "color.accent_alt", 4.5), ("color.accent", "color.bg", 3.0),
    ("color.accent_alt", "color.bg", 3.0), ("color.error", "color.bg", 3.0),
    ("color.warning", "color.bg", 3.0), ("syntax.comment", "color.bg", 3.0),
    ("syntax.string", "color.bg", 4.5), ("syntax.keyword", "color.bg", 4.5),
    ("syntax.func", "color.bg", 4.5), ("syntax.type", "color.bg", 4.5),
]


def check() -> int:
    tok = load_tokens()
    build(dry=True)
    bad = 0
    print("\ncontrast (WCAG):")
    for f, b, need in PAIRS:
        r = contrast(tok[f], tok[b])
        ok = r >= need
        bad += not ok
        print(f"  {'✓' if ok else '✗'} {f:<18} on {b:<16} {r:5.2f}  (≥{need})")
    print(f"\n{'all good' if not bad else f'{bad} pair(s) below target'}")
    return 1 if bad else 0


def show() -> int:
    tok = load_tokens()
    bg = rgb(tok["color.bg"])
    print(f"palette '{tok['meta.name']}' — {tok.get('meta.description', '')}\n")
    for prefix in ("color.", "syntax.", "ansi."):
        for k, v in tok.items():
            if k.startswith(prefix):
                r, g, b = rgb(v)
                print(f"  \x1b[48;2;{r};{g};{b}m      \x1b[0m "
                      f"\x1b[38;2;{r};{g};{b}m\x1b[48;2;{bg[0]};{bg[1]};{bg[2]}m Aa \x1b[0m  {k:<22} {v}")
        print()
    for k in ("shape", "space", "font", "effect", "motion"):
        vals = ", ".join(f"{kk.split('.', 1)[1]}={v}" for kk, v in tok.items() if kk.startswith(k + "."))
        print(f"  {k:<7} {vals}")
    return 0


def current_palette() -> str:
    """Active palette: the per-machine state file, else tokens.toml's default."""
    if STATE.exists():
        name = STATE.read_text().strip()
        if (ROOT / "palettes" / f"{name}.toml").exists():
            return name
    return tomllib.loads((ROOT / "tokens.toml").read_text()).get("palette", "")


def palettes() -> list[dict]:
    """Every palette with its resolved wallpaper path (or None)."""
    out = []
    for p in sorted((ROOT / "palettes").glob("*.toml")):
        meta = tomllib.loads(p.read_text()).get("meta", {})
        wall = meta.get("wallpaper")
        wp = None
        if wall:
            wp = Path(os.path.expanduser(wall))
            wp = (wp if wp.is_absolute() else ROOT / wp).resolve()
        out.append({"name": p.stem, "path": p, "meta": meta, "wallpaper": wp,
                    "generated": bool(meta.get("generated"))})
    return out


def list_all() -> int:
    cur = current_palette()
    print("palettes:")
    for p in palettes():
        wall = p["wallpaper"].name if p["wallpaper"] else "—"
        if p["wallpaper"] and not p["wallpaper"].exists():
            wall += " (missing!)"
        kind = "generated" if p["generated"] else "hand-made"
        print(f"  {'●' if p['name'] == cur else '○'} {p['name']:<20} {kind:<10} {wall}")
    print("targets:")
    for t in tomllib.loads((ROOT / "targets.toml").read_text())["target"]:
        state = "on " if t.get("enabled", True) else "off"
        print(f"  [{state}] {t['name']:<16} -> {t['output']}")
    return 0


def use(name: str) -> int:
    if not (ROOT / "palettes" / f"{name}.toml").exists():
        raise DSError(f"no palette palettes/{name}.toml")
    STATE.parent.mkdir(parents=True, exist_ok=True)
    STATE.write_text(name + "\n")
    print(f"palette → {name}")
    build()
    wall = load_tokens().get("meta.wallpaper_path")
    switcher = Path.home() / ".config/hypr/themeSwitcher.sh"
    if wall and switcher.exists() and Path(wall).exists():
        subprocess.run([str(switcher), wall], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        print(f"  ⟳ wallpaper -> {wall}")
    return 0


# ── wallpapers → palettes ────────────────────────────────────────────────────
def need_pillow() -> None:
    """Pillow is only needed for image analysis. If it isn't installed, re-run
    this command through `uv` with Pillow provided on the fly."""
    try:
        import PIL  # noqa: F401
    except ImportError:
        if os.environ.get("DS_UV") != "1" and shutil.which("uv"):
            os.execvpe("uv", ["uv", "run", "-q", "--with", "pillow", "python3",
                              str(ROOT / "ds.py"), *sys.argv[1:]], {**os.environ, "DS_UV": "1"})
        raise DSError("image analysis needs Pillow: sudo pacman -S python-pillow")


def slug(text: str) -> str:
    s = re.sub(r"[^a-z0-9]+", "-", text.lower()).strip("-")
    return s or "wallpaper"


def thumb_for(image: Path) -> Path:
    return THUMBS / f"{slug(image.stem)}-{int(image.stat().st_mtime)}.png"


def make_palette(image: Path, name: str) -> None:
    sys.path.insert(0, str(ROOT))
    import palette_gen
    ref = os.path.relpath(image, ROOT) if image.is_relative_to(ROOT) else str(image)
    (ROOT / "palettes" / f"{name}.toml").write_text(palette_gen.generate(image, name, ref))
    palette_gen.thumbnail(image, thumb_for(image))


def sync(force: bool = False) -> int:
    need_pillow()
    WALLS.mkdir(exist_ok=True)
    pals = palettes()
    owners = {p["wallpaper"]: p for p in pals if p["wallpaper"]}
    taken = {p["name"] for p in pals}
    made = 0
    for img in sorted(f for f in WALLS.iterdir() if f.suffix.lower() in IMAGE_EXT):
        img = img.resolve()
        owner = owners.get(img)
        if owner and not (force and owner["generated"]):
            print(f"  · {img.name:<28} -> {owner['name']}")
            if not thumb_for(img).exists():
                sys.path.insert(0, str(ROOT))
                import palette_gen
                palette_gen.thumbnail(img, thumb_for(img))
            continue
        name = owner["name"] if owner else slug(img.stem)
        if not owner:
            base, n = name, 2
            while name in taken:
                name, n = f"{base}-{n}", n + 1
            taken.add(name)
        make_palette(img, name)
        made += 1
        print(f"  ✓ {img.name:<28} -> {name}  {'(regenerated)' if owner else '(new)'}")
    for p in pals:
        if p["wallpaper"] and not p["wallpaper"].exists():
            print(f"  ! palette {p['name']}: wallpaper {p['wallpaper']} is missing")
    print(f"{made} palette(s) written" if made else "everything already has a palette")
    return 0


def extract(image: str, name: str | None = None) -> int:
    need_pillow()
    src = Path(os.path.expanduser(image)).resolve()
    if not src.is_file() or src.suffix.lower() not in IMAGE_EXT:
        raise DSError(f"not an image: {image}")
    WALLS.mkdir(exist_ok=True)
    dst = (WALLS / src.name).resolve()
    if src != dst:
        if dst.exists() and dst.read_bytes() != src.read_bytes():
            raise DSError(f"wallpapers/{src.name} already exists (different image); rename one")
        shutil.copy2(src, dst)
        print(f"  ✓ copied to wallpapers/{dst.name}")
    name = slug(name or dst.stem)
    existing = next((p for p in palettes() if p["name"] == name), None)
    if existing and not existing["generated"]:
        raise DSError(f"palette '{name}' is hand-made; pick another name")
    make_palette(dst, name)
    print(f"  ✓ palette '{name}' generated — try it: ds use {name}")
    return 0


def switchable() -> list[dict]:
    return [p for p in palettes() if p["wallpaper"] and p["wallpaper"].exists()]


def cycle(step: int) -> int:
    items = switchable()
    if not items:
        raise DSError("no palettes with wallpapers (run: ds sync)")
    names = [p["name"] for p in items]
    cur = current_palette()
    i = names.index(cur) if cur in names else -step
    return use(names[(i + step) % len(names)])


PICK_THEME = """
window   { location: center; y-offset: 0; width: 1000px; }
listview { columns: 3; lines: %d; spacing: 8px; flow: horizontal; fixed-height: true; }
element  { orientation: vertical; padding: 8px; spacing: 6px; }
element-icon { size: 280px; }
element-text { horizontal-align: 0.5; }
"""


def pick() -> int:
    items = switchable()
    if not items:
        raise DSError("no palettes with wallpapers (run: ds sync)")
    rows = []
    for p in items:
        th = thumb_for(p["wallpaper"])
        icon = th if th.exists() else p["wallpaper"]
        rows.append(f"{p['name']}\0icon\x1f{icon}")
    names = [p["name"] for p in items]
    cur = names.index(current_palette()) if current_palette() in names else 0
    res = subprocess.run(
        ["rofi", "-dmenu", "-i", "-show-icons", "-p", "wallpaper", "-format", "i",
         "-a", str(cur), "-selected-row", str(cur), "-theme-str", PICK_THEME % min(2, -(-len(items) // 3))],
        input="\n".join(rows), capture_output=True, text=True)
    if res.returncode != 0 or not res.stdout.strip().isdigit():
        return 0  # cancelled
    return use(names[int(res.stdout.strip())])


def main(argv: list[str]) -> int:
    cmd, *rest = argv or ["build"]
    try:
        if cmd == "build":
            flags = [a for a in rest if a.startswith("-")]
            return build([a for a in rest if not a.startswith("-")] or None,
                         reload="--no-reload" not in flags)
        if cmd == "check":
            return check()
        if cmd == "show":
            return show()
        if cmd == "list":
            return list_all()
        if cmd == "use" and len(rest) == 1:
            return use(rest[0])
        if cmd == "sync":
            return sync(force="--force" in rest)
        if cmd == "extract" and 1 <= len(rest) <= 2:
            return extract(*rest)
        if cmd == "pick":
            return pick()
        if cmd in ("next", "prev"):
            return cycle(1 if cmd == "next" else -1)
        print(__doc__)
        return 0 if cmd in ("-h", "--help", "help") else 2
    except DSError as e:
        print(f"ds: {e}", file=sys.stderr)
        return 1
    except (tomllib.TOMLDecodeError, KeyError) as e:
        print(f"ds: config error: {e}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
