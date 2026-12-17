"""Cut a Gemini multi-panel sheet (make_prompts.py) into <motion>_<phase>.png files at 960x720.

Panels are equal columns read left to right (stretch, contract);
each is fitted to 4:3 (too wide: centre crop, too tall: side padding, never stretched) and resized.
The Gemini corner star is removed from the sheet first. Writes only to --out, never into app assets.

Usage:
    python tools/visuals/split_sheet.py sheet.png row --out tools/visuals/raw/staging [--flip]
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path


sys.path.insert(0, str(Path(__file__).resolve().parent))
import cv2  # noqa: E402
import numpy as np  # noqa: E402

from audit_assets import PHASES, PNG_SIZE  # noqa: E402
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
    """Panel boxes in phase order: equal columns, each trimmed at the separator gap."""
    pw = w / n
    tx = int(pw * GAP_TRIM)
    return [(int(i * pw) + tx, 0, int((i + 1) * pw) - tx, h) for i in range(n)]


def split(sheet: Path, motion: str, out: Path, flip: bool = False) -> list[Path]:
    names = PHASES
    out.mkdir(parents=True, exist_ok=True)
    bgr = cv2.imread(str(sheet), cv2.IMREAD_COLOR)
    bgr, _ = clean_gemini_star(bgr)  # the star sits in the sheet's bottom-right corner
    h, w = bgr.shape[:2]
    written = []
    for phase, (x0, y0, x1, y1) in zip(names, _cells(w, h, len(names))):
        panel = cv2.resize(_fit_4_3(bgr[y0:y1, x0:x1]), PNG_SIZE, interpolation=cv2.INTER_LANCZOS4)
        if flip:  # Gemini tends to draw one-arm lifts mirrored; flip each panel so phase order is kept
            panel = cv2.flip(panel, 1)
        dest = out / f"{motion}_{phase}.png"
        cv2.imwrite(str(dest), panel)
        written.append(dest)
    return written


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("sheet", type=Path)
    ap.add_argument("motion")
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("--flip", action="store_true", help="mirror every panel left-right (wrong-hand one-arm sheets)")
    args = ap.parse_args(argv)
    for p in split(args.sheet, args.motion, args.out, args.flip):
        print(f"OK {p}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
