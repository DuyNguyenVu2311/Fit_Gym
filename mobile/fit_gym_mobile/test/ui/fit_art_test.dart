import 'package:fit_gym_mobile/core/ui/fit_art.dart';
import 'package:fit_gym_mobile/core/ui/fit_effects.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child, {bool still = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(size: const Size(360, 800), disableAnimations: still),
    child: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  test('svgPath reads absolute, relative, smooth and arc commands', () {
    expect(
      svgPath('M10 20h30v-10H5z').getBounds(),
      const Rect.fromLTRB(5, 10, 40, 20),
    );
    // Glued negatives, implicit lines and a half circle.
    expect(
      svgPath('m10 10 10 0-5-5M0 50a10 10 0 0 1 20 0').getBounds(),
      const Rect.fromLTRB(0, 5, 20, 50),
    );
    final bell = svgPath('M127 104V74a40 40 0 0 1 80 0v30l14 14H113z');
    expect(bell.getBounds().top, closeTo(34, 0.1));
    // S mirrors the previous control point, as in SVG.
    expect(
      svgPath('M0 0c0 10 10 10 10 0s10 -10 10 0').getBounds().right,
      closeTo(20, 0.01),
    );
    expect(() => svgPath('M0 0 B1 1'), throwsFormatException);
  });

  test('artStep holds before and after its window; artKeys passes the keys', () {
    expect(artStep(0.1, 0.2, 0.5), 0);
    expect(artStep(0.45, 0.2, 0.5, Curves.linear), closeTo(0.5, 1e-9));
    expect(artStep(9, 0.2, 0.5), 1);
    const keys = [(0.0, 10.0), (0.5, 20.0), (1.0, 0.0)];
    expect(artKeys(0, keys), 10);
    expect(artKeys(0.25, keys), 15);
    expect(artKeys(0.5, keys), 20);
    expect(artKeys(1, keys), 0);
  });

  testWidgets('FitArt plays once to the end and then follows its value', (
    tester,
  ) async {
    final seen = <(double, double)>[];
    void scene(Canvas c, double t, double v) => seen.add((t, v));
    await tester.pumpWidget(_wrap(FitArt(scene, seconds: 2, from: 4, value: 7)));
    expect(seen.last, (0, 4));
    await tester.pumpAndSettle();
    expect(seen.last, (2, 7));
    await tester.pumpWidget(_wrap(FitArt(scene, seconds: 2, from: 4, value: 9)));
    await tester.pump(const Duration(milliseconds: 250));
    expect(seen.last.$2, inExclusiveRange(7, 9));
    await tester.pumpAndSettle();
    expect(seen.last, (2, 9));
  });

  testWidgets('FitArt shows the last frame at once with reduced motion', (
    tester,
  ) async {
    final seen = <(double, double)>[];
    void scene(Canvas c, double t, double v) => seen.add((t, v));
    await tester.pumpWidget(
      _wrap(FitArt(scene, seconds: 2, from: 4, value: 7), still: true),
    );
    expect(seen.toSet(), {(2.0, 7.0)});
    await tester.pumpWidget(
      _wrap(FitArt(scene, seconds: 2, from: 4, value: 9), still: true),
    );
    expect(seen.last, (2, 9));
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('FitHero plays on the first visit only', (tester) async {
    FitHero.resetPlayed();
    final seen = <double>[];
    void scene(Canvas c, double t, double _) => seen.add(t);
    final hero = FitHero(title: 'Thử', subtitle: 'Phụ đề', scene: scene);
    await tester.pumpWidget(_wrap(hero));
    expect(seen.last, 0);
    await tester.pumpAndSettle();
    expect(seen.last, 2);
    await tester.pumpWidget(_wrap(const SizedBox()));
    seen.clear();
    await tester.pumpWidget(_wrap(hero));
    expect(seen.toSet(), {2.0});
    expect(tester.hasRunningAnimations, isFalse);
    expect(find.text('Thử'), findsOneWidget);
  });

  testWidgets('FitHero grows with large text instead of overflowing', (
    tester,
  ) async {
    FitHero.resetPlayed();
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 800),
            textScaler: TextScaler.linear(2),
          ),
          child: Scaffold(
            body: ListView(
              children: [
                FitHero(
                  title: 'Dinh dưỡng',
                  subtitle: 'Kế hoạch Tăng cơ, Upper/Lower 4 buổi mỗi tuần',
                  scene: (_, _, _) {},
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(FitHero)).height, greaterThan(176));
  });

  testWidgets('FitCountUp reads out the final value and lands on it', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(const FitCountUp(42)));
    expect(find.text('0'), findsOneWidget);
    expect(find.bySemanticsLabel('42'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('42'), findsOneWidget);
    await tester.pumpWidget(_wrap(const FitCountUp(7), still: true));
    await tester.pump();
    expect(find.text('7'), findsOneWidget);
  });

  testWidgets('FitRollText ends with only the new text', (tester) async {
    await tester.pumpWidget(_wrap(const FitRollText('3')));
    await tester.pumpWidget(_wrap(const FitRollText('4')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('3'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('3'), findsNothing);
    expect(find.text('4'), findsOneWidget);
  });
}
