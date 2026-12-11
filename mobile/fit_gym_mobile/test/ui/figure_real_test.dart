import 'dart:math';

import 'package:fit_gym_mobile/core/ui/exercise_motions.dart';
import 'package:fit_gym_mobile/core/ui/figure3d.dart';
import 'package:fit_gym_mobile/core/ui/figure_real.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:three_js/three_js.dart' as three;

// Expected values follow human-muscle-rig's drivers.shoulder_rhythm (from 30, share 0.36,
// limit 55): upward = r(a) - 2 r(b), a = arm lifted from hanging, b = arm behind the shoulders.
void main() {
  test('a hanging arm leaves the shoulder blade where it is', () {
    expect(shoulderRhythmDegrees(const V3(0, -1, 0)), 0);
  });

  test('an arm raised forward to shoulder height turns the blade up', () {
    expect(shoulderRhythmDegrees(const V3(0, 0, 1)), closeTo(21.6, 1e-9));
  });

  test('an arm overhead turns the blade up to its limit', () {
    expect(shoulderRhythmDegrees(const V3(0, 1, 0)), closeTo(54, 1e-9));
    // Slightly behind the head: a = 177.4 degrees, b = 2.3 (below 30, no turn down).
    expect(
      shoulderRhythmDegrees(const V3(0, 0.999, -0.04)),
      closeTo(53.08, 0.01),
    );
  });

  test('an arm swung straight back turns the blade down', () {
    expect(shoulderRhythmDegrees(const V3(0, 0, -1)), closeTo(-21.6, 1e-9));
  });

  padRidesOnShins();
  grips();
}

// Holding a weight: the hands that hold close their fingers, the elbow bends about its own
// hinge, and the forearm turns the palm the way the guide says.
void grips() {
  test('a twist about an axis brings one direction onto another', () {
    final rnd = Random(7);
    V3 any() =>
        V3(rnd.nextDouble() - .5, rnd.nextDouble() - .5, rnd.nextDouble() - .5);
    for (var n = 0; n < 50; n++) {
      final u = any().unit, from = any(), to = any();
      final angle = twistAbout(u, from, to);
      final q = three.Quaternion().setFromAxisAngle(
        three.Vector3(u.x, u.y, u.z),
        angle,
      );
      V3 flat(V3 v) => (v - u * v.dot(u)).unit;
      final a = flat(from);
      final turned = three.Vector3(a.x, a.y, a.z)..applyQuaternion(q);
      final b = flat(to); // three_js stores floats in 32 bits
      expect(turned.x, closeTo(b.x, 1e-6));
      expect(turned.y, closeTo(b.y, 1e-6));
      expect(turned.z, closeTo(b.z, 1e-6));
    }
  });

  test('only hands that hold a weight, bar or handle close', () {
    Set<int> hands(String k) => exerciseMotions[k]!.grippingHands;
    expect(hands('bicepsCurl'), {0, 1});
    expect(hands('row'), {1}); // one-arm row: the other hand leans on the bench
    expect(hands('gobletSquat'), {0, 1}); // one dumbbell, cupped in both hands
    expect(hands('pullUp'), {0, 1});
    expect(hands('seatedRow'), {0, 1});
    expect(hands('barbellBenchPress'), {0, 1});
    expect(hands('pushUp'), isEmpty);
    expect(hands('benchDip'), isEmpty);
    expect(hands('plank'), isEmpty);
  });

  test('a held dumbbell lies across the palm the guide describes', () {
    double side(String k, int pose, int i, V3 dir) {
      final m = exerciseMotions[k]!;
      final s = Skeleton(m.poses[pose]);
      final h = handleAxis(s, i, m.supination);
      expect(h.dot((s.wrist[i] - s.elbow[i]).unit).abs(), lessThan(1e-9));
      return h.dot(dir).abs();
    }

    const across = V3(1, 0, 0), frontBack = V3(0, 0, 1);
    for (final pose in [0, 1]) {
      // Palms up/forward or palms to the feet: the handle runs across the body.
      expect(side('bicepsCurl', pose, 0, across), greaterThan(0.95));
      expect(side('benchPress', pose, 1, across), greaterThan(0.9));
      // Thumbs up: the handle stays in the arm's front-to-back plane, tilting with the forearm.
      expect(side('hammerCurl', pose, 1, across), lessThan(0.05));
      // Palms in at the bottom, down at the top.
      expect(side('lateralRaise', pose, 0, frontBack), greaterThan(0.8));
      // One-arm row: the handle parallel to the body.
      expect(side('row', pose, 1, frontBack), greaterThan(0.9));
    }
  });

  // The upper arm is turned so the elbow bends about its hinge; where the forearm folds and the
  // pose's elbow pole both run along the upper arm, the hinge is undefined and the arm would spin.
  test('every holding or planted arm has a clear elbow plane through the whole movement', () {
    for (final MapEntry(key: name, value: m) in exerciseMotions.entries) {
      for (var f = 0; f < 120; f++) {
        final s = Skeleton(poseAt(m, m.poses.length, f / 120).$1);
        for (final i in [0, 1]) {
          if (!m.grippingHands.contains(i) && plantedFingers(m, s, i) == null) {
            continue;
          }
          expect(
            flexorSide(s, i).length,
            greaterThan(0.3),
            reason: '$name frame $f side $i',
          );
        }
      }
    }
  });

  test('the pull-up bar runs through the closed hands, not the wrists', () {
    final m = exerciseMotions['pullUp']!;
    final (a, b) = m.bar!;
    for (final p in m.poses) {
      final s = Skeleton(p);
      for (final i in [0, 1]) {
        final grip = s.wrist[i] + (s.wrist[i] - s.elbow[i]).unit * gripReach;
        final d = (grip - a) - (b - a).unit * (grip - a).dot((b - a).unit);
        expect(d.length, lessThan(0.015), reason: 'side $i');
      }
    }
  });

  test('hammer curl is the biceps curl with the palms facing each other', () {
    final curl = exerciseMotions['bicepsCurl']!;
    final hammer = exerciseMotions['hammerCurl']!;
    expect(hammer.poses, same(curl.poses));
    expect(curl.supination, 0); // guide setup: "lòng bàn tay ngửa ra trước"
    expect(hammer.supination, -90);
  });

  // A hand that switched between planted and straight mid-movement would snap its wrist.
  test('a hand is planted through the whole movement or not at all', () {
    for (final MapEntry(key: name, value: m) in exerciseMotions.entries) {
      for (final i in [0, 1]) {
        final planted = {
          for (var f = 0; f < 240; f++)
            plantedFingers(
                  m,
                  Skeleton(poseAt(m, m.poses.length, f / 240).$1),
                  i,
                ) !=
                null,
        };
        expect(planted, hasLength(1), reason: '$name side $i');
      }
    }
  });

  // Hands pressing on the floor or a bench lie flat with the fingers forward, instead of carrying
  // on straight from the forearm into the support.
  test(
    'free hands resting on the floor or a bench are planted, fingers forward',
    () {
      final planted = <String>{};
      for (final MapEntry(key: name, value: m) in exerciseMotions.entries) {
        for (var f = 0; f < 60; f++) {
          final s = Skeleton(poseAt(m, m.poses.length, f / 60).$1);
          for (final i in [0, 1]) {
            final d = plantedFingers(m, s, i);
            if (d == null) continue;
            planted.add('$name $i');
            expect(d.y, 0, reason: '$name side $i: fingers lie flat');
            expect(d.length, closeTo(1, 1e-9));
            expect(
              d.z,
              greaterThan(0.7),
              reason: '$name side $i: fingers forward',
            );
          }
        }
      }
      // Glute bridge: arms by the sides, palms on the floor; leg extension: hands on the seat handles.
      expect(planted, {
        'pushUp 0', 'pushUp 1', 'plank 0', 'plank 1', //
        'benchDip 0', 'benchDip 1', 'row 0',
        'gluteBridge 0', 'gluteBridge 1', 'legExtension 0', 'legExtension 1',
      });
    },
  );
}

// The machine pad of the leg extension: a roller across both shins (Motra: "padded lever above
// your ankles"). It has to ride on the front of the shin through the whole movement.
void padRidesOnShins() {
  test(
    'leg extension pad rests on the front of both shins just above the ankles',
    () {
      final motion = exerciseMotions['legExtension']!;
      expect(motion.shinPad, isTrue);
      for (var f = 0; f < 40; f++) {
        final s = Skeleton(poseAt(motion, 2, f / 40).$1);
        final c = shinPadCentre(s);
        for (final i in [0, 1]) {
          final u = (s.knee[i] - s.ankle[i]).unit;
          var rel = c - s.ankle[i];
          rel = V3(0, rel.y, rel.z); // across the legs the pad spans both
          final along = rel.dot(u);
          final off = rel - u * along;
          final toes = s.toe[i] - s.ankle[i];
          final front = (toes - u * toes.dot(u)).unit;
          expect(
            along,
            inInclusiveRange(0.04, 0.12),
            reason: 'frame $f side $i',
          );
          expect(off.length, closeTo(shinRadius + shinPadRadius, 0.005));
          expect(
            off.unit.dot(front),
            greaterThan(0.9),
            reason: 'frame $f side $i',
          );
        }
      }
    },
  );
}
