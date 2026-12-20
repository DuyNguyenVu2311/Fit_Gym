import 'package:fit_gym_mobile/core/ui/fit_effects.dart';
import 'package:fit_gym_mobile/core/ui/fit_theme.dart';
import 'package:fit_gym_mobile/core/ui/fit_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child, {bool disableAnimations = false}) => MaterialApp(
  theme: buildFitTheme(),
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: disableAnimations),
    child: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  testWidgets('FitPressEffect fires onTap and respects disableAnimations', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _wrap(
        FitPressEffect(
          enabled: true,
          onTap: () => taps++,
          builder: (_, pressed) => Text(pressed ? 'pressed' : 'idle'),
        ),
        disableAnimations: true,
      ),
    );

    final gesture = await tester.startGesture(
      tester.getCenter(find.text('idle')),
    );
    await tester.pump();
    final scale = tester.widget<AnimatedScale>(find.byType(AnimatedScale));
    expect(scale.duration, Duration.zero);
    expect(scale.scale, 1);

    await gesture.up();
    await tester.pumpAndSettle();
    expect(taps, 1);
  });

  testWidgets('FitButton remains tappable with disableAnimations', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _wrap(
        FitButton(label: 'Bắt đầu', onPressed: () => taps++),
        disableAnimations: true,
      ),
    );

    await tester.tap(find.byType(FitButton));
    await tester.pumpAndSettle();
    expect(taps, 1);
  });

  testWidgets('FitCompletionBurst completes cleanly and calls onCompleted', (
    tester,
  ) async {
    var completed = 0;
    await tester.pumpWidget(
      _wrap(
        FitCompletionBurst(
          label: 'Hoàn thành buổi tập',
          onCompleted: () => completed++,
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('Hoàn thành buổi tập'), findsOneWidget);
    expect(completed, 1);
  });

  testWidgets('FitCompletionBurst finishes immediately when animations off', (
    tester,
  ) async {
    var completed = 0;
    await tester.pumpWidget(
      _wrap(
        FitCompletionBurst(
          label: 'Đã check-in',
          onCompleted: () => completed++,
        ),
        disableAnimations: true,
      ),
    );

    await tester.pump();
    expect(find.text('Đã check-in'), findsOneWidget);
    expect(completed, 1);
  });

  testWidgets('FitEntrance settles and skips transform when animations off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(const FitEntrance(child: Text('Nội dung')), disableAnimations: true),
    );
    await tester.pump();
    expect(find.text('Nội dung'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(FitEntrance),
        matching: find.byType(Transform),
      ),
      findsNothing,
    );
  });

  testWidgets('FitPageTransitionsBuilder settles with animations on and off', (
    tester,
  ) async {
    for (final reduce in [false, true]) {
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(reduce),
          theme: buildFitTheme(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
            child: child!,
          ),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const Scaffold(body: Text('Màn tiếp theo')),
                  ),
                ),
                child: const Text('Mở màn'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Mở màn'));
      await tester.pumpAndSettle();
      expect(find.text('Màn tiếp theo'), findsOneWidget);
    }
  });
}
