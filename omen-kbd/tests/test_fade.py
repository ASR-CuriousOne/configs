"""Keyboard fade: easing, steps, and no-op when nothing changes."""
import unittest
from unittest import mock

from omenkbd import fade


class Fade(unittest.TestCase):
    def test_ease_out_endpoints_and_shape(self):
        self.assertEqual(fade.ease_out(0), 0)
        self.assertEqual(fade.ease_out(1), 1)
        self.assertGreater(fade.ease_out(0.25), 0.5)        # most of the change early

    def test_fade_ends_on_target(self):
        writes = []
        with mock.patch.object(fade.device, "read_zones", return_value=["000000"] * 4), \
             mock.patch.object(fade.device, "write_zones", side_effect=writes.append), \
             mock.patch.object(fade, "PIDFILE", fade.Path("/tmp/omen-kbd-test.pid")), \
             mock.patch.object(fade.time, "sleep"):
            fade.fade(["FFFFFF"] * 4, 0.1)
        self.assertGreater(len(writes), 2)
        self.assertEqual(writes[-1], ["FFFFFF"] * 4)

    def test_same_colours_write_nothing(self):
        with mock.patch.object(fade.device, "read_zones", return_value=["ABCDEF"] * 4), \
             mock.patch.object(fade.device, "write_zones") as w, \
             mock.patch.object(fade, "PIDFILE", fade.Path("/tmp/omen-kbd-test.pid")):
            fade.fade(["abcdef"] * 4, 1.0)
        w.assert_not_called()


if __name__ == "__main__":
    unittest.main()
