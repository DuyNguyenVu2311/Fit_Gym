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
    this.recordedFrames = const [],
  });

  final FormVerdict verdict;
  final List<SquatRep> reps;
  final List<SquatFault> allFaults;
  final String goodNote, version;
  final double confidence;
  final List<PoseFrame> frames;

  /// In-memory downsampled frames captured during the set for real-clip rep replay.
  final List<RecordedVideoFrame> recordedFrames;

  SquatAnalysis withRecordedFrames(List<RecordedVideoFrame> clips) =>
      SquatAnalysis(
        reps: reps,
        allFaults: allFaults,
        goodNote: goodNote,
        confidence: confidence,
        frames: frames,
        version: version,
        verdict: verdict,
        recordedFrames: clips,
      );

  /// Faults affecting a specific 1-based [repIndex].
  List<SquatFault> faultsForRep(int repIndex) => [
    for (final f in allFaults)
      if (f.reps.contains(repIndex)) f,
  ];

  /// At most two faults, ranked by reps affected × severity.
  List<SquatFault> get faults => allFaults.take(2).toList();

  /// Server note: at most two correction sentences.
  String get note =>
      faults.isEmpty ? goodNote : faults.map((f) => f.sentence).join(' ');
}

/// Camera viewing angle inferred automatically from shoulder width vs torso height.
enum PoseViewAngle { side, diagonal45, front }

/// Classifies whether the athlete is standing side-on, ~45 degrees, or facing the camera.
PoseViewAngle detectPoseViewAngle(PoseFrame frame) {
  if (frame.joints.length < 25) return PoseViewAngle.side;
  final sL = frame.joints[11];
  final sR = frame.joints[12];
  final hL = frame.joints[23];
  final hR = frame.joints[24];
  final torsoH = max(
    1e-4,
    ((hL.y + hR.y) / 2 - (sL.y + sR.y) / 2).abs(),
  );
  final shoulderDx = (sL.x - sR.x).abs();
  final ratio = shoulderDx / torsoH;
  if (ratio < 0.30) return PoseViewAngle.side;
  if (ratio < 0.62) return PoseViewAngle.diagonal45;
  return PoseViewAngle.front;
}

/// Short Vietnamese label for UI tables so raw codes like SQ-HEEL are never shown.
String shortFaultLabel(SquatRule rule) => switch (rule.code) {
  'SQ-DEPTH' => 'Chưa đủ sâu',
  'SQ-TORSO' => 'Đổ thân trước',
  'SQ-HEEL' => 'Nhón gót',
  'SQ-TEMPO' => 'Xuống nhanh',
  'SQ-FATIGUE' => 'Mỏi cuối hiệp',
  'SQ-KNEE-FORWARD' => 'Gối quá mũi',
  'SQ-STANCE' => 'Chân hẹp',
  'SQ-VALGUS' => 'Gối chụm trong',
  'PU-DEPTH' => 'Xuống nông',
  'PU-SAG' => 'Võng lưng',
  'PU-PIKE' => 'Đẩy mông cao',
  'PU-TEMPO' => 'Hạ nhanh',
  'PU-FATIGUE' => 'Mỏi cuối hiệp',
  _ => rule.name,
};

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
    final measured = [
      for (final r in reps)
        if (r.metric(rule.metric) != null) r,
    ];
    if (measured.isEmpty) continue;
    final failed = measured
        .where((r) => !rule.passes(r.metric(rule.metric)!))
        .toList();
    if (failed.isEmpty) {
      good.add(rule.good);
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
  int? _descentStartMs;
  double _minKnee = 999, _torsoAtBottom = 0, _maxSustainedHeelRise = 0;
  double _prevHeelRise = 0;
  double? _maxKneeOverToe, _stanceAtBottom, _valgusAtBottom;
  int _bottomMs = 0;
  double _standHeelY = 0, _bodyHeight = 1;
  bool _calibrated = false;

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

    final view = detectPoseViewAngle(frame);
    final descentTrigger = config.standAboveDeg - 10;

    if (knee >= config.standAboveDeg) {
      if (_down) {
        final values = <String, double>{
          'minKneeDeg': _minKnee,
          if (view != PoseViewAngle.front) 'torsoAtBottomDeg': _torsoAtBottom,
          if (view != PoseViewAngle.front) 'heelRiseRatio': _maxSustainedHeelRise,
          'kneeOverToeRatio': ?_maxKneeOverToe,
          'stanceWidthRatio': ?_stanceAtBottom,
          'kneeValgusRatio': ?_valgusAtBottom,
        };
        _reps.add(
          SquatRep(
            index: _reps.length + 1,
            startMs: _descentStartMs ?? _bottomMs,
            bottomMs: _bottomMs,
            endMs: frame.ms,
            values: values,
          ),
        );
        _down = false;
      }
      _descentStartMs = null;
      _standHeelY = side.heel.y;
      _bodyHeight = max(1e-6, side.heel.y - side.shoulder.y);
      _calibrated = true;
      _minKnee = 999;
      _maxSustainedHeelRise = 0;
      _prevHeelRise = 0;
      _maxKneeOverToe = null;
      _stanceAtBottom = null;
      _valgusAtBottom = null;
      return;
    }

    if (!_calibrated) {
      _standHeelY = side.heel.y;
      _bodyHeight = max(1e-6, side.heel.y - side.shoulder.y);
      _calibrated = true;
    }

    // Start timing descent only once knee actually breaks below (standAboveDeg - 10),
    // preventing long standing preparation from inflating Rep 1 descentSeconds.
    if (knee < descentTrigger && _descentStartMs == null) {
      _descentStartMs = frame.ms;
    }

    // Require 2 consecutive frames of heel rise to reject 1-frame MediaPipe jitter.
    final currentHeelRise = max(0.0, (_standHeelY - side.heel.y) / _bodyHeight);
    final sustainedHeelRise = min(_prevHeelRise, currentHeelRise);
    _prevHeelRise = currentHeelRise;
    if (sustainedHeelRise > _maxSustainedHeelRise) {
      _maxSustainedHeelRise = sustainedHeelRise;
    }

    if (knee < _minKnee) {
      _minKnee = knee;
      _torsoAtBottom = torso;
      _bottomMs = frame.ms;

      if (view != PoseViewAngle.front && frame.joints.length >= 33) {
        final toe = side.footIndex;
        if (toe != null && toe.visibility >= config.minVisibility) {
          final facingSign = toe.x >= side.heel.x ? 1.0 : -1.0;
          final overToe = ((side.knee.x - toe.x) * facingSign) / _bodyHeight;
          _maxKneeOverToe = max(0.0, overToe);
        }
      }
      if (view != PoseViewAngle.side && frame.joints.length >= 29) {
        final shW = (frame.joints[11].x - frame.joints[12].x).abs();
        final ankW = (frame.joints[27].x - frame.joints[28].x).abs();
        final kneeW = (frame.joints[25].x - frame.joints[26].x).abs();
        if (shW > 1e-4) _stanceAtBottom = ankW / shW;
        if (view == PoseViewAngle.front && ankW > 1e-4) {
          _valgusAtBottom = kneeW / ankW;
        }
      }
    }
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
      f.joints.length >= 33 ? f.joints[at(PoseIds.footIndex)] : null,
    );
    if (f.joints.length < 33) return null;
    final left = pick((p) => p.$1), right = pick((p) => p.$2);
    final best = left.visibility >= right.visibility ? left : right;
    return best.weakest >= config.minVisibility ? best : null;
  }
}

class _Side {
  _Side(
    this.shoulder,
    this.hip,
    this.knee,
    this.ankle,
    this.heel, [
    this.footIndex,
  ]);

  final Joint shoulder, hip, knee, ankle, heel;
  final Joint? footIndex;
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
