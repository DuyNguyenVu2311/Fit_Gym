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

const _states = [
  ('VuaTap', 'Vừa tập', FitColors.plateRed),
  ('DangHoiPhuc', 'Đang hồi phục', FitColors.plateYellow),
  ('SanSang', 'Sẵn sàng', FitColors.plateGreen),
];

class ProgressPage extends StatefulWidget {
  const ProgressPage({super.key, required this.apiClient});
  final ApiClient apiClient;
  @override
  State<ProgressPage> createState() => _ProgressPageState();
}

class _ProgressPageState extends State<ProgressPage> {
  MemberProgress? _week;
  ProgressSummary? _summary;
  List<MuscleActivity> _muscles = [];
  String? _error;
  bool _loading = true;
  List<BodyMetric> _weights = [];
  OnboardingProfile? _profile;

  @override
  void initState() {
    super.initState();
    _load();
    _loadBody();
  }

  // Optional: a failure only hides the weight card.
  Future<void> _loadBody() async {
    try {
      final results = await Future.wait<dynamic>([
        widget.apiClient.loadBodyMetrics(),
        widget.apiClient.loadOnboarding(),
      ]);
      if (mounted) {
        setState(() {
          _weights = results[0] as List<BodyMetric>;
          _profile = results[1] as OnboardingProfile;
        });
      }
    } catch (_) {}
  }

  Future<void> _logWeight() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => OnboardingPage(
          apiClient: widget.apiClient,
          initial: _profile,
          // Height is needed once before a weight can be stored.
          steps: _weights.isEmpty
              ? const ['height', 'weight']
              : const ['weight'],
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
      final results = await Future.wait<dynamic>([
        widget.apiClient.loadProgress('week'),
        widget.apiClient.loadProgressSummary(weeks: 8),
        widget.apiClient.loadMuscleActivity(days: 7),
      ]);
      if (mounted) {
        setState(() {
          _week = results[0] as MemberProgress;
          _summary = results[1] as ProgressSummary;
          _muscles = results[2] as List<MuscleActivity>;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Không tải được tiến bộ, hãy thử lại');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return FitEmptyState(
        icon: LucideIcons300.cloudOff,
        message: _error!,
        onAction: _load,
      );
    }
    final summary = _summary!;
    final total = summary.weeks.fold<double>(0, (v, x) => v + x.volumeKg);
    final fills = <MuscleGroup, Color>{
      for (final m in _muscles)
        for (final g in muscleGroupsFor(m.group))
          g: _states.firstWhere((s) => s.$1 == m.state).$3,
    };
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        children: [
          Text('Tiến bộ', style: FitText.title28),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _stat(
                  '${_week!.completed}/${_week!.target}',
                  'buổi tuần này',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _stat('${fitNumber(total)} kg', 'khối lượng 8 tuần'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const FitSectionTitle('Khối lượng theo tuần'),
          FitCard(child: _bars(summary.weeks)),
          if (_profile != null) ...[
            const SizedBox(height: 20),
            const FitSectionTitle('Cân nặng'),
            _weightCard(),
          ],
          const SizedBox(height: 20),
          const FitSectionTitle('Hồi phục nhóm cơ'),
          FitCard(
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    BodyFigure(fills: fills, side: BodySide.front, height: 180),
                    BodyFigure(fills: fills, side: BodySide.back, height: 180),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 16,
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
                          Text(label, style: FitText.label12),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Tính theo thời gian từ hiệp gần nhất (dưới 48 giờ, 48 đến 96 giờ, trên 96 giờ), không đo độ mỏi thật.',
                  style: FitText.caption13,
                ),
              ],
            ),
          ),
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

  Widget _weightCard() {
    final latest = _weights.lastOrNull;
    final first = _weights.firstOrNull;
    final change = latest == null || _weights.length < 2
        ? null
        : latest.weightKg - first!.weightKg;
    final target = _profile?.answers['targetWeightKg'] as num?;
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
                if (target != null) 'Mục tiêu ${fitKg(target.toDouble())} kg',
              ].join(' · '),
              style: FitText.caption13,
            ),
          ],
          if (_weights.length >= 2) ...[
            const SizedBox(height: 12),
            FitTrendLine([for (final w in _weights) w.weightKg]),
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

  Widget _bars(List<WeekVolume> weeks) {
    final top = weeks.fold<double>(
      0,
      (v, x) => x.volumeKg > v ? x.volumeKg : v,
    );
    if (top == 0) {
      return Text(
        'Chưa có hiệp nào dùng tạ trong 8 tuần',
        style: FitText.body14,
      );
    }
    return SizedBox(
      height: 130,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final (i, w) in weeks.indexed)
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Container(
                    height: (96 * w.volumeKg / top).clamp(3, 96).toDouble(),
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
        ],
      ),
    );
  }

  Widget _record(ExerciseRecord r) => InkWell(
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
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r.name, style: FitText.body15),
                Text(fitDate(r.date), style: FitText.label12),
              ],
            ),
          ),
          Text(
            r.bestSeconds != null
                ? '${r.bestSeconds} giây'
                : r.bestWeightKg != null
                ? '${fitKg(r.bestWeightKg!)} kg'
                : '${r.bestReps ?? 0} lần',
            style: FitText.number(22),
          ),
        ],
      ),
    ),
  );

  Widget _stat(String value, String label) => FitCard(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(value, maxLines: 1, style: FitText.number(30)),
        ),
        Text(label, style: FitText.caption13),
      ],
    ),
  );
}
