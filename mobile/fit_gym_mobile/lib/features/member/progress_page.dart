import 'dart:math';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/network/api_client.dart';
import '../../core/ui/body_figure.dart' hide BodyFigure;
import '../../core/ui/body_map_image.dart';
import '../../core/ui/fit_art.dart';
import '../../core/ui/fit_art_scenes.dart';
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

// High-contrast, deuteranopia-safe athletic recovery ramp (Crimson -> Amber -> Sky Blue):
// Red = fatigued (< 48h), Amber = recovering (48-96h), Cool Blue = fresh & ready (> 96h).
const _states = [
  ('VuaTap', 'Cần nghỉ ngơi (< 48h)', Color(0xFFDC2626)),
  ('DangHoiPhuc', 'Đang hồi phục (48–96h)', Color(0xFFF59E0B)),
  ('SanSang', 'Sẵn sàng tập (> 96h)', Color(0xFF0284C7)),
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
  const ProgressPage({super.key, required this.apiClient, this.onOpenSchedule});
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
  bool _showEightWeeks = false;
  bool _showMuscleSets = false;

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
    final hasBlock1 =
        _insights?.comparison != null ||
        _insightsError != null ||
        _weights != null ||
        _insights != null ||
        weeks.isNotEmpty ||
        metrics.isNotEmpty;
    final hasBlock2 = _insights?.adherence != null || _planProgressLoaded;
    final hasRecoveryMap =
        (_insights != null &&
            (_insights!.muscleRecovery.isNotEmpty || _muscles != null)) ||
        _muscles != null;
    final showCheckInReminder =
        _insights?.dailyCheckIn != null && !_insights!.dailyCheckIn!.checkedIn;
    final blocks = [
      const SizedBox(height: 4),
      // Block 1: 7 ngày gần nhất so với 7 ngày trước (+ check-in reminder, weight, expandable 8 weeks)
      if (hasBlock1) ...[
        const FitSectionTitle('7 ngày gần nhất so với 7 ngày trước'),
        if (_insights?.comparison != null) ...[
          _sevenDayComparisonCard(_insights!.comparison!),
          const SizedBox(height: 12),
        ] else if (_insightsError != null) ...[
          FitCard(
            child: FitEmptyState(
              icon: LucideIcons300.cloudOff,
              message: _insightsError!,
              onAction: _loadInsights,
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (showCheckInReminder) ...[
          FitCard(
            key: const ValueKey('progress-checkin-reminder'),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Chưa check-in nghỉ ngơi hôm nay',
                    style: FitText.body14,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 44),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: _openRecoveryCheckIn,
                  child: const Text('Check-in'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (_weights != null || _insights != null) ...[
          _weightCard(),
          const SizedBox(height: 8),
        ],
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: const ValueKey('toggle-8-weeks'),
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 44),
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            onPressed: () => setState(() => _showEightWeeks = !_showEightWeeks),
            icon: Icon(
              _showEightWeeks
                  ? LucideIcons300.chevronUp
                  : LucideIcons300.chevronDown,
              size: 16,
            ),
            label: Text(_showEightWeeks ? 'Ẩn 8 tuần' : 'Xem 8 tuần'),
          ),
        ),
        if (_showEightWeeks) ...[
          const SizedBox(height: 8),
          _subHeader(
            'Tập đều',
            _infoButton(
              'Tập đều',
              _week!.target > 0
                  ? 'Ô đậm là tuần đạt mục tiêu ${_week!.target} buổi. Viền xanh là tuần này. Tuần ít buổi không tính là thất bại.'
                  : 'Đặt số buổi mục tiêu mỗi tuần để theo dõi nhịp tập ổn định.',
            ),
          ),
          _consistency(weeks),
          const SizedBox(height: 12),
          _subHeader(
            '8 tuần gần nhất',
            _infoButton(
              '8 tuần gần nhất',
              'Cột xanh là tuần này. Chạm vào từng cột để xem số buổi và tổng khối lượng hoặc số lần không tạ của tuần đó.',
            ),
          ),
          FitCard(child: _chart(weeks, metrics, metric)),
        ],
      ],
      // Block 2: Bám kế hoạch (gộp adherence + Theo kế hoạch, tên kế hoạch hiện 1 lần)
      if (hasBlock2) ...[
        const SizedBox(height: 20),
        const FitSectionTitle('Bám kế hoạch'),
        FitEntrance(
          child: _mergedPlanCard(_insights?.adherence, _planProgress),
        ),
      ],
      // Block 3: Hồi phục nhóm cơ (+ tóm tắt Check-in nghỉ ngơi + mở rộng Sets theo nhóm cơ)
      if (hasRecoveryMap) ...[
        const SizedBox(height: 20),
        const FitSectionTitle('Hồi phục nhóm cơ'),
        if (_insights?.advice != null &&
            (_insights!.advice!.shouldRest ||
                _insights!.advice!.reduceLoad)) ...[
          _adviceBanner(_insights!.advice!),
          const SizedBox(height: 10),
        ],
        MuscleRecoveryCard(
          _insights != null && _insights!.muscleRecovery.isNotEmpty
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
          showLegend: _insights != null,
        ),
        if (_insights != null) ...[
          const SizedBox(height: 12),
          _recoveryCheckInCard(_insights!.recovery),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const ValueKey('toggle-muscle-sets'),
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 44),
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              onPressed: () =>
                  setState(() => _showMuscleSets = !_showMuscleSets),
              icon: Icon(
                _showMuscleSets
                    ? LucideIcons300.chevronUp
                    : LucideIcons300.chevronDown,
                size: 16,
              ),
              label: Text(
                _showMuscleSets
                    ? 'Ẩn Sets theo nhóm cơ'
                    : 'Xem Sets theo nhóm cơ',
              ),
            ),
          ),
          if (_showMuscleSets) ...[
            const SizedBox(height: 8),
            _muscleSetsCard(_insights!.muscleSets),
          ],
        ],
      ],
      // Block 4: Kỷ lục và lỗi động tác AI
      const SizedBox(height: 20),
      const FitSectionTitle('Kỷ lục và lỗi động tác AI'),
      FitCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _subHeader(
              'Kỷ lục cá nhân',
              _infoButton(
                'Kỷ lục cá nhân',
                'Chạm vào một bài tập để xem đủ 3 loại PR (nặng nhất, 1RM ước tính Brzycki cho hiệp tối đa 10 Reps, hiệp nhiều kg nhất). Bài tay không chỉ theo dõi bằng Reps.',
              ),
            ),
            if (summary.records.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'Ghi hiệp trong buổi tập để xem kỷ lục ở đây',
                  style: FitText.body14,
                ),
              )
            else
              for (final (i, r) in summary.records.indexed) ...[
                if (i > 0) const Divider(height: 1),
                _record(r),
              ],
          ],
        ),
      ),
      if (_insights != null) ...[
        const SizedBox(height: 12),
        _aiFaultsCard(_insights!.aiFaults),
      ],
    ];
    return RefreshIndicator(
      onRefresh: () => Future.wait([_load(), _loadBody()]),
      child: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          const FitHero(
            title: 'Tiến bộ',
            subtitle: 'Buổi tập, cân nặng, kỷ lục',
            scene: pulseHero,
          ),
          for (final block in blocks)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: block,
            ),
        ],
      ),
    );
  }

  Widget _sevenDayComparisonCard(SevenDayComparison c) {
    Widget metricRow(String title, ComparisonMetric m, String unit) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              Text(title, style: FitText.body14),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (m.current case final now?)
                    FitCountUp(
                      now,
                      format: (v) => '${fmtNumber(v)} $unit',
                      style: FitText.section15,
                    )
                  else
                    Text('—', style: FitText.section15),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: FitStatusChip(
                      m.hasEnoughData ? m.label : 'Chưa đủ dữ liệu',
                      tone: m.hasEnoughData
                          ? ((m.delta ?? 0) >= 0 ? FitTone.ok : FitTone.warn)
                          : FitTone.off,
                    ),
                  ),
                ],
              ),
            ],
          ),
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

  Widget _subHeader(String title, [Widget? trailing]) => Row(
    children: [
      Expanded(child: Text(title, style: FitText.section15)),
      ?trailing,
    ],
  );

  Widget _mergedPlanCard(PlanAdherence? adherence, PlanProgress? plan) {
    if (_planProgressLoaded && adherence == null) {
      return _planProgressCard(plan);
    }
    if (!_planProgressLoaded && adherence != null) {
      return _adherenceCard(adherence);
    }
    if (plan == null && (adherence == null || !adherence.hasActivePlan)) {
      return _planProgressCard(null);
    }
    final completedWeeks =
        adherence?.weeks.where((w) => !w.skippedDueToFreeze).toList() ??
        const <PlanAdherenceWeek>[];
    final planName =
        plan?.planName ?? adherence?.planName ?? 'Kế hoạch đang áp dụng';
    return FitCard(
      key: const Key('plan-progress'),
      child: Column(
        key: const ValueKey('progress-adherence'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  planName,
                  style: FitText.section15,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              if (plan != null)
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
              if (completedWeeks.isNotEmpty && adherence != null) ...[
                const SizedBox(width: 6),
                FitStatusChip(
                  '${adherence.overallPercent.round()}%',
                  tone: adherence.overallPercent >= 70
                      ? FitTone.ok
                      : FitTone.warn,
                ),
              ],
            ],
          ),
          if (plan != null) ...[
            const SizedBox(height: 14),
            _planProgressBody(plan),
          ],
          if (adherence != null && adherence.hasActivePlan) ...[
            const Divider(height: 22),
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
                    child: Text(
                      'Tuần ${w.weekStart}',
                      style: FitText.caption13,
                    ),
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
              _newPlanPrompt(),
            ],
          ],
        ],
      ),
    );
  }

  Widget _newPlanPrompt() => Container(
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
  );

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
            _newPlanPrompt(),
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
        const Icon(
          LucideIcons300.triangleAlert,
          size: 18,
          color: FitColors.warn,
        ),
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

  Widget _infoButton(String title, String body) => SizedBox(
    width: 48,
    height: 48,
    child: IconButton(
      tooltip: 'Giải thích $title',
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
  );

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
          _planProgressBody(plan),
        ],
      ),
    );
  }

  Widget _planProgressBody(PlanProgress plan) {
    final planned = plan.thisWeek.planned;
    final completed = plan.thisWeek.completed;
    final missed = plan.thisWeek.missed;
    final ratio = planned > 0 ? completed / planned : 0.0;
    final recentTiles = <(String, int)>[
      ('Ngày check-in cửa', plan.last4Weeks.checkInDays),
      ('Ngày có ghi hiệp', plan.last4Weeks.trainedDays),
      ('Ngày vào không ghi hiệp', plan.last4Weeks.checkInWithoutTraining),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
                        Flexible(child: Text(item.$1, style: FitText.body14)),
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
                        borderRadius: BorderRadius.circular(FitRadius.control),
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
                          Text(item.$1, style: FitText.label12),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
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
          Text(
            nextText,
            style: FitText.caption13.copyWith(color: FitColors.t1),
          ),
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
    final prevVal = weeks.length >= 2
        ? metric.of(weeks[weeks.length - 2])
        : 0.0;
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
              child: FitCountUp(
                nowVal,
                format: metric.format,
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
            child: FitSeen(
              builder: (context, seen) => Row(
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
                            // The first time the bars rise one after another; switching
                            // the measure moves them almost together.
                            FitRun(
                              to: !seen
                                  ? 0
                                  : top == 0
                                  ? 3
                                  // 80 px leaves room for both labels at 1.5× text in the 150 px row.
                                  : (80 * metric.of(w) / top)
                                        .clamp(3, 80)
                                        .toDouble(),
                              delay: _metric == null
                                  ? 0.28 + i * 0.06
                                  : i * 0.02,
                              builder: (context, height, _) => Container(
                                height: height,
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: i == weeks.length - 1
                                      ? FitColors.accent
                                      : FitColors.t1,
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(4),
                                  ),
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
            ('Giờ ngủ', _tileText('${fmtNumber(recovery.sleepHours)} giờ')),
            ('Năng lượng', _tileText('${recovery.energy}/5')),
            ('Đau cơ', _tileText('${recovery.soreness}/5')),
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
    final active = sets.where((s) => s.thisWeek > 0 || s.lastWeek > 0).toList()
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
          _subHeader(
            'Sets theo nhóm cơ',
            _infoButton(
              'Sets theo nhóm cơ',
              'So sánh số Sets tuần này với tuần trước theo từng nhóm cơ. Nhóm cơ phụ tính 0,5 Sets theo preprint Pelland 2025.',
            ),
          ),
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
              child: FitSeen(
                builder: (context, seen) => Column(
                  children: [
                    for (final (i, s) in active.indexed) ...[
                      if (i > 0) const SizedBox(height: 10),
                      _muscleSetBarRow(s, maxSets, i, seen),
                    ],
                  ],
                ),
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

  Widget _muscleSetBarRow(
    MuscleWeekSets s,
    double maxSets,
    int lane,
    bool seen,
  ) {
    Widget run(double seconds, Widget bar) => FitRun(
      to: seen ? 1 : 0,
      delay: 0.3 + lane * 0.06,
      seconds: seconds,
      curve: const Cubic(0.5, 0, 0.2, 1),
      builder: (context, p, bar) => Transform.scale(
        scaleX: p,
        alignment: Alignment.centerLeft,
        child: bar,
      ),
      child: bar,
    );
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
              FitCountUp(
                seen ? s.thisWeek : 0,
                delay: 0.3 + lane * 0.06,
                seconds: 0.6,
                format: (v) => '${fmtNumber(v)} Sets',
                style: FitText.number(17, color: FitColors.accent),
              ),
              const SizedBox(width: 6),
              Text('/ ${fmtNumber(s.lastWeek)}', style: FitText.label12),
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
                    child: run(
                      0.6,
                      Container(
                        height: 7,
                        width: s.thisWeek > 0 ? max(6, w * thisRatio) : 0,
                        decoration: BoxDecoration(
                          color: FitColors.accent,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 3),
                  run(
                    0.8,
                    Container(
                      height: 4,
                      width: s.lastWeek > 0 ? max(6, w * lastRatio) : 0,
                      decoration: BoxDecoration(
                        color: FitColors.line,
                        borderRadius: BorderRadius.circular(2),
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
          Text('Lỗi AI theo tuần', style: FitText.section15),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: Text('$latestTotal Reps lỗi', style: FitText.number(26)),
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
                    child: Text(
                      entry.key,
                      style: FitText.body14.copyWith(color: FitColors.t1),
                    ),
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
    final latestWeight =
        weights.lastOrNull?.weightKg ?? trendPoints.lastOrNull?.kg;
    final latestDate = weights.lastOrNull?.date ?? trendPoints.lastOrNull?.date;
    final firstWeight =
        weights.firstOrNull?.weightKg ?? trendPoints.firstOrNull?.kg;
    final firstDate =
        weights.firstOrNull?.date ?? trendPoints.firstOrNull?.date;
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
          _subHeader(
            'Cân nặng',
            _infoButton(
              'Cân nặng',
              'Chấm mờ là số đo từng ngày, đường xanh là xu hướng làm mượt. Không đánh giá tăng giảm theo một ngày đơn lẻ.',
            ),
          ),
          if (latestWeight == null)
            Text('Chưa ghi cân nặng', style: FitText.body14)
          else ...[
            FitCountUp(
              latestWeight,
              from: firstWeight!,
              delay: 0.5,
              seconds: 1,
              format: (v) => '${fitKg(v)} kg',
              style: FitText.number(34),
            ),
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

  Widget _tileText(String value) => Text(value, style: FitText.number(20));

  /// Runs up while the medal is still swinging.
  Widget _tileCount(num? value, String unit) => value == null
      ? _tileText('—')
      : FitCountUp(
          value,
          delay: 0.7,
          seconds: 0.6,
          format: (v) => '${fitKg(v)} $unit',
          style: FitText.number(20),
        );

  Widget _tileGroup(List<(String, Widget)> items) => LayoutBuilder(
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

  Widget _prTile(String label, Widget value) => Container(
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
          child: value,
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
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const FitArt(medalScene, seconds: 1.6),
              const SizedBox(height: 16),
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
                  ('Nặng nhất', _tileCount(r.heaviestKg, 'kg')),
                  ('1RM ước tính', _tileCount(r.estimated1RmKg, 'kg')),
                  ('Hiệp nhiều kg nhất', _tileCount(r.bestSetVolumeKg, 'kg')),
                ]),
                const SizedBox(height: 10),
                Text(
                  '1RM ước tính theo công thức Brzycki (hiệp tối đa 10 Reps, bỏ hiệp khởi động)',
                  style: FitText.label12,
                ),
              ] else
                _tileGroup([
                  (
                    'Nhiều Reps nhất',
                    _tileCount(r.mostReps ?? r.bestReps ?? 0, 'Reps'),
                  ),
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
    return Semantics(
      button: true,
      child: InkWell(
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
  const _WeightSheet({required this.apiClient, required this.last});
  final ApiClient apiClient;
  final double last;

  @override
  State<_WeightSheet> createState() => _WeightSheetState();
}

class _WeightSheetState extends State<_WeightSheet> {
  late final _field = TextEditingController(text: fitKg(widget.last));
  late final _dial = scaleScene(widget.last);
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  /// The weight typed, or null while it is not one the server would take.
  double? get _kg {
    final kg = double.tryParse(_field.text.trim().replaceAll(',', '.'));
    return kg == null || !kg.isFinite || kg < 20 || kg > 300 ? null : kg;
  }

  Future<void> _save() async {
    if (_saving) return;
    final kg = _kg;
    if (kg == null) {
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
  Widget build(BuildContext context) => SingleChildScrollView(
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
        ListenableBuilder(
          listenable: _field,
          builder: (context, _) => FitArt(
            _dial,
            seconds: 1.4,
            value: _kg ?? widget.last,
            valueSeconds: 0.4,
            valueCurve: Curves.easeOutBack,
          ),
        ),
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
          FitSeen(builder: (context, seen) => _RecoveryMaps(fills, play: seen)),
          const SizedBox(height: 12),
          for (final (color, label, groups) in rows)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 6),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(FitRadius.control),
                border: Border.all(color: color.withValues(alpha: 0.25)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    margin: const EdgeInsets.only(top: 4),
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: FitText.label12.copyWith(
                            color: color,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          groups.join(', '),
                          style: FitText.body14.copyWith(
                            color: FitColors.t1,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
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

/// Both sides of the body: a line scans down and each muscle lights up as it passes.
class _RecoveryMaps extends StatefulWidget {
  const _RecoveryMaps(this.fills, {required this.play});

  final Map<MuscleGroup, Color> fills;
  final bool play;

  @override
  State<_RecoveryMaps> createState() => _RecoveryMapsState();
}

class _RecoveryMapsState extends State<_RecoveryMaps>
    with SingleTickerProviderStateMixin {
  static const _height = 180.0, _seconds = 1.7;

  /// Second at which the line reaches each group.
  static const _at = {
    MuscleGroup.shoulders: 0.55,
    MuscleGroup.chest: 0.6,
    MuscleGroup.back: 0.66,
    MuscleGroup.triceps: 0.68,
    MuscleGroup.biceps: 0.7,
    MuscleGroup.abs: 0.76,
    MuscleGroup.glutes: 0.85,
    MuscleGroup.quads: 0.92,
    MuscleGroup.hamstrings: 1.0,
    MuscleGroup.calves: 1.12,
  };

  late final _run = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: (_seconds * 1000).round()),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _start();
  }

  @override
  void didUpdateWidget(_RecoveryMaps old) {
    super.didUpdateWidget(old);
    _start();
  }

  void _start() {
    if (MediaQuery.disableAnimationsOf(context)) {
      _run.value = 1;
    } else if (widget.play && _run.isDismissed) {
      _run.forward();
    }
  }

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  Animation<double> _light(MuscleGroup group) {
    final at = _at[group] ?? 0.6;
    return _run.drive(
      CurveTween(
        curve: Interval(
          at / _seconds,
          (at + 0.55) / _seconds,
          curve: const _Flicker(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Row(
        children: [
          for (final (side, label) in const [
            (BodySide.front, 'Trước'),
            (BodySide.back, 'Sau'),
          ])
            Expanded(
              child: Column(
                children: [
                  BodyMapImage(
                    fills: widget.fills,
                    side: side,
                    height: _height,
                    light: _light,
                  ),
                  const SizedBox(height: 6),
                  Text(label, style: FitText.label12),
                ],
              ),
            ),
        ],
      ),
      Positioned(
        left: 0,
        right: 0,
        top: 0,
        height: _height,
        child: IgnorePointer(
          child: AnimatedBuilder(
            animation: _run,
            builder: (context, _) {
              final p = ((_run.value * _seconds - 0.3) / 1.1).clamp(0.0, 1.0);
              return Align(
                alignment: Alignment(0, 2 * p - 1),
                child: Container(
                  height: 2,
                  color: FitColors.volt.withValues(
                    alpha: artKeys(p, [(0, 0), (0.08, 1), (0.92, 1), (1, 0)]),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    ],
  );
}

/// Lights up, dips, lights up again.
class _Flicker extends Curve {
  const _Flicker();

  @override
  double transformInternal(double t) =>
      artKeys(t, const [(0, 0), (0.33, 1), (0.67, 0.5), (1, 1)]);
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
      // A new weigh-in draws the line again.
      child: FitSeen(
        builder: (context, seen) => FitRun(
          key: ValueKey(
            Object.hashAll([for (final p in points) (p.date, p.kg)]),
          ),
          to: seen ? 1.9 : 0,
          seconds: 1.9,
          curve: Curves.linear,
          builder: (context, t, _) => CustomPaint(
            painter: _WeightTrendPainter(points, t),
            size: Size.infinite,
          ),
        ),
      ),
    ),
  );
}

class _WeightTrendPainter extends CustomPainter {
  _WeightTrendPainter(this.points, this.t);

  final List<WeightPoint> points;

  /// Seconds since the drawing started; 1.9 is the finished chart.
  final double t;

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

    for (var i = 0; i < points.length; i++) {
      final shown = artStep(t, 0.4 * i / points.length, 0.3);
      canvas.drawCircle(
        Offset(xAt(i), yAt(points[i].kg)),
        3.5,
        Paint()..color = FitColors.t3.withValues(alpha: 0.35 * shown),
      );
    }

    final trendPath = Path()..moveTo(xAt(0), yAt(points.first.trendKg));
    for (var i = 1; i < points.length; i++) {
      trendPath.lineTo(xAt(i), yAt(points[i].trendKg));
    }
    final dot = artKeys(((t - 1.5) / 0.4).clamp(0, 1), [
      (0, 4),
      (0.5, 7),
      (1, 4),
    ]);
    artTrace(
      canvas,
      trendPath,
      artStep(t, 0.5, 1, Curves.easeInOutQuad),
      artStroke(FitColors.accent, 2.8),
      onTip: (tip) => canvas.drawCircle(tip, dot, artFill(FitColors.accent)),
    );
  }

  @override
  bool shouldRepaint(covariant _WeightTrendPainter old) =>
      old.points != points || old.t != t;
}
