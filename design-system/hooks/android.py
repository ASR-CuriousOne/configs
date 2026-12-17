#!/usr/bin/env python3
"""Theme the Android phone over adb, from what `ds` rendered.

Reads <staging>/settings.json (templates/android.json) and the Termux bundle
in <staging>/termux/ (Termux's home layout), and applies, in order:

  night    `cmd uimode night yes|no`, from the palette's variant
  accent   the Material You overlay JSON in the secure settings
           (theme_customization_overlay_packages): accent + Monet style
  termux   pushes the bundle to <android.staging>/termux on shared storage,
           with a stamp; ~/.config/ds/sync.sh inside Termux installs it at the
           next session (adb can't write into Termux's private storage)
  wallpaper  a 1080×2400 crop of the palette's wallpaper, pushed to
           Pictures/ds/ and opened in the system's crop-and-set screen: on
           realme, pick lock/home/both, then Apply

Each step reads the phone's current value (or a hash in the state dir) and only
writes when something changed, so an unchanged `ds` costs a few quick reads.
The phone may be unplugged, unauthorised, or drop mid-way: every failure is
logged as one line and the step is skipped. This never fails the build (ds
runs it in the background). Log: ~/.local/state/ds/android.log

Usage: android.py <staging dir> [--force]
       android.py --render <src> <dst> <width> <height>   (internal, needs Pillow)
"""
from __future__ import annotations

import fcntl
import hashlib
import json
import os
import shutil
import subprocess
import sys
import time
from pathlib import Path

STATE = Path(os.environ.get("XDG_STATE_HOME", Path.home() / ".local" / "state")) / "ds"
LOG = STATE / "android.log"
LOCK = STATE / "android.lock"
HASHES = STATE / "android-applied.json"
SERIAL_FILE = STATE / "android-serial"     # per machine: which phone (not in git)
OVERLAY = "theme_customization_overlay_packages"
TERMUX_PARTS = ("stamp",)          # files in the bundle that are not hashed


class PhoneError(Exception):
    pass


def log(msg: str) -> None:
    line = f"{time.strftime('%Y-%m-%d %H:%M:%S')}  {msg}"
    print(line, file=sys.stderr)
    STATE.mkdir(parents=True, exist_ok=True)
    lines = LOG.read_text().splitlines()[-199:] if LOG.exists() else []
    LOG.write_text("\n".join(lines + [line]) + "\n")


# ── adb ──────────────────────────────────────────────────────────────────────
def _adb(*args: str, timeout: float = 10) -> str:
    try:
        r = subprocess.run(["adb", *args], stdin=subprocess.DEVNULL, capture_output=True,
                           text=True, timeout=timeout)
    except subprocess.TimeoutExpired:
        raise PhoneError(f"adb {' '.join(args[:4])}: timed out")
    if r.returncode != 0:
        raise PhoneError((r.stderr or r.stdout).strip().splitlines()[-1] if (r.stderr or r.stdout).strip()
                         else f"adb exited {r.returncode}")
    return r.stdout


def wanted_serial(spec_serial: str) -> str:
    """tokens.toml's serial, else the per-machine file, else "" (any one phone)."""
    if spec_serial:
        return spec_serial
    return SERIAL_FILE.read_text().strip() if SERIAL_FILE.exists() else ""


def find_phone(usb: str) -> str | None:
    """The serial to use: the USB connection if it's up, else its wireless
    pairing (adb-<serial>-…._adb-tls-connect._tcp), else None. With no serial
    configured, the one phone connected over USB (none or several: None)."""
    try:
        out = _adb("devices", timeout=4)
    except (PhoneError, FileNotFoundError):
        return None
    ready = [l.split()[0] for l in out.splitlines()[1:] if l.strip().endswith("device")]
    if not usb:
        wired = [s for s in ready if "._adb-tls-connect." not in s]
        return wired[0] if len(wired) == 1 else None
    if usb in ready:
        return usb
    return next((s for s in ready if s.startswith(f"adb-{usb}")), None)


class Phone:
    def __init__(self, serial: str):
        self.serial = serial

    def shell(self, cmd: str, timeout: float = 10) -> str:
        return _adb("-s", self.serial, "shell", cmd, timeout=timeout).strip()

    def push(self, src: Path, dst: str, timeout: float = 120) -> None:
        _adb("-s", self.serial, "push", str(src), dst, timeout=timeout)


# ── steps ────────────────────────────────────────────────────────────────────
def step_night(phone: Phone, spec: dict, applied: dict) -> str:
    want = "no" if spec.get("night") == "light" else "yes"
    current = phone.shell("cmd uimode night")             # "Night mode: yes"
    if current.split(":")[-1].strip() == want:
        return f"dark mode {want} (unchanged)"
    phone.shell(f"cmd uimode night {want}")
    return f"dark mode → {want}"


def overlay_json(current: dict, accent: str, style: str) -> dict:
    """The overlay settings with our accent and style (other keys kept)."""
    return {**current,
            "android.theme.customization.system_palette": accent,
            "android.theme.customization.accent_color": accent,
            "android.theme.customization.color_source": "preset",
            "android.theme.customization.theme_style": style}


def step_accent(phone: Phone, spec: dict, applied: dict) -> str:
    raw = phone.shell(f"settings get secure {OVERLAY}")
    try:
        current = json.loads(raw) if raw and raw != "null" else {}
    except json.JSONDecodeError:
        current = {}
    new = overlay_json(current, spec["accent"], spec["theme_style"])
    if new == current:
        return f"accent #{spec['accent']} {spec['theme_style']} (unchanged)"
    value = json.dumps(new, separators=(",", ":"))
    phone.shell(f"settings put secure {OVERLAY} '{value}'")
    return f"accent → #{spec['accent']} {spec['theme_style']}"


def _font_file(family: str) -> Path | None:
    try:
        out = subprocess.run(["fc-match", "-f", "%{file}", f"{family}:style=Regular"],
                             capture_output=True, text=True, timeout=5).stdout.strip()
    except (OSError, subprocess.TimeoutExpired):
        return None
    return Path(out) if out and Path(out).is_file() else None


def bundle_hash(root: Path) -> str:
    h = hashlib.sha256()
    for f in sorted(p for p in root.rglob("*") if p.is_file() and p.name not in TERMUX_PARTS):
        h.update(str(f.relative_to(root)).encode())
        h.update(f.read_bytes())
    return h.hexdigest()[:16]


def step_termux(phone: Phone, spec: dict, applied: dict, staging: Path) -> str:
    root = staging / "termux"
    font = _font_file(spec.get("font", ""))
    if font:
        dst = root / ".termux" / "font.ttf"
        if not dst.exists() or dst.stat().st_size != font.stat().st_size:
            dst.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(font, dst)
    digest = bundle_hash(root)
    if applied.get("termux") == digest:
        return "termux bundle (unchanged)"
    (root / "stamp").write_text(digest + "\n")
    # push the folder into the staging dir: adb merges it into <staging>/termux
    # (pushing "termux/." would lose the "/." to pathlib and nest a second termux/)
    phone.shell(f"mkdir -p '{spec['staging']}'")
    phone.push(root, spec["staging"])
    applied["termux"] = digest
    return f"termux bundle pushed ({digest}); applies at the next Termux session"


def render_wallpaper(src: Path, dst: Path, width: int, height: int) -> None:
    """Crop to the phone's aspect around the most detailed region (column or
    row with the most edge energy), then scale to width×height."""
    from PIL import Image, ImageFilter, ImageOps
    im = ImageOps.exif_transpose(Image.open(src)).convert("RGB")
    w, h = im.size
    target = width / height
    small = im.convert("L").resize((256, max(1, round(256 * h / w))))
    edges = small.filter(ImageFilter.FIND_EDGES)
    sw, sh = edges.size
    data = list(edges.get_flattened_data() if hasattr(edges, "get_flattened_data")
                else edges.getdata())                # row-major luminance values
    if w / h > target:                       # wider than the phone: choose x
        cw = round(h * target)
        win = max(1, round(sw * cw / w))
        cols = [sum(data[y * sw + x] for y in range(sh)) for x in range(sw)]
        sums = [sum(cols[i:i + win]) for i in range(sw - win + 1)]
        best = max(range(len(sums)), key=lambda i: sums[i])
        # lean towards the centre: blend the detail pick with the middle
        x0 = round(((best / max(1, sw - win)) * 0.6 + 0.5 * 0.4) * (w - cw))
        box = (x0, 0, x0 + cw, h)
    else:                                    # taller: choose y
        ch = round(w / target)
        win = max(1, round(sh * ch / h))
        rows = [sum(data[y * sw:(y + 1) * sw]) for y in range(sh)]
        sums = [sum(rows[i:i + win]) for i in range(sh - win + 1)]
        best = max(range(len(sums)), key=lambda i: sums[i])
        y0 = round(((best / max(1, sh - win)) * 0.6 + 0.5 * 0.4) * (h - ch))
        box = (0, y0, w, y0 + ch)
    out = im.crop(box).resize((width, height), Image.Resampling.LANCZOS)
    dst.parent.mkdir(parents=True, exist_ok=True)
    out.save(dst, "JPEG", quality=92, optimize=True)


def _render(src: Path, dst: Path, width: int, height: int) -> None:
    try:
        import PIL  # noqa: F401
        render_wallpaper(src, dst, width, height)
    except ImportError:
        if not shutil.which("uv"):
            raise PhoneError("wallpaper needs Pillow (python-pillow) or uv")
        subprocess.run(["uv", "run", "-q", "--with", "pillow", "python3", __file__, "--render",
                        str(src), str(dst), str(width), str(height)], check=True, timeout=120)


def step_wallpaper(phone: Phone, spec: dict, applied: dict, staging: Path) -> str:
    src = Path(spec.get("wallpaper") or "")
    if not src.is_file():
        return "wallpaper: palette has none"
    st = src.stat()
    key = f"{src}:{st.st_size}:{int(st.st_mtime)}:{spec['width']}x{spec['height']}"
    if applied.get("wallpaper") == key:
        return "wallpaper (unchanged)"
    name = f"{spec['palette']}.jpg"
    local = staging / "wallpaper" / name
    _render(src, local, int(spec["width"]), int(spec["height"]))
    remote = f"/sdcard/Pictures/ds/{name}"
    phone.shell("mkdir -p /sdcard/Pictures/ds")
    phone.push(local, remote)
    # make the media store index it, then find its content:// id
    phone.shell(f"am broadcast -a android.intent.action.MEDIA_SCANNER_SCAN_FILE -d 'file://{remote}'")
    media_id = None
    for _ in range(10):
        out = phone.shell("content query --uri content://media/external/images/media --projection _id "
                          f"--where \"_display_name='{name}' AND relative_path LIKE 'Pictures/ds%'\"")
        if "_id=" in out:
            media_id = out.split("_id=")[-1].split()[0].strip(",")
            break
        time.sleep(0.5)
    if not media_id:
        raise PhoneError("wallpaper pushed but the media store didn't index it")
    uri = f"content://media/external/images/media/{media_id}"
    phone.shell("input keyevent KEYCODE_WAKEUP")
    # The system's crop-and-set screen (realme: its wallpaper app asks lock /
    # home / both, then a preview with Apply). NEW_TASK|CLEAR_TASK replaces an
    # earlier prompt instead of stacking; READ grant lets it open the image.
    out = phone.shell(f"am start -a android.service.wallpaper.CROP_AND_SET_WALLPAPER "
                      f"-d {uri} -t image/jpeg -f 0x10008001")
    if "Error" in out:                      # no such screen: the generic "Set as" chooser
        phone.shell(f"am start -a android.intent.action.ATTACH_DATA -c android.intent.category.DEFAULT "
                    f"-d {uri} -t image/jpeg -f 0x10008001")
    applied["wallpaper"] = key
    return f"wallpaper {name} pushed; on the phone choose where (lock / home / both), then Apply"


# ── main ─────────────────────────────────────────────────────────────────────
def main(argv: list[str]) -> int:
    if argv and argv[0] == "--render":
        render_wallpaper(Path(argv[1]), Path(argv[2]), int(argv[3]), int(argv[4]))
        return 0
    staging = Path(os.path.expanduser(argv[0]))
    force = "--force" in argv
    spec = json.loads((staging / "settings.json").read_text())

    STATE.mkdir(parents=True, exist_ok=True)
    with open(LOCK, "w") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)              # one run at a time; the last one wins
        if not shutil.which("adb"):
            log("android: adb not installed, skipped")
            return 0
        want = wanted_serial(spec["serial"])
        serial = find_phone(want)
        if not serial:
            log(f"android: phone not connected ({want or 'none configured, no single USB phone'}), skipped")
            return 0
        phone = Phone(serial)
        applied = {} if force else (json.loads(HASHES.read_text()) if HASHES.exists() else {})
        results = []
        for name, fn in (("night", lambda: step_night(phone, spec, applied)),
                         ("accent", lambda: step_accent(phone, spec, applied)),
                         ("termux", lambda: step_termux(phone, spec, applied, staging)),
                         ("wallpaper", lambda: step_wallpaper(phone, spec, applied, staging))):
            try:
                results.append(fn())
            except (PhoneError, OSError, subprocess.SubprocessError) as e:
                results.append(f"{name} failed: {e}")
        HASHES.write_text(json.dumps(applied, indent=1))
        log(f"android ({spec['palette']}, {spec['mode']}, via {serial}): " + "; ".join(results))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
