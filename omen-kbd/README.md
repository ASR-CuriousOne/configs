# omen-kbd: HP OMEN four-zone keyboard backlight on Linux

Sets the RGB backlight colours from Linux, which otherwise needs OMEN Gaming
Hub on Windows. The design system (`ds`) themes the keyboard together with
everything else, so switching wallpaper recolours the keys too.

Tested on an OMEN 16-xd0xxx (board 8BCD, kernel 7.3). Other OMEN and Victus
models with a four-zone keyboard most likely work: the driver checks for the
firmware feature and refuses to load if it's missing.

## Install

```sh
sudo omen-kbd/install.sh          # or: make driver
```

This builds the module with DKMS, so kernel updates rebuild it automatically.
It also loads the module at every boot and adds a udev rule that lets the
`wheel` group change colours without sudo. Undo all of it with
`sudo omen-kbd/install.sh --remove` (or `make driver-remove`).

The repo's `install.sh` links the `omen-kbd` command into `~/.local/bin`.

## Use

```sh
omen-kbd                       # same as: omen-kbd get
omen-kbd set ff2f0c            # one colour on every zone
omen-kbd set ff2f0c 35dbc8 ff2f0c e8dac9   # left middle right wasd
omen-kbd colors                # the colour ranges in led-colors.toml
omen-kbd preview [seconds]     # sweep every range on the keys, then restore
omen-kbd theme ACCENT ACCENT2 real|invented [--fade 1.2]   # what `ds` runs: fades with the wallpaper
ds                             # re-apply the current theme to the keyboard
```

## How theme colours become key colours

Screen colours don't look the same on these LEDs. Green is strong, so warm
hues drift toward yellow (`FF2F0C`, a red-orange on screen, shows as a clean
orange). Even low PWM values look bright, so pastels wash out. Theme hex
values are therefore never sent as-is:

| Zone | Role | Where it comes from |
|---|---|---|
| left + right | warm | the wallpaper's real second colour, or (single-colour images) the accent's split complement, leaning purple |
| middle | cold | the theme accent |
| WASD | bright white | the cold colour washed almost to white, until it clearly differs from the other zones |

Each colour is placed **by hue** on a range of LED colours that were checked
by eye on the keys (`[cool]` and `[warm]` in `led-colors.toml`), and blended
from the two nearest checked colours. Any hue therefore gets an exact
in-between shade, and hues a range doesn't cover move to its nearer end.
Whether the second colour is "real" comes from the palette
(`accent2_from_image`, written by the palette generator).

### Tuning

Everything lives in `led-colors.toml`:

- **`[cool]` / `[warm]`**: `hue = "RRGGBB"` anchor points, in increasing hue.
  Positions above 360 wrap past red (e.g. `390` is 30°, orange). Add, move or
  delete anchors, then use `omen-kbd preview` to check them on the keys.
- **`[white]`**: `neutral` is what looks plain white on these LEDs (raw
  `FFFFFF` looks bluish); `cold` is the cool white WASD is tinted toward.
- **`[tuning]`**:
  - `soften`: how far the warm and cold colours are pulled toward white.
  - `wasd_white`: how white WASD is.
  - `min_separation`: how different WASD must look from the other zones.
  - `split`: the split-complement angle for images with no warm colour.

Run `ds` to apply your changes. The keyboard target re-applies on every build.

## Troubleshooting

| Message | Fix |
|---|---|
| `driver not loaded (omen_kbd module)` | `sudo modprobe omen_kbd`; if that fails, `journalctl -k \| grep omen_kbd` |
| `no permission for .../zones` | re-run `sudo omen-kbd/install.sh`; you must be in group `wheel` |
| `insmod: ... No such device` | the firmware has no four-zone keyboard, or rejected the read (the kernel log shows the code) |
| colours look wrong on the keys | tune the anchors in `led-colors.toml`; screen previews don't match the LEDs |

## How the driver works

The HP BIOS WMI method (GUID `5FB7F034-2C63-45E9-BE91-3D44E2C707E4`) is
the same one HP's `hp_wmi` driver and OMEN Gaming Hub call. Command `0x20009`
covers the four-zone keyboard:

| Type | Call | Data |
|---|---|---|
| 2 / 3 | get / set colour table | 128 bytes; zone RGB triplets start at byte 25 |
| 4 / 5 | get / set brightness | 1 byte |

To change a colour, the driver reads the table, patches one zone's triplet and
writes the whole table back. Every call declares at least 4 bytes of input:
this firmware rejects zero-length input with `AE_AML_OPERAND_VALUE`, even for
"get" calls. Because the module only calls the method, and never takes WMI
events, it runs alongside `hp_wmi`, so performance profiles and the Omen key
keep working.

sysfs (`/sys/devices/platform/omen-kbd/`):

| File | Access | Format |
|---|---|---|
| `zones` | read/write | `RRGGBB RRGGBB RRGGBB RRGGBB` (one value = all zones) |
| `zone0` … `zone3` | read/write | `RRGGBB` |
| `brightness` | read/write | the firmware's raw byte |
| `table` | read-only | hex dump of the colour table (debugging) |

## Development

```sh
cd omen-kbd/driver && make && make clean           # compile check
cd omen-kbd && python3 -m unittest discover -s tests -t .
```

`omenkbd/scheme.py` is pure (no sysfs), so the colour logic is tested without
the hardware. When you retune `led-colors.toml` on purpose, update the
expected colours in `tests/test_scheme.py`. After changing the driver, run
`sudo omen-kbd/install.sh` again to rebuild and reload it.
