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
  const PoseFrame(this.ms, this.joints);

  final int ms;
  final List<Joint> joints;

  Map<String, dynamic> toJson() => {
    'ms': ms,
    'j': [for (final j in joints) j.toJson()],
  };

  factory PoseFrame.fromJson(Map<String, dynamic> json) =>
      PoseFrame(json['ms'] as int, [
        for (final j in json['j'] as List<dynamic>)
          Joint.fromJson(j as Map<String, dynamic>),
      ]);
}

/// MediaPipe landmark indices used by the squat check (left, right).
abstract final class PoseIds {
  static const shoulder = (11, 12);
  static const hip = (23, 24);
  static const knee = (25, 26);
  static const ankle = (27, 28);
  static const heel = (29, 30);
}
