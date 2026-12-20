"""database/FitGym_danh_muc.sql seeds the base exercises with a copy of their guide; it must match guides.json."""
import json
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
GUIDES = json.loads((ROOT / "docs/exercise-guides/guides.json").read_text(encoding="utf-8"))["exercises"]
SEED = (ROOT / "database/FitGym_danh_muc.sql").read_text(encoding="utf-8-sig")


class SeedMatchesGuides(unittest.TestCase):
    def test_seed_guides_match_guides_json(self) -> None:
        seeded = re.findall(r"VALUES \(N'([^']+)',.*?N'(\{.*?\})'\);", SEED, re.S)
        checked = [name for name, _ in seeded if name in GUIDES]
        self.assertGreaterEqual(len(checked), 6)
        for name, body in seeded:
            if name not in GUIDES:
                continue
            doc = json.loads(body.replace("''", "'"))
            self.assertEqual({k: doc.get(k) for k in GUIDES[name]}, GUIDES[name], name)


if __name__ == "__main__":
    unittest.main()
