import 'dart:io';

import 'package:fit_gym_mobile/core/ui/body_figure.dart';
import 'package:fit_gym_mobile/core/ui/body_map_image.dart';
import 'package:fit_gym_mobile/core/ui/muscle_groups.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

List<Image> _images(WidgetTester tester) =>
    tester.widgetList<Image>(find.byType(Image)).toList();

List<String> _assetNames(WidgetTester tester) => [
  for (final img in _images(tester))
    if (img.image case AssetImage(:final assetName)) assetName,
];

void main() {
  testWidgets(
    'front side draws only overlays that belong to front and are in fills',
    (tester) async {
      const red = Color(0xFFD32F2F);
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: BodyMapImage(
              side: BodySide.front,
              fills: {MuscleGroup.chest: red, MuscleGroup.triceps: red},
            ),
          ),
        ),
      );

      expect(_assetNames(tester), [
        'assets/body_map/front_base.png',
        'assets/body_map/front_chest.png',
      ]);

      final overlay = _images(tester)[1];
      expect(overlay.color, red);
      expect(overlay.colorBlendMode, BlendMode.modulate);
      expect(overlay.excludeFromSemantics, isTrue);

      final semantics = tester.widget<Semantics>(
        find.descendant(
          of: find.byType(BodyMapImage),
          matching: find.byType(Semantics),
        ),
      );
      expect(semantics.properties.label, contains('Ngực'));
      expect(semantics.properties.label, isNot(contains('Tay sau')));
    },
  );

  testWidgets('empty fills draws only the base image', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: BodyMapImage(side: BodySide.back, fills: {}),
        ),
      ),
    );

    expect(_assetNames(tester), ['assets/body_map/back_base.png']);
  });

  test('every base and side muscle-group asset exists on disk', () {
    expect(bodyMapGroups[BodySide.front]?.length, 6);
    expect(bodyMapGroups[BodySide.back]?.length, 6);

    for (final entry in bodyMapGroups.entries) {
      final side = entry.key.name;
      expect(
        File('assets/body_map/${side}_base.png').existsSync(),
        isTrue,
        reason: 'missing assets/body_map/${side}_base.png',
      );
      for (final group in entry.value) {
        final path = 'assets/body_map/${side}_${group.name}.png';
        expect(File(path).existsSync(), isTrue, reason: 'missing $path');
      }
    }
  });
}
