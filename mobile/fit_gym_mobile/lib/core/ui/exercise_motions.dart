import 'dart:math';

import 'figure3d.dart';

// Key poses for the catalog exercises, keyed by `guide.motion` (docs/exercise-guides/guides.json).
// Positions in metres: y up from the floor, z forward, x to the left. Pose i starts guide phase i.
// The poses follow the ACE steps cited in the guide (e.g. squat bottom: thighs about parallel,
// shin and trunk about parallel); they illustrate the movement and are not measured from a person.

const _hang = (V3(0, -0.56, 0.02), V3(0, -0.56, 0.02));
const _flatFoot = (V3(0, -0.05, 0.17), V3(0, -0.05, 0.17));
const _toesDown = (V3(0, -0.09, 0.02), V3(0, -0.09, 0.02));

Box3 _box(
  double x0,
  double y0,
  double z0,
  double x1,
  double y1,
  double z1, {
  PropKind kind = PropKind.frame,
  double tilt = 0,
}) => Box3(V3(x0, y0, z0), V3(x1, y1, z1), kind: kind, tilt: tilt);

Rod3 _rod(
  V3 a,
  V3 b, {
  double radius = 0.025,
  PropKind kind = PropKind.metal,
}) => Rod3(a, b, radius: radius, kind: kind);

/// Flat bench along z: leather pad on a steel spine with T-foot legs.
List<Box3> _bench(
  double x0,
  double x1,
  double z0,
  double z1, {
  double top = 0.45,
}) {
  final cx = (x0 + x1) / 2;
  return [
    _box(x0, top - 0.065, z0, x1, top, z1, kind: PropKind.pad),
    _box(cx - 0.035, top - 0.115, z0 + 0.06, cx + 0.035, top - 0.065, z1 - 0.06),
    _box(cx - 0.03, 0, z0 + 0.07, cx + 0.03, top - 0.115, z0 + 0.13),
    _box(cx - 0.03, 0, z1 - 0.13, cx + 0.03, top - 0.115, z1 - 0.07),
    _box(x0 - 0.03, 0, z0 + 0.07, x1 + 0.03, 0.035, z0 + 0.13),
    _box(x0 - 0.03, 0, z1 - 0.13, x1 + 0.03, 0.035, z1 - 0.07),
  ];
}

/// Continuous tilted leather backrest with a steel backing plate and lower connector to the seat frame.
List<Box3> _backrest(V3 pelvis, double trunk) {
  final axis = V3(0, cos(trunk), sin(trunk));
  final behind = V3(0, sin(trunk), -cos(trunk));
  final padCenter = pelvis + axis * 0.34 + behind * 0.15;
  final frameCenter = pelvis + axis * 0.34 + behind * 0.205;
  final lowerJoint = pelvis + axis * 0.04 + behind * 0.19;
  return [
    _box(
      -0.175,
      padCenter.y - 0.33,
      padCenter.z - 0.038,
      0.175,
      padCenter.y + 0.33,
      padCenter.z + 0.038,
      kind: PropKind.pad,
      tilt: trunk,
    ),
    _box(
      -0.065,
      frameCenter.y - 0.31,
      frameCenter.z - 0.024,
      0.065,
      frameCenter.y + 0.31,
      frameCenter.z + 0.024,
      kind: PropKind.frame,
      tilt: trunk,
    ),
    // Steel bracket anchoring the backrest spine into the seat pedestal (no floating gap).
    _box(
      -0.06,
      min(0.36, lowerJoint.y - 0.05),
      min(pelvis.z - 0.04, lowerJoint.z - 0.03),
      0.06,
      max(0.41, lowerJoint.y + 0.03),
      max(pelvis.z + 0.04, lowerJoint.z + 0.03),
      kind: PropKind.frame,
    ),
  ];
}

/// Cable machine tower frame at [z]: heavy floor base, twin uprights, top header and overhead boom.
List<Box3> _cableTower(double z, {double topY = 2.22, double? boomToZ}) => [
  // Floor base & side uprights.
  _box(-0.30, 0, z - 0.14, 0.30, 0.04, z + 0.14),
  _box(-0.27, 0.04, z - 0.035, -0.21, topY, z + 0.035),
  _box(0.21, 0.04, z - 0.035, 0.27, topY, z + 0.035),
  _box(-0.27, topY - 0.07, z - 0.045, 0.27, topY, z + 0.045),
  // FitGym red header stripe on the tower crown.
  _box(-0.22, topY - 0.055, z - 0.05, 0.22, topY - 0.015, z + 0.05, kind: PropKind.accent),
  if (boomToZ != null)
    _box(
      -0.04,
      topY - 0.065,
      min(z, boomToZ),
      0.04,
      topY,
      max(z, boomToZ),
    ),
];

List<Rod3> _cableTowerRods(double z, {double topY = 2.16}) => [
  // Chrome guide rods running through the weight stack.
  _rod(V3(-0.11, 0.04, z), V3(-0.11, topY, z), radius: 0.012),
  _rod(V3(0.11, 0.04, z), V3(0.11, topY, z), radius: 0.012),
];

final exerciseMotions = <String, Motion>{
  'squat': Motion(
    poses: [
      Pose(
        pelvis: const V3(0, 0.92, 0),
        trunk: 0.05,
        ankles: sym(const V3(0.15, 0.08, 0)),
        wrists: _hang,
        wristsFromShoulders: true,
      ),
      Pose(
        pelvis: const V3(0, 0.43, -0.18),
        trunk: 0.62,
        ankles: sym(const V3(0.15, 0.08, 0)),
        wrists: _hang,
        wristsFromShoulders: true,
      ),
    ],
  ),
  'lunge': Motion(
    poses: [
      Pose(
        pelvis: const V3(0, 0.84, -0.07),
        ankles: (const V3(0.10, 0.08, 0.30), const V3(-0.10, 0.12, -0.50)),
        toes: (const V3(0, -0.06, 0.18), const V3(0, -0.11, 0.12)),
        wrists: _hang,
        wristsFromShoulders: true,
      ),
      Pose(
        pelvis: const V3(0, 0.49, -0.03),
        trunk: 0.10,
        ankles: (const V3(0.10, 0.08, 0.30), const V3(-0.10, 0.14, -0.50)),
        toes: (const V3(0, -0.06, 0.18), const V3(0, -0.12, 0.10)),
        wrists: _hang,
        wristsFromShoulders: true,
      ),
    ],
  ),
  'pushUp': Motion(
    yaw: 1.3,
    poses: [
      Pose(
        pelvis: const V3(0, 0.42, 0.136),
        trunk: 1.19,
        ankles: sym(const V3(0.07, 0.10, -0.65)),
        toes: _toesDown,
        kneePoles: sym(const V3(0, -1, 0)),
        wrists: sym(const V3(0.24, 0.04, 0.60)),
        elbowPoles: sym(const V3(0.8, 0.2, -0.6)),
      ),
      Pose(
        pelvis: const V3(0, 0.17, 0.197),
        trunk: 1.488,
        ankles: sym(const V3(0.07, 0.10, -0.65)),
        toes: _toesDown,
        kneePoles: sym(const V3(0, -1, 0)),
        wrists: sym(const V3(0.24, 0.04, 0.60)),
        elbowPoles: sym(const V3(0.7, 0.6, -0.3)),
      ),
    ],
  ),
  'benchPress': Motion(
    yaw: 1.2,
    boxes: _bench(-0.16, 0.16, -0.75, 0.55),
    dumbbells: const {0, 1},
    poses: [
      Pose(
        pelvis: const V3(0, 0.55, 0.25),
        trunk: -1.5708,
        ankles: sym(const V3(0.22, 0.08, 0.55)),
        kneePoles: sym(const V3(0, 1, 0.3)),
        toes: _flatFoot,
        wrists: sym(const V3(0.20, 1.11, -0.22)),
        elbowPoles: sym(const V3(0.6, -1, 0)),
      ),
      Pose(
        pelvis: const V3(0, 0.55, 0.25),
        trunk: -1.5708,
        ankles: sym(const V3(0.22, 0.08, 0.55)),
        kneePoles: sym(const V3(0, 1, 0.3)),
        toes: _flatFoot,
        wrists: sym(const V3(0.40, 0.68, -0.15)),
        elbowPoles: sym(const V3(0.6, -1, 0)),
      ),
    ],
  ),
  'row': Motion(
    // Seen from the right, the side holding the dumbbell.
    yaw: -1.1,
    boxes: _bench(0.0, 0.36, -0.65, 0.62),
    dumbbells: const {1},
    armSides: const {1},
    poses: [
      Pose(
        pelvis: const V3(0, 0.90, -0.05),
        trunk: 1.5708,
        ankles: (const V3(0.12, 0.50, -0.47), const V3(-0.16, 0.08, 0.05)),
        kneePoles: (const V3(0, -0.2, 1), const V3(0, 0, 1)),
        toes: (const V3(0, -0.02, -0.15), const V3(0, -0.06, 0.18)),
        wrists: (const V3(0.19, 0.47, 0.43), const V3(-0.19, 0.34, 0.45)),
        elbowPoles: (const V3(0.3, 0, -1), const V3(-0.2, 0.3, -1)),
      ),
      Pose(
        pelvis: const V3(0, 0.90, -0.05),
        trunk: 1.5708,
        ankles: (const V3(0.12, 0.50, -0.47), const V3(-0.16, 0.08, 0.05)),
        kneePoles: (const V3(0, -0.2, 1), const V3(0, 0, 1)),
        toes: (const V3(0, -0.02, -0.15), const V3(0, -0.06, 0.18)),
        wrists: (const V3(0.19, 0.47, 0.43), const V3(-0.21, 0.80, 0.22)),
        elbowPoles: (const V3(0.3, 0, -1), const V3(-0.1, 1, -0.6)),
      ),
    ],
  ),
  'pullUp': Motion(
    yaw: 0.9,
    // Through the closed hands, gripReach above the wrists (wrists at 2.20).
    bar: (const V3(-0.6, 2.235, 0), const V3(0.6, 2.235, 0)),
    boxes: [
      // Power-tower floor rails & steel uprights.
      _box(-0.63, 0, -0.45, -0.57, 0.045, 0.35),
      _box(0.57, 0, -0.45, 0.63, 0.045, 0.35),
      _box(-0.63, 0, -0.45, 0.63, 0.045, -0.39),
      _box(-0.63, 0.045, -0.03, -0.57, 2.26, 0.03),
      _box(0.57, 0.045, -0.03, 0.63, 2.26, 0.03),
    ],
    rods: [
      // Diagonal rear support struts.
      _rod(const V3(-0.60, 0.04, -0.42), const V3(-0.60, 0.72, 0), radius: 0.022, kind: PropKind.frame),
      _rod(const V3(0.60, 0.04, -0.42), const V3(0.60, 0.72, 0), radius: 0.022, kind: PropKind.frame),
    ],
    poses: [
      Pose(
        pelvis: const V3(0, 1.17, 0),
        ankles: sym(const V3(0.08, 0.33, -0.06)),
        toes: sym(const V3(0, -0.12, 0.08)),
        wrists: sym(const V3(0.30, 2.20, 0)),
        elbowPoles: sym(const V3(1, -0.6, 0.1)),
      ),
      Pose(
        pelvis: const V3(0, 1.55, 0.03),
        ankles: sym(const V3(0.08, 0.71, -0.03)),
        toes: sym(const V3(0, -0.12, 0.08)),
        wrists: sym(const V3(0.30, 2.20, 0)),
        elbowPoles: sym(const V3(1, -0.6, 0.1)),
      ),
    ],
  ),
  'shoulderPress': Motion(
    yaw: 0.8,
    boxes: [
      _box(-0.2, 0.38, -0.25, 0.2, 0.45, 0.2),
      _box(-0.2, 0.45, -0.31, 0.2, 1.25, -0.24),
      _box(-0.16, 0, -0.2, 0.16, 0.38, 0.15),
    ],
    dumbbells: const {0, 1},
    poses: [
      Pose(
        pelvis: const V3(0, 0.55, -0.10),
        ankles: sym(const V3(0.16, 0.08, 0.40)),
        kneePoles: sym(const V3(0, 1, 0.3)),
        toes: _flatFoot,
        wrists: sym(const V3(0.33, 1.13, -0.06)),
        elbowPoles: sym(const V3(0.7, -1, 0)),
      ),
      Pose(
        pelvis: const V3(0, 0.55, -0.10),
        ankles: sym(const V3(0.16, 0.08, 0.40)),
        kneePoles: sym(const V3(0, 1, 0.3)),
        toes: _flatFoot,
        wrists: sym(const V3(0.24, 1.59, -0.07)),
        elbowPoles: sym(const V3(0.7, -1, 0)),
      ),
    ],
  ),
  'romanianDeadlift': Motion(
    dumbbells: const {0, 1},
    // Palms toward the thighs, weights in front of them (guide setup).
    supination: -160,
    poses: [
      Pose(
        pelvis: const V3(0, 0.91, 0),
        trunk: 0.02,
        ankles: sym(const V3(0.12, 0.08, 0)),
        kneePoles: sym(const V3(0, 0, 1)),
        wrists: sym(const V3(-0.07, -0.54, 0.10)),
        wristsFromShoulders: true,
      ),
      Pose(
        pelvis: const V3(0, 0.84, -0.30),
        trunk: 1.15,
        ankles: sym(const V3(0.12, 0.08, 0)),
        kneePoles: sym(const V3(0, 0, 1)),
        wrists: sym(const V3(-0.07, -0.56, 0)),
        wristsFromShoulders: true,
      ),
    ],
  ),
  'plank': Motion(
    yaw: 1.4,
    poses: [
      Pose(
        pelvis: const V3(0, 0.257, 0.108),
        trunk: 1.384,
        ankles: sym(const V3(0.08, 0.10, -0.727)),
        toes: _toesDown,
        kneePoles: sym(const V3(0, -1, 0)),
        wrists: sym(const V3(0.17, 0.04, 0.85)),
        elbowPoles: sym(const V3(0, -1, -0.9)),
      ),
    ],
  ),
  'bicepsCurl': Motion(dumbbells: const {0, 1}, supination: 0, poses: _curl),
  // Same curl, palms facing each other (guide setup: "lòng bàn tay hướng vào nhau").
  'hammerCurl': Motion(dumbbells: const {0, 1}, poses: _curl),
  'barbellBenchPress': Motion(
    yaw: 1.2,
    boxes: [
      ..._bench(-0.16, 0.16, -0.75, 0.55),
      // Bench press rack uprights behind the shoulders.
      _box(-0.56, 0, -0.62, -0.50, 0.04, -0.30),
      _box(0.50, 0, -0.62, 0.56, 0.04, -0.30),
      _box(-0.56, 0.04, -0.56, -0.50, 1.24, -0.50),
      _box(0.50, 0.04, -0.56, 0.56, 1.24, -0.50),
      _box(-0.50, 0.04, -0.55, 0.50, 0.09, -0.51),
    ],
    rods: [
      // Chrome J-hooks + red safety lip caps holding the barbell rack level.
      _rod(const V3(-0.53, 1.06, -0.50), const V3(-0.53, 1.06, -0.38), radius: 0.018),
      _rod(const V3(0.53, 1.06, -0.50), const V3(0.53, 1.06, -0.38), radius: 0.018),
      _rod(const V3(-0.53, 1.06, -0.38), const V3(-0.53, 1.11, -0.38), radius: 0.016, kind: PropKind.accent),
      _rod(const V3(0.53, 1.06, -0.38), const V3(0.53, 1.11, -0.38), radius: 0.016, kind: PropKind.accent),
    ],
    handBar: true,
    poses: [
      Pose(
        pelvis: const V3(0, 0.55, 0.25),
        trunk: -1.5708,
        ankles: sym(const V3(0.22, 0.08, 0.55)),
        kneePoles: sym(const V3(0, 1, 0.3)),
        toes: _flatFoot,
        wrists: sym(const V3(0.30, 1.11, -0.22)),
        elbowPoles: sym(const V3(0.6, -1, 0)),
      ),
      Pose(
        pelvis: const V3(0, 0.55, 0.25),
        trunk: -1.5708,
        ankles: sym(const V3(0.22, 0.08, 0.55)),
        kneePoles: sym(const V3(0, 1, 0.3)),
        toes: _flatFoot,
        wrists: sym(const V3(0.33, 0.66, -0.18)),
        elbowPoles: sym(const V3(1, -0.6, 0)),
      ),
    ],
  ),
  'inclinePress': Motion(
    yaw: 1.2,
    boxes: [
      _box(-0.17, 0.385, -0.05, 0.17, 0.45, 0.35, kind: PropKind.pad),
      _box(-0.04, 0.04, -0.38, 0.04, 0.385, 0.28),
      _box(-0.22, 0, -0.40, 0.22, 0.04, -0.32),
      _box(-0.22, 0, 0.22, 0.22, 0.04, 0.30),
      ..._backrest(const V3(0, 0.55, 0.15), -0.8),
    ],
    rods: [
      // Chrome incline ladder strut supporting the angled backrest.
      _rod(const V3(0, 0.35, -0.34), const V3(0, 0.88, -0.26), radius: 0.018),
    ],
    dumbbells: const {0, 1},
    poses: [
      Pose(
        pelvis: const V3(0, 0.55, 0.15),
        trunk: -0.8,
        ankles: sym(const V3(0.22, 0.08, 0.52)),
        kneePoles: sym(const V3(0, 1, 0.3)),
        toes: _flatFoot,
        wrists: sym(const V3(0.16, 1.42, -0.12)),
        elbowPoles: sym(const V3(0.6, -1, 0)),
      ),
      Pose(
        pelvis: const V3(0, 0.55, 0.15),
        trunk: -0.8,
        ankles: sym(const V3(0.22, 0.08, 0.52)),
        kneePoles: sym(const V3(0, 1, 0.3)),
        toes: _flatFoot,
        wrists: sym(const V3(0.30, 1.02, -0.02)),
        elbowPoles: sym(const V3(1, -0.7, -0.4)),
      ),
    ],
  ),
  'latPulldown': Motion(
    yaw: 0.9,
    boxes: [
      // Leather seat cushion + steel pedestal + floor rail to the cable tower.
      _box(-0.20, 0.39, -0.20, 0.20, 0.45, 0.24, kind: PropKind.pad),
      _box(-0.05, 0.04, -0.05, 0.05, 0.39, 0.06),
      _box(-0.22, 0, -0.18, 0.22, 0.04, 0.68),
      // Thigh-pad column housing in front of the knees.
      _box(-0.04, 0.04, 0.34, 0.04, 0.68, 0.41),
      ..._cableTower(0.64, topY: 1.96, boomToZ: 0.12),
    ],
    rods: [
      // Chrome adjustment stem, red lock knob + rounded leather thigh rollers with chrome caps.
      _rod(const V3(0, 0.67, 0.38), const V3(0, 0.67, 0.28), radius: 0.018),
      _rod(const V3(0, 0.56, 0.41), const V3(0, 0.56, 0.46), radius: 0.020, kind: PropKind.accent),
      _rod(const V3(-0.22, 0.67, 0.28), const V3(0.22, 0.67, 0.28), radius: 0.048, kind: PropKind.pad),
      _rod(const V3(-0.24, 0.67, 0.28), const V3(-0.22, 0.67, 0.28), radius: 0.040, kind: PropKind.metal),
      _rod(const V3(0.22, 0.67, 0.28), const V3(0.24, 0.67, 0.28), radius: 0.040, kind: PropKind.metal),
      ..._cableTowerRods(0.64, topY: 1.90),
    ],
    cable: const V3(0, 1.88, 0.14),
    weightStack: const V3(0, 0.12, 0.64),
    handBar: true,
    poses: [
      Pose(
        pelvis: const V3(0, 0.55, 0),
        trunk: -0.3,
        ankles: sym(const V3(0.15, 0.08, 0.42)),
        kneePoles: sym(const V3(0, 1, 0.3)),
        toes: _flatFoot,
        wrists: sym(const V3(0.40, 1.50, 0.02)),
        elbowPoles: sym(const V3(1, 0, 0)),
        scapula: const V3(0, 0.02, 0),
      ),
      Pose(
        pelvis: const V3(0, 0.55, 0),
        trunk: -0.3,
        ankles: sym(const V3(0.15, 0.08, 0.42)),
        kneePoles: sym(const V3(0, 1, 0.3)),
        toes: _flatFoot,
        wrists: sym(const V3(0.30, 1.10, 0.06)),
        elbowPoles: sym(const V3(0.6, -1, -0.4)),
        scapula: const V3(0, -0.02, -0.02),
      ),
    ],
  ),
  'seatedRow': Motion(
    yaw: 1.3,
    boxes: [
      // Long leather bench + steel frame + floor rail to the row tower.
      _box(-0.18, 0.34, -0.26, 0.18, 0.40, 0.24, kind: PropKind.pad),
      _box(-0.05, 0.04, -0.20, 0.05, 0.34, 0.20),
      _box(-0.20, 0, -0.24, 0.20, 0.04, 1.00),
      // Angled steel footplates with rubber grip face + pulley bracket housing to tower.
      _box(-0.22, 0.14, 0.78, -0.05, 0.48, 0.83, kind: PropKind.frame, tilt: 0.22),
      _box(0.05, 0.14, 0.78, 0.22, 0.48, 0.83, kind: PropKind.frame, tilt: 0.22),
      _box(-0.22, 0.04, 0.82, 0.22, 0.16, 0.88),
      _box(-0.045, 0.74, 0.88, 0.045, 0.82, 1.00),
      ..._cableTower(1.00, topY: 1.38),
    ],
    rods: _cableTowerRods(1.00, topY: 1.32),
    cable: const V3(0, 0.78, 0.90),
    weightStack: const V3(0, 0.12, 1.00),
    poses: [
      Pose(
        pelvis: const V3(0, 0.48, 0),
        ankles: sym(const V3(0.13, 0.30, 0.72)),
        kneePoles: sym(const V3(0, 1, 0.2)),
        toes: (const V3(0, 0.10, 0.06), const V3(0, 0.10, 0.06)),
        wrists: sym(const V3(0.10, 0.80, 0.55)),
        elbowPoles: sym(const V3(0.3, -1, 0)),
      ),
      Pose(
        pelvis: const V3(0, 0.48, 0),
        ankles: sym(const V3(0.13, 0.30, 0.72)),
        kneePoles: sym(const V3(0, 1, 0.2)),
        toes: (const V3(0, 0.10, 0.06), const V3(0, 0.10, 0.06)),
        wrists: sym(const V3(0.14, 0.78, 0.20)),
        elbowPoles: sym(const V3(0.2, -0.4, -1)),
        // Blades squeezed back at the end of the pull (guide: pull with the elbows, then retract).
        scapula: const V3(0, 0, -0.03),
      ),
    ],
  ),
  'legPress': Motion(
    yaw: 1.35,
    boxes: [
      // Leather seat + backrest on heavy steel base frame + front sled frame.
      _box(-0.20, 0.39, -0.22, 0.20, 0.45, 0.22, kind: PropKind.pad),
      _box(-0.24, 0, -0.35, 0.24, 0.045, 1.05),
      _box(-0.14, 0.045, -0.20, 0.14, 0.39, 0.18),
      // Rear anchor stanchions holding the lower end of the 45-degree guide rails.
      _box(-0.24, 0.045, 0.16, -0.16, 0.40, 0.24),
      _box(0.16, 0.045, 0.16, 0.24, 0.40, 0.24),
      _box(-0.26, 0.045, 0.96, 0.26, 1.08, 1.04),
      ..._backrest(const V3(0, 0.55, 0), -0.45),
    ],
    rods: [
      // Dual chrome sled guide rails + rubber-gripped side grab handles.
      _rod(const V3(-0.20, 0.38, 0.20), const V3(-0.20, 0.92, 0.98), radius: 0.022),
      _rod(const V3(0.20, 0.38, 0.20), const V3(0.20, 0.92, 0.98), radius: 0.022),
      _rod(const V3(-0.28, 0.46, -0.05), const V3(-0.28, 0.46, 0.18), radius: 0.019, kind: PropKind.pad),
      _rod(const V3(0.28, 0.46, -0.05), const V3(0.28, 0.46, 0.18), radius: 0.019, kind: PropKind.pad),
    ],
    footPlate: true,
    poses: [
      Pose(
        pelvis: const V3(0, 0.55, 0),
        trunk: -0.45,
        ankles: sym(const V3(0.15, 0.66, 0.58)),
        kneePoles: sym(const V3(0, 1, 0)),
        toes: (const V3(0, 0.15, 0.06), const V3(0, 0.15, 0.06)),
        wrists: sym(const V3(0.28, 0.48, 0.05)),
        elbowPoles: sym(const V3(0.3, 0, -1)),
      ),
      Pose(
        pelvis: const V3(0, 0.55, 0),
        trunk: -0.45,
        ankles: sym(const V3(0.15, 0.74, 0.79)),
        kneePoles: sym(const V3(0, 1, 0)),
        toes: (const V3(0, 0.15, 0.06), const V3(0, 0.15, 0.06)),
        wrists: sym(const V3(0.28, 0.48, 0.05)),
        elbowPoles: sym(const V3(0.3, 0, -1)),
      ),
    ],
  ),
  'gobletSquat': Motion(
    dumbbells: const {0},
    poses: [
      Pose(
        pelvis: const V3(0, 0.92, 0),
        trunk: 0.05,
        ankles: sym(const V3(0.15, 0.08, 0)),
        wrists: sym(const V3(0.04, 1.16, 0.24)),
        elbowPoles: sym(const V3(0.3, -1, 0)),
      ),
      Pose(
        pelvis: const V3(0, 0.43, -0.18),
        trunk: 0.62,
        ankles: sym(const V3(0.15, 0.08, 0)),
        wrists: sym(const V3(0.04, 0.72, 0.30)),
        elbowPoles: sym(const V3(0.3, -1, 0)),
      ),
    ],
  ),
  'hipThrust': Motion(
    yaw: 1.4,
    boxes: [_box(-0.4, 0, -0.62, 0.4, 0.42, -0.30)],
    handBar: true,
    poses: [
      Pose(
        pelvis: const V3(0, 0.22, 0.02),
        trunk: -1.0,
        ankles: sym(const V3(0.15, 0.08, 0.50)),
        kneePoles: sym(const V3(0, 1, 0.2)),
        toes: _flatFoot,
        wrists: sym(const V3(0.30, 0.36, 0.11)),
        elbowPoles: sym(const V3(0.5, 1, 0)),
      ),
      Pose(
        pelvis: const V3(0, 0.50, 0.12),
        trunk: -1.5708,
        ankles: sym(const V3(0.15, 0.08, 0.50)),
        kneePoles: sym(const V3(0, 1, 0.2)),
        toes: _flatFoot,
        wrists: sym(const V3(0.30, 0.66, 0.12)),
        elbowPoles: sym(const V3(0.5, 1, 0)),
      ),
    ],
  ),
  'gluteBridge': Motion(
    yaw: 1.4,
    poses: [
      Pose(
        pelvis: const V3(0, 0.13, 0.02),
        trunk: -1.53,
        ankles: sym(const V3(0.13, 0.08, 0.40)),
        kneePoles: sym(const V3(0, 1, 0)),
        toes: _flatFoot,
        wrists: sym(const V3(0.26, 0.05, 0.10)),
        elbowPoles: sym(const V3(0.3, 1, 0)),
      ),
      Pose(
        pelvis: const V3(0, 0.38, 0.0),
        trunk: -2.08,
        ankles: sym(const V3(0.13, 0.08, 0.40)),
        kneePoles: sym(const V3(0, 1, 0)),
        toes: _flatFoot,
        wrists: sym(const V3(0.26, 0.05, 0.10)),
        elbowPoles: sym(const V3(0.3, 1, 0)),
      ),
    ],
  ),
  'lyingLegCurl': Motion(
    yaw: 1.4,
    boxes: [
      ..._bench(-0.18, 0.18, -0.52, 0.74, top: 0.52),
      // Rear machine pivot column behind the knees.
      _box(-0.24, 0, -0.68, -0.18, 0.64, -0.58),
      _box(0.18, 0, -0.68, 0.24, 0.64, -0.58),
    ],
    rods: [
      // Front rubber grab handles + rear pivot axle + red cam hub (roller animates via curlPad).
      _rod(const V3(-0.24, 0.48, 0.60), const V3(-0.24, 0.48, 0.78), radius: 0.019, kind: PropKind.pad),
      _rod(const V3(0.24, 0.48, 0.60), const V3(0.24, 0.48, 0.78), radius: 0.019, kind: PropKind.pad),
      _rod(const V3(-0.22, 0.60, -0.63), const V3(0.22, 0.60, -0.63), radius: 0.022),
      _rod(const V3(-0.25, 0.60, -0.63), const V3(-0.21, 0.60, -0.63), radius: 0.052, kind: PropKind.accent),
    ],
    curlPad: true,
    poses: [
      Pose(
        pelvis: const V3(0, 0.63, 0),
        trunk: 1.5708,
        ankles: sym(const V3(0.10, 0.62, -0.82)),
        kneePoles: sym(const V3(0, -1, 0)),
        toes: (const V3(0, -0.15, -0.04), const V3(0, -0.15, -0.04)),
        wrists: sym(const V3(0.24, 0.50, 0.72)),
        elbowPoles: sym(const V3(0.5, -1, 0)),
      ),
      Pose(
        pelvis: const V3(0, 0.63, 0),
        trunk: 1.5708,
        ankles: sym(const V3(0.10, 1.02, -0.32)),
        kneePoles: sym(const V3(0, -1, -1)),
        toes: (const V3(0, 0.04, -0.15), const V3(0, 0.04, -0.15)),
        wrists: sym(const V3(0.24, 0.50, 0.72)),
        elbowPoles: sym(const V3(0.5, -1, 0)),
      ),
    ],
  ),
  // Seated, thighs level on the seat, knee at the machine's pivot: from a 90-degree knee bend to
  // a nearly straight leg (guide: Motra, extend without locking the knee).
  'legExtension': Motion(
    yaw: 1.35,
    boxes: [
      // Leather seat cushion + steel under-plate + connected tilted backrest.
      _box(-0.19, 0.41, -0.20, 0.19, 0.47, 0.36, kind: PropKind.pad),
      _box(-0.18, 0.38, -0.18, 0.18, 0.41, 0.34),
      // Unified heavy steel floor base connecting seat pedestal and side weight tower.
      _box(-0.62, 0, -0.22, 0.24, 0.04, 0.42),
      // Seat pedestal + front pivot support arm anchoring the knee cam hub.
      _box(-0.08, 0.04, -0.14, 0.08, 0.38, 0.24),
      _box(-0.24, 0.34, 0.22, -0.06, 0.46, 0.38),
      ..._backrest(const V3(0, 0.55, 0), -0.12),
      // Dark rubber side handles beside the seat (kept as Box3 for planted-hand contact).
      _box(0.22, 0.39, 0.04, 0.28, 0.44, 0.20, kind: PropKind.pad),
      _box(-0.28, 0.39, 0.04, -0.22, 0.44, 0.20, kind: PropKind.pad),
      // Side weight stack tower frame + red crown accent.
      _box(-0.60, 0.04, -0.04, -0.55, 1.12, 0.02),
      _box(-0.60, 0.04, 0.24, -0.55, 1.12, 0.30),
      _box(-0.60, 1.06, -0.04, -0.28, 1.12, 0.30),
      _box(-0.56, 1.07, -0.045, -0.32, 1.11, 0.305, kind: PropKind.accent),
    ],
    rods: [
      // Rounded black leather knee bolster at seat front + chrome handle brackets + under-seat axle + guide rods.
      _rod(const V3(-0.19, 0.435, 0.36), const V3(0.19, 0.435, 0.36), radius: 0.036, kind: PropKind.pad),
      _rod(const V3(0.16, 0.40, 0.12), const V3(0.25, 0.41, 0.12), radius: 0.015),
      _rod(const V3(-0.16, 0.40, 0.12), const V3(-0.25, 0.41, 0.12), radius: 0.015),
      _rod(const V3(-0.24, 0.44, 0.36), const V3(-0.16, 0.39, 0.34), radius: 0.020),
      _rod(const V3(-0.44, 0.04, 0.04), const V3(-0.44, 1.06, 0.04), radius: 0.011),
      _rod(const V3(-0.44, 0.04, 0.22), const V3(-0.44, 1.06, 0.22), radius: 0.011),
    ],
    shinPad: true,
    weightStack: const V3(-0.44, 0.10, 0.13),
    poses: [
      Pose(
        pelvis: const V3(0, 0.55, 0),
        trunk: -0.12,
        ankles: sym(const V3(0.10, 0.14, 0.44)),
        kneePoles: sym(const V3(0, 1, 0.3)),
        wrists: sym(const V3(0.26, 0.46, 0.12)),
        elbowPoles: sym(const V3(0.3, 0, -1)),
      ),
      Pose(
        pelvis: const V3(0, 0.55, 0),
        trunk: -0.12,
        ankles: sym(const V3(0.10, 0.50, 0.83)),
        kneePoles: sym(const V3(0, 1, 0)),
        toes: (const V3(0, 0.15, 0.06), const V3(0, 0.15, 0.06)),
        wrists: sym(const V3(0.26, 0.46, 0.12)),
        elbowPoles: sym(const V3(0.3, 0, -1)),
      ),
    ],
  ),
  'calfRaise': Motion(
    yaw: 1.3,
    boxes: [_box(-0.3, 0, 0.02, 0.3, 0.10, 0.32)],
    handBar: true,
    poses: [
      Pose(
        pelvis: const V3(0, 0.94, 0),
        ankles: sym(const V3(0.12, 0.12, 0)),
        toes: (const V3(0, -0.02, 0.17), const V3(0, -0.02, 0.17)),
        wrists: sym(const V3(0.20, 0.02, -0.10)),
        wristsFromShoulders: true,
        elbowPoles: sym(const V3(0.3, -1, 0)),
      ),
      Pose(
        pelvis: const V3(0, 1.07, 0.04),
        ankles: sym(const V3(0.12, 0.26, 0.05)),
        toes: (const V3(0, -0.15, 0.09), const V3(0, -0.15, 0.09)),
        wrists: sym(const V3(0.20, 0.02, -0.10)),
        wristsFromShoulders: true,
        elbowPoles: sym(const V3(0.3, -1, 0)),
      ),
    ],
  ),
  'singleLegCalfRaise': Motion(
    yaw: 1.2,
    boxes: [
      _box(-0.3, 0, 0.02, 0.3, 0.10, 0.32),
      _box(-0.4, 0, 0.52, 0.4, 1.7, 0.58),
    ],
    poses: [
      Pose(
        pelvis: const V3(0, 0.94, 0),
        ankles: (const V3(0.08, 0.12, 0), const V3(-0.10, 0.40, -0.22)),
        kneePoles: (const V3(0.2, 0, 1), const V3(-0.1, -0.3, 1)),
        toes: (const V3(0, -0.02, 0.17), const V3(0, -0.10, 0.12)),
        wrists: sym(const V3(0.22, 1.32, 0.50)),
        elbowPoles: sym(const V3(0.4, -1, -0.3)),
      ),
      Pose(
        pelvis: const V3(0, 1.07, 0.04),
        ankles: (const V3(0.08, 0.26, 0.05), const V3(-0.10, 0.53, -0.18)),
        kneePoles: (const V3(0.2, 0, 1), const V3(-0.1, -0.3, 1)),
        toes: (const V3(0, -0.15, 0.09), const V3(0, -0.10, 0.12)),
        wrists: sym(const V3(0.22, 1.32, 0.50)),
        elbowPoles: sym(const V3(0.4, -1, -0.3)),
      ),
    ],
  ),
  'lateralRaise': Motion(
    yaw: 0.35,
    dumbbells: const {0, 1},
    poses: [
      Pose(
        pelvis: const V3(0, 0.92, 0),
        ankles: sym(const V3(0.15, 0.08, 0)),
        wrists: sym(const V3(0.08, -0.55, 0.06)),
        wristsFromShoulders: true,
        elbowPoles: sym(const V3(0.2, 0.2, -1)),
      ),
      Pose(
        pelvis: const V3(0, 0.92, 0),
        ankles: sym(const V3(0.15, 0.08, 0)),
        wrists: sym(const V3(0.55, -0.02, 0.08)),
        wristsFromShoulders: true,
        elbowPoles: sym(const V3(0, 0.4, -1)),
      ),
    ],
  ),
  'tricepsPushdown': Motion(
    yaw: 1.1,
    boxes: _cableTower(0.58, topY: 1.96, boomToZ: 0.32),
    rods: _cableTowerRods(0.58, topY: 1.90),
    cable: const V3(0, 1.88, 0.35),
    weightStack: const V3(0, 0.12, 0.58),
    poses: [
      Pose(
        pelvis: const V3(0, 0.91, 0),
        trunk: 0.08,
        ankles: sym(const V3(0.13, 0.08, 0)),
        kneePoles: sym(const V3(0.2, 0, 1)),
        wrists: sym(const V3(0.04, -0.18, 0.25)),
        wristsFromShoulders: true,
        elbowPoles: sym(const V3(0, -0.2, -1)),
      ),
      Pose(
        pelvis: const V3(0, 0.91, 0),
        trunk: 0.08,
        ankles: sym(const V3(0.13, 0.08, 0)),
        kneePoles: sym(const V3(0.2, 0, 1)),
        wrists: sym(const V3(0.04, -0.56, 0.10)),
        wristsFromShoulders: true,
        elbowPoles: sym(const V3(0, -0.2, -1)),
      ),
    ],
  ),
  'benchDip': Motion(
    yaw: 1.3,
    boxes: _bench(-0.4, 0.4, -0.75, -0.38),
    poses: [
      Pose(
        pelvis: const V3(0, 0.50, -0.30),
        trunk: 0.05,
        ankles: sym(const V3(0.14, 0.08, 0.35)),
        kneePoles: sym(const V3(0, 1, 0.3)),
        toes: _flatFoot,
        wrists: sym(const V3(0.20, 0.47, -0.42)),
        elbowPoles: sym(const V3(0, 0.3, -1)),
      ),
      Pose(
        pelvis: const V3(0, 0.27, -0.30),
        trunk: 0.12,
        ankles: sym(const V3(0.14, 0.08, 0.35)),
        kneePoles: sym(const V3(0, 1, 0.3)),
        toes: _flatFoot,
        wrists: sym(const V3(0.20, 0.47, -0.42)),
        elbowPoles: sym(const V3(0, 0.3, -1)),
      ),
    ],
  ),
  'deadBug': Motion(
    yaw: 1.35,
    poses: [
      Pose(
        pelvis: const V3(0, 0.12, 0.1),
        trunk: -1.5708,
        ankles: sym(const V3(0.10, 0.55, 0.52)),
        kneePoles: sym(const V3(0, 1, 0)),
        toes: (const V3(0, 0.02, 0.17), const V3(0, 0.02, 0.17)),
        wrists: sym(const V3(0.19, 0.68, -0.36)),
        elbowPoles: sym(const V3(0, 0, -1)),
      ),
      Pose(
        pelvis: const V3(0, 0.12, 0.1),
        trunk: -1.5708,
        ankles: (const V3(0.10, 0.55, 0.52), const V3(-0.10, 0.12, 0.84)),
        kneePoles: sym(const V3(0, 1, 0)),
        toes: (const V3(0, 0.02, 0.17), const V3(0, 0.12, 0.12)),
        wrists: (const V3(0.19, 0.14, -0.92), const V3(-0.19, 0.68, -0.36)),
        elbowPoles: sym(const V3(0, 0, -1)),
      ),
    ],
  ),
};

/// Standing dumbbell curl, shared by the biceps and hammer curl.
final _curl = [
  Pose(
    pelvis: const V3(0, 0.92, 0),
    ankles: sym(const V3(0.13, 0.08, 0)),
    wrists: sym(const V3(0, -0.566, 0.047)),
    wristsFromShoulders: true,
    elbowPoles: sym(const V3(0, -0.2, -1)),
  ),
  Pose(
    pelvis: const V3(0, 0.92, 0),
    ankles: sym(const V3(0.13, 0.08, 0)),
    wrists: sym(const V3(0, -0.13, 0.21)),
    wristsFromShoulders: true,
    elbowPoles: sym(const V3(0, -0.2, -1)),
  ),
];
