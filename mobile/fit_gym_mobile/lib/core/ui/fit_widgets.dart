import 'dart:math';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import 'fit_effects.dart';
import 'fit_tokens.dart';

enum FitButtonKind { primary, dark, ghost, light, danger }

class FitButton extends StatelessWidget {
  const FitButton({
    super.key,
    required this.label,
    this.onPressed,
    this.kind = FitButtonKind.primary,
    this.icon,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final FitButtonKind kind;
  final IconData? icon;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !busy;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reduceMotion ? Duration.zero : FitMotion.press;
    final (bg, pressedBg, fg) = switch (kind) {
      FitButtonKind.primary => (
        FitColors.volt,
        FitColors.voltPressed,
        FitColors.onVolt,
      ),
      FitButtonKind.dark => (
        FitColors.darkBg,
        FitColors.darkCard,
        FitColors.onDark,
      ),
      // For dark surfaces, where the dark primary would vanish.
      FitButtonKind.light => (Colors.white, FitColors.raised, FitColors.t1),
      FitButtonKind.ghost => (
        Colors.transparent,
        FitColors.raised,
        FitColors.t2,
      ),
      // Ghost with a red label, for destructive actions.
      FitButtonKind.danger => (
        Colors.transparent,
        FitColors.negativeSoft,
        FitColors.negative,
      ),
    };
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      onTap: enabled ? onPressed : null,
      child: FitPressEffect(
        enabled: enabled,
        onTap: onPressed,
        builder: (context, pressed) => AnimatedOpacity(
          opacity: enabled || busy ? 1 : 0.4,
          duration: duration,
          child: AnimatedContainer(
            duration: duration,
            curve: FitMotion.curve,
            height: kind == FitButtonKind.ghost || kind == FitButtonKind.danger
                ? 44
                : 52,
            width: double.infinity,
            decoration: BoxDecoration(
              color: pressed ? pressedBg : bg,
              borderRadius: BorderRadius.circular(FitRadius.pill),
            ),
            alignment: Alignment.center,
            child: busy
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: fg),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (icon != null) ...[
                        Icon(icon, size: 18, color: fg),
                        const SizedBox(width: 8),
                      ],
                      Flexible(
                        child: Text(
                          label,
                          overflow: TextOverflow.ellipsis,
                          style: FitText.section15.copyWith(
                            fontSize: 16,
                            color: fg,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class FitCard extends StatelessWidget {
  const FitCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color,
  });

  final Widget child;
  final EdgeInsets padding;
  final Color? color;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: color ?? FitColors.card,
      borderRadius: BorderRadius.circular(FitRadius.card),
      border: color == null ? Border.all(color: FitColors.line) : null,
    ),
    child: child,
  );
}

enum PlateSize { small, large }

/// The app's signature: one plate per set or session. Solid = done,
/// pale = not yet, red = flagged (1-based positions).
class PlateRow extends StatelessWidget {
  const PlateRow({
    super.key,
    required this.total,
    this.done = 0,
    this.flagged = const {},
    this.size = PlateSize.small,
    this.doneColor,
    this.pendingColor,
  });

  final int total;
  final int done;
  final Set<int> flagged;
  final PlateSize size;
  final Color? doneColor;
  final Color? pendingColor;

  @override
  Widget build(BuildContext context) {
    final (w, h, r) = size == PlateSize.small
        ? (8.0, 16.0, 3.0)
        : (14.0, 30.0, 5.0);
    return Semantics(
      label: '$done trên $total',
      excludeSemantics: true,
      child: Wrap(
        spacing: 4,
        runSpacing: 4,
        children: [
          for (var i = 1; i <= total; i++)
            Container(
              key: ValueKey('plate-$i'),
              width: w,
              height: h,
              decoration: BoxDecoration(
                color: flagged.contains(i)
                    ? FitColors.plateRed
                    : i <= done
                    ? (doneColor ?? FitColors.t1)
                    : (pendingColor ?? FitColors.plateOff),
                borderRadius: BorderRadius.circular(r),
              ),
            ),
        ],
      ),
    );
  }
}

class FitSectionTitle extends StatelessWidget {
  const FitSectionTitle(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        Expanded(child: Text(title, style: FitText.section15)),
        ?trailing,
      ],
    ),
  );
}

class FitEmptyState extends StatelessWidget {
  const FitEmptyState({
    super.key,
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: FitColors.raised,
              borderRadius: BorderRadius.circular(FitRadius.card),
            ),
            child: Icon(icon, size: 24, color: FitColors.t2),
          ),
          const SizedBox(height: 16),
          Text(message, textAlign: TextAlign.center, style: FitText.body14),
          if (onAction != null) ...[
            const SizedBox(height: 20),
            SizedBox(
              width: 240,
              child: FitButton(
                label: actionLabel ?? 'Thử lại',
                kind: FitButtonKind.dark,
                onPressed: onAction,
              ),
            ),
          ],
        ],
      ),
    ),
  );
}

class FitValueRow extends StatelessWidget {
  const FitValueRow({
    super.key,
    required this.label,
    required this.value,
    this.valueColor,
    this.onTap,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: onTap != null,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(FitRadius.control),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            Expanded(child: Text(label, style: FitText.body14)),
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.right,
                style: FitText.body15.copyWith(
                  fontWeight: FontWeight.w500,
                  color: valueColor ?? FitColors.t1,
                ),
              ),
            ),
            if (onTap != null) ...[
              const SizedBox(width: 8),
              const Icon(
                LucideIcons300.chevronRight,
                size: 18,
                color: FitColors.t3,
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

/// Title row for sub-screens: back chevron (44×44) and the screen name.
class FitBackHeader extends StatelessWidget {
  const FitBackHeader(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(8, 8, 20, 8),
    child: Row(
      children: [
        // Tab gốc (Dinh dưỡng) không có màn trước: mũi tên sẽ là nút chết.
        if (Navigator.canPop(context))
          const BackButton(color: FitColors.t1)
        else
          const SizedBox(width: 12),
        Expanded(
          child: Text(title, style: FitText.section15.copyWith(fontSize: 17)),
        ),
        ?trailing,
      ],
    ),
  );
}

String _two(int v) => v.toString().padLeft(2, '0');
String fitDate(DateTime d) => '${_two(d.day)}/${_two(d.month)}/${d.year}';
String fitShortDate(DateTime d) => '${_two(d.day)}/${_two(d.month)}';
String fitWeekdayShort(int weekday) => weekday == 7 ? 'CN' : 'T${weekday + 1}';
String fitWeekdayLong(int weekday) => const [
  'Thứ Hai',
  'Thứ Ba',
  'Thứ Tư',
  'Thứ Năm',
  'Thứ Sáu',
  'Thứ Bảy',
  'Chủ nhật',
][weekday - 1];

String fitDateTime(DateTime d) =>
    '${fitDate(d)} · ${_two(d.hour)}:${_two(d.minute)}';

/// Vietnamese money with dot thousands separators, e.g. 1.350.000 ₫.
/// Whole number with dot thousands separators, e.g. 1.350.000.
String fitNumber(num value) => value
    .toStringAsFixed(0)
    .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');

/// Vietnamese kg text: 40 → "40", 42.5 → "42,5", 70.5 − 68.4 → "2,1" (two decimals at most, so float noise never shows).
String fitKg(double v) => v
    .toStringAsFixed(2)
    .replaceFirst(RegExp(r'\.?0+$'), '')
    .replaceAll('.', ',');

String fitMoney(num value) => '${fitNumber(value)} ₫';

/// Back chevron with a 44×44 target for screens that draw their own header.
class FitBackButton extends StatelessWidget {
  const FitBackButton({super.key});

  @override
  Widget build(BuildContext context) => const Align(
    alignment: Alignment.centerLeft,
    child: SizedBox(
      width: 44,
      height: 44,
      child: BackButton(color: FitColors.t1),
    ),
  );
}

/// Line of values, oldest to newest (needs at least two points).
class FitTrendLine extends StatelessWidget {
  const FitTrendLine(this.values, {super.key, this.height = 110});
  final List<double> values;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: CustomPaint(painter: _TrendPainter(values), size: Size.infinite),
  );
}

class _TrendPainter extends CustomPainter {
  _TrendPainter(this.values);
  final List<double> values;

  @override
  void paint(Canvas canvas, Size size) {
    final lo = values.reduce((a, b) => a < b ? a : b);
    final hi = values.reduce((a, b) => a > b ? a : b);
    final range = hi - lo == 0 ? 1 : hi - lo;
    Offset at(int i) => Offset(
      size.width * i / (values.length - 1),
      size.height - 8 - (size.height - 16) * (values[i] - lo) / range,
    );
    final path = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < values.length; i++) {
      path.lineTo(at(i).dx, at(i).dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = FitColors.accent
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke,
    );
    for (var i = 0; i < values.length; i++) {
      canvas.drawCircle(at(i), 3.5, Paint()..color = FitColors.accent);
    }
  }

  @override
  bool shouldRepaint(covariant _TrendPainter old) => old.values != values;
}

// ---- v3 layout pieces (docs/design/v3-mockups.html) ----

enum FitTone { ok, warn, off }

/// Pill with a dot: "Đang hiệu lực", "Chờ thanh toán", "Hết hạn".
class FitStatusChip extends StatelessWidget {
  const FitStatusChip(this.label, {super.key, this.tone = FitTone.ok});

  final String label;
  final FitTone tone;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = switch (tone) {
      FitTone.ok => (FitColors.positive, FitColors.positiveSoft),
      FitTone.warn => (FitColors.warn, FitColors.warnSoft),
      FitTone.off => (FitColors.t3, FitColors.raised),
    };
    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: FitText.label12.copyWith(
              color: fg,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

/// Big condensed number over a small label, in a card.
class FitStatTile extends StatelessWidget {
  const FitStatTile({
    super.key,
    required this.value,
    required this.label,
    this.valueColor,
  });

  final String value;
  final String label;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) => FitCard(
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(value, style: FitText.number(30, color: valueColor)),
        ),
        const SizedBox(height: 4),
        Text(label, style: FitText.label12),
      ],
    ),
  );
}

/// Square icon button with a caption, used in the home utilities row.
class FitUtilityTile extends StatelessWidget {
  const FitUtilityTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    onTap: onTap,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(FitRadius.card),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: FitColors.card,
                borderRadius: BorderRadius.circular(FitRadius.card),
                border: Border.all(color: FitColors.line),
              ),
              child: Icon(icon, size: 22, color: FitColors.accent),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: FitText.label12.copyWith(color: FitColors.t2),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Grid cells of [month], Monday first; null cells pad the first week.
List<DateTime?> fitMonthCells(DateTime month) {
  final first = DateTime(month.year, month.month);
  final days = DateTime(month.year, month.month + 1, 0).day;
  return [
    for (var i = 1; i < first.weekday; i++) null,
    for (var d = 1; d <= days; d++) DateTime(month.year, month.month, d),
  ];
}

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

/// Days a package can still be used, counting its end day as the web does.
int fitDaysLeft(DateTime endDate, DateTime today) =>
    max(0, _day(endDate).difference(_day(today)).inDays + 1);

/// "Hôm nay", "Hôm qua" or dd/MM/yyyy.
String fitDayLabel(DateTime date, DateTime today) {
  final gap = _day(today).difference(_day(date)).inDays;
  return switch (gap) {
    0 => 'Hôm nay',
    1 => 'Hôm qua',
    _ => fitDate(date),
  };
}

/// Groups consecutive items of the same day; input order is kept.
List<({String label, List<T> items})> fitGroupByDay<T>(
  Iterable<T> items,
  DateTime Function(T) dateOf,
  DateTime today,
) {
  final groups = <({String label, List<T> items})>[];
  DateTime? current;
  for (final item in items) {
    final day = _day(dateOf(item));
    if (day != current) {
      groups.add((label: fitDayLabel(day, today), items: <T>[]));
      current = day;
    }
    groups.last.items.add(item);
  }
  return groups;
}

enum FitDayMark { trained, visited, started }

/// Month grid: trained days filled with the accent, visit-only days soft,
/// today outlined, the selected day dark.
class FitMonthCalendar extends StatelessWidget {
  const FitMonthCalendar({
    super.key,
    required this.month,
    required this.today,
    this.marks = const {},
    this.selected,
    this.onSelect,
  });

  final DateTime month;
  final DateTime today;

  /// Keys are dates at midnight.
  final Map<DateTime, FitDayMark> marks;
  final DateTime? selected;
  final ValueChanged<DateTime>? onSelect;

  @override
  Widget build(BuildContext context) {
    final cells = fitMonthCells(month);
    final chosen = selected == null ? -1 : cells.indexOf(_day(selected!));
    final grid = GridView.count(
      crossAxisCount: 7,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: _gap,
      crossAxisSpacing: _gap,
      childAspectRatio: _aspect,
      children: [
        for (var w = 1; w <= 7; w++)
          Center(child: Text(fitWeekdayShort(w), style: FitText.label12)),
        for (final d in cells) d == null ? const SizedBox.shrink() : _cell(d),
      ],
    );
    if (chosen < 0) return grid;
    // One frame for the whole month, so it slides to the day that was tapped.
    // It sits just outside the cell, where it also shows on a filled day.
    return Stack(
      clipBehavior: Clip.none,
      children: [
        grid,
        Positioned.fill(
          child: IgnorePointer(
            child: LayoutBuilder(
              builder: (context, box) {
                final width = (box.maxWidth - 6 * _gap) / 7;
                final height = width / _aspect;
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    AnimatedPositioned(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : FitMotion.enter,
                      curve: FitMotion.curve,
                      left: chosen % 7 * (width + _gap) - 3,
                      top: (chosen ~/ 7 + 1) * (height + _gap) - 3,
                      width: width + 6,
                      height: height + 6,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          border: Border.all(color: FitColors.accent, width: 2),
                          borderRadius: BorderRadius.circular(
                            FitRadius.control + 3,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  static const _gap = 6.0, _aspect = 1.1;

  Widget _cell(DateTime d) {
    final mark = marks[d];
    final isSelected = selected != null && _day(selected!) == d;
    final isToday = _day(today) == d;
    final (bg, fg) = switch (mark) {
      FitDayMark.trained => (FitColors.accent, FitColors.onAccent),
      FitDayMark.visited => (FitColors.accentSoft, FitColors.accent),
      FitDayMark.started => (Colors.transparent, FitColors.accent),
      null => (
        isSelected ? FitColors.bg : Colors.transparent,
        isToday || isSelected ? FitColors.t1 : FitColors.t2,
      ),
    };
    // The mark is spoken too, so the calendar does not rely on colour alone.
    final spoken = switch (mark) {
      FitDayMark.trained => ', đã tập',
      FitDayMark.visited => ', có vào phòng',
      FitDayMark.started => ', đang dở',
      null => '',
    };
    return Semantics(
      button: onSelect != null,
      selected: isSelected,
      label: '${fitDate(d)}$spoken',
      excludeSemantics: true,
      onTap: onSelect == null ? null : () => onSelect!(d),
      child: GestureDetector(
        onTap: onSelect == null ? null : () => onSelect!(d),
        child: Container(
          key: ValueKey('day-${d.year}-${d.month}-${d.day}'),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(FitRadius.control),
            border: isSelected
                ? null
                : isToday
                ? Border.all(color: FitColors.t1, width: 2)
                : mark == FitDayMark.started
                ? Border.all(color: FitColors.accent, width: 1.5)
                : null,
          ),
          child: Text('${d.day}', style: FitText.number(16, color: fg)),
        ),
      ),
    );
  }
}
