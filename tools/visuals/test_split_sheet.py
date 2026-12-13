"""Tests for split_sheet.py. Run: python -m unittest discover -s tools/visuals -p "test_*.py"."""

from __future__ import annotations

import sys
import tempfile
import unittest
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import split_sheet  # noqa: E402


class SplitSheetTest(unittest.TestCase):
    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()
        self.dir = Path(self._tmp.name)

    def tearDown(self) -> None:
        self._tmp.cleanup()

    def _sheet(self, colors: list[tuple[int, int, int]], w: int = 400, h: int = 300) -> Path:
        img = Image.new("RGB", (w * len(colors), h))
        for i, c in enumerate(colors):
            img.paste(Image.new("RGB", (w, h), c), (i * w, 0))
        path = self.dir / "sheet.png"
        img.save(path)
        return path

    def test_two_panels_become_stretch_and_contract_in_order(self) -> None:
        sheet = self._sheet([(255, 0, 0), (0, 0, 255)])
        out = split_sheet.split(sheet, "row", self.dir / "out")
        self.assertEqual([p.name for p in out], ["row_stretch.png", "row_contract.png"])
        for p, colour in zip(out, [(255, 0, 0), (0, 0, 255)]):
            with Image.open(p) as im:
                self.assertEqual(im.size, (960, 720))
                self.assertEqual(im.convert("RGB").getpixel((480, 360)), colour)

    def test_three_phase_motion_gets_mid(self) -> None:
        sheet = self._sheet([(255, 0, 0), (0, 255, 0), (0, 0, 255)])
        out = split_sheet.split(sheet, "squat", self.dir / "out")
        self.assertEqual([p.name for p in out], ["squat_stretch.png", "squat_mid.png", "squat_contract.png"])

    def test_non_4_3_panels_are_centre_cropped_not_stretched(self) -> None:
        sheet = self._sheet([(10, 10, 10), (200, 200, 200)], w=300, h=300)  # square panels
        out = split_sheet.split(sheet, "row", self.dir / "out")
        with Image.open(out[1]) as im:
            self.assertEqual(im.size, (960, 720))
            self.assertEqual(im.convert("RGB").getpixel((5, 5)), (200, 200, 200))


if __name__ == "__main__":
    unittest.main()
