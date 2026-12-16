"""omenkbd: theme colours -> HP OMEN four-zone keyboard.

  color    LED colour maths (hex, blending, perceived difference, hue)
  config   led-colors.toml: colour ranges, whites and tuning values
  scheme   theme colours -> the three zone colours (pure, testable)
  device   the omen_kbd driver's sysfs files
  cli      the `omen-kbd` command

Zones: 0 = left, 1 = middle, 2 = right, 3 = WASD.
"""


class KbdError(Exception):
    """User-facing error; `code` becomes the exit status."""

    def __init__(self, message: str, code: int = 1):
        super().__init__(message)
        self.code = code
