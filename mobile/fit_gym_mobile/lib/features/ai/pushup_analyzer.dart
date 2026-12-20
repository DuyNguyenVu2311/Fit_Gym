import 'dart:math';

import 'pose_frame.dart';
import 'squat_analyzer.dart';

/// Side-view push-up analysis with the same counting as [SquatAnalyzer], on the
/// elbow angle: a rep starts when the elbow leaves the top (standAboveDeg),
/// counts once it bends below downBelowDeg and ends back at the top.
class PushupAnalyzer implements FormAnalyzer {
  PushupAnalyzer(this.config);

  final SquatConfig config;
  final List<PoseFrame> _frames = [];
  final List<double> _window = [];
  final List<SquatRep> _reps = [];
  @override
  SquatStatus status = SquatStatus.waiting;
  int? _lastSeenMs, _firstMs;
  double _visibilitySum = 0;
  int _accepted = 0;

  bool _down = false;
  int _leftTopMs = 0, _bottomMs = 0;
  double _minElbow = 999, _lineAtBottom = 180;
  bool _sagAtBottom = false;

  @override
  int get repCount => _reps.length;

  @override
  void add(PoseFrame frame) {
    _firstMs ??= frame.ms;
    _frames.add(frame);
    final side = _side(frame);
    if (side == null) {
      if (frame.ms - (_lastSeenMs ?? _firstMs!) >
          config.missingSeconds * 1000) {
        status = SquatStatus.notVisible;
      }
      return;
    }
    _lastSeenMs = frame.ms;
    status = SquatStatus.tracking;
    _accepted++;
    _visibilitySum += side.visibility;

    _window.add(angleDeg(side.shoulder, side.elbow, side.wrist));
    if (_window.length > config.smoothWindow) _window.removeAt(0);
    final elbow = _window.reduce((a, b) => a + b) / _window.length;

    if (elbow >= config.standAboveDeg) {
      if (_down) {
        _reps.add(
          SquatRep(
            index: _reps.length + 1,
            startMs: _leftTopMs,
            bottomMs: _bottomMs,
            endMs: frame.ms,
            values: {
              'minElbowDeg': _minElbow,
              // Each direction is judged by its own rule; the other reads straight.
              'sagLineDeg': _sagAtBottom ? _lineAtBottom : 180,
              'pikeLineDeg': _sagAtBottom ? 180 : _lineAtBottom,
            },
          ),
        );
        _down = false;
      }
      _leftTopMs = frame.ms;
      _minElbow = 999;
      return;
    }
    if (elbow < _minElbow) {
      _minElbow = elbow;
      _bottomMs = frame.ms;
      _lineAtBottom = angleDeg(side.shoulder, side.hip, side.ankle);
      _sagAtBottom = _hipBelowLine(side);
    }
    if (elbow < config.downBelowDeg) _down = true;
  }

  @override
  SquatAnalysis finish() => analyzeReps(
    config,
    _reps,
    _frames,
    _accepted == 0 ? 0 : _visibilitySum / _accepted,
  );

  /// Image y grows downward, so a sagging hip lies below the shoulder–ankle line.
  static bool _hipBelowLine(_Side s) {
    final dx = s.ankle.x - s.shoulder.x;
    if (dx.abs() < 1e-6) return false;
    final lineY =
        s.shoulder.y +
        (s.ankle.y - s.shoulder.y) * (s.hip.x - s.shoulder.x) / dx;
    return s.hip.y > lineY;
  }

  /// The body side facing the camera, if all its joints are visible enough.
  _Side? _side(PoseFrame f) {
    if (f.joints.length < 33) return null;
    _Side pick(int Function((int, int)) at) => _Side(
      f.joints[at(PoseIds.shoulder)],
      f.joints[at(PoseIds.elbow)],
      f.joints[at(PoseIds.wrist)],
      f.joints[at(PoseIds.hip)],
      f.joints[at(PoseIds.ankle)],
    );
    final left = pick((p) => p.$1), right = pick((p) => p.$2);
    final best = left.visibility >= right.visibility ? left : right;
    return best.weakest >= config.minVisibility ? best : null;
  }
}

class _Side {
  _Side(this.shoulder, this.elbow, this.wrist, this.hip, this.ankle);

  final Joint shoulder, elbow, wrist, hip, ankle;
  List<Joint> get all => [shoulder, elbow, wrist, hip, ankle];
  double get visibility =>
      all.map((j) => j.visibility).reduce((a, b) => a + b) / all.length;
  double get weakest => all.map((j) => j.visibility).reduce(min);
}
