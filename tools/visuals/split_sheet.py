"""Cut a Gemini multi-panel sheet (make_prompts.py) into <motion>_<phase>.png files at 960x720.

Panels are equal columns (1-2 phases) or a 2x2 grid read left-to-right, top-to-bottom (3 phases);
each is fitted to 4:3 (too wide: centre crop, too tall: side padding, never stretched) and resized.
The Gemini corner star is removed from the sheet first. Writes only to --out, never into app assets.

Usage:
    python tools/visuals/split_sheet.py sheet.png row --out tools/visuals/raw/staging
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path


sys.path.insert(0, str(Path(__file__).resolve().parent))
import cv2  # noqa: E402
import numpy as np  # noqa: E402

from audit_assets import PNG_SIZE, phases  # noqa: E402
from ingest_gemini_image import clean_gemini_star  # noqa: E402

# shortcut: assumes equal-width panels and a thin gap; upgrade to gap detection if Gemini starts returning uneven panels.
GAP_TRIM = 0.02  # fraction of panel width trimmed off each side to drop the separator line


def _fit_4_3(img: np.ndarray) -> np.ndarray:
    """Crop a too-wide panel; pad a too-tall one sideways with its edge colours so head and feet are kept."""
    h, w = img.shape[:2]
    if w * 3 > h * 4:
        nw = h * 4 // 3
        x = (w - nw) // 2
        return img[:, x : x + nw]
    pad = (h * 4 // 3 - w) // 2
    return cv2.copyMakeBorder(img, 0, 0, pad, pad, cv2.BORDER_REPLICATE)


def _cells(w: int, h: int, n: int) -> list[tuple[int, int, int, int]]:
    """Panel boxes in phase order: columns for 1-2 phases, a 2x2 grid (last cell unused) for 3."""
    if n == 3:
        cw, ch = w / 2, h / 2
        boxes = [(0, 0), (1, 0), (0, 1)]
        tx, ty = int(cw * GAP_TRIM), int(ch * GAP_TRIM)
        return [(int(c * cw) + tx, int(r * ch) + ty, int((c + 1) * cw) - tx, int((r + 1) * ch) - ty) for c, r in boxes]
    pw = w / n
    tx = int(pw * GAP_TRIM)
    return [(int(i * pw) + tx, 0, int((i + 1) * pw) - tx, h) for i in range(n)]


def split(sheet: Path, motion: str, out: Path) -> list[Path]:
    names = phases(motion)
    out.mkdir(parents=True, exist_ok=True)
    bgr = cv2.imread(str(sheet), cv2.IMREAD_COLOR)
    bgr, _ = clean_gemini_star(bgr)  # the star sits in the sheet's bottom-right corner
    h, w = bgr.shape[:2]
    written = []
    for phase, (x0, y0, x1, y1) in zip(names, _cells(w, h, len(names))):
        panel = cv2.resize(_fit_4_3(bgr[y0:y1, x0:x1]), PNG_SIZE, interpolation=cv2.INTER_LANCZOS4)
        dest = out / f"{motion}_{phase}.png"
        cv2.imwrite(str(dest), panel)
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
