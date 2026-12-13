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
        # One focus compound (3 phases), one other lift (2 phases), Plank (1 static phase).
        self.guides.write_text(
            json.dumps(
                {
                    "exercises": {
                        "Squat": {"motion": "squat"},
                        "Leg Extension": {"motion": "legExtension"},
                        "Plank": {"motion": "plank"},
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

    def test_phase_count_per_motion(self) -> None:
        self.assertEqual(audit_assets.phases("squat"), ("stretch", "mid", "contract"))
        self.assertEqual(audit_assets.phases("legExtension"), ("stretch", "contract"))
        self.assertEqual(audit_assets.phases("plank"), ("contract",))
        self.assertEqual(len(audit_assets.THREE_PHASE), 10)

    def test_targets_three_two_and_one_phase(self) -> None:
        self._png("squat_stretch.png")
        self._png("squat_contract.png")
        self._png("plank_contract.png")
        report = self._run()
        self.assertEqual((report["png"]["ok"], report["png"]["target"]), (3, 6))
        self.assertEqual(
            report["png"]["missing"],
            ["legExtension_contract.png", "legExtension_stretch.png", "squat_mid.png"],
        )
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
        self.assertIn("PNG 1/6 đạt chuẩn 960x720", out.getvalue())
        self.assertNotIn("WebP", out.getvalue())
        out = io.StringIO()
        with redirect_stdout(out):
            self.assertEqual(audit_assets.main(args + ["--json"]), 0)
        self.assertEqual(json.loads(out.getvalue())["png"]["ok"], 1)


if __name__ == "__main__":
    unittest.main()
