"""Lock the machine frame between the two phase images of an exercise.

The base phase (``pha_goc`` in phase_targets.json) keeps every pixel outside the moving boxes
(``vung_dong``: lifter, handles, cables, pads that travel). The other phase, redrawn by Gemini from
the base image, is first shifted back onto the base frame, then only its moving boxes are kept, so the
machine, mat, camera and background are identical pixel for pixel in both phases.

Usage (from the repo root):
    .venv-ai-eval\\Scripts\\python.exe -m tools.visuals.khoa_khung khoa calfRaise tools/visuals/raw/gemini/calfRaise_contract.png
    .venv-ai-eval\\Scripts\\python.exe -m tools.visuals.khoa_khung kiem
"""

from __future__ import annotations

import argparse
import json
import shutil
import sys
from pathlib import Path

import cv2
import numpy as np

ROOT = Path(__file__).resolve().parents[2]
TARGETS = ROOT / "tools" / "visuals" / "phase_targets.json"
ASSETS = ROOT / "mobile" / "fit_gym_mobile" / "assets" / "exercise_visuals"
BACKUP = ROOT / "tools" / "visuals" / "raw" / "staging" / "backup" / "khung_1712"
SIZE = (960, 720)  # width, height
RIM_TILE = 60
LECH_CAP = 30.0
MIN_KHOP = 12  # RANSAC inliers on the machine below this: Gemini changed the machine or the camera
# Pass marks: outside the boxes the frame must be the base (mean |grey diff|), the feathered rim of each box
# must match the base (a visible seam means Gemini moved the machine inside the box), and no image corner may move
# more than 1 px under the machine affine (1 px over 960 px is a 0.1 % zoom or stretch), and the machine lines
# of the two phases must sit within 1 px of each other (median, as the eye sees them on an overlay).
NGOAI_MAX, VIEN_MAX, DICH_MAX, LECH_MAX = 2.0, 12.0, 1.0, 1.0

Box = tuple[int, int, int, int]


def _box_mask(shape: tuple[int, int], boxes: list[Box]) -> np.ndarray:
    mask = np.zeros(shape, np.uint8)
    for x0, y0, x1, y1 in boxes:
        mask[y0:y1, x0:x1] = 1
    return mask


def _edges(img: np.ndarray) -> np.ndarray:
    return cv2.Canny(cv2.GaussianBlur(cv2.cvtColor(img, cv2.COLOR_BGR2GRAY), (0, 0), 1.5), 40, 120) > 0


def _lech_net(base: np.ndarray, img: np.ndarray, keep: np.ndarray) -> tuple[float, float]:
    """(median, mean) px from each machine edge to the nearest edge of the other image, worse direction.

    keep marks the pixels that count (outside the moving boxes, inside the warped image). Distances cap at
    LECH_CAP so a part missing in one phase counts as far, not as infinite.
    """
    scores = []
    for one, other in ((_edges(base), _edges(img)), (_edges(img), _edges(base))):
        far = cv2.distanceTransform((~other).astype(np.uint8), cv2.DIST_L2, 5)
        d = np.minimum(far[one & keep], LECH_CAP)
        scores.append((float(np.median(d)), float(d.mean())) if d.size else (0.0, 0.0))
    return max(scores)


def _affine(src: np.ndarray, dst: np.ndarray, boxes: list[Box]) -> tuple[np.ndarray | None, int]:
    """Affine map from src pixels to dst pixels, fitted on the machine outside the moving boxes of dst.

    dst is the 960x720 base frame; src may be any size. SIFT matches give a first guess that survives big
    moves and other sizes. ECC refines it on every machine pixel (20 SIFT inliers alone read a 4.5 % narrower
    calfRaise machine as 13 %), but ECC also follows a big moving bar (it read a still barbellBenchPress rack
    as moved 125 px). So the guess, ECC on all outside pixels and ECC with the moving parts masked out all
    compete, and the one whose machine lines land closest to dst wins. Returns (2x3 matrix or None, inliers).
    """
    guess, count = _affine_sift(src, dst, boxes)
    # Same frame shape (Gemini answers 2336x1751 for 960x720): a plain studio with a bare mat gives SIFT too few
    # or wrong corners, so a uniform resize also competes; the edge score below drops it when the camera moved.
    resize = None
    if abs(src.shape[1] / src.shape[0] - SIZE[0] / SIZE[1]) < 0.005:
        resize = np.float64([[SIZE[0] / src.shape[1], 0, 0], [0, SIZE[1] / src.shape[0], 0]])
    if guess is None:
        guess = resize
    if guess is None:
        return None, count
    blur = lambda im: cv2.GaussianBlur(cv2.cvtColor(im, cv2.COLOR_BGR2GRAY), (0, 0), 2).astype(np.float32)  # noqa: E731
    outside = ((1 - _box_mask(dst.shape[:2], boxes)) * 255).astype(np.uint8)
    warped = cv2.warpAffine(src, guess, SIZE, borderMode=cv2.BORDER_REPLICATE)
    moving = cv2.dilate((cv2.absdiff(blur(dst), blur(warped)) > 20).astype(np.uint8), np.ones((31, 31), np.uint8))
    candidates = [guess] + ([resize] if resize is not None and resize is not guess else [])
    for mask in (outside, (outside * (1 - moving)).astype(np.uint8)):
        if np.count_nonzero(mask) < 20000:
            continue
        residual = np.eye(2, 3, dtype=np.float32)
        try:
            stop = (cv2.TERM_CRITERIA_EPS | cv2.TERM_CRITERIA_COUNT, 200, 1e-6)
            _, residual = cv2.findTransformECC(blur(dst), blur(warped), residual, cv2.MOTION_AFFINE, stop, mask, 5)
        except cv2.error:
            continue
        # residual maps dst pixels into warped; src -> dst is residual^-1 after guess.
        candidates.append((np.linalg.inv(np.vstack([residual, [0, 0, 1]])) @ np.vstack([guess, [0, 0, 1]]))[:2])

    def score(matrix: np.ndarray) -> tuple[float, float]:
        moved = cv2.warpAffine(src, matrix, SIZE, borderMode=cv2.BORDER_REPLICATE)
        covered = cv2.warpAffine(np.ones(SIZE[::-1], np.uint8), matrix, SIZE) > 0
        return _lech_net(dst, moved, (outside > 0) & covered)

    return min(candidates, key=score), count


def _affine_sift(src: np.ndarray, dst: np.ndarray, boxes: list[Box]) -> tuple[np.ndarray | None, int]:
    sift = cv2.SIFT_create(nfeatures=4000)
    grey = lambda im: cv2.cvtColor(im, cv2.COLOR_BGR2GRAY)  # noqa: E731
    outside = (1 - _box_mask(dst.shape[:2], boxes)) * 255
    ks, ds = sift.detectAndCompute(grey(src), None)
    kd, dd = sift.detectAndCompute(grey(dst), outside.astype(np.uint8))
    if ds is None or dd is None or len(ks) < 2 or len(kd) < 2:
        return None, 0
    pairs = cv2.BFMatcher(cv2.NORM_L2).knnMatch(ds, dd, k=2)
    good = [m for m, n in (p for p in pairs if len(p) == 2) if m.distance < 0.75 * n.distance]
    if len(good) < MIN_KHOP:
        return None, len(good)
    a = np.float32([ks[m.queryIdx].pt for m in good])
    b = np.float32([kd[m.trainIdx].pt for m in good])
    matrix, inliers = cv2.estimateAffine2D(a, b, method=cv2.RANSAC, ransacReprojThreshold=2.0)
    count = int(inliers.sum()) if inliers is not None else 0
    return (matrix if count >= MIN_KHOP else None), count


def khoa(base: np.ndarray, new: np.ndarray, boxes: list[Box], feather: int = 12) -> np.ndarray:
    """The new phase inside the moving boxes, the base everywhere else; the rim fades over `feather` px.

    The new image is first mapped onto the base frame by the affine fitted on the machine, so a Gemini answer
    that is shifted, zoomed, stretched or of another size lands at the base scale without squashing the lifter.
    """
    _check_size(base)
    matrix, count = _affine(new, base, boxes)
    if matrix is None:
        raise ValueError(f"Chỉ khớp được {count} điểm máy giữa hai ảnh: Gemini đã đổi máy hoặc góc máy, cần tạo lại.")
    new = cv2.warpAffine(new, matrix, SIZE, flags=cv2.INTER_CUBIC, borderMode=cv2.BORDER_REPLICATE)
    inside = _box_mask(base.shape[:2], boxes)
    # Distance to the box edge, measured inward: 0 at the edge, 1 once `feather` px inside.
    alpha = np.clip(cv2.distanceTransform(inside, cv2.DIST_L2, 5) / max(feather, 1), 0, 1)[..., None]
    out = np.rint(new * alpha + base * (1 - alpha)).astype(np.uint8)
    out[inside == 0] = base[inside == 0]
    return out


def kiem(base: np.ndarray, img: np.ndarray, boxes: list[Box], feather: int = 12) -> dict:
    """Frame check of a phase against its base.

    ngoai: mean grey difference outside the boxes; vien: worst rim tile where img meets the base; ti_le: machine scale of img
    against base; meo: |horizontal scale - vertical scale| (a stretched machine); dich: largest move of an image
    corner under the fitted affine, which sums shift, zoom, stretch and turn in pixels; lech_net: median px between
    the machine lines of the two images as they are.
    """
    _check_size(base)
    _check_size(img)
    diff = cv2.absdiff(cv2.cvtColor(base, cv2.COLOR_BGR2GRAY), cv2.cvtColor(img, cv2.COLOR_BGR2GRAY)).astype(np.float32)
    mask = _box_mask(base.shape[:2], boxes)
    inside = mask.astype(bool)
    ngoai = float(diff[~inside].mean()) if (~inside).any() else 0.0
    # Rim = the band where the new phase meets the base (outer edge of the union, not where two boxes touch),
    # scored per 60 px tile so one broken machine part is not averaged away by a long clean edge.
    rim = (cv2.distanceTransform(mask, cv2.DIST_L2, 5) <= feather) & inside
    tiles = []
    for y in range(0, SIZE[1], RIM_TILE):
        for x in range(0, SIZE[0], RIM_TILE):
            cell = rim[y : y + RIM_TILE, x : x + RIM_TILE]
            if cell.sum() >= RIM_TILE * 2:
                tiles.append(float(diff[y : y + RIM_TILE, x : x + RIM_TILE][cell].mean()))
    vien = max(tiles, default=0.0)
    lech_net = _lech_net(base, img, ~inside)[0]
    matrix, count = _affine(base, img, boxes)  # base -> img: how the machine moved in img
    if matrix is None:
        ti_le, meo, dich = 0.0, 1.0, float("inf")
    else:
        sx, sy = float(np.hypot(*matrix[:, 0])), float(np.hypot(*matrix[:, 1]))
        corners = np.float32([[0, 0, 1], [SIZE[0], 0, 1], [0, SIZE[1], 1], [SIZE[0], SIZE[1], 1]])
        moved = corners @ matrix.T - corners[:, :2]
        ti_le, meo, dich = (sx + sy) / 2, abs(sx - sy), float(np.hypot(*moved.T).max())
    return {
        "ngoai": round(ngoai, 2),
        "vien": round(vien, 2),
        "ti_le": round(ti_le, 4),
        "meo": round(meo, 4),
        "dich": round(dich, 2),
        "lech_net": round(lech_net, 2),
        "khop": count,
        "dat": ngoai <= NGOAI_MAX and vien <= VIEN_MAX and dich <= DICH_MAX and lech_net <= LECH_MAX,
    }


def _check_size(img: np.ndarray) -> None:
    if (img.shape[1], img.shape[0]) != SIZE:
        raise ValueError(f"Ảnh pha trong app phải {SIZE[0]}x{SIZE[1]}, nhận {img.shape[1]}x{img.shape[0]}.")


def vung_cua(name: str, path: Path = TARGETS) -> tuple[str, list[Box]]:
    """Base phase and moving boxes of an exercise; KeyError when they are not declared yet."""
    ex = json.loads(Path(path).read_text("utf-8"))["exercises"][name]
    return ex["pha_goc"], [tuple(b) for b in ex["vung_dong"]]


def _other(phase: str) -> str:
    return "contract" if phase == "stretch" else "stretch"


def main(argv: list[str] | None = None) -> int:
    p = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    sub = p.add_subparsers(dest="cmd", required=True)
    k = sub.add_parser("khoa", help="lock a redrawn phase onto the base frame and write the asset")
    k.add_argument("name")
    k.add_argument("new", type=Path)
    c = sub.add_parser("kiem", help="frame check of every exercise that declares vung_dong")
    c.add_argument("names", nargs="*")
    a = p.parse_args(argv)
    if a.cmd == "khoa":
        goc, boxes = vung_cua(a.name)
        base = cv2.imread(str(ASSETS / f"{a.name}_{goc}.png"))
        new = cv2.imread(str(a.new))
        if base is None or new is None:
            raise SystemExit(f"Không đọc được ảnh gốc hoặc ảnh mới của {a.name}.")
        dst = ASSETS / f"{a.name}_{_other(goc)}.png"
        BACKUP.mkdir(parents=True, exist_ok=True)
        if dst.exists() and not (BACKUP / dst.name).exists():
            shutil.copy2(dst, BACKUP / dst.name)  # first replacement only: keep the original
        out = khoa(base, new, boxes)
        cv2.imwrite(str(dst), out)
        print(dst.name, kiem(base, out, boxes))
        return 0
    data = json.loads(TARGETS.read_text("utf-8"))["exercises"]
    failed = 0
    for name in a.names or sorted(data):
        try:
            goc, boxes = vung_cua(name)
        except KeyError:
            print(f"{name:20s} chưa khai báo vung_dong")
            failed += 1
            continue
        base = cv2.imread(str(ASSETS / f"{name}_{goc}.png"))
        other = cv2.imread(str(ASSETS / f"{name}_{_other(goc)}.png"))
        r = kiem(base, other, boxes)
        failed += not r["dat"]
        print(
            f"{name:20s} {'ĐẠT' if r['dat'] else 'KHÔNG ĐẠT':10s} ngoai={r['ngoai']:6.2f} vien={r['vien']:6.2f}"
            f" ti_le={r['ti_le']:.4f} meo={r['meo']:.4f} dich={r['dich']:6.2f} lech_net={r['lech_net']:5.2f} khop={r['khop']}"
        )
    return 1 if failed else 0


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")  # Windows console defaults to cp1258, which lacks some Vietnamese letters
    sys.exit(main())
