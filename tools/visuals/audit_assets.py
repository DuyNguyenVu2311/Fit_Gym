"""Progress audit for exercise muscle renders (960x720 PNG): 3 phases for the 10 focus compounds, 2 for the other lifts, 1 for Plank.

Read-only: opens image headers, never writes into assets/.

Usage:
    python tools/visuals/audit_assets.py
    python tools/visuals/audit_assets.py --json
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
APP = ROOT / "mobile" / "fit_gym_mobile" / "assets"
PNG_SIZE = (960, 720)

# Focus compounds that get a mid-range render between stretch and contract.
THREE_PHASE = {
    "squat", "deadlift", "barbellBenchPress", "latPulldown", "pullUp",
    "barbellRow", "lunge", "pushUp", "legPress", "romanianDeadlift",
}
STATIC = {"plank"}


def phases(motion: str) -> tuple[str, ...]:
    if motion in STATIC:
        return ("contract",)
    return ("stretch", "mid", "contract") if motion in THREE_PHASE else ("stretch", "contract")


def _motions(guides: Path) -> list[str]:
    data = json.loads(guides.read_text(encoding="utf-8"))
    return sorted({x["motion"] for x in data["exercises"].values()})


def _check(folder: Path, names: list[str]) -> dict:
    ok, missing, bad = 0, [], []
    for name in names:
        path = folder / name
        if not path.is_file():
            missing.append(name)
            continue
        with Image.open(path) as img:
            size = list(img.size)
        if tuple(size) == PNG_SIZE:
            ok += 1
        else:
            bad.append({"file": name, "size": size})
    return {"ok": ok, "target": len(names), "missing": missing, "bad": bad}


# Median (R-B) of the unhighlighted figure: grey mannequins measure -9..7 on the 63 renders of 13/12/2026,
# the brown-skinned barbellBenchPress_stretch measured 14.
WARM_LIMIT = 10


def body_tint(path: Path) -> float:
    with Image.open(path) as im:
        px = list(im.convert("RGB").get_flattened_data())
    # figure = brighter than the #141518 backdrop; drop red/orange muscle highlights
    body = sorted(r - b for r, g, b in px if (r + g + b) / 3 > 60 and not (r - b > 70 and r > 120))
    return float(body[len(body) // 2]) if body else 0.0


def audit(guides: Path, visuals: Path) -> dict:
    pngs = sorted(f"{m}_{p}.png" for m in _motions(guides) for p in phases(m))
    tint = []
    for name in pngs:
        path = visuals / name
        if path.is_file() and (warm := body_tint(path)) > WARM_LIMIT:
            tint.append({"file": name, "warm": warm})
    return {"png": _check(visuals, pngs), "tint": tint}


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--guides", type=Path, default=ROOT / "docs" / "exercise-guides" / "guides.json")
    ap.add_argument("--visuals", type=Path, default=APP / "exercise_visuals")
    ap.add_argument("--json", action="store_true", help="in báo cáo dạng JSON")
    args = ap.parse_args(argv)
    report = audit(args.guides, args.visuals)
    if args.json:
        print(json.dumps(report, ensure_ascii=False, indent=2))
        return 0
    r = report["png"]
    print(f"PNG {r['ok']}/{r['target']} đạt chuẩn 960x720")
    if r["missing"]:
        print(f"  Thiếu {len(r['missing'])}: {', '.join(r['missing'])}")
    for x in r["bad"]:
        print(f"  Sai kích thước: {x['file']} {x['size'][0]}x{x['size'][1]}")
    for x in report["tint"]:
        print(f"  Thân người ngả màu (R-B={x['warm']:.0f} > {WARM_LIMIT}): {x['file']}")
    return 0


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
