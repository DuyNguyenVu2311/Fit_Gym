import 'package:flutter/material.dart';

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

/// Same palette as the phase images (docs/QUY_TAC_ANH_PHA_CO.md).
const musclePrimary = Color(0xFFD32F2F);
const muscleSecondary = Color(0xFFF57C00);
const muscleOther = Color(0xFF9A9A9A);

Map<MuscleGroup, Color> highlight(Set<MuscleGroup> groups, Color color) => {
  for (final g in groups) g: color,
};

/// The side that shows more of [groups]; front on a tie.
BodySide preferredSide(Set<MuscleGroup> groups) {
  final front = groups.where(_frontGroups.contains).length;
  final back = groups.where(_backGroups.contains).length;
  return back > front ? BodySide.back : BodySide.front;
}

/// Anatomical body (self-drawn, no third-party artwork): each muscle group is
/// drawn as its muscle shapes with soft shading, a thin outline and, at large
/// sizes, faint fibre lines. Drawn in a 130×250 design space, scaled to [height].
class BodyFigure extends StatelessWidget {
  const BodyFigure({
    super.key,
    required this.fills,
    this.side = BodySide.front,
    this.height = 184,
    this.base = const Color(0xFFE2E2E2),
    this.empty = muscleOther,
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
        child: CustomPaint(
          painter: _BodyPainter(fills, side, base, empty, height),
        ),
      ),
    );
  }
}

/// Parses the absolute M/L/C/Z subset of SVG path data used below;
/// [mirror] flips it across the body's centre line (x → 130 − x).
@visibleForTesting
Path svgPath(String d, {bool mirror = false}) {
  final path = Path();
  final nums = <double>[];
  var cmd = 'M';
  for (final m in RegExp(r'[MLCZ]|-?\d+(?:\.\d+)?').allMatches(d)) {
    final t = m[0]!;
    if (t == 'Z') {
      path.close();
      continue;
    }
    if (RegExp('[MLC]').hasMatch(t)) {
      cmd = t;
      continue;
    }
    final v = double.parse(t);
    nums.add(nums.length.isEven && mirror ? 130 - v : v);
    if (cmd == 'C' && nums.length == 6) {
      path.cubicTo(nums[0], nums[1], nums[2], nums[3], nums[4], nums[5]);
      nums.clear();
    } else if (cmd != 'C' && nums.length == 2) {
      cmd == 'M'
          ? path.moveTo(nums[0], nums[1])
          : path.lineTo(nums[0], nums[1]);
      nums.clear();
    }
  }
  return path;
}

/// [d] and its mirror image, for paired muscles.
List<Path> _both(String d) => [svgPath(d), svgPath(d, mirror: true)];

final _skin = <Path>[
  ..._both(
    'M36,44 C29,46 26,54 25,64 C24,74 25,82 27,88 L35,88 C36,80 38,70 38,60 Z',
  ),
  ..._both('M26,87 C23,98 21,108 20,120 L27,121 C29,110 33,100 35,88 Z'),
  ..._both(
    'M44,124 C40,140 40,158 43,178 C44,184 47,190 52,190 C58,190 62,184 63,176 C64,160 65,140 64,128 Z',
  ),
  ..._both('M45,188 C42,200 43,216 46,232 L56,232 C58,216 60,200 60,188 Z'),
  ..._both('M45,231 L57,231 L58,240 L41,240 Z'),
  svgPath('M58,29 L72,29 L75,41 L55,41 Z'),
  svgPath(
    'M46,40 C40,42 36,46 35,54 L37,84 C38,96 42,106 44,116 L86,116 C88,106 92,96 93,84 L95,54 C94,46 90,42 84,40 Z',
  ),
  svgPath(
    'M44,110 L86,110 C89,120 89,128 86,136 L44,136 C41,128 41,120 44,110 Z',
  ),
];

final _shoulders = _both(
  'M38,41 C31,42 26,48 26,58 C30,55 34,54 38,56 C40,50 43,45 47,42 Z',
);

final _muscles = <BodySide, Map<MuscleGroup, List<Path>>>{
  BodySide.front: {
    MuscleGroup.shoulders: _shoulders,
    MuscleGroup.chest: _both(
      'M48,45 C43,47 39,52 39,60 C43,66 51,68 63.5,66 L63.5,47 C58,45 53,44 48,45 Z',
    ),
    MuscleGroup.biceps: _both(
      'M30,59 C27,65 27,75 29,83 C32,83 35,79 36,72 C37,66 35,61 30,59 Z',
    ),
    MuscleGroup.abs: [
      ..._both('M57,70 L63.5,70 L63.5,80 L57,80 Z'),
      ..._both('M57,82 L63.5,82 L63.5,92 L57,92 Z'),
      ..._both('M57.5,94 L63.5,94 L63.5,104 L58,104 Z'),
      ..._both('M45,72 C43,84 44,96 47,106 L54,104 C53,94 53,82 55,72 Z'),
    ],
    MuscleGroup.quads: [
      ..._both(
        'M45,132 C42,148 43,165 47,180 C50,184 55,184 58,180 C61,166 62,148 60,133 C55,129 50,129 45,132 Z',
      ),
      ..._both('M54,168 C59,170 61,179 57,185 C52,183 51,174 54,168 Z'),
    ],
    MuscleGroup.calves: [
      ..._both('M46,195 C44,205 45,214 48,222 C50,214 51,204 50,195 Z'),
      ..._both('M55,195 C58,203 58,212 55,220 C53,212 53,203 55,195 Z'),
    ],
  },
  BodySide.back: {
    MuscleGroup.back: [
      svgPath('M58,31 L72,31 L86,42 C78,48 72,56 65,65 C58,56 52,48 44,42 Z'),
      ..._both(
        'M43,52 C39,62 39,76 44,90 C51,94 57,92 62,88 L62,66 C56,59 50,55 43,52 Z',
      ),
      svgPath(
        'M57,92 C56,100 57,107 60,112 L70,112 C73,107 74,100 73,92 C69,96 61,96 57,92 Z',
      ),
    ],
    MuscleGroup.shoulders: _shoulders,
    MuscleGroup.triceps: _both(
      'M27,57 C25,65 26,75 29,83 C32,81 35,75 35,68 C35,62 32,58 27,57 Z',
    ),
    MuscleGroup.glutes: _both(
      'M44,114 C40,123 41,133 47,138 C54,141 61,138 64,133 L64,117 C58,113 50,112 44,114 Z',
    ),
    MuscleGroup.hamstrings: _both(
      'M45,143 C43,157 44,170 48,182 C52,185 56,185 59,181 C61,168 62,155 60,143 C55,140 50,140 45,143 Z',
    ),
    MuscleGroup.calves: [
      ..._both('M45,192 C42,201 43,211 48,219 C51,212 52,202 52,192 Z'),
      ..._both('M54,192 C57,199 59,208 55,219 C53,210 53,200 54,192 Z'),
    ],
  },
};

final _fibres = <MuscleGroup, List<Path>>{
  MuscleGroup.chest: _both(
    'M44,52 C50,56 56,58 62,58 M42,58 C49,62 56,63 62,63',
  ),
  MuscleGroup.quads: _both(
    'M50,140 C51,155 52,168 53,178 M55,136 C56,150 57,164 56,176',
  ),
  MuscleGroup.back: _both('M46,64 C51,72 56,80 60,86'),
  MuscleGroup.hamstrings: _both('M52,146 C52,160 53,172 53,182'),
  MuscleGroup.glutes: _both('M48,122 C53,128 58,132 63,133'),
};

class _BodyPainter extends CustomPainter {
  _BodyPainter(this.fills, this.side, this.base, this.empty, this.height);

  final Map<MuscleGroup, Color> fills;
  final BodySide side;
  final Color base;
  final Color empty;
  final double height;

  static const _full = Rect.fromLTWH(0, 0, 130, 250);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 130, size.height / 250);
    final dark = base.computeLuminance() < 0.2;
    // Fibres and glow only where they read; thumbnails stay clean.
    final detailed = height >= 120;

    final skin = Paint()
      ..shader = LinearGradient(
        colors: [Color.lerp(base, Colors.white, dark ? 0.06 : 0.4)!, base],
      ).createShader(_full);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(65, 17), width: 22, height: 26),
      skin,
    );
    for (final p in _skin) {
      canvas.drawPath(p, skin);
    }

    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..color = dark ? const Color(0xFF2A2824) : const Color(0xFF8C8C8C);
    for (final MapEntry(key: group, value: paths) in _muscles[side]!.entries) {
      final color = fills[group];
      final hi = color == null ? empty : Color.lerp(color, Colors.white, 0.25)!;
      final lo =
          color ??
          Color.lerp(
            empty,
            Colors.black,
            0.12,
          )!;
      for (final p in paths) {
        if (color != null && detailed) {
          canvas.drawPath(
            p,
            Paint()
              ..color = color.withValues(alpha: 0.45)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.2),
          );
        }
        canvas.drawPath(
          p,
          Paint()
            ..shader = RadialGradient(
              center: const Alignment(-0.3, -0.4),
              radius: 0.9,
              colors: [hi, lo],
            ).createShader(p.getBounds()),
        );
        canvas.drawPath(p, outline);
      }
      if (detailed) {
        final fibre = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.6
          ..strokeCap = StrokeCap.round
          ..color = color != null
              ? Colors.white.withValues(alpha: 0.35)
              : (dark ? Colors.white : Colors.black).withValues(
                  alpha: dark ? 0.08 : 0.10,
                );
        for (final f in _fibres[group] ?? const <Path>[]) {
          canvas.drawPath(f, fibre);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_BodyPainter old) =>
      old.side != side ||
      old.base != base ||
      old.empty != empty ||
      old.height != height ||
      !_sameFills(old.fills);

  bool _sameFills(Map<MuscleGroup, Color> other) =>
      other.length == fills.length &&
      fills.entries.every((e) => other[e.key] == e.value);
}
