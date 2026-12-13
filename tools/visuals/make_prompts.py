"""Build Gemini image prompts from phase_targets.json: one multi-panel sheet per exercise, all phases in one image.

One image per exercise keeps the mannequin, camera and equipment identical across phases;
split_sheet.py then cuts the panels into <motion>_<phase>.png.

Usage:
    python tools/visuals/make_prompts.py row            # print one prompt
    python tools/visuals/make_prompts.py --all > out.md  # every exercise
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
TARGETS = json.loads((HERE / "phase_targets.json").read_text(encoding="utf-8"))["exercises"]
MUSCLES = json.loads((ROOT / "docs" / "exercise-guides" / "guides.json").read_text(encoding="utf-8"))["muscles"]

STYLE = (
    "Style lock (identical in every panel): photorealistic 3D anatomical render of a smooth matte neutral grey "
    "(#9A9A9A) muscular mannequin, smooth featureless modest mannequin pelvis with strictly zero genitalia, "
    "dark charcoal studio background #141518, matte black rubber floor mat, soft even top light, no glow, no bloom. "
    "Only the listed muscles are coloured: primary muscles matte crimson red #D32F2F, secondary muscles matte amber "
    "orange #F57C00, every other muscle stays grey. No text, no labels, no numbers, no arrows, no watermark."
)


def _latin(keys: list[str], parts: dict[str, str]) -> str:
    return ", ".join(f"{MUSCLES[k]['latin']} ({parts[k]})" if k in parts else MUSCLES[k]["latin"] for k in keys)


def sheet_prompt(motion: str) -> str:
    t = TARGETS[motion]
    parts = t.get("parts", {})
    n = len(t["pose"])
    # 3 panels side by side come back as narrow portrait cells, so 3 phases use a 4:3 2x2 grid instead.
    layout = (
        "Create ONE 4:3 image laid out as a 2x2 grid of 4 equal 4:3 panels separated by thin solid black gaps. "
        "The bottom-right panel repeats panel 1 exactly."
        if n == 3
        else f"Create ONE image: a horizontal sheet of {n} equal panels side by side, each panel 4:3, "
        "separated by a thin solid black vertical gap."
    )
    where = ["top-left", "top-right", "bottom-left"] if n == 3 else [f"{i} from left" for i in ("first", "second")]
    lines = [
        layout,
        "Every panel shows the SAME mannequin, the SAME equipment and the SAME locked camera "
        "(identical position, angle, focal length, framing and mannequin size). Only the moving limbs change between panels.",
        STYLE,
        f"Exercise: {t['name']}. Equipment: {t['equipment']}.",
        f"Camera: {t['camera']}. The mannequin fills about 80% of the panel height.",
        "Fixed in every panel: " + "; ".join(t["fixed"]) + ".",
        f"Primary muscles (crimson red): {_latin(t['primary'], parts)}.",
    ]
    if t["secondary"]:
        lines.append(f"Secondary muscles (amber orange): {_latin(t['secondary'], parts)}.")
    if parts:
        lines.append("Where a muscle names a head, only that head is coloured; the parts not named stay grey.")
    if t["side"] != "both":
        rest = "left" if t["side"] == "right" else "right"
        lines.append(f"Only the {t['side']}-side muscles are coloured; the matching muscles on the {rest} side stay grey.")
    for i, ((phase, pose), pos) in enumerate(zip(t["pose"].items(), where), 1):
        lines.append(f"Panel {i} ({phase}), {pos}: {pose}.")
    return "\n".join(lines)


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("motion", nargs="?")
    ap.add_argument("--all", action="store_true")
    args = ap.parse_args(argv)
    sys.stdout.reconfigure(encoding="utf-8")
    motions = list(TARGETS) if args.all else [args.motion]
    for m in motions:
        print(f"### {m}\n\n```text\n{sheet_prompt(m)}\n```\n" if args.all else sheet_prompt(m))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
