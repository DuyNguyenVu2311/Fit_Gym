"""Align exercise phase PNGs (_mid, _contract) to an anchor frame (_stretch) at 960x720.

Uses OpenCV ECC translation on the lower 35% floor/foot anchor region, clamped to +-45 px
and padded with studio charcoal #141518 so the mannequin and mat stay locked across phases.

Usage:
    .venv-ai-eval\\Scripts\\python.exe tools/visuals/align_phases.py <anchor.png> <target.png> [--out <dst.png>]
    .venv-ai-eval\\Scripts\\python.exe tools/visuals/align_phases.py --all mobile/fit_gym_mobile/assets/exercise_visuals
"""

from __future__ import annotations

import argparse
from pathlib import Path
import cv2
import numpy as np

TARGET_SIZE = (960, 720)  # width, height
BG_BGR = (24, 21, 20)  # #141518 in BGR
MAX_SHIFT_PX = 45.0


def _resize_to_target(img: np.ndarray) -> np.ndarray:
    h, w = img.shape[:2]
    if (w, h) == TARGET_SIZE:
        return img
    return cv2.resize(img, TARGET_SIZE, interpolation=cv2.INTER_AREA)


def compute_floor_translation(
    anchor_bgr: np.ndarray,
    target_bgr: np.ndarray,
    max_shift: float = MAX_SHIFT_PX,
) -> tuple[float, float]:
    """Estimate (dx, dy) translation to shift target_bgr onto anchor_bgr using the lower 35% region."""
    a = _resize_to_target(anchor_bgr)
    t = _resize_to_target(target_bgr)
    h, _ = a.shape[:2]
    y0 = int(h * 0.65)
    a_gray = cv2.cvtColor(a[y0:, :], cv2.COLOR_BGR2GRAY).astype(np.float32) / 255.0
    t_gray = cv2.cvtColor(t[y0:, :], cv2.COLOR_BGR2GRAY).astype(np.float32) / 255.0

    warp = np.eye(2, 3, dtype=np.float32)
    criteria = (cv2.TERM_CRITERIA_EPS | cv2.TERM_CRITERIA_COUNT, 100, 1e-5)
    try:
        # findTransformECC finds warp mapping template (a_gray) -> input (t_gray) when WARP_INVERSE_MAP
        _, warp = cv2.findTransformECC(
            a_gray, t_gray, warp, cv2.MOTION_TRANSLATION, criteria
        )
        dx = float(warp[0, 2])
        dy = float(warp[1, 2])
    except cv2.error:
        return 0.0, 0.0

    dx = max(-max_shift, min(max_shift, dx))
    dy = max(-max_shift, min(max_shift, dy))
    return dx, dy


def align_image(
    anchor_path: Path,
    target_path: Path,
    out_path: Path | None = None,
    max_shift: float = MAX_SHIFT_PX,
) -> tuple[float, float]:
    """Align target_path to anchor_path and write 960x720 PNG to out_path (or overwrite target_path)."""
    anchor = cv2.imread(str(anchor_path))
    target = cv2.imread(str(target_path))
    if anchor is None:
        raise FileNotFoundError(f"Không đọc được ảnh gốc: {anchor_path}")
    if target is None:
        raise FileNotFoundError(f"Không đọc được ảnh cần căn: {target_path}")

    target = _resize_to_target(target)
    dx, dy = compute_floor_translation(anchor, target, max_shift=max_shift)
    # warpAffine with M=[[1,0,dx],[0,1,dy]] shifts target by (dx, dy)
    # Note: findTransformECC(template=a, input=t) returns warp mapping input->template with WARP_INVERSE_MAP;
    # using M = [[1, 0, -dx], [0, 1, -dy]]? Let's verify via WARP_INVERSE_MAP directly:
    warp = np.array([[1.0, 0.0, dx], [0.0, 1.0, dy]], dtype=np.float32)
    aligned = cv2.warpAffine(
        target,
        warp,
        TARGET_SIZE,
        flags=cv2.INTER_LINEAR + cv2.WARP_INVERSE_MAP,
        borderMode=cv2.BORDER_CONSTANT,
        borderValue=BG_BGR,
    )
    dst = out_path or target_path
    dst.parent.mkdir(parents=True, exist_ok=True)
    cv2.imwrite(str(dst), aligned)
    return dx, dy


def align_all_in_dir(visuals_dir: Path, max_shift: float = MAX_SHIFT_PX) -> list[tuple[str, float, float]]:
    """Align all _mid.png and _contract.png files to their corresponding _stretch.png anchor."""
    results: list[tuple[str, float, float]] = []
    for anchor in sorted(visuals_dir.glob("*_stretch.png")):
        motion = anchor.stem[: -len("_stretch")]
        for suffix in ("_mid.png", "_contract.png"):
            target = visuals_dir / f"{motion}{suffix}"
            if target.exists():
                dx, dy = align_image(anchor, target, target, max_shift=max_shift)
                results.append((target.name, dx, dy))
    return results


def main() -> None:
    p = argparse.ArgumentParser(description="Căn trục khung hình các pha ảnh tập về đúng ảnh gốc 960x720.")
    p.add_argument("anchor", nargs="?", type=Path, help="Ảnh gốc làm chuẩn (thường là <motion>_stretch.png)")
    p.add_argument("target", nargs="?", type=Path, help="Ảnh pha cần căn khớp")
    p.add_argument("--out", type=Path, default=None, help="File đầu ra (mặc định ghi đè target)")
    p.add_argument("--all", type=Path, default=None, help="Căn toàn bộ thư mục assets/exercise_visuals")
    p.add_argument("--max-shift", type=float, default=MAX_SHIFT_PX)
    args = p.parse_args()

    if args.all is not None:
        res = align_all_in_dir(args.all, max_shift=args.max_shift)
        for name, dx, dy in res:
            print(f"ALIGNED {name}: dx={dx:+.2f}px dy={dy:+.2f}px")
        print(f"TOTAL_ALIGNED={len(res)}")
        return

    if args.anchor is None or args.target is None:
        p.error("Cần truyền <anchor> <target> hoặc --all <dir>")

    dx, dy = align_image(args.anchor, args.target, args.out, max_shift=args.max_shift)
    print(f"OK {args.out or args.target} | 960x720 | shift=({dx:+.2f}, {dy:+.2f}) px")


if __name__ == "__main__":
    main()
