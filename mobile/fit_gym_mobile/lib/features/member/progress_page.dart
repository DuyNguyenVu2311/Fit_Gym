import 'dart:math';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/network/api_client.dart';
import '../../core/ui/body_figure.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import '../../core/ui/muscle_groups.dart';
import '../onboarding/onboarding_models.dart';
import '../onboarding/onboarding_page.dart';
import '../workout/workout_models.dart';
import 'exercises_page.dart';
import 'plan_models.dart';

// Recovery is ordinal (recent → recovering → ready), so one hue light→dark. The old red/yellow/green set failed
// the dataviz palette check (red–green ΔE 5.6 under deuteranopia); this ramp passes it against the white card.
const _states = [
  ('VuaTap', 'Cần nghỉ ngơi (vừa chịu tải)', Color(0xFFA82A09)),
  ('DangHoiPhuc', 'Đang hồi phục', Color(0xFFD9603A)),
  ('SanSang', 'Sẵn sàng tập', Color(0xFFE9997B)),
];

/// Groups never trained keep the figure's neutral fill.
const _untrained = Color(0xFFD9D3C7);

// Volume is the sum over every set, so 30 kg × 12 lần reads as 360 kg.
const _kgHint = 'tổng kg × số lần';

enum _Metric {
  kg('Khối lượng nâng', 'kg'),
  reps('Số lần không tạ', 'lần'),
  seconds('Thời gian giữ', 'giây');

  const _Metric(this.label, this.unit);
  final String label, unit;

  double of(WeekVolume w) => switch (this) {
    _Metric.kg => w.volumeKg,
    _Metric.reps => w.reps.toDouble(),
    _Metric.seconds => w.seconds.toDouble(),
  };

  String format(double v) => '${fitNumber(v)} $unit';
}

class ProgressPage extends StatefulWidget {
  const ProgressPage({super.key, required this.apiClient});
  final ApiClient apiClient;
  @override
  State<ProgressPage> createState() => _ProgressPageState();
}

class _ProgressPageState extends State<ProgressPage> {
  MemberProgress? _week;
  ProgressSummary? _summary;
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
      if (saved == true) await _loadBody();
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
    if (saved == true) await _loadBody();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final muscles = _loadMuscles();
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
      await muscles;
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
          const FitSectionTitle('Tập đều'),
          _consistency(weeks),
          if (weeks.isNotEmpty) ...[
            const SizedBox(height: 20),
            const FitSectionTitle('Tuần này so với tuần trước'),
            _thisWeek(weeks),
          ],
          const SizedBox(height: 20),
          const FitSectionTitle('8 tuần gần nhất'),
          FitCard(child: _chart(weeks, metrics, metric)),
          if (_weights != null) ...[
            const SizedBox(height: 20),
            const FitSectionTitle('Cân nặng'),
            _weightCard(),
          ],
          if (_muscles != null) ...[
            const SizedBox(height: 20),
            const FitSectionTitle('Hồi phục nhóm cơ'),
            MuscleRecoveryCard(_muscles!),
          ],
          const SizedBox(height: 20),
          const FitSectionTitle('Kỷ lục cá nhân'),
          FitCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: summary.records.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'Ghi hiệp trong buổi tập để thấy kỷ lục ở đây',
                      style: FitText.body14,
                    ),
                  )
                : Column(
                    children: [
                      for (final (i, r) in summary.records.indexed) ...[
                        if (i > 0) const Divider(),
                        _record(r),
                      ],
                    ],
                  ),
          ),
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
                      style: FitText.number(30),
                    ),
                    Text('buổi hoàn thành tuần này', style: FitText.caption13),
                  ],
                ),
              ),
              if (target > 0)
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('$run', style: FitText.number(30)),
                      Text(
                        'tuần liên tiếp đạt',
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
                                  ? FitColors.t1.withValues(alpha: 0.3)
                                  : FitColors.plateOff,
                              borderRadius: BorderRadius.circular(4),
                              border: i == weeks.length - 1
                                  ? Border.all(
                                      color: FitColors.plateRed,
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
            const SizedBox(height: 8),
            Text(
              [
                if (target > 0)
                  'Ô đậm: tuần đạt $target buổi'
                else
                  'Đặt số buổi mỗi tuần để tính chuỗi',
                'viền đỏ: tuần này',
                if (previous != null) 'tuần trước $previous buổi',
              ].join(' · '),
              style: FitText.caption13,
            ),
          ],
          if (target == 0)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(44, 44),
                ),
                onPressed: _setTarget,
                child: const Text('Đặt mục tiêu'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _thisWeek(List<WeekVolume> weeks) {
    final now = weeks.last;
    final before = weeks.length >= 2 ? weeks[weeks.length - 2] : null;
    final shown = [
      for (final m in _Metric.values)
        if (m.of(now) > 0 || (before != null && m.of(before) > 0)) m,
    ];
    String change(_Metric m) {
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

    return FitCard(
      key: const ValueKey('this-week'),
      child: shown.isEmpty
          ? Text(
              'Tuần này và tuần trước chưa ghi hiệp nào',
              style: FitText.body14,
            )
          : Column(
              children: [
                for (final (i, m) in shown.indexed) ...[
                  if (i > 0) const Divider(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(m.label, style: FitText.body14),
                            if (m == _Metric.kg)
                              Text(_kgHint, style: FitText.caption13),
                          ],
                        ),
                      ),
                      // Both sides loose and pushed apart, so long text wraps instead of overflowing.
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              m.format(m.of(now)),
                              style: FitText.number(22),
                            ),
                            Text(
                              change(m),
                              style: FitText.caption13,
                              textAlign: TextAlign.end,
                            ),
                          ],
                        ),
                      ),
                    ],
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (metrics.length > 1) ...[
          Wrap(
            spacing: 8,
            children: [
              for (final m in metrics)
                ChoiceChip(
                  label: Text(m.label),
                  selected: m == metric,
                  onSelected: (_) => setState(() => _metric = m),
                ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        SizedBox(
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
                              style: FitText.label12,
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
                            // Current week in plate red: accent and t1 are the same ink.
                            color: i == weeks.length - 1
                                ? FitColors.plateRed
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
        const SizedBox(height: 8),
        Text(
          '${metric.label} theo tuần (${metric.unit})'
          '${metric == _Metric.kg ? ' · $_kgHint' : ''}',
          style: FitText.caption13,
        ),
      ],
    );
  }

  Widget _weightCard() {
    final weights = _weights ?? const <BodyMetric>[];
    final latest = weights.lastOrNull;
    final first = weights.firstOrNull;
    final change = latest == null || weights.length < 2
        ? null
        : latest.weightKg - first!.weightKg;
    final t = _profile?.answers['targetWeightKg'];
    final target = t is num ? t : null;
    return FitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (latest == null)
            Text('Chưa ghi cân nặng', style: FitText.body14)
          else ...[
            Text('${fitKg(latest.weightKg)} kg', style: FitText.number(34)),
            Text(
              [
                'Đo ${fitShortDate(latest.date)}',
                if (change != null)
                  '${change > 0
                      ? '+'
                      : change < 0
                      ? '−'
                      : ''}${fitKg(change.abs())} kg so với ${fitShortDate(first!.date)}',
                if (target != null)
                  'Mục tiêu ${fitKg(target.toDouble())} kg, còn ${fitKg((target.toDouble() - latest.weightKg).abs())} kg',
              ].join(' · '),
              style: FitText.caption13,
            ),
          ],
          if (weights.length >= 2) ...[
            const SizedBox(height: 12),
            FitTrendLine([for (final w in weights) w.weightKg]),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(fitShortDate(first!.date), style: FitText.label12),
                Text(fitShortDate(latest!.date), style: FitText.label12),
              ],
            ),
          ],
          const SizedBox(height: 8),
          FitButton(
            label: 'Ghi cân nặng hôm nay',
            kind: FitButtonKind.ghost,
            onPressed: _logWeight,
          ),
        ],
      ),
    );
  }

  Widget _record(ExerciseRecord r) {
    final now = DateTime.now();
    final fresh =
        !r.date.isAfter(now) && now.difference(r.date.toLocal()).inDays < 7;
    return InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) =>
              ExerciseDetailPage(apiClient: widget.apiClient, id: r.exerciseId),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(child: Text(r.name, style: FitText.body15)),
                      if (fresh) ...[
                        const SizedBox(width: 8),
                        const FitStatusChip('Mới'),
                      ],
                    ],
                  ),
                  Text(
                    [
                      fitDate(r.date),
                      if (r.estimated1RmKg != null)
                        '≈ 1RM ${fitKg(r.estimated1RmKg!)} kg (ước tính)',
                    ].join('\n'),
                    style: FitText.label12,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Flexible(
              flex: 2,
              child: Text(
                r.bestSeconds != null
                    ? '${r.bestSeconds} giây'
                    : r.bestWeightKg != null
                    ? '${fitKg(r.bestWeightKg!)} kg × ${r.bestReps ?? 0}'
                    : '${r.bestReps ?? 0} lần',
                style: FitText.number(22),
                textAlign: TextAlign.end,
              ),
            ),
          ],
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
  const MuscleRecoveryCard(this.muscles, {super.key});

  final List<MuscleActivity> muscles;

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
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              BodyFigure(
                fills: fills,
                side: BodySide.front,
                height: 180,
                empty: _untrained,
              ),
              BodyFigure(
                fills: fills,
                side: BodySide.back,
                height: 180,
                empty: _untrained,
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
