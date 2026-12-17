"""Android target: the accent filter, the overlay JSON, and the hook's
phone lookup and change detection (no phone needed)."""
import importlib.util
import tempfile
import unittest
from pathlib import Path
from unittest import mock

from dskit.paths import ROOT
from dskit.template import render

spec = importlib.util.spec_from_file_location("android_hook", ROOT / "hooks" / "android.py")
hook = importlib.util.module_from_spec(spec)
spec.loader.exec_module(hook)


class Filter(unittest.TestCase):
    def test_androidhex(self):
        self.assertEqual(render("{{ c | androidhex }}", {"c": "#54acaf"}, "t"), "54ACAF")


class Overlay(unittest.TestCase):
    def test_sets_accent_and_style_keeps_others(self):
        out = hook.overlay_json({"android.theme.customization.font": "x"}, "54ACAF", "VIBRANT")
        self.assertEqual(out["android.theme.customization.system_palette"], "54ACAF")
        self.assertEqual(out["android.theme.customization.accent_color"], "54ACAF")
        self.assertEqual(out["android.theme.customization.color_source"], "preset")
        self.assertEqual(out["android.theme.customization.theme_style"], "VIBRANT")
        self.assertEqual(out["android.theme.customization.font"], "x")

    def test_unchanged_when_already_applied(self):
        once = hook.overlay_json({}, "54ACAF", "TONAL_SPOT")
        self.assertEqual(hook.overlay_json(once, "54ACAF", "TONAL_SPOT"), once)


class FindPhone(unittest.TestCase):
    USB = "TESTSERIAL0001"
    WIFI = "adb-TESTSERIAL0001-abc._adb-tls-connect._tcp"

    def devices(self, *lines):
        return mock.patch.object(hook, "_adb", return_value="List of devices attached\n" + "\n".join(lines))

    def test_prefers_usb(self):
        with self.devices(f"{self.WIFI}\tdevice", f"{self.USB}\tdevice"):
            self.assertEqual(hook.find_phone(self.USB), self.USB)

    def test_falls_back_to_wireless(self):
        with self.devices(f"{self.USB}\tunauthorized", f"{self.WIFI}\tdevice"):
            self.assertEqual(hook.find_phone(self.USB), self.WIFI)

    def test_unconfigured_takes_the_one_usb_phone(self):
        with self.devices(f"{self.WIFI}\tdevice", f"{self.USB}\tdevice"):
            self.assertEqual(hook.find_phone(""), self.USB)
        with self.devices(f"{self.USB}\tdevice", "OTHER123\tdevice"):
            self.assertIsNone(hook.find_phone(""))          # two phones: don't guess

    def test_absent(self):
        with self.devices():
            self.assertIsNone(hook.find_phone(self.USB))
        with mock.patch.object(hook, "_adb", side_effect=hook.PhoneError("no adb server")):
            self.assertIsNone(hook.find_phone(self.USB))


class BundleHash(unittest.TestCase):
    def test_ignores_stamp_and_tracks_content(self):
        with tempfile.TemporaryDirectory() as d:
            root = Path(d)
            (root / ".termux").mkdir()
            (root / ".termux" / "colors.properties").write_text("background=#000000\n")
            a = hook.bundle_hash(root)
            (root / "stamp").write_text(a)
            self.assertEqual(hook.bundle_hash(root), a)
            (root / ".termux" / "colors.properties").write_text("background=#111111\n")
            self.assertNotEqual(hook.bundle_hash(root), a)


if __name__ == "__main__":
    unittest.main()
