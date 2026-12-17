"""Unit tests for audit_assets.py. Run: python -m unittest discover -s tools/visuals -p "test_*.py"."""

from __future__ import annotations

import io
import json
import sys
import tempfile
import unittest
from contextlib import redirect_stdout
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import audit_assets  # noqa: E402


class AuditAssetsTest(unittest.TestCase):
    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()
        root = Path(self._tmp.name)
        self.guides = root / "guides.json"
        self.visuals = root / "visuals"
        self.visuals.mkdir()
        self.guides.write_text(
            json.dumps(
                {
                    "exercises": {
                        "Squat": {"motion": "squat"},
                        "Leg Extension": {"motion": "legExtension"},
                    }
                }
            ),
            encoding="utf-8",
        )

    def tearDown(self) -> None:
        self._tmp.cleanup()

    def _png(self, name: str, size: tuple[int, int] = (960, 720)) -> None:
        Image.new("RGB", size).save(self.visuals / name)

    def _run(self) -> dict:
        return audit_assets.audit(self.guides, self.visuals)

    def test_every_lift_has_stretch_and_contract_only(self) -> None:
        # One rule for all 27 lifts (decided 17/12/2026): Stretch and Contract, no mid-range render.
        self.assertEqual(audit_assets.PHASES, ("stretch", "contract"))
        self.assertFalse(hasattr(audit_assets, "THREE_PHASE"))

    def test_targets_two_phases_per_lift(self) -> None:
        self._png("squat_stretch.png")
        self._png("squat_contract.png")
        self._png("squat_mid.png")  # a leftover mid render is neither counted nor required
        report = self._run()
        self.assertEqual((report["png"]["ok"], report["png"]["target"]), (2, 4))
        self.assertEqual(report["png"]["missing"], ["legExtension_contract.png", "legExtension_stretch.png"])
        self.assertNotIn("webp", report)

    def test_png_with_wrong_size_is_not_counted(self) -> None:
        self._png("squat_stretch.png", (1024, 768))
        report = self._run()
        self.assertEqual(report["png"]["ok"], 0)
        self.assertEqual(
            report["png"]["bad"], [{"file": "squat_stretch.png", "size": [1024, 768]}]
        )

    def _figure(self, name: str, body: tuple[int, int, int]) -> None:
        img = Image.new("RGB", (960, 720), (20, 21, 24))
        img.paste(Image.new("RGB", (200, 500), body), (380, 110))
        img.paste(Image.new("RGB", (60, 60), (211, 47, 47)), (450, 300))  # red highlight is ignored
        img.save(self.visuals / name)

    def test_warm_body_tint_is_flagged_grey_is_not(self) -> None:
        self._figure("squat_stretch.png", (154, 154, 154))
        self._figure("squat_contract.png", (170, 130, 110))  # brown skin, the barbellBenchPress case
        report = self._run()
        self.assertEqual([x["file"] for x in report["tint"]], ["squat_contract.png"])

    def test_cli_prints_progress_and_json_and_exits_zero(self) -> None:
        self._png("squat_stretch.png")
        args = ["--guides", str(self.guides), "--visuals", str(self.visuals)]
        out = io.StringIO()
        with redirect_stdout(out):
            self.assertEqual(audit_assets.main(args), 0)
        self.assertIn("PNG 1/4 đạt chuẩn 960x720", out.getvalue())
        self.assertNotIn("WebP", out.getvalue())
        out = io.StringIO()
        with redirect_stdout(out):
            self.assertEqual(audit_assets.main(args + ["--json"]), 0)
        self.assertEqual(json.loads(out.getvalue())["png"]["ok"], 1)


if __name__ == "__main__":
    unittest.main()
