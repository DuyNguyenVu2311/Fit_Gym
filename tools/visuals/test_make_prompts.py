"""Tests for make_prompts.py. Run: python -m unittest discover -s tools/visuals -p "test_*.py"."""

from __future__ import annotations

import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import make_prompts  # noqa: E402


class MakePromptsTest(unittest.TestCase):
    def test_row_sheet_locks_side_camera_and_panel_order(self) -> None:
        p = make_prompts.sheet_prompt("row")
        self.assertIn("2 equal panels", p)
        self.assertIn("RIGHT hand", p)
        self.assertIn("three-quarter rear view from the right side", p)
        self.assertLess(p.index("Panel 1 (stretch)"), p.index("Panel 2 (contract)"))
        self.assertIn("latissimus dorsi", p)  # primary muscles resolved to Latin names
        self.assertIn("#141518", p)

    def test_three_phase_lift_gets_a_2x2_grid(self) -> None:
        p = make_prompts.sheet_prompt("squat")
        self.assertIn("2x2 grid", p)
        self.assertIn("Panel 3 (contract), bottom-left", p)
        self.assertIn("bottom-right", p)

    def test_no_other_exercise_names_leak_into_prompt(self) -> None:
        p = make_prompts.sheet_prompt("lyingLegCurl").lower()
        for other in ("squat", "deadlift", "bench press"):
            self.assertNotIn(other, p)

    def test_deltoid_and_trapezius_name_the_working_head(self) -> None:
        self.assertIn("anterior deltoid", make_prompts.sheet_prompt("benchPress"))
        self.assertIn("posterior deltoid", make_prompts.sheet_prompt("facePull"))
        self.assertIn("lateral deltoid", make_prompts.sheet_prompt("lateralRaise"))
        self.assertIn("middle and lower trapezius", make_prompts.sheet_prompt("row"))
        self.assertIn("parts not named stay grey", make_prompts.sheet_prompt("benchPress"))

    def test_one_sided_lift_greys_the_resting_side(self) -> None:
        self.assertIn("the matching muscles on the left side stay grey", make_prompts.sheet_prompt("row"))
        self.assertNotIn("stay grey on", make_prompts.sheet_prompt("squat"))

    def test_secondary_line_omitted_when_empty(self) -> None:
        self.assertNotIn("Secondary", make_prompts.sheet_prompt("legExtension"))


if __name__ == "__main__":
    unittest.main()
