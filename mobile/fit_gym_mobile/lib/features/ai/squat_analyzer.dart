import 'dart:math';

import 'pose_frame.dart';

/// Thresholds and rules from SQL, served by GET /api/member/exercises/{id}/ai-rules.
/// Placement and retry hints for a rules file that has none (the squat's side view).
const defaultSetupHint =
    'Đặt máy ngang hông, cách 2 đến 3 mét. Đứng nghiêng so với camera, '
    'thấy cả người từ đầu đến bàn chân, đủ sáng.';
const defaultRetryHint =
    'Chưa đếm được lần nào. Đứng nghiêng, thấy toàn thân rồi thử lại.';

class SquatConfig {
  const SquatConfig({
    required this.version,
    required this.minVisibility,
    required this.smoothWindow,
    required this.missingSeconds,
    required this.standAboveDeg,
    required this.downBelowDeg,
    required this.rules,
    this.setupHint = defaultSetupHint,
    this.retryHint = defaultRetryHint,
    this.minFaultReps = 2,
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
    setupHint: json['setupHint'] as String? ?? defaultSetupHint,
    retryHint: json['retryHint'] as String? ?? defaultRetryHint,
    minFaultReps: json['minFaultReps'] as int? ?? 2,
  );

  final String version;
  final double minVisibility, missingSeconds, standAboveDeg, downBelowDeg;
  final int smoothWindow;

  /// A per-rep fault is reported only when at least this many reps show it.
  final int minFaultReps;
  final List<SquatRule> rules;
  final String setupHint, retryHint;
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
    this.of = 'minKneeDeg',
    this.window = 1,
    this.minReps = 2,
    this.fixes = const [],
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
      of: json['of'] as String? ?? 'minKneeDeg',
      window: json['window'] as int? ?? 1,
      minReps: json['minReps'] as int? ?? 2,
      fixes: [
        for (final f in json['fixes'] as List<dynamic>? ?? const [])
          FormFix.fromJson(f as Map<String, dynamic>),
      ],
    );
  }

  /// Corrective exercises (BAI_SUA_LOI); suggestions only, added on request.
  final List<FormFix> fixes;

  final String code, name, metric, unit, advice, good;
  final double? max, min;
  final int severity;

  /// depthLossDeg only: the per-rep angle compared, how many reps are averaged
  /// at each end of the set, and the fewest reps the rule needs.
  final String of;
  final int window, minReps;

  bool passes(double value) =>
      (max == null || value <= max!) && (min == null || value >= min!);

  String get threshold =>
      max != null ? '≤ ${_fmt(max!)}$unit' : '≥ ${_fmt(min!)}$unit';
}

class FormFix {
  const FormFix({
    required this.exerciseId,
    required this.name,
    required this.sets,
    required this.reps,
    this.source = '',
  });

  factory FormFix.fromJson(Map<String, dynamic> json) => FormFix(
    exerciseId: json['exerciseId'] as int,
    name: json['name'] as String,
    sets: json['sets'] as int,
    reps: json['reps'] as int,
    source: json['source'] as String? ?? '',
  );

  final int exerciseId, sets, reps;
  final String name, source;
}

/// Đạt, Cần chỉnh, or Không đánh giá được (too few reps to see a repeated fault).
enum FormVerdict {
  pass('Đạt'),
  needsWork('Cần chỉnh'),
  unknown('Không đánh giá được');

  const FormVerdict(this.label);
  final String label;
}

String _fmt(double v) => v == v.roundToDouble()
    ? v.toInt().toString()
    : v.toStringAsFixed(v.abs() < 1 ? 3 : 1).replaceAll('.', ',');

/// Measurements of one counted rep (1-based [index]), keyed by rule metric name.
class SquatRep {
  const SquatRep({
    required this.index,
    required this.startMs,
    required this.bottomMs,
    required this.endMs,
    required this.values,
  });

  final int index, startMs, bottomMs, endMs;
  final Map<String, double> values;
  double get descentSeconds => (bottomMs - startMs) / 1000;

  double? metric(String name) =>
      name == 'descentSeconds' ? descentSeconds : values[name];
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
    this.verdict = FormVerdict.unknown,
  });

  final FormVerdict verdict;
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

/// What the live HUD shows for the latest frame.
class LiveFormTelemetry {
  const LiveFormTelemetry({
    this.kneeDeg,
    this.torsoDeg,
    this.fullBodyVisible = false,
    this.depthTargetDeg = 100,
  });

  /// Smoothed knee angle and torso lean; null when the side is not visible.
  final double? kneeDeg, torsoDeg;
  final bool fullBodyVisible;

  /// SQ-DEPTH pass.max: the knee angle a rep must reach.
  final double depthTargetDeg;

  bool get depthReached => kneeDeg != null && kneeDeg! <= depthTargetDeg;
}

/// A live form check fed one camera frame at a time (Squat, Push-up).
abstract interface class FormAnalyzer {
  SquatStatus get status;
  int get repCount;
  void add(PoseFrame frame);
  SquatAnalysis finish();
}

/// Applies [config]'s rules to counted [reps]: per-rep rules list the failing
/// reps, depthLossDeg compares the first and last reps of the set.
SquatAnalysis analyzeReps(
  SquatConfig config,
  List<SquatRep> reps,
  List<PoseFrame> frames,
  double confidence,
) {
  final faults = <SquatFault>[];
  final good = <String>[];
  for (final rule in config.rules) {
    if (rule.metric == 'depthLossDeg') {
      if (reps.length < rule.minReps) continue;
      double mean(Iterable<SquatRep> rs) =>
          rs.map((r) => r.metric(rule.of)!).reduce((a, b) => a + b) /
          rule.window;
      final loss =
          mean(reps.skip(reps.length - rule.window)) -
          mean(reps.take(rule.window));
      rule.passes(loss)
          ? good.add(rule.good)
          : faults.add(SquatFault(rule, [reps.last.index], loss));
      continue;
    }
    final failed = reps
        .where((r) => !rule.passes(r.metric(rule.metric)!))
        .toList();
    if (failed.isEmpty) {
      if (reps.isNotEmpty) good.add(rule.good);
      continue;
    }
    // One stray rep is noise, not a habit: neither reported nor praised.
    if (failed.length < config.minFaultReps) continue;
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
    reps: List.unmodifiable(reps),
    allFaults: faults,
    goodNote: good.take(2).join(' '),
    confidence: confidence,
    frames: List.unmodifiable(frames),
    version: config.version,
    verdict: reps.length < config.minFaultReps
        ? FormVerdict.unknown
        : faults.isEmpty
        ? FormVerdict.pass
        : FormVerdict.needsWork,
  );
}

/// Side-view squat analysis: smoothing, rep counting with hysteresis
/// (stand above / down below thresholds) and the rules in [SquatConfig].
class SquatAnalyzer implements FormAnalyzer {
  SquatAnalyzer(this.config);

  final SquatConfig config;
  final List<PoseFrame> _frames = [];
  final List<double> _window = [];
  final List<SquatRep> _reps = [];
  @override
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

  @override
  int get repCount => _reps.length;
  double? lastKneeDeg;

  late final double _depthTarget =
      config.rules.where((r) => r.code == 'SQ-DEPTH').firstOrNull?.max ?? 100;
  late LiveFormTelemetry telemetry = LiveFormTelemetry(
    depthTargetDeg: _depthTarget,
  );

  @override
  void add(PoseFrame frame) {
    _firstMs ??= frame.ms;
    _frames.add(frame);
    final side = _side(frame);
    if (side == null) {
      telemetry = LiveFormTelemetry(depthTargetDeg: _depthTarget);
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

    _window.add(angleDeg(side.hip, side.knee, side.ankle));
    if (_window.length > config.smoothWindow) _window.removeAt(0);
    final knee = _window.reduce((a, b) => a + b) / _window.length;
    lastKneeDeg = knee;
    final torso = _fromVertical(side.hip, side.shoulder);
    telemetry = LiveFormTelemetry(
      kneeDeg: knee,
      torsoDeg: torso,
      fullBodyVisible: true,
      depthTargetDeg: _depthTarget,
    );

    if (knee >= config.standAboveDeg) {
      if (_down) {
        _reps.add(
          SquatRep(
            index: _reps.length + 1,
            startMs: _leftStandMs,
            bottomMs: _bottomMs,
            endMs: frame.ms,
            values: {
              'minKneeDeg': _minKnee,
              'torsoAtBottomDeg': _torsoAtBottom,
              'heelRiseRatio': max(0, (_standHeelY - _minHeelY) / _bodyHeight),
            },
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

  @override
  SquatAnalysis finish() => analyzeReps(
    config,
    _reps,
    _frames,
    _accepted == 0 ? 0 : _visibilitySum / _accepted,
  );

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
double angleDeg(Joint a, Joint b, Joint c) {
  final v1 = Point(a.x - b.x, a.y - b.y), v2 = Point(c.x - b.x, c.y - b.y);
  final cos = (v1.x * v2.x + v1.y * v2.y) / (v1.magnitude * v2.magnitude);
  return acos(cos.clamp(-1.0, 1.0)) * 180 / pi;
}

/// Lean of hip→shoulder away from straight up, in degrees (side independent).
double _fromVertical(Joint hip, Joint shoulder) =>
    atan2((shoulder.x - hip.x).abs(), hip.y - shoulder.y) * 180 / pi;
