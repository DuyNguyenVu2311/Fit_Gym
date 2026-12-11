import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:fit_gym_mobile/core/ui/exercise_motions.dart';
import 'package:fit_gym_mobile/core/ui/figure3d.dart';
import 'package:flutter_test/flutter_test.dart';

/// Every guided exercise as (name, motion, phase count), read from the catalog guides.
List<(String, Motion, int)> _guided({bool holds = true}) {
  final data = jsonDecode(
    File('../../docs/exercise-guides/guides.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  return [
    for (final MapEntry(:key, :value)
        in (data['exercises'] as Map<String, dynamic>).entries)
      (
        key,
        exerciseMotions[(value as Map)['motion']]!,
        (value['phases'] as List).length,
      ),
  ]..removeWhere((x) => !holds && x.$2.poses.length == 1);
}

const _frames = 240;

/// Interior angle at [b] between [a] and [c], in degrees.
double _angle(V3 a, V3 b, V3 c) {
  final u = (a - b).unit, v = (c - b).unit;
  return acos(u.dot(v).clamp(-1.0, 1.0)) * 180 / pi;
}

void main() {
  final guided = _guided();

  test(
    'hands and feet reach where the pose puts them (no limb stretched short)',
    () {
      final bad = <String>{};
      for (final (name, motion, phases) in guided) {
        var worst = 0.0;
        for (var f = 0; f < _frames; f++) {
          final pose = poseAt(motion, phases, f / _frames).$1;
          final s = Skeleton(pose);
          for (final side in [0, 1]) {
            final ankle = side == 0 ? pose.ankles.$1 : pose.ankles.$2;
            final w = side == 0 ? pose.wrists.$1 : pose.wrists.$2;
            final wrist = pose.wristsFromShoulders ? s.shoulder[side] + w : w;
            worst = max(worst, (s.ankle[side] - ankle).length);
            if (motion.armSides.contains(side)) {
              worst = max(worst, (s.wrist[side] - wrist).length);
            }
          }
        }
        if (worst >= 0.01) {
          bad.add(
            '$name: limb falls ${(worst * 100).toStringAsFixed(1)} cm short',
          );
        }
      }
      expect(bad, isEmpty);
    },
  );

  test(
    'knees and elbows stay inside a human range (30°–180° interior angle)',
    () {
      final bad = <String>{};
      for (final (name, motion, phases) in guided) {
        for (var f = 0; f < _frames; f++) {
          final s = Skeleton(poseAt(motion, phases, f / _frames).$1);
          for (final side in [0, 1]) {
            final knee = _angle(s.hip[side], s.knee[side], s.ankle[side]);
            final elbow = _angle(
              s.shoulder[side],
              s.elbow[side],
              s.wrist[side],
            );
            if (knee <= 30) bad.add('$name knee under 30°');
            if (motion.armSides.contains(side) && elbow <= 30) {
              bad.add('$name elbow under 30°');
            }
          }
        }
      }
      expect(bad, isEmpty);
    },
  );

  test('no joint goes through the floor', () {
    final bad = <String>{};
    for (final (name, motion, phases) in guided) {
      for (var f = 0; f < _frames; f++) {
        final s = Skeleton(poseAt(motion, phases, f / _frames).$1);
        for (final p in s.points) {
          if (p.y <= -0.015) bad.add('$name goes below the floor');
        }
      }
    }
    expect(bad, isEmpty);
  });

  test('knees and elbows never flip to the other side between two frames', () {
    final bad = <String>{};
    V3 bend(V3 root, V3 mid, V3 end) {
      final axis = (end - root).unit;
      final d = mid - root;
      return (d - axis * axis.dot(d)).unit;
    }

    for (final (name, motion, phases) in guided) {
      Skeleton? last;
      for (var f = 0; f <= _frames; f++) {
        final s = Skeleton(poseAt(motion, phases, f / _frames).$1);
        if (last != null) {
          for (final side in [0, 1]) {
            final knee = bend(
              s.hip[side],
              s.knee[side],
              s.ankle[side],
            ).dot(bend(last.hip[side], last.knee[side], last.ankle[side]));
            final elbow = bend(s.shoulder[side], s.elbow[side], s.wrist[side])
                .dot(
                  bend(last.shoulder[side], last.elbow[side], last.wrist[side]),
                );
            // cos 45°: a bent joint turns gradually, a flip turns about 180° in one frame.
            if (knee <= cos(pi / 4)) bad.add('$name knee flips');
            if (motion.armSides.contains(side) && elbow <= cos(pi / 4)) {
              bad.add('$name elbow flips');
            }
          }
        }
        last = s;
      }
    }
    expect(bad, isEmpty);
  });

  test('the figure keeps moving: still for at most 10% of a cycle', () {
    final bad = <String>{};
    // A hold (plank) has one key pose and is meant to stay still.
    for (final (name, motion, phases) in _guided(holds: false)) {
      final frames = [
        for (var f = 0; f <= _frames; f++)
          Skeleton(poseAt(motion, phases, f / _frames).$1).points.toList(),
      ];
      // "Still" is relative to how far the exercise moves: a calf raise lifts the heels a few
      // centimetres, a curl the hands half a metre.
      double apart(List<V3> a, List<V3> b) =>
          [for (final (i, p) in a.indexed) (p - b[i]).length].reduce(max);
      final travel = [for (final s in frames) apart(s, frames.first)]
          .reduce(max);
      var still = 0;
      for (var f = 1; f < frames.length; f++) {
        if (apart(frames[f], frames[f - 1]) < travel * 2e-4) still++;
      }
      if (still / _frames > 0.10) {
        bad.add(
          '$name is still ${(100 * still / _frames).round()}% of the cycle',
        );
      }
    }
    expect(bad, isEmpty);
  });

  test(
    'a curling forearm turns about a still elbow (ACE: upper arms stay still)',
    () {
      final curl = exerciseMotions['bicepsCurl']!;
      final start = Skeleton(poseAt(curl, 2, 0).$1).elbow[0];
      var drift = 0.0;
      for (var f = 0; f < _frames; f++) {
        drift = max(
          drift,
          (Skeleton(poseAt(curl, 2, f / _frames).$1).elbow[0] - start).length,
        );
      }
      expect(drift, lessThan(0.015));
    },
  );

  test(
    'lat pulldown: the shoulders drop towards the hips as the bar comes down',
    () {
      final pulldown = exerciseMotions['latPulldown']!;
      double shoulderHeight(Pose p) {
        final s = Skeleton(p);
        return (s.shoulder[0] - s.pelvis).dot(s.axis);
      }

      final top = shoulderHeight(pulldown.poses[0]);
      final bottom = shoulderHeight(pulldown.poses[1]);
      expect(top - bottom, greaterThan(0.02));
    },
  );

  test('lat pulldown: the bar comes down in front of the face, never behind the head', () {
    final pulldown = exerciseMotions['latPulldown']!;
    for (var f = 0; f < _frames; f++) {
      final s = Skeleton(poseAt(pulldown, 2, f / _frames).$1);
      final bar = s.wrist[0].lerp(s.wrist[1], 0.5);
      expect(
        (bar - s.head).dot(s.front),
        greaterThan(0.05),
        reason: 'frame $f',
      );
    }
  });

  test('leg press: the sled carries the feet along a straight rail', () {
    final press = exerciseMotions['legPress']!;
    final a = press.poses[0].ankles.$1, b = press.poses[1].ankles.$1;
    final rail = (b - a).unit;
    for (var f = 0; f < _frames; f++) {
      final ankle = Skeleton(poseAt(press, 2, f / _frames).$1).ankle[0];
      final off = (ankle - a) - rail * rail.dot(ankle - a);
      expect(off.length, lessThan(0.01), reason: 'frame $f');
    }
  });

  List<MotionPhase> phasesOf(String name) {
    final data = jsonDecode(
      File('../../docs/exercise-guides/guides.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    return [
      for (final p
          in ((data['exercises'] as Map)[name] as Map)['phases'] as List)
        MotionPhase.fromJson(p as Map<String, dynamic>),
    ];
  }

  test('lowering phases last longer than lifting ones (guides: "hạ chậm")', () {
    final squat = phasesOf('Squat'); // Hạ xuống, Đứng lên
    final weights = phaseWeights(squat);
    expect(weights[0], greaterThan(weights[1]));
    final share = weights[0] / (weights[0] + weights[1]);
    final motion = exerciseMotions['squat']!;
    expect(poseAt(motion, 2, share - 0.01, weights: weights).$2, 0);
    expect(poseAt(motion, 2, share + 0.01, weights: weights).$2, 1);
    // Curl lifts first and lowers second.
    final curl = phaseWeights(phasesOf('Dumbbell Biceps Curl'));
    expect(curl[1], greaterThan(curl[0]));
  });

  // Voluntary human movement follows the minimum-jerk profile (Flash and Hogan 1985): speed and
  // acceleration both start and end at zero, so a key pose is reached without a jolt.
  test(
    'a phase starts and ends with no speed and no acceleration (minimum jerk)',
    () {
      final motion = exerciseMotions['bicepsCurl']!;
      double u(double x) =>
          poseAt(motion, 2, x / 2).$3; // x: progress through phase 0
      const h = 1e-3;
      for (final x0 in [0.0, 1 - 2.5 * h]) {
        final a = u(x0), b = u(x0 + h), c = u(x0 + 2 * h);
        expect(
          (c - 2 * b + a).abs() / (h * h),
          lessThan(0.1),
          reason: 'acceleration at $x0',
        );
      }
      expect((u(h) - u(0)) / h, lessThan(0.01)); // speed at the key pose
      expect(u(0.5), closeTo(0.5, 1e-9));
    },
  );

  test('breathing follows the guides: in while lowering, out while lifting, steady in a hold', () {
    final squat = phasesOf('Squat');
    expect(breathAt(squat, 0, 1), closeTo(1, 1e-9)); // lungs full at the bottom
    expect(breathAt(squat, 1, 1), closeTo(0, 1e-9)); // breathed out standing up
    // Dead Bug: "Hít vào khi hạ tay chân, thở ra khi đưa về".
    final deadBug = phasesOf('Dead Bug');
    expect(breathAt(deadBug, 0, 1), closeTo(1, 1e-9));
    expect(breathAt(deadBug, 1, 1), closeTo(0, 1e-9));
    // Plank: "Tiếp tục thở đều trong lúc giữ".
    final plank = phasesOf('Plank');
    final levels = [for (var f = 0; f <= 20; f++) breathAt(plank, 0, f / 20)];
    expect(levels.reduce(max) - levels.reduce(min), greaterThan(0.9));
  });

  test('a muscle belly is widest in the middle and thin at both tendons', () {
    const path = [V3(0, 0, 0), V3(0, 0.2, 0), V3(0, 0.4, 0.1)];
    final b = bellyPoints(path);
    expect((b.first.$1 - path.first).length, lessThan(1e-9));
    expect((b.last.$1 - path.last).length, lessThan(1e-9));
    expect(b.first.$2, closeTo(0.3, 1e-9));
    expect(b.last.$2, closeTo(0.3, 1e-9));
    expect(b[b.length ~/ 2].$2, closeTo(1, 1e-9));
    expect(bellyPoints(const [V3(1, 1, 1), V3(1, 1, 1)]), isEmpty);
  });
}
