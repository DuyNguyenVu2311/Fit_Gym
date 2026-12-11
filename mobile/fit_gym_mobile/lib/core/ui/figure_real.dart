// Real 3D person for the exercise figure: a skinned glTF body whose bones follow the same
// key poses as the drawn figure (figure3d.dart), with the worked muscles painted on it.
// Model: human-muscle-rig 1.0.0 (lighter model), © 2026 Robin Neubauer, CC BY 4.0,
// github.com/robin38n/human-muscle-rig; adapted from BodyParts3D, © The Database Center for
// Life Science, CC BY 4.0. Notice: assets/models/human-muscle-rig.NOTICE.md.
import 'dart:io' show Platform;
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:three_js/three_js.dart' as three;

import 'figure3d.dart';
import 'fit_tokens.dart';
import 'muscle_rig_cells.dart';

/// Not on web (the renderer needs an extra script there) and not in widget tests (no GPU).
final bool realFigureSupported =
    !kIsWeb && !Platform.environment.containsKey('FLUTTER_TEST');

/// What the figure shows this frame; the owner writes it, the renderer reads it every tick.
class RealFigureFrame {
  RealFigureFrame(this.motion);
  final Motion motion;
  Pose? pose;
  Map<String, double> intensity = const {};
  List<String> primary = const [], secondary = const [];
  String? focus;
  double yaw = 0, pitch = 0.18;
}

class RealFigureView extends StatefulWidget {
  const RealFigureView({super.key, required this.frame});
  final RealFigureFrame frame;

  @override
  State<RealFigureView> createState() => _RealFigureViewState();
}

/// Our figure's pelvis height standing with straight legs (pelvis y of the standing key poses).
const _standingPelvis = 0.92;

class _RealFigureViewState extends State<RealFigureView> {
  // Created at the first layout: the renderer takes a fixed size, else it fills the whole window.
  three.ThreeJS? _view;
  three.ThreeJS get _three => _view!;

  three.Object3D? _model;

  @override
  void dispose() {
    // shortcut: the skinned body is detached instead of disposed; disposing it breaks the
    // skinning of the next figure opened (three_js 0.3.0). Recheck when upgrading three_js.
    if (_model case final m?) _view?.scene.remove(m);
    _view?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => (_view ??= three.ThreeJS(
      size: Size(box.maxWidth, box.maxHeight),
      onSetupComplete: () {
        if (mounted) return setState(() {});
        // Closed while the model loaded: the viewer starts its ticker after setup anyway and
        // nothing would ever stop it.
        _view?.ticker?.dispose();
        _view?.ticker = null;
      },
      setup: _setup,
      settings: three.Settings(clearColor: 0x212121, antialias: true),
    )).build(),
  );

  Future<void> _setup() async {
    final f = widget.frame;
    final motion = f.motion;
    _three.scene = three.Scene();
    _three.camera = three.PerspectiveCamera(
      35,
      _three.width / _three.height,
      0.05,
      50,
    );
    final gltf = await three.GLTFLoader().fromAsset(
      'assets/models/human-muscle-rig.lite.glb',
    );
    // Closed while loading: the viewer is already disposed, so build nothing on it.
    if (!mounted) return;
    final model = _model = gltf!.scene;
    _three.scene.add(model);
    three.SkinnedMesh? found;
    model.traverse((o) {
      if (o is three.SkinnedMesh) found = o;
    });
    final body = found!..frustumCulled = false;

    // Each vertex samples its structure's cell of one palette texture; painting a cell colours
    // that muscle (the model's documented way to highlight, INTEGRATION.md "Highlighting").
    const width = rigPaletteCells * rigPaletteCellPixels;
    final texels = Uint8List(width * rigPaletteRows * 4);
    final palette =
        three.DataTexture(texels, width, rigPaletteRows, three.RGBAFormat)
          ..colorSpace = three.SRGBColorSpace
          ..flipY = false
          ..minFilter = three.LinearFilter
          ..magFilter = three.LinearFilter
          ..generateMipmaps = false;
    void paint(int cell, int r, int g, int b) {
      for (var row = 0; row < rigPaletteRows; row++) {
        final f =
            rigPaletteShadeMin +
            (1 - rigPaletteShadeMin) * row / (rigPaletteRows - 1);
        for (var p = 0; p < rigPaletteCellPixels; p++) {
          final i = (row * width + cell * rigPaletteCellPixels + p) * 4;
          texels[i] = (r * f).round();
          texels[i + 1] = (g * f).round();
          texels[i + 2] = (b * f).round();
          texels[i + 3] = 255;
        }
      }
    }

    void paintDefaults() {
      for (final (first, last, r, g, b) in rigLayerColors) {
        for (var c = first; c <= last; c++) {
          paint(c, r, g, b);
        }
      }
    }

    body.material = three.MeshStandardMaterial({
      three.MaterialProperty.map: palette,
      three.MaterialProperty.roughness: 0.75,
      three.MaterialProperty.metalness: 0.0,
      three.MaterialProperty.side: three.DoubleSide,
    });
    model.updateMatrixWorld(true);

    final bones = <String, three.Object3D>{};
    model.traverse((o) {
      if (o.name.isNotEmpty) bones[o.name] = o;
    });
    three.Vector3 world(String name) {
      final b = bones[name];
      if (b == null) throw StateError('no bone $name in ${bones.keys}');
      return b.getWorldPosition(three.Vector3());
    }

    // The rig's axes are ours (x = its left, y = up, z = front); measured from the bind pose
    // anyway so a scaled or turned glTF root still lines up.
    final up = world('neck_01').sub(world('pelvis')).normalize();
    final side = world('thigh_l').sub(world('thigh_r'));
    side.sub(up.clone().scale(side.dot(up))).normalize();
    final front = side.clone().cross(up).normalize();
    three.Vector3 dir(V3 v) => side.clone().scale(v.x)
      ..add(up.clone().scale(v.y))
      ..add(front.clone().scale(v.z));
    final scale =
        (world('shin_l').sub(world('thigh_l')).length +
            world('foot_l').sub(world('shin_l')).length) /
        (thighLength + shinLength);
    final floor = world('pelvis')
        .sub(up.clone().scale(_standingPelvis * scale));
    three.Vector3 at(V3 p) => floor.clone().add(dir(p).scale(scale));

    final bindRotation = {
      for (final b in bones.values) b: b.quaternion.clone(),
    };
    final bindModelPosition = model.position.clone();

    /// Turns a bone by [delta] in world space.
    void turn(three.Object3D b, three.Quaternion delta) {
      final w = b.getWorldQuaternion(three.Quaternion());
      final parent = b.parent!.getWorldQuaternion(three.Quaternion());
      b.quaternion.setFrom(parent.invert().multiply(delta.multiply(w)));
      b.updateMatrixWorld(true);
    }

    void aim(String name, String child, three.Vector3 to) {
      final cur = world(child).sub(world(name)).normalize();
      turn(
        bones[name]!,
        three.Quaternion().setFromUnitVectors(cur, to.clone().normalize()),
      );
    }

    // The rig's data is for the left side; the right mirrors x. A rotation axis mirrors as
    // (x, -y, -z), a point or direction as (-x, y, z) (human-muscle-rig.json, *_r joints).
    three.Vector3 axisOf(_V a, int i) => i == 0
        ? three.Vector3(a.$1, a.$2, a.$3)
        : three.Vector3(a.$1, -a.$2, -a.$3);
    three.Vector3 pointOf(_V a, int i) =>
        three.Vector3(i == 0 ? a.$1 : -a.$1, a.$2, a.$3);
    V3 vOf(three.Vector3 v) => V3(v.x, v.y, v.z);
    final grip = motion.grippingHands;

    /// Turns the upper arm about itself so the elbow bends about its own hinge, in the plane the
    /// figure's elbow pole gives; else the palm faces wherever the shortest swing leaves it.
    void alignElbow(Skeleton s, int i, String k) {
      final u = dir(s.elbow[i] - s.shoulder[i]).normalize();
      final hinge = u.clone().cross(dir(flexorSide(s, i)));
      final arm = bones['upper_arm_$k']!;
      final now = axisOf(_forearmFlexion, i)
        ..applyQuaternion(arm.getWorldQuaternion(three.Quaternion()));
      final angle = twistAbout(vOf(u), vOf(now), vOf(hinge));
      turn(arm, three.Quaternion().setFromAxisAngle(u, angle));
    }

    /// Closes the fingers round a handle, as the rig's chin_up_hang pose grips its bar.
    void close(int i, String k) {
      for (final (name, turns) in _gripFingers) {
        final q = three.Quaternion();
        for (final (axis, degrees) in turns) {
          q.multiply(
            three.Quaternion().setFromAxisAngle(
              axisOf(axis, i),
              degrees * pi / 180,
            ),
          );
        }
        bones['${name}_$k']!.quaternion.setFrom(q);
      }
    }

    String handOf(int i) => i == 0 ? 'hand_l' : 'hand_r';
    three.Vector3 palm(int i) =>
        bones[handOf(i)]!.localToWorld(pointOf(_palmOffset, i));
    // The handle's line through the closed hand.
    three.Vector3 across(int i) => pointOf(_palmAlong, i)
      ..applyQuaternion(
        bones[handOf(i)]!.getWorldQuaternion(three.Quaternion()),
      );

    /// The hand's finger line and the side its palm faces, square to that line.
    (three.Vector3, three.Vector3) palmFacing(int i, String k) {
      final hand = world(handOf(i));
      final along = world('middle_01_$k').sub(hand).normalize();
      final palmSide = palm(i).sub(hand);
      return (along, palmSide..sub(along.clone().scale(palmSide.dot(along))));
    }

    /// Turns the forearm so that bending the wrist from the forearm's line to [fingers] lays the
    /// palm down: before the bend the palm faces where that bend takes "down" from.
    void plant(int i, String k, three.Vector3 fingers) {
      final radius = bones['radius_$k']!;
      final (along, palmSide) = palmFacing(i, k);
      final want = up.clone().negate()
        ..applyQuaternion(
          three.Quaternion().setFromUnitVectors(fingers, along),
        );
      final axis = axisOf(_radiusSupination, i)
        ..applyQuaternion(radius.parent!.getWorldQuaternion(three.Quaternion()))
        ..normalize();
      var degrees = twistAbout(vOf(axis), vOf(palmSide), vOf(want)) * 180 / pi;
      // The rig turns the radius from -170 to 10 degrees; go round the short way inside that.
      if (degrees > 95) degrees -= 360;
      radius.quaternion.setFromAxisAngle(
        axisOf(_radiusSupination, i),
        degrees.clamp(-170.0, 10.0) * pi / 180,
      );
      radius.updateMatrixWorld(true);
    }

    // In-between joints take a share of their joint's turn (INTEGRATION.md "In-between joints").
    const eases = [
      ('upper_arm', ['upper_arm_ease1', 'upper_arm_ease2'], [1 / 3, 2 / 3]),
      ('forearm', ['forearm_ease1'], [0.5]),
      ('radius', ['radius_ease1', 'radius_ease2'], [1 / 3, 2 / 3]),
      ('thigh', ['thigh_ease1', 'thigh_ease2'], [1 / 3, 2 / 3]),
      ('shin', ['shin_ease1'], [0.5]),
    ];

    // Rest positions (metres, model axes) of the left shoulder blade's and collarbone's joints and
    // the point where they meet (human-muscle-rig.json joints and drivers.follow; the right
    // side mirrors x). Rest rotations are the identity, so local axes are these axes.
    const blade = (0.039188, 1.25497, 0.096801);
    const collar = (0.01711, 1.315187, 0.137555);
    const meet = (0.14349, 1.345919, 0.066715);
    three.Vector3 rest((double, double, double) p, double side) =>
        three.Vector3(p.$1 * side, p.$2, p.$3);

    /// A raised arm takes the shoulder blade with it, and the collarbone follows the blade.
    void shoulder(Skeleton s, int i, String k) {
      final out = i == 0 ? 1.0 : -1.0;
      final arm = (s.elbow[i] - s.shoulder[i]).unit;
      final degrees = shoulderRhythmDegrees(
        V3(0, arm.dot(s.axis), arm.dot(s.front)),
      );
      // The blade's 'upward' axis of the left side; x mirrors for the right.
      final axis = three.Vector3(-0.561718 * out, -0.193507, 0.80438 * out);
      final turn = three.Quaternion().setFromAxisAngle(
        axis,
        degrees * pi / 180,
      );
      bones['scapula_$k']!.quaternion.setFrom(turn);
      final pivot = rest(blade, out), c = rest(collar, out);
      final from = rest(meet, out);
      final to = from.clone().sub(pivot)..applyQuaternion(turn);
      to.add(pivot);
      bones['clavicle_$k']!.quaternion.setFromUnitVectors(
        from.sub(c).normalize(),
        to.sub(c).normalize(),
      );
      model.updateMatrixWorld(true);
    }

    // shortcut: the trunk turns as one piece; bend the spine joints too if rows or deadlifts
    // look stiff.
    void pose(Skeleton s) {
      bindRotation.forEach((b, q) => b.quaternion.setFrom(q));
      model.position.setFrom(bindModelPosition);
      model.updateMatrixWorld(true);
      aim('pelvis', 'neck_01', dir(s.axis));
      for (final (i, k) in const [(0, 'l'), (1, 'r')]) {
        aim('thigh_$k', 'shin_$k', dir(s.knee[i] - s.hip[i]));
        aim('shin_$k', 'foot_$k', dir(s.ankle[i] - s.knee[i]));
        aim('foot_$k', 'toes_$k', dir(s.toe[i] - s.ankle[i]));
        shoulder(s, i, k);
        aim('upper_arm_$k', 'forearm_$k', dir(s.elbow[i] - s.shoulder[i]));
        final holds = grip.contains(i);
        final fingers = switch (plantedFingers(motion, s, i)) {
          final f? => dir(f).normalize(),
          null => null,
        };
        if (holds || fingers != null) alignElbow(s, i, k);
        if (holds) {
          bones['radius_$k']!.quaternion.setFromAxisAngle(
            axisOf(_radiusSupination, i),
            motion.supination * pi / 180,
          );
        }
        aim('forearm_$k', 'hand_$k', dir(s.wrist[i] - s.elbow[i]));
        if (fingers != null) {
          plant(i, k, fingers);
          aim('forearm_$k', 'hand_$k', dir(s.wrist[i] - s.elbow[i]));
        }
        aim('hand_$k', 'middle_01_$k', fingers ?? dir(s.wrist[i] - s.elbow[i]));
        if (fingers != null) {
          // The forearm stops at the rig's limit up to about 35 degrees short of palm down
          // (bench dip, plank, row); the hand turns the rest, where a person turns the shoulder in.
          final (along, palmSide) = palmFacing(i, k);
          final down = up.clone().negate();
          turn(
            bones[handOf(i)]!,
            three.Quaternion().setFromAxisAngle(
              along,
              twistAbout(vOf(along), vOf(palmSide), vOf(down)),
            ),
          );
        }
        if (holds) close(i, k);
        for (final (of, names, shares) in eases) {
          final q = bones['${of}_$k']!.quaternion;
          for (final (j, n) in names.indexed) {
            bones['${n}_$k']!.quaternion.setFrom(
              three.Quaternion().slerp(q, shares[j]),
            );
          }
        }
      }
      model.position.add(at(s.pelvis).sub(world('pelvis')));
      model.updateMatrixWorld(true);
    }

    // Floor, then equipment.
    final ground = three.Mesh(
      three.PlaneGeometry(4, 4),
      three.MeshPhongMaterial({
        three.MaterialProperty.color: 0x1B1D22,
        three.MaterialProperty.specular: 0x262A33,
        three.MaterialProperty.shininess: 12,
      }),
    );
    ground.quaternion.setFromUnitVectors(three.Vector3(0, 0, 1), up);
    ground.position.setFrom(at(const V3(0, 0, 0)));
    _three.scene.add(ground);

    final basis = three.Quaternion().setFromRotationMatrix(
      three.Matrix4().makeBasis(side, up, front),
    );
    // Commercial gym Phong materials give crisp specular highlights without needing an envMap.
    final materials = {
      for (final (kind, color, specular, shininess) in const [
        (PropKind.frame, 0x353C47, 0x8A96A8, 55.0),
        (PropKind.pad, 0x111317, 0x3B414D, 32.0),
        (PropKind.metal, 0xDCE3EC, 0xFFFFFF, 120.0),
        (PropKind.weight, 0x1C1F26, 0x4E5563, 22.0),
        (PropKind.accent, 0xD93829, 0xFF9A8E, 75.0),
      ])
        kind: three.MeshPhongMaterial({
          three.MaterialProperty.color: color,
          three.MaterialProperty.specular: specular,
          three.MaterialProperty.shininess: shininess,
        }),
    };
    three.Mesh part(three.BufferGeometry g, PropKind kind) {
      final m = three.Mesh(g, materials[kind]);
      _three.scene.add(m);
      return m;
    }

    for (final b in motion.boxes) {
      final size = b.max - b.min;
      final q = b.tilt == 0
          ? basis
          : basis.clone().multiply(
              three.Quaternion().setFromAxisAngle(
                three.Vector3(1, 0, 0),
                b.tilt,
              ),
            );
      part(
          three.BoxGeometry(size.x * scale, size.y * scale, size.z * scale),
          b.kind,
        )
        ..quaternion.setFrom(q)
        ..position.setFrom(at(b.min.lerp(b.max, 0.5)));
    }
    // A unit cylinder along y, stretched between two points of our figure.
    three.Mesh rodKind(double radius, PropKind kind, {int segments = 20}) =>
        part(
          three.CylinderGeometry(radius * scale, radius * scale, 1, segments),
          kind,
        );
    // Between two scene points.
    void place(three.Mesh m, three.Vector3 pa, three.Vector3 pb) {
      final d = pb.clone().sub(pa);
      m.position.setFrom(pa.clone().add(pb).scale(0.5));
      m.quaternion.setFromUnitVectors(
        three.Vector3(0, 1, 0),
        d.clone().normalize(),
      );
      m.scale.setValues(1, max(d.length, 1e-4), 1);
    }

    for (final r in motion.rods) {
      place(
        rodKind(r.radius, r.kind, segments: 24),
        at(r.a),
        at(r.b),
      );
    }
    if (motion.bar case (final a, final b)) {
      place(rodKind(0.018, PropKind.metal), at(a), at(b));
    }
    // Moving equipment runs after the body is posed, so it can sit in the closed hands.
    final moving = <void Function(Skeleton)>[];
    const lat = V3(1, 0, 0);
    three.Vector3 mid(three.Vector3 a, three.Vector3 b) =>
        a.clone().add(b).scale(0.5);
    three.Vector3 off(three.Vector3 p, three.Vector3 d, double metres) =>
        p.clone().add(d.clone().scale(metres * scale));

    // Normalized rep travel 0..1 (rest -> peak contraction) to animate weight stacks smoothly.
    final restSkel = Skeleton(motion.poses.first);
    final peakSkel = Skeleton(motion.poses.last);
    double repProgress(Skeleton s) {
      final a0 = motion.shinPad ? restSkel.ankle[0] : restSkel.wrist[0];
      final a1 = motion.shinPad ? peakSkel.ankle[0] : peakSkel.wrist[0];
      final cur = motion.shinPad ? s.ankle[0] : s.wrist[0];
      final span = a1 - a0;
      final denom = span.dot(span);
      if (denom < 1e-6) return 0;
      return ((cur - a0).dot(span) / denom).clamp(0.0, 1.0);
    }

    // Animated selectorized weight stack (5 cast-iron plates + red top plate & selector pin).
    V3? stackTop;
    if (motion.weightStack case final ws?) {
      final isSide = ws.x.abs() > 0.2;
      const plateCount = 5;
      const plateH = 0.062, plateGap = 0.014;
      final plateW = isSide ? 0.16 : 0.22;
      final plateD = isSide ? 0.20 : 0.14;
      final plates = [
        for (var i = 0; i < plateCount; i++)
          part(
            three.BoxGeometry(plateW * scale, plateH * scale, plateD * scale),
            i == plateCount - 1 ? PropKind.accent : PropKind.weight,
          )..quaternion.setFrom(basis),
      ];
      final pin = rodKind(0.011, PropKind.accent, segments: 12);
      stackTop = ws + V3(0, plateCount * (plateH + plateGap), 0);
      moving.add((s) {
        final lift = repProgress(s) * 0.24;
        for (var i = 0; i < plateCount; i++) {
          final py = ws.y + i * (plateH + plateGap) + plateH * 0.5 + lift;
          plates[i].position.setFrom(at(V3(ws.x, py, ws.z)));
        }
        final pinY = ws.y + 2 * (plateH + plateGap) + plateH * 0.5 + lift;
        if (isSide) {
          place(
            pin,
            at(V3(ws.x, pinY, ws.z + plateD * 0.5)),
            at(V3(ws.x, pinY, ws.z + plateD * 0.5 + 0.055)),
          );
        } else {
          place(
            pin,
            at(V3(ws.x, pinY, ws.z - plateD * 0.5)),
            at(V3(ws.x, pinY, ws.z - plateD * 0.5 - 0.055)),
          );
        }
      });
    }

    // One dumbbell held in both hands (goblet squat) stands upright, its top plate in the palms.
    final cupped = motion.dumbbells.length == 1 && grip.length == 2;
    for (final i in motion.dumbbells) {
      final handle = rodKind(0.015, PropKind.metal);
      final plates = [
        rodKind(0.058, PropKind.weight),
        rodKind(0.058, PropKind.weight),
      ];
      final accents = [
        rodKind(0.060, PropKind.accent),
        rodKind(0.060, PropKind.accent),
      ];
      moving.add((s) {
        final (c, d) = cupped
            ? (off(mid(palm(0), palm(1)), up, -0.08), up)
            : (palm(i), across(i).normalize());
        place(handle, off(c, d, -0.11), off(c, d, 0.11));
        for (final (j, e) in [-0.082, 0.082].indexed) {
          place(plates[j], off(c, d, e - 0.024), off(c, d, e + 0.024));
          place(accents[j], off(c, d, e - 0.005), off(c, d, e + 0.005));
        }
      });
    }
    void addPulleyWheel(V3 pos, {double radius = 0.045}) {
      place(
        rodKind(radius, PropKind.metal, segments: 24),
        at(pos - lat * 0.014),
        at(pos + lat * 0.014),
      );
      place(
        rodKind(radius * 0.42, PropKind.accent, segments: 16),
        at(pos - lat * 0.018),
        at(pos + lat * 0.018),
      );
    }

    if (motion.cable case final pulley?) {
      final line = rodKind(0.006, PropKind.pad, segments: 10);
      addPulleyWheel(pulley);
      V3? rearPulley;
      three.Mesh? stackCable;
      if (stackTop != null) {
        rearPulley = V3(stackTop.x, pulley.y, stackTop.z);
        if ((pulley.z - stackTop.z).abs() > 0.08) {
          addPulleyWheel(rearPulley, radius: 0.040);
          place(
            rodKind(0.006, PropKind.pad, segments: 10),
            at(pulley),
            at(rearPulley),
          );
        }
        stackCable = rodKind(0.006, PropKind.pad, segments: 10);
      }
      // V-grip triangle attachment when holding a cable without a straight handBar (Seated Row, Pushdown).
      final vArms = !motion.handBar
          ? [
              rodKind(0.013, PropKind.metal, segments: 14),
              rodKind(0.013, PropKind.metal, segments: 14),
              rodKind(0.018, PropKind.pad, segments: 14),
              rodKind(0.018, PropKind.pad, segments: 14),
            ]
          : <three.Mesh>[];
      moving.add((s) {
        final h0 = palm(0), h1 = palm(1);
        final hMid = mid(h0, h1);
        final toPulley = at(pulley).sub(hMid).normalize();
        final apex = vArms.isNotEmpty
            ? hMid.clone().add(toPulley.clone().scale(0.09 * scale))
            : hMid;
        place(line, apex, at(pulley));
        if (vArms.isNotEmpty) {
          place(vArms[0], h0, apex);
          place(vArms[1], h1, apex);
          place(vArms[2], off(h0, up, -0.055), off(h0, up, 0.055));
          place(vArms[3], off(h1, up, -0.055), off(h1, up, 0.055));
        }
        if (stackCable != null && stackTop != null && rearPulley != null) {
          final lift = repProgress(s) * 0.24;
          place(
            stackCable,
            at(rearPulley),
            at(V3(stackTop.x, stackTop.y + lift, stackTop.z)),
          );
        }
      });
    }
    if (motion.handBar) {
      final isLatBar = motion.cable != null;
      final bar = rodKind(0.015, PropKind.metal);
      final latTips = isLatBar
          ? [
              rodKind(0.019, PropKind.pad, segments: 16),
              rodKind(0.019, PropKind.pad, segments: 16),
            ]
          : <three.Mesh>[];
      final plates = !isLatBar
          ? [rodKind(0.145, PropKind.weight), rodKind(0.145, PropKind.weight)]
          : <three.Mesh>[];
      final rings = !isLatBar
          ? [rodKind(0.148, PropKind.accent), rodKind(0.148, PropKind.accent)]
          : <three.Mesh>[];
      final collars = !isLatBar
          ? [rodKind(0.026, PropKind.metal), rodKind(0.026, PropKind.metal)]
          : <three.Mesh>[];
      moving.add((s) {
        final h0 = palm(0), h1 = palm(1);
        final along = h0.clone().sub(h1).normalize();
        if (isLatBar) {
          // Bent commercial lat pulldown bar: straight center + downward-angled rubber grip ends.
          final a = off(h0, along, 0.04), b = off(h1, along, -0.04);
          place(bar, a, b);
          final tipDir0 = along.clone().scale(0.88).add(up.clone().scale(-0.48)).normalize();
          final tipDir1 = along.clone().scale(-0.88).add(up.clone().scale(-0.48)).normalize();
          place(latTips[0], a, off(a, tipDir0, 0.14));
          place(latTips[1], b, off(b, tipDir1, 0.14));
        } else {
          final a = off(h0, along, 0.14), b = off(h1, along, -0.14);
          place(bar, a, b);
          place(plates[0], a, off(a, along, 0.048));
          place(plates[1], b, off(b, along, -0.048));
          place(rings[0], off(a, along, 0.016), off(a, along, 0.032));
          place(rings[1], off(b, along, -0.016), off(b, along, -0.032));
          place(collars[0], off(a, along, -0.02), a);
          place(collars[1], off(b, along, 0.02), b);
        }
      });
    }
    if (motion.shinPad) {
      final pad = rodKind(shinPadRadius, PropKind.pad, segments: 24);
      final capL = rodKind(shinPadRadius * 0.78, PropKind.metal, segments: 18);
      final capR = rodKind(shinPadRadius * 0.78, PropKind.metal, segments: 18);
      final lever = rodKind(0.018, PropKind.metal, segments: 16);
      final leverCross = rodKind(0.016, PropKind.metal, segments: 16);
      // Frame-mounted knee pivot cam hub (aligned with legExtension's seat pivot bracket).
      const pivotPt = V3(-0.23, 0.44, 0.36);
      place(
        rodKind(0.055, PropKind.accent, segments: 24),
        at(pivotPt - lat * 0.025),
        at(pivotPt + lat * 0.025),
      );
      three.Mesh? stackDropCable;
      V3? topSidePulley;
      if (stackTop != null) {
        // Route cable cleanly via lower guide pulley -> upper tower pulley -> vertical stack drop.
        final lowGuide = V3(stackTop.x, 0.44, 0.27);
        topSidePulley = V3(stackTop.x, 1.02, stackTop.z);
        addPulleyWheel(topSidePulley, radius: 0.036);
        place(
          rodKind(0.006, PropKind.pad, segments: 10),
          at(pivotPt - lat * 0.03),
          at(lowGuide),
        );
        place(
          rodKind(0.006, PropKind.pad, segments: 10),
          at(lowGuide),
          at(topSidePulley),
        );
        stackDropCable = rodKind(0.006, PropKind.pad, segments: 10);
      }
      moving.add((s) {
        final c = shinPadCentre(s);
        place(pad, at(c - lat * 0.19), at(c + lat * 0.19));
        place(capL, at(c + lat * 0.19), at(c + lat * 0.21));
        place(capR, at(c - lat * 0.21), at(c - lat * 0.19));
        final rollerEnd = c - lat * 0.23;
        place(lever, at(rollerEnd), at(pivotPt));
        place(leverCross, at(c - lat * 0.23), at(c - lat * 0.19));
        if (stackDropCable != null && stackTop != null && topSidePulley != null) {
          final lift = repProgress(s) * 0.24;
          place(
            stackDropCable,
            at(topSidePulley),
            at(V3(stackTop.x, stackTop.y + lift, stackTop.z)),
          );
        }
      });
    }
    if (motion.curlPad) {
      // Animated ankle roller + lever pivoting from the rear cam hub on Lying Leg Curl.
      final pad = rodKind(shinPadRadius, PropKind.pad, segments: 24);
      final capL = rodKind(shinPadRadius * 0.78, PropKind.metal, segments: 18);
      final capR = rodKind(shinPadRadius * 0.78, PropKind.metal, segments: 18);
      final lever = rodKind(0.018, PropKind.metal, segments: 16);
      const pivotPt = V3(-0.23, 0.60, -0.63);
      moving.add((s) {
        final aMid = s.ankle[0].lerp(s.ankle[1], 0.5);
        final kMid = s.knee[0].lerp(s.knee[1], 0.5);
        final shinDir = (aMid - kMid).unit;
        final back = V3(0, -shinDir.z, shinDir.y).unit;
        final c = aMid - shinDir * 0.05 + back * (shinRadius + shinPadRadius);
        place(pad, at(c - lat * 0.19), at(c + lat * 0.19));
        place(capL, at(c + lat * 0.19), at(c + lat * 0.21));
        place(capR, at(c - lat * 0.21), at(c - lat * 0.19));
        place(lever, at(c - lat * 0.22), at(pivotPt));
      });
    }
    if (motion.footPlate) {
      // Wide steel sled footplate + side Olympic weight plates & chrome sleeves moving along rails.
      final sledPlate = part(
        three.BoxGeometry(0.54 * scale, 0.34 * scale, 0.035 * scale),
        PropKind.frame,
      );
      final plateL = rodKind(0.14, PropKind.weight, segments: 24);
      final plateR = rodKind(0.14, PropKind.weight, segments: 24);
      final ringL = rodKind(0.143, PropKind.accent, segments: 24);
      final ringR = rodKind(0.143, PropKind.accent, segments: 24);
      final sleeveL = rodKind(0.025, PropKind.metal, segments: 16);
      final sleeveR = rodKind(0.025, PropKind.metal, segments: 16);
      moving.add((s) {
        final feet = s.ankle[0].lerp(s.ankle[1], 0.5);
        final toe = s.toe[0].lerp(s.toe[1], 0.5);
        final pushDir = (toe - s.knee[0]).unit;
        final face = feet.lerp(toe, 0.5) + pushDir * 0.055;
        sledPlate.position.setFrom(at(face));
        sledPlate.quaternion.setFromUnitVectors(
          three.Vector3(0, 0, 1),
          dir(pushDir).normalize(),
        );
        place(plateL, at(face + lat * 0.27), at(face + lat * 0.33));
        place(plateR, at(face - lat * 0.33), at(face - lat * 0.27));
        place(ringL, at(face + lat * 0.29), at(face + lat * 0.31));
        place(ringR, at(face - lat * 0.31), at(face - lat * 0.29));
        place(sleeveL, at(face + lat * 0.25), at(face + lat * 0.39));
        place(sleeveR, at(face - lat * 0.39), at(face - lat * 0.25));
      });
    }

    _three.scene.add(three.HemisphereLight(0xf4f7fc, 0x181b22, 0.45));
    final sun = three.DirectionalLight(0xffffff, 0.95);
    sun.position.setFrom(at(const V3(1.5, 3, 2.5)));
    _three.scene.add(sun);
    final rim = three.DirectionalLight(0xd8e4ff, 0.48);
    rim.position.setFrom(at(const V3(-1.8, 2.2, -2.0)));
    _three.scene.add(rim);

    // Fixed framing per exercise, fitted to every key pose, as the drawn figure does.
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
    // Wider than the drawn figure's fit: perspective enlarges whatever is near the camera.
    final distance = radius / sin(35 * pi / 360) * 1.3;

    final pale = Color.lerp(FitColors.plateRed, Colors.white, 0.35)!;
    int byte(double v) => (v * 255).round();
    _three.addAnimationEvent((dt) {
      final s = Skeleton(f.pose ?? motion.poses.first);
      pose(s);
      for (final move in moving) {
        move(s);
      }
      paintDefaults();
      // Secondary first so a cell shared with a primary muscle ends in the primary colour.
      for (final key in [...f.secondary, ...f.primary]) {
        final cells = rigMuscleCells[key];
        if (cells == null) continue;
        final amount =
            (f.primary.contains(key) ? 1.0 : 0.65) *
            (f.focus != null && f.focus != key ? 0.4 : 1.0);
        final red = Color.lerp(
          pale,
          FitColors.plateRed,
          f.intensity[key] ?? 0.5,
        )!;
        const muscle = Color(0xFF96989E);
        final c = Color.lerp(muscle, red, amount)!;
        for (final i in const [0, 1]) {
          if (_armMuscles.contains(key) && !motion.armSides.contains(i)) {
            continue;
          }
          for (final cell in cells[i]) {
            paint(cell, byte(c.r), byte(c.g), byte(c.b));
          }
        }
      }
      palette.needsUpdate = true;
      final cam = V3(
        cos(f.pitch) * sin(f.yaw),
        sin(f.pitch),
        cos(f.pitch) * cos(f.yaw),
      );
      _three.camera.position.setFrom(at(centre + cam * distance));
      _three.camera.up.setFrom(up);
      _three.camera.lookAt(at(centre));
    });
  }
}

const _armMuscles = {
  'pectoralisMajor',
  'deltoid',
  'latissimusDorsi',
  'bicepsBrachii',
  'brachialis',
  'tricepsBrachii',
};

/// Angle in radians to turn about the unit axis [u] that brings [from] onto [to], both taken
/// square to [u].
double twistAbout(V3 u, V3 from, V3 to) {
  final a = from - u * from.dot(u), b = to - u * to.dot(u);
  return atan2(u.dot(a.cross(b)), a.dot(b));
}

typedef _V = (double, double, double);

// Left-side data of human-muscle-rig.json: joint axes (dof), the palm anchor (anchors.palm_l:
// a point in hand_l's frame and the line a held handle takes), and the fingers' angles in its
// chin_up_hang pose, which grips a bar; each joint's turns in dof order, the first outermost.
const _V _forearmFlexion = (-0.971809, -0.193455, 0.134766);
const _V _radiusSupination = (-0.091518, 0.97488, -0.203062);
const _V _palmOffset = (0.023, -0.065, 0.041);
const _V _palmAlong = (-0.971254, 0.229864, 0.06188);
const List<(String, List<(_V, double)>)> _gripFingers = [
  (
    'thumb_01',
    [
      ((0, -1, 0), -13),
      ((-0.7239, -0.689905, 0), 15),
      ((-0.617816, 0.648169, -0.445175), 11),
    ],
  ),
  ('thumb_02', [((0.162972, -0.371935, -0.913841), 9)]),
  ('thumb_03', [((0.18401, -0.404023, -0.89605), 53)]),
  ('index_01', [((-0.93005, -0.247013, 0.272015), 65)]),
  ('index_02', [((-0.945941, -0.052997, 0.31998), 75)]),
  ('index_03', [((-0.990381, 0.067026, 0.121047), 20)]),
  ('middle_01', [((-0.978858, -0.042994, 0.199971), 75)]),
  ('middle_02', [((-0.98196, -0.006, 0.188992), 95)]),
  ('middle_03', [((-0.982161, -0.002, 0.188031), 15)]),
  ('ring_01', [((-0.991232, 0.053012, 0.121028), 80)]),
  ('ring_02', [((-0.986747, 0.061984, 0.149962), 80)]),
  ('ring_03', [((-0.98121, 0.09302, 0.169036), 20)]),
  ('little_01', [((-0.986962, 0.152994, 0.049998), 72)]),
  ('little_02', [((-0.979159, 0.203033, 0.005001), 65)]),
  ('little_03', [((-0.99042, 0.138058, 0.003001), 40)]),
];

/// Degrees the shoulder blade turns up for an arm pointing along [arm], a unit vector in the
/// trunk's frame (y up the trunk, z to the front): human-muscle-rig's drivers.shoulder_rhythm,
/// r(a) - 2 r(b) with r(x) = clamp((x - 30) * 0.36, 0, 55), a the angle from hanging and b how
/// far the arm points behind the plane of the shoulders.
double shoulderRhythmDegrees(V3 arm) {
  double r(double x) => ((x - 30) * 0.36).clamp(0.0, 55.0);
  final a = acos((-arm.y).clamp(-1.0, 1.0)) * 180 / pi;
  final b = asin((-arm.z).clamp(-1.0, 1.0)) * 180 / pi;
  return r(a) - 2 * r(b);
}
