import 'package:fit_gym_mobile/core/ui/fit_art.dart';
import 'package:fit_gym_mobile/core/ui/fit_art_scenes.dart';
import 'package:fit_gym_mobile/core/ui/fit_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The band draws a picture behind its title: both lines must stay readable on
/// the narrowest phone, with the longest plan name.
void main() {
  testWidgets('a control on the band stays a button of its own', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [
              FitHero(
                title: 'Dinh dưỡng',
                subtitle: 'Thực đơn',
                scene: foodHero,
                trailing: Semantics(
                  button: true,
                  label: 'Sửa hồ sơ',
                  onTap: () {},
                  child: const SizedBox(width: 48, height: 48),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.bySemanticsLabel('Sửa hồ sơ')),
      isSemantics(isButton: true, hasTapAction: true, isHeader: false),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Dinh dưỡng')),
      isSemantics(isHeader: true),
    );
    semantics.dispose();
  });

  for (final (name, title, subtitle, scene) in [
    (
      'Tập luyện',
      'Tập luyện',
      'Kế hoạch Tăng cơ · Push/Pull/Legs + Upper/Lower 5 buổi',
      trainHero,
    ),
    ('Tiến bộ', 'Tiến bộ', 'Buổi tập, cân nặng, kỷ lục', pulseHero),
    ('Dinh dưỡng', 'Dinh dưỡng', 'Thực đơn theo mục tiêu Tăng cân', foodHero),
    ('Thư viện', 'Thư viện', 'Cách tập, nhóm cơ', (_, _, _) {}),
  ]) {
    testWidgets('$name: text on the band has enough contrast', (tester) async {
      final semantics = tester.ensureSemantics();
      tester.view.physicalSize = const Size(360, 400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildFitTheme(),
          home: Scaffold(
            body: ListView(
              children: [
                FitHero(title: title, subtitle: subtitle, scene: scene),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantics.dispose();
    });
  }
}
