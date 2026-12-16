"""Generate a design-system palette from a wallpaper image.

How it works (all colour maths in OKLCH, a perceptual space where equal steps
look equal):

1. Sample the image and find its *signature hues*: a chroma-weighted hue
   histogram picks the most vivid dominant hue (accent) and a second,
   clearly different one (accent2).
   Single-colour images get an analogous (neighbouring) second hue instead.
2. Find the *base tint*: the average hue of the dark pixels. The neutral ramp
   (backgrounds, surfaces, text) is tinted toward it so the UI sits in the
   wallpaper instead of on top of it.
3. Borrow *lightness and chroma* from the hand-tuned fuji palette. The images
   only decide hues, so every generated theme keeps fuji's contrast and
   readability.
4. *Harmonise* the fixed hue slots (red, green, blue...): slots close to an
   accent snap to it, the others lean slightly toward the nearest accent.
5. Map every colour back into the sRGB gamut and check contrast against the
   background. Lightness is raised until each colour meets its target.

Needs Pillow (python-pillow).
"""
from __future__ import annotations

import math
from pathlib import Path

# ── OKLab / OKLCH ────────────────────────────────────────────────────────────
def _to_lin(c: float) -> float:
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def _to_srgb(c: float) -> float:
    return 12.92 * c if c <= 0.0031308 else 1.055 * c ** (1 / 2.4) - 0.055


def rgb_to_oklch(r8: int, g8: int, b8: int) -> tuple[float, float, float]:
    r, g, b = (_to_lin(x / 255) for x in (r8, g8, b8))
    l = (0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b) ** (1 / 3)
    m = (0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b) ** (1 / 3)
    s = (0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b) ** (1 / 3)
    L = 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s
    A = 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s
    B = 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s
    return L, math.hypot(A, B), math.degrees(math.atan2(B, A)) % 360


def _oklch_to_lin(L: float, C: float, h: float) -> tuple[float, float, float]:
    a, b = C * math.cos(math.radians(h)), C * math.sin(math.radians(h))
    l = (L + 0.3963377774 * a + 0.2158037573 * b) ** 3
    m = (L - 0.1055613458 * a - 0.0638541728 * b) ** 3
    s = (L - 0.0894841775 * a - 1.2914855480 * b) ** 3
    return (4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
            -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
            -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s)


def oklch_to_hex(L: float, C: float, h: float) -> str:
    """OKLCH -> #rrggbb, reducing chroma (keeping hue/lightness) to fit sRGB."""
    L = min(max(L, 0.0), 1.0)
    lo, hi = 0.0, C
    rgb = _oklch_to_lin(L, C, h)
    if not all(-1e-4 <= x <= 1 + 1e-4 for x in rgb):
        for _ in range(24):
            mid = (lo + hi) / 2
            if all(-1e-4 <= x <= 1 + 1e-4 for x in _oklch_to_lin(L, mid, h)):
                lo = mid
            else:
                hi = mid
        rgb = _oklch_to_lin(L, lo, h)
    return "#" + "".join(f"{round(min(max(_to_srgb(max(x, 0)), 0), 1) * 255):02x}" for x in rgb)


def hex_to_oklch(h: str) -> tuple[float, float, float]:
    return rgb_to_oklch(int(h[1:3], 16), int(h[3:5], 16), int(h[5:7], 16))


def hue_dist(a: float, b: float) -> float:
    d = abs(a - b) % 360
    return min(d, 360 - d)


def circular_mean(hues_weights) -> float:
    x = sum(w * math.cos(math.radians(h)) for h, w in hues_weights)
    y = sum(w * math.sin(math.radians(h)) for h, w in hues_weights)
    return math.degrees(math.atan2(y, x)) % 360


# ── reference: lightness/chroma of the hand-tuned fuji palette ───────────────
NEUTRALS = ["base", "mantle", "surface0", "surface1", "surface2", "overlay0",
            "overlay1", "comment", "subtext", "text", "bright"]
FUJI_NEUTRALS = ["#05080e", "#0a1119", "#0f1a24", "#13222e", "#1a2a36", "#2b3d4a",
                 "#4f6470", "#62798a", "#8fa3a8", "#c4cfcf", "#e3dccf"]
# hue slot -> (reference colour from fuji, canonical OKLCH hue of the slot)
SLOTS = {
    "red":          ("#d9573f", 33),
    "red_light":    ("#ef7a5c", 36),
    "orange":       ("#e8944f", 60),
    "yellow":       ("#f3b979", 75),
    "green":        ("#7cc9c4", 150),
    "cyan":         ("#5fc4cf", 205),
    "cyan_light":   ("#92e0e6", 205),
    "blue":         ("#3d8fbf", 245),
    "blue_light":   ("#6db8e0", 240),
    "purple":       ("#b77b8f", 330),
    "purple_light": ("#d39bb0", 340),
}
HUE_NAMES = [(20, "red"), (50, "orange"), (80, "amber"), (110, "yellow"), (150, "green"),
             (185, "teal"), (215, "cyan"), (255, "blue"), (290, "indigo"), (320, "violet"),
             (350, "magenta"), (361, "red")]


def hue_name(h: float) -> str:
    return next(name for limit, name in HUE_NAMES if h < limit)


# ── analysis ─────────────────────────────────────────────────────────────────
def analyse(image_path: Path) -> dict:
    from PIL import Image  # imported here so `ds` itself has no hard dependency

    im = Image.open(image_path).convert("RGB")
    im.thumbnail((160, 160))
    px = [rgb_to_oklch(*p) for p in (im.get_flattened_data() if hasattr(im, "get_flattened_data")
                                    else im.getdata())]

    # base tint: hue of the darker pixels, and how strongly tinted they are
    dark = [(h, c) for L, c, h in px if L < 0.5 and c > 0.01]
    tint_h = circular_mean(dark) if dark else 250.0
    tint_c = (sum(c for _, c in dark) / len(dark)) if dark else 0.0

    # signature hues: chroma²-weighted histogram (vivid colours win), smoothed
    bins = [0.0] * 36
    for L, c, h in px:
        if c > 0.04 and 0.2 < L < 0.95:
            bins[int(h // 10) % 36] += c * c
    smooth = [bins[i - 1] * 0.5 + bins[i] + bins[(i + 1) % 36] * 0.5 for i in range(36)]

    def refine(center: float):
        near = [(h, c * c) for L, c, h in px if c > 0.04 and 0.2 < L < 0.95 and hue_dist(h, center) < 20]
        if not near:
            return center, 0.1
        # vivid end of this hue (80th percentile chroma), not the muddy average
        chromas = sorted(math.sqrt(w) for _, w in near)
        return circular_mean(near), chromas[int(len(chromas) * 0.8)]

    # Single-colour images get an *analogous* second accent (a neighbour hue),
    # which keeps the UI as cohesive as the image; a complement would clash.
    ANALOGOUS = -55
    total = sum(smooth)
    if total < 1e-6:  # (near-)monochrome image: derive accents from the tint
        h1, c1 = tint_h, 0.10
        h2, c2 = (tint_h + ANALOGOUS) % 360, 0.10
        real2 = False
    else:
        i1 = max(range(36), key=smooth.__getitem__)
        h1, c1 = refine(i1 * 10 + 5)
        far = [i for i in range(36) if hue_dist(i * 10 + 5, h1) >= 60]
        i2 = max(far, key=smooth.__getitem__)
        # >= 1% of the main hue: small but vivid subjects (a rocket, a lamp) count
        if smooth[i2] >= 0.01 * smooth[i1]:
            h2, c2 = refine(i2 * 10 + 5)
            real2 = True
        else:  # only one real colour in the image
            h2, c2 = (h1 + ANALOGOUS) % 360, c1
            real2 = False
    return {"tint_h": tint_h, "tint_c": tint_c, "h1": h1, "c1": c1, "h2": h2, "c2": c2,
            "real2": real2}


# ── palette construction ─────────────────────────────────────────────────────
def _contrast(a: str, b: str) -> float:
    def lum(h):
        def ch(c):
            c /= 255
            return c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4
        r, g, b_ = int(h[1:3], 16), int(h[3:5], 16), int(h[5:7], 16)
        return 0.2126 * ch(r) + 0.7152 * ch(g) + 0.0722 * ch(b_)
    la, lb = sorted((lum(a), lum(b)), reverse=True)
    return (la + 0.05) / (lb + 0.05)


def _readable(L: float, C: float, h: float, bg: str, need: float) -> str:
    """Raise lightness until the colour reaches `need` contrast on `bg`."""
    col = oklch_to_hex(L, C, h)
    while _contrast(col, bg) < need and L < 0.97:
        L += 0.01
        col = oklch_to_hex(L, C, h)
    return col


def build_palette(a: dict) -> dict[str, str]:
    pal: dict[str, str] = {}

    # neutrals: fuji's lightness ramp, tinted toward the wallpaper's dark hue.
    # Tint strength follows the image (clamped so greys stay grey-ish).
    strength = min(max(a["tint_c"] / 0.04, 0.15), 1.4)  # grey images -> near-grey UI
    for name, ref in zip(NEUTRALS, FUJI_NEUTRALS):
        L, C, _ = hex_to_oklch(ref)
        pal[name] = oklch_to_hex(L, min(C * strength, 0.04), a["tint_h"])
    bg = pal["base"]

    # accents: image hue, fuji lightness, image-driven but bounded chroma
    c1 = min(max(a["c1"], 0.09), 0.15)
    c2 = min(max(a["c2"], 0.09), 0.15)
    pal["accent"] = _readable(0.70, c1, a["h1"], bg, 4.5)
    pal["accent_light"] = _readable(0.84, c1 * 0.55, a["h1"], bg, 4.5)
    pal["accent_deep"] = oklch_to_hex(0.37, c1 * 0.6, a["h1"])
    pal["accent2"] = _readable(0.74, c2, a["h2"], bg, 4.5)
    pal["accent2_light"] = _readable(0.84, c2 * 0.7, a["h2"], bg, 4.5)

    # hue slots: snap to a nearby accent, otherwise lean 20% toward the nearest
    accents = [a["h1"], a["h2"]]
    for name, (ref, canon) in SLOTS.items():
        L, C, _ = hex_to_oklch(ref)
        near = min(accents, key=lambda h: hue_dist(h, canon))
        d = hue_dist(near, canon)
        if d < 25:
            h = near
        else:
            step = ((near - canon + 540) % 360) - 180  # signed shortest turn
            h = (canon + step * 0.2 * min(1, 40 / d)) % 360
        pal[name] = _readable(L, C, h, bg, 3.0 if name in ("red", "blue", "purple") else 4.5)
    return pal


def ansi_for(pal: dict[str, str]) -> dict[str, str]:
    L, C, h = hex_to_oklch(pal["green"])
    green_light = oklch_to_hex(L + 0.07, C * 0.85, h)
    L, C, h = hex_to_oklch(pal["subtext"])
    white = oklch_to_hex((L + hex_to_oklch(pal["text"])[0]) / 2, C, h)
    return {
        "color0": "surface0", "color1": "red", "color2": "green", "color3": "yellow",
        "color4": "blue", "color5": "purple", "color6": "cyan", "color7": white,
        "color8": "overlay0", "color9": "red_light", "color10": green_light,
        "color11": "accent2_light" if hue_dist(hex_to_oklch(pal["accent2"])[2], 80) < 40 else "yellow",
        "color12": "blue_light", "color13": "purple_light", "color14": "cyan_light",
        "color15": "bright",
    }


def generate(image_path: Path, name: str, wallpaper_ref: str) -> str:
    """Analyse an image and return the text of a palette .toml file."""
    a = analyse(image_path)
    pal = build_palette(a)
    ansi = ansi_for(pal)
    desc = (f"Generated from {image_path.name}: {hue_name(a['h1'])} + {hue_name(a['h2'])} "
            f"accents on {hue_name(a['tint_h'])}-tinted dark")
    w = max(len(k) for k in pal)
    lines = [
        "# ─────────────────────────────────────────────────────────────────────────────",
        f"#  Palette generated by `ds sync` from {image_path.name}.",
        "#  Safe to hand-edit: delete `generated = true` so `ds sync --force` won't",
        "#  overwrite your changes.",
        "# ─────────────────────────────────────────────────────────────────────────────",
        "",
        "[meta]",
        f'name        = "{name}"',
        f'description = "{desc}"',
        'variant     = "dark"',
        f'wallpaper   = "{wallpaper_ref}"',
        "generated   = true",
        "# accent2 is a real colour in the image (false = invented analogous hue);",
        "# the keyboard builds its split-complementary scheme from this",
        f"accent2_from_image = {'true' if a['real2'] else 'false'}",
        "",
        "[palette]",
        "# neutrals (darkest -> lightest), tinted toward the wallpaper",
        *[f'{k:<{w}} = "{pal[k]}"' for k in NEUTRALS],
        "",
        "# signature colours of the wallpaper",
        *[f'{k:<{w}} = "{pal[k]}"' for k in ("accent", "accent_light", "accent_deep", "accent2", "accent2_light")],
        "",
        "# hue slots (syntax, status, ANSI), harmonised with the accents",
        *[f'{k:<{w}} = "{pal[k]}"' for k in SLOTS],
        "",
        "[ansi]",
        *[f'{k:<7} = "{v}"' for k, v in ansi.items()],
        "",
    ]
    return "\n".join(lines)


def thumbnail(image_path: Path, out: Path, size=(480, 300)) -> None:
    """Cached, cropped preview used by `ds pick`."""
    from PIL import Image, ImageOps
    out.parent.mkdir(parents=True, exist_ok=True)
    ImageOps.fit(Image.open(image_path).convert("RGB"), size).save(out, "PNG")
