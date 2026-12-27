"""Checks for the number pad used on touch watches without UP/DOWN keys."""

from math import hypot
from pathlib import Path
import re
import unittest

ROOT = Path(__file__).resolve().parents[1]
TOUCH = (ROOT / "source" / "ScoutTouch.mc").read_text(encoding="utf-8")
APP = (ROOT / "source" / "ScoutApp.mc").read_text(encoding="utf-8")
SCREENS = (ROOT / "source" / "ScoutScreens.mc").read_text(encoding="utf-8")


def constant(name):
    return float(re.search(rf"static const {name} = ([\d.]+);", TOUCH).group(1))


class TouchCodeEntryTests(unittest.TestCase):
    def test_every_key_is_inside_a_round_screen_and_apart_from_the_others(self):
        top, step_x, step_y, radius = constant("TOP"), constant("STEP_X"), constant("STEP_Y"), 0.066
        self.assertIn("dc.fillCircle(x, y, h * 0.066);", TOUCH)
        for row in range(4):
            for column in range(3):
                x, y = (column - 1) * step_x, top + row * step_y - 0.5
                self.assertLess(hypot(x, y) + radius, 0.5, (row, column))
        self.assertGreater(min(step_x, step_y), 2 * radius)

    def test_pad_has_ten_digits_delete_and_save(self):
        self.assertIn('static const KEYS = "123456789<0>";', TOUCH)
        self.assertIn('if (key.equals(">")) { return complete(); }', TOUCH)
        self.assertIn("function complete() { return typed.length() == 4; }", TOUCH)

    def test_both_ways_into_the_code_screen_choose_the_right_one(self):
        self.assertIn("ScoutTouch.openCode(null);", APP)
        self.assertIn("ScoutTouch.openCode(item);", SCREENS)
        self.assertNotIn("new ScoutCodeView()", APP + SCREENS)
        self.assertIn("settings.isTouchScreen && (settings.inputButtons & upDown) != upDown", TOUCH)

    def test_the_code_is_never_logged(self):
        self.assertNotIn("ScoutLog", TOUCH)
        self.assertNotIn("println", TOUCH)


if __name__ == "__main__":
    unittest.main()
