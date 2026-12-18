"""Power: what each mode asks for, and how it reaches sysfs."""
import tempfile
import unittest
from pathlib import Path

from dskit import modes, power
from dskit.tokens import load_tokens


class PowerTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.sys = Path(tmp.name)

    def put(self, path, text):
        p = self.sys / path
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(text + "\n")
        return p

    def supply(self, name, **attrs):
        for key, value in attrs.items():
            self.put(f"class/power_supply/{name}/{key}", value)

    def laptop(self, choices="low-power balanced performance"):
        self.put("class/platform-profile/platform-profile-0/name", "hp-wmi")
        self.put("class/platform-profile/platform-profile-0/choices", choices)
        cpu = "devices/system/cpu/cpufreq/policy0/energy_performance_"
        self.put(cpu + "available_preferences", "performance balance_performance balance_power power")
        return (self.put("class/platform-profile/platform-profile-0/profile", "balanced"),
                self.put(cpu + "preference", "balance_performance"))

    def test_charger(self):
        self.assertTrue(power.on_ac(self.sys))                  # no battery: a desktop
        self.supply("BAT1", type="Battery")
        self.supply("ACAD", type="Mains", online="0")
        self.assertFalse(power.on_ac(self.sys))
        self.supply("ucsi", type="USB", online="1")             # USB-C charger
        self.assertTrue(power.on_ac(self.sys))

    def test_wireless_mouse_battery_is_not_a_laptop(self):
        self.supply("hidpp_battery_0", type="Battery", scope="Device")
        self.assertTrue(power.on_ac(self.sys))

    def test_modes_differ_on_ac_and_battery(self):
        zen, sport = load_tokens("fuji", "zen"), load_tokens("fuji", "sport")
        self.assertEqual(power.wanted(zen, False), "low-power")
        self.assertEqual(power.wanted(zen, True), "balanced")
        self.assertEqual(power.wanted(sport, False), "balanced")
        self.assertEqual(power.wanted(sport, True), "performance")

    def test_every_mode_uses_known_profiles(self):
        for name in modes.names():
            for ac in (True, False):
                self.assertIn(power.wanted(load_tokens("fuji", name), ac), power.EPP)

    def test_profile_and_cpu_preference_are_written(self):
        profile, epp = self.laptop()
        report = power.PowerReport(True)
        power.set_profile("performance", report, self.sys)
        self.assertEqual((profile.read_text(), epp.read_text()), ("performance", "performance"))
        self.assertEqual((report.profile, report.notes), ("performance", []))

    def test_unsupported_profile_is_a_note(self):
        profile, _ = self.laptop(choices="balanced performance")
        report = power.PowerReport(False)
        power.set_profile("low-power", report, self.sys)
        self.assertEqual(profile.read_text().strip(), "balanced")
        self.assertIn("no 'low-power' profile", report.notes[0])


if __name__ == "__main__":
    unittest.main()
