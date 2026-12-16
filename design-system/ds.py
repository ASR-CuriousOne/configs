#!/usr/bin/env python3
"""ds: desktop design system. Entry point; the code lives in dskit/.

  ds                 build every target and live-reload apps
  ds --help          all commands (build, check, show, list, use, next, prev,
                     pick, sync, extract)
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.realpath(__file__)))

from dskit.cli import main  # noqa: E402

if __name__ == "__main__":
    sys.exit(main())
