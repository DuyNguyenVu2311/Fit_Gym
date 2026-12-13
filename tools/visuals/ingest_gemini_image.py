"""Ingest downloaded Gemini Web images into 960x720 PNGs, cleaning any corner star.

Usage:
    .venv-ai-eval\\Scripts\\python.exe tools/visuals/ingest_gemini_image.py --targets deadlift_mid.png barbellBenchPress_mid.png latPulldown_mid.png
"""

from __future__ import annotations

import argparse
import shutil
from pathlib import Path
import cv2
import numpy as np

REPO_ROOT = Path(__file__).resolve().parents[2]
DEFAULT_OUT_DIR = REPO_ROOT / "mobile" / "fit_gym_mobile" / "assets" / "exercise_visuals"
DEFAULT_DOWNLOADS = Path.home() / "Downloads"
TARGET_SIZE = (960, 720)


def clean_gemini_star(img: np.ndarray) -> tuple[np.ndarray, tuple[int, int] | None]:
    """Inpaint the bottom-right Gemini 4-point star if it stands out from local background."""
    # bottom-right corner, proportional so it works on 960x720 renders and on full Gemini sheets alike
    h, w = img.shape[:2]
    y0, x0 = int(h * 0.88), int(w * 0.90)
    patch = img[y0:, x0:]
    gray = cv2.cvtColor(patch, cv2.COLOR_BGR2GRAY)
    med = float(np.median(gray))
    peak = int(gray.max())
    if peak - med <= 25:
        return img, None
    # centre on the bright blob, not its brightest pixel, so the whole star falls inside the mask
    ys, xs = np.nonzero(gray > med + 25)
    cx, cy = int(xs.mean()) + x0, int(ys.mean()) + y0
    mask = np.zeros(img.shape[:2], dtype=np.uint8)
    cv2.circle(mask, (cx, cy), max(18, int(max(h, w) * 0.012)), 255, -1)
    cleaned = cv2.inpaint(img, mask, 6, cv2.INPAINT_TELEA)
    return cleaned, (cx, cy)


def ingest_batch(
    targets: list[str],
    downloads_dir: Path = DEFAULT_DOWNLOADS,
    out_dir: Path = DEFAULT_OUT_DIR,
) -> list[tuple[str, str, tuple[int, int] | None]]:
    """Take the oldest N un-ingested Gemini_Generated_Image_*.png files and save as targets."""
    archive_dir = downloads_dir / "FitGym_Ingested"
    archive_dir.mkdir(parents=True, exist_ok=True)
    candidates = sorted(
        downloads_dir.glob("Gemini_Generated_Image_*.png"),
        key=lambda p: p.stat().st_mtime,
    )
    if len(candidates) < len(targets):
        raise RuntimeError(
            f"Chỉ có {len(candidates)} ảnh trong {downloads_dir}, cần {len(targets)} cho {targets}"
        )

    out_dir.mkdir(parents=True, exist_ok=True)
    results: list[tuple[str, str, tuple[int, int] | None]] = []
    # Take the newest len(targets) sorted oldest->newest so order matches generation order
    chosen = candidates[-len(targets) :]
    for src, target_name in zip(chosen, targets):
        img = cv2.imread(str(src))
        if img is None:
            raise RuntimeError(f"Không đọc được ảnh {src}")
        resized = cv2.resize(img, TARGET_SIZE, interpolation=cv2.INTER_AREA)
        cleaned, star_xy = clean_gemini_star(resized)
        dst = out_dir / target_name
        cv2.imwrite(str(dst), cleaned)
        shutil.move(str(src), str(archive_dir / src.name))
        results.append((target_name, src.name, star_xy))
    return results


def main() -> None:
    p = argparse.ArgumentParser(description="Nạp ảnh Gemini Web tải về thành PNG 960x720.")
    p.add_argument("--targets", nargs="+", required=True, help="Danh sách tên file đích theo thứ tự sinh")
    p.add_argument("--downloads", type=Path, default=DEFAULT_DOWNLOADS)
    p.add_argument("--out-dir", type=Path, default=DEFAULT_OUT_DIR)
    args = p.parse_args()
    res = ingest_batch(args.targets, args.downloads, args.out_dir)
    for target_name, src_name, star_xy in res:
        print(f"INGESTED {target_name} <- {src_name} star={star_xy}")


if __name__ == "__main__":
    main()
