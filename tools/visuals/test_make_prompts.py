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

    def test_secondary_line_omitted_when_empty(self) -> None:
        self.assertNotIn("Secondary", make_prompts.sheet_prompt("legExtension"))


if __name__ == "__main__":
    unittest.main()
