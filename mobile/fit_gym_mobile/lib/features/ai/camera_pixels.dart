import 'dart:math';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:video_frames/video_frames.dart';

import 'pose_frame.dart';

/// Upright BGRA pixels, 4 bytes each.
typedef BgraImage = ({Uint8List bytes, int width, int height, int bytesPerRow});

typedef _Plane = ({Uint8List bytes, int bytesPerRow, int step});

/// The webcam already delivers upright BGRA. Android delivers YUV 4:2:0 in the
/// sensor's orientation, [rotation] degrees clockwise away from upright.
BgraImage toUprightBgra(CameraImage frame, int rotation) {
  final y = frame.planes.first;
  if (frame.planes.length == 1) {
    return (
      bytes: y.bytes,
      width: frame.width,
      height: frame.height,
      bytesPerRow: y.bytesPerRow,
    );
  }
  return _turn(
    [
      for (final p in frame.planes)
        (
          bytes: p.bytes,
          bytesPerRow: p.bytesPerRow,
          step: p.bytesPerPixel ?? 1,
        ),
    ],
    VideoPixelLayout.yuv420,
    frame.width,
    frame.height,
    rotation,
    1,
  );
}

/// A decoded video frame, upright and no larger than the pose model has use for.
BgraImage uprightVideoFrame(VideoFrame frame, int rotation) {
  final shrink = max(1, min(frame.width, frame.height) ~/ 480);
  final p = frame.planes.first;
  if (frame.layout == VideoPixelLayout.bgra &&
      rotation % 360 == 0 &&
      shrink == 1) {
    return (
      bytes: p.bytes,
      width: frame.width,
      height: frame.height,
      bytesPerRow: p.bytesPerRow,
    );
  }
  return _turn(
    [
      for (final p in frame.planes)
        (bytes: p.bytes, bytesPerRow: p.bytesPerRow, step: p.bytesPerPixel),
    ],
    frame.layout,
    frame.width,
    frame.height,
    rotation,
    shrink,
  );
}

/// Turns [rotation] degrees clockwise and keeps every [shrink]-th pixel.
BgraImage _turn(
  List<_Plane> planes,
  VideoPixelLayout layout,
  int srcW,
  int srcH,
  int rotation,
  int shrink,
) {
  final w = srcW ~/ shrink, h = srcH ~/ shrink;
  final turned = rotation % 180 != 0;
  final outW = turned ? h : w, outH = turned ? w : h;
  final out = Uint8List(outW * outH * 4);
  final first = planes.first;
  final yuv = layout == VideoPixelLayout.yuv420;
  // Byte offsets of blue and red in a one-plane pixel.
  final (blue, red) = layout == VideoPixelLayout.rgba ? (2, 0) : (0, 2);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final (dx, dy) = switch (rotation % 360) {
        90 => (h - 1 - y, x),
        180 => (w - 1 - x, h - 1 - y),
        270 => (y, w - 1 - x),
        _ => (x, y),
      };
      final sx = x * shrink, sy = y * shrink;
      final o = (dy * outW + dx) * 4;
      out[o + 3] = 255;
      final at = sy * first.bytesPerRow + sx * first.step;
      if (!yuv) {
        out[o] = first.bytes[at + blue];
        out[o + 1] = first.bytes[at + 1];
        out[o + 2] = first.bytes[at + red];
        continue;
      }
      final u = planes[1], v = planes[2];
      final luma = first.bytes[at];
      final cb = u.bytes[(sy >> 1) * u.bytesPerRow + (sx >> 1) * u.step] - 128;
      final cr = v.bytes[(sy >> 1) * v.bytesPerRow + (sx >> 1) * v.step] - 128;
      // Full-range BT.601, in 1/1024 steps.
      out[o] = (luma + ((1815 * cb) >> 10)).clamp(0, 255);
      out[o + 1] = (luma - ((352 * cb + 731 * cr) >> 10)).clamp(0, 255);
      out[o + 2] = (luma + ((1436 * cr) >> 10)).clamp(0, 255);
    }
  }
  return (bytes: out, width: outW, height: outH, bytesPerRow: outW * 4);
}

/// Drops every second item of [items].
void thinOut<T>(List<T> items) {
  var i = 0;
  items.removeWhere((_) => i++ % 2 == 1);
}

/// Size of a stored clip picture: the camera's own shape, [shortSide] on the short side,
/// so marks placed from landmarks stay on the body.
(int, int) clipSize(int width, int height, [int shortSide = 180]) =>
    width >= height
    ? ((shortSide * width / height).round(), shortSide)
    : (shortSide, (shortSide * height / width).round());

/// The pictures of one set, for the replay.
class ClipBuffer {
  ClipBuffer({this.shortSide = 180});

  final int shortSide;
  final List<RecordedVideoFrame> _items = [];

  // About a minute at 30 pictures a second; longer sets are thinned out.
  static const int _max = 1800;
  static const int _firstIntervalMs = 25;
  int _intervalMs = _firstIntervalMs, _lastMs = -9999;

  void add(BgraImage image, int ms) {
    if (ms - _lastMs < _intervalMs) return;
    final BgraImage(:bytes, :width, :height, :bytesPerRow) = image;
    if (width <= 0 || height <= 0 || bytes.length < height * bytesPerRow) {
      return;
    }
    _lastMs = ms;
    final (dstW, dstH) = clipSize(
      width,
      height,
      min(shortSide, min(width, height)),
    );
    final out = Uint16List(dstW * dstH);
    for (var y = 0; y < dstH; y++) {
      final row = (y * height ~/ dstH) * bytesPerRow;
      for (var x = 0; x < dstW; x++) {
        final si = row + (x * width ~/ dstW) * 4;
        out[y * dstW + x] =
            (bytes[si + 2] >> 3) << 11 |
            (bytes[si + 1] >> 2) << 5 |
            bytes[si] >> 3;
      }
    }
    if (_items.length >= _max) {
      // Keep the whole set at half the rate, so early reps still have pictures.
      thinOut(_items);
      _intervalMs *= 2;
    }
    _items.add(
      RecordedVideoFrame(ms: ms, width: dstW, height: dstH, rgb565: out),
    );
  }

  List<RecordedVideoFrame> take() {
    final copy = List<RecordedVideoFrame>.unmodifiable(_items);
    _items.clear();
    return copy;
  }
}
