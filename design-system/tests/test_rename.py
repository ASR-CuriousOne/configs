"""ds rename: palette file, [meta] name, wallpaper file and active palette move together."""
import shutil
import tempfile
import unittest
from pathlib import Path
from unittest import mock

from dskit import DSError, palettes, paths, wallpapers

PALETTE = '''[meta]
name        = "old-name"
description = "Generated from Old_Name.jpg"
wallpaper   = "wallpapers/Old_Name.jpg"
generated   = true

[palette]
base = "#000000"
'''


class RenameTest(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, self.tmp)
        (self.tmp / "palettes").mkdir()
        (self.tmp / "wallpapers").mkdir()
        (self.tmp / "palettes" / "old-name.toml").write_text(PALETTE)
        (self.tmp / "wallpapers" / "Old_Name.jpg").write_bytes(b"jpg")
        (self.tmp / "tokens.toml").write_text('palette = "old-name"\n')
        (self.tmp / "state").write_text("old-name\n")
        values = {"ROOT": self.tmp, "PALETTES": self.tmp / "palettes",
                  "WALLPAPERS": self.tmp / "wallpapers", "TOKENS_FILE": self.tmp / "tokens.toml",
                  "STATE": self.tmp / "state"}
        for module in (paths, palettes, wallpapers):
            for key, value in values.items():
                if hasattr(module, key):
                    patcher = mock.patch.object(module, key, value)
                    patcher.start()
                    self.addCleanup(patcher.stop)

    def test_rename_moves_everything(self):
        r = wallpapers.rename("old-name", "new-name")
        self.assertEqual(r.image, ("Old_Name.jpg", "new-name.jpg"))
        self.assertTrue(r.was_current)
        text = (self.tmp / "palettes" / "new-name.toml").read_text()
        self.assertIn('name        = "new-name"', text)
        self.assertIn('wallpaper   = "wallpapers/new-name.jpg"', text)
        self.assertIn("Generated from new-name.jpg", text)
        self.assertFalse((self.tmp / "palettes" / "old-name.toml").exists())
        self.assertTrue((self.tmp / "wallpapers" / "new-name.jpg").exists())
        self.assertEqual(palettes.current(), "new-name")
        self.assertIn('palette = "new-name"', (self.tmp / "tokens.toml").read_text())

    def test_rejects_bad_or_taken_names(self):
        with self.assertRaises(DSError):
            wallpapers.rename("old-name", "Bad Name")
        (self.tmp / "palettes" / "taken.toml").write_text(PALETTE.replace("old-name", "taken"))
        with self.assertRaises(DSError):
            wallpapers.rename("old-name", "taken")
        self.assertTrue((self.tmp / "palettes" / "old-name.toml").exists())   # untouched


if __name__ == "__main__":
    unittest.main()
