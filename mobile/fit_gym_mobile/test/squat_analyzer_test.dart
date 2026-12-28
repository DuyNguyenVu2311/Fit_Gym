import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:fit_gym_mobile/features/ai/squat_analyzer.dart';
import 'package:fit_gym_mobile/features/ai/pose_frame.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/squat_frames.dart';

Map<String, dynamic> _rulesJson() => jsonDecode(
  File('../../tools/ai_eval/luat/squat_rules.json').readAsStringSync(),
) as Map<String, dynamic>;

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

/// [frame] with every joint moved by [change].
PoseFrame _moved(PoseFrame frame, Joint Function(int id, Joint j) change) =>
    PoseFrame(frame.ms, [
      for (final (id, j) in frame.joints.indexed) change(id, j),
    ]);

/// The same set filmed from another side: 90 degrees is the side view, 0 the front.
List<PoseFrame> _filmedFrom(double degrees, List<PoseFrame> set) {
  const halfWidth = {
    11: 0.09,
    23: 0.05,
    25: 0.07,
    27: 0.08,
    29: 0.08,
    31: 0.09,
  };
  final a = degrees * pi / 180;
  return [
    for (final f in set)
      _moved(f, (id, j) {
        final wide = halfWidth[id] ?? -(halfWidth[id - 1] ?? 0);
        final x = 0.5 + (j.x - 0.5) * sin(a) + wide * cos(a);
        return Joint(x, j.y, j.z, j.visibility);
      }),
  ];
}

/// Knee angles at 30 fps; null is a frame where nobody is visible.
List<PoseFrame> _angles(List<double?> knees) => [
  for (final (i, knee) in knees.indexed)
    squatFrame(
      i * 33,
      knee ?? 178,
      30,
      0,
      visibility: knee == null ? 0.1 : 0.9,
    ),
];

List<double> _ramp(double from, double to, int frames) => [
  for (var i = 1; i <= frames; i++) from + (to - from) * i / frames,
];

void main() {
  test('five deep controlled reps count five with no faults', () {
    final result = _analyze(squatFrames(List.filled(5, const RepSpec())));
    expect(result.reps, hasLength(5));
    expect(result.faults, isEmpty);
    expect(result.goodNote, isNotEmpty);
    expect(result.confidence, closeTo(0.9, 0.01));
  });

  test('shallow is a fault, a little shallow only a hint (luat-1.4)', () {
    final result = _analyze(
      squatFrames([
        const RepSpec(),
        const RepSpec(bottom: 125),
        const RepSpec(bottom: 128),
        const RepSpec(bottom: 110),
      ]),
    );
    expect(result.reps, hasLength(4));
    expect(result.faults.single.code, 'SQ-DEPTH');
    expect(result.faults.single.reps, [2, 3]);
    // Reps 2 and 3 are already wrong on depth, so the hint is only about rep 4.
    expect(result.hints.single.code, 'SQ-DEPTH-MORE');
    expect(result.hints.single.reps, [4]);
    expect(result.repPassed(4), isTrue);
    expect(result.hintsForRep(4).single.code, 'SQ-DEPTH-MORE');
    expect(result.passedReps, 2);
    expect(result.verdict, FormVerdict.needsWork);
  });

  test('a fault on one rep only is named, the set still passes', () {
    final result = _analyze(
      squatFrames([
        const RepSpec(),
        const RepSpec(bottom: 125),
        const RepSpec(),
      ]),
    );
    expect(result.faults.single.code, 'SQ-DEPTH');
    expect(result.faults.single.reps, [2]);
    expect(result.verdict, FormVerdict.pass);
    // Not "every rep reached depth": one did not, so no praise for that rule.
    expect(result.goodNote, isNot(contains('Độ sâu')));
  });

  test('two reps wrong in different ways need work', () {
    final result = _analyze(
      squatFrames([
        const RepSpec(),
        const RepSpec(bottom: 125),
        const RepSpec(torso: 62),
        const RepSpec(),
      ]),
    );
    expect(result.faults.map((f) => f.code), {'SQ-DEPTH', 'SQ-TORSO'});
    expect(result.passedReps, 2);
    expect(result.verdict, FormVerdict.needsWork);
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

  test('the shallowest squats count from 140 degrees, a dip does not', () {
    final shallow = _analyze(
      squatFrames(List.filled(2, const RepSpec(bottom: 134))),
    );
    expect(shallow.reps, hasLength(2));
    expect(shallow.faults.single.code, 'SQ-DEPTH');
    expect(_analyze(squatFrames([const RepSpec(bottom: 143)])).reps, isEmpty);
  });

  test('jitter around the bottom does not double count', () {
    final result = _analyze(
      squatFrames([const RepSpec(bottom: 108, jitter: true)]),
    );
    expect(result.reps, hasLength(1));
  });

  test('forward torso and heel rise are faults', () {
    String only(RepSpec spec) =>
        _analyze(squatFrames([spec, spec])).faults.single.code;
    expect(only(const RepSpec(torso: 60)), 'SQ-TORSO');
    expect(only(const RepSpec(heelRise: 0.1, shin: 45)), 'SQ-HEEL');
  });

  test('a fast descent and knees pushed forward are hints: the rep passes', () {
    for (final (spec, code) in const [
      (RepSpec(descent: 0.5), 'SQ-TEMPO'),
      (RepSpec(shin: 42), 'SQ-KNEE-FORWARD'),
    ]) {
      final result = _analyze(squatFrames([spec, spec]));
      expect(result.faults, isEmpty, reason: code);
      expect(result.hints.single.code, code);
      expect(result.passedReps, 2);
      expect(result.verdict, FormVerdict.pass);
      expect(result.note, contains('lần 1, 2'));
    }
    // 32 degrees is within what the camera can be wrong by.
    expect(
      _analyze(squatFrames(List.filled(2, const RepSpec(shin: 32)))).hints,
      isEmpty,
    );
  });

  test('depth loss over a set is fatigue, the note has two sentences', () {
    final result = _analyze(
      squatFrames([
        for (final bottom in [80.0, 84.0, 90.0, 104.0, 106.0])
          RepSpec(bottom: bottom, descent: 0.5),
      ]),
    );
    expect(result.reps, hasLength(5));
    expect(result.allFaults.map((x) => x.code), contains('SQ-FATIGUE'));
    expect(result.faults.single.code, 'SQ-FATIGUE');
    expect(result.verdict, FormVerdict.needsWork);
    expect(result.note.split('. ').length, lessThanOrEqualTo(2));
  });

  test('facing the other way gives the same result', () {
    final reps = [const RepSpec(bottom: 125, shin: 42), const RepSpec()];
    final a = _analyze(squatFrames(reps));
    final b = _analyze(squatFrames(reps, mirror: true));
    expect(b.reps.length, a.reps.length);
    expect(b.allFaults.map((x) => x.code), a.allFaults.map((x) => x.code));
    expect(a.allFaults, hasLength(2));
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
    final result = _analyze(
      squatFrames(List.filled(2, const RepSpec())),
      strict,
    );
    expect(result.faults.single.code, 'SQ-DEPTH');
  });

  group('counting (luat-1.3)', () {
    test('a skeleton lying on the background is never a rep', () {
      final lying = [
        for (final f in squatFrames(List.filled(2, const RepSpec())))
          _moved(f, (_, j) => Joint(j.y, j.x, j.z, j.visibility)),
      ];
      expect(_analyze(lying).reps, isEmpty);
    });

    test('a video that starts at the bottom counts from the first stand', () {
      final frames = squatFrames(List.filled(3, const RepSpec()));
      expect(_analyze(frames.skip(55).toList()).reps, hasLength(2));
    });

    test('people who never lock their knees are counted', () {
      final result = _analyze(
        squatFrames(List.filled(3, const RepSpec(top: 156))),
      );
      expect(result.reps, hasLength(3));
    });

    test('a flicker above the standing angle does not split a rep', () {
      final result = _analyze(
        _angles([
          ...List.filled(15, 178),
          ..._ramp(178, 90, 45),
          ...List.filled(4, 178),
          ...List.filled(10, 95),
          ..._ramp(95, 178, 30),
          ...List.filled(15, 178),
        ]),
      );
      expect(result.reps, hasLength(1));
    });

    test('reading the result while the set runs does not change the count', () {
      final frames = _angles([
        ...List.filled(15, 178),
        ..._ramp(178, 90, 45),
        ...List.filled(4, 178),
        ...List.filled(10, 95),
        ..._ramp(95, 178, 30),
        ...List.filled(15, 178),
      ]);
      final live = SquatAnalyzer(_config());
      for (final f in frames) {
        live.add(f);
        live.finish(); // the camera page does this on every frame
      }
      expect(live.finish().reps, hasLength(1));
    });

    test('a second gap on the way up does not hide the one in the descent', () {
      final rep = _analyze(
        _angles([
          ...List.filled(15, 178),
          ...List.filled(15, null),
          ..._ramp(150, 80, 20),
          ..._ramp(80, 105, 8),
          ...List.filled(15, null),
          ..._ramp(110, 178, 25),
          ...List.filled(15, 178),
        ]),
      ).reps.single;
      expect(rep.metric('descentSeconds'), isNull);
    });

    test('losing the body right after standing up still ends the rep', () {
      final result = _analyze(
        _angles([
          ...List.filled(15, 178),
          ..._ramp(178, 80, 45),
          ..._ramp(80, 157, 30),
          ...List.filled(40, null),
          ..._ramp(118, 80, 12),
          ..._ramp(80, 178, 30),
          ...List.filled(15, 178),
        ]),
      );
      expect(result.reps, hasLength(2));
      // The second descent began while nobody was visible, so its speed is unknown.
      expect(result.reps.first.metric('descentSeconds'), greaterThan(1));
      expect(result.reps.last.metric('descentSeconds'), isNull);
      expect(result.reps.last.pace, '--');
    });

    test('the shown pace is never rounded up to the limit it missed', () {
      SquatRep rep(int ms) => SquatRep(
        index: 1,
        startMs: 0,
        bottomMs: ms,
        endMs: 2000,
        values: const {},
      );
      expect(rep(780).pace, '0,7s');
      expect(rep(800).pace, '0,8s');
      expect(rep(2100).pace, '2,1s');
    });
  });

  group('results a beginner can trust (luat-1.4)', () {
    test('a set with one deeper hint is not praised for its depth', () {
      final result = _analyze(
        squatFrames([
          const RepSpec(),
          const RepSpec(bottom: 110),
          const RepSpec(),
        ]),
      );
      expect(result.verdict, FormVerdict.pass);
      expect(result.hints.single.reps, [2]);
      expect(result.goodNote, isNotEmpty);
      expect(result.goodNote, isNot(contains('Độ sâu')));
    });

    test('praise says each thing once', () {
      final note = _analyze(squatFrames(List.filled(5, const RepSpec())))
          .goodNote;
      expect('Độ sâu đạt'.allMatches(note), hasLength(1));
    });

    test('too few reps say why instead of a score', () {
      final one = _analyze(squatFrames([const RepSpec()]));
      expect(one.reason, contains('Mới đếm được 1 lần'));
      expect(one.goodNote, isEmpty);
      final dip = _analyze(squatFrames([const RepSpec(bottom: 150)]));
      expect(dip.reason, allOf(contains('151°'), contains('140°')));
      expect(
        _analyze(squatFrames([const RepSpec()], visibility: 0.1)).reason,
        contains('không thấy rõ toàn thân'),
      );
      // Starts at the bottom and never stands up again.
      final cut = squatFrames([const RepSpec()]);
      expect(_analyze(cut.sublist(0, 55)).reason, contains('đứng thẳng'));
      expect(
        _analyze(squatFrames(List.filled(2, const RepSpec()))).reason,
        isEmpty,
      );
    });

    test('the camera side decides what is not checked', () {
      expect(
        _analyze(squatFrames(List.filled(2, const RepSpec()))).view,
        PoseViewAngle.side,
      );
      expect(_analyze(const []).view, isNull);
    });
  });

  group('faults (luat-1.4)', () {
    test('an angle barely over its limit is near the limit, not a fault', () {
      final near = _analyze(
        squatFrames(List.filled(3, const RepSpec(torso: 53))),
      );
      expect(near.reps.first.metric('torsoAtBottomDeg'), greaterThan(50));
      expect(near.verdict, FormVerdict.pass);
      expect(near.passedReps, 3);
      expect(near.repNearLimit(near.reps.first), isTrue);
      expect(near.goodNote, isNot(contains('Thân người giữ thẳng')));

      final deepEnough = _analyze(
        squatFrames(List.filled(3, const RepSpec(bottom: 102))),
      );
      expect(deepEnough.allFaults, isEmpty);
      expect(deepEnough.repNearLimit(deepEnough.reps.first), isFalse);
      expect(deepEnough.goodNote, isNot(contains('Độ sâu đạt ở mọi lần')));

      // 16° shallower at the end against a limit of 15°.
      final tired = _analyze(
        squatFrames([const RepSpec(bottom: 80), const RepSpec(bottom: 96)]),
      );
      expect(tired.allFaults, isEmpty);
      expect(tired.goodNote, isNot(contains('Độ sâu đều')));
    });

    test('the whole foot moving in the picture is not a lifted heel', () {
      final shifted = [
        for (final (i, f) in squatFrames(
          List.filled(2, const RepSpec()),
        ).indexed)
          _moved(
            f,
            (_, j) => Joint(
              j.x,
              i % 90 > 40 && i % 90 < 75 ? j.y - 0.06 : j.y,
              j.z,
              j.visibility,
            ),
          ),
      ];
      expect(
        _analyze(shifted).allFaults.where((f) => f.code == 'SQ-HEEL'),
        isEmpty,
      );
      final lifted = _analyze(
        squatFrames(List.filled(2, const RepSpec(heelRise: 0.1, shin: 45))),
      );
      expect(lifted.faults.single.code, 'SQ-HEEL');
    });

    test('a raised heel counts only when the shin leans far forward too', () {
      final upright = _analyze(
        squatFrames(List.filled(2, const RepSpec(heelRise: 0.1, shin: 15))),
      );
      expect(upright.reps.first.metric('heelRiseRatio'), greaterThan(0.12));
      expect(upright.allFaults, isEmpty);
      expect(upright.goodNote, isNot(contains('Gót')));
    });

    test('the heel is watched through the whole bottom, not in one frame', () {
      // The point jumps up in the single lowest frame: a tracking slip.
      final reps = squatFrames(List.filled(2, const RepSpec(shin: 45)));
      final slipped = [
        for (final (i, f) in reps.indexed)
          i % 90 == 59
              ? _moved(
                  f,
                  (id, j) => id == 29 || id == 30
                      ? Joint(j.x, j.y - 0.1, j.z, j.visibility)
                      : j,
                )
              : f,
      ];
      expect(_analyze(slipped).faults, isEmpty);
      // Down again in the lowest frame, raised in all the others around it.
      final raised = [
        for (final (i, f) in squatFrames(
          List.filled(2, const RepSpec(shin: 45, heelRise: 0.1)),
        ).indexed)
          i % 90 == 59
              ? _moved(
                  f,
                  (id, j) => id == 29 || id == 30
                      ? Joint(j.x, 0.92, j.z, j.visibility)
                      : j,
                )
              : f,
      ];
      expect(_analyze(raised).faults.single.code, 'SQ-HEEL');
    });

    test('turning side-on just before the first rep is a side view', () {
      final set = squatFrames([const RepSpec()]).skip(10);
      final facing = [
        for (var i = 0; i < 60; i++)
          _moved(
            squatFrame(i * 33, 178, 5, 0),
            (id, j) => id == 11 ? Joint(j.x + 0.3, j.y, j.z, j.visibility) : j,
          ),
      ];
      final result = _analyze([
        ...facing,
        for (final f in set) PoseFrame(f.ms + 2000, f.joints, f.world),
      ]);
      expect(result.reps.single.metric('torsoAtBottomDeg'), isNotNull);
    });

    test('one misread pair of shoulders does not turn a side view around', () {
      List<PoseFrame> wide(bool Function(int i) when) => [
        for (final (i, f) in squatFrames(
          List.filled(2, const RepSpec()),
        ).indexed)
          _moved(
            f,
            (id, j) => id == 11 && when(i)
                ? Joint(j.x + 0.13, j.y, j.z, j.visibility)
                : j,
          ),
      ];
      // 15 standing and 45 descending frames put the first bottom at frame 60.
      final misread = _analyze(wide((i) => i % 90 > 50 && i % 90 < 70));
      expect(misread.reps.first.metric('stanceWidthRatio'), isNull);
      final diagonal = _analyze(wide((_) => true));
      expect(diagonal.reps.first.metric('stanceWidthRatio'), isNotNull);
    });

    test('the camera stands still, so one view holds for the whole set', () {
      final result = _analyze([
        for (final (i, f) in squatFrames(
          List.filled(3, const RepSpec()),
        ).indexed)
          _moved(
            f,
            // Shoulders misread as facing the camera before and in the second rep.
            (id, j) => id == 11 && i >= 88 && i < 150
                ? Joint(j.x + 0.3, j.y, j.z, j.visibility)
                : j,
          ),
      ]);
      expect(result.view, PoseViewAngle.side);
      for (final rep in result.reps) {
        expect(rep.metric('torsoAtBottomDeg'), isNotNull);
        expect(rep.metric('stanceWidthRatio'), isNull);
        expect(rep.metric('kneeValgusRatio'), isNull);
      }
    });
  });

  group('a camera that is not at the side', () {
    const depth = {'SQ-DEPTH', 'SQ-DEPTH-MORE'};

    for (final degrees in [0.0, 20.0, 45.0]) {
      test('deep reps filmed from $degrees degrees count and are deep', () {
        final set = squatFrames(List.filled(3, const RepSpec(shin: 25)));
        final result = _analyze(_filmedFrom(degrees, set));
        expect(result.view, isNot(PoseViewAngle.side));
        expect(result.reps, hasLength(3));
        for (final rep in result.reps) {
          expect(rep.metric('minKneeDeg'), closeTo(90, 8));
        }
        expect(result.allFaults.where((f) => depth.contains(f.code)), isEmpty);
      });
    }

    test('shallow reps are still shallow from the front', () {
      final set = squatFrames(
        List.filled(3, const RepSpec(bottom: 125, shin: 15)),
      );
      final result = _analyze(_filmedFrom(0, set));
      expect(result.reps, hasLength(3));
      expect(result.faults.single.code, 'SQ-DEPTH');
    });

    test('walking away from the camera is not a squat', () {
      final set = _filmedFrom(0, squatFrames(List.filled(2, const RepSpec())));
      final away = [
        for (var i = 0; i < 60; i++)
          _moved(set.first, (_, j) {
            final near = 1.6 - 0.6 * i / 60;
            return Joint(
              0.5 + (j.x - 0.5) * near,
              0.4 + (j.y - 0.4) * near,
              j.z,
              j.visibility,
            );
          }),
      ];
      final result = _analyze([
        for (final (i, f) in [...away, ...set].indexed)
          PoseFrame(i * 33, f.joints),
      ]);
      expect(result.reps, hasLength(2));
    });

    test('a leg going in and out of sight does not split a rep', () {
      final set = _filmedFrom(45, squatFrames(List.filled(2, const RepSpec())));
      final result = _analyze([
        for (final (i, f) in set.indexed)
          _moved(
            f,
            (id, j) => id.isEven && id > 22 && i % 20 < 8
                ? Joint(j.x, j.y, j.z, 0.3)
                : j,
          ),
      ]);
      expect(result.reps, hasLength(2));
    });

    test('a leg drawn upside down does not stop the analysis', () {
      final wild = [
        for (final f in _filmedFrom(0, squatFrames([const RepSpec()])))
          _moved(f, (id, j) => id == 24 ? Joint(j.x, 3, j.z, 0.9) : j),
      ];
      expect(() => _analyze(wild), returnsNormally);
    });
  });
}
