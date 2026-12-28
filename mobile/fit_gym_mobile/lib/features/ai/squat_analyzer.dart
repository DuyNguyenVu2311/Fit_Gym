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

  /// The set needs work once this many reps have a fault of any kind, and fewer
  /// counted reps than this are not enough to judge it.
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
    this.hint = false,
    this.withCode,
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
      hint: json['hint'] as bool? ?? false,
      withCode: json['withCode'] as String?,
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

  /// Advice only: it is shown to the member but the rep still passes.
  final bool hint;

  /// This rule counts against a rep only when the rule with this code fails there too.
  final String? withCode;

  bool passes(double value) =>
      (max == null || value <= max!) && (min == null || value >= min!);

  /// Checked once per rep; the depth lost over the set is not.
  bool get perRep => metric != 'depthLossDeg';

  /// What the rule is about; the depth lost over the set is about the depth too.
  String get topic => perRep ? metric : of;

  /// Within [nearDeg] of the limit on either side. Angles only.
  // shortcut: one margin for every angle rule, move it to DANH_MUC_LOI_AI when the measured error is known.
  static const nearDeg = 5.0;
  bool isNear(double value) =>
      unit == '°' && ((value - (max ?? min!)).abs() <= nearDeg);

  /// Over the limit by more than the camera can be wrong.
  bool fails(double value) => !passes(value) && !isNear(value);

  String format(double value) => '${_fmt(value)}$unit';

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
    this.descentSeen = true,
  });

  final int index, startMs, bottomMs, endMs;
  final Map<String, double> values;

  /// False when the body was out of sight as the descent began, so its speed is unknown.
  final bool descentSeen;
  double get descentSeconds => (bottomMs - startMs) / 1000;

  /// Cut, not rounded: 0.78 s shown as "0,8s" would look like it met the 0.8 s limit.
  String get pace => descentSeen
      ? '${((bottomMs - startMs) ~/ 100 / 10).toStringAsFixed(1).replaceAll('.', ',')}s'
      : '--';

  /// The same rep with only the measures that pass [keep].
  SquatRep only(bool Function(String metric) keep) => SquatRep(
    index: index,
    startMs: startMs,
    bottomMs: bottomMs,
    endMs: endMs,
    descentSeen: descentSeen,
    values: {
      for (final MapEntry(:key, :value) in values.entries)
        if (keep(key)) key: value,
    },
  );

  double? metric(String name) => name != 'descentSeconds'
      ? values[name]
      : descentSeen
      ? descentSeconds
      : null;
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
    this.rules = const [],
    this.reason = '',
    this.view,
  });

  /// The rules the set was judged by.
  final List<SquatRule> rules;
  final FormVerdict verdict;

  /// Why the set could not be judged; empty when it was.
  final String reason;

  /// Where the camera stood, which decides what it could not see. Null when unknown.
  final PoseViewAngle? view;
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
        rules: rules,
        reason: reason,
        view: view,
      );

  /// What is wrong, ranked by reps affected × severity.
  List<SquatFault> get faults => [
    for (final f in allFaults)
      if (!f.rule.hint) f,
  ];

  /// What could be better in reps that still pass.
  List<SquatFault> get hints => [
    for (final f in allFaults)
      if (f.rule.hint) f,
  ];

  /// Faults of the 1-based [repIndex].
  List<SquatFault> faultsForRep(int repIndex) => [
    for (final f in faults)
      if (f.reps.contains(repIndex)) f,
  ];

  List<SquatFault> hintsForRep(int repIndex) => [
    for (final f in hints)
      if (f.reps.contains(repIndex)) f,
  ];

  /// No fault in this rep. Losing depth over the set is not one rep's fault.
  bool repPassed(int repIndex) =>
      faultsForRep(repIndex).every((f) => !f.rule.perRep);

  /// Nothing to say, but an angle is so close to its limit that the camera could be wrong.
  bool repNearLimit(SquatRep rep) =>
      repPassed(rep.index) &&
      hintsForRep(rep.index).isEmpty &&
      rules.any((rule) {
        final value = rule.hint || !rule.perRep
            ? null
            : rep.metric(rule.metric);
        return value != null && rule.isNear(value);
      });

  int get passedReps => reps.where((r) => repPassed(r.index)).length;

  /// Server note: at most two sentences, faults before hints.
  String get note => allFaults.isEmpty
      ? goodNote
      : [...faults, ...hints].take(2).map((f) => f.sentence).join(' ');
}

/// Camera viewing angle inferred automatically from shoulder width vs torso height.
enum PoseViewAngle { side, diagonal45, front }

/// Classifies whether the athlete is standing side-on, ~45 degrees, or facing the camera.
PoseViewAngle detectPoseViewAngle(PoseFrame frame) =>
    _viewOf(_shoulderSpread(frame));

/// Shoulder width over torso height in the picture.
double _shoulderSpread(PoseFrame frame) {
  if (frame.joints.length < 25) return 0;
  final sL = frame.joints[11];
  final sR = frame.joints[12];
  final hL = frame.joints[23];
  final hR = frame.joints[24];
  final torsoH = max(1e-4, ((hL.y + hR.y) / 2 - (sL.y + sR.y) / 2).abs());
  return (sL.x - sR.x).abs() / torsoH;
}

/// What a camera at [view] cannot see, so the member knows it was not checked.
String viewLimit(PoseViewAngle view) => switch (view) {
  PoseViewAngle.side => 'Quay ngang không thấy gối chụm, nghiêng người, lưng cong nên máy không chấm các lỗi này.',
  PoseViewAngle.diagonal45 => 'Quay chéo không thấy rõ gối chụm, nghiêng người, lưng cong nên máy không chấm các lỗi này.',
  PoseViewAngle.front => 'Quay chính diện không đo được thân đổ trước, gót nhấc, gối đẩy tới trước nên máy không chấm các lỗi này.',
};

/// What is measured in every rep but cannot be trusted from a camera at each view.
const _unseen = {
  PoseViewAngle.side: {'stanceWidthRatio', 'kneeValgusRatio'},
  PoseViewAngle.diagonal45: {'kneeValgusRatio'},
  PoseViewAngle.front: {'torsoAtBottomDeg', 'heelRiseRatio', 'shinLeanDeg'},
};

PoseViewAngle _viewOf(double spread) => spread < 0.30
    ? PoseViewAngle.side
    : spread < 0.62
    ? PoseViewAngle.diagonal45
    : PoseViewAngle.front;

/// Short Vietnamese label for UI tables so raw codes like SQ-HEEL are never shown.
String shortFaultLabel(SquatRule rule) => switch (rule.code) {
  'SQ-DEPTH' => 'Chưa đủ sâu',
  'SQ-TORSO' => 'Đổ thân trước',
  'SQ-HEEL' => 'Nhón gót',
  'SQ-TEMPO' => 'Xuống nhanh',
  'SQ-FATIGUE' => 'Mỏi cuối hiệp',
  'SQ-DEPTH-MORE' => 'Xuống sâu hơn được',
  'SQ-KNEE-FORWARD' => 'Gối đẩy tới trước',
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

  /// The knee angle a rep should reach: the strictest of the depth rules.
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
  double confidence, {
  String reason = '',
  PoseViewAngle? view,
}) {
  bool fails(SquatRule rule, SquatRep rep) {
    final value = rep.metric(rule.metric);
    if (value == null || !rule.fails(value)) return false;
    if (rule.withCode case final code?) {
      return config.rules.any((r) => r.code == code && _over(r, rep));
    }
    // A hint about something already wrong in this rep says nothing new.
    return !rule.hint ||
        !config.rules.any(
          (r) => !r.hint && r.metric == rule.metric && _over(r, rep),
        );
  }

  final faults = <SquatFault>[];
  // Topics where not every rep is within every limit: never praised.
  final spoiled = <String>{}, met = <SquatRule>[];
  for (final rule in config.rules) {
    if (!rule.perRep) {
      if (reps.length < rule.minReps) continue;
      double mean(Iterable<SquatRep> rs) =>
          rs.map((r) => r.metric(rule.of)!).reduce((a, b) => a + b) /
          rule.window;
      final loss =
          mean(reps.skip(reps.length - rule.window)) -
          mean(reps.take(rule.window));
      rule.passes(loss) ? met.add(rule) : spoiled.add(rule.topic);
      if (rule.fails(loss)) {
        faults.add(SquatFault(rule, [reps.last.index], loss));
      }
      continue;
    }
    final values = [for (final r in reps) ?r.metric(rule.metric)];
    if (values.isEmpty) continue;
    values.every(rule.passes) ? met.add(rule) : spoiled.add(rule.topic);
    final failed = [
      for (final r in reps)
        if (fails(rule, r)) r,
    ];
    if (failed.isEmpty) continue;
    final wrong = failed.map((r) => r.metric(rule.metric)!);
    faults.add(
      SquatFault(rule, [
        for (final r in failed) r.index,
      ], rule.max != null ? wrong.reduce(max) : wrong.reduce(min)),
    );
  }
  faults.sort(
    (a, b) => (b.reps.length * b.rule.severity).compareTo(
      a.reps.length * a.rule.severity,
    ),
  );
  final judged = reps.length >= config.minFaultReps;
  final wrongReps = {
    for (final f in faults)
      if (!f.rule.hint && f.rule.perRep) ...f.reps,
  };
  final good = {
    if (judged)
      for (final rule in met)
        if (!spoiled.contains(rule.topic)) rule.good,
  };
  return SquatAnalysis(
    reps: List.unmodifiable(reps),
    allFaults: faults,
    goodNote: good.take(2).join(' '),
    confidence: confidence,
    frames: List.unmodifiable(frames),
    version: config.version,
    rules: config.rules,
    reason: reps.length == 1 && !judged
        ? 'Mới đếm được 1 lần. Tập từ ${config.minFaultReps} lần trở lên thì máy mới kết luận cả hiệp.'
        : reason,
    view: view,
    verdict: !judged
        ? FormVerdict.unknown
        : wrongReps.length >= config.minFaultReps ||
              faults.any((f) => !f.rule.hint && !f.rule.perRep)
        ? FormVerdict.needsWork
        : FormVerdict.pass,
  );
}

bool _over(SquatRule rule, SquatRep rep) {
  final value = rep.metric(rule.metric);
  return value != null && rule.fails(value);
}

/// One seen frame: knee angle as counted (smoothed) and as measured, heel height, shin lean.
typedef _Sample = ({
  int ms,
  double knee,
  double rawKnee,
  double? heel,
  double shin,
});

/// Counts and measures a squat set filmed from any side. Two counters see every frame, one for
/// a camera at the side and one for any other; where the camera stood during the whole set
/// decides which one is right, so the way of measuring never changes between two reps.
class SquatAnalyzer implements FormAnalyzer {
  SquatAnalyzer(SquatConfig config)
    : _side = _SquatCounter(config, flat: true),
      _turned = _SquatCounter(config, flat: false);

  final _SquatCounter _side, _turned;
  _SquatCounter get _right =>
      const [null, PoseViewAngle.side].contains(_turned._view) ||
          _side._view == PoseViewAngle.side
      ? _side
      : _turned;

  @override
  SquatStatus get status => _right.status;
  @override
  int get repCount => _right.repCount;
  LiveFormTelemetry get telemetry => _right.telemetry;
  double? get lastKneeDeg => _right.lastKneeDeg;

  @override
  void add(PoseFrame frame) {
    _side.add(frame);
    _turned.add(frame);
  }

  @override
  SquatAnalysis finish() => _right.finish();
}

/// Smoothing, rep counting with hysteresis (stand above / down below thresholds)
/// and the rules in [SquatConfig].
class _SquatCounter implements FormAnalyzer {
  _SquatCounter(this.config, {required this.flat});

  /// Read the knee angle straight from the picture, as only a camera at the side can.
  final bool flat;
  final SquatConfig config;
  final List<PoseFrame> _frames = [];
  final List<double> _window = [];
  final List<SquatRep> _reps = [];
  @override
  SquatStatus status = SquatStatus.waiting;
  int? _lastSeenMs, _firstMs;
  double _visibilitySum = 0;
  int _accepted = 0;

  /// Standing must last this long to end a rep, so one noisy frame cannot, and a
  /// longer gap without a body hides when the descent began.
  // shortcut: fixed here, move both to CAU_HINH_AI_BAI_TAP when another exercise needs its own.
  static const _standHoldMs = 150, _hiddenMs = 300;

  /// How long a standing height is remembered, longer than any rep. The angle made from it
  /// reads a little low while standing, so both counting limits are lower by this much.
  static const _heightMs = 8000, _sunkSlackDeg = 8;
  double get _standAbove => config.standAboveDeg - (flat ? 0 : _sunkSlackDeg);
  double get _downBelow => config.downBelowDeg - (flat ? 0 : _sunkSlackDeg);

  // Rep state.
  bool _down = false, _stood = false;
  int? _descentStartMs, _standSinceMs;

  /// When the body last came back into sight after being hidden.
  int? _backMs;
  bool _descentSeen = true;

  /// Shoulder spread of the last standing frames, heel height of every one of them.
  final List<double> _spreads = [], _standHeels = [];

  /// How tall thigh and shin stood in the picture over the last [_heightMs], and where.
  final List<({int ms, double thigh, double shin, Joint ankle})> _heights = [];

  /// Shoulder spread before each kept rep.
  final List<double> _repSpreads = [];

  /// The last moments before a descent, then the whole rep.
  final List<_Sample> _samples = [];
  double _minKnee = 999, _torsoAtBottom = 0, _lowest = 999;
  double? _stanceAtBottom, _valgusAtBottom, _spreadAtBottom;
  int _bottomMs = 0;

  @override
  int get repCount => _reps.length;
  double? lastKneeDeg;

  late final double _depthTarget = config.rules
      .where((r) => r.metric == 'minKneeDeg')
      .map((r) => r.max ?? 180)
      .fold(180, min);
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
      // Tall people leave the picture as they stand up: the rep is over all the same.
      if (_down && _standSinceMs != null) _endRep();
      final since = _lastSeenMs ?? _firstMs!;
      if (frame.ms - since > config.missingSeconds * 1000) {
        status = SquatStatus.notVisible;
      }
      return;
    }
    if (_lastSeenMs case final seen? when frame.ms - seen > _hiddenMs) {
      _backMs = frame.ms;
    }
    _lastSeenMs = frame.ms;
    status = SquatStatus.tracking;
    _accepted++;
    _visibilitySum += side.visibility;

    final rawKnee = _kneeDeg(side, frame);
    _window.add(rawKnee);
    if (_window.length > config.smoothWindow) _window.removeAt(0);
    final knee = _window.reduce((a, b) => a + b) / _window.length;
    lastKneeDeg = knee;
    if (_window.length == config.smoothWindow) _lowest = min(_lowest, knee);
    final torso = _fromVertical(side.hip, side.shoulder);
    telemetry = LiveFormTelemetry(
      kneeDeg: knee,
      torsoDeg: torso,
      fullBodyVisible: true,
      depthTargetDeg: _depthTarget,
    );

    final heel = side.heelOverToe(config.minVisibility);
    final descentTrigger = _standAbove - 10;

    _samples.add((
      ms: frame.ms,
      knee: knee,
      rawKnee: rawKnee,
      heel: heel,
      shin: side.shinLean,
    ));
    if (_descentStartMs == null) {
      _samples.removeWhere((s) => frame.ms - s.ms > 1500);
    }

    if (knee >= _standAbove) {
      final since = _standSinceMs ??= frame.ms;
      if (_down && frame.ms - since < _standHoldMs) return;
      _keep(_spreads, _shoulderSpread(frame), 15);
      if (heel != null) _standHeels.add(heel);
      _endRep();
      _stood = true;
      return;
    }
    _standSinceMs = null;

    // A descent is recognised at (standAboveDeg - 10), so standing around is not timed. By then
    // the knee has been bending for a while: the clock starts where it left the standing angle.
    if (knee < descentTrigger && _descentStartMs == null) {
      final level = _samples.map((s) => s.knee).reduce(max) - 5;
      final start = _samples.lastIndexWhere((s) => s.knee >= level);
      _descentStartMs = _samples[start].ms;
      _samples.removeRange(0, start);
    }

    if (knee < _minKnee) {
      _minKnee = knee;
      _torsoAtBottom = torso;
      _bottomMs = frame.ms;
      _descentSeen =
          _backMs == null || _backMs! < (_descentStartMs ?? _bottomMs) - 100;
      if (_spreads.isNotEmpty) _spreadAtBottom = _median(_spreads);
      final shW = (frame.joints[11].x - frame.joints[12].x).abs();
      final ankW = (frame.joints[27].x - frame.joints[28].x).abs();
      final kneeW = (frame.joints[25].x - frame.joints[26].x).abs();
      if (shW > 1e-4) _stanceAtBottom = ankW / shW;
      if (ankW > 1e-4) _valgusAtBottom = kneeW / ankW;
    }
    if (knee < _downBelow) _down = true;
  }

  /// Only a camera at the side shows the knee angle; from anywhere else the picture flattens
  /// it. There the angle comes from how far hip and knee sank since standing.
  double _kneeDeg(_Side side, PoseFrame frame) {
    if (flat) return angleDeg(side.hip, side.knee, side.ankle);
    // Both legs together, even a half-hidden one: going from one leg to the other in the
    // middle of a rep moves the feet and would lose the standing height.
    Joint middle((int, int) at) {
      final a = frame.joints[at.$1], b = frame.joints[at.$2];
      return Joint((a.x + b.x) / 2, (a.y + b.y) / 2, 0, 1);
    }

    final hip = middle(PoseIds.hip), knee = middle(PoseIds.knee);
    final ankle = middle(PoseIds.ankle);
    _heights
      ..removeWhere((h) => frame.ms - h.ms > _heightMs)
      ..add((
        ms: frame.ms,
        thigh: knee.y - hip.y,
        shin: ankle.y - knee.y,
        ankle: ankle,
      ));
    // Feet do not move in a squat. Someone walking away gets smaller, not lower.
    final leg = _dist(hip, knee) + _dist(knee, ankle);
    final here = _heights.where((h) => _dist(h.ankle, ankle) < 0.15 * leg);
    final tall = here.map((h) => h.thigh + h.shin).reduce(max);
    if (tall <= 0) return angleDeg(hip, knee, ankle);
    final standing = [
      for (final h in here)
        if (h.thigh + h.shin >= 0.97 * tall) h,
    ];
    double lean(double now, double stood) =>
        acos((now / stood).clamp(-1.0, 1.0)) * 180 / pi;
    final thigh = _median([for (final h in standing) h.thigh]);
    final shin = _median([for (final h in standing) h.shin]);
    if (thigh <= 0 || shin <= 0) return angleDeg(hip, knee, ankle);
    final now = _heights.last;
    // A leg this high cannot be bent more than when thigh and shin lean equally. That bound
    // steadies the angle while standing, where the knee point shakes most.
    return max(
      180 - 2 * lean(now.thigh + now.shin, thigh + shin),
      180 - lean(now.thigh, thigh) - lean(now.shin, shin),
    ).clamp(0, 180);
  }

  /// The camera stands still during a set, so the reps share one view: the middle one.
  /// Judging each rep by its own would check knees in one and not in the next.
  PoseViewAngle? get _view {
    final spreads = [..._repSpreads, if (_openRep != null) ?_spreadAtBottom];
    return spreads.isEmpty ? null : _viewOf(_median(spreads));
  }

  /// The open rep, once it began from standing and the person is up again.
  SquatRep? get _openRep {
    if (!_down || !_stood || _standSinceMs == null) return null;
    final rep = _samples.where((s) => s.ms <= _standSinceMs!).toList();
    // The heel is read over all the low part of the rep, so neither a slip of
    // the tracker nor one good frame at the very bottom decides.
    final heels = [
      for (final s in rep)
        if (s.rawKnee < _minKnee + 25) ?s.heel,
    ];
    return SquatRep(
      index: _reps.length + 1,
      startMs: _descentStartMs ?? _bottomMs,
      bottomMs: _bottomMs,
      endMs: _standSinceMs!,
      descentSeen: _descentSeen,
      values: {
        'minKneeDeg': _minKnee,
        'torsoAtBottomDeg': _torsoAtBottom,
        if (heels.isNotEmpty && _standHeels.isNotEmpty)
          'heelRiseRatio': max(
            0,
            _percentile(heels, 0.8) - _median(_standHeels),
          ),
        if (rep.isNotEmpty)
          'shinLeanDeg': _percentile([
            for (final s in rep) s.shin,
          ], 0.9).clamp(0, 90),
        'stanceWidthRatio': ?_stanceAtBottom,
        'kneeValgusRatio': ?_valgusAtBottom,
      },
    );
  }

  /// Keeps the open rep, if any, then waits for the next descent.
  void _endRep() {
    if (_openRep case final rep?) {
      _reps.add(rep);
      if (_spreadAtBottom case final spread?) _repSpreads.add(spread);
    }
    if (_descentStartMs != null) _samples.clear();
    _down = false;
    _descentStartMs = null;
    _minKnee = 999;
    _stanceAtBottom = null;
    _valgusAtBottom = null;
    _spreadAtBottom = null;
  }

  @override
  SquatAnalysis finish() {
    final view = _view, unseen = _unseen[view] ?? const <String>{};
    return analyzeReps(
      config,
      // The video may stop as soon as the person is up. The camera page asks for the
      // result on every frame, so reading it must not close the rep.
      [
        for (final rep in [..._reps, ?_openRep])
          rep.only((metric) => !unseen.contains(metric)),
      ],
      _frames,
      _accepted == 0 ? 0 : _visibilitySum / _accepted,
      reason: _reps.isNotEmpty || _openRep != null
          ? ''
          : _accepted == 0
          ? 'Máy không thấy rõ toàn thân bạn.'
          : _lowest >= _downBelow
          ? 'Gối mới gập tới ${_lowest.round()}°, phải gập dưới '
                '${_fmt(_downBelow)}° mới tính là một lần.'
          : 'Máy thấy bạn ngồi xuống nhưng không thấy bạn đứng thẳng trước hoặc '
                'sau đó, nên không tính lần nào.',
      view: view,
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
      f.joints.length >= 33 ? f.joints[at(PoseIds.footIndex)] : null,
    );
    if (f.joints.length < 33) return null;
    final left = pick((p) => p.$1), right = pick((p) => p.$2);
    final best = left.visibility >= right.visibility ? left : right;
    return best.weakest >= config.minVisibility && best.upright ? best : null;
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

  /// False for a skeleton MediaPipe drew on the background: those lie down or hang upside down.
  bool get upright => shoulder.y < hip.y && knee.y < ankle.y && hip.y < ankle.y;

  /// Degrees the shin leans towards the toes.
  double get shinLean {
    final toe = footIndex!;
    final forward = toe.x >= heel.x ? 1 : -1;
    return atan2((knee.x - ankle.x) * forward, ankle.y - knee.y) * 180 / pi;
  }

  /// Height of the heel above the toes in leg lengths; the camera moving does not change it.
  double? heelOverToe(double minVisibility) {
    final toe = footIndex;
    if (toe == null || toe.visibility < minVisibility) return null;
    return (toe.y - heel.y) / max(1e-6, _dist(hip, knee) + _dist(knee, ankle));
  }
}

double _dist(Joint a, Joint b) => Point(a.x, a.y).distanceTo(Point(b.x, b.y));

double _median(List<double> values) =>
    ([...values]..sort())[values.length ~/ 2];

/// The value a share [p] of [values] stays under.
double _percentile(List<double> values, double p) =>
    ([...values]..sort())[(p * (values.length - 1)).floor()];

void _keep(List<double> values, double value, int count) {
  values.add(value);
  if (values.length > count) values.removeAt(0);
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
