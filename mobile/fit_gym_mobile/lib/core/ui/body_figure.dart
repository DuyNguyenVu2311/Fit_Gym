import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'fit_tokens.dart';
import 'muscle_groups.dart';

enum BodySide { front, back }

const _frontGroups = {
  MuscleGroup.chest,
  MuscleGroup.shoulders,
  MuscleGroup.biceps,
  MuscleGroup.abs,
  MuscleGroup.quads,
  MuscleGroup.calves,
};
const _backGroups = {
  MuscleGroup.back,
  MuscleGroup.shoulders,
  MuscleGroup.triceps,
  MuscleGroup.glutes,
  MuscleGroup.hamstrings,
  MuscleGroup.calves,
};

Map<MuscleGroup, Color> highlight(Set<MuscleGroup> groups, Color color) => {
  for (final g in groups) g: color,
};

/// The side that shows more of [groups]; front on a tie.
BodySide preferredSide(Set<MuscleGroup> groups) {
  final front = groups.where(_frontGroups.contains).length;
  final back = groups.where(_backGroups.contains).length;
  return back > front ? BodySide.back : BodySide.front;
}

/// Schematic body (self-drawn, no third-party artwork) with one region per
/// muscle group. Drawn in a 130×250 design space and scaled to [height].
class BodyFigure extends StatelessWidget {
  const BodyFigure({
    super.key,
    required this.fills,
    this.side = BodySide.front,
    this.height = 184,
    this.base = const Color(0xFFD9D4C9),
    this.empty = FitColors.plateOff,
  });

  final Map<MuscleGroup, Color> fills;
  final BodySide side;
  final double height;
  final Color base;
  final Color empty;

  @override
  Widget build(BuildContext context) {
    final groups = fills.keys.map((g) => g.label).join(', ');
    return Semantics(
      label: groups.isEmpty
          ? 'Hình cơ thể'
          : 'Hình cơ thể, nhóm cơ được tô: $groups',
      child: SizedBox(
        width: height * 130 / 250,
        height: height,
        child: CustomPaint(painter: _BodyPainter(fills, side, base, empty)),
      ),
    );
  }
}

class _Region {
  const _Region(this.group, this.cx, this.cy, this.rx, this.ry, [this.rot = 0]);
  final MuscleGroup group;
  final double cx, cy, rx, ry, rot;
}

List<_Region> _mirror(_Region r) => [
  r,
  _Region(r.group, 130 - r.cx, r.cy, r.rx, r.ry, -r.rot),
];

final _front = <_Region>[
  ..._mirror(const _Region(MuscleGroup.shoulders, 44, 46, 9, 8)),
  ..._mirror(const _Region(MuscleGroup.chest, 55, 62, 12, 10)),
  ..._mirror(const _Region(MuscleGroup.biceps, 28, 60, 5, 11, 12)),
  for (final y in const [78.0, 92.0, 106.0]) ...[
    _Region(MuscleGroup.abs, 59, y, 5, 6),
    _Region(MuscleGroup.abs, 71, y, 5, 6),
  ],
  ..._mirror(const _Region(MuscleGroup.quads, 52, 150, 10, 28)),
  ..._mirror(const _Region(MuscleGroup.calves, 52, 208, 6, 16)),
];

final _back = <_Region>[
  ..._mirror(const _Region(MuscleGroup.shoulders, 44, 46, 9, 8)),
  const _Region(MuscleGroup.back, 65, 48, 18, 9),
  ..._mirror(const _Region(MuscleGroup.back, 49, 74, 10, 20, -8)),
  const _Region(MuscleGroup.back, 65, 104, 9, 10),
  ..._mirror(const _Region(MuscleGroup.triceps, 28, 60, 5, 11, 12)),
  ..._mirror(const _Region(MuscleGroup.glutes, 54, 126, 12, 11)),
  ..._mirror(const _Region(MuscleGroup.hamstrings, 52, 162, 9, 20)),
  ..._mirror(const _Region(MuscleGroup.calves, 52, 206, 7, 15)),
];

class _BodyPainter extends CustomPainter {
  _BodyPainter(this.fills, this.side, this.base, this.empty);

  final Map<MuscleGroup, Color> fills;
  final BodySide side;
  final Color base;
  final Color empty;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 130, size.height / 250);
    final skin = Paint()..color = base;
    canvas.drawCircle(const Offset(65, 18), 13, skin);
    _rrect(canvas, 58, 30, 14, 10, 4, skin);
    _rrect(canvas, 38, 38, 54, 84, 20, skin);
    for (final (x, rot) in [(30.0, 12.0), (100.0, -12.0)]) {
      _rotated(
        canvas,
        x,
        40,
        rot,
        () => _rrect(canvas, x - 4.5, 40, 9, 34, 5, skin),
      );
    }
    for (final (x, rot) in [(22.0, 8.0), (108.0, -8.0)]) {
      _rotated(
        canvas,
        x,
        74,
        rot,
        () => _rrect(canvas, x - 4, 74, 8, 36, 4, skin),
      );
    }
    for (final x in [52.0, 78.0]) {
      _rrect(canvas, x - 11, 116, 22, 68, 10, skin);
      _rrect(canvas, x - 8, 184, 16, 56, 7, skin);
    }
    for (final r in side == BodySide.front ? _front : _back) {
      final paint = Paint()..color = fills[r.group] ?? empty;
      _rotated(canvas, r.cx, r.cy, r.rot, () {
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(r.cx, r.cy),
            width: r.rx * 2,
            height: r.ry * 2,
          ),
          paint,
        );
      });
    }
  }

  void _rrect(
    Canvas c,
    double x,
    double y,
    double w,
    double h,
    double r,
    Paint p,
  ) => c.drawRRect(RRect.fromLTRBR(x, y, x + w, y + h, Radius.circular(r)), p);

  void _rotated(Canvas c, double cx, double cy, double deg, VoidCallback draw) {
    if (deg == 0) return draw();
    c.save();
    c.translate(cx, cy);
    c.rotate(deg * math.pi / 180);
    c.translate(-cx, -cy);
    draw();
    c.restore();
  }

  @override
  bool shouldRepaint(_BodyPainter old) =>
      old.side != side ||
      old.base != base ||
      old.empty != empty ||
      !_sameFills(old.fills);

  bool _sameFills(Map<MuscleGroup, Color> other) =>
      other.length == fills.length &&
      fills.entries.every((e) => other[e.key] == e.value);
}
