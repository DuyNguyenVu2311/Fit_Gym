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
  for (final still in [false, true]) {
    testWidgets('FitHinge folds away and reports it (still: $still)', (
      tester,
    ) async {
      var closed = 0;
      Widget row(bool open) => MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: still),
          child: Column(
            children: [
              FitHinge(
                open: open,
                onClosed: () => closed++,
                child: const SizedBox(height: 60, child: Text('Hiệp 4')),
              ),
            ],
          ),
        ),
      );
      await tester.pumpWidget(row(true));
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(FitHinge)).height, 60);
      expect(closed, 0);
      await tester.pumpWidget(row(false));
      await tester.pumpAndSettle();
      expect(closed, 1);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('FitSeen waits until its child is scrolled into view', (
    tester,
  ) async {
    for (final still in [false, true]) {
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(still),
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: still),
            child: SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 900),
                  FitSeen(
                    builder: (context, seen) => SizedBox(
                      height: 90,
                      child: Text(seen ? 'chạy' : 'chờ'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(still ? 'chạy' : 'chờ'), findsOneWidget);
      if (still) continue;
      await tester.drag(find.byType(Scrollable), const Offset(0, -390));
      await tester.pumpAndSettle();
      expect(find.text('chạy'), findsOneWidget);
    }
  });

  testWidgets('FitCountUp passes only values as precise as the number', (
    tester,
  ) async {
    Widget count(num value) =>
        MaterialApp(home: FitCountUp(value, from: 60, format: (v) => '$v'));
    String shown() => tester.widget<Text>(find.byType(Text)).data!;
    await tester.pumpWidget(count(68.25));
    await tester.pump(const Duration(milliseconds: 130));
    expect(shown(), matches(RegExp(r'^6\d\.\d$')));
    await tester.pumpAndSettle();
    expect(shown(), '68.25');
  });

  testWidgets('FitFoldSwitcher ends on the new leaf only', (tester) async {
    Widget leaf(int month) => MaterialApp(
      home: FitFoldSwitcher(child: Text('Tháng $month', key: ValueKey(month))),
    );
    await tester.pumpWidget(leaf(12));
    await tester.pumpWidget(leaf(11));
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.text('Tháng 12'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Tháng 12'), findsNothing);
    expect(find.text('Tháng 11'), findsOneWidget);
  });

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
      _wrap(
        const FitEntrance(child: Text('Nội dung')),
        disableAnimations: true,
      ),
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
