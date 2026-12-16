#!/usr/bin/env python3
"""Copy a generated Zen Browser file into the Zen profile in use.

Zen profile folders have random names (e.g. ab12cd34.Default (release)), so
targets generate into ~/.local/share/ds/zen/ and this hook copies each file to
its place in the profile: userChrome.css/userContent.css -> chrome/,
user.js -> the profile root. A file there that ds didn't write is left alone.
Without Zen installed, it does nothing.
Usage: zen.py <generated file>
"""
import configparser
import shutil
import sys
from pathlib import Path

ROOTS = [Path.home() / ".zen", Path.home() / ".config" / "zen"]   # old / new Zen
PLACE = {"userChrome.css": "chrome", "userContent.css": "chrome", "user.js": "."}
MARKER = "ds:generated"


def profiles(root: Path) -> list[Path]:
    """The profile each Zen install starts with, else the default profile."""
    ini = configparser.ConfigParser(interpolation=None)
    ini.optionxform = str
    if not ini.read(root / "profiles.ini"):
        return []

    def path(value: str, relative: bool = True) -> Path:
        return root / value if relative else Path(value)

    found = [path(ini[s]["Default"]) for s in ini.sections()
             if s.startswith("Install") and "Default" in ini[s]]
    if not found:
        found = [path(ini[s]["Path"], ini[s].get("IsRelative", "1") == "1")
                 for s in ini.sections()
                 if s.startswith("Profile") and ini[s].get("Default") == "1"]
    return [p for p in dict.fromkeys(found) if p.is_dir()]


def main(source: str) -> int:
    src = Path(source)
    if src.name not in PLACE or not src.exists():
        print(f"zen: nothing to do for {source}", file=sys.stderr)
        return 0
    for root in ROOTS:
        for profile in profiles(root):
            dest = profile / PLACE[src.name] / src.name
            if dest.exists() and MARKER not in dest.read_text(errors="replace"):
                print(f"zen: {dest} wasn't written by ds; left as is", file=sys.stderr)
                continue
            dest.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(src, dest)
    return 0


if __name__ == "__main__":
    sys.exit(main(*sys.argv[1:2]))
