"""Chạy MediaPipe Pose offline trên các video bài tập (Squat / Push-up) và xuất ai_eval.csv
cùng định dạng với app Flutter để chấm bằng tools/ai_eval/cham_diem.py.

Đây là bộ chấm rút gọn để thử nhanh ngưỡng. Từ luat-1.3 nó không còn chấm giống app (app bỏ qua góc lệch
dưới 5°, đòi đứng đủ 150 ms, bỏ khung xương nằm ngang, không chấm nhịp khi mất dấu, đo gót suốt lúc ngồi thấp).
Số liệu chính thức lấy từ app: BaoCao/MinhChung_CuoiKy/danh_gia_squat_2712/.

Yêu cầu môi trường riêng:
    pip install opencv-python mediapipe

Cách dùng:
    python tools/ai_eval/eval_video.py --bai squat --videos-dir tools/ai_eval/videos_squat --out tools/ai_eval/ai_eval_squat_vong1.csv
    python tools/ai_eval/eval_video.py --bai pushup --videos-dir tools/ai_eval/videos_pushup --out tools/ai_eval/ai_eval_pushup_vong1.csv
"""

from __future__ import annotations

import argparse
import csv
import json
import math
import platform
from pathlib import Path
from statistics import median

ROOT = Path(__file__).resolve().parents[2]
# Copies of the SQL rules (GET /api/member/exercises/{id}/ai-rules); TrainingFunctionalTests fails when they drift.
SQUAT_RULES_PATH = ROOT / "tools" / "ai_eval" / "luat" / "squat_rules.json"
PUSHUP_RULES_PATH = ROOT / "tools" / "ai_eval" / "luat" / "pushup_rules.json"


def angle_deg(a: tuple[float, float], b: tuple[float, float], c: tuple[float, float]) -> float:
    v1 = (a[0] - b[0], a[1] - b[1])
    v2 = (c[0] - b[0], c[1] - b[1])
    n1 = math.hypot(*v1)
    n2 = math.hypot(*v2)
    if n1 == 0 or n2 == 0:
        return 180.0
    cos_a = max(-1.0, min(1.0, (v1[0] * v2[0] + v1[1] * v2[1]) / (n1 * n2)))
    return math.degrees(math.acos(cos_a))


def torso_lean_deg(shoulder: tuple[float, float], hip: tuple[float, float]) -> float:
    dx = abs(shoulder[0] - hip[0])
    dy = abs(hip[1] - shoulder[1])
    if dy == 0:
        return 90.0
    return math.degrees(math.atan2(dx, dy))


def heel_over_toe(f: dict) -> float:
    """Gót cao hơn mũi chân bao nhiêu, tính theo chiều dài chân (như app, luat-1.3)."""
    leg = math.dist(f["hip"], f["knee"]) + math.dist(f["knee"], f["ankle"])
    return (f["toe"][1] - f["heel"][1]) / max(leg, 1e-6)


def shin_lean_deg(f: dict) -> float:
    """Ống chân ngả về phía mũi chân bao nhiêu độ. Từ luat-1.4 gót chỉ tính là nhấc khi ống chân cũng ngả nhiều."""
    forward = 1 if f["toe"][0] >= f["heel"][0] else -1
    return math.degrees(math.atan2((f["knee"][0] - f["ankle"][0]) * forward, f["ankle"][1] - f["knee"][1]))


def _rule_map(rules: dict) -> dict[str, dict]:
    return {r["code"]: r for r in rules.get("rules", []) if isinstance(r, dict) and "code" in r}


def _rule_limit(rmap: dict[str, dict], code: str, key: str, default: float) -> float:
    pass_cfg = rmap.get(code, {}).get("pass", {})
    if key in pass_cfg and pass_cfg[key] is not None:
        return float(pass_cfg[key])
    return default


def analyze_squat_frames(frames: list[dict], rules: dict) -> dict:
    rmap = _rule_map(rules)
    stand = float(rules.get("standAboveDeg", rules.get("standKneeDeg", 150)))
    bottom_enter = float(rules.get("downBelowDeg", rules.get("bottomKneeDeg", 140)))
    depth_max = _rule_limit(rmap, "SQ-DEPTH", "max", float(rules.get("depthMaxKneeDeg", 115)))
    torso_max = _rule_limit(rmap, "SQ-TORSO", "max", float(rules.get("torsoMaxLeanDeg", 50)))
    heel_max = _rule_limit(rmap, "SQ-HEEL", "max", float(rules.get("heelMaxRise", 0.12)))
    shin_max = _rule_limit(rmap, "SQ-KNEE-FORWARD", "max", 30.0)
    tempo_min_ms = _rule_limit(rmap, "SQ-TEMPO", "min", float(rules.get("tempoMinDescentMs", 800)) / 1000.0) * 1000.0
    fatigue_rule = rmap.get("SQ-FATIGUE", {})
    fatigue_delta = _rule_limit(rmap, "SQ-FATIGUE", "max", float(rules.get("fatigueDepthDeltaDeg", 15)))
    fatigue_min_reps = int(fatigue_rule.get("minReps", 6))
    fatigue_window = int(fatigue_rule.get("window", 2))

    state = "up"
    descent_start = 0
    bottom_ms = 0
    min_knee = 180.0
    max_torso = 0.0
    max_shin = 0.0
    feet: list[float] = []
    feet_standing: list[float] = []
    heel_rise = 0.0
    reps = []
    counts = {"SQ-DEPTH": 0, "SQ-TORSO": 0, "SQ-HEEL": 0, "SQ-TEMPO": 0, "SQ-FATIGUE": 0}

    standing: list[tuple[int, float]] = []
    for f in frames:
        knee = angle_deg(f["hip"], f["knee"], f["ankle"])
        torso = torso_lean_deg(f["shoulder"], f["hip"])
        feet = feet[-4:] + [heel_over_toe(f)]
        if knee >= stand:
            feet_standing = feet_standing[-14:] + [feet[-1]]

        if state == "up":
            standing = [s for s in standing if f["ms"] - s[0] <= 1500] + [(f["ms"], knee)]
            if knee < stand - 10:
                state = "down"
                # Như app: bấm giờ từ lúc gối rời góc đứng, không phải từ lúc đã gập tới ngưỡng.
                level = max(k for _, k in standing) - 5
                descent_start = next(ms for ms, k in reversed(standing) if k >= level)
                standing = []
                bottom_ms = f["ms"]
                min_knee = knee
                max_torso = torso
                max_shin = 0.0
                heel_rise = median(feet) - median(feet_standing or feet)
        else:
            if knee < min_knee:
                min_knee = knee
                bottom_ms = f["ms"]
                heel_rise = median(feet) - median(feet_standing or feet)
            max_torso = max(max_torso, torso)
            max_shin = max(max_shin, shin_lean_deg(f))
            if knee >= stand:
                if min_knee < bottom_enter:
                    descent_ms = max(0, bottom_ms - descent_start)
                    if min_knee > depth_max:
                        counts["SQ-DEPTH"] += 1
                    if max_torso > torso_max:
                        counts["SQ-TORSO"] += 1
                    if heel_rise > heel_max and max_shin > shin_max:
                        counts["SQ-HEEL"] += 1
                    if descent_ms < tempo_min_ms:
                        counts["SQ-TEMPO"] += 1
                    reps.append(min_knee)
                state = "up"

    if len(reps) >= fatigue_min_reps:
        w = max(1, min(fatigue_window, len(reps) // 2))
        first_avg = sum(reps[:w]) / w
        last_avg = sum(reps[-w:]) / w
        if last_avg - first_avg >= fatigue_delta:
            counts["SQ-FATIGUE"] = 1

    return {"soLanApp": len(reps), **counts}


def analyze_pushup_frames(frames: list[dict], rules: dict) -> dict:
    rmap = _rule_map(rules)
    top_deg = float(rules.get("standAboveDeg", rules.get("topElbowDeg", 155)))
    bottom_enter = float(rules.get("downBelowDeg", rules.get("bottomElbowDeg", 110)))
    depth_max = _rule_limit(rmap, "PU-DEPTH", "max", float(rules.get("depthMaxElbowDeg", 100)))
    sag_min = _rule_limit(rmap, "PU-SAG", "min", float(rules.get("bodyLineMinDeg", 160)))
    pike_min = _rule_limit(rmap, "PU-PIKE", "min", float(rules.get("bodyLineMinDeg", 160)))
    tempo_min_ms = _rule_limit(rmap, "PU-TEMPO", "min", float(rules.get("tempoMinDescentMs", 700)) / 1000.0) * 1000.0
    fatigue_rule = rmap.get("PU-FATIGUE", {})
    fatigue_delta = _rule_limit(rmap, "PU-FATIGUE", "max", float(rules.get("fatigueDepthDeltaDeg", 12)))
    fatigue_min_reps = int(fatigue_rule.get("minReps", 6))
    fatigue_window = int(fatigue_rule.get("window", 2))

    state = "up"
    descent_start = 0
    bottom_ms = 0
    min_elbow = 180.0
    sag_hit = False
    pike_hit = False
    reps = []
    counts = {"PU-DEPTH": 0, "PU-SAG": 0, "PU-PIKE": 0, "PU-TEMPO": 0, "PU-FATIGUE": 0}

    for f in frames:
        elbow = angle_deg(f["shoulder"], f["elbow"], f["wrist"])
        body_deg = angle_deg(f["shoulder"], f["hip"], f["ankle"])
        # Trong toa do anh (y tang xuong duoi): hip.y > duong noi shoulder-ankle la vong lung (sag).
        s_x, s_y = f["shoulder"]
        a_x, a_y = f["ankle"]
        h_x, h_y = f["hip"]
        t = (h_x - s_x) / (a_x - s_x) if abs(a_x - s_x) > 1e-5 else 0.5
        line_y = s_y + t * (a_y - s_y)
        is_sag = body_deg < sag_min and h_y > line_y
        is_pike = body_deg < pike_min and h_y < line_y

        if state == "up":
            if elbow < top_deg - 10:
                state = "down"
                descent_start = f["ms"]
                bottom_ms = f["ms"]
                min_elbow = elbow
                sag_hit = is_sag
                pike_hit = is_pike
        else:
            if elbow < min_elbow:
                min_elbow = elbow
                bottom_ms = f["ms"]
            sag_hit = sag_hit or is_sag
            pike_hit = pike_hit or is_pike
            if elbow >= top_deg:
                if min_elbow < bottom_enter:
                    descent_ms = max(0, bottom_ms - descent_start)
                    if min_elbow > depth_max:
                        counts["PU-DEPTH"] += 1
                    if sag_hit:
                        counts["PU-SAG"] += 1
                    if pike_hit:
                        counts["PU-PIKE"] += 1
                    if descent_ms < tempo_min_ms:
                        counts["PU-TEMPO"] += 1
                    reps.append(min_elbow)
                state = "up"

    if len(reps) >= fatigue_min_reps:
        w = max(1, min(fatigue_window, len(reps) // 2))
        first_avg = sum(reps[:w]) / w
        last_avg = sum(reps[-w:]) / w
        if last_avg - first_avg >= fatigue_delta:
            counts["PU-FATIGUE"] = 1

    return {"soLanApp": len(reps), **counts}


MODEL_URL = (
    "https://storage.googleapis.com/mediapipe-models/pose_landmarker/"
    "pose_landmarker_lite/float16/latest/pose_landmarker_lite.task"
)
DEFAULT_MODEL_PATH = ROOT / ".venv-ai-eval" / "pose_landmarker_lite.task"

# BlazePose 33-landmark indices: shoulder, elbow, wrist, hip, knee, ankle, heel, toe
LEFT_IDS = (11, 13, 15, 23, 25, 27, 29, 31)
RIGHT_IDS = (12, 14, 16, 24, 26, 28, 30, 32)


def ensure_model(model_path: Path) -> Path:
    if model_path.exists():
        return model_path
    import urllib.request

    model_path.parent.mkdir(parents=True, exist_ok=True)
    print(f"Đang tải mô hình MediaPipe Pose Landmarker về {model_path} ...")
    urllib.request.urlretrieve(MODEL_URL, model_path)
    return model_path


def _xy(p, aspect: float) -> tuple[float, float]:
    # MediaPipe scales x by width and y by height; without the aspect ratio every angle is wrong (same as pose_source.dart).
    return (p.x * aspect, p.y)


def extract_pose_frames(video_path: Path, model_path: Path = DEFAULT_MODEL_PATH) -> tuple[list[dict], float, float]:
    try:
        import cv2  # type: ignore
        import mediapipe as mp  # type: ignore
    except ImportError as exc:
        raise SystemExit(
            f"Thiếu thư viện ({exc}). Chạy bằng venv riêng: .\\.venv-ai-eval\\Scripts\\python.exe tools/ai_eval/eval_video.py ..."
        )

    cap = cv2.VideoCapture(str(video_path))
    if not cap.isOpened():
        raise SystemExit(f"Không mở được video: {video_path}")
    fps = cap.get(cv2.CAP_PROP_FPS) or 30.0
    resolved_model = ensure_model(model_path)

    base_options = mp.tasks.BaseOptions(model_asset_path=str(resolved_model))
    options = mp.tasks.vision.PoseLandmarkerOptions(
        base_options=base_options,
        running_mode=mp.tasks.vision.RunningMode.VIDEO,
        min_pose_detection_confidence=0.5,
        min_tracking_confidence=0.5,
    )
    frames: list[dict] = []
    confs: list[float] = []
    idx = 0
    with mp.tasks.vision.PoseLandmarker.create_from_options(options) as landmarker:
        try:
            while True:
                ok, bgr = cap.read()
                if not ok:
                    break
                rgb = cv2.cvtColor(bgr, cv2.COLOR_BGR2RGB)
                mp_img = mp.Image(image_format=mp.ImageFormat.SRGB, data=rgb)
                ts_ms = round(idx * 1000.0 / fps)
                res = landmarker.detect_for_video(mp_img, ts_ms)
                if res.pose_landmarks:
                    lm = res.pose_landmarks[0]
                    aspect = bgr.shape[1] / bgr.shape[0]
                    l_vis = sum((lm[i].visibility or 0.0) for i in LEFT_IDS) / len(LEFT_IDS)
                    r_vis = sum((lm[i].visibility or 0.0) for i in RIGHT_IDS) / len(RIGHT_IDS)
                    ids = LEFT_IDS if l_vis >= r_vis else RIGHT_IDS
                    confs.append(max(l_vis, r_vis))
                    frames.append({
                        "ms": ts_ms,
                        "shoulder": _xy(lm[ids[0]], aspect),
                        "elbow": _xy(lm[ids[1]], aspect),
                        "wrist": _xy(lm[ids[2]], aspect),
                        "hip": _xy(lm[ids[3]], aspect),
                        "knee": _xy(lm[ids[4]], aspect),
                        "ankle": _xy(lm[ids[5]], aspect),
                        "heel": _xy(lm[ids[6]], aspect),
                        "toe": _xy(lm[ids[7]], aspect),
                    })
                idx += 1
        finally:
            cap.release()

    avg_conf = sum(confs) / len(confs) if confs else 0.0
    return frames, fps, avg_conf


def main() -> None:
    p = argparse.ArgumentParser(description="Chạy chấm video offline cho Squat / Push-up")
    p.add_argument("--bai", choices=["squat", "pushup"], required=True)
    p.add_argument("--videos-dir", type=Path, required=True)
    p.add_argument("--out", type=Path, required=True)
    p.add_argument("--summary", action="store_true", help="In bảng tóm tắt số lần và mã lỗi từng video")
    args = p.parse_args()

    rules_path = SQUAT_RULES_PATH if args.bai == "squat" else PUSHUP_RULES_PATH
    rules = json.loads(rules_path.read_text(encoding="utf-8")) if rules_path.exists() else {}
    videos = sorted(
        [f for f in args.videos_dir.iterdir() if f.suffix.lower() in {".mp4", ".mov", ".avi", ".mkv"}]
    )
    if not videos:
        raise SystemExit(f"Không tìm thấy video nào trong {args.videos_dir}")

    fault_cols = (
        ["SQ-DEPTH", "SQ-TORSO", "SQ-HEEL", "SQ-TEMPO", "SQ-FATIGUE"]
        if args.bai == "squat"
        else ["PU-DEPTH", "PU-SAG", "PU-PIKE", "PU-TEMPO", "PU-FATIGUE"]
    )
    fieldnames = ["hiep", "video", "soLanDemTay", "soLanApp", *fault_cols, "doTinCay", "fps", "may"]
    rows = []
    host = platform.node() or "offline-pc"
    for idx, vp in enumerate(videos, 1):
        frames, fps, avg_conf = extract_pose_frames(vp)
        res = analyze_squat_frames(frames, rules) if args.bai == "squat" else analyze_pushup_frames(frames, rules)
        rows.append({
            "hiep": idx,
            "video": vp.name,
            "soLanDemTay": "",
            "soLanApp": res["soLanApp"],
            **{c: res[c] for c in fault_cols},
            "doTinCay": f"{avg_conf:.3f}",
            "fps": f"{fps:.1f}",
            "may": host,
        })
        print(f"[{idx}/{len(videos)}] {vp.name}: reps={res['soLanApp']}, conf={avg_conf:.3f}, fps={fps:.1f}")
        if args.summary:
            hits = ", ".join(f"{c}={res[c]}" for c in fault_cols if res[c] > 0) or "không lỗi"
            print(f"    -> {hits}")

    args.out.parent.mkdir(parents=True, exist_ok=True)
    with open(args.out, "w", encoding="utf-8-sig", newline="") as f:
        w = csv.DictWriter(f, fieldnames=fieldnames)
        w.writeheader()
        w.writerows(rows)
    print(f"OK: đã ghi {len(rows)} hiệp vào {args.out}")


if __name__ == "__main__":
    main()
