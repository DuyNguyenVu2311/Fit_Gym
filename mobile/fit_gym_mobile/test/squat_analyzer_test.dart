import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:fit_gym_mobile/features/ai/pose_frame.dart';
import 'package:fit_gym_mobile/features/ai/squat_analyzer.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _rulesJson() =>
    jsonDecode(File('assets/ai/squat_rules.json').readAsStringSync())
        as Map<String, dynamic>;

SquatConfig _config([void Function(Map<String, dynamic>)? edit]) {
  final json = _rulesJson();
  edit?.call(json);
  return SquatConfig.fromJson(json);
}

/// One side-view rep: stand, descend to [bottom] knee angle, rise.
class _Rep {
  const _Rep({
    this.bottom = 90,
    this.descent = 1.5,
    this.torso = 30,
    this.heelRise = 0,
    this.jitter = false,
  });
  final double bottom, descent, torso, heelRise;
  final bool jitter;
}

/// Builds a side-view skeleton (image coords, y down) from a knee angle.
PoseFrame _frame(
  int ms,
  double knee,
  double torso,
  double heelRise, {
  bool mirror = false,
  double visibility = 0.9,
}) {
  const ankle = Point(0.5, 0.9);
  const kneePos = Point(0.5, 0.7);
  final k = knee * pi / 180;
  // Hip sits behind the knee so that angle(hip, knee, ankle) == knee.
  final hip = Point(kneePos.x - 0.22 * sin(k), kneePos.y + 0.22 * cos(k));
  final t = torso * pi / 180;
  final shoulder = Point(hip.x + 0.3 * sin(t), hip.y - 0.3 * cos(t));
  final heel = Point(0.47, 0.92 - heelRise);
  final joints = List.generate(33, (_) => const Joint(0.5, 0.5, 0, 0));
  double fx(double x) => mirror ? 1 - x : x;
  void put(List<int> ids, Point<double> p) {
    for (final id in ids) {
      joints[id] = Joint(fx(p.x), p.y, 0, visibility);
    }
  }

  put([11, 12], shoulder);
  put([23, 24], hip);
  put([25, 26], kneePos);
  put([27, 28], ankle);
  put([29, 30], heel);
  put([31, 32], const Point(0.56, 0.92));
  return PoseFrame(ms, joints);
}

/// 30 fps frames for a list of reps, with 0.5 s standing between reps.
List<PoseFrame> _frames(
  List<_Rep> reps, {
  bool mirror = false,
  double visibility = 0.9,
}) {
  final frames = <PoseFrame>[];
  var ms = 0;
  void add(double knee, _Rep rep, double heel) {
    frames.add(
      _frame(ms, knee, rep.torso, heel, mirror: mirror, visibility: visibility),
    );
    ms += 33;
  }

  for (final rep in reps) {
    for (var i = 0; i < 15; i++) {
      add(178, rep, 0);
    }
    final down = (rep.descent * 30).round();
    for (var i = 1; i <= down; i++) {
      final knee = 178 - (178 - rep.bottom) * i / down;
      add(knee, rep, rep.heelRise * i / down);
    }
    if (rep.jitter) {
      for (final knee in [
        rep.bottom + 4,
        rep.bottom - 2,
        rep.bottom + 5,
        rep.bottom,
      ]) {
        add(knee, rep, rep.heelRise);
      }
    }
    for (var i = 1; i <= 30; i++) {
      add(rep.bottom + (178 - rep.bottom) * i / 30, rep, 0);
    }
  }
  for (var i = 0; i < 15; i++) {
    add(178, const _Rep(), 0);
  }
  return frames;
}

SquatAnalysis _analyze(List<PoseFrame> frames, [SquatConfig? config]) {
  final analyzer = SquatAnalyzer(config ?? _config());
  frames.forEach(analyzer.add);
  return analyzer.finish();
}

void main() {
  test('five deep controlled reps count five with no faults', () {
    final result = _analyze(_frames(List.filled(5, const _Rep())));
    expect(result.reps, hasLength(5));
    expect(result.faults, isEmpty);
    expect(result.goodNote, isNotEmpty);
    expect(result.confidence, closeTo(0.9, 0.01));
  });

  test('a rep between 100 and 110 degrees counts and fails depth', () {
    final result = _analyze(_frames([const _Rep(), const _Rep(bottom: 105)]));
    expect(result.reps, hasLength(2));
    expect(result.faults.single.code, 'SQ-DEPTH');
    expect(result.faults.single.reps, [2]);
  });

  test('a half squat above 110 degrees is not counted', () {
    expect(_analyze(_frames([const _Rep(bottom: 125)])).reps, isEmpty);
  });

  test('jitter around the bottom does not double count', () {
    final result = _analyze(_frames([const _Rep(bottom: 108, jitter: true)]));
    expect(result.reps, hasLength(1));
  });

  test('fast descent, forward torso and heel rise are each flagged', () {
    expect(
      _analyze(_frames([const _Rep(descent: 0.5)])).faults.single.code,
      'SQ-TEMPO',
    );
    expect(
      _analyze(_frames([const _Rep(torso: 60)])).faults.single.code,
      'SQ-TORSO',
    );
    expect(
      _analyze(_frames([const _Rep(heelRise: 0.04)])).faults.single.code,
      'SQ-HEEL',
    );
  });

  test('depth loss over a set is fatigue and only two faults are shown', () {
    final result = _analyze(
      _frames([
        for (final bottom in [80.0, 84.0, 90.0, 104.0, 106.0])
          _Rep(bottom: bottom, descent: 0.5),
      ]),
    );
    expect(result.reps, hasLength(5));
    expect(result.allFaults.map((x) => x.code), contains('SQ-FATIGUE'));
    expect(result.faults, hasLength(2));
    // TEMPO fails on all 5 reps, DEPTH on 2: count × severity ranks them.
    expect(result.faults.first.code, 'SQ-TEMPO');
    expect(result.note.split('. ').length, lessThanOrEqualTo(2));
  });

  test('facing the other way gives the same result', () {
    final reps = [const _Rep(), const _Rep(bottom: 105)];
    final a = _analyze(_frames(reps));
    final b = _analyze(_frames(reps, mirror: true));
    expect(b.reps.length, a.reps.length);
    expect(b.faults.map((x) => x.code), a.faults.map((x) => x.code));
  });

  test('low visibility for over a second reports body not visible', () {
    final analyzer = SquatAnalyzer(_config());
    for (final f in _frames([const _Rep()], visibility: 0.1)) {
      analyzer.add(f);
    }
    expect(analyzer.status, SquatStatus.notVisible);
    expect(analyzer.finish().reps, isEmpty);
  });

  test('changing a threshold in the config changes the verdict', () {
    final strict = _config((json) {
      final rules = json['rules'] as List<dynamic>;
      final depth = rules.firstWhere((r) => r['code'] == 'SQ-DEPTH') as Map;
      (depth['pass'] as Map)['max'] = 80;
    });
    final result = _analyze(_frames([const _Rep()]), strict);
    expect(result.faults.single.code, 'SQ-DEPTH');
  });
}
