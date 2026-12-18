"""Build the muscle-recovery body map from Gemini (Nano Banana) renders.

Inputs in raw/body_map/: base.jpg (grey mannequin, front view left, back view right) and one redraw per
muscle group (chest.jpg, back.jpg, ...) where only that group is painted crimson #D32F2F, drawn from base.jpg
as reference (docs/QUY_TAC_ANH_PHA_CO.md section 1 step 3). For each group the red area is cut out as grey
shading plus alpha, moved back onto the base frame, so the app can tint it red or orange and keep the
muscle's real light and shade. Outputs mobile/fit_gym_mobile/assets/body_map/{side}_base.png and
{side}_{group}.png (names = Dart MuscleGroup). Run from the repo root:
.venv-ai-eval/Scripts/python.exe -m tools.visuals.make_body_map
"""
from __future__ import annotations

from pathlib import Path

import cv2
import numpy as np

ROOT = Path(__file__).resolve().parents[2]
RAW = ROOT / "tools" / "visuals" / "raw" / "body_map"
OUT = ROOT / "mobile" / "fit_gym_mobile" / "assets" / "body_map"
WIDTH = 360  # per side; enough for a two-figure card on a phone
SIDES = {
    "front": ("chest", "shoulders", "biceps", "abs", "quads", "calves"),
    "back": ("back", "shoulders", "triceps", "glutes", "hamstrings", "calves"),
}


def red_mask(rgb: np.ndarray) -> np.ndarray:
    """0–255 mask of painted red (strong red, weak green/blue); grey skin and orange stay 0."""
    f = rgb.astype(np.float32)
    r, g, b = f[..., 0], f[..., 1], f[..., 2]
    red = (r > 90) & (r > 1.8 * g) & (r > 1.8 * b) & (abs(g - b) < 40)
    m = (red * 255).astype(np.uint8)
    m = cv2.morphologyEx(m, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
    return cv2.GaussianBlur(m, (3, 3), 0)


def cutout(rgb: np.ndarray, mask: np.ndarray) -> np.ndarray:
    """RGBA: the red channel as bright grey shading (tinted later in the app), alpha = mask."""
    shade = np.clip(rgb[..., 0].astype(np.float32) / 211 * 235, 0, 255).astype(np.uint8)
    return np.dstack([shade, shade, shade, mask])


def shift_between(base: np.ndarray, moved: np.ndarray) -> tuple[float, float]:
    """(dy, dx) that moved the figure from base to moved (phase correlation on grey levels)."""
    (dx, dy), _ = cv2.phaseCorrelate(base.astype(np.float32), moved.astype(np.float32))
    return dy, dx


def main() -> None:
    base = cv2.cvtColor(cv2.imread(str(RAW / "base.jpg")), cv2.COLOR_BGR2RGB)
    h, w = base.shape[:2]
    base_grey = cv2.cvtColor(base, cv2.COLOR_RGB2GRAY).astype(np.float32)
    OUT.mkdir(parents=True, exist_ok=True)
    missing = []
    for i, side in enumerate(SIDES):
        x0, x1 = i * w // 2, (i + 1) * w // 2
        size = (WIDTH, round(WIDTH * h / (x1 - x0)))
        cv2.imwrite(str(OUT / f"{side}_base.png"), cv2.cvtColor(cv2.resize(base[:, x0:x1], size, interpolation=cv2.INTER_AREA), cv2.COLOR_RGB2BGR))
        for group in SIDES[side]:
            path = RAW / f"{group}.jpg"
            if not path.exists():
                missing.append(group)
                continue
            img = cv2.cvtColor(cv2.imread(str(path)), cv2.COLOR_BGR2RGB)
            img = cv2.resize(img, (w, h), interpolation=cv2.INTER_AREA)
            dy, dx = shift_between(base_grey, cv2.cvtColor(img, cv2.COLOR_RGB2GRAY))
            # Move the redraw back onto the base frame so the cut-out sits on the base figure.
            img = cv2.warpAffine(img, np.float32([[1, 0, -dx], [0, 1, -dy]]), (w, h), borderMode=cv2.BORDER_REPLICATE)
            part = img[:, x0:x1]
            rgba = cv2.resize(cutout(part, red_mask(part)), size, interpolation=cv2.INTER_AREA)
            cv2.imwrite(str(OUT / f"{side}_{group}.png"), cv2.cvtColor(rgba, cv2.COLOR_RGBA2BGRA))
            print(f"{side}_{group}: shift dy={dy:+.1f} dx={dx:+.1f}, red px={int((rgba[..., 3] > 128).sum())}")
    if missing:
        print("missing redraws (not drawn yet):", sorted(set(missing)))


if __name__ == "__main__":
    main()
