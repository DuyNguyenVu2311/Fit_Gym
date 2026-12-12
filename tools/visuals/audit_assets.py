"""Progress audit for exercise visuals: 2 PNG (960x720) and 1 animated WebP (4:3) per motion in guides.json.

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
MAX_WEBP_KB = 1800


def _motions(guides: Path) -> list[str]:
    data = json.loads(guides.read_text(encoding="utf-8"))
    return sorted({x["motion"] for x in data["exercises"].values()})


def _check(folder: Path, names: list[str], fits) -> dict:
    ok, missing, bad, oversize = 0, [], [], []
    for name in names:
        path = folder / name
        if not path.is_file():
            missing.append(name)
            continue
        with Image.open(path) as img:
            size = list(img.size)
        kb = path.stat().st_size / 1024
        if kb > MAX_WEBP_KB and name.endswith(".webp"):
            oversize.append({"file": name, "kb": round(kb)})
        if fits(*size):
            ok += 1
        else:
            bad.append({"file": name, "size": size})
    return {"ok": ok, "target": len(names), "missing": missing, "bad": bad, "oversize": oversize}


def audit(guides: Path, visuals: Path, motions_dir: Path) -> dict:
    motions = _motions(guides)
    pngs = sorted(f"{m}_{p}.png" for m in motions for p in ("stretch", "contract"))
    return {
        "png": _check(visuals, pngs, lambda w, h: (w, h) == PNG_SIZE),
        "webp": _check(motions_dir, [f"{m}.webp" for m in motions], lambda w, h: w * 3 == h * 4),
    }


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--guides", type=Path, default=ROOT / "docs" / "exercise-guides" / "guides.json")
    ap.add_argument("--visuals", type=Path, default=APP / "exercise_visuals")
    ap.add_argument("--motions", type=Path, default=APP / "exercise_motions")
    ap.add_argument("--json", action="store_true", help="in báo cáo dạng JSON")
    args = ap.parse_args(argv)
    report = audit(args.guides, args.visuals, args.motions)
    if args.json:
        print(json.dumps(report, ensure_ascii=False, indent=2))
        return 0
    for label, key, rule in (("PNG", "png", "960x720"), ("WebP", "webp", "4:3")):
        r = report[key]
        print(f"{label} {r['ok']}/{r['target']} đạt chuẩn {rule}")
        if r["missing"]:
            print(f"  Thiếu {len(r['missing'])}: {', '.join(r['missing'])}")
        for x in r["bad"]:
            print(f"  Sai kích thước: {x['file']} {x['size'][0]}x{x['size'][1]}")
        for x in r["oversize"]:
            print(f"  Cảnh báo dung lượng: {x['file']} {x['kb']} KB > {MAX_WEBP_KB} KB")
    return 0


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
