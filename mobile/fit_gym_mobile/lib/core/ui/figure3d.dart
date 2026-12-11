import 'dart:math';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import 'figure_real.dart';
import 'fit_tokens.dart';

/// Minimal 3D vector for the exercise figure (y up, z forward, x to the body's left).
@immutable
class V3 {
  const V3(this.x, this.y, this.z);
  final double x, y, z;

  V3 operator +(V3 o) => V3(x + o.x, y + o.y, z + o.z);
  V3 operator -(V3 o) => V3(x - o.x, y - o.y, z - o.z);
  V3 operator *(double k) => V3(x * k, y * k, z * k);
  double dot(V3 o) => x * o.x + y * o.y + z * o.z;
  V3 cross(V3 o) => V3(y * o.z - z * o.y, z * o.x - x * o.z, x * o.y - y * o.x);
  double get length => sqrt(dot(this));
  V3 get unit => length < 1e-9 ? this : this * (1 / length);
  V3 lerp(V3 o, double t) => this + (o - this) * t;
  V3 get mirrored => V3(-x, y, z);
}

typedef Pair = (V3 left, V3 right);

/// Left value and its mirror image for the right side.
Pair sym(V3 left) => (left, left.mirrored);

Pair _lerpPair(Pair a, Pair b, double t) =>
    (a.$1.lerp(b.$1, t), a.$2.lerp(b.$2, t));

// Segment lengths in metres for an adult of about 1.75 m.
const thighLength = 0.43, shinLength = 0.42;

/// Drawn radius of the shin, and of the leg extension's roller pad that rests on it.
const shinRadius = 0.042, shinPadRadius = 0.045;
const upperArmLength = 0.30, forearmLength = 0.27;
const _hipHalf = 0.09, _shoulderHalf = 0.19, _shoulderUp = 0.48;
const _lat = V3(1, 0, 0);

/// Middle and end joint of a two-bone chain from [root] towards [target], bent towards [pole].
/// The end stops short of the target when it is out of reach, so bone lengths never change.
(V3, V3) solveTwoBone(V3 root, V3 target, double l1, double l2, V3 pole) {
  final d = target - root;
  final dist = d.length.clamp((l1 - l2).abs() + 1e-3, l1 + l2 - 1e-4);
  final dir = d.unit;
  final along = (l1 * l1 - l2 * l2 + dist * dist) / (2 * dist);
  final h = sqrt(max(0, l1 * l1 - along * along));
  var side = pole - dir * dir.dot(pole);
  if (side.length < 1e-6) {
    side = dir.cross(_lat).length > 1e-6
        ? dir.cross(_lat)
        : dir.cross(const V3(0, 0, 1));
  }
  final mid = root + dir * along + side.unit * h;
  return (mid, mid + (target - mid).unit * l2);
}

/// One key pose. [trunk] is the trunk angle from vertical, tilting forward about the left–right axis:
/// 0 upright, π/2 face down with the head forward, −π/2 face up with the head back.
@immutable
class Pose {
  const Pose({
    required this.pelvis,
    this.trunk = 0,
    required this.ankles,
    required this.wrists,
    this.wristsFromShoulders = false,
    this.kneePoles = (const V3(0.2, 0, 1), const V3(-0.2, 0, 1)),
    this.elbowPoles = (const V3(0, 0, -1), const V3(0, 0, -1)),
    this.toes = (const V3(0, -0.06, 0.18), const V3(0, -0.06, 0.18)),
    this.scapula = const V3(0, 0, 0),
  });

  final V3 pelvis;
  final double trunk;
  final Pair ankles, wrists, kneePoles, elbowPoles, toes;
  final bool wristsFromShoulders;

  /// Left shoulder moved by the shoulder blade, in the trunk's frame: x outwards, y up the trunk
  /// (elevation +, depression −), z forwards (protraction +, retraction −). The right side mirrors it.
  final V3 scapula;

  Pose lerp(Pose o, double t) => Pose(
    pelvis: pelvis.lerp(o.pelvis, t),
    trunk: trunk + (o.trunk - trunk) * t,
    ankles: _lerpPair(ankles, o.ankles, t),
    wrists: _lerpPair(wrists, o.wrists, t),
    wristsFromShoulders: wristsFromShoulders,
    kneePoles: _lerpPair(kneePoles, o.kneePoles, t),
    elbowPoles: _lerpPair(elbowPoles, o.elbowPoles, t),
    toes: _lerpPair(toes, o.toes, t),
    scapula: scapula.lerp(o.scapula, t),
  );
}

/// Spherical interpolation between two directions (unit vectors), as three.js `Quaternion.slerp` does for rotations.
V3 slerpDirection(V3 a, V3 b, double t) {
  final angle = acos(a.dot(b).clamp(-1.0, 1.0));
  if (angle < 1e-4) return a.lerp(b, t).unit;
  final s = sin(angle);
  return a * (sin((1 - t) * angle) / s) + b * (sin(t * angle) / s);
}

/// Pose [u] of the way from [a] to [b]. Each limb bone turns from its direction in [a] to its
/// direction in [b], so a hand or foot moves on an arc about its joints (a curl turns the forearm
/// about a still elbow) instead of on a straight line that drags the elbow around. A hand or foot
/// that stays put in both poses (on the floor, a bench, a fixed handle) keeps its place.
Pose blendPoses(Pose a, Pose b, double u) {
  final base = a.lerp(b, u);
  final sa = Skeleton(a), sb = Skeleton(b), s = Skeleton(base);
  V3 limb(
    int i,
    List<V3> Function(Skeleton) roots,
    List<V3> Function(Skeleton) mids,
    List<V3> Function(Skeleton) tips,
    double l1,
    double l2,
  ) {
    final (ra, ma, ta) = (roots(sa)[i], mids(sa)[i], tips(sa)[i]);
    final (rb, mb, tb) = (roots(sb)[i], mids(sb)[i], tips(sb)[i]);
    if ((ta - tb).length < 1e-3) return ta.lerp(tb, u);
    final upper = slerpDirection((ma - ra).unit, (mb - rb).unit, u);
    final lower = slerpDirection((ta - ma).unit, (tb - mb).unit, u);
    return roots(s)[i] + upper * l1 + lower * l2;
  }

  Pair pair(V3 Function(int) f) => (f(0), f(1));
  Pair poles(Pair p, Pair q) => (
    slerpDirection(p.$1.unit, q.$1.unit, u),
    slerpDirection(p.$2.unit, q.$2.unit, u),
  );
  return Pose(
    pelvis: base.pelvis,
    trunk: base.trunk,
    scapula: base.scapula,
    toes: base.toes,
    ankles: pair(
      (i) => limb(
        i,
        (k) => k.hip,
        (k) => k.knee,
        (k) => k.ankle,
        thighLength,
        shinLength,
      ),
    ),
    wrists: pair(
      (i) => limb(
        i,
        (k) => k.shoulder,
        (k) => k.elbow,
        (k) => k.wrist,
        upperArmLength,
        forearmLength,
      ),
    ),
    kneePoles: poles(a.kneePoles, b.kneePoles),
    elbowPoles: poles(a.elbowPoles, b.elbowPoles),
  );
}

/// [heel]: the back of the heel bone, [t] × 6 cm behind the ankle (opposite the toes); it rises when the heel lifts.
enum Seg { trunk, thigh, shin, heel, upperArm, forearm }

/// Joint positions of one pose. Side index 0 = left (+x), 1 = right.
class Skeleton {
  Skeleton(Pose p)
    : axis = V3(0, cos(p.trunk), sin(p.trunk)),
      pelvis = p.pelvis {
    front = _lat.cross(axis);
    head = pelvis + axis * 0.70;
    neck = pelvis + axis * 0.56;
    for (final s in [0, 1]) {
      final out = _lat * (s == 0 ? 1.0 : -1.0);
      hip[s] = pelvis + out * _hipHalf;
      final blade = p.scapula;
      shoulder[s] =
          pelvis +
          axis * (_shoulderUp + blade.y) +
          front * blade.z +
          out * (_shoulderHalf + blade.x);
      legFront[s] = s == 0 ? p.kneePoles.$1 : p.kneePoles.$2;
      final leg = solveTwoBone(
        hip[s],
        s == 0 ? p.ankles.$1 : p.ankles.$2,
        thighLength,
        shinLength,
        legFront[s],
      );
      knee[s] = leg.$1;
      ankle[s] = leg.$2;
      toe[s] = ankle[s] + (s == 0 ? p.toes.$1 : p.toes.$2);
      final w = s == 0 ? p.wrists.$1 : p.wrists.$2;
      final elbowPole = s == 0 ? p.elbowPoles.$1 : p.elbowPoles.$2;
      final arm = solveTwoBone(
        shoulder[s],
        p.wristsFromShoulders ? shoulder[s] + w : w,
        upperArmLength,
        forearmLength,
        elbowPole,
      );
      elbow[s] = arm.$1;
      wrist[s] = arm.$2;
      // The flexor side of the arm faces away from where the elbow points.
      armFront[s] = elbowPole * -1;
    }
  }

  final V3 axis, pelvis;
  late final V3 front, head, neck;
  final hip = List.filled(2, const V3(0, 0, 0));
  final shoulder = List.filled(2, const V3(0, 0, 0));
  final knee = List.filled(2, const V3(0, 0, 0));
  final ankle = List.filled(2, const V3(0, 0, 0));
  final toe = List.filled(2, const V3(0, 0, 0));
  final elbow = List.filled(2, const V3(0, 0, 0));
  final wrist = List.filled(2, const V3(0, 0, 0));
  final legFront = List.filled(2, const V3(0, 0, 1));
  final armFront = List.filled(2, const V3(0, 0, 1));

  Iterable<V3> get points => [
    head,
    pelvis,
    ...hip,
    ...shoulder,
    ...knee,
    ...ankle,
    ...toe,
    ...elbow,
    ...wrist,
  ];

  /// Point on a body segment: [t] along it, then [front] towards its anterior side and [out] away from the midline.
  V3 at(Seg seg, int side, double t, double front, double out) {
    final o = _lat * (side == 0 ? out : -out);
    return o +
        switch (seg) {
          Seg.trunk => pelvis + axis * (t * 0.56) + this.front * front,
          Seg.thigh => _limb(hip[side], knee[side], legFront[side], t, front),
          Seg.shin => _limb(knee[side], ankle[side], legFront[side], t, front),
          Seg.heel => ankle[side] + (ankle[side] - toe[side]).unit * (0.06 * t),
          Seg.upperArm => _limb(
            shoulder[side],
            elbow[side],
            armFront[side],
            t,
            front,
          ),
          Seg.forearm => _limb(
            elbow[side],
            wrist[side],
            armFront[side],
            t,
            front,
          ),
        };
  }

  static V3 _limb(V3 a, V3 b, V3 pole, double t, double front) {
    final axis = (b - a).unit;
    final f = pole - axis * axis.dot(pole);
    return a + (b - a) * t + (f.length < 1e-6 ? f : f.unit) * front;
  }
}

typedef Att = (Seg seg, double t, double front, double out);

/// Muscle paths origin → (wrap points) → insertion on the left side; the right side mirrors them.
/// Placement is illustrative, following the origin/insertion text in docs/exercise-guides.
const muscleAttachments = <String, List<Att>>{
  'gluteusMaximus': [
    (Seg.trunk, -0.04, -0.10, 0.06),
    (Seg.thigh, 0.25, -0.05, 0.02),
  ],
  'gluteusMedius': [
    (Seg.trunk, 0.12, -0.02, 0.13),
    (Seg.thigh, 0.0, 0.0, 0.07),
  ],
  'quadriceps': [
    (Seg.trunk, -0.04, 0.08, 0.09),
    (Seg.thigh, 1.0, 0.07, 0.0),
    (Seg.shin, 0.12, 0.045, 0.0),
  ],
  'hamstrings': [
    (Seg.trunk, -0.16, -0.07, 0.07),
    (Seg.thigh, 0.95, -0.06, 0.0),
    (Seg.shin, 0.10, -0.04, 0.0),
  ],
  'adductorMagnus': [
    (Seg.trunk, -0.16, -0.03, 0.03),
    (Seg.thigh, 0.9, -0.02, -0.03),
  ],
  'erectorSpinae': [
    (Seg.trunk, 0.02, -0.12, 0.04),
    (Seg.trunk, 0.85, -0.10, 0.04),
  ],
  'rectusAbdominis': [
    (Seg.trunk, 0.0, 0.12, 0.035),
    (Seg.trunk, 0.65, 0.14, 0.05),
  ],
  'transversusAbdominis': [
    (Seg.trunk, 0.22, 0.09, 0.15),
    (Seg.trunk, 0.22, 0.13, 0.0),
  ],
  'obliques': [(Seg.trunk, 0.58, 0.08, 0.15), (Seg.trunk, 0.10, 0.12, 0.04)],
  'pectoralisMajor': [
    (Seg.trunk, 0.80, 0.13, 0.03),
    (Seg.upperArm, 0.15, 0.03, 0.0),
  ],
  'deltoid': [(Seg.trunk, 0.93, 0.0, 0.21), (Seg.upperArm, 0.45, 0.0, 0.05)],
  'latissimusDorsi': [
    (Seg.trunk, 0.25, -0.10, 0.07),
    (Seg.upperArm, 0.12, 0.02, 0.0),
  ],
  'trapezius': [(Seg.trunk, 1.05, -0.06, 0.0), (Seg.trunk, 0.93, -0.02, 0.19)],
  'rhomboidMajor': [
    (Seg.trunk, 0.80, -0.12, 0.02),
    (Seg.trunk, 0.72, -0.10, 0.12),
  ],
  'bicepsBrachii': [
    (Seg.upperArm, 0.0, 0.04, 0.0),
    (Seg.upperArm, 0.7, 0.06, 0.0),
    (Seg.forearm, 0.12, 0.03, 0.0),
  ],
  'brachialis': [
    (Seg.upperArm, 0.5, 0.035, 0.0),
    (Seg.forearm, 0.08, 0.02, 0.0),
  ],
  'gastrocnemius': [
    (Seg.thigh, 0.95, -0.05, 0.0),
    (Seg.shin, 0.35, -0.065, 0.0),
    (Seg.shin, 0.9, -0.04, 0.0),
    (Seg.heel, 1.0, 0.0, 0.0),
  ],
  'soleus': [
    (Seg.shin, 0.2, -0.05, 0.02),
    (Seg.shin, 0.6, -0.055, 0.02),
    (Seg.shin, 0.9, -0.04, 0.0),
    (Seg.heel, 1.0, 0.0, 0.0),
  ],
  'tricepsBrachii': [
    (Seg.upperArm, 0.05, -0.045, 0.0),
    (Seg.upperArm, 1.0, -0.05, 0.0),
    (Seg.forearm, 0.0, -0.05, 0.0),
  ],
};

const _armMuscles = {
  'pectoralisMajor',
  'deltoid',
  'latissimusDorsi',
  'bicepsBrachii',
  'brachialis',
  'tricepsBrachii',
};

/// Points of [muscle] on [side] in this skeleton.
List<V3> musclePath(Skeleton s, String muscle, int side) => [
  for (final (seg, t, front, out) in muscleAttachments[muscle]!)
    s.at(seg, side, t, front, out),
];

double pathLength(List<V3> p) {
  var sum = 0.0;
  for (var i = 1; i < p.length; i++) {
    sum += (p[i] - p[i - 1]).length;
  }
  return sum;
}

/// Material of a piece of equipment: powder-coated steel frame, leather cushion, polished chrome
/// bar or pulley, cast-iron weight stack, or FitGym red anodized accent (cam hub, selector pin).
enum PropKind { frame, pad, metal, weight, accent }

@immutable
class Box3 {
  const Box3(this.min, this.max, {this.kind = PropKind.frame, this.tilt = 0});
  final V3 min, max;
  final PropKind kind;
  /// Pitch tilt in radians about the left–right (x) axis around the box centre.
  final double tilt;
}

/// Round bar, tube or roller pad from [a] to [b].
@immutable
class Rod3 {
  const Rod3(this.a, this.b, {this.radius = 0.03, this.kind = PropKind.metal});
  final V3 a, b;
  final double radius;
  final PropKind kind;
}

/// Key poses of one exercise plus its equipment. Guide phase i runs from pose i to pose i+1 (cyclic).
@immutable
class Motion {
  const Motion({
    required this.poses,
    this.boxes = const [],
    this.rods = const [],
    this.bar,
    this.dumbbells = const {},
    this.armSides = const {0, 1},
    this.yaw = 1.05,
    this.handBar = false,
    this.cable,
    this.footPlate = false,
    this.shinPad = false,
    this.curlPad = false,
    this.weightStack,
    this.supination = -90,
  });

  final List<Pose> poses;
  final List<Box3> boxes;
  final List<Rod3> rods;
  final (V3, V3)? bar;
  final Set<int> dumbbells, armSides;
  final double yaw;

  /// A bar held in both hands (barbell, cable handle bar), moving with them.
  final bool handBar;

  /// Pulley the cable runs to from between the hands.
  final V3? cable;

  /// Machine foot plate under both feet, moving with them (leg press).
  final bool footPlate;

  /// Machine roller pad on the front of both shins above the ankles, moving with them, on a
  /// lever from the knee (leg extension).
  final bool shinPad;

  /// Machine roller pad on the back of both ankles, moving with them on a rear lever (lying leg curl).
  final bool curlPad;

  /// Base centre (x, y_bottom, z) of an animated cast-iron weight stack that rises and falls
  /// with each rep on cable or selectorized machines.
  final V3? weightStack;

  /// Forearm turn of the holding hands, in degrees of human-muscle-rig's radius supination: 0
  /// turns the palm to the inside of the bent elbow (biceps curl), -90 a quarter turn in from
  /// there (hammer curl; palms forward on a press or pull-up), down to the rig's limit -170.
  final double supination;

  /// Hands holding a dumbbell, bar or cable handle; these close their fingers.
  Set<int> get grippingHands =>
      dumbbells.isNotEmpty || handBar || bar != null || cable != null
      ? armSides
      : const {};
}

/// How far past the wrist a closed hand holds its handle, along the forearm.
const gripReach = 0.035;

/// Direction, square to the upper arm, that the inside of elbow [i] faces: where the bent forearm
/// folds to, plus the pose's elbow pole for a straight arm. Either alone fails somewhere (straight
/// arm; pole along the upper arm), the sum only if both do.
V3 flexorSide(Skeleton s, int i) {
  final u = (s.elbow[i] - s.shoulder[i]).unit;
  V3 square(V3 v) => v - u * v.dot(u);
  return square((s.wrist[i] - s.elbow[i]).unit) + square(s.armFront[i].unit);
}

/// Line of a handle held in hand [i] with the forearm turned [supination] degrees (see
/// [Motion.supination]). At 0 the palm faces the inside of the elbow; turning in moves it towards
/// the elbow's hinge axis, the same way on both sides. The handle runs across the palm.
V3 handleAxis(Skeleton s, int i, double supination) {
  final u = (s.elbow[i] - s.shoulder[i]).unit;
  final w = (s.wrist[i] - s.elbow[i]).unit;
  final hinge = u.cross(flexorSide(s, i)).unit;
  final palm0 = hinge.cross(w).unit;
  final inward = hinge * (i == 0 ? 1.0 : -1.0);
  final a = -supination * pi / 180;
  final palm = palm0 * cos(a) + inward * sin(a);
  return w.cross(palm).unit;
}

/// Finger direction of free hand [i] if it rests on the floor or a box top (push-up, plank, bench
/// dip, the bench hand of a row), else null. The hand then lies flat, palm down: fingers along a
/// level forearm (forearm plank), else forward.
V3? plantedFingers(Motion m, Skeleton s, int i) {
  if (m.grippingHands.contains(i)) return null;
  final w = s.wrist[i];
  bool on(double top) => w.y - top > -0.02 && w.y - top < 0.06;
  final rests =
      on(0) ||
      m.boxes.any(
        (b) =>
            on(b.max.y) &&
            w.x > b.min.x - 0.05 &&
            w.x < b.max.x + 0.05 &&
            w.z > b.min.z - 0.05 &&
            w.z < b.max.z + 0.05,
      );
  if (!rests) return null;
  final f = w - s.elbow[i];
  final level = V3(f.x, 0, f.z);
  return f.y.abs() < 0.5 * f.length ? level.unit : const V3(0, 0, 1);
}

/// Centre of the leg extension pad: 7 cm up the shin from the ankle, touching its front.
V3 shinPadCentre(Skeleton s) {
  var sum = const V3(0, 0, 0);
  for (final i in [0, 1]) {
    final up = (s.knee[i] - s.ankle[i]).unit;
    final toes = s.toe[i] - s.ankle[i];
    final front = (toes - up * toes.dot(up)).unit;
    sum = sum + s.ankle[i] + up * 0.07 + front * (shinRadius + shinPadRadius);
  }
  return sum * 0.5;
}

/// One phase of the guide: muscles that shorten (co) or lengthen (giãn) during it.
@immutable
class MotionPhase {
  const MotionPhase(
    this.name, {
    this.contract = const [],
    this.lengthen = const [],
    this.isometric = false,
  });

  factory MotionPhase.fromJson(Map<String, dynamic> j) => MotionPhase(
    j['name'] as String,
    contract: [for (final k in j['contract'] as List? ?? const []) k as String],
    lengthen: [for (final k in j['lengthen'] as List? ?? const []) k as String],
    isometric: j['isometric'] == true,
  );

  final String name;
  final List<String> contract, lengthen;
  final bool isometric;
}

/// How contracted each muscle is (0 = fully lengthened, 1 = fully contracted) at [u] through phase [index].
Map<String, double> muscleIntensity(
  List<MotionPhase> phases,
  int index,
  double u,
) {
  double endOf(MotionPhase p, String k) => p.contract.contains(k) ? 1 : 0;
  bool touches(MotionPhase p, String k) =>
      p.contract.contains(k) || p.lengthen.contains(k);
  double valueOf(String k) {
    // The cycle repeats, so it starts where the last phase touching k left it.
    var v = endOf(phases.lastWhere((p) => touches(p, k)), k);
    for (final p in phases.take(index)) {
      if (touches(p, k)) v = endOf(p, k);
    }
    final p = phases[index];
    if (p.isometric && p.contract.contains(k)) return 1;
    if (p.contract.contains(k)) return v + (1 - v) * u;
    if (p.lengthen.contains(k)) return v * (1 - u);
    return v;
  }

  return {
    for (final k in {
      for (final p in phases) ...[...p.contract, ...p.lengthen],
    })
      k: valueOf(k),
  };
}

/// How much longer a lowering phase (muscles only lengthen) or a hold lasts than a lifting phase.
/// The guides ask to lower "chậm" and to breathe evenly in a hold but give no number.
/// shortcut: 1.5 is illustrative, replace it once a cited tempo is adopted.
const slowPhaseFactor = 1.5;

bool _lowering(MotionPhase p) => p.contract.isEmpty && p.lengthen.isNotEmpty;

/// Relative length of each phase of the cycle.
List<double> phaseWeights(List<MotionPhase> phases) => [
  for (final p in phases) _lowering(p) || p.isometric ? slowPhaseFactor : 1.0,
];

/// How full the lungs are (0 out, 1 in) at [u] through phase [index], after the guides' breathing
/// steps: breathe in while lowering and out while lifting or pushing (a movement with no lowering
/// phase, such as Dead Bug, breathes in during its first phase); breathe evenly through a hold.
double breathAt(List<MotionPhase> phases, int index, double u) {
  if (phases.isEmpty) return 0;
  final p = phases[index];
  if (p.isometric) return 0.5 - 0.5 * cos(2 * pi * u);
  final inhale = phases.any(_lowering) ? _lowering(p) : index == 0;
  final s = u * u * (3 - 2 * u);
  return inhale ? s : 1 - s;
}

/// Pose shown at [t] (0–1) through the cycle. Each phase eases out of one key pose and into the next
/// (minimum jerk), so the figure only comes to rest for an instant where the movement turns around.
/// [weights] stretch phases relative to each other (see [phaseWeights]); equal when omitted.
(Pose, int, double) poseAt(
  Motion m,
  int phaseCount,
  double t, {
  List<double>? weights,
}) {
  final n = max(1, phaseCount);
  final w = weights ?? List.filled(n, 1.0);
  var x = t * w.fold(0.0, (a, b) => a + b);
  var i = 0;
  while (i < n - 1 && x >= w[i]) {
    x -= w[i];
    i++;
  }
  x = (x / w[i]).clamp(0.0, 1.0);
  // Minimum-jerk profile of human point-to-point movement (Flash and Hogan 1985): speed and
  // acceleration are zero at both key poses, so phases join without a jolt.
  final u = x * x * x * (10 + x * (6 * x - 15));
  final a = m.poses[i % m.poses.length], b = m.poses[(i + 1) % m.poses.length];
  return (identical(a, b) ? a : blendPoses(a, b, u), i, u);
}

/// Rotatable 3D figure that plays the exercise and colours each worked muscle by whether
/// it is contracting or lengthening in the current phase.
class ExerciseFigure3D extends StatefulWidget {
  const ExerciseFigure3D({
    super.key,
    required this.motion,
    required this.phases,
    this.primary = const [],
    this.secondary = const [],
    this.names = const {},
    this.marks = const [],
    this.focus,
  });

  final Motion motion;
  final List<MotionPhase> phases;
  final List<String> primary, secondary;

  /// Muscle key → Vietnamese name, for the phase caption.
  final Map<String, String> names;

  /// Posture anchors (`spine`, `knee`, …) drawn as numbered badges 1, 2, 3…
  final List<String> marks;

  /// Muscle whose origin and insertion get labelled.
  final String? focus;

  @override
  State<ExerciseFigure3D> createState() => _ExerciseFigure3DState();
}

class _ExerciseFigure3DState extends State<ExerciseFigure3D>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: _cycle,
  );
  late double _yaw = widget.motion.yaw;
  double _pitch = 0.18;
  bool _playing = true, _slow = false, _reduced = false;

  /// Skinned 3D person instead of the drawn figure, where the renderer runs.
  bool _real = realFigureSupported;
  late RealFigureFrame _frame = RealFigureFrame(widget.motion);

  List<double> get _weights =>
      widget.phases.isEmpty ? const [1.0] : phaseWeights(widget.phases);

  Duration get _cycle => Duration(
    milliseconds: (2400 * _weights.fold(0.0, (a, b) => a + b) * (_slow ? 2 : 1))
        .round(),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MediaQuery.disableAnimationsOf(context);
    if (_reduced) {
      _playing = false;
      _clock
        ..stop()
        ..value = _peak();
    } else if (_playing && !_clock.isAnimating) {
      _clock.repeat();
    }
  }

  /// End of the phase that contracts the most muscles: the pose held when motion is reduced.
  double _peak() {
    final n = widget.phases.length;
    if (n == 0) return 0;
    var best = 0;
    for (var i = 1; i < n; i++) {
      if (widget.phases[i].contract.length >
          widget.phases[best].contract.length) {
        best = i;
      }
    }
    final w = _weights;
    final total = w.fold(0.0, (a, b) => a + b);
    return (w.take(best).fold(0.0, (a, b) => a + b) + 0.99 * w[best]) / total;
  }

  void _toggle() => setState(() {
    _playing = !_playing;
    _playing ? _clock.repeat() : _clock.stop();
  });

  void _toggleSpeed() => setState(() {
    _slow = !_slow;
    _clock.duration = _cycle;
    if (_playing) _clock.repeat();
  });

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  String _names(List<String> keys) =>
      keys.map((k) => widget.names[k] ?? k).join(', ');

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _clock,
    builder: (context, _) {
      final (pose, index, u) = poseAt(
        widget.motion,
        widget.phases.length,
        _clock.value,
        weights: _weights,
      );
      final phase = widget.phases.isEmpty ? null : widget.phases[index];
      final intensity = phase == null
          ? const <String, double>{}
          : muscleIntensity(widget.phases, index, u);
      if (!identical(_frame.motion, widget.motion)) {
        _frame = RealFigureFrame(widget.motion);
      }
      _frame
        ..pose = pose
        ..intensity = intensity
        ..primary = widget.primary
        ..secondary = widget.secondary
        ..focus = widget.focus
        ..yaw = _yaw
        ..pitch = _pitch;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            label: 'Mô hình 3D động tác, kéo để xoay',
            child: GestureDetector(
              key: const ValueKey('figure3d-canvas'),
              onPanUpdate: (d) => setState(() {
                _yaw -= d.delta.dx * 0.01;
                _pitch = (_pitch + d.delta.dy * 0.01).clamp(-0.9, 0.9);
              }),
              child: AspectRatio(
                aspectRatio: 1,
                // Clip: the floor plane reaches past the frame when the figure is rotated.
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(FitRadius.card),
                  child: ColoredBox(
                    color: FitColors.t1,
                    child: _real
                        ? RealFigureView(key: ObjectKey(_frame), frame: _frame)
                        : CustomPaint(
                            painter: _FigurePainter(
                              motion: widget.motion,
                              pose: pose,
                              intensity: intensity,
                              primary: widget.primary,
                              secondary: widget.secondary,
                              marks: widget.marks,
                              focus: widget.focus,
                              yaw: _yaw,
                              pitch: _pitch,
                              breath: breathAt(widget.phases, index, u),
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              if (!_reduced) ...[
                IconButton(
                  tooltip: _playing ? 'Tạm dừng' : 'Phát',
                  onPressed: _toggle,
                  icon: Icon(
                    _playing ? LucideIcons300.pause : LucideIcons300.play,
                  ),
                ),
                TextButton(
                  onPressed: _toggleSpeed,
                  child: Text(_slow ? 'Chậm 0,5×' : 'Tốc độ 1×'),
                ),
              ],
              if (realFigureSupported)
                TextButton(
                  onPressed: () => setState(() => _real = !_real),
                  child: Text(_real ? 'Xem sơ đồ cơ' : 'Xem người 3D'),
                ),
              const Spacer(),
              Text('Kéo để xoay', style: FitText.caption13),
            ],
          ),
          // CC BY 4.0 asks for the credit wherever the model is shown.
          if (_real)
            Text(
              'Mô hình 3D: human-muscle-rig (Robin Neubauer), từ BodyParts3D (DBCLS), CC BY 4.0',
              style: FitText.caption13,
            ),
          if (phase != null) ...[
            Text(phase.name, style: FitText.section15),
            const SizedBox(height: 2),
            Text(
              [
                if (phase.contract.isNotEmpty)
                  '${phase.isometric ? 'Gồng giữ' : 'Co'}: ${_names(phase.contract)}',
                if (phase.lengthen.isNotEmpty)
                  'Giãn: ${_names(phase.lengthen)}',
              ].join(' · '),
              style: FitText.body14,
            ),
            const SizedBox(height: 4),
            Text(
              _real
                  ? 'Vùng đỏ đậm: cơ đang co. Đỏ nhạt: cơ đang giãn. Nguyên ủy, bám tận xem ở sơ đồ cơ.'
                  : 'Đỏ đậm, phồng: cơ đang co. Đỏ nhạt, dẹt: cơ đang giãn. Chấm tròn: nguyên ủy; vòng tròn: bám tận.',
              style: FitText.caption13,
            ),
          ],
        ],
      );
    },
  );
}

/// Points along a muscle [path] (evenly spaced by length) with the belly width there:
/// 1 at the middle, 0.3 at the tendons.
List<(V3, double)> bellyPoints(List<V3> path, {int n = 12}) {
  final cum = <double>[0];
  for (var i = 1; i < path.length; i++) {
    cum.add(cum.last + (path[i] - path[i - 1]).length);
  }
  if (cum.last < 1e-6) return const [];
  final out = <(V3, double)>[];
  var j = 1;
  for (var i = 0; i <= n; i++) {
    final d = cum.last * i / n;
    while (j < path.length - 1 && cum[j] < d) {
      j++;
    }
    final span = cum[j] - cum[j - 1];
    final t = span < 1e-9 ? 0.0 : ((d - cum[j - 1]) / span).clamp(0.0, 1.0);
    out.add((path[j - 1].lerp(path[j], t), 0.3 + 0.7 * sin(pi * i / n)));
  }
  return out;
}

/// Belly half-width of each muscle in metres, before contraction swells it.
const muscleBellyRadius = <String, double>{
  'gluteusMaximus': 0.075,
  'gluteusMedius': 0.05,
  'quadriceps': 0.07,
  'hamstrings': 0.055,
  'adductorMagnus': 0.045,
  'erectorSpinae': 0.035,
  'rectusAbdominis': 0.05,
  'transversusAbdominis': 0.04,
  'obliques': 0.045,
  'pectoralisMajor': 0.07,
  'deltoid': 0.055,
  'latissimusDorsi': 0.07,
  'trapezius': 0.05,
  'rhomboidMajor': 0.035,
  'bicepsBrachii': 0.04,
  'brachialis': 0.03,
  'gastrocnemius': 0.045,
  'soleus': 0.035,
  'tricepsBrachii': 0.042,
};

/// Lie under other muscles: drawn only when worked.
const _deepMuscles = {'transversusAbdominis', 'brachialis', 'rhomboidMajor'};

class _FigurePainter extends CustomPainter {
  _FigurePainter({
    required this.motion,
    required this.pose,
    required this.intensity,
    required this.primary,
    required this.secondary,
    required this.marks,
    required this.focus,
    required this.yaw,
    required this.pitch,
    this.breath = 0,
  });

  final Motion motion;
  final Pose pose;
  final Map<String, double> intensity;
  final List<String> primary, secondary, marks;
  final String? focus;
  final double yaw, pitch;

  /// Lungs 0 (out) to 1 (in): the chest widens a little when breathing in.
  final double breath;

  static const _bodyNear = Color(0xFF8C867B), _bodyFar = Color(0xFF4E4A44);
  static const _kindColor = {
    PropKind.frame: Color(0xFF3A3F47),
    PropKind.pad: Color(0xFF14161A),
    PropKind.metal: Color(0xFFD6DCE4),
    PropKind.weight: Color(0xFF23262C),
    PropKind.accent: Color(0xFFD93829),
  };

  @override
  void paint(Canvas canvas, Size size) {
    // Fixed camera per exercise, fitted to every key pose so the figure does not jump.
    final all = [for (final p in motion.poses) ...Skeleton(p).points];
    var lo = all.first, hi = all.first;
    for (final p in all) {
      lo = V3(min(lo.x, p.x), min(lo.y, p.y), min(lo.z, p.z));
      hi = V3(max(hi.x, p.x), max(hi.y, p.y), max(hi.z, p.z));
    }
    final centre = lo.lerp(hi, 0.5);
    final radius = max(
      0.6,
      all.map((p) => (p - centre).length).reduce(max) + 0.15,
    );
    final k = size.shortestSide * 0.48 / radius;
    final mid = size.center(Offset.zero);

    (Offset, double) project(V3 p) {
      final q = p - centre;
      final x1 = q.x * cos(yaw) - q.z * sin(yaw);
      final z1 = q.x * sin(yaw) + q.z * cos(yaw);
      final y1 = q.y * cos(pitch) - z1 * sin(pitch);
      return (mid + Offset(x1, -y1) * k, q.y * sin(pitch) + z1 * cos(pitch));
    }

    Color shade(double depth) =>
        Color.lerp(_bodyFar, _bodyNear, (depth / radius + 1) / 2)!;

    final s = Skeleton(pose);
    // Painter's algorithm: collect everything with a depth, draw far to near.
    final items = <(double, void Function())>[];

    void capsule(V3 a, V3 b, double r, {Color? color}) {
      final (pa, da) = project(a);
      final (pb, db) = project(b);
      final depth = (da + db) / 2;
      items.add((
        depth,
        () {
          canvas.drawLine(
            pa,
            pb,
            Paint()
              ..color = color ?? shade(depth)
              ..strokeWidth = 2 * r * k
              ..strokeCap = StrokeCap.round,
          );
          // Soft highlight on the upper-left edge reads as volume.
          final lift = const Offset(-0.3, -0.3) * r * k;
          canvas.drawLine(
            pa + lift,
            pb + lift,
            Paint()
              ..color = Colors.white.withValues(alpha: 0.10)
              ..strokeWidth = 0.7 * r * k
              ..strokeCap = StrokeCap.round,
          );
        },
      ));
    }

    canvas.drawPath(
      Path()..addPolygon([
        for (final (x, z) in const [
          (-1.0, -1.0),
          (1.0, -1.0),
          (1.0, 1.1),
          (-1.0, 1.1),
        ])
          project(V3(centre.x + x, 0, centre.z + z)).$1,
      ], true),
      Paint()..color = const Color(0xFF2C2A27),
    );

    const faces = [
      [0, 1, 3, 2],
      [4, 5, 7, 6],
      [0, 1, 5, 4],
      [2, 3, 7, 6],
      [0, 2, 6, 4],
      [1, 3, 7, 5],
    ];
    for (final b in motion.boxes) {
      final base = _kindColor[b.kind]!;
      final mid = b.min.lerp(b.max, 0.5);
      final ct = cos(b.tilt), st = sin(b.tilt);
      V3 corner(double x, double y, double z) {
        if (b.tilt == 0) return V3(x, y, z);
        final dy = y - mid.y, dz = z - mid.z;
        return V3(x, mid.y + dy * ct - dz * st, mid.z + dy * st + dz * ct);
      }

      final c = [
        for (final x in [b.min.x, b.max.x])
          for (final y in [b.min.y, b.max.y])
            for (final z in [b.min.z, b.max.z]) corner(x, y, z),
      ];
      for (final (i, f) in faces.indexed) {
        final pts = [for (final j in f) project(c[j])];
        // Faces sit slightly behind a body part at the same depth (the body rests on them).
        items.add((
          pts.map((p) => p.$2).reduce((a, b) => a + b) / 4 - 0.05,
          () => canvas.drawPath(
            Path()..addPolygon([for (final p in pts) p.$1], true),
            Paint()..color = Color.lerp(base, Colors.black, i == 3 ? 0 : 0.25)!,
          ),
        ));
      }
    }
    for (final r in motion.rods) {
      capsule(r.a, r.b, r.radius, color: _kindColor[r.kind]);
    }
    if (motion.bar case (final a, final b)) {
      capsule(a, b, 0.018, color: const Color(0xFF9A948A));
    }

    capsule(s.pelvis, s.pelvis + s.axis * 0.25, 0.13);
    capsule(
      s.pelvis + s.axis * 0.25,
      s.neck - s.axis * 0.04,
      0.145 * (1 + 0.06 * breath),
    );
    capsule(s.hip[0], s.hip[1], 0.09);
    capsule(s.shoulder[0], s.shoulder[1], 0.065);
    capsule(s.neck - s.axis * 0.05, s.neck + s.axis * 0.05, 0.045);
    for (final i in [0, 1]) {
      // Bones are slimmer than before: the muscle bellies on top give the limb its bulk.
      capsule(s.hip[i], s.knee[i], 0.06);
      capsule(s.knee[i], s.ankle[i], shinRadius);
      capsule(s.ankle[i], s.toe[i], 0.035);
      capsule(s.shoulder[i], s.elbow[i], 0.038);
      capsule(s.elbow[i], s.wrist[i], 0.034);
      final hand =
          s.wrist[i] +
          (plantedFingers(motion, s, i) ?? (s.wrist[i] - s.elbow[i]).unit) *
              0.07;
      capsule(s.wrist[i], hand, 0.035);
    }
    final hands = [
      for (final i in [0, 1])
        s.wrist[i] + (s.wrist[i] - s.elbow[i]).unit * gripReach,
    ];
    // One dumbbell in both hands (goblet squat) stands upright, its top plate in the palms.
    final cupped =
        motion.dumbbells.length == 1 && motion.grippingHands.length == 2;
    for (final i in motion.dumbbells) {
      final (grip, d) = cupped
          ? (
              hands[0].lerp(hands[1], 0.5) - const V3(0, 0.08, 0),
              const V3(0, 1, 0),
            )
          : (hands[i], handleAxis(s, i, motion.supination));
      capsule(
        grip - d * 0.1,
        grip + d * 0.1,
        0.015,
        color: const Color(0xFFB5AFA4),
      );
      for (final e in [-0.08, 0.08]) {
        capsule(
          grip + d * (e - 0.02),
          grip + d * (e + 0.02),
          0.055,
          color: const Color(0xFF3A3733),
        );
      }
    }
    if (motion.weightStack case final ws?) {
      final r0 = Skeleton(motion.poses.first), r1 = Skeleton(motion.poses.last);
      final a0 = motion.shinPad ? r0.ankle[0] : r0.wrist[0];
      final a1 = motion.shinPad ? r1.ankle[0] : r1.wrist[0];
      final cur = motion.shinPad ? s.ankle[0] : s.wrist[0];
      final span = a1 - a0;
      final denom = span.dot(span);
      final lift = denom < 1e-6
          ? 0.0
          : ((cur - a0).dot(span) / denom).clamp(0.0, 1.0) * 0.24;
      for (var i = 0; i < 5; i++) {
        final y0 = ws.y + i * 0.076 + lift;
        final c = _kindColor[i == 4 ? PropKind.accent : PropKind.weight]!;
        capsule(
          V3(ws.x - 0.12, y0 + 0.03, ws.z),
          V3(ws.x + 0.12, y0 + 0.03, ws.z),
          0.032,
          color: c,
        );
      }
    }
    final between = hands[0].lerp(hands[1], 0.5);
    if (motion.cable case final pulley?) {
      capsule(between, pulley, 0.006, color: _kindColor[PropKind.pad]!);
      if (motion.weightStack case final ws?) {
        final rear = V3(ws.x, pulley.y, ws.z);
        if ((pulley.z - ws.z).abs() > 0.08) {
          capsule(pulley, rear, 0.006, color: _kindColor[PropKind.pad]!);
        }
        capsule(
          rear,
          V3(ws.x, ws.y + 0.38, ws.z),
          0.006,
          color: _kindColor[PropKind.pad]!,
        );
      }
      final (pp, pd) = project(pulley);
      items.add((
        pd,
        () => canvas
          ..drawCircle(
            pp,
            0.04 * k,
            Paint()..color = _kindColor[PropKind.metal]!,
          )
          ..drawCircle(
            pp,
            0.015 * k,
            Paint()..color = _kindColor[PropKind.accent]!,
          ),
      ));
    }
    if (motion.handBar) {
      final along = (hands[0] - hands[1]).unit;
      final a = hands[0] + along * 0.12, b = hands[1] - along * 0.12;
      capsule(a, b, 0.015, color: _kindColor[PropKind.metal]!);
      if (motion.cable == null) {
        // Not a cable handle: a barbell, so plates at both ends.
        for (final (end, dir) in [(a, along), (b, along * -1)]) {
          capsule(
            end,
            end + dir * 0.05,
            0.12,
            color: _kindColor[PropKind.weight]!,
          );
        }
      }
    }
    if (motion.footPlate) {
      final feet = s.ankle[0].lerp(s.ankle[1], 0.5);
      final toe = s.toe[0].lerp(s.toe[1], 0.5);
      final face = feet.lerp(toe, 0.5) + (toe - s.knee[0]).unit * 0.06;
      capsule(
        face - _lat * 0.25,
        face + _lat * 0.25,
        0.14,
        color: _kindColor[PropKind.frame]!,
      );
    }
    if (motion.shinPad) {
      final c = shinPadCentre(s);
      capsule(
        c - _lat * 0.2,
        c + _lat * 0.2,
        shinPadRadius,
        color: _kindColor[PropKind.pad]!,
      );
      // Lever connected directly to the seat frame's knee pivot hub.
      const pivot = V3(-0.23, 0.44, 0.36);
      capsule(
        c - _lat * 0.22,
        pivot,
        0.016,
        color: _kindColor[PropKind.metal]!,
      );
      final (pp, pd) = project(pivot);
      items.add((
        pd,
        () => canvas.drawCircle(
          pp,
          0.045 * k,
          Paint()..color = _kindColor[PropKind.accent]!,
        ),
      ));
    }
    if (motion.curlPad) {
      final aMid = s.ankle[0].lerp(s.ankle[1], 0.5);
      final kMid = s.knee[0].lerp(s.knee[1], 0.5);
      final shinDir = (aMid - kMid).unit;
      // Back of the ankle/Achilles: perpendicular to shin in the y–z plane, away from the toes.
      final back = V3(0, -shinDir.z, shinDir.y).unit;
      final c = aMid - shinDir * 0.05 + back * (shinRadius + shinPadRadius);
      capsule(
        c - _lat * 0.20,
        c + _lat * 0.20,
        shinPadRadius,
        color: _kindColor[PropKind.pad]!,
      );
      const pivot = V3(-0.23, 0.60, -0.63);
      capsule(
        c - _lat * 0.22,
        pivot,
        0.016,
        color: _kindColor[PropKind.metal]!,
      );
    }
    final (hp, hd) = project(s.head);
    items.add((
      hd,
      () => canvas.drawCircle(hp, 0.11 * k, Paint()..color = shade(hd)),
    ));

    // A muscle belly: round-capped strokes along the muscle, widest at the middle.
    // Sampled in 3D, so a belly seen end-on shortens to a round bulge as a real one does.
    void belly(
      List<(Offset, double)> pts,
      double r,
      Color color, {
      double opacity = 1,
    }) {
      // Opaque strokes inside one layer: overlapping round caps would otherwise show as beads.
      if (opacity < 1) {
        canvas.saveLayer(
          null,
          Paint()..color = Colors.black.withValues(alpha: opacity),
        );
      }
      Paint stroke(Color c, double w) => Paint()
        ..color = c
        ..strokeWidth = w
        ..strokeCap = StrokeCap.round;
      // Dark rim first, so neighbouring muscles stay apart.
      final rim = Color.lerp(color, Colors.black, 0.45)!;
      for (final (fill, extra) in [(rim, 2.0), (color, 0.0)]) {
        for (var i = 1; i < pts.length; i++) {
          final w = (pts[i - 1].$2 + pts[i].$2) * r * k + extra;
          canvas.drawLine(pts[i - 1].$1, pts[i].$1, stroke(fill, w));
        }
      }
      // One highlight line on the upper-left reads as a rounded belly.
      final shine = Path();
      for (final (i, (p, w)) in pts.indexed) {
        final at = p + const Offset(-0.25, -0.3) * (w * r * k);
        i == 0 ? shine.moveTo(at.dx, at.dy) : shine.lineTo(at.dx, at.dy);
      }
      canvas.drawPath(
        shine,
        stroke(Color.lerp(color, Colors.white, 0.18)!, 0.35 * r * k)
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round,
      );
      if (opacity < 1) canvas.restore();
    }

    List<(Offset, double)> bellyOnScreen(String key, int side) => [
      for (final (p, w) in bellyPoints(musclePath(s, key, side)))
        (project(p).$1, w),
    ];

    // Muscle bellies sit on the body, depth-sorted with it; worked ones are red and swell as they contract.
    final pale = Color.lerp(FitColors.plateRed, Colors.white, 0.35)!;
    final worked = {...primary, ...secondary};
    for (final MapEntry(key: key, value: r0) in muscleBellyRadius.entries) {
      final isWorked = worked.contains(key);
      if (!isWorked && _deepMuscles.contains(key)) continue;
      final c = intensity[key] ?? 0.5;
      final r = isWorked ? r0 * (0.8 + 0.45 * c) : r0;
      for (final side in [0, 1]) {
        if (isWorked &&
            _armMuscles.contains(key) &&
            !motion.armSides.contains(side)) {
          continue;
        }
        final path = musclePath(s, key, side);
        final depth =
            path.map((p) => project(p).$2).reduce((a, b) => a + b) /
                path.length +
            0.03;
        final pts = bellyOnScreen(key, side);
        if (pts.isEmpty) continue;
        final fill = isWorked
            ? Color.lerp(pale, FitColors.plateRed, c)!
            : Color.lerp(shade(depth), Colors.white, 0.1)!;
        items.add((depth, () => belly(pts, r, fill)));
      }
    }

    items.sort((a, b) => a.$1.compareTo(b.$1));
    for (final (_, draw) in items) {
      draw();
    }

    // Worked muscles again on top, faint and x-ray style, so one behind the body still shows.
    final ends = <(Offset, Offset, String, double)>[];
    final muscles = <(double, void Function())>[];
    for (final key in {...primary, ...secondary}) {
      if (!muscleAttachments.containsKey(key)) continue;
      final c = intensity[key] ?? 0.5;
      final weight = primary.contains(key) ? 1.0 : 0.65;
      for (final side
          in _armMuscles.contains(key) ? motion.armSides : const {0, 1}) {
        final path = [for (final p in musclePath(s, key, side)) project(p)];
        final depth =
            path.map((p) => p.$2).reduce((a, b) => a + b) / path.length;
        final near = ((depth - project(s.pelvis).$2) / 0.15 + 1).clamp(
          0.0,
          1.0,
        );
        final alpha =
            (focus != null && focus != key ? 0.3 : 1.0) *
            weight *
            (0.45 + 0.55 * near);
        muscles.add((
          depth,
          () => belly(
            bellyOnScreen(key, side),
            (muscleBellyRadius[key] ?? 0.04) * (0.8 + 0.45 * c),
            Color.lerp(pale, FitColors.plateRed, c)!,
            opacity: 0.3 * alpha,
          ),
        ));
        if (primary.contains(key) || key == focus) {
          ends.add((path.first.$1, path.last.$1, key, depth));
        }
      }
    }
    muscles.sort((a, b) => a.$1.compareTo(b.$1));
    for (final (_, draw) in muscles) {
      draw();
    }

    // Origin (filled dot) and insertion (ring) of the worked muscles; text labels only on the nearer side.
    ends.sort((a, b) => b.$4.compareTo(a.$4));
    final labelled = <String>{};
    for (final (o, i, key, _) in ends) {
      final big = key == focus;
      canvas.drawCircle(o, big ? 5 : 3, Paint()..color = Colors.white);
      canvas.drawCircle(
        i,
        big ? 5 : 3.5,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
      if (big && labelled.add(key)) {
        _label(canvas, o, 'Nguyên ủy', FitColors.t1, Colors.white);
        _label(canvas, i, 'Bám tận', FitColors.t1, Colors.white);
      }
    }

    // Numbered posture badges.
    final side = motion.armSides.length == 1 ? motion.armSides.first : 0;
    for (final (n, at) in marks.indexed) {
      final p = _anchor(s, at, side);
      if (p == null) continue;
      final o = project(p).$1;
      final badge = o + const Offset(-16, -16);
      canvas.drawLine(
        o,
        badge,
        Paint()
          ..color = Colors.white70
          ..strokeWidth = 1,
      );
      canvas.drawCircle(badge, 10, Paint()..color = Colors.white);
      _label(
        canvas,
        badge,
        '${n + 1}',
        Colors.white,
        FitColors.t1,
        centred: true,
      );
    }
  }

  static V3? _anchor(Skeleton s, String at, int side) => switch (at) {
    'spine' => s.pelvis + s.axis * 0.25 - s.front * 0.15,
    'torso' => s.pelvis + s.axis * 0.38 + s.front * 0.15,
    'hip' => s.hip[0],
    'head' => s.head,
    'knee' => s.knee[0],
    'heel' => s.ankle[0],
    'shin' => s.knee[0].lerp(s.ankle[0], 0.5),
    'shoulder' => s.shoulder[side],
    'elbow' => s.elbow[side],
    'wrist' => s.wrist[side],
    _ => null,
  };

  static void _label(
    Canvas canvas,
    Offset at,
    String text,
    Color bg,
    Color fg, {
    bool centred = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: FitText.label12.copyWith(color: fg, fontWeight: FontWeight.w600),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    if (centred) {
      tp.paint(canvas, at - Offset(tp.width / 2, tp.height / 2));
      return;
    }
    final box = (at + const Offset(8, -18)) & Size(tp.width + 8, tp.height + 4);
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, const Radius.circular(4)),
      Paint()..color = bg.withValues(alpha: 0.85),
    );
    tp.paint(canvas, box.topLeft + const Offset(4, 2));
  }

  @override
  bool shouldRepaint(_FigurePainter old) => true;
}
