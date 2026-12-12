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
        self.motions = root / "motions"
        self.visuals.mkdir()
        self.motions.mkdir()
        self.guides.write_text(
            json.dumps(
                {
                    "exercises": {
                        "Squat": {"motion": "squat"},
                        "Push-up": {"motion": "pushUp"},
                    }
                }
            ),
            encoding="utf-8",
        )

    def tearDown(self) -> None:
        self._tmp.cleanup()

    def _png(self, name: str, size: tuple[int, int] = (960, 720)) -> None:
        Image.new("RGB", size).save(self.visuals / name)

    def _webp(self, name: str, size: tuple[int, int] = (640, 480)) -> None:
        Image.new("RGB", size).save(self.motions / name, "WEBP")

    def _run(self) -> dict:
        return audit_assets.audit(self.guides, self.visuals, self.motions)

    def test_counts_each_motion_twice_for_png_and_once_for_webp(self) -> None:
        self._png("squat_stretch.png")
        self._png("squat_contract.png")
        self._webp("squat.webp")
        report = self._run()
        self.assertEqual((report["png"]["ok"], report["png"]["target"]), (2, 4))
        self.assertEqual((report["webp"]["ok"], report["webp"]["target"]), (1, 2))
        self.assertEqual(
            report["png"]["missing"], ["pushUp_contract.png", "pushUp_stretch.png"]
        )
        self.assertEqual(report["webp"]["missing"], ["pushUp.webp"])

    def test_png_with_wrong_size_is_not_counted(self) -> None:
        self._png("squat_stretch.png", (1024, 768))
        report = self._run()
        self.assertEqual(report["png"]["ok"], 0)
        self.assertEqual(
            report["png"]["bad"], [{"file": "squat_stretch.png", "size": [1024, 768]}]
        )

    def test_webp_not_4_by_3_is_not_counted(self) -> None:
        self._webp("squat.webp", (640, 640))
        report = self._run()
        self.assertEqual(report["webp"]["ok"], 0)
        self.assertEqual(
            report["webp"]["bad"], [{"file": "squat.webp", "size": [640, 640]}]
        )

    def test_large_webp_is_flagged_but_still_counted(self) -> None:
        self._webp("squat.webp")
        with open(self.motions / "squat.webp", "ab") as f:
            f.write(b"\0" * (audit_assets.MAX_WEBP_KB * 1024 + 1))
        report = self._run()
        self.assertEqual(report["webp"]["ok"], 1)
        self.assertEqual([x["file"] for x in report["webp"]["oversize"]], ["squat.webp"])

    def test_cli_prints_progress_and_json_and_exits_zero(self) -> None:
        self._png("squat_stretch.png")
        args = ["--guides", str(self.guides), "--visuals", str(self.visuals),
                "--motions", str(self.motions)]
        out = io.StringIO()
        with redirect_stdout(out):
            self.assertEqual(audit_assets.main(args), 0)
        self.assertIn("PNG 1/4", out.getvalue())
        self.assertIn("WebP 0/2", out.getvalue())
        out = io.StringIO()
        with redirect_stdout(out):
            self.assertEqual(audit_assets.main(args + ["--json"]), 0)
        self.assertEqual(json.loads(out.getvalue())["png"]["ok"], 1)


if __name__ == "__main__":
    unittest.main()
