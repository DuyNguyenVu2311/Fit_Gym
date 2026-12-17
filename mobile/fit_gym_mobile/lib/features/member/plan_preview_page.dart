import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/network/api_client.dart';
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

  Future<void> apply() async {
    setState(() => applying = true);
    try {
      await widget.apiClient.applyPlan(plan!.id);
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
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
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : error != null
                ? FitEmptyState(
                    icon: LucideIcons300.calendarX,
                    message: error!,
                    actionLabel: 'Thử lại',
                    onAction: suggest,
                  )
                : _preview(plan!),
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
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        Text(plan.title, style: FitText.title28),
        const SizedBox(height: 4),
        Text(
          '${fitShortDate(plan.start)} – ${fitShortDate(plan.end)}',
          style: FitText.caption13,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            _stat('${weekdays.length}', 'buổi/tuần'),
            const SizedBox(width: 8),
            _stat('$perDay', 'bài/buổi'),
            const SizedBox(width: 8),
            _stat(
              first == null ? '–' : '${first.sets}×${first.perSet}',
              'hiệp × lần',
            ),
          ],
        ),
        if (plan.conditions?.trim().isNotEmpty ?? false) ...[
          const SizedBox(height: 12),
          FitCard(
            color: FitColors.raised,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(LucideIcons300.info, size: 18, color: FitColors.t2),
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
        ],
        if (plan.cardioMinutes > 0)
          _note(
            const ValueKey('cardio-note'),
            LucideIcons300.activity,
            'Cuối mỗi buổi: cardio ${plan.cardioMinutes} phút (đi bộ nhanh, đạp xe, chạy chậm). '
            'Tổng ${plan.cardioMinutes * weekdays.length} phút/tuần. WHO khuyến nghị 150–300 phút/tuần, '
            'phần còn thiếu có thể đi bộ vào ngày nghỉ.',
          ),
        if (plan.safeLoss case final safe?)
          _note(
            const ValueKey('safe-loss-note'),
            LucideIcons300.info,
            'Giảm cân an toàn: ${_kg(safe.minKg)}–${_kg(safe.maxKg)} kg mỗi tuần (CDC, NHS).'
            '${safe.minWeeks == null ? '' : ' Tới cân nặng mục tiêu cần khoảng ${safe.minWeeks}–${safe.maxWeeks} tuần.'}'
            ' Kết hợp ăn uống hợp lý, hỏi bác sĩ nếu có bệnh nền.',
          ),
        if (bodyweightOnly) ...[
          const SizedBox(height: 12),
          FitCard(
            key: const ValueKey('bodyweight-note'),
            color: FitColors.raised,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(LucideIcons300.info, size: 18, color: FitColors.t2),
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
        ],
        const SizedBox(height: 20),
        FitCard(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              for (final (i, weekday) in weekdays.indexed) ...[
                if (i > 0) const Divider(),
                _dayRow(
                  weekday,
                  plan.exercises.where((x) => x.weekday == weekday).toList(),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 24),
        FitButton(label: 'Áp dụng kế hoạch', busy: applying, onPressed: apply),
        const SizedBox(height: 10),
        Text(
          'Áp dụng sẽ thay các buổi chưa tập của kế hoạch cũ, tính từ hôm nay',
          textAlign: TextAlign.center,
          style: FitText.label12,
        ),
      ],
    );
  }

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
          Icon(icon, size: 18, color: FitColors.t2),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: FitText.body14)),
        ],
      ),
    ),
  );

  Widget _stat(String value, String label) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: FitColors.raised,
        borderRadius: BorderRadius.circular(FitRadius.control),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, maxLines: 1, style: FitText.number(30)),
          ),
          const SizedBox(height: 4),
          Text(label, style: FitText.label12.copyWith(color: FitColors.t2)),
        ],
      ),
    ),
  );

  Widget _dayRow(int weekday, List<PlanExercise> exercises) {
    final groups = <String>[];
    for (final x in exercises) {
      if (!groups.contains(x.group)) groups.add(x.group);
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 64,
            child: Text(fitWeekdayLong(weekday), style: FitText.caption13),
          ),
          Expanded(
            child: Column(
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
            ),
          ),
          PlateRow(total: exercises.first.sets),
        ],
      ),
    );
  }
}
