"""Generate a high-resolution contact sheet of all exercise muscle PNGs.

Usage:
    .venv-ai-eval\\Scripts\\python.exe tools/visuals/make_contact_sheet.py
"""

from __future__ import annotations

import argparse
import math
from pathlib import Path
import cv2
import numpy as np

REPO_ROOT = Path(__file__).resolve().parents[2]
DEFAULT_INPUT_DIR = REPO_ROOT / "mobile" / "fit_gym_mobile" / "assets" / "exercise_visuals"
DEFAULT_OUTPUT = REPO_ROOT / "BaoCao" / "MinhChung_Tuan9" / "bang_doi_chieu_anh_co_bap.png"

BG_BGR = (24, 21, 20)  # #141518
CARD_BG_BGR = (32, 29, 28)
BORDER_BGR = (56, 52, 50)
LABEL_BG_BGR = (18, 16, 15)
TEXT_BGR = (240, 240, 242)
MUTED_BGR = (170, 175, 185)
ACCENT_BGR = (88, 130, 255)


def build_contact_sheet(
    input_dir: Path = DEFAULT_INPUT_DIR,
    output_path: Path = DEFAULT_OUTPUT,
    cols: int = 4,
    tile_w: int = 480,
    tile_h: int = 360,
    target_total: int = 63,
) -> tuple[int, Path]:
    """Render all PNGs in input_dir into a 4-column high-res contact sheet."""
    files = sorted(input_dir.glob("*.png"))
    count = len(files)
    rows = max(1, math.ceil(count / cols))

    pad = 16
    gap = 16
    header_h = 72
    label_h = 38
    cell_h = tile_h + label_h

    canvas_w = pad * 2 + cols * tile_w + (cols - 1) * gap
    canvas_h = pad * 2 + header_h + rows * cell_h + (rows - 1) * gap

    canvas = np.full((canvas_h, canvas_w, 3), BG_BGR, dtype=np.uint8)

    # Header
    title = f"Fit_Gym Muscle Visuals Contact Sheet  |  {count}/{target_total} PNG"
    subtitle = "Target: 10 Compound (3-phase) + 16 Isolation (2-phase) + 1 Plank (1-phase) = 63 PNG (960x720)"
    cv2.putText(canvas, title, (pad, pad + 28), cv2.FONT_HERSHEY_SIMPLEX, 0.9, TEXT_BGR, 2, cv2.LINE_AA)
    cv2.putText(canvas, subtitle, (pad, pad + 56), cv2.FONT_HERSHEY_SIMPLEX, 0.55, MUTED_BGR, 1, cv2.LINE_AA)
    cv2.line(canvas, (pad, pad + header_h - 8), (canvas_w - pad, pad + header_h - 8), BORDER_BGR, 1)

    for idx, path in enumerate(files):
        r = idx // cols
        c = idx % cols
        x0 = pad + c * (tile_w + gap)
        y0 = pad + header_h + r * (cell_h + gap)

        cv2.rectangle(canvas, (x0 - 1, y0 - 1), (x0 + tile_w, y0 + cell_h), BORDER_BGR, 1)
        img = cv2.imread(str(path))
        if img is None:
            cv2.rectangle(canvas, (x0, y0), (x0 + tile_w, y0 + tile_h), CARD_BG_BGR, -1)
            cv2.putText(canvas, "READ ERROR", (x0 + 16, y0 + 40), cv2.FONT_HERSHEY_SIMPLEX, 0.7, ACCENT_BGR, 2)
            orig_size = "ERR"
        else:
            oh, ow = img.shape[:2]
            orig_size = f"{ow}x{oh}"
            resized = cv2.resize(img, (tile_w, tile_h), interpolation=cv2.INTER_AREA)
            canvas[y0 : y0 + tile_h, x0 : x0 + tile_w] = resized

        # Bottom label bar
        ly0 = y0 + tile_h
        cv2.rectangle(canvas, (x0, ly0), (x0 + tile_w, ly0 + label_h), LABEL_BG_BGR, -1)
        label = path.name
        cv2.putText(
            canvas,
            label,
            (x0 + 10, ly0 + 25),
            cv2.FONT_HERSHEY_SIMPLEX,
            0.52,
            TEXT_BGR,
            1,
            cv2.LINE_AA,
        )
        size_text = orig_size
        (tw, _), _ = cv2.getTextSize(size_text, cv2.FONT_HERSHEY_SIMPLEX, 0.45, 1)
        cv2.putText(
            canvas,
            size_text,
            (x0 + tile_w - tw - 10, ly0 + 24),
            cv2.FONT_HERSHEY_SIMPLEX,
            0.45,
            MUTED_BGR,
            1,
            cv2.LINE_AA,
        )

    output_path.parent.mkdir(parents=True, exist_ok=True)
    cv2.imwrite(str(output_path), canvas)
    return count, output_path


def main() -> None:
    p = argparse.ArgumentParser(description="Tạo ảnh bảng đối chiếu tất cả PNG cơ bắp hiện có.")
    p.add_argument("--input-dir", type=Path, default=DEFAULT_INPUT_DIR)
    p.add_argument("--out", type=Path, default=DEFAULT_OUTPUT)
    args = p.parse_args()
    count, out = build_contact_sheet(args.input_dir, args.out)
    print(f"CONTACT_SHEET_OK count={count} out={out}")


if __name__ == "__main__":
    main()
