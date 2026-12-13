"""Cut a Gemini multi-panel sheet (make_prompts.py) into <motion>_<phase>.png files at 960x720.

Panels are taken as equal-width columns, left to right in phase order; each is centre-cropped
to 4:3 (never stretched) and resized. Writes only to --out, never into app assets.

Usage:
    python tools/visuals/split_sheet.py sheet.png row --out tools/visuals/raw/staging
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from audit_assets import PNG_SIZE, phases  # noqa: E402

# shortcut: assumes equal-width panels and a thin gap; upgrade to gap detection if Gemini starts returning uneven panels.
GAP_TRIM = 0.02  # fraction of panel width trimmed off each side to drop the separator line


def _crop_4_3(img: Image.Image) -> Image.Image:
    w, h = img.size
    if w * 3 > h * 4:
        nw = h * 4 // 3
        x = (w - nw) // 2
        return img.crop((x, 0, x + nw, h))
    nh = w * 3 // 4
    y = (h - nh) // 2
    return img.crop((0, y, w, y + nh))


def split(sheet: Path, motion: str, out: Path) -> list[Path]:
    names = phases(motion)
    out.mkdir(parents=True, exist_ok=True)
    written = []
    with Image.open(sheet) as im:
        img = im.convert("RGB")
    w, h = img.size
    pw = w / len(names)
    trim = int(pw * GAP_TRIM)
    for i, phase in enumerate(names):
        panel = img.crop((int(i * pw) + trim, 0, int((i + 1) * pw) - trim, h))
        dest = out / f"{motion}_{phase}.png"
        _crop_4_3(panel).resize(PNG_SIZE, Image.LANCZOS).save(dest)
        written.append(dest)
    return written


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("sheet", type=Path)
    ap.add_argument("motion")
    ap.add_argument("--out", type=Path, required=True)
    args = ap.parse_args(argv)
    for p in split(args.sheet, args.motion, args.out):
        print(f"OK {p}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
