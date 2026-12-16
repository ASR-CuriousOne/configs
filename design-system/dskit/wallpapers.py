"""The wallpapers/ folder: every image gets a palette; switching wallpaper
switches theme. Image analysis needs Pillow (see ensure_pillow)."""
from __future__ import annotations

import os
import re
import shutil
import subprocess
import sys
from dataclasses import dataclass, field
from pathlib import Path

from . import DSError, palettes
from .paths import ENTRY, IMAGE_EXT, PALETTES, ROOT, THUMBS, TOKENS_FILE, WALLPAPERS


def ensure_pillow() -> None:
    """Pillow is only needed for image analysis. If it isn't installed, re-run
    this command through `uv` with Pillow provided on the fly."""
    try:
        import PIL  # noqa: F401
    except ImportError:
        if os.environ.get("DS_UV") != "1" and shutil.which("uv"):
            os.execvpe("uv", ["uv", "run", "-q", "--with", "pillow", "python3",
                              str(ENTRY), *sys.argv[1:]], {**os.environ, "DS_UV": "1"})
        raise DSError("image analysis needs Pillow: sudo pacman -S python-pillow")


def slug(text: str) -> str:
    """'Starship Above Ocean' -> 'starship-above-ocean' (palette names)."""
    return re.sub(r"[^a-z0-9]+", "-", text.lower()).strip("-") or "wallpaper"


def thumb_for(image: Path) -> Path:
    """Cached thumbnail path; the mtime in the name invalidates stale ones."""
    return THUMBS / f"{slug(image.stem)}-{int(image.stat().st_mtime)}.png"


def images() -> list[Path]:
    WALLPAPERS.mkdir(exist_ok=True)
    return sorted(f.resolve() for f in WALLPAPERS.iterdir() if f.suffix.lower() in IMAGE_EXT)


def make_palette(image: Path, name: str) -> None:
    from . import generator
    ref = os.path.relpath(image, ROOT) if image.is_relative_to(ROOT) else str(image)
    (PALETTES / f"{name}.toml").write_text(generator.generate(image, name, ref))
    generator.thumbnail(image, thumb_for(image))


def _free_name(base: str, taken: set[str]) -> str:
    name, n = base, 2
    while name in taken:
        name, n = f"{base}-{n}", n + 1
    return name


@dataclass
class SyncReport:
    kept: list[tuple[str, str]] = field(default_factory=list)       # (image, palette)
    made: list[tuple[str, str, bool]] = field(default_factory=list)  # (image, palette, regenerated)
    missing: list[tuple[str, str]] = field(default_factory=list)    # (palette, wallpaper)


def sync(force: bool = False) -> SyncReport:
    """Generate palettes for images that have none. force: also regenerate
    generated palettes (hand-made ones are never touched)."""
    ensure_pillow()
    from . import generator
    pals = palettes.all_palettes()
    owners = {p.wallpaper: p for p in pals if p.wallpaper}
    taken = {p.name for p in pals}
    report = SyncReport()
    for img in images():
        owner = owners.get(img)
        if owner and not (force and owner.generated):
            report.kept.append((img.name, owner.name))
            if not thumb_for(img).exists():
                generator.thumbnail(img, thumb_for(img))
            continue
        name = owner.name if owner else _free_name(slug(img.stem), taken)
        taken.add(name)
        make_palette(img, name)
        report.made.append((img.name, name, owner is not None))
    report.missing = [(p.name, str(p.wallpaper)) for p in pals
                      if p.wallpaper and not p.wallpaper.exists()]
    return report


def extract(image: str, name: str | None = None) -> tuple[str, bool]:
    """Copy an image into wallpapers/ and generate its palette.
    Returns (palette name, whether the image was copied)."""
    ensure_pillow()
    src = Path(os.path.expanduser(image)).resolve()
    if not src.is_file() or src.suffix.lower() not in IMAGE_EXT:
        raise DSError(f"not an image: {image}")
    WALLPAPERS.mkdir(exist_ok=True)
    dst = (WALLPAPERS / src.name).resolve()
    copied = src != dst
    if copied:
        if dst.exists() and dst.read_bytes() != src.read_bytes():
            raise DSError(f"wallpapers/{src.name} already exists (different image); rename one")
        shutil.copy2(src, dst)
    name = slug(name or dst.stem)
    if palettes.exists(name) and not palettes.get(name).generated:
        raise DSError(f"palette '{name}' is hand-made; pick another name")
    make_palette(dst, name)
    return name, copied


# ── rofi picker ──────────────────────────────────────────────────────────────
PICK_THEME = """
window   { location: center; y-offset: 0; width: 1000px; }
listview { columns: 3; lines: %d; spacing: 8px; flow: horizontal; fixed-height: true; }
element  { orientation: vertical; padding: 8px; spacing: 6px; cursor: pointer; }
element-icon { size: 280px; cursor: inherit; }
element-text { horizontal-align: 0.5; cursor: inherit; }
"""


def pick() -> str | None:
    """Show a rofi thumbnail grid; returns the chosen palette or None."""
    if not shutil.which("rofi"):
        raise DSError("the picker needs rofi (sudo pacman -S rofi); or use: ds next / ds use NAME")
    items = palettes.switchable()
    if not items:
        raise DSError("no palettes with wallpapers (run: ds sync)")
    rows = []
    for p in items:
        thumb = thumb_for(p.wallpaper)
        rows.append(f"{p.name}\0icon\x1f{thumb if thumb.exists() else p.wallpaper}")
    names = [p.name for p in items]
    cur = names.index(palettes.current()) if palettes.current() in names else 0
    rows_shown = min(2, -(-len(items) // 3))            # ceil(n / 3), at most 2
    res = subprocess.run(
        ["rofi", "-dmenu", "-i", "-show-icons", "-p", "wallpaper", "-format", "i",
         "-a", str(cur), "-selected-row", str(cur), "-theme-str", PICK_THEME % rows_shown,
         # mouse: hovering highlights, one click picks (rofi's default needs a double-click)
         "-hover-select", "-me-select-entry", "", "-me-accept-entry", "MousePrimary"],
        input="\n".join(rows), capture_output=True, text=True)
    if res.returncode != 0 or not res.stdout.strip().isdigit():
        return None                                     # cancelled
    return names[int(res.stdout.strip())]


@dataclass
class RenameReport:
    old: str
    new: str
    image: tuple[str, str] | None = None      # (old file, new file) if the image was renamed
    was_current: bool = False


def rename(old: str, new: str) -> RenameReport:
    """Rename palette `old` to `new`: its .toml, its [meta] name and (if it
    lives in wallpapers/) its image, so palette and wallpaper stay paired.
    The active palette and tokens.toml's default follow the rename."""
    pal = palettes.get(old)
    if slug(new) != new:
        raise DSError(f"'{new}' isn't a valid name: use lowercase letters, digits and '-' "
                      f"(e.g. {slug(new)})")
    if palettes.exists(new):
        raise DSError(f"a palette called '{new}' already exists")
    src = PALETTES / f"{old}.toml"
    text = src.read_text()
    text, n = re.subn(r'^(name\s*=\s*)"[^"]*"', rf'\g<1>"{new}"', text, count=1, flags=re.M)
    if n != 1:
        raise DSError(f"{src.name}: no name = \"...\" line in [meta]")
    report = RenameReport(old, new, was_current=palettes.current() == old)

    img = pal.wallpaper
    if img and img.exists() and img.parent.resolve() == WALLPAPERS.resolve():
        target = WALLPAPERS / f"{new}{img.suffix.lower()}"
        if target.exists():
            raise DSError(f"wallpapers/{target.name} already exists")
        img.rename(target)
        # the wallpaper reference and the header/description that name the file
        text = re.sub(r'^(wallpaper\s*=\s*)"[^"]*"',
                      rf'\g<1>"{os.path.relpath(target, ROOT)}"', text, count=1, flags=re.M)
        text = text.replace(img.name, target.name)
        report.image = (img.name, target.name)

    (PALETTES / f"{new}.toml").write_text(text)
    src.unlink()
    if report.was_current:
        palettes.set_current(new)
    tokens = TOKENS_FILE.read_text()
    if re.search(rf'^palette\s*=\s*"{re.escape(old)}"', tokens, flags=re.M):
        TOKENS_FILE.write_text(re.sub(rf'^(palette\s*=\s*)"{re.escape(old)}"',
                                      rf'\g<1>"{new}"', tokens, count=1, flags=re.M))
    return report
