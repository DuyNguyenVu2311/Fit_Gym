import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/ui/fit_art.dart';
import '../../core/ui/fit_art_scenes.dart';
import '../../core/ui/fit_effects.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import 'nutrition_models.dart';

class NutritionMealSection extends StatefulWidget {
  const NutritionMealSection({
    super.key,
    required this.profile,
    required this.week,
    required this.weekError,
    required this.createWeekError,
    required this.creatingWeek,
    required this.updatingMealId,
    required this.selectedDay,
    required this.warnings,
    required this.warningsError,
    required this.safetyFlags,
    required this.onSelectDay,
    required this.onCreateWeek,
    required this.onRetryWeek,
    required this.onRetryWarnings,
    required this.onEditProfile,
    required this.onUpdateMealStatus,
    this.onSwapMeal,
    this.onOpenShoppingList,
    this.kcalFrom,
    this.categoryByFood = const {},
  });

  final NutritionProfileModel profile;
  final NutritionWeekModel? week;
  final String? weekError;
  final String? createWeekError;
  final bool creatingWeek;
  final int? updatingMealId;
  final DateTime? selectedDay;
  final List<NutritionSafetyAlertModel> warnings;
  final String? warningsError;
  final List<String> safetyFlags;
  final ValueChanged<DateTime?> onSelectDay;
  final VoidCallback onCreateWeek;
  final VoidCallback onRetryWeek;
  final VoidCallback onRetryWarnings;
  final VoidCallback onEditProfile;
  final void Function(NutritionMealModel meal, String status)
  onUpdateMealStatus;
  final ValueChanged<NutritionMealModel>? onSwapMeal;
  final VoidCallback? onOpenShoppingList;

  /// Daily kcal shown last, so a new target counts from there.
  final num? kcalFrom;

  /// Category code of each food, for the picture beside an ingredient.
  final Map<int, String> categoryByFood;

  @override
  State<NutritionMealSection> createState() => _NutritionMealSectionState();
}

class _NutritionMealSectionState extends State<NutritionMealSection> {
  final Set<int> _expandedMealIds = <int>{};
  final Set<int> _expandedSummaryDays = <int>{};
  bool _showBudgetNotes = false;
  bool _showWarnings = false;

  void _toggleMealExpanded(int mealId) {
    setState(() {
      if (!_expandedMealIds.remove(mealId)) {
        _expandedMealIds.add(mealId);
      }
    });
  }

  void _toggleSummaryExpanded(int dayNum) {
    setState(() {
      if (!_expandedSummaryDays.remove(dayNum)) {
        _expandedSummaryDays.add(dayNum);
      }
    });
  }

  DateTime? _effectiveDay(List<DateTime> days) {
    if (days.isEmpty) return null;
    if (widget.selectedDay != null &&
        days.any((d) => DateUtils.isSameDay(d, widget.selectedDay))) {
      return widget.selectedDay;
    }
    final today = DateUtils.dateOnly(DateTime.now());
    for (final d in days) {
      if (DateUtils.isSameDay(d, today)) return d;
    }
    return days.first;
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;
    final recommendation = profile.recommendation;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (recommendation != null && recommendation.trim().isNotEmpty) ...[
          _compactAlertStrip(recommendation, critical: true),
          const SizedBox(height: 12),
        ],
        _compactGoalCard(profile),
        if (widget.warningsError != null || widget.warnings.isNotEmpty) ...[
          const SizedBox(height: 10),
          _compactWarningsBar(),
        ],
        const SizedBox(height: 16),
        _weeklyMenuSection(),
      ],
    );
  }

  Widget _compactGoalCard(NutritionProfileModel profile) {
    final targets = profile.targets;
    final meals = widget.week?.meals ?? const <NutritionMealModel>[];
    final today = DateUtils.dateOnly(DateTime.now());
    final activeDay = widget.selectedDay ?? today;
    final activeMeals = meals
        .where((m) => DateUtils.isSameDay(m.date, activeDay))
        .toList();
    final progressPool = activeMeals.isNotEmpty ? activeMeals : meals;
    final eatenCount = progressPool.where((m) => m.status == 'DaAn').length;
    final progress = progressPool.isEmpty
        ? 0.0
        : eatenCount / progressPool.length;
    final percent = (progress * 100).round();

    final daily = profile.dailyBudgetVnd;
    final weekNotes = widget.week?.notes ?? const <String>[];

    return FitCard(
      key: const Key('nutrition-hero-scoreboard'),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          profile.goal ?? 'Mục tiêu ngày',
                          style: FitText.section15,
                        ),
                        if (daily != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: FitColors.bg,
                              borderRadius: BorderRadius.circular(
                                FitRadius.pill,
                              ),
                              border: Border.all(color: FitColors.line),
                            ),
                            child: Text(
                              '${fitMoney(daily)}/ngày',
                              style: FitText.label12,
                            ),
                          ),
                      ],
                    ),
                    if (targets != null) ...[
                      const SizedBox(height: 6),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            FitCountUp(
                              targets.kcal,
                              from: widget.kcalFrom ?? 0,
                              format: fitNumber,
                              style: FitText.number(
                                28,
                                color: FitColors.accent,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text('kcal / ngày', style: FitText.caption13),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              FitProgressRing(
                progress: progress,
                size: 54,
                strokeWidth: 4.5,
                color: FitColors.accent,
                trackColor: FitColors.raised,
                semanticsLabel:
                    'Đã ăn $eatenCount trên ${progressPool.length} bữa, $percent phần trăm',
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FitRollText(
                        '$eatenCount/${progressPool.length}',
                        style: FitText.number(13, color: FitColors.accent),
                      ),
                      Text(
                        'bữa',
                        style: FitText.label12.copyWith(fontSize: 10),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (targets != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _macroTile(
                    label: 'Đạm',
                    value: fitKg(targets.proteinG),
                    unit: 'g',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _macroTile(
                    label: 'Tinh bột',
                    value: fitKg(targets.carbG),
                    unit: 'g',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _macroTile(
                    label: 'Chất béo',
                    value: fitKg(targets.fatG),
                    unit: 'g',
                  ),
                ),
              ],
            ),
          ],
          if (weekNotes.isNotEmpty) ...[
            const SizedBox(height: 10),
            Semantics(
              button: true,
              child: InkWell(
                borderRadius: BorderRadius.circular(FitRadius.chip),
                onTap: () =>
                    setState(() => _showBudgetNotes = !_showBudgetNotes),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: FitColors.warnSoft,
                    borderRadius: BorderRadius.circular(FitRadius.chip),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 14,
                        color: FitColors.warn,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '${weekNotes.length} ngày vượt ngân sách',
                          style: FitText.label12.copyWith(
                            color: FitColors.warn,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Icon(
                        _showBudgetNotes
                            ? LucideIcons300.chevronUp
                            : LucideIcons300.chevronDown,
                        size: 14,
                        color: FitColors.warn,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (_showBudgetNotes) ...[
              const SizedBox(height: 6),
              for (final note in weekNotes)
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text(note, style: FitText.label12),
                ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _macroTile({
    required String label,
    required String value,
    required String unit,
  }) => Semantics(
    label: '$label: $value $unit',
    excludeSemantics: true,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: FitColors.bg,
        borderRadius: BorderRadius.circular(FitRadius.control),
        border: Border.all(color: FitColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(label, style: FitText.label12),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(value, style: FitText.number(17, color: FitColors.t1)),
                const SizedBox(width: 2),
                Text(unit, style: FitText.label12),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _compactWarningsBar() {
    if (widget.warningsError != null) {
      return _inlineErrorCard(
        widget.warningsError!,
        onRetry: widget.onRetryWarnings,
      );
    }
    final hasRed = widget.warnings.any((w) => w.level.toLowerCase() == 'red');
    final bg = hasRed ? FitColors.negativeSoft : FitColors.warnSoft;
    final fg = hasRed ? FitColors.negative : FitColors.warn;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(FitRadius.control),
        border: Border.all(color: fg.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            button: true,
            child: InkWell(
              borderRadius: BorderRadius.circular(FitRadius.control),
              onTap: () => setState(() => _showWarnings = !_showWarnings),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Icon(
                      hasRed
                          ? Icons.warning_amber_rounded
                          : Icons.info_outline_rounded,
                      size: 16,
                      color: fg,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Cảnh báo an toàn (${widget.warnings.length})',
                        style: FitText.caption13.copyWith(
                          color: fg,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Icon(
                      _showWarnings
                          ? LucideIcons300.chevronUp
                          : LucideIcons300.chevronDown,
                      size: 16,
                      color: fg,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_showWarnings || widget.warnings.length == 1)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final alert in widget.warnings) ...[
                    Text(
                      alert.message,
                      style: FitText.caption13.copyWith(color: FitColors.t1),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Nguồn: ${alert.source}',
                      style: FitText.label12.copyWith(color: fg),
                    ),
                    const SizedBox(height: 6),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _weeklyMenuSection() {
    final week = widget.week;
    final meals = week?.meals ?? const <NutritionMealModel>[];
    final safetyFlags = widget.safetyFlags;

    if (widget.weekError != null) {
      return _inlineErrorCard(widget.weekError!, onRetry: widget.onRetryWeek);
    }

    if (meals.isEmpty) {
      return FitCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Chưa có thực đơn cho tuần này',
              style: FitText.body15.copyWith(fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 4),
            Text(
              safetyFlags.isEmpty
                  ? 'Tạo thực đơn 7 ngày theo mục tiêu và ngân sách đã lưu.'
                  : 'Hồ sơ đang đánh dấu ${safetyFlags.join(', ')}, app không tự tạo thực đơn.',
              style: FitText.body14,
            ),
            const SizedBox(height: 12),
            if (widget.createWeekError != null && safetyFlags.isEmpty) ...[
              _compactAlertStrip(widget.createWeekError!, critical: true),
              const SizedBox(height: 10),
            ],
            if (safetyFlags.isEmpty)
              FitButton(
                key: const Key('nutrition-create-week'),
                label: 'Tạo thực đơn tuần',
                busy: widget.creatingWeek,
                onPressed: widget.onCreateWeek,
              )
            else
              FitButton(
                key: const Key('nutrition-edit-profile-blocked'),
                label: 'Sửa hồ sơ',
                kind: FitButtonKind.dark,
                onPressed: widget.onEditProfile,
              ),
          ],
        ),
      );
    }

    final days = <DateTime>[];
    for (final meal in meals) {
      final d = DateUtils.dateOnly(meal.date);
      if (!days.any((x) => DateUtils.isSameDay(x, d))) {
        days.add(d);
      }
    }
    days.sort();

    final currentDay = _effectiveDay(days)!;
    final dayMeals = meals
        .where((m) => DateUtils.isSameDay(m.date, currentDay))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (final (idx, day) in days.indexed) ...[
              if (idx > 0) const SizedBox(width: 4),
              Expanded(
                child: _dayPill(
                  day: day,
                  selected: DateUtils.isSameDay(day, currentDay),
                  onTap: () => widget.onSelectDay(day),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 14),
        _dayCard(currentDay, dayMeals),
        const SizedBox(height: 12),
        if (widget.createWeekError != null && safetyFlags.isEmpty) ...[
          _compactAlertStrip(widget.createWeekError!, critical: true),
          const SizedBox(height: 10),
        ],
        FitButton(
          key: const Key('nutrition-create-week'),
          label: 'Tạo lại thực đơn tuần',
          kind: FitButtonKind.primary,
          busy: widget.creatingWeek,
          onPressed: widget.onCreateWeek,
        ),
      ],
    );
  }

  Widget _dayPill({
    required DateTime day,
    required bool selected,
    required VoidCallback onTap,
  }) => Semantics(
    button: true,
    selected: selected,
    label: '${fitWeekdayLong(day.weekday)} ngày ${day.day}',
    excludeSemantics: true,
    onTap: onTap,
    child: FitHapticPress(
      enabled: true,
      onTap: onTap,
      builder: (context, pressed) => Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected
              ? FitColors.accent
              : pressed
              ? FitColors.raised
              : FitColors.card,
          borderRadius: BorderRadius.circular(FitRadius.control),
          border: Border.all(
            color: selected ? FitColors.accent : FitColors.line,
          ),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                fitWeekdayShort(day.weekday),
                style: FitText.label12.copyWith(
                  color: selected ? FitColors.onAccent : FitColors.t3,
                ),
              ),
              Text(
                '${day.day}',
                style: FitText.caption13.copyWith(
                  color: selected ? FitColors.onAccent : FitColors.t1,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _dayCard(DateTime day, List<NutritionMealModel> dayMeals) {
    final totalKcal = dayMeals.fold<double>(0, (s, m) => s + m.kcal);
    final totalProtein = dayMeals.fold<double>(0, (s, m) => s + m.proteinG);
    final totalCost = dayMeals.fold<double>(0, (s, m) => s + m.costVnd);
    final summary = widget.week?.dailySummaries
        .where((s) => DateUtils.isSameDay(s.date, day))
        .firstOrNull;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${fitWeekdayLong(day.weekday)}, ${fitShortDate(day)}',
                      style: FitText.section15,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${fitNumber(totalKcal)} kcal · ${fitMoney(totalCost)}',
                      style: FitText.caption13.copyWith(
                        color: FitColors.accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.onOpenShoppingList != null &&
                  (widget.week?.dailySummaries.isNotEmpty ?? false)) ...[
                const SizedBox(width: 8),
                Semantics(
                  button: true,
                  label: 'Đi chợ tuần',
                  excludeSemantics: true,
                  onTap: widget.onOpenShoppingList,
                  child: InkWell(
                    key: const Key('nutrition-shopping-list'),
                    borderRadius: BorderRadius.circular(FitRadius.pill),
                    onTap: widget.onOpenShoppingList,
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 38),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: FitColors.accentSoft,
                        borderRadius: BorderRadius.circular(FitRadius.pill),
                        border: Border.all(
                          color: FitColors.accent.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            LucideIcons300.shoppingCart,
                            size: 14,
                            color: FitColors.accent,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'Đi chợ tuần',
                            style: FitText.label12.copyWith(
                              color: FitColors.accent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (summary != null &&
            summary.budgetOverrunReason != null &&
            summary.budgetOverrunVnd > 0) ...[
          const SizedBox(height: 8),
          _compactAlertStrip(summary.budgetOverrunReason!, critical: false),
        ],
        const SizedBox(height: 10),
        for (final (i, meal) in dayMeals.indexed) ...[
          // Same meal of the same day, another dish: the card turns over.
          FitFoldSwitcher(
            key: ValueKey('${fitShortDate(day)} ${meal.meal}'),
            delay: i * 0.06,
            child: KeyedSubtree(
              key: ValueKey('${meal.id} ${meal.dish}'),
              child: _cleanMealCard(meal),
            ),
          ),
          const SizedBox(height: 10),
        ],
        if (summary != null && summary.ingredients.isNotEmpty)
          _compactDaySummaryCard(summary, totalProtein),
      ],
    );
  }

  Widget _ingredientRow(NutritionIngredientModel ing) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      children: [
        SizedBox(
          width: 33,
          height: 30,
          child: FitArt(
            foodIcon(foodKind(widget.categoryByFood[ing.foodId], ing.foodName)),
            board: const Size(44, 40),
            bare: true,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${ing.foodName} (${fitKg((ing.grams * 10).round() / 10)}g)',
                      style: FitText.caption13.copyWith(
                        color: FitColors.t1,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Text(
                    fitMoney(ing.costVnd),
                    style: FitText.caption13.copyWith(color: FitColors.t1),
                  ),
                ],
              ),
              Text(
                'Đ ${fitKg((ing.proteinG * 10).round() / 10)}g · TB ${fitKg((ing.carbG * 10).round() / 10)}g · B ${fitKg((ing.fatG * 10).round() / 10)}g · Xơ ${fitKg((ing.fiberG * 10).round() / 10)}g · Kali ${fitNumber(ing.potassiumMg)} mg',
                style: FitText.label12,
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _cleanMealCard(NutritionMealModel meal) {
    final busy = widget.updatingMealId == meal.id;
    final isEaten = meal.status == 'DaAn';
    final isOther = meal.status == 'AnKhac';
    final expanded = _expandedMealIds.contains(meal.id);
    final disableAnim = MediaQuery.disableAnimationsOf(context);

    return FitCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Semantics(
                  button: meal.ingredients.isNotEmpty,
                  child: InkWell(
                    key: meal.ingredients.isNotEmpty
                        ? Key('meal-expand-${meal.id}')
                        : null,
                    borderRadius: BorderRadius.circular(FitRadius.chip),
                    onTap: meal.ingredients.isNotEmpty
                        ? () => _toggleMealExpanded(meal.id)
                        : null,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              _mealTypeLabel(meal.meal),
                              style: FitText.label12.copyWith(
                                color: FitColors.accent,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '· ${fitKg(meal.portion)} phần',
                              style: FitText.label12,
                            ),
                            if (isOther) ...[
                              const SizedBox(width: 6),
                              const FitStatusChip(
                                'Ăn khác',
                                tone: FitTone.warn,
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          meal.dish.trim().isEmpty
                              ? 'Chưa có tên món'
                              : meal.dish,
                          style: FitText.body15.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${fitNumber(meal.kcal)} kcal · ${fitKg((meal.proteinG * 10).round() / 10)}g đạm · ${fitMoney(meal.costVnd)}',
                          style: FitText.caption13,
                        ),
                        if (meal.ingredients.isNotEmpty ||
                            (widget.onSwapMeal != null && !isEaten)) ...[
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 12,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (meal.ingredients.isNotEmpty)
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      expanded
                                          ? 'Ẩn nguyên liệu'
                                          : '${meal.ingredients.length} nguyên liệu',
                                      style: FitText.label12.copyWith(
                                        color: FitColors.accent,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Icon(
                                      expanded
                                          ? LucideIcons300.chevronUp
                                          : LucideIcons300.chevronDown,
                                      size: 14,
                                      color: FitColors.accent,
                                    ),
                                  ],
                                ),
                              if (widget.onSwapMeal != null && !isEaten)
                                Semantics(
                                  button: true,
                                  child: InkWell(
                                    key: Key('meal-swap-${meal.id}'),
                                    borderRadius: BorderRadius.circular(
                                      FitRadius.pill,
                                    ),
                                    onTap: busy
                                        ? null
                                        : () => widget.onSwapMeal!(meal),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 9,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: FitColors.bg,
                                        borderRadius: BorderRadius.circular(
                                          FitRadius.pill,
                                        ),
                                        border: Border.all(
                                          color: FitColors.line,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            LucideIcons300.refreshCw,
                                            size: 12,
                                            color: FitColors.accent,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            'Đổi món',
                                            style: FitText.label12.copyWith(
                                              color: FitColors.accent,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Semantics(
                button: true,
                selected: isEaten,
                label: 'Đã ăn ${_mealTypeLabel(meal.meal)}',
                excludeSemantics: true,
                onTap: busy
                    ? null
                    : () => widget.onUpdateMealStatus(meal, 'DaAn'),
                child: FitHapticPress(
                  key: Key('meal-eaten-${meal.id}'),
                  enabled: !busy,
                  onTap: () => widget.onUpdateMealStatus(meal, 'DaAn'),
                  builder: (context, pressed) => Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: isEaten
                          ? FitColors.positive
                          : pressed
                          ? FitColors.raised
                          : FitColors.bg,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isEaten ? FitColors.positive : FitColors.line,
                      ),
                    ),
                    child: isEaten
                        ? const Center(
                            child: FitDrawnCheck(
                              size: 24,
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : const Icon(
                            Icons.check_rounded,
                            size: 20,
                            color: FitColors.t3,
                          ),
                  ),
                ),
              ),
            ],
          ),
          if (meal.ingredients.isNotEmpty)
            AnimatedSize(
              duration: disableAnim ? Duration.zero : FitMotion.press,
              curve: FitMotion.curve,
              alignment: Alignment.topCenter,
              child: expanded
                  ? Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: FitColors.bg,
                          borderRadius: BorderRadius.circular(
                            FitRadius.control,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final (i, ing) in meal.ingredients.indexed)
                              // Every row starts small at the dish above.
                              FitRun(
                                to: 1,
                                delay: i * 0.04,
                                seconds: 0.42,
                                builder: (context, p, row) => Opacity(
                                  opacity: p,
                                  child: Transform.translate(
                                    offset: Offset(0, -44.0 * i * (1 - p)),
                                    child: Transform.scale(
                                      scale: 0.5 + 0.5 * p,
                                      alignment: Alignment.topLeft,
                                      child: row,
                                    ),
                                  ),
                                ),
                                child: _ingredientRow(ing),
                              ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                key: Key('meal-other-${meal.id}'),
                                onPressed: busy
                                    ? null
                                    : () => widget.onUpdateMealStatus(
                                        meal,
                                        'AnKhac',
                                      ),
                                child: Text(
                                  isOther ? 'Đã chọn Ăn khác' : 'Đổi: Ăn khác',
                                  style: FitText.label12.copyWith(
                                    color: FitColors.warn,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
        ],
      ),
    );
  }

  Widget _compactDaySummaryCard(
    NutritionDaySummaryModel summary,
    double totalProtein,
  ) {
    final expanded = _expandedSummaryDays.contains(summary.date.day);
    String fmt1(double v) => fitKg((v * 10).round() / 10);

    return FitCard(
      key: Key('day-summary-${summary.date.day}'),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            button: true,
            child: InkWell(
              borderRadius: BorderRadius.circular(FitRadius.chip),
              onTap: () => _toggleSummaryExpanded(summary.date.day),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tổng kết thực đơn ngày',
                          style: FitText.section15,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${summary.ingredients.length} nguyên liệu · Đạm ${fmt1(totalProtein)}g',
                          style: FitText.label12,
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        fitMoney(summary.totalCostVnd),
                        style: FitText.number(
                          18,
                          color: summary.budgetOverrunVnd > 0
                              ? FitColors.warn
                              : FitColors.accent,
                        ),
                      ),
                      Text('Thành tiền 1 ngày', style: FitText.label12),
                    ],
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    expanded
                        ? LucideIcons300.chevronUp
                        : LucideIcons300.chevronDown,
                    size: 16,
                    color: FitColors.t2,
                  ),
                ],
              ),
            ),
          ),
          if (expanded) ...[
            const Divider(height: 18),
            Text(
              '${fitNumber(summary.totalKcal)} kcal · Đ ${fmt1(summary.totalProteinG)}g · TB ${fmt1(summary.totalCarbG)}g · B ${fmt1(summary.totalFatG)}g · Xơ ${fmt1(summary.totalFiberG)}g · Kali ${fitNumber(summary.totalPotassiumMg)} mg',
              style: FitText.label12,
            ),
            const SizedBox(height: 8),
            for (final item in summary.ingredients)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${item.foodName} (${fmt1(item.grams)}g)',
                        style: FitText.caption13.copyWith(color: FitColors.t1),
                      ),
                    ),
                    Text(
                      fitMoney(item.costVnd),
                      style: FitText.caption13.copyWith(
                        color: FitColors.t1,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  String _mealTypeLabel(String raw) => switch (raw) {
    'Sang' => 'Sáng',
    'Trua' => 'Trưa',
    'Toi' => 'Tối',
    'Phu' => 'Phụ',
    _ => raw,
  };

  Widget _compactAlertStrip(String message, {required bool critical}) {
    final bg = critical ? FitColors.negativeSoft : FitColors.warnSoft;
    final fg = critical ? FitColors.negative : FitColors.warn;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(FitRadius.control),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            critical ? Icons.warning_amber_rounded : Icons.info_outline_rounded,
            size: 16,
            color: fg,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: FitText.caption13.copyWith(color: FitColors.t1),
            ),
          ),
        ],
      ),
    );
  }

  Widget _inlineErrorCard(String message, {required VoidCallback onRetry}) =>
      FitCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message,
              style: FitText.body14.copyWith(color: FitColors.negative),
            ),
            const SizedBox(height: 10),
            FitButton(
              label: 'Thử lại',
              kind: FitButtonKind.ghost,
              onPressed: onRetry,
            ),
          ],
        ),
      );
}
