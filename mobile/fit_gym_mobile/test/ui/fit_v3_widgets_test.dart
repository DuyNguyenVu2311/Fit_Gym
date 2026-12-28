import 'package:fit_gym_mobile/core/ui/fit_tokens.dart';
import 'package:fit_gym_mobile/core/ui/fit_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

Widget _wrap(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  test('month cells start on Monday with blanks before day 1', () {
    final cells = fitMonthCells(DateTime(2026, 12)); // 01/12/2026 is a Tuesday
    expect(cells.length, 32);
    expect(cells.first, isNull);
    expect(cells[1], DateTime(2026, 12, 1));
    expect(cells.last, DateTime(2026, 12, 31));
    expect(
      fitMonthCells(DateTime(2026, 6)).first,
      DateTime(2026, 6, 1),
    ); // a Monday
  });

  test('day labels say today, yesterday or the date', () {
    final today = DateTime(2026, 12, 3, 15);
    expect(fitDayLabel(DateTime(2026, 12, 3, 8), today), 'Hôm nay');
    expect(fitDayLabel(DateTime(2026, 12, 2, 23), today), 'Hôm qua');
    expect(fitDayLabel(DateTime(2026, 11, 28), today), '28/11/2026');
  });

  test('days left count the end day, as the web does', () {
    final today = DateTime(2026, 12, 9, 15);
    expect(fitDaysLeft(DateTime(2026, 12, 9), today), 1);
    expect(fitDaysLeft(DateTime(2026, 12, 14, 23), today), 6);
    expect(fitDaysLeft(DateTime(2027, 1, 29), today), 52);
    expect(fitDaysLeft(DateTime(2026, 12, 8), today), 0);
  });

  test('items group by day in their given order', () {
    final today = DateTime(2026, 12, 3);
    final items = [
      DateTime(2026, 12, 3, 9),
      DateTime(2026, 12, 3, 7),
      DateTime(2026, 12, 1),
      DateTime(2026, 11, 28),
      DateTime(2026, 11, 28, 1),
    ];
    final groups = fitGroupByDay(items, (x) => x, today);
    expect(groups.map((g) => g.label), ['Hôm nay', '01/12/2026', '28/11/2026']);
    expect(groups.map((g) => g.items.length), [2, 1, 2]);
  });

  testWidgets('month calendar marks days and reports the tapped day', (
    tester,
  ) async {
    DateTime? picked;
    await tester.pumpWidget(
      _wrap(
        SizedBox(
          width: 360,
          child: FitMonthCalendar(
            month: DateTime(2026, 12),
            today: DateTime(2026, 12, 3),
            marks: {
              DateTime(2026, 12, 1): FitDayMark.trained,
              DateTime(2026, 12, 2): FitDayMark.visited,
            },
            onSelect: (d) => picked = d,
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('31'), findsOneWidget);
    final trained = tester.widget<Container>(
      find.byKey(const ValueKey('day-2026-12-1')),
    );
    expect((trained.decoration! as BoxDecoration).color, FitColors.accent);
    await tester.tap(find.text('2'));
    expect(picked, DateTime(2026, 12, 2));
  });

  testWidgets('the calendar frame slides onto the tapped day', (tester) async {
    Widget calendar(DateTime selected) => _wrap(
      SizedBox(
        width: 360,
        child: FitMonthCalendar(
          month: DateTime(2026, 12),
          today: DateTime(2026, 12, 3),
          selected: selected,
          onSelect: (_) {},
        ),
      ),
    );
    Rect frame() => tester.getRect(find.byType(AnimatedPositioned));
    Rect day(int d) => tester.getRect(find.byKey(ValueKey('day-2026-12-$d')));
    await tester.pumpWidget(calendar(DateTime(2026, 12, 3)));
    expect(frame().center, day(3).center);
    await tester.pumpWidget(calendar(DateTime(2026, 12, 28)));
    await tester.pump(const Duration(milliseconds: 60));
    expect(frame().center.dy, greaterThan(day(3).center.dy));
    await tester.pumpAndSettle();
    expect((frame().center - day(28).center).distance, lessThan(0.5));
    expect(frame().isEmpty, isFalse);
    // A day outside the month draws no frame.
    await tester.pumpWidget(calendar(DateTime(2027, 1, 2)));
    expect(find.byType(AnimatedPositioned), findsNothing);
  });

  testWidgets('status chip, stat tile and utility tile show their text', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _wrap(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const FitStatusChip('Đang hiệu lực', tone: FitTone.ok),
            const SizedBox(
              width: 160,
              child: FitStatTile(value: '47', label: 'Ngày còn lại'),
            ),
            FitUtilityTile(
              icon: LucideIcons300.qrCode,
              label: 'QR vào cửa',
              onTap: () => taps++,
            ),
          ],
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Đang hiệu lực'), findsOneWidget);
    expect(find.text('47'), findsOneWidget);
    await tester.tap(find.text('QR vào cửa'));
    expect(taps, 1);
  });
}
