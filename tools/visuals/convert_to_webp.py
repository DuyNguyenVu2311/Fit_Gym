"""Convert a Gemini Veo MP4 exercise clip into a looping 4:3 animated WebP for Flutter Image.asset.

Usage:
    python tools/visuals/convert_to_webp.py tools/visuals/raw/legExtension.mp4 mobile/fit_gym_mobile/assets/exercise_motions/legExtension.webp
    python tools/visuals/convert_to_webp.py input.mp4 output.webp --width 640 --fps 18 --quality 78 --pingpong
"""

from __future__ import annotations

import argparse
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path
from PIL import Image


def find_ffmpeg() -> str:
    exe = shutil.which("ffmpeg")
    if exe:
        return exe
    try:
        import imageio_ffmpeg  # type: ignore

        return imageio_ffmpeg.get_ffmpeg_exe()
    except Exception:
        raise SystemExit(
            "Không tìm thấy ffmpeg. Cài nhanh bằng: pip install imageio-ffmpeg"
        )


def center_crop_4_3(
    img: Image.Image,
    width: int,
    shift_x: int = 0,
    zoom: float = 1.0,
) -> Image.Image:
    target_h = round(width * 3 / 4)
    w, h = img.size
    target_ratio = 4 / 3
    cur_ratio = w / h
    if cur_ratio > target_ratio:
        new_w = round(h * target_ratio / zoom)
        new_h = round(h / zoom)
    else:
        new_w = round(w / zoom)
        new_h = round(w / target_ratio / zoom)
    left = max(0, min(w - new_w, (w - new_w) // 2 + shift_x))
    top = max(0, min(h - new_h, (h - new_h) // 2))
    img = img.crop((left, top, left + new_w, top + new_h))
    return img.resize((width, target_h), Image.Resampling.LANCZOS)


def convert(
    src: Path,
    dst: Path,
    width: int = 640,
    fps: int = 18,
    quality: int = 78,
    max_seconds: float = 5.0,
    pingpong: bool = False,
    shift_x: int = 0,
    zoom: float = 1.0,
) -> dict:
    if not src.exists():
        raise SystemExit(f"Không thấy file nguồn: {src}")
    ffmpeg = find_ffmpeg()
    dst.parent.mkdir(parents=True, exist_ok=True)

    with tempfile.TemporaryDirectory() as tmp:
        pattern = str(Path(tmp) / "frame_%04d.png")
        cmd = [
            ffmpeg,
            "-y",
            "-i",
            str(src),
            "-t",
            str(max_seconds),
            "-vf",
            f"fps={fps}",
            pattern,
        ]
        proc = subprocess.run(cmd, capture_output=True, text=True)
        if proc.returncode != 0:
            raise SystemExit(f"ffmpeg lỗi:\n{proc.stderr}")

        frame_paths = sorted(Path(tmp).glob("frame_*.png"))
        if not frame_paths:
            raise SystemExit("Không tách được khung hình nào từ video.")

        frames = [
            center_crop_4_3(Image.open(p).convert("RGB"), width, shift_x=shift_x, zoom=zoom)
            for p in frame_paths
        ]
        if pingpong and len(frames) > 2:
            frames = frames + frames[-2:0:-1]

        duration_ms = round(1000 / fps)
        frames[0].save(
            dst,
            format="WEBP",
            save_all=True,
            append_images=frames[1:],
            duration=duration_ms,
            loop=0,
            quality=quality,
            method=4,
        )

    size_kb = os.path.getsize(dst) / 1024
    return {
        "output": str(dst),
        "frames": len(frames),
        "size_kb": round(size_kb, 1),
        "dimensions": f"{width}x{round(width * 3 / 4)}",
        "fps": fps,
    }


def main() -> None:
    p = argparse.ArgumentParser(description="Chuyển MP4 Veo sang WebP động 4:3 cho Flutter")
    p.add_argument("src", type=Path)
    p.add_argument("dst", type=Path)
    p.add_argument("--width", type=int, default=640)
    p.add_argument("--fps", type=int, default=18)
    p.add_argument("--quality", type=int, default=78)
    p.add_argument("--max-seconds", type=float, default=5.0)
    p.add_argument("--pingpong", action="store_true", help="Nối ngược cuối về đầu nếu video chỉ quay 1 chiều")
    p.add_argument("--shift-x", type=int, default=0, help="Dịch khung cắt 4:3 theo trục X (âm = sang trái, dương = sang phải)")
    p.add_argument("--zoom", type=float, default=1.0, help="Phóng nhẹ khung cắt (>=1.0) để cắt sát chủ thể và loại bỏ logo góc")
    args = p.parse_args()
    info = convert(
        args.src,
        args.dst,
        width=args.width,
        fps=args.fps,
        quality=args.quality,
        max_seconds=args.max_seconds,
        pingpong=args.pingpong,
        shift_x=args.shift_x,
        zoom=args.zoom,
    )
    print(f"OK: {info['output']} | {info['dimensions']} | {info['frames']} frames @ {info['fps']} fps | {info['size_kb']} KB")


if __name__ == "__main__":
    main()
