import 'dart:math';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/network/api_client.dart';
import '../../core/ui/body_figure.dart' hide BodyFigure;
import '../../core/ui/body_map_image.dart';
import '../../core/ui/fit_effects.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import '../../core/ui/muscle_groups.dart';
import '../onboarding/onboarding_models.dart';
import '../onboarding/onboarding_page.dart';
import '../workout/workout_models.dart';
import 'exercises_page.dart';
import 'plan_models.dart';
import 'progress_models.dart';
import 'recovery_sheet.dart';

// Recovery is ordinal (recent → recovering → ready), so one hue light→dark. The old red/yellow/green set failed
// the dataviz palette check (red–green ΔE 5.6 under deuteranopia); this ramp passes it against the white card.
const _states = [
  ('VuaTap', 'Cần nghỉ ngơi (vừa chịu tải)', Color(0xFFA82A09)),
  ('DangHoiPhuc', 'Đang hồi phục', Color(0xFFD9603A)),
  ('SanSang', 'Sẵn sàng tập', Color(0xFFE9997B)),
];

/// Groups never trained use the "other muscle" grey of the phase images.
const _untrained = muscleOther;

// Volume is the sum over every set, so 30 kg × 12 lần reads as 360 kg.
const _kgHint = 'tổng kg × số lần';

enum _Metric {
  kg('Khối lượng nâng', 'kg'),
  reps('Số lần không tạ', 'lần');

  const _Metric(this.label, this.unit);
  final String label, unit;

  double of(WeekVolume w) => switch (this) {
    _Metric.kg => w.volumeKg,
    _Metric.reps => w.reps.toDouble(),
  };

  String format(double v) => '${fitNumber(v)} $unit';
}

class ProgressPage extends StatefulWidget {
  const ProgressPage({
    super.key,
    required this.apiClient,
    this.onOpenSchedule,
  });
  final ApiClient apiClient;
  final VoidCallback? onOpenSchedule;
  @override
  State<ProgressPage> createState() => _ProgressPageState();
}

class _ProgressPageState extends State<ProgressPage> {
  MemberProgress? _week;
  ProgressSummary? _summary;
  ProgressInsights? _insights;
  String? _insightsError;
  PlanProgress? _planProgress;
  bool _planProgressLoaded = false;
  // null = not loaded or failed: the recovery card hides, the rest of the tab stays.
  List<MuscleActivity>? _muscles;
  String? _error;
  bool _loading = true;
  List<BodyMetric>? _weights;
  _Metric? _metric;
  OnboardingProfile? _profile;

  @override
  void initState() {
    super.initState();
    _load();
    _loadBody();
  }

  // Optional and independent: weights failing hides the weight card; the profile failing only hides the target.
  Future<void> _loadBody() => Future.wait([
    () async {
      try {
        final rows = await widget.apiClient.loadBodyMetrics();
        if (mounted) setState(() => _weights = rows);
      } catch (_) {}
    }(),
    () async {
      try {
        final profile = await widget.apiClient.loadOnboarding();
        if (mounted) setState(() => _profile = profile);
      } catch (_) {}
    }(),
  ]);

  Future<void> _loadMuscles() async {
    try {
      final rows = await widget.apiClient.loadMuscleActivity(days: 7);
      if (mounted) setState(() => _muscles = rows);
    } catch (_) {
      if (mounted) setState(() => _muscles = null);
    }
  }

  Future<void> _loadPlanProgress() async {
    try {
      final data = await widget.apiClient.loadPlanProgress();
      if (mounted) {
        setState(() {
          _planProgress = data;
          _planProgressLoaded = true;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _planProgress = null;
          _planProgressLoaded = false;
        });
      }
    }
  }

  Future<void> _loadInsights() async {
    try {
      final data = await widget.apiClient.progressInsights();
      if (mounted) {
        setState(() {
          _insights = data;
          _insightsError = null;
        });
      }
    } catch (e) {
      final message = e is ApiException
          ? e.message
          : 'Không tải được dữ liệu phân tích tiến độ, hãy thử lại';
      if (mounted) {
        setState(() {
          _insights = null;
          _insightsError = message;
        });
      }
    }
  }

  Future<void> _openRecoveryCheckIn() async {
    final advice = await showRecoverySheet(context, widget.apiClient);
    if (advice == null || !mounted) return;
    showRecoveryAdviceSnackBar(context, advice);
    await _loadInsights();
  }

  Future<void> _setTarget() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => OnboardingPage(
          apiClient: widget.apiClient,
          initial: _profile,
          steps: const ['schedule'],
        ),
      ),
    );
    if (saved == true && mounted) {
      await Future.wait([_load(), _loadBody()]);
    }
  }

  Future<void> _logWeight() async {
    final weights = _weights ?? const <BodyMetric>[];
    // Once a height is on file, a weight is one field; the first time the questionnaire also asks the height.
    if (weights.isNotEmpty) {
      final saved = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        builder: (_) => _WeightSheet(
          apiClient: widget.apiClient,
          last: weights.last.weightKg,
        ),
      );
      if (saved == true) await Future.wait([_loadBody(), _loadInsights()]);
      return;
    }
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => OnboardingPage(
          apiClient: widget.apiClient,
          initial: _profile,
          // Height is needed once before a weight can be stored.
          steps: const ['height', 'weight'],
        ),
      ),
    );
    if (saved == true) await Future.wait([_loadBody(), _loadInsights()]);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final muscles = _loadMuscles();
      final insights = _loadInsights();
      final planProgress = _loadPlanProgress();
      final results = await Future.wait<dynamic>([
        widget.apiClient.loadProgress('week'),
        widget.apiClient.loadProgressSummary(weeks: 8),
      ]);
      if (mounted) {
        setState(() {
          _week = results[0] as MemberProgress;
          _summary = results[1] as ProgressSummary;
        });
      }
      await Future.wait([muscles, insights, planProgress]);
    } catch (e) {
      final message = e is ApiException
          ? e.message
          : 'Không tải được tiến bộ, hãy thử lại';
      if (!mounted) return;
      // A failed pull-to-refresh keeps the numbers on screen and says so.
      if (_summary != null) {
        ScaffoldMessenger.maybeOf(context)
            ?.showSnackBar(SnackBar(content: Text(message)));
      } else {
        setState(() => _error = message);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Only the first load replaces the tab; a refresh keeps the list and its scroll position.
    if (_loading && _summary == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _summary == null) {
      return FitEmptyState(
        icon: LucideIcons300.cloudOff,
        message: _error!,
        onAction: _load,
      );
    }
    final summary = _summary!;
    final weeks = summary.weeks;
    final metrics = [
      for (final m in _Metric.values)
        if (weeks.any((w) => m.of(w) > 0)) m,
    ];
    final metric = metrics.contains(_metric) ? _metric! : metrics.firstOrNull;
    return RefreshIndicator(
      onRefresh: () => Future.wait([_load(), _loadBody()]),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        children: [
          Text('Tiến bộ', style: FitText.title28),
          const SizedBox(height: 16),
          FitEntrance(child: _weeklyHeroCard(weeks)),
          if (_insights?.comparison != null) ...[
            const SizedBox(height: 20),
            const FitSectionTitle('7 ngày gần nhất so với 7 ngày trước'),
            _sevenDayComparisonCard(_insights!.comparison!),
          ],
          if (_insights?.adherence != null) ...[
            const SizedBox(height: 20),
            const FitSectionTitle('Bám kế hoạch'),
            _adherenceCard(_insights!.adherence!),
          ],
          const SizedBox(height: 20),
          if (_planProgressLoaded) ...[
            const FitSectionTitle('Theo kế hoạch'),
            FitEntrance(child: _planProgressCard(_planProgress)),
            const SizedBox(height: 20),
          ],
          if (_insights != null) ...[
            FitSectionTitle(
              'Check-in nghỉ ngơi',
              trailing: _infoButton(
                'Check-in nghỉ ngơi',
                'Hội viên tự khai giờ ngủ, mức năng lượng và độ đau cơ trước buổi tập để gợi ý giảm tải khi cần.',
              ),
            ),
            _recoveryCheckInCard(_insights!.recovery),
            const SizedBox(height: 20),
          ] else if (_insightsError != null) ...[
            FitCard(
              child: FitEmptyState(
                icon: LucideIcons300.cloudOff,
                message: _insightsError!,
                onAction: _loadInsights,
              ),
            ),
            const SizedBox(height: 20),
          ],
          if (_insights != null) ...[
            FitSectionTitle(
              'Sets theo nhóm cơ',
              trailing: _infoButton(
                'Sets theo nhóm cơ',
                'So sánh số Sets tuần này với tuần trước theo từng nhóm cơ. Nhóm cơ phụ tính 0,5 Sets theo preprint Pelland 2025.',
              ),
            ),
            _muscleSetsCard(_insights!.muscleSets),
            const SizedBox(height: 20),
          ],
          FitSectionTitle(
            'Tập đều',
            trailing: _infoButton(
              'Tập đều',
              _week!.target > 0
                  ? 'Ô đậm là tuần đạt mục tiêu ${_week!.target} buổi. Viền xanh là tuần này. Tuần ít buổi không tính là thất bại.'
                  : 'Đặt số buổi mục tiêu mỗi tuần để theo dõi nhịp tập ổn định.',
            ),
          ),
          _consistency(weeks),
          const SizedBox(height: 20),
          FitSectionTitle(
            '8 tuần gần nhất',
            trailing: _infoButton(
              '8 tuần gần nhất',
              'Cột xanh là tuần này. Chạm vào từng cột để xem số buổi và tổng khối lượng hoặc số lần không tạ của tuần đó.',
            ),
          ),
          FitCard(child: _chart(weeks, metrics, metric)),
          if (_insights != null) ...[
            FitSectionTitle(
              'Check-in nghỉ ngơi',
              trailing: _infoButton(
                'Check-in nghỉ ngơi',
                'Hội viên tự khai giờ ngủ, mức năng lượng và độ đau cơ trước buổi tập để gợi ý giảm tải khi cần.',
              ),
            ),
            _recoveryCheckInCard(_insights!.recovery),
            const SizedBox(height: 20),
          ] else if (_insightsError != null) ...[
            FitCard(
              child: FitEmptyState(
                icon: LucideIcons300.cloudOff,
                message: _insightsError!,
                onAction: _loadInsights,
              ),
            ),
            const SizedBox(height: 20),
          ],
          if (_insights != null) ...[
            FitSectionTitle(
              'Sets theo nhóm cơ',
              trailing: _infoButton(
                'Sets theo nhóm cơ',
                'So sánh số Sets tuần này với tuần trước theo từng nhóm cơ. Nhóm cơ phụ tính 0,5 Sets theo preprint Pelland 2025.',
              ),
            ),
            _muscleSetsCard(_insights!.muscleSets),
            const SizedBox(height: 20),
          ],
          FitSectionTitle(
            'Tập đều',
            trailing: _infoButton(
              'Tập đều',
              _week!.target > 0
                  ? 'Ô đậm là tuần đạt mục tiêu ${_week!.target} buổi. Viền xanh là tuần này. Tuần ít buổi không tính là thất bại.'
                  : 'Đặt số buổi mục tiêu mỗi tuần để theo dõi nhịp tập ổn định.',
            ),
          ),
          _consistency(weeks),
          const SizedBox(height: 20),
          FitSectionTitle(
            '8 tuần gần nhất',
            trailing: _infoButton(
              '8 tuần gần nhất',
              'Cột xanh là tuần này. Chạm vào từng cột để xem số buổi và tổng khối lượng hoặc số lần không tạ của tuần đó.',
            ),
          ),
          FitCard(child: _chart(weeks, metrics, metric)),
          const SizedBox(height: 20),
          const SizedBox(height: 20),
          const FitSectionTitle('Kỷ lục và lỗi động tác AI'),
          FitSectionTitle(
            'Kỷ lục cá nhân',
            trailing: _infoButton(
              'Kỷ lục cá nhân',
              'Chạm vào một bài tập để xem đủ 3 loại PR (nặng nhất, 1RM ước tính Brzycki cho hiệp tối đa 10 Reps, hiệp nhiều kg nhất). Bài tay không chỉ theo dõi bằng Reps.',
            ),
          ),
          FitCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: summary.records.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'Ghi hiệp trong buổi tập để xem kỷ lục ở đây',
                      style: FitText.body14,
                    ),
                  )
                : Column(
                    children: [
                      for (final (i, r) in summary.records.indexed) ...[
                        if (i > 0) const Divider(height: 1),
                        _record(r),
                      ],
                    ],
                  ),
          ),
          if (_insights != null) ...[
            const SizedBox(height: 20),
            const FitSectionTitle('Lỗi AI theo tuần'),
            _aiFaultsCard(_insights!.aiFaults),
          ],
          if (_weights != null || _insights != null) ...[
            const SizedBox(height: 20),
            FitSectionTitle(
              'Cân nặng',
              trailing: _infoButton(
                'Cân nặng',
                'Chấm mờ là số đo từng ngày, đường xanh là xu hướng làm mượt. Không đánh giá tăng giảm theo một ngày đơn lẻ.',
              ),
            ),
            _weightCard(),
          ],
          if (_insights != null &&
              (_insights!.muscleRecovery.isNotEmpty || _muscles != null)) ...[
            const SizedBox(height: 20),
            const FitSectionTitle('Hồi phục nhóm cơ'),
            if (_insights!.advice != null &&
                (_insights!.advice!.shouldRest ||
                    _insights!.advice!.reduceLoad)) ...[
              _adviceBanner(_insights!.advice!),
              const SizedBox(height: 10),
            ],
            MuscleRecoveryCard(
              _insights!.muscleRecovery.isNotEmpty
                  ? [
                      for (final m in _insights!.muscleRecovery)
                        MuscleActivity(
                          m.group,
                          m.sets.round(),
                          m.state,
                          secondaryOnly: m.secondaryOnly,
                        ),
                    ]
                  : _muscles!,
              showLegend: true,
            ),
          ] else if (_muscles != null) ...[
            const SizedBox(height: 20),
            const FitSectionTitle('Hồi phục nhóm cơ'),
            MuscleRecoveryCard(_muscles!),
          ],
        ],
      ),
    );
  }

  Widget _sevenDayComparisonCard(SevenDayComparison c) {
    Widget metricRow(String title, ComparisonMetric m, String unit) {
      final valueText = m.current == null
          ? 'Chưa đủ dữ liệu'
          : '${fmtNumber(m.current!)} $unit';
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Expanded(child: Text(title, style: FitText.body14)),
            Text(valueText, style: FitText.section15),
            const SizedBox(width: 8),
            FitStatusChip(
              m.hasEnoughData ? m.label : 'Chưa đủ dữ liệu',
              tone: m.hasEnoughData
                  ? ((m.delta ?? 0) >= 0 ? FitTone.ok : FitTone.warn)
                  : FitTone.off,
            ),
          ],
        ),
      );
    }

    return FitCard(
      key: const ValueKey('progress-7day-comparison'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          metricRow('Số buổi tập', c.sessions, 'buổi'),
          const Divider(height: 1),
          metricRow('Tổng khối lượng', c.volumeKg, 'kg'),
          const Divider(height: 1),
          metricRow('Cân nặng', c.weightKg, 'kg'),
        ],
      ),
    );
  }

  Widget _adherenceCard(PlanAdherence adherence) {
    if (!adherence.hasActivePlan) {
      return FitCard(
        key: const ValueKey('progress-adherence'),
        child: Text(
          'Áp dụng một kế hoạch để theo dõi mức bám sát theo tuần.',
          style: FitText.body14,
        ),
      );
    }
    final completedWeeks = adherence.weeks
        .where((w) => !w.skippedDueToFreeze)
        .toList();
    return FitCard(
      key: const ValueKey('progress-adherence'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  adherence.planName ?? 'Kế hoạch đang áp dụng',
                  style: FitText.section15,
                ),
              ),
              if (completedWeeks.isNotEmpty)
                FitStatusChip(
                  '${adherence.overallPercent.round()}%',
                  tone: adherence.overallPercent >= 70
                      ? FitTone.ok
                      : FitTone.warn,
                ),
            ],
          ),
          const SizedBox(height: 6),
          if (completedWeeks.isEmpty)
            Text(
              'Chưa có tuần đã kết thúc để tính tỷ lệ bám kế hoạch.',
              style: FitText.caption13,
            )
          else
            Text(
              'Hoàn thành ${adherence.completedSessions}/${adherence.plannedSessions} buổi trong các tuần đã kết thúc',
              style: FitText.caption13,
            ),
          for (final w in adherence.weeks) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text('Tuần ${w.weekStart}', style: FitText.caption13),
                ),
                if (w.skippedDueToFreeze)
                  const FitStatusChip('Bảo lưu · bỏ qua', tone: FitTone.off)
                else
                  Text(
                    '${w.completed}/${w.planned} buổi (${w.percent.round()}%)',
                    style: FitText.caption13,
                  ),
              ],
            ),
          ],
          if (adherence.canLapKeHoachMoi) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: FitColors.warnSoft,
                borderRadius: BorderRadius.circular(FitRadius.control),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Hai tuần gần nhất đạt dưới 50%. Bạn có thể giữ kế hoạch cũ hoặc lập kế hoạch mới phù hợp hơn.',
                    style: FitText.caption13.copyWith(color: FitColors.warn),
                  ),
                  const SizedBox(height: 10),
                  FitButton(
                    key: const ValueKey('adherence-new-plan'),
                    label: 'Lập kế hoạch mới',
                    kind: FitButtonKind.dark,
                    onPressed: () async {
                      final saved = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => OnboardingPage(
                            apiClient: widget.apiClient,
                            initial: _profile,
                          ),
                        ),
                      );
                      if (saved == true && mounted) {
                        await Future.wait([_load(), _loadBody()]);
                      }
                    },
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _adviceBanner(RecoveryAdvice advice) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: FitColors.warnSoft,
      borderRadius: BorderRadius.circular(FitRadius.control),
      border: Border.all(color: FitColors.warn),
    ),
    child: Row(
      children: [
        const Icon(LucideIcons300.triangleAlert, size: 18, color: FitColors.warn),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            advice.message,
            style: FitText.caption13.copyWith(color: FitColors.warn),
          ),
        ),
      ],
    ),
  );

  Widget _infoButton(String title, String body) => Semantics(
    button: true,
    label: 'Giải thích $title',
    excludeSemantics: true,
    child: SizedBox(
      width: 48,
      height: 48,
      child: IconButton(
        padding: EdgeInsets.zero,
        icon: const Icon(Icons.info_outline, size: 18, color: FitColors.t3),
        onPressed: () => showModalBottomSheet<void>(
          context: context,
          backgroundColor: FitColors.card,
          builder: (sheet) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: FitText.title22),
                  const SizedBox(height: 8),
                  Text(body, style: FitText.body14),
                  const SizedBox(height: 16),
                  FitButton(
                    label: 'Đóng',
                    kind: FitButtonKind.dark,
                    onPressed: () => Navigator.pop(sheet),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _nextStepBanner(String text) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: FitColors.bg,
      borderRadius: BorderRadius.circular(FitRadius.control),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 2),
          child: Icon(
            Icons.arrow_forward_rounded,
            size: 15,
            color: FitColors.accent,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: FitText.caption13.copyWith(color: FitColors.t1),
          ),
        ),
      ],
    ),
  );

  String _primaryNextStep(List<WeekVolume> weeks) {
    final target = _week!.target;
    final done = _week!.completed;
    final recovery = _insights?.recovery;
    if (_insights != null && recovery == null) {
      return 'Check-in nghỉ ngơi hôm nay để điều chỉnh mức tập vừa sức';
    }
    if (recovery != null &&
        (recovery.sleepHours < 6 || recovery.soreness >= 4)) {
      return 'Giờ ngủ ít hoặc đau cơ cao, ưu tiên giảm tải buổi hôm nay';
    }
    if (target > 0 && done < target) {
      return 'Còn ${target - done} buổi để đạt mục tiêu $target buổi tuần này';
    }
    if (_insights != null &&
        _insights!.muscleSets.any((s) => s.thisWeek < s.lastWeek)) {
      return setsNextStep(_insights!.muscleSets);
    }
    if (_insights != null && _insights!.aiFaults.isNotEmpty) {
      return aiNextStep(_insights!.aiFaults);
    }
    return 'Nhịp tập tuần này ổn định, tiếp tục giữ đều sang tuần tới';
  }

  Widget _planProgressCard(PlanProgress? plan) {
    if (plan == null) {
      return FitCard(
        key: const Key('plan-progress'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Áp dụng một kế hoạch để theo dõi tiến độ',
              style: FitText.body14.copyWith(color: FitColors.t1),
            ),
            if (widget.onOpenSchedule != null) ...[
              const SizedBox(height: 12),
              FitButton(
                label: 'Mở lịch tập',
                kind: FitButtonKind.primary,
                onPressed: widget.onOpenSchedule,
              ),
            ],
          ],
        ),
      );
    }

    final planned = plan.thisWeek.planned;
    final completed = plan.thisWeek.completed;
    final missed = plan.thisWeek.missed;
    final ratio = planned > 0 ? completed / planned : 0.0;
    final recentTiles = <(String, int)>[
      ('Ngày check-in cửa', plan.last4Weeks.checkInDays),
      ('Ngày có ghi hiệp', plan.last4Weeks.trainedDays),
      ('Ngày vào không ghi hiệp', plan.last4Weeks.checkInWithoutTraining),
    ];

    return FitCard(
      key: const Key('plan-progress'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  plan.planName,
                  style: FitText.section15,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: FitColors.accentSoft,
                  borderRadius: BorderRadius.circular(FitRadius.pill),
                ),
                child: Text(
                  'Tuần ${plan.weekIndex}/${plan.totalWeeks}',
                  style: FitText.label12.copyWith(
                    color: FitColors.accent,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              FitProgressRing(
                progress: ratio,
                size: 64,
                strokeWidth: 6,
                color: FitColors.accent,
                trackColor: FitColors.raised,
                semanticsLabel:
                    'Hoàn thành $completed trên $planned buổi tuần này',
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '$completed/$planned',
                      style: FitText.number(18, color: FitColors.accent),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hoàn thành $completed/$planned buổi tuần này',
                      style: FitText.body15,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Còn ${plan.sessionsLeft} buổi · kết thúc ${fitDate(plan.endDate)}',
                      style: FitText.caption13,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (missed > 0) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: FitColors.bg,
                borderRadius: BorderRadius.circular(FitRadius.control),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$missed buổi lỡ',
                    style: FitText.caption13.copyWith(
                      color: FitColors.t1,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Có thể dời buổi lỡ sang ngày trống trong tuần',
                    style: FitText.caption13.copyWith(color: FitColors.t2),
                  ),
                ],
              ),
            ),
          ] else ...[
            const SizedBox(height: 8),
            Text(
              '0 buổi lỡ tuần này',
              style: FitText.caption13.copyWith(color: FitColors.t2),
            ),
          ],
          const Divider(height: 22),
          Text(
            '4 tuần gần nhất',
            style: FitText.caption13.copyWith(
              color: FitColors.t1,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final scaled = MediaQuery.textScalerOf(context).scale(1) > 1.2;
              final cols = scaled || constraints.maxWidth < 300 ? 1 : 3;
              if (cols == 1) {
                return Column(
                  children: [
                    for (final (i, item) in recentTiles.indexed) ...[
                      if (i > 0) const Divider(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(item.$1, style: FitText.body14),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: Text(
                                '${item.$2}',
                                style: FitText.number(24),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                );
              }
              final width = ((constraints.maxWidth - 16) / 3).floorToDouble();
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final item in recentTiles)
                    SizedBox(
                      width: width,
                      child: Container(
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
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                '${item.$2}',
                                style: FitText.number(24),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              item.$1,
                              style: FitText.label12,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _weeklyHeroCard(List<WeekVolume> weeks) {
    final target = _week!.target;
    final done = _week!.completed;
    final now = weeks.isNotEmpty ? weeks.last : null;
    final before = weeks.length >= 2 ? weeks[weeks.length - 2] : null;
    final setsList = _insights?.muscleSets;
    final totalThisSets = setsList?.fold<double>(0, (s, x) => s + x.thisWeek);
    final totalLastSets = setsList?.fold<double>(0, (s, x) => s + x.lastWeek);

    String sessionDelta() {
      if (before == null) return 'Tuần đầu theo dõi';
      final diff = done - before.sessions;
      if (diff == 0) return 'Bằng tuần trước';
      return diff > 0
          ? '+$diff buổi so với tuần trước'
          : 'Tuần trước ${before.sessions} buổi';
    }

    String metricChange(_Metric m) {
      if (now == null) return 'Chưa có dữ liệu';
      final b = before == null ? 0.0 : m.of(before);
      if (b == 0) return 'tuần trước chưa có';
      final pct = ((m.of(now) - b) / b * 100).round();
      final sign = pct > 0
          ? '+'
          : pct < 0
          ? '−'
          : '';
      return '$sign${pct.abs()}% so với tuần trước';
    }

    String setsDelta() {
      if (totalThisSets == null || totalLastSets == null) {
        return 'Đang cập nhật';
      }
      if (totalLastSets == 0) {
        return totalThisSets > 0 ? 'tuần trước chưa có' : 'Chưa ghi hiệp';
      }
      final diff = totalThisSets - totalLastSets;
      if (diff.abs() < 0.05) return 'Bằng tuần trước';
      final sign = diff > 0 ? '+' : '−';
      return '$sign${fmtNumber(diff.abs())} so với tuần trước';
    }

    final hasKg =
        now != null &&
        (_Metric.kg.of(now) > 0 ||
            (before != null && _Metric.kg.of(before) > 0));
    final hasReps =
        now != null &&
        (_Metric.reps.of(now) > 0 ||
            (before != null && _Metric.reps.of(before) > 0));

    final volumeValue = hasKg
        ? _Metric.kg.format(_Metric.kg.of(now))
        : hasReps
        ? _Metric.reps.format(_Metric.reps.of(now))
        : '0 kg';
    final volumeLabel = hasKg
        ? 'Khối lượng'
        : hasReps
        ? 'Số lần không tạ'
        : 'Khối lượng';
    final volumeDelta = hasKg
        ? metricChange(_Metric.kg)
        : hasReps
        ? metricChange(_Metric.reps)
        : 'Chưa ghi hiệp';

    final tiles = <(String, String, String, Color?)>[
      (
        'Buổi tập',
        target > 0 ? '$done/$target' : '$done',
        sessionDelta(),
        FitColors.accent,
      ),
      (volumeLabel, volumeValue, volumeDelta, null),
      (
        'Tổng Sets',
        totalThisSets == null ? '—' : '${fmtNumber(totalThisSets)} Sets',
        setsDelta(),
        null,
      ),
    ];

    return FitCard(
      key: const ValueKey('this-week'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Tuần này so với tuần trước',
                  style: FitText.section15,
                ),
              ),
              if (now != null)
                Text(fitShortDate(now.weekStart), style: FitText.label12),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final scaled = MediaQuery.textScalerOf(context).scale(1) > 1.2;
              final cols = scaled || constraints.maxWidth < 300 ? 1 : 3;
              if (cols == 1) {
                return Column(
                  children: [
                    for (final (i, item) in tiles.indexed) ...[
                      if (i > 0) const Divider(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(item.$1, style: FitText.body14),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  item.$2,
                                  style: FitText.number(24, color: item.$4),
                                ),
                                Text(
                                  item.$3,
                                  style: FitText.label12,
                                  textAlign: TextAlign.end,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                );
              }
              final width = ((constraints.maxWidth - 16) / 3).floorToDouble();
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final item in tiles)
                    SizedBox(
                      width: width,
                      child: Container(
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
                            Text(
                              item.$1,
                              style: FitText.label12,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 6),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                item.$2,
                                style: FitText.number(24, color: item.$4),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              item.$3,
                              style: FitText.label12,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          if (hasKg && hasReps) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text('Số lần không tạ', style: FitText.label12),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 2,
                    alignment: WrapAlignment.end,
                    children: [
                      Text(
                        _Metric.reps.format(_Metric.reps.of(now)),
                        style: FitText.caption13.copyWith(
                          color: FitColors.t1,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        metricChange(_Metric.reps),
                        style: FitText.label12,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          _nextStepBanner(_primaryNextStep(weeks)),
        ],
      ),
    );
  }

  Widget _consistency(List<WeekVolume> weeks) {
    final target = _week!.target;
    final done = _week!.completed;
    final run = weekStreak(weeks, target);
    final previous = weeks.length >= 2
        ? weeks[weeks.length - 2].sessions
        : null;
    final nextText = target == 0
        ? 'Đặt mục tiêu số buổi mỗi tuần để giữ nhịp ổn định'
        : done >= target
        ? 'Đã đạt mục tiêu $target buổi tuần này'
        : 'Còn ${target - done} buổi trong tuần này';
    return FitCard(
      key: const ValueKey('consistency'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      target > 0 ? '$done/$target' : '$done',
                      style: FitText.number(32, color: FitColors.accent),
                    ),
                    Text('buổi tuần này', style: FitText.caption13),
                  ],
                ),
              ),
              if (target > 0 && run > 0)
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('$run', style: FitText.number(32)),
                      Text(
                        'tuần liên tiếp đạt',
                        style: FitText.caption13,
                        textAlign: TextAlign.end,
                      ),
                    ],
                  ),
                )
              else if (previous != null)
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'Tuần trước $previous buổi',
                        style: FitText.caption13,
                        textAlign: TextAlign.end,
                      ),
                    ],
                  ),
                ),
            ],
          ),
          if (weeks.isNotEmpty) ...[
            const SizedBox(height: 14),
            Semantics(
              label: [
                for (final w in weeks)
                  '${fitShortDate(w.weekStart)}: ${w.sessions} buổi',
              ].join(', '),
              excludeSemantics: true,
              child: Row(
                children: [
                  for (final (i, w) in weeks.indexed)
                    Expanded(
                      child: Column(
                        children: [
                          Container(
                            height: 28,
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            decoration: BoxDecoration(
                              color: target > 0 && w.sessions >= target
                                  ? FitColors.t1
                                  : w.sessions > 0
                                  ? FitColors.t1.withValues(alpha: 0.28)
                                  : FitColors.raised,
                              borderRadius: BorderRadius.circular(
                                FitRadius.chip,
                              ),
                              border: i == weeks.length - 1
                                  ? Border.all(
                                      color: FitColors.accent,
                                      width: 2,
                                    )
                                  : null,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text('${w.sessions}', style: FitText.label12),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          Text(nextText, style: FitText.caption13.copyWith(color: FitColors.t1)),
          if (target == 0) ...[
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  minimumSize: const Size(48, 48),
                ),
                onPressed: _setTarget,
                child: const Text('Đặt mục tiêu'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _chart(
    List<WeekVolume> weeks,
    List<_Metric> metrics,
    _Metric? metric,
  ) {
    if (metric == null) {
      return Text('Chưa ghi hiệp nào trong 8 tuần', style: FitText.body14);
    }
    final top = weeks.fold<double>(0, (v, w) => max(v, metric.of(w)));
    final nowVal = weeks.isNotEmpty ? metric.of(weeks.last) : 0.0;
    final prevVal = weeks.length >= 2 ? metric.of(weeks[weeks.length - 2]) : 0.0;
    final deltaText = prevVal == 0
        ? 'Tuần trước chưa có dữ liệu ${metric.label.toLowerCase()}'
        : () {
            final pct = ((nowVal - prevVal) / prevVal * 100).round();
            final sign = pct > 0
                ? '+'
                : pct < 0
                ? '−'
                : '';
            return '$sign${pct.abs()}% so với tuần trước';
          }();
    final nextText = prevVal == 0
        ? 'Ghi đều các buổi tập để hiện xu hướng 8 tuần'
        : nowVal >= prevVal
        ? 'Khối lượng tuần này giữ nhịp tốt, tăng dần 2 đến 5% khi thấy nhẹ'
        : 'Đang thấp hơn tuần trước, ưu tiên giữ đúng kỹ thuật ở các buổi còn lại';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Flexible(
              child: Text(
                metric.format(nowVal),
                style: FitText.number(28, color: FitColors.accent),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                deltaText,
                style: FitText.caption13,
                textAlign: TextAlign.end,
              ),
            ),
          ],
        ),
        if (metrics.length > 1) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final m in metrics)
                ChoiceChip(
                  label: Text(m.label),
                  selected: m == metric,
                  onSelected: (_) => setState(() => _metric = m),
                ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        Semantics(
          label:
              'Biểu đồ 8 tuần gần nhất, ${metric.label}: tuần này ${metric.format(nowVal)}, $deltaText',
          child: SizedBox(
            height: 150,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final (i, w) in weeks.indexed)
                  Expanded(
                    // Tap (or a screen reader) gives the week's numbers; only the current week is labelled on the chart.
                    child: Tooltip(
                      message:
                          '${i == weeks.length - 1 ? 'Tuần này' : 'Tuần ${fitShortDate(w.weekStart)}'}: '
                          '${w.sessions} buổi, ${metric.format(metric.of(w))}',
                      triggerMode: TooltipTriggerMode.tap,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (i == weeks.length - 1)
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                fitNumber(metric.of(w)),
                                style: FitText.label12.copyWith(
                                  color: FitColors.accent,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          Container(
                            height: top == 0
                                ? 3
                                // 80 px leaves room for both labels at 1.5× text in the 150 px row.
                                : (80 * metric.of(w) / top)
                                      .clamp(3, 80)
                                      .toDouble(),
                            margin: const EdgeInsets.symmetric(horizontal: 5),
                            decoration: BoxDecoration(
                              color: i == weeks.length - 1
                                  ? FitColors.accent
                                  : FitColors.t1,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(4),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              fitShortDate(w.weekStart),
                              style: FitText.label12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '${metric.label} theo tuần (${metric.unit})'
          '${metric == _Metric.kg ? ' · $_kgHint' : ''}',
          style: FitText.label12,
        ),
        const SizedBox(height: 6),
        Text(nextText, style: FitText.caption13.copyWith(color: FitColors.t1)),
      ],
    );
  }

  Widget _recoveryCheckInCard(RecoveryCheckIn? recovery) {
    if (recovery == null) {
      return FitCard(
        key: const ValueKey('recovery-checkin-card'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                Text('Chưa check-in hôm nay', style: FitText.section15),
                const FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: FitStatusChip('Hội viên tự khai', tone: FitTone.off),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Ghi giờ ngủ, năng lượng và đau cơ để chỉnh tải buổi tập',
              style: FitText.caption13,
            ),
            const SizedBox(height: 12),
            FitButton(
              key: const Key('progress-recovery-checkin'),
              label: 'Check-in nghỉ ngơi',
              kind: FitButtonKind.primary,
              onPressed: _openRecoveryCheckIn,
            ),
          ],
        ),
      );
    }
    final reduceLoad = recovery.sleepHours < 6 || recovery.soreness >= 4;
    return FitCard(
      key: const ValueKey('recovery-checkin-card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                Text('Đã check-in hôm nay', style: FitText.section15),
                const FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: FitStatusChip('Hội viên tự khai', tone: FitTone.off),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _tileGroup([
            ('Giờ ngủ', '${fmtNumber(recovery.sleepHours)} giờ'),
            ('Năng lượng', '${recovery.energy}/5'),
            ('Đau cơ', '${recovery.soreness}/5'),
          ]),
          const SizedBox(height: 10),
          Text(
            reduceLoad
                ? 'Nên giảm tải 10 đến 20% hoặc tập nhẹ hôm nay'
                : 'Thể trạng ổn định cho buổi tập theo kế hoạch',
            style: FitText.caption13.copyWith(color: FitColors.t1),
          ),
        ],
      ),
    );
  }

  Widget _muscleSetsCard(List<MuscleWeekSets> sets) {
    final active = sets
        .where((s) => s.thisWeek > 0 || s.lastWeek > 0)
        .toList()
      ..sort((a, b) {
        final cmp = b.thisWeek.compareTo(a.thisWeek);
        return cmp != 0 ? cmp : b.lastWeek.compareTo(a.lastWeek);
      });
    final totalThis = sets.fold<double>(0, (sum, s) => sum + s.thisWeek);
    final totalLast = sets.fold<double>(0, (sum, s) => sum + s.lastWeek);
    final maxSets = active.fold<double>(
      1,
      (v, s) => max(v, max(s.thisWeek, s.lastWeek)),
    );
    final diff = totalThis - totalLast;
    final compareText = totalLast == 0
        ? (totalThis > 0 ? 'Tuần trước chưa có' : 'Chưa có dữ liệu')
        : diff.abs() < 0.05
        ? 'Bằng tuần trước'
        : '${diff > 0 ? '+' : '−'}${fmtNumber(diff.abs())} Sets so với tuần trước';

    return FitCard(
      key: const ValueKey('muscle-sets-card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: Text(
                  '${fmtNumber(totalThis)} Sets',
                  style: FitText.number(28, color: FitColors.accent),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  compareText,
                  style: FitText.caption13,
                  textAlign: TextAlign.end,
                ),
              ),
            ],
          ),
          if (active.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 14,
              runSpacing: 4,
              children: [
                _legendDot(FitColors.accent, 'Tuần này'),
                _legendDot(FitColors.line, 'Tuần trước'),
              ],
            ),
            const SizedBox(height: 12),
            Semantics(
              label:
                  'Biểu đồ thanh ngang Sets theo nhóm cơ: ${[for (final s in active) '${s.group} ${fmtNumber(s.thisWeek)} so với ${fmtNumber(s.lastWeek)}'].join(', ')}',
              child: Column(
                children: [
                  for (final (i, s) in active.indexed) ...[
                    if (i > 0) const SizedBox(height: 10),
                    _muscleSetBarRow(s, maxSets),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          Text(
            'Nhóm cơ phụ tính 0,5 Sets (preprint Pelland 2025)',
            style: FitText.label12,
          ),
          const SizedBox(height: 6),
          Text(
            setsNextStep(sets),
            style: FitText.caption13.copyWith(color: FitColors.t1),
          ),
        ],
      ),
    );
  }

  Widget _legendDot(Color color, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 10,
        height: 6,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
      const SizedBox(width: 6),
      Text(label, style: FitText.label12),
    ],
  );

  Widget _muscleSetBarRow(MuscleWeekSets s, double maxSets) {
    final thisRatio = (s.thisWeek / maxSets).clamp(0.0, 1.0);
    final lastRatio = (s.lastWeek / maxSets).clamp(0.0, 1.0);
    return Semantics(
      label:
          '${s.group}: tuần này ${fmtNumber(s.thisWeek)} Sets, tuần trước ${fmtNumber(s.lastWeek)} Sets',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  s.group,
                  style: FitText.body14.copyWith(color: FitColors.t1),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${fmtNumber(s.thisWeek)} Sets',
                style: FitText.number(17, color: FitColors.accent),
              ),
              const SizedBox(width: 6),
              Text(
                '/ ${fmtNumber(s.lastWeek)}',
                style: FitText.label12,
              ),
            ],
          ),
          const SizedBox(height: 5),
          LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 7,
                    width: w,
                    decoration: BoxDecoration(
                      color: FitColors.bg,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    alignment: Alignment.centerLeft,
                    child: Container(
                      height: 7,
                      width: s.thisWeek > 0 ? max(6, w * thisRatio) : 0,
                      decoration: BoxDecoration(
                        color: FitColors.accent,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Container(
                    height: 4,
                    width: s.lastWeek > 0 ? max(6, w * lastRatio) : 0,
                    decoration: BoxDecoration(
                      color: FitColors.line,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _aiFaultsCard(List<AiFaultWeek> faults) {
    final grouped = <String, List<AiFaultWeek>>{};
    for (final f in faults) {
      grouped.putIfAbsent(f.name, () => []).add(f);
    }
    for (final list in grouped.values) {
      list.sort((a, b) => a.weekStart.compareTo(b.weekStart));
    }
    DateTime? latestWeek;
    var latestTotal = 0;
    var prevTotal = 0;
    if (faults.isNotEmpty) {
      latestWeek = faults
          .map((x) => x.weekStart)
          .reduce((a, b) => a.isAfter(b) ? a : b);
      final prevWeek = latestWeek.subtract(const Duration(days: 7));
      for (final f in faults) {
        if (f.weekStart == latestWeek) latestTotal += f.reps;
        if (f.weekStart == prevWeek) prevTotal += f.reps;
      }
    }
    final deltaText = latestWeek == null
        ? 'Chưa có lượt đánh giá'
        : prevTotal == 0
        ? 'Tuần ${fitShortDate(latestWeek)} · tuần trước 0'
        : 'Tuần ${fitShortDate(latestWeek)} · tuần trước $prevTotal Reps';

    return FitCard(
      key: const ValueKey('ai-faults-card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: Text(
                  '$latestTotal Reps lỗi',
                  style: FitText.number(26),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  deltaText,
                  style: FitText.label12,
                  textAlign: TextAlign.end,
                ),
              ),
            ],
          ),
          if (grouped.isNotEmpty) ...[
            const SizedBox(height: 12),
            for (final (i, entry) in grouped.entries.indexed) ...[
              if (i > 0) const Divider(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(entry.key, style: FitText.body14.copyWith(color: FitColors.t1)),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      alignment: WrapAlignment.end,
                      children: [
                        for (final w in entry.value)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: FitColors.raised,
                              borderRadius: BorderRadius.circular(
                                FitRadius.chip,
                              ),
                            ),
                            child: Text(
                              '${fitShortDate(w.weekStart)}: ${w.reps} Reps',
                              style: FitText.label12.copyWith(
                                color: FitColors.t1,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ],
          const SizedBox(height: 10),
          Text(
            aiNextStep(faults),
            style: FitText.caption13.copyWith(color: FitColors.t1),
          ),
        ],
      ),
    );
  }

  Widget _weightCard() {
    final weights = _weights ?? const <BodyMetric>[];
    final trendPoints = _insights?.weight ?? const <WeightPoint>[];
    final latestWeight = weights.lastOrNull?.weightKg ?? trendPoints.lastOrNull?.kg;
    final latestDate = weights.lastOrNull?.date ?? trendPoints.lastOrNull?.date;
    final firstWeight = weights.firstOrNull?.weightKg ?? trendPoints.firstOrNull?.kg;
    final firstDate = weights.firstOrNull?.date ?? trendPoints.firstOrNull?.date;
    final pointCount = weights.isNotEmpty ? weights.length : trendPoints.length;
    final change = latestWeight == null || pointCount < 2
        ? null
        : latestWeight - firstWeight!;
    final t = _profile?.answers['targetWeightKg'];
    final target = t is num ? t : null;
    return FitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (latestWeight == null)
            Text('Chưa ghi cân nặng', style: FitText.body14)
          else ...[
            Text('${fitKg(latestWeight)} kg', style: FitText.number(34)),
            const SizedBox(height: 2),
            Text(
              [
                'Đo ${fitShortDate(latestDate!)}',
                if (change != null)
                  '${change > 0
                      ? '+'
                      : change < 0
                      ? '−'
                      : ''}${fitKg(change.abs())} kg so với ${fitShortDate(firstDate!)}',
                if (target != null)
                  'Mục tiêu ${fitKg(target.toDouble())} kg, còn ${fitKg((target.toDouble() - latestWeight).abs())} kg',
              ].join(' · '),
              style: FitText.caption13,
            ),
          ],
          if (trendPoints.length >= 2) ...[
            const SizedBox(height: 12),
            _WeightTrendChart(trendPoints),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    fitShortDate(trendPoints.first.date),
                    style: FitText.label12,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    fitShortDate(trendPoints.last.date),
                    style: FitText.label12,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                  ),
                ),
              ],
            ),
          ] else if (weights.length >= 2) ...[
            const SizedBox(height: 12),
            Semantics(
              label:
                  'Biểu đồ cân nặng từ ${fitShortDate(weights.first.date)} đến ${fitShortDate(weights.last.date)}',
              excludeSemantics: true,
              child: FitTrendLine([for (final w in weights) w.weightKg]),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    fitShortDate(weights.first.date),
                    style: FitText.label12,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    fitShortDate(weights.last.date),
                    style: FitText.label12,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                  ),
                ),
              ],
            ),
          ],
          if (_insights != null) ...[
            const SizedBox(height: 8),
            Text(
              weightNextStep(trendPoints),
              style: FitText.caption13.copyWith(color: FitColors.t1),
            ),
          ],
          const SizedBox(height: 10),
          FitButton(
            label: 'Ghi cân nặng hôm nay',
            kind: FitButtonKind.ghost,
            onPressed: _logWeight,
          ),
        ],
      ),
    );
  }

  Widget _tileGroup(List<(String, String)> items) => LayoutBuilder(
    builder: (context, constraints) {
      final scaled = MediaQuery.textScalerOf(context).scale(1) > 1.15;
      final cols = items.length == 1
          ? 1
          : (scaled && constraints.maxWidth < 340 ? 2 : items.length);
      final width = ((constraints.maxWidth - 8 * (cols - 1)) / cols)
          .floorToDouble();
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final (label, value) in items)
            SizedBox(width: width, child: _prTile(label, value)),
        ],
      );
    },
  );

  Widget _prTile(String label, String value) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    decoration: BoxDecoration(
      color: FitColors.bg,
      borderRadius: BorderRadius.circular(FitRadius.control),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: FitText.label12,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(value, style: FitText.number(20)),
        ),
      ],
    ),
  );

  void _showRecordSheet(ExerciseRecord r) {
    final weighted = r.heaviestKg != null;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: FitColors.card,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: Text(r.name, style: FitText.title22)),
                  const SizedBox(width: 8),
                  Text(fitDate(r.date), style: FitText.label12),
                ],
              ),
              const SizedBox(height: 14),
              if (weighted) ...[
                _tileGroup([
                  ('Nặng nhất', '${fitKg(r.heaviestKg!)} kg'),
                  (
                    '1RM ước tính',
                    r.estimated1RmKg != null
                        ? '${fitKg(r.estimated1RmKg!)} kg'
                        : '—',
                  ),
                  (
                    'Hiệp nhiều kg nhất',
                    r.bestSetVolumeKg != null
                        ? '${fitKg(r.bestSetVolumeKg!)} kg'
                        : '—',
                  ),
                ]),
                const SizedBox(height: 10),
                Text(
                  '1RM ước tính theo công thức Brzycki (hiệp tối đa 10 Reps, bỏ hiệp khởi động)',
                  style: FitText.label12,
                ),
              ] else
                _tileGroup([
                  ('Nhiều Reps nhất', '${r.mostReps ?? r.bestReps ?? 0} Reps'),
                ]),
              const SizedBox(height: 16),
              FitButton(
                label: 'Xem chi tiết bài tập',
                kind: FitButtonKind.dark,
                onPressed: () {
                  Navigator.pop(sheet);
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => ExerciseDetailPage(
                        apiClient: widget.apiClient,
                        id: r.exerciseId,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _record(ExerciseRecord r) {
    final now = DateTime.now();
    final fresh =
        !r.date.isAfter(now) && now.difference(r.date.toLocal()).inDays < 7;
    final weighted = r.heaviestKg != null;
    final primaryValue = weighted
        ? '${fitKg(r.heaviestKg!)} kg'
        : '${r.mostReps ?? r.bestReps ?? 0} Reps';
    final subValue = weighted && r.estimated1RmKg != null
        ? '1RM ${fitKg(r.estimated1RmKg!)} kg'
        : fitShortDate(r.date);
    return InkWell(
      onTap: () => _showRecordSheet(r),
      borderRadius: BorderRadius.circular(FitRadius.control),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          r.name,
                          style: FitText.body15,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (fresh)
                          const FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: FitStatusChip('Mới'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    primaryValue,
                    style: FitText.number(
                      20,
                      color: weighted ? FitColors.t1 : FitColors.accent,
                    ),
                  ),
                  Text(subValue, style: FitText.label12),
                ],
              ),
              const SizedBox(width: 6),
              const Icon(
                LucideIcons300.chevronRight,
                size: 16,
                color: FitColors.t3,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Weeks in a row that reached [target], ending last week; the current week joins once it is reached.
int weekStreak(List<WeekVolume> weeks, int target) {
  if (target <= 0) return 0;
  var n = 0;
  for (var i = weeks.length - 1; i >= 0; i--) {
    if (weeks[i].sessions >= target) {
      n++;
    } else if (i != weeks.length - 1) {
      break;
    }
  }
  return n;
}

/// Today's weight in one field; the server keeps the latest height.
class _WeightSheet extends StatefulWidget {
  const _WeightSheet({required this.apiClient, this.last});
  final ApiClient apiClient;
  final double? last;

  @override
  State<_WeightSheet> createState() => _WeightSheetState();
}

class _WeightSheetState extends State<_WeightSheet> {
  late final _field = TextEditingController(
    text: widget.last == null ? '' : fitKg(widget.last!),
  );
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final kg = double.tryParse(_field.text.trim().replaceAll(',', '.'));
    if (kg == null || !kg.isFinite || kg < 20 || kg > 300) {
      setState(() => _error = 'Nhập cân nặng từ 20 đến 300 kg');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.apiClient.saveOnboarding({'weightKg': kg});
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Không lưu được, hãy thử lại');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      20,
      20,
      20,
      20 + MediaQuery.viewInsetsOf(context).bottom,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Cân nặng hôm nay', style: FitText.title22),
        const SizedBox(height: 16),
        TextField(
          key: const ValueKey('weight-field'),
          controller: _field,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: 'Cân nặng (kg)',
            errorText: _error,
          ),
          onSubmitted: (_) => _save(),
        ),
        const SizedBox(height: 16),
        FitButton(
          label: _saving ? 'Đang lưu…' : 'Lưu',
          onPressed: _saving ? null : _save,
        ),
      ],
    ),
  );
}

/// Two-sided recovery map shared by the progress page and the home tab sheet.
class MuscleRecoveryCard extends StatelessWidget {
  const MuscleRecoveryCard(this.muscles, {super.key, this.showLegend = false});

  final List<MuscleActivity> muscles;
  final bool showLegend;

  @override
  Widget build(BuildContext context) {
    final colour = {for (final (k, _, c) in _states) k: c};
    final fills = <MuscleGroup, Color>{
      for (final m in muscles)
        if (colour[m.state] case final c?)
          for (final g in muscleGroupsFor(m.group)) g: c,
    };
    // Each colour is named by the groups wearing it, so the map never relies on colour alone.
    final rows = <(Color, String, List<String>)>[
      for (final (key, label, color) in [
        ..._states,
        ('ChuaTap', 'Chưa ghi nhận', _untrained),
      ])
        if ([
              for (final m in muscles)
                if (m.state == key)
                  m.secondaryOnly ? '${m.group} (phụ)' : m.group,
            ]
            case final groups when groups.isNotEmpty)
          (color, label, groups),
    ];
    return FitCard(
      key: const ValueKey('recovery'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    BodyMapImage(
                      fills: fills,
                      side: BodySide.front,
                      height: 180,
                    ),
                    const SizedBox(height: 6),
                    Text('Trước', style: FitText.label12),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  children: [
                    BodyMapImage(
                      fills: fills,
                      side: BodySide.back,
                      height: 180,
                    ),
                    const SizedBox(height: 6),
                    Text('Sau', style: FitText.label12),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final (color, label, groups) in rows)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    margin: const EdgeInsets.only(top: 3),
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(text: '$label: ', style: FitText.label12),
                          TextSpan(
                            text: groups.join(', '),
                            style: FitText.body14,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (showLegend) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                for (final (_, label, color) in _states)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(child: Text(label, style: FitText.label12)),
                    ],
                  ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          Text(
            'Tính theo thời gian từ hiệp gần nhất: dưới 48 giờ, 48 đến 96 giờ, trên 96 giờ. '
            'Bài có hướng dẫn tính cả cơ chính và cơ phụ; "(phụ)" là nhóm chỉ được tập với vai trò cơ phụ. '
            'Không đo độ mỏi thật.',
            style: FitText.caption13,
          ),
        ],
      ),
    );
  }
}

/// Weight chart with faint raw weigh-in dots (`kg`) and a bold trend line (`trendKg`).
class _WeightTrendChart extends StatelessWidget {
  const _WeightTrendChart(this.points);

  final List<WeightPoint> points;

  @override
  Widget build(BuildContext context) => Semantics(
    label:
        'Biểu đồ cân nặng từ ${fitShortDate(points.first.date)} đến ${fitShortDate(points.last.date)}, '
        'xu hướng ${fitKg(points.first.trendKg)} kg đến ${fitKg(points.last.trendKg)} kg',
    excludeSemantics: true,
    child: SizedBox(
      height: 116,
      child: CustomPaint(
        painter: _WeightTrendPainter(points),
        size: Size.infinite,
      ),
    ),
  );
}

class _WeightTrendPainter extends CustomPainter {
  _WeightTrendPainter(this.points);

  final List<WeightPoint> points;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    var lo = points.first.kg;
    var hi = points.first.kg;
    for (final p in points) {
      lo = min(lo, min(p.kg, p.trendKg));
      hi = max(hi, max(p.kg, p.trendKg));
    }
    final range = hi - lo == 0 ? 1.0 : hi - lo;
    const padX = 6.0;
    const padY = 10.0;
    double xAt(int i) =>
        padX + (size.width - padX * 2) * i / (points.length - 1);
    double yAt(double v) =>
        size.height - padY - (size.height - padY * 2) * (v - lo) / range;

    final rawPaint = Paint()..color = FitColors.t3.withValues(alpha: 0.35);
    for (var i = 0; i < points.length; i++) {
      canvas.drawCircle(Offset(xAt(i), yAt(points[i].kg)), 3.5, rawPaint);
    }

    final trendPath = Path()..moveTo(xAt(0), yAt(points.first.trendKg));
    for (var i = 1; i < points.length; i++) {
      trendPath.lineTo(xAt(i), yAt(points[i].trendKg));
    }
    canvas.drawPath(
      trendPath,
      Paint()
        ..color = FitColors.accent
        ..strokeWidth = 2.8
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );
    canvas.drawCircle(
      Offset(xAt(points.length - 1), yAt(points.last.trendKg)),
      4,
      Paint()..color = FitColors.accent,
    );
  }

  @override
  bool shouldRepaint(covariant _WeightTrendPainter old) => old.points != points;
}
