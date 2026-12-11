import 'dart:convert';
import 'dart:io';

import 'package:fit_gym_mobile/core/ui/exercise_motions.dart';
import 'package:fit_gym_mobile/core/ui/figure3d.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// The guide content the API serves (docs/exercise-guides/guides.json, two levels above the app).
final _guides =
    (jsonDecode(
          File('../../docs/exercise-guides/guides.json').readAsStringSync(),
        ) as Map<String, dynamic>)['exercises']
        as Map<String, dynamic>;

List<MotionPhase> _phases(Map<String, dynamic> g) => [
  for (final p in g['phases'] as List)
    MotionPhase.fromJson(p as Map<String, dynamic>),
];

const _armMuscles = {
  'pectoralisMajor',
  'deltoid',
  'latissimusDorsi',
  'bicepsBrachii',
  'brachialis',
  'tricepsBrachii',
};

void main() {
  test('every guide has a motion with one pose per phase and attachments for its muscles', () {
    for (final MapEntry(key: name, value: g as Map<String, dynamic>)
        in _guides.entries) {
      final motion = exerciseMotions[g['motion']];
      expect(motion, isNotNull, reason: '$name: no motion "${g['motion']}"');
      expect(motion!.poses.length, (g['phases'] as List).length, reason: name);
      final phases = _phases(g);
      for (final k in [
        ...g['primary'] as List,
        ...g['secondary'] as List,
        for (final p in phases) ...[...p.contract, ...p.lengthen],
      ]) {
        expect(
          muscleAttachments.containsKey(k),
          isTrue,
          reason: '$name: no attachment for $k',
        );
      }
    }
  });

  test('bones keep their length in every key pose and in between', () {
    for (final MapEntry(key: name, value: m) in exerciseMotions.entries) {
      for (final (i, a) in m.poses.indexed) {
        final b = m.poses[(i + 1) % m.poses.length];
        for (final t in [0.0, 0.5, 1.0]) {
          final s = Skeleton(a.lerp(b, t));
          for (final side in [0, 1]) {
            expect(
              (s.knee[side] - s.hip[side]).length,
              closeTo(thighLength, 1e-6),
              reason: name,
            );
            expect(
              (s.ankle[side] - s.knee[side]).length,
              closeTo(shinLength, 1e-6),
              reason: name,
            );
            expect(
              (s.elbow[side] - s.shoulder[side]).length,
              closeTo(upperArmLength, 1e-6),
              reason: name,
            );
            expect(
              (s.wrist[side] - s.elbow[side]).length,
              closeTo(forearmLength, 1e-6),
              reason: name,
            );
          }
        }
      }
    }
  });

  test('muscles the guide says contract get shorter on the figure, lengthening ones get longer', () {
    for (final MapEntry(key: name, value: g as Map<String, dynamic>)
        in _guides.entries) {
      final motion = exerciseMotions[g['motion']]!;
      for (final (i, phase) in _phases(g).indexed) {
        if (phase.isometric) continue;
        final start = Skeleton(motion.poses[i]);
        final end = Skeleton(motion.poses[(i + 1) % motion.poses.length]);
        for (final (keys, shorter) in [
          (phase.contract, true),
          (phase.lengthen, false),
        ]) {
          for (final k in keys) {
            // Muscles drawn only on the trunk (shoulder-blade movers) do not change length in this model.
            if (muscleAttachments[k]!.every((a) => a.$1 == Seg.trunk)) continue;
            final side = _armMuscles.contains(k) ? motion.armSides.first : 0;
            final before = pathLength(musclePath(start, k, side));
            final after = pathLength(musclePath(end, k, side));
            expect(
              shorter ? after < before : after > before,
              isTrue,
              reason:
                  '$name / ${phase.name}: $k ${before.toStringAsFixed(3)} → ${after.toStringAsFixed(3)}',
            );
          }
        }
      }
    }
  });

  test(
    'intensity rises while a muscle contracts and falls while it lengthens',
    () {
      final squat = _phases(_guides['Squat'] as Map<String, dynamic>);
      expect(muscleIntensity(squat, 0, 0)['quadriceps'], 1);
      expect(muscleIntensity(squat, 0, 1)['quadriceps'], 0);
      expect(muscleIntensity(squat, 1, 0.5)['quadriceps'], 0.5);
      expect(muscleIntensity(squat, 1, 1)['gluteusMaximus'], 1);
      final plank = _phases(_guides['Plank'] as Map<String, dynamic>);
      expect(muscleIntensity(plank, 0, 0.3)['rectusAbdominis'], 1);
    },
  );

  Widget host(Widget child, {bool reduce = false}) => MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduce),
      child: Scaffold(
        body: SingleChildScrollView(child: SizedBox(width: 360, child: child)),
      ),
    ),
  );

  ExerciseFigure3D figure() {
    final g = _guides['Squat'] as Map<String, dynamic>;
    return ExerciseFigure3D(
      motion: exerciseMotions['squat']!,
      phases: _phases(g),
      primary: const ['gluteusMaximus', 'quadriceps'],
      secondary: const ['hamstrings'],
      names: const {
        'gluteusMaximus': 'Cơ mông lớn',
        'quadriceps': 'Cơ tứ đầu đùi',
      },
      marks: const ['spine', 'knee'],
      focus: 'quadriceps',
    );
  }

  testWidgets('plays the phases, pauses and rotates', (tester) async {
    await tester.pumpWidget(host(figure()));
    expect(find.text('Hạ xuống'), findsOneWidget);
    expect(
      find.textContaining('Giãn: Cơ mông lớn, Cơ tứ đầu đùi'),
      findsOneWidget,
    );
    // Lowering lasts 1.5 × 2.4 s (slowPhaseFactor), so standing up starts after 3.6 s.
    await tester.pump(const Duration(milliseconds: 3700));
    expect(find.text('Đứng lên'), findsOneWidget);
    expect(find.textContaining('Co: Cơ mông lớn'), findsOneWidget);
    await tester.tap(find.byTooltip('Tạm dừng'));
    await tester.pump();
    expect(find.byTooltip('Phát'), findsOneWidget);
    await tester.drag(
      find.byKey(const ValueKey('figure3d-canvas')),
      const Offset(60, 10),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'with reduced motion it holds the most contracted pose and hides playback',
    (tester) async {
      await tester.pumpWidget(host(figure(), reduce: true));
      expect(find.text('Đứng lên'), findsOneWidget);
      expect(find.byTooltip('Phát'), findsNothing);
      expect(find.byTooltip('Tạm dừng'), findsNothing);
    },
  );
}
