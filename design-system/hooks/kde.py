#!/usr/bin/env python3
"""Apply the generated KDE colour scheme to ~/.config/kdeglobals.

KDE apps (Dolphin, …) read their colours from kdeglobals. KDE tools rewrite
that file (dropping comments), so it can't hold ds:begin/ds:end markers.
Instead, every group of the scheme ([Colors:*], [WM], [ColorEffects:*]) is
copied in and [General] ColorScheme is set; all other settings are kept.

KDE apps outside Plasma also apply their own "Window Color Scheme" over the
Qt palette, so the scheme is selected in each app's rc file too (APPS).
Usage: kde.py <scheme.colors>
"""
import configparser
import shutil
import sys
from pathlib import Path


APPS = {"dolphin": "dolphinrc"}      # KDE app -> its config file in ~/.config


def ini() -> configparser.ConfigParser:
    # KDE files: case-sensitive keys, '=' only, no interpolation, repeated keys ok
    p = configparser.ConfigParser(interpolation=None, delimiters=("=",), strict=False,
                                  comment_prefixes=("#",), empty_lines_in_values=False)
    p.optionxform = str
    return p


def set_key(path: Path, section: str, key: str, value: str) -> None:
    cfg = ini()
    cfg.read(path)
    if not cfg.has_section(section):
        cfg.add_section(section)
    if cfg.get(section, key, fallback=None) == value:
        return
    cfg.set(section, key, value)
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w") as f:
        cfg.write(f, space_around_delimiters=False)


def main(scheme_path: str) -> int:
    scheme_file = Path(scheme_path)
    if not scheme_file.exists():
        return 0
    target = Path.home() / ".config" / "kdeglobals"
    scheme, globals_ = ini(), ini()
    scheme.read(scheme_file)
    globals_.read(target)

    for section in scheme.sections():
        if section == "General":
            continue
        if globals_.has_section(section):
            globals_.remove_section(section)       # replace the group wholesale
        globals_.add_section(section)
        for key, value in scheme.items(section):
            globals_.set(section, key, value)

    if not globals_.has_section("General"):
        globals_.add_section("General")
    globals_.set("General", "ColorScheme", scheme.get("General", "ColorScheme"))
    globals_.remove_option("General", "ColorSchemeHash")   # stale for the new scheme

    target.parent.mkdir(parents=True, exist_ok=True)
    with target.open("w") as f:
        globals_.write(f, space_around_delimiters=False)

    name = scheme.get("General", "ColorScheme")
    for app, rc in APPS.items():
        if shutil.which(app):
            set_key(Path.home() / ".config" / rc, "UiSettings", "ColorScheme", name)
    return 0


if __name__ == "__main__":
    sys.exit(main(*sys.argv[1:2]))
