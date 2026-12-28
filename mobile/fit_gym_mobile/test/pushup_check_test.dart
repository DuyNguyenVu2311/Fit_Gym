import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:fit_gym_mobile/features/ai/pose_frame.dart';
import 'package:fit_gym_mobile/features/ai/pushup_analyzer.dart';
import 'package:fit_gym_mobile/features/ai/squat_analyzer.dart';
import 'package:fit_gym_mobile/features/ai/squat_check.dart';
import 'package:fit_gym_mobile/core/ui/fit_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final _config = SquatConfig.fromJson(
  jsonDecode(
    File('../../tools/ai_eval/luat/pushup_rules.json').readAsStringSync(),
  ) as Map<String, dynamic>,
);

/// One synthetic side-view push-up: top, lower to [bottom] elbow angle, push up.
/// [line] is the shoulder–hip–ankle angle at the bottom; [sag] picks hips low (true) or high.
class Rep {
  const Rep({
    this.bottom = 85,
    this.descent = 1.0,
    this.line = 178,
    this.sag = true,
    this.jitter = false,
  });
  final double bottom, descent, line;
  final bool sag, jitter;
}

PoseFrame _frame(int ms, double elbow, double line, bool sag) {
  const wrist = Point(0.3, 0.9);
  const elbowPos = Point(0.3, 0.75);
  final e = elbow * pi / 180;
  // Angle(shoulder, elbow, wrist) == elbow: the forearm points straight down.
  final shoulder = Point(
    elbowPos.x + 0.15 * sin(e),
    elbowPos.y + 0.15 * cos(e),
  );
  final ankle = Point(shoulder.x + 0.6, 0.9);
  final d = ankle - shoulder;
  final u = d * (1 / d.magnitude);
  // Offset the hip off the shoulder–ankle line so the angle at the hip == line.
  final off = line >= 180 ? 0.0 : d.magnitude / 2 / tan(line * pi / 360);
  final n = Point(-u.y, u.x) * (sag ? off : -off); // +n points down (y grows)
  final hip = shoulder + d * 0.5 + n;
  final joints = List.generate(33, (_) => const Joint(0.5, 0.5, 0, 0));
  void put(List<int> ids, Point<double> p) {
    for (final id in ids) {
      joints[id] = Joint(p.x, p.y, 0, 0.9);
    }
  }

  put([11, 12], shoulder);
  put([13, 14], elbowPos);
  put([15, 16], wrist);
  put([23, 24], hip);
  put([27, 28], ankle);
  return PoseFrame(ms, joints);
}

/// 30 fps frames, 0.5 s held at the top between reps.
List<PoseFrame> _frames(List<Rep> reps) {
  final out = <PoseFrame>[];
  var ms = 0;
  void add(double elbow, double line, bool sag) {
    out.add(_frame(ms, elbow, line, sag));
    ms += 33;
  }

  for (final r in reps) {
    for (var i = 0; i < 15; i++) {
      add(175, 178, true);
    }
    final down = (r.descent * 30).round();
    for (var i = 1; i <= down; i++) {
      final t = i / down;
      add(175 - (175 - r.bottom) * t, 178 - (178 - r.line) * t, r.sag);
    }
    if (r.jitter) {
      for (final x in [r.bottom + 4, r.bottom - 2, r.bottom + 5, r.bottom]) {
        add(x, r.line, r.sag);
      }
    }
    for (var i = 1; i <= 30; i++) {
      final t = i / 30;
      add(r.bottom + (175 - r.bottom) * t, r.line + (178 - r.line) * t, r.sag);
    }
  }
  for (var i = 0; i < 15; i++) {
    add(175, 178, true);
  }
  return out;
}

SquatAnalysis _analyze(List<Rep> reps) {
  final a = PushupAnalyzer(_config);
  _frames(reps).forEach(a.add);
  return a.finish();
}

List<String> _codes(List<Rep> reps) =>
    _analyze(reps).allFaults.map((f) => f.code).toList();

void main() {
  test('rules are the first-round push-up thresholds', () {
    expect(_config.version, 'luat-1.0');
    expect(_config.standAboveDeg, 155);
    expect(_config.downBelowDeg, 110);
    expect(_config.rules.map((r) => r.code), [
      'PU-DEPTH',
      'PU-SAG',
      'PU-PIKE',
      'PU-TEMPO',
      'PU-FATIGUE',
    ]);
  });

  test('five clean reps count five with no faults', () {
    final result = _analyze(List.filled(5, const Rep()));
    expect(result.reps, hasLength(5));
    expect(result.allFaults, isEmpty);
    expect(result.goodNote, isNotEmpty);
  });

  test('a shallow bounce above 110 degrees is not counted', () {
    expect(_analyze([const Rep(bottom: 125)]).reps, isEmpty);
  });

  test('jitter at the bottom does not double count', () {
    expect(_analyze([const Rep(jitter: true)]).reps, hasLength(1));
  });

  test('a rep bottoming at 105 degrees counts and fails depth', () {
    final result = _analyze([
      const Rep(),
      const Rep(bottom: 105),
      const Rep(bottom: 105),
    ]);
    expect(result.reps, hasLength(3));
    expect(result.allFaults.single.code, 'PU-DEPTH');
    expect(result.allFaults.single.reps, [2, 3]);
  });

  test('sagging hips and piked hips are told apart', () {
    expect(_codes(List.filled(2, const Rep(line: 150))), ['PU-SAG']);
    expect(_codes(List.filled(2, const Rep(line: 150, sag: false))), [
      'PU-PIKE',
    ]);
    // A slight bend inside 160 degrees is not a fault.
    expect(
      _codes([const Rep(line: 168), const Rep(line: 168, sag: false)]),
      isEmpty,
    );
  });

  test('lowering in under 0.7 s fails tempo', () {
    expect(_codes(List.filled(2, const Rep(descent: 0.5))), ['PU-TEMPO']);
  });

  test('depth lost over a set of six is fatigue, not below six reps', () {
    // Smoothing reads each bottom about 2 degrees shallow, so 97 stays inside depth.
    // The 12° limit has a 5° camera margin, so the loss here is 20°.
    const drift = [77.0, 77.0, 88.0, 93.0, 97.0, 97.0];
    expect(_codes([for (final b in drift) Rep(bottom: b)]), ['PU-FATIGUE']);
    expect(_codes([for (final b in drift.skip(1)) Rep(bottom: b)]), isEmpty);
  });

  test('the check picks the analyzer and one fault count per rule', () {
    expect(analyzerFor('Push-up', _config), isA<PushupAnalyzer>());
    expect(analyzerFor('Squat', _config), isA<SquatAnalyzer>());
    final faults = faultCounts(_analyze([const Rep()]), _config);
    expect(
      [for (final f in faults) f.code],
      ['PU-DEPTH', 'PU-SAG', 'PU-PIKE', 'PU-TEMPO', 'PU-FATIGUE'],
    );
    expect(faults.every((f) => f.count >= 0), isTrue);
  });

  group('camera setup and retry hints follow the exercise', () {
    Map<String, dynamic> json(String path) =>
        jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

    test(
      'each rules file carries its own hints, missing keys fall back to squat',
      () {
        final squat = SquatConfig.fromJson(
          json('../../tools/ai_eval/luat/squat_rules.json'),
        );
        expect(_config.setupHint, contains('sát sàn'));
        expect(_config.retryHint, contains('sát sàn'));
        expect(squat.setupHint, contains('Đứng nghiêng'));
        final bare = json('../../tools/ai_eval/luat/pushup_rules.json')
          ..remove('setupHint')
          ..remove('retryHint');
        final fallback = SquatConfig.fromJson(bare);
        expect(fallback.setupHint, defaultSetupHint);
        expect(fallback.retryHint, defaultRetryHint);
      },
    );

    Future<void> pump(WidgetTester tester, Widget page) =>
        tester.pumpWidget(MaterialApp(theme: buildFitTheme(), home: page));

    testWidgets('the consent page shows the push-up placement', (tester) async {
      await pump(
        tester,
        AiConsentPage(setupHint: _config.setupHint, showSquat: false),
      );
      expect(find.text(_config.setupHint), findsOneWidget);
      expect(find.textContaining('Đứng nghiêng'), findsNothing);
    });

    testWidgets('a run with no reps shows the push-up retry hint', (
      tester,
    ) async {
      await pump(
        tester,
        SquatResultPage(
          run: LiveRun(PushupAnalyzer(_config).finish(), 20),
          exerciseName: 'Push-up',
          retryHint: _config.retryHint,
          onSave: (_) async => true,
          onClear: () async {},
        ),
      );
      expect(find.text(_config.retryHint), findsOneWidget);
    });
  });
}
