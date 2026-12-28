import 'package:flutter/material.dart';

import 'body_figure.dart';
import 'fit_tokens.dart';
import 'muscle_groups.dart';

/// Muscle groups that have an overlay PNG for each body side in `assets/body_map/`.
const bodyMapGroups = <BodySide, Set<MuscleGroup>>{
  BodySide.front: {
    MuscleGroup.chest,
    MuscleGroup.shoulders,
    MuscleGroup.biceps,
    MuscleGroup.abs,
    MuscleGroup.quads,
    MuscleGroup.calves,
  },
  BodySide.back: {
    MuscleGroup.back,
    MuscleGroup.shoulders,
    MuscleGroup.triceps,
    MuscleGroup.glutes,
    MuscleGroup.hamstrings,
    MuscleGroup.calves,
  },
};

/// Anatomical body map rendered from base + per-muscle alpha overlays (`assets/body_map/`).
/// Overlays are tinted with [BlendMode.modulate] so muscle shading stays intact.
class BodyMapImage extends StatelessWidget {
  const BodyMapImage({
    super.key,
    required this.fills,
    required this.side,
    this.height = 180,
    this.light,
  });

  final Map<MuscleGroup, Color> fills;
  final BodySide side;
  final double height;

  /// How strongly each group is lit, 0 to 1; without it every group is fully lit.
  final Animation<double> Function(MuscleGroup group)? light;

  // Matches the 2:3 renders in `assets/body_map/{front|back}_base.png`.
  static const _aspectRatio = 2 / 3;

  @override
  Widget build(BuildContext context) {
    final width = height * _aspectRatio;
    final sideGroups = bodyMapGroups[side]!;
    final active = <(MuscleGroup, Color)>[
      for (final group in sideGroups)
        if (fills[group] case final color?) (group, color),
    ];
    final sideLabel = side == BodySide.front ? 'mặt trước' : 'mặt sau';
    final groupsText = active.map((entry) => entry.$1.label).join(', ');
    final semanticLabel = groupsText.isEmpty
        ? 'Sơ đồ cơ $sideLabel'
        : 'Sơ đồ cơ $sideLabel, nhóm cơ được tô: $groupsText';

    return Semantics(
      label: semanticLabel,
      image: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(FitRadius.control),
        child: SizedBox(
          width: width,
          height: height,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                'assets/body_map/${side.name}_base.png',
                width: width,
                height: height,
                fit: BoxFit.contain,
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) =>
                    SizedBox(width: width, height: height),
              ),
              for (final (group, fill) in active)
                Image.asset(
                  'assets/body_map/${side.name}_${group.name}.png',
                  width: width,
                  height: height,
                  fit: BoxFit.contain,
                  color: fill,
                  colorBlendMode: BlendMode.modulate,
                  opacity: light?.call(group),
                  excludeFromSemantics: true,
                  errorBuilder: (_, _, _) =>
                      SizedBox(width: width, height: height),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
