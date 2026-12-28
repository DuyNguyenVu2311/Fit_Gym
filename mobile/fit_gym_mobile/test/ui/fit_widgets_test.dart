import 'package:fit_gym_mobile/core/ui/body_figure.dart';
import 'package:fit_gym_mobile/core/ui/fit_tokens.dart';
import 'package:fit_gym_mobile/core/ui/fit_widgets.dart';
import 'package:fit_gym_mobile/core/ui/muscle_groups.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  test('fitKg drops float noise and trailing zeros', () {
    expect(fitKg(40), '40');
    expect(fitKg(42.5), '42,5');
    expect(fitKg(41.25), '41,25');
    expect(fitKg(70.5 - 68.4), '2,1');
    expect(fitKg(0), '0');
  });

  testWidgets('PlateRow draws total plates and marks done and flagged', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(const PlateRow(total: 4, done: 3, flagged: {2})),
    );
    final plates = tester
        .widgetList<Container>(
          find.descendant(
            of: find.byType(PlateRow),
            matching: find.byType(Container),
          ),
        )
        .toList();
    expect(plates, hasLength(4));
    Color colorOf(Container c) => (c.decoration! as BoxDecoration).color!;
    expect(colorOf(plates[0]), FitColors.t1);
    expect(colorOf(plates[1]), FitColors.plateRed);
    expect(colorOf(plates[2]), FitColors.t1);
    expect(colorOf(plates[3]), FitColors.plateOff);
  });

  testWidgets('BodyFigure paints front and back without errors', (
    tester,
  ) async {
    final fills = highlight({MuscleGroup.quads}, FitColors.plateRed);
    await tester.pumpWidget(
      _wrap(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            BodyFigure(fills: fills),
            BodyFigure(fills: fills, side: BodySide.back),
          ],
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(BodyFigure), findsNWidgets(2));
  });

  test('svgPath reads M/L/C/Z and mirrors across the centre line', () {
    const d = 'M10,20 L30,20 C30,30 20,40 10,40 Z';
    expect(svgPath(d).getBounds(), const Rect.fromLTRB(10, 20, 30, 40));
    expect(
      svgPath(d, mirror: true).getBounds(),
      const Rect.fromLTRB(100, 20, 120, 40),
    );
  });

  test('BodyFigure uses the phase-image palette on light cards', () {
    // Same colours as the phase images (docs/QUY_TAC_ANH_PHA_CO.md).
    expect(musclePrimary, const Color(0xFFD32F2F));
    expect(muscleSecondary, const Color(0xFFF57C00));
    expect(muscleOther, const Color(0xFF9A9A9A));
    const figure = BodyFigure(fills: {});
    expect(figure.empty, muscleOther);
    // Skin is neutral grey, no beige cast.
    final b = figure.base;
    expect(b.r == b.g && b.g == b.b, isTrue);
  });

  testWidgets('BodyFigure paints thumbnails and the dark card', (tester) async {
    final fills = highlight({MuscleGroup.back}, FitColors.plateRed);
    await tester.pumpWidget(
      _wrap(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            BodyFigure(fills: fills, side: BodySide.back, height: 50),
            BodyFigure(
              fills: fills,
              height: 160,
              base: const Color(0xFF3A3833),
              empty: const Color(0xFF4A4741),
            ),
          ],
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('FitButton busy ignores taps', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _wrap(FitButton(label: 'Lưu', busy: true, onPressed: () => taps++)),
    );
    await tester.tap(find.byType(FitButton));
    await tester.pump();
    expect(taps, 0);
  });

  test('FitColors defines approved Cobalt Athletic palette tokens', () {
    expect(FitColors.bg, const Color(0xFFF6F8FB));
    expect(FitColors.t1, const Color(0xFF0F172A));
    expect(FitColors.darkBg, const Color(0xFF0B1120));
    expect(FitColors.volt, const Color(0xFF38BDF8));
    expect(FitColors.onVolt, const Color(0xFF0B1120));
    expect(FitColors.accent, const Color(0xFF1D4ED8));
  });

  testWidgets('FitButton primary uses volt background and dark text', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(FitButton(label: 'Đăng nhập', onPressed: () {})),
    );
    final container = tester.widget<AnimatedContainer>(
      find.descendant(
        of: find.byType(FitButton),
        matching: find.byType(AnimatedContainer),
      ),
    );
    expect((container.decoration! as BoxDecoration).color, FitColors.volt);
    final label = tester.widget<Text>(find.text('Đăng nhập'));
    expect(label.style?.color, FitColors.onVolt);
  });
}
