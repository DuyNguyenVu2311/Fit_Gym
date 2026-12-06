import 'dart:math';

import 'figure3d.dart';

// Key poses for the catalog exercises, keyed by `guide.motion` (docs/exercise-guides/guides.json).
// Positions in metres: y up from the floor, z forward, x to the left. Pose i starts guide phase i.
// The poses follow the ACE steps cited in the guide (e.g. squat bottom: thighs about parallel,
// shin and trunk about parallel); they illustrate the movement and are not measured from a person.

const _hang = (V3(0, -0.56, 0.02), V3(0, -0.56, 0.02));
const _flatFoot = (V3(0, -0.05, 0.17), V3(0, -0.05, 0.17));
const _toesDown = (V3(0, -0.09, 0.02), V3(0, -0.09, 0.02));

Box3 _box(double x0, double y0, double z0, double x1, double y1, double z1) =>
    Box3(V3(x0, y0, z0), V3(x1, y1, z1));

/// Flat bench along z with two legs.
List<Box3> _bench(
  double x0,
  double x1,
  double z0,
  double z1, {
  double top = 0.45,
}) => [
  _box(x0, top - 0.07, z0, x1, top, z1),
  _box(x0 + 0.04, 0, z0 + 0.05, x1 - 0.04, top - 0.07, z0 + 0.12),
  _box(x0 + 0.04, 0, z1 - 0.12, x1 - 0.04, top - 0.07, z1 - 0.05),
];

/// Backrest along a trunk leaning back by [trunk] radians from [pelvis], drawn as small steps.
List<Box3> _backrest(V3 pelvis, double trunk) {
  final axis = V3(0, cos(trunk), sin(trunk));
  final behind = V3(0, sin(trunk), -cos(trunk)) * 0.15;
  return [
    for (final t in [0.05, 0.2, 0.35, 0.5, 0.65])
      if (pelvis + axis * t + behind case final c)
        _box(-0.17, c.y - 0.06, c.z - 0.06, 0.17, c.y + 0.06, c.z + 0.06),
  ];
}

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
        pelvis: const V3(0, 0.13, 0.20),
        trunk: 1.536,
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
        wrists: sym(const V3(0.28, 0.62, -0.20)),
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
    bar: (const V3(-0.6, 2.2, 0), const V3(0.6, 2.2, 0)),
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
  'bicepsCurl': Motion(
    dumbbells: const {0, 1},
    poses: [
      Pose(
        pelvis: const V3(0, 0.92, 0),
        ankles: sym(const V3(0.13, 0.08, 0)),
        wrists: sym(const V3(0, -0.56, 0.03)),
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
    ],
  ),
  'barbellBenchPress': Motion(
    yaw: 1.2,
    boxes: _bench(-0.16, 0.16, -0.75, 0.55),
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
      _box(-0.17, 0.38, -0.05, 0.17, 0.45, 0.35),
      _box(-0.13, 0, 0, 0.13, 0.38, 0.25),
      ..._backrest(const V3(0, 0.55, 0.15), -0.8),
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
      _box(-0.2, 0.38, -0.2, 0.2, 0.45, 0.25),
      _box(-0.12, 0, -0.1, 0.12, 0.38, 0.1),
      _box(-0.2, 0.62, 0.22, 0.2, 0.7, 0.38),
    ],
    cable: const V3(0, 2.15, 0.15),
    handBar: true,
    poses: [
      Pose(
        pelvis: const V3(0, 0.55, 0),
        trunk: -0.3,
        ankles: sym(const V3(0.15, 0.08, 0.42)),
        kneePoles: sym(const V3(0, 1, 0.3)),
        toes: _flatFoot,
        wrists: sym(const V3(0.40, 1.56, 0.02)),
        elbowPoles: sym(const V3(1, 0, 0)),
      ),
      Pose(
        pelvis: const V3(0, 0.55, 0),
        trunk: -0.3,
        ankles: sym(const V3(0.15, 0.08, 0.42)),
        kneePoles: sym(const V3(0, 1, 0.3)),
        toes: _flatFoot,
        wrists: sym(const V3(0.30, 1.10, 0.06)),
        elbowPoles: sym(const V3(0.6, -1, -0.4)),
      ),
    ],
  ),
  'seatedRow': Motion(
    yaw: 1.3,
    boxes: [
      _box(-0.18, 0.33, -0.25, 0.18, 0.40, 0.2),
      _box(-0.12, 0, -0.2, 0.12, 0.33, 0.1),
      _box(-0.2, 0.1, 0.78, 0.2, 0.5, 0.84),
    ],
    cable: const V3(0, 0.78, 0.9),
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
      ),
    ],
  ),
  'legPress': Motion(
    yaw: 1.35,
    boxes: [
      _box(-0.18, 0.38, -0.2, 0.18, 0.45, 0.2),
      _box(-0.12, 0, -0.15, 0.12, 0.38, 0.15),
      ..._backrest(const V3(0, 0.55, 0), -0.45),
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
    boxes: _bench(-0.17, 0.17, -0.55, 0.75, top: 0.52),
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
      _box(-0.4, 0, 0.62, 0.4, 1.7, 0.68),
    ],
    poses: [
      Pose(
        pelvis: const V3(0, 0.94, 0),
        ankles: (const V3(0.08, 0.12, 0), const V3(-0.10, 0.40, -0.22)),
        kneePoles: (const V3(0.2, 0, 1), const V3(-0.1, -0.3, 1)),
        toes: (const V3(0, -0.02, 0.17), const V3(0, -0.10, 0.12)),
        wrists: sym(const V3(0.22, 1.32, 0.60)),
        elbowPoles: sym(const V3(0.4, -1, -0.3)),
      ),
      Pose(
        pelvis: const V3(0, 1.07, 0.04),
        ankles: (const V3(0.08, 0.26, 0.05), const V3(-0.10, 0.53, -0.18)),
        kneePoles: (const V3(0.2, 0, 1), const V3(-0.1, -0.3, 1)),
        toes: (const V3(0, -0.15, 0.09), const V3(0, -0.10, 0.12)),
        wrists: sym(const V3(0.22, 1.32, 0.60)),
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
    cable: const V3(0, 2.1, 0.35),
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
