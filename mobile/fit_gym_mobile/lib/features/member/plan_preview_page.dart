import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/network/api_client.dart';
import '../../core/ui/exercise_infographic.dart';
import '../../core/ui/fit_art.dart';
import '../../core/ui/fit_art_scenes.dart';
import '../../core/ui/fit_effects.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import 'plan_models.dart';

/// Member asks the server for a rule-based plan, previews it, then applies it.
/// Pops `true` once applied so the caller reloads the schedule.
class PlanPreviewPage extends StatefulWidget {
  const PlanPreviewPage({super.key, required this.apiClient});
  final ApiClient apiClient;
  @override
  State<PlanPreviewPage> createState() => _PlanPreviewPageState();
}

class _PlanPreviewPageState extends State<PlanPreviewPage> {
  MemberPlan? plan;
  String? error;
  bool loading = true;
  bool applying = false;

  /// The profile lists no equipment at all (bodyweight only).
  bool bodyweightOnly = false;

  @override
  void initState() {
    super.initState();
    suggest();
    _loadEquipment();
  }

  // Best effort: without the profile the note is simply not shown.
  Future<void> _loadEquipment() async {
    try {
      final profile = await widget.apiClient.loadOnboarding();
      final equipment = profile.answers['equipment'];
      if (mounted && equipment is List && equipment.isEmpty) {
        setState(() => bodyweightOnly = true);
      }
    } catch (_) {}
  }

  Future<void> suggest() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final result = await widget.apiClient.suggestPlan();
      if (mounted) setState(() => plan = result);
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Không đề xuất được kế hoạch, hãy thử lại');
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void _haptic() {
    if (!MediaQuery.disableAnimationsOf(context)) {
      HapticFeedback.lightImpact();
    }
  }

  Future<void> apply() async {
    _haptic();
    setState(() => applying = true);
    try {
      await widget.apiClient.applyPlan(plan!.id);
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Không áp dụng được kế hoạch, hãy thử lại'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => applying = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          const FitBackHeader('Đề xuất kế hoạch'),
          Expanded(
            child: FitStateSwitcher(
              child: loading
                  ? const Center(
                      key: ValueKey('plan-preview-loading'),
                      child: CircularProgressIndicator(),
                    )
                  : error != null
                  ? FitEmptyState(
                      key: const ValueKey('plan-preview-error'),
                      icon: LucideIcons300.calendarX,
                      message: error!,
                      actionLabel: 'Thử lại',
                      onAction: suggest,
                    )
                  : _preview(plan!),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _preview(MemberPlan plan) {
    final weekdays = plan.exercises.map((x) => x.weekday).toSet().toList()
      ..sort();
    final first = plan.exercises.firstOrNull;
    final perDay = weekdays.isEmpty
        ? 0
        : (plan.exercises.length / weekdays.length).round();
    final stackLayout =
        MediaQuery.textScalerOf(context).scale(1) > 1.25 ||
        MediaQuery.sizeOf(context).width < 360;
    final statTiles = [
      _stat('${weekdays.length}', 'buổi/tuần', accent: true),
      _stat('$perDay', 'bài/buổi'),
      _stat(
        first == null ? '–' : '${first.sets}×${first.perSet}',
        'hiệp × lần',
      ),
    ];
    return ListView(
      key: ValueKey('plan-preview-${plan.id}'),
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        FitStaggerEntrance(
          index: 0,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(plan.title, style: FitText.title28),
              const SizedBox(height: 4),
              Text(
                '${fitShortDate(plan.start)} – ${fitShortDate(plan.end)}',
                style: FitText.caption13,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        FitArt(
          weekScene,
          key: ValueKey('plan-deal-${plan.id}'),
          seconds: 0.8 + 0.16 * weekdays.length,
          child: (context, t) => _dealtDays(plan, weekdays, t),
        ),
        const SizedBox(height: 16),
        FitStaggerEntrance(
          index: 1,
          child: stackLayout
              ? Column(
                  children: [
                    for (final (i, tile) in statTiles.indexed) ...[
                      if (i > 0) const SizedBox(height: 8),
                      tile,
                    ],
                  ],
                )
              : Row(
                  children: [
                    for (final (i, tile) in statTiles.indexed) ...[
                      if (i > 0) const SizedBox(width: 8),
                      Expanded(child: tile),
                    ],
                  ],
                ),
        ),
        if (plan.conditions?.trim().isNotEmpty ?? false) ...[
          const SizedBox(height: 12),
          FitStaggerEntrance(
            index: 2,
            child: FitCard(
              color: FitColors.raised,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    LucideIcons300.info,
                    size: 18,
                    color: FitColors.accent,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Bạn đã ghi điều kiện tập: "${plan.conditions!.trim()}". '
                      'Kế hoạch không tự bỏ bài theo điều kiện này, hãy hỏi huấn luyện viên trước khi tập bài bạn thấy không phù hợp.',
                      style: FitText.body14,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (plan.cardioMinutes > 0)
          FitStaggerEntrance(
            index: 2,
            child: _note(
              const ValueKey('cardio-note'),
              LucideIcons300.activity,
              'Cuối mỗi buổi: cardio ${plan.cardioMinutes} phút (đi bộ nhanh, đạp xe, chạy chậm). '
              'Tổng ${plan.cardioMinutes * weekdays.length} phút/tuần. WHO khuyến nghị 150–300 phút/tuần, '
              'phần còn thiếu có thể đi bộ vào ngày nghỉ.',
            ),
          ),
        if (plan.safeLoss case final safe?)
          FitStaggerEntrance(
            index: 2,
            child: _note(
              const ValueKey('safe-loss-note'),
              LucideIcons300.info,
              'Giảm cân an toàn: ${_kg(safe.minKg)}–${_kg(safe.maxKg)} kg mỗi tuần (CDC, NHS).'
              '${safe.minWeeks == null ? '' : ' Tới cân nặng mục tiêu cần khoảng ${safe.minWeeks}–${safe.maxWeeks} tuần.'}'
              ' Kết hợp ăn uống hợp lý, hỏi bác sĩ nếu có bệnh nền.',
            ),
          ),
        if (bodyweightOnly) ...[
          const SizedBox(height: 12),
          FitStaggerEntrance(
            index: 2,
            child: FitCard(
              key: const ValueKey('bodyweight-note'),
              color: FitColors.raised,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    LucideIcons300.info,
                    size: 18,
                    color: FitColors.accent,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Hồ sơ của bạn chọn tập tay không. Thư viện 27 bài hiện thiên về thiết bị phòng gym, '
                      'chỉ có Push-up tập được hoàn toàn tay không, nên kế hoạch có thể ít bài.',
                      style: FitText.body14,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 20),
        FitStaggerEntrance(
          index: 3,
          child: FitCard(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                for (final (i, weekday) in weekdays.indexed) ...[
                  if (i > 0) const Divider(height: 1),
                  _dayRow(
                    weekday,
                    plan.exercises.where((x) => x.weekday == weekday).toList(),
                    stackLayout,
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        FitStaggerEntrance(
          index: 4,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FitButton(
                label: 'Áp dụng kế hoạch',
                busy: applying,
                onPressed: apply,
              ),
              const SizedBox(height: 10),
              Text(
                'Áp dụng sẽ thay các buổi chưa tập của kế hoạch cũ, tính từ hôm nay',
                textAlign: TextAlign.center,
                style: FitText.label12,
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// One card per training day, dealt from a deck above onto its weekday.
  Widget _dealtDays(MemberPlan plan, List<int> weekdays, double t) => Stack(
    children: [
      for (final (i, weekday) in weekdays.indexed)
        if (plan.exercises.where((x) => x.weekday == weekday).firstOrNull
            case final first?)
          Positioned(
            left: 19.5 + (weekday - 1) * 42,
            top: 28,
            width: 39,
            height: 76,
            child: Builder(
              builder: (context) {
                final p = artStep(t, 0.3 + i * 0.16, 0.46);
                final from = 212.0 - weekday * 42;
                double via(double start, double past) =>
                    artKeys(p, [(0, start), (0.8, past), (1, 0)]);
                return Transform.translate(
                  offset: Offset(via(from, 0), via(-150, 5)),
                  child: Transform.rotate(
                    angle: via(from * 0.3, -2) * math.pi / 180,
                    child: _dayCard(first, i),
                  ),
                );
              },
            ),
          ),
    ],
  );

  Widget _dayCard(PlanExercise first, int i) => Container(
    padding: const EdgeInsets.fromLTRB(2.5, 3, 2.5, 3),
    decoration: BoxDecoration(
      color: FitColors.onDark,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Column(
      children: [
        SizedBox(
          width: 34,
          height: 50,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: FittedBox(
              fit: BoxFit.cover,
              child: ExerciseVisualThumb(
                exerciseName: first.name,
                radius: 0,
                fallback: const SizedBox.square(dimension: 56),
              ),
            ),
          ),
        ),
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              first.dayName ?? 'Buổi ${i + 1}',
              style: FitText.label12.copyWith(
                color: FitColors.t1,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    ),
  );

  static String _kg(num x) =>
      x % 1 == 0 ? '${x.toInt()}' : x.toString().replaceAll('.', ',');

  Widget _note(Key key, IconData icon, String text) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: FitCard(
      key: key,
      color: FitColors.raised,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: FitColors.accent),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: FitText.body14)),
        ],
      ),
    ),
  );

  Widget _stat(String value, String label, {bool accent = false}) => FitCard(
    color: accent ? FitColors.accentSoft : FitColors.card,
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            maxLines: 1,
            style: FitText.number(
              34,
              color: accent ? FitColors.accent : FitColors.t1,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: FitText.label12.copyWith(color: FitColors.t2)),
      ],
    ),
  );

  Widget _dayRow(int weekday, List<PlanExercise> exercises, bool stackLayout) {
    final groups = <String>[];
    for (final x in exercises) {
      if (!groups.contains(x.group)) groups.add(x.group);
    }
    final dayBadge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: FitColors.raised,
        borderRadius: BorderRadius.circular(FitRadius.chip),
      ),
      child: Text(
        fitWeekdayLong(weekday),
        style: FitText.label12.copyWith(
          color: FitColors.t1,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          [?exercises.first.dayName, groups.join(', ')].join(' · '),
          style: FitText.section15,
        ),
        const SizedBox(height: 4),
        for (final x in exercises)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              '${x.name} · ${x.sets} × ${x.perSet}',
              style: FitText.label12.copyWith(color: FitColors.t2),
            ),
          ),
      ],
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: stackLayout
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      dayBadge,
                      const Spacer(),
                      PlateRow(total: exercises.first.sets),
                    ],
                  ),
                  const SizedBox(height: 8),
                  details,
                ],
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 72,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: dayBadge,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: details),
                  const SizedBox(width: 8),
                  PlateRow(total: exercises.first.sets),
                ],
              ),
      ),
    );
  }
}
