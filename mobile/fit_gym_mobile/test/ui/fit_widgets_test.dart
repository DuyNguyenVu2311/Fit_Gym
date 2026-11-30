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

  testWidgets('FitButton busy ignores taps', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _wrap(FitButton(label: 'Lưu', busy: true, onPressed: () => taps++)),
    );
    await tester.tap(find.byType(FitButton));
    await tester.pump();
    expect(taps, 0);
  });
}
