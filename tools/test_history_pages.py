"""Checks for the history and sensor pages."""

from pathlib import Path
import re
import unittest

ROOT = Path(__file__).resolve().parents[1]


def source(name):
    return (ROOT / "source" / f"{name}.mc").read_text(encoding="utf-8")


APP, GRAPH, HISTORY, SESSION = (source(n) for n in ("ScoutApp", "ScoutGraph", "ScoutHistory", "ScoutSession"))


class HistoryPagesTests(unittest.TestCase):
    def test_storage_covers_the_longest_view(self):
        blocks = int(re.search(r"BLOCKS = (\d+);", HISTORY).group(1))
        per_block = int(re.search(r"PER_BLOCK = (\d+);", HISTORY).group(1))
        spans = [int(x) for x in re.search(r"SPANS = \[([\d, ]+)\]", GRAPH).group(1).split(",")]
        # The oldest block may be half overwritten: one more than needed.
        self.assertGreaterEqual((blocks - 1) * per_block, max(spans) * 12)

    def test_points_on_the_screen_stay_few(self):
        spans = [int(x) for x in re.search(r"SPANS = \[([\d, ]+)\]", GRAPH).group(1).split(",")]
        merge = [int(x) for x in re.search(r"MERGE = \[([\d, ]+)\]", GRAPH).group(1).split(",")]
        self.assertEqual(len(spans), len(merge))
        for hours, size in zip(spans, merge):
            self.assertEqual(0, hours * 12 % size)
            self.assertLessEqual(hours * 12 // size, 144)

    def test_the_background_service_can_store_both(self):
        for text, name in ((HISTORY, "ScoutHistory"), (SESSION, "ScoutSession")):
            self.assertIn(f"(:background, :withHistory)\nclass {name} {{", text)

    def test_a_new_code_forgets_the_old_sensor_dates(self):
        self.assertRegex(APP, r"sessionTerminal = false;\s+ScoutSession\.clear\(\);")

    def test_glucose_is_never_logged(self):
        for text in (GRAPH, HISTORY, SESSION):
            self.assertNotIn("ScoutLog", text)
            self.assertNotIn("println", text)


    def test_home_hides_an_old_number_before_drawing_anything_else(self):
        home = source("ScoutHome").split("static function draw(view")[1].split("static function pickFont")[0]
        self.assertLess(home.index("!ScoutView.hasCurrentGlucose()"), home.index("ScoutView.glucoseValue"))
        self.assertNotIn("ScoutLog", source("ScoutHome"))

    def test_small_watches_leave_the_pages_out(self):
        # With 128 KB for the app, the history and sensor pages ran out of memory at start in the simulator.
        jungle = (ROOT / "monkey.jungle").read_text(encoding="utf-8")
        self.assertIn("base.excludeAnnotations = noHistory\n", jungle)
        for model in ("instincte40mm", "instincte45mm", "instinct3solar45mm"):
            self.assertIn(f"{model}.excludeAnnotations = withHistory\n", jungle)

    def test_the_empty_classes_answer_every_call(self):
        empty = source("ScoutHistoryNone")
        others = "".join(source(n) for n in ("ScoutApp", "ScoutReading", "ScoutBackground", "ScoutScreens"))
        for name in ("ScoutHistory", "ScoutSession", "ScoutGraph", "ScoutSensorPage", "ScoutHome"):
            body = empty.split(f"class {name} {{")[1].split("\n}")[0]
            for member in set(re.findall(rf"\b{name}\.(\w+)", others)):
                self.assertRegex(body, rf"\b{member}\b", f"{name}.{member}")


if __name__ == "__main__":
    unittest.main()
