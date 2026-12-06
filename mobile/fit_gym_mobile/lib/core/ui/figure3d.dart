import 'dart:math';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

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
  });

  final V3 pelvis;
  final double trunk;
  final Pair ankles, wrists, kneePoles, elbowPoles, toes;
  final bool wristsFromShoulders;

  Pose lerp(Pose o, double t) => Pose(
    pelvis: pelvis.lerp(o.pelvis, t),
    trunk: trunk + (o.trunk - trunk) * t,
    ankles: _lerpPair(ankles, o.ankles, t),
    wrists: _lerpPair(wrists, o.wrists, t),
    wristsFromShoulders: wristsFromShoulders,
    kneePoles: _lerpPair(kneePoles, o.kneePoles, t),
    elbowPoles: _lerpPair(elbowPoles, o.elbowPoles, t),
    toes: _lerpPair(toes, o.toes, t),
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
      shoulder[s] = pelvis + axis * _shoulderUp + out * _shoulderHalf;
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

@immutable
class Box3 {
  const Box3(this.min, this.max);
  final V3 min, max;
}

/// Key poses of one exercise plus its equipment. Guide phase i runs from pose i to pose i+1 (cyclic).
@immutable
class Motion {
  const Motion({
    required this.poses,
    this.boxes = const [],
    this.bar,
    this.dumbbells = const {},
    this.armSides = const {0, 1},
    this.yaw = 1.05,
    this.handBar = false,
    this.cable,
    this.footPlate = false,
  });

  final List<Pose> poses;
  final List<Box3> boxes;
  final (V3, V3)? bar;
  final Set<int> dumbbells, armSides;
  final double yaw;

  /// A bar held in both hands (barbell, cable handle bar), moving with them.
  final bool handBar;

  /// Pulley the cable runs to from between the hands.
  final V3? cable;

  /// Machine foot plate under both feet, moving with them (leg press).
  final bool footPlate;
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

/// Pose shown at [t] (0–1) through the cycle, with a short hold at each key pose.
(Pose, int, double) poseAt(Motion m, int phaseCount, double t) {
  final n = max(1, phaseCount);
  final i = min((t * n).floor(), n - 1);
  final u = Curves.easeInOut.transform(
    ((t * n - i - 0.12) / 0.76).clamp(0.0, 1.0),
  );
  final a = m.poses[i % m.poses.length], b = m.poses[(i + 1) % m.poses.length];
  return (a.lerp(b, u), i, u);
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

  Duration get _cycle => Duration(
    milliseconds: 2400 * max<int>(1, widget.phases.length) * (_slow ? 2 : 1),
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
    return (best + 0.99) / n;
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
      );
      final phase = widget.phases.isEmpty ? null : widget.phases[index];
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
                    child: CustomPaint(
                      painter: _FigurePainter(
                        motion: widget.motion,
                        pose: pose,
                        intensity: phase == null
                            ? const {}
                            : muscleIntensity(widget.phases, index, u),
                        primary: widget.primary,
                        secondary: widget.secondary,
                        marks: widget.marks,
                        focus: widget.focus,
                        yaw: _yaw,
                        pitch: _pitch,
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
              const Spacer(),
              Text('Kéo để xoay', style: FitText.caption13),
            ],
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
              'Đỏ đậm, dày: cơ đang co. Đỏ nhạt, mảnh: cơ đang giãn. Chấm tròn: nguyên ủy; vòng tròn: bám tận.',
              style: FitText.caption13,
            ),
          ],
        ],
      );
    },
  );
}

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
  });

  final Motion motion;
  final Pose pose;
  final Map<String, double> intensity;
  final List<String> primary, secondary, marks;
  final String? focus;
  final double yaw, pitch;

  static const _bodyNear = Color(0xFF8C867B), _bodyFar = Color(0xFF4E4A44);
  static const _prop = Color(0xFF6B665D);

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
      final c = [
        for (final x in [b.min.x, b.max.x])
          for (final y in [b.min.y, b.max.y])
            for (final z in [b.min.z, b.max.z]) V3(x, y, z),
      ];
      for (final (i, f) in faces.indexed) {
        final pts = [for (final j in f) project(c[j])];
        // Faces sit slightly behind a body part at the same depth (the body rests on them).
        items.add((
          pts.map((p) => p.$2).reduce((a, b) => a + b) / 4 - 0.05,
          () => canvas.drawPath(
            Path()..addPolygon([for (final p in pts) p.$1], true),
            Paint()
              ..color = Color.lerp(_prop, Colors.black, i == 3 ? 0 : 0.25)!,
          ),
        ));
      }
    }
    if (motion.bar case (final a, final b)) {
      capsule(a, b, 0.018, color: const Color(0xFF9A948A));
    }

    capsule(s.pelvis, s.pelvis + s.axis * 0.25, 0.13);
    capsule(s.pelvis + s.axis * 0.25, s.neck - s.axis * 0.04, 0.145);
    capsule(s.hip[0], s.hip[1], 0.09);
    capsule(s.shoulder[0], s.shoulder[1], 0.065);
    capsule(s.neck - s.axis * 0.05, s.neck + s.axis * 0.05, 0.045);
    for (final i in [0, 1]) {
      capsule(s.hip[i], s.knee[i], 0.075);
      capsule(s.knee[i], s.ankle[i], 0.055);
      capsule(s.ankle[i], s.toe[i], 0.035);
      capsule(s.shoulder[i], s.elbow[i], 0.05);
      capsule(s.elbow[i], s.wrist[i], 0.04);
      final hand = s.wrist[i] + (s.wrist[i] - s.elbow[i]).unit * 0.07;
      capsule(s.wrist[i], hand, 0.035);
      if (motion.dumbbells.contains(i)) {
        final grip = s.wrist[i].lerp(hand, 0.5);
        capsule(
          grip - _lat * 0.1,
          grip + _lat * 0.1,
          0.015,
          color: const Color(0xFFB5AFA4),
        );
        for (final e in [-0.08, 0.08]) {
          capsule(
            grip + _lat * (e - 0.02),
            grip + _lat * (e + 0.02),
            0.055,
            color: const Color(0xFF3A3733),
          );
        }
      }
    }
    final hands = [
      for (final i in [0, 1])
        s.wrist[i] + (s.wrist[i] - s.elbow[i]).unit * 0.035,
    ];
    final between = hands[0].lerp(hands[1], 0.5);
    if (motion.cable case final pulley?) {
      capsule(between, pulley, 0.006, color: const Color(0xFF9A948A));
      capsule(pulley, pulley + const V3(0, 0.001, 0), 0.03, color: _prop);
    }
    if (motion.handBar) {
      final along = (hands[0] - hands[1]).unit;
      final a = hands[0] + along * 0.12, b = hands[1] - along * 0.12;
      capsule(a, b, 0.015, color: const Color(0xFFB5AFA4));
      if (motion.cable == null) {
        // Not a cable handle: a barbell, so plates at both ends.
        for (final (end, dir) in [(a, along), (b, along * -1)]) {
          capsule(end, end + dir * 0.05, 0.12, color: const Color(0xFF3A3733));
        }
      }
    }
    if (motion.footPlate) {
      final feet = s.ankle[0].lerp(s.ankle[1], 0.5);
      final toe = s.toe[0].lerp(s.toe[1], 0.5);
      final face = feet.lerp(toe, 0.5) + (toe - s.knee[0]).unit * 0.06;
      capsule(face - _lat * 0.25, face + _lat * 0.25, 0.14, color: _prop);
    }
    final (hp, hd) = project(s.head);
    items.add((
      hd,
      () => canvas.drawCircle(hp, 0.11 * k, Paint()..color = shade(hd)),
    ));

    items.sort((a, b) => a.$1.compareTo(b.$1));
    for (final (_, draw) in items) {
      draw();
    }

    // Muscles go on top, x-ray style, so the worked ones are never hidden; those on the far side are fainter.
    final ends = <(Offset, Offset, String, double)>[];
    final pale = Color.lerp(FitColors.plateRed, Colors.white, 0.35)!;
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
          () => canvas.drawPath(
            Path()..addPolygon([for (final p in path) p.$1], false),
            Paint()
              ..style = PaintingStyle.stroke
              ..color = Color.lerp(
                pale,
                FitColors.plateRed,
                c,
              )!.withValues(alpha: alpha)
              ..strokeWidth = (0.034 + 0.03 * c) * k * weight
              ..strokeCap = StrokeCap.round
              ..strokeJoin = StrokeJoin.round,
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
