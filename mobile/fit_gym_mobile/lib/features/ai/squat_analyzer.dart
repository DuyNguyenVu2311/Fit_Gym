import 'dart:math';

import 'pose_frame.dart';

/// Thresholds and rules read from assets/ai/squat_rules.json.
class SquatConfig {
  const SquatConfig({
    required this.version,
    required this.minVisibility,
    required this.smoothWindow,
    required this.missingSeconds,
    required this.standAboveDeg,
    required this.downBelowDeg,
    required this.rules,
  });

  factory SquatConfig.fromJson(Map<String, dynamic> json) => SquatConfig(
    version: json['version'] as String,
    minVisibility: (json['minVisibility'] as num).toDouble(),
    smoothWindow: json['smoothWindow'] as int,
    missingSeconds: (json['missingSeconds'] as num).toDouble(),
    standAboveDeg: (json['standAboveDeg'] as num).toDouble(),
    downBelowDeg: (json['downBelowDeg'] as num).toDouble(),
    rules: [
      for (final r in json['rules'] as List<dynamic>)
        SquatRule.fromJson(r as Map<String, dynamic>),
    ],
  );

  final String version;
  final double minVisibility, missingSeconds, standAboveDeg, downBelowDeg;
  final int smoothWindow;
  final List<SquatRule> rules;
}

class SquatRule {
  const SquatRule({
    required this.code,
    required this.name,
    required this.metric,
    required this.unit,
    this.max,
    this.min,
    required this.severity,
    required this.advice,
    required this.good,
  });

  factory SquatRule.fromJson(Map<String, dynamic> json) {
    final pass = json['pass'] as Map<String, dynamic>;
    return SquatRule(
      code: json['code'] as String,
      name: json['name'] as String,
      metric: json['metric'] as String,
      unit: json['unit'] as String? ?? '',
      max: (pass['max'] as num?)?.toDouble(),
      min: (pass['min'] as num?)?.toDouble(),
      severity: json['severity'] as int,
      advice: json['advice'] as String,
      good: json['good'] as String,
    );
  }

  final String code, name, metric, unit, advice, good;
  final double? max, min;
  final int severity;

  bool passes(double value) =>
      (max == null || value <= max!) && (min == null || value >= min!);

  String get threshold =>
      max != null ? '≤ ${_fmt(max!)}$unit' : '≥ ${_fmt(min!)}$unit';
}

String _fmt(double v) => v == v.roundToDouble()
    ? v.toInt().toString()
    : v.toStringAsFixed(v.abs() < 1 ? 3 : 1).replaceAll('.', ',');

/// Measurements of one counted rep (1-based [index]).
class SquatRep {
  const SquatRep({
    required this.index,
    required this.startMs,
    required this.bottomMs,
    required this.endMs,
    required this.minKneeDeg,
    required this.torsoAtBottomDeg,
    required this.heelRiseRatio,
  });

  final int index, startMs, bottomMs, endMs;
  final double minKneeDeg, torsoAtBottomDeg, heelRiseRatio;
  double get descentSeconds => (bottomMs - startMs) / 1000;

  double? metric(String name) => switch (name) {
    'minKneeDeg' => minKneeDeg,
    'torsoAtBottomDeg' => torsoAtBottomDeg,
    'heelRiseRatio' => heelRiseRatio,
    'descentSeconds' => descentSeconds,
    _ => null,
  };
}

class SquatFault {
  const SquatFault(this.rule, this.reps, this.worst);

  final SquatRule rule;
  final List<int> reps;
  final double worst;

  String get code => rule.code;
  String get measured => '${_fmt(worst)}${rule.unit}';
  String get sentence => '${rule.name} ở lần ${reps.join(', ')}.';
}

class SquatAnalysis {
  const SquatAnalysis({
    required this.reps,
    required this.allFaults,
    required this.goodNote,
    required this.confidence,
    required this.frames,
    required this.version,
  });

  final List<SquatRep> reps;
  final List<SquatFault> allFaults;
  final String goodNote, version;
  final double confidence;
  final List<PoseFrame> frames;

  /// At most two faults, ranked by reps affected × severity.
  List<SquatFault> get faults => allFaults.take(2).toList();

  /// Server note: at most two correction sentences.
  String get note =>
      faults.isEmpty ? goodNote : faults.map((f) => f.sentence).join(' ');
}

enum SquatStatus { waiting, tracking, notVisible }

/// Side-view squat analysis: smoothing, rep counting with hysteresis
/// (stand above / down below thresholds) and the rules in [SquatConfig].
class SquatAnalyzer {
  SquatAnalyzer(this.config);

  final SquatConfig config;
  final List<PoseFrame> _frames = [];
  final List<double> _window = [];
  final List<SquatRep> _reps = [];
  SquatStatus status = SquatStatus.waiting;
  int? _lastSeenMs, _firstMs;
  double _visibilitySum = 0;
  int _accepted = 0;

  // Rep state.
  bool _down = false;
  int _leftStandMs = 0;
  double _minKnee = 999, _torsoAtBottom = 0, _minHeelY = 999;
  int _bottomMs = 0;
  double _standHeelY = 0, _bodyHeight = 1;

  int get repCount => _reps.length;
  double? lastKneeDeg;

  void add(PoseFrame frame) {
    _firstMs ??= frame.ms;
    _frames.add(frame);
    final side = _side(frame);
    if (side == null) {
      final since = _lastSeenMs ?? _firstMs!;
      if (frame.ms - since > config.missingSeconds * 1000) {
        status = SquatStatus.notVisible;
      }
      return;
    }
    _lastSeenMs = frame.ms;
    status = SquatStatus.tracking;
    _accepted++;
    _visibilitySum += side.visibility;

    _window.add(_angle(side.hip, side.knee, side.ankle));
    if (_window.length > config.smoothWindow) _window.removeAt(0);
    final knee = _window.reduce((a, b) => a + b) / _window.length;
    lastKneeDeg = knee;
    final torso = _fromVertical(side.hip, side.shoulder);

    if (knee >= config.standAboveDeg) {
      if (_down) {
        _reps.add(
          SquatRep(
            index: _reps.length + 1,
            startMs: _leftStandMs,
            bottomMs: _bottomMs,
            endMs: frame.ms,
            minKneeDeg: _minKnee,
            torsoAtBottomDeg: _torsoAtBottom,
            heelRiseRatio: max(0, (_standHeelY - _minHeelY) / _bodyHeight),
          ),
        );
        _down = false;
      }
      _leftStandMs = frame.ms;
      _standHeelY = side.heel.y;
      _bodyHeight = max(1e-6, side.heel.y - side.shoulder.y);
      _minKnee = 999;
      _minHeelY = 999;
      return;
    }
    if (knee < _minKnee) {
      _minKnee = knee;
      _torsoAtBottom = torso;
      _bottomMs = frame.ms;
    }
    _minHeelY = min(_minHeelY, side.heel.y);
    if (knee < config.downBelowDeg) _down = true;
  }

  SquatAnalysis finish() {
    final faults = <SquatFault>[];
    final good = <String>[];
    for (final rule in config.rules) {
      if (rule.metric == 'depthLossDeg') {
        if (_reps.length < 2) continue;
        final loss = _reps.last.minKneeDeg - _reps.first.minKneeDeg;
        rule.passes(loss)
            ? good.add(rule.good)
            : faults.add(SquatFault(rule, [_reps.last.index], loss));
        continue;
      }
      final failed = _reps
          .where((r) => !rule.passes(r.metric(rule.metric)!))
          .toList();
      if (failed.isEmpty) {
        if (_reps.isNotEmpty) good.add(rule.good);
        continue;
      }
      final values = failed.map((r) => r.metric(rule.metric)!);
      faults.add(
        SquatFault(rule, [
          for (final r in failed) r.index,
        ], rule.max != null ? values.reduce(max) : values.reduce(min)),
      );
    }
    faults.sort(
      (a, b) => (b.reps.length * b.rule.severity).compareTo(
        a.reps.length * a.rule.severity,
      ),
    );
    return SquatAnalysis(
      reps: List.unmodifiable(_reps),
      allFaults: faults,
      goodNote: good.take(2).join(' '),
      confidence: _accepted == 0 ? 0 : _visibilitySum / _accepted,
      frames: List.unmodifiable(_frames),
      version: config.version,
    );
  }

  /// The body side facing the camera, if all its joints are visible enough.
  _Side? _side(PoseFrame f) {
    _Side pick(int Function((int, int)) at) => _Side(
      f.joints[at(PoseIds.shoulder)],
      f.joints[at(PoseIds.hip)],
      f.joints[at(PoseIds.knee)],
      f.joints[at(PoseIds.ankle)],
      f.joints[at(PoseIds.heel)],
    );
    if (f.joints.length < 33) return null;
    final left = pick((p) => p.$1), right = pick((p) => p.$2);
    final best = left.visibility >= right.visibility ? left : right;
    return best.weakest >= config.minVisibility ? best : null;
  }
}

class _Side {
  _Side(this.shoulder, this.hip, this.knee, this.ankle, this.heel);

  final Joint shoulder, hip, knee, ankle, heel;
  List<Joint> get all => [shoulder, hip, knee, ankle, heel];
  double get visibility =>
      all.map((j) => j.visibility).reduce((a, b) => a + b) / all.length;
  double get weakest => all.map((j) => j.visibility).reduce(min);
}

/// Angle at [b] between b→a and b→c, in degrees.
double _angle(Joint a, Joint b, Joint c) {
  final v1 = Point(a.x - b.x, a.y - b.y), v2 = Point(c.x - b.x, c.y - b.y);
  final cos = (v1.x * v2.x + v1.y * v2.y) / (v1.magnitude * v2.magnitude);
  return acos(cos.clamp(-1.0, 1.0)) * 180 / pi;
}

/// Lean of hip→shoulder away from straight up, in degrees (side independent).
double _fromVertical(Joint hip, Joint shoulder) =>
    atan2((shoulder.x - hip.x).abs(), hip.y - shoulder.y) * 180 / pi;
