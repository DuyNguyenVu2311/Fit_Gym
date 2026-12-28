import 'dart:math';

import 'package:fit_gym_mobile/features/ai/pose_frame.dart';

/// One synthetic side-view rep: stand, descend to [bottom] knee angle, rise.
class RepSpec {
  const RepSpec({
    this.bottom = 90,
    this.descent = 1.5,
    this.torso = 30,
    this.heelRise = 0,
    this.jitter = false,
    this.top = 178,
    this.shin = 0,
  });

  /// [top] is the knee angle while standing; some people never lock their knees.
  /// [shin] is how far the shin leans forward at the bottom, in degrees.
  final double bottom, descent, torso, heelRise, top, shin;
  final bool jitter;
}

/// Builds a side-view skeleton (image coords, y down) from a knee angle.
PoseFrame squatFrame(
  int ms,
  double knee,
  double torso,
  double heelRise, {
  bool mirror = false,
  double visibility = 0.9,
  double shin = 0,
}) {
  const ankle = Point(0.5, 0.9);
  final s = shin * pi / 180;
  final kneePos = Point(ankle.x + 0.2 * sin(s), ankle.y - 0.2 * cos(s));
  // Hip sits behind the knee so that angle(hip, knee, ankle) == knee.
  final k = knee * pi / 180 + s;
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
  put([0], Point(shoulder.x + 0.03, shoulder.y - 0.08));
  return PoseFrame(ms, joints);
}

/// 30 fps frames for a list of reps, with 0.5 s standing between reps.
List<PoseFrame> squatFrames(
  List<RepSpec> reps, {
  bool mirror = false,
  double visibility = 0.9,
}) {
  final frames = <PoseFrame>[];
  var ms = 0;
  void add(double knee, RepSpec rep, double heel, [double shin = 0]) {
    frames.add(
      squatFrame(
        ms,
        knee,
        rep.torso,
        heel,
        mirror: mirror,
        visibility: visibility,
        shin: shin,
      ),
    );
    ms += 33;
  }

  for (final rep in reps) {
    for (var i = 0; i < 15; i++) {
      add(rep.top, rep, 0);
    }
    final down = (rep.descent * 30).round();
    for (var i = 1; i <= down; i++) {
      add(
        rep.top - (rep.top - rep.bottom) * i / down,
        rep,
        rep.heelRise * i / down,
        rep.shin * i / down,
      );
    }
    if (rep.jitter) {
      for (final knee in [
        rep.bottom + 4,
        rep.bottom - 2,
        rep.bottom + 5,
        rep.bottom,
      ]) {
        add(knee, rep, rep.heelRise, rep.shin);
      }
    }
    for (var i = 1; i <= 30; i++) {
      add(
        rep.bottom + (rep.top - rep.bottom) * i / 30,
        rep,
        0,
        rep.shin * (1 - i / 30),
      );
    }
  }
  for (var i = 0; i < 15; i++) {
    add(reps.last.top, const RepSpec(), 0);
  }
  return frames;
}
