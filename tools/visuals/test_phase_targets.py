"""Checks phase_targets.json against guides.json and audit_assets. Run: python -m unittest discover -s tools/visuals -p "test_*.py"."""

from __future__ import annotations

import json
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import audit_assets  # noqa: E402

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
TARGETS = json.loads((HERE / "phase_targets.json").read_text(encoding="utf-8"))
GUIDES = json.loads((ROOT / "docs" / "exercise-guides" / "guides.json").read_text(encoding="utf-8"))


class PhaseTargetsTest(unittest.TestCase):
    def test_covers_every_motion_once(self) -> None:
        motions = sorted(x["motion"] for x in GUIDES["exercises"].values())
        self.assertEqual(sorted(TARGETS["exercises"]), motions)

    def test_phases_match_asset_audit(self) -> None:
        for motion, t in TARGETS["exercises"].items():
            self.assertEqual(tuple(t["pose"]), audit_assets.PHASES, motion)

    def test_muscles_match_guides(self) -> None:
        by_motion = {x["motion"]: x for x in GUIDES["exercises"].values()}
        for motion, t in TARGETS["exercises"].items():
            g = by_motion[motion]
            self.assertEqual(t["primary"], g["primary"], motion)
            self.assertEqual(t["secondary"], g["secondary"], motion)

    def test_required_fields_filled(self) -> None:
        for motion, t in TARGETS["exercises"].items():
            for key in ("name", "camera", "equipment", "side", "fixed", "source"):
                self.assertTrue(t.get(key), f"{motion}.{key}")
            self.assertIn(t["side"], {"both", "right", "left"}, motion)
            self.assertIn(t["source"], {"degrees", "text"}, motion)
            for phase, pose in t["pose"].items():
                self.assertGreater(len(pose), 30, f"{motion}.{phase}")

    def test_multi_head_muscles_name_the_working_part(self) -> None:
        # deltoid and trapezius have heads that work in opposite directions; colouring the whole muscle is wrong.
        for motion, t in TARGETS["exercises"].items():
            used = {*t["primary"], *t["secondary"]}
            parts = t.get("parts", {})
            self.assertEqual(set(parts), used & {"deltoid", "trapezius"}, motion)

    def test_unilateral_lifts_name_the_working_side(self) -> None:
        self.assertIn(TARGETS["exercises"]["row"]["side"], {"right", "left"})

    def test_research_muscle_decisions(self) -> None:
        # reports/Nhóm cơ tác động 27 bài tập.md, chốt với người dùng 15/12/2026.
        ex = TARGETS["exercises"]
        for motion in ("pushUp", "benchPress", "barbellBenchPress", "inclinePress"):
            self.assertEqual(ex[motion]["primary"], ["pectoralisMajor"], motion)
            self.assertLessEqual({"deltoid", "tricepsBrachii"}, set(ex[motion]["secondary"]), motion)
        for motion in ("row", "pullUp", "latPulldown", "seatedRow", "barbellRow", "facePull", "bicepsCurl"):
            self.assertIn("brachioradialis", ex[motion]["secondary"], motion)
        self.assertIn("brachialis", ex["facePull"]["secondary"])
        self.assertNotIn("hamstrings", ex["squat"]["secondary"])
        self.assertIn("adductorMagnus", ex["squat"]["secondary"])

    def test_degree_sources_carry_numbers(self) -> None:
        for motion, t in TARGETS["exercises"].items():
            if t["source"] == "degrees":
                self.assertRegex(" ".join([*t["pose"].values(), *t["fixed"]]), r"\d+ degrees", motion)


if __name__ == "__main__":
    unittest.main()
