import 'dart:convert';
import 'dart:io';

import 'package:fit_gym_mobile/features/ai/squat_analyzer.dart';
import 'package:fit_gym_mobile/features/ai/pose_frame.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/squat_frames.dart';

Map<String, dynamic> _rulesJson() =>
    jsonDecode(File('../../tools/ai_eval/luat/squat_rules.json').readAsStringSync())
        as Map<String, dynamic>;

SquatConfig _config([void Function(Map<String, dynamic>)? edit]) {
  final json = _rulesJson();
  edit?.call(json);
  return SquatConfig.fromJson(json);
}

SquatAnalysis _analyze(List<PoseFrame> frames, [SquatConfig? config]) {
  final analyzer = SquatAnalyzer(config ?? _config());
  frames.forEach(analyzer.add);
  return analyzer.finish();
}

void main() {
  test('five deep controlled reps count five with no faults', () {
    final result = _analyze(squatFrames(List.filled(5, const RepSpec())));
    expect(result.reps, hasLength(5));
    expect(result.faults, isEmpty);
    expect(result.goodNote, isNotEmpty);
    expect(result.confidence, closeTo(0.9, 0.01));
  });

  test('reps between 100 and 110 degrees count and fail depth', () {
    final result = _analyze(
      squatFrames([
        const RepSpec(),
        const RepSpec(bottom: 105),
        const RepSpec(bottom: 105),
      ]),
    );
    expect(result.reps, hasLength(3));
    expect(result.faults.single.code, 'SQ-DEPTH');
    expect(result.faults.single.reps, [2, 3]);
    expect(result.verdict, FormVerdict.needsWork);
  });

  test('a fault on one rep only is not reported (minFaultReps 2)', () {
    final result = _analyze(
      squatFrames([const RepSpec(), const RepSpec(bottom: 105)]),
    );
    expect(result.allFaults, isEmpty);
    expect(result.verdict, FormVerdict.pass);
    // Not "every rep reached depth": one did not, so no praise for that rule.
    expect(result.goodNote, isNot(contains('Độ sâu đạt ở mọi lần')));
  });

  test('fewer reps than minFaultReps cannot be judged', () {
    expect(
      _analyze(squatFrames([const RepSpec()])).verdict,
      FormVerdict.unknown,
    );
    expect(_analyze(const []).verdict, FormVerdict.unknown);
  });

  test('rules carry their corrective exercises from the API answer', () {
    final config = _config();
    expect(config.minFaultReps, 2);
    final heel = config.rules.firstWhere((r) => r.code == 'SQ-HEEL');
    expect(heel.fixes.single.name, 'Standing Calf Raise');
    expect(heel.fixes.single.sets, 3);
    expect(config.rules.firstWhere((r) => r.code == 'SQ-TEMPO').fixes, isEmpty);
  });

  test('a half squat above 110 degrees is not counted', () {
    expect(_analyze(squatFrames([const RepSpec(bottom: 125)])).reps, isEmpty);
  });

  test('jitter around the bottom does not double count', () {
    final result = _analyze(
      squatFrames([const RepSpec(bottom: 108, jitter: true)]),
    );
    expect(result.reps, hasLength(1));
  });

  test('fast descent, forward torso and heel rise are each flagged', () {
    String only(RepSpec spec) =>
        _analyze(squatFrames([spec, spec])).faults.single.code;
    expect(only(const RepSpec(descent: 0.5)), 'SQ-TEMPO');
    expect(only(const RepSpec(torso: 60)), 'SQ-TORSO');
    expect(only(const RepSpec(heelRise: 0.06)), 'SQ-HEEL');
  });

  test('depth loss over a set is fatigue and only two faults are shown', () {
    final result = _analyze(
      squatFrames([
        for (final bottom in [80.0, 84.0, 90.0, 104.0, 106.0])
          RepSpec(bottom: bottom, descent: 0.5),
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
    final reps = [const RepSpec(), const RepSpec(bottom: 105)];
    final a = _analyze(squatFrames(reps));
    final b = _analyze(squatFrames(reps, mirror: true));
    expect(b.reps.length, a.reps.length);
    expect(b.faults.map((x) => x.code), a.faults.map((x) => x.code));
  });

  test('low visibility for over a second reports body not visible', () {
    final analyzer = SquatAnalyzer(_config());
    for (final f in squatFrames([const RepSpec()], visibility: 0.1)) {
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
    final result = _analyze(squatFrames(List.filled(2, const RepSpec())), strict);
    expect(result.faults.single.code, 'SQ-DEPTH');
  });
}
