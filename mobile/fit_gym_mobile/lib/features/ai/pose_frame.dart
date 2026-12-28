import 'dart:typed_data';

/// Downsampled in-memory camera frame kept only during the current replay session.
/// Never written to disk and never uploaded to the server.
class RecordedVideoFrame {
  const RecordedVideoFrame({
    required this.ms,
    required this.width,
    required this.height,
    required this.rgb565,
  });

  final int ms;
  final int width;
  final int height;

  /// 16-bit pixels: half the memory of BGRA, so a whole set fits.
  final Uint16List rgb565;

  Uint8List toBgra() {
    final out = Uint8List(rgb565.length * 4);
    for (var i = 0, o = 0; i < rgb565.length; i++, o += 4) {
      final v = rgb565[i];
      out[o] = (v & 0x1f) * 255 ~/ 31;
      out[o + 1] = ((v >> 5) & 0x3f) * 255 ~/ 63;
      out[o + 2] = (v >> 11) * 255 ~/ 31;
      out[o + 3] = 255;
    }
    return out;
  }
}

/// One pose landmark. x and y share one scale (multiply MediaPipe's
/// normalised x by width / height before building a frame), y points down.
class Joint {
  const Joint(this.x, this.y, this.z, this.visibility);

  final double x, y, z, visibility;

  Map<String, double> toJson() => {'x': x, 'y': y, 'z': z, 'v': visibility};

  factory Joint.fromJson(Map<String, dynamic> json) => Joint(
    (json['x'] as num).toDouble(),
    (json['y'] as num).toDouble(),
    (json['z'] as num).toDouble(),
    (json['v'] as num).toDouble(),
  );
}

/// The 33 MediaPipe pose landmarks of one camera frame.
class PoseFrame {
  const PoseFrame(this.ms, this.joints, [this.world = const []]);

  final int ms;
  final List<Joint> joints;

  /// MediaPipe world landmarks in metres around the hips (empty if absent).
  final List<Joint> world;

  Map<String, dynamic> toJson() => {
    'ms': ms,
    'j': [for (final j in joints) j.toJson()],
    if (world.isNotEmpty) 'w': [for (final j in world) j.toJson()],
  };

  factory PoseFrame.fromJson(Map<String, dynamic> json) => PoseFrame(
    json['ms'] as int,
    [
      for (final j in json['j'] as List<dynamic>)
        Joint.fromJson(j as Map<String, dynamic>),
    ],
    [
      for (final j in json['w'] as List<dynamic>? ?? [])
        Joint.fromJson(j as Map<String, dynamic>),
    ],
  );
}

/// MediaPipe landmark indices used by the form checks (left, right).
abstract final class PoseIds {
  static const shoulder = (11, 12);
  static const elbow = (13, 14);
  static const wrist = (15, 16);
  static const hip = (23, 24);
  static const knee = (25, 26);
  static const ankle = (27, 28);
  static const heel = (29, 30);
  static const footIndex = (31, 32);
}

/// Body bones (no face) as landmark index pairs.
const poseBones = [
  (11, 12), (11, 13), (13, 15), (12, 14), (14, 16), //
  (11, 23), (12, 24), (23, 24), //
  (23, 25), (25, 27), (27, 29), (29, 31), (27, 31), //
  (24, 26), (26, 28), (28, 30), (30, 32), (28, 32),
];
