import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/network/api_client.dart';
import '../../core/ui/body_figure.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import '../../core/ui/muscle_groups.dart';
import '../member/member_models.dart';
import '../member/notifications_page.dart';
import '../member/plan_models.dart';
import '../member/plan_preview_page.dart';
import '../member/renewal_page.dart';
import '../onboarding/onboarding_models.dart';
import '../onboarding/onboarding_page.dart';
import '../workout/workout_log_page.dart';
import 'check_in_sheet.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({
    super.key,
    required this.apiClient,
    required this.onOpenSchedule,
  });

  final ApiClient apiClient;
  final VoidCallback onOpenSchedule;

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  MemberDashboardData? _data;
  MemberPlan? _plan;
  List<MemberSession> _sessions = const [];
  String? _error;
  bool _loading = true;
  OnboardingProfile? _onboarding;
  bool _inviteClosed = false;

  DateTime get _today => DateUtils.dateOnly(DateTime.now());
  DateTime get _weekStart =>
      _today.subtract(Duration(days: _today.weekday - 1));

  @override
  void initState() {
    super.initState();
    _load();
    _loadOnboarding();
  }

  // Optional: a failure only hides the invite card.
  Future<void> _loadOnboarding() async {
    try {
      final profile = await widget.apiClient.loadOnboarding();
      if (mounted) setState(() => _onboarding = profile);
    } catch (_) {}
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait<dynamic>([
        widget.apiClient.loadDashboard(),
        widget.apiClient.loadCurrentPlan(),
        widget.apiClient.loadSessions(
          _weekStart,
          _weekStart.add(const Duration(days: 13)),
        ),
      ]);
      if (!mounted) return;
      setState(() {
        _data = results[0] as MemberDashboardData;
        _plan = results[1] as MemberPlan?;
        _sessions = results[2] as List<MemberSession>;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Không tải được dữ liệu, hãy thử lại');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _push(Widget page) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => page));
    if (mounted) await _load();
  }

  List<PlanExercise> _exercisesFor(DateTime day) =>
      _plan?.exercises.where((x) => x.weekday == day.weekday).toList() ??
      const [];

  Set<MuscleGroup> _groupsFor(List<PlanExercise> exercises) => {
    for (final x in exercises) ...muscleGroupsFor(x.group),
  };

  String _titleFor(List<PlanExercise> exercises) {
    final names = <String>[];
    for (final x in exercises) {
      if (!names.contains(x.group)) names.add(x.group);
    }
    return names.isEmpty ? 'Buổi tập' : names.join(', ');
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _data == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _data == null) {
      return FitEmptyState(
        icon: LucideIcons300.cloudOff,
        message: _error!,
        actionLabel: 'Thử lại',
        onAction: _load,
      );
    }
    final today = _today;
    final todaySession = _sessions
        .where((x) => DateUtils.isSameDay(x.date, today))
        .firstOrNull;
    final weekEnd = _weekStart.add(const Duration(days: 7));
    final weekSessions = _sessions
        .where((x) => !x.date.isBefore(_weekStart) && x.date.isBefore(weekEnd))
        .toList();
    final upcoming = _sessions
        .where((x) => x.date.isAfter(today))
        .take(2)
        .toList();

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        children: [
          _header(today),
          const SizedBox(height: 16),
          _membershipCard(),
          if (_invite case final card?) ...[const SizedBox(height: 12), card],
          const SizedBox(height: 16),
          _weekStrip(today),
          const SizedBox(height: 16),
          _todayCard(todaySession, upcoming),
          if (_plan != null) ...[
            const SizedBox(height: 12),
            _weekProgress(weekSessions),
          ],
          if (upcoming.isNotEmpty) ...[
            const SizedBox(height: 24),
            const FitSectionTitle('Sắp tới'),
            FitCard(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  for (final (i, s) in upcoming.indexed) ...[
                    if (i > 0) const Divider(),
                    _upcomingRow(s),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget? get _invite {
    final p = _onboarding;
    if (p == null || !p.hasProfile || p.missing.isEmpty || _inviteClosed) {
      return null;
    }
    final steps = [
      for (final s in allSteps)
        if (p.missing.contains(s)) s,
    ];
    return FitCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: FitColors.raised,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              LucideIcons300.clipboardList,
              size: 20,
              color: FitColors.accent,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bổ sung hồ sơ để kế hoạch sát hơn',
                  style: FitText.section15,
                ),
                const SizedBox(height: 4),
                Text(
                  'Còn ${steps.length} câu: ${steps.map((s) => stepTitles[s]!.toLowerCase()).join(', ')}',
                  style: FitText.caption13,
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    TextButton(
                      onPressed: () async {
                        final saved = await Navigator.of(context).push<bool>(
                          MaterialPageRoute(
                            builder: (_) => OnboardingPage(
                              apiClient: widget.apiClient,
                              initial: p,
                              steps: steps,
                            ),
                          ),
                        );
                        if (saved == true) await _loadOnboarding();
                      },
                      child: const Text('Bổ sung'),
                    ),
                    TextButton(
                      onPressed: () => setState(() => _inviteClosed = true),
                      child: const Text('Để sau'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _header(DateTime today) => Row(
    children: [
      Expanded(
        child: Text(
          '${fitWeekdayLong(today.weekday)}, ${fitShortDate(today)}',
          style: FitText.title28,
        ),
      ),
      Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: FitColors.card,
          border: Border.all(color: FitColors.line),
          borderRadius: BorderRadius.circular(FitRadius.control),
        ),
        child: IconButton(
          tooltip: 'Thông báo',
          onPressed: () =>
              _push(NotificationsPage(apiClient: widget.apiClient)),
          icon: const Icon(LucideIcons300.bell, size: 20, color: FitColors.t2),
        ),
      ),
    ],
  );

  Widget _membershipCard() {
    final data = _data!;
    final sub = data.subscription;
    if (sub != null) {
      final left = DateUtils.dateOnly(sub.endDate).difference(_today).inDays;
      return FitCard(
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(sub.packageName, style: FitText.section15),
                  const SizedBox(height: 2),
                  Text(
                    'Còn $left ngày · đến ${fitDate(sub.endDate)}',
                    style: FitText.caption13,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 148,
              child: FitButton(
                label: 'Mã vào cửa',
                icon: LucideIcons300.qrCode,
                kind: FitButtonKind.dark,
                onPressed: () => showCheckInSheet(context, widget.apiClient),
              ),
            ),
          ],
        ),
      );
    }
    final pending = data.payments.any((p) => p.status == 'ChoThanhToan');
    final status = pending
        ? 'Chờ nhân viên xác nhận thanh toán'
        : data.subscriptions.isEmpty
        ? 'Chưa có gói tập'
        : 'Gói tập đã hết hạn';
    return FitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(status, style: FitText.section15),
          const SizedBox(height: 2),
          Text(
            'Cần gói tập còn hiệu lực để lấy mã vào cửa',
            style: FitText.caption13,
          ),
          const SizedBox(height: 12),
          FitButton(
            label: 'Gia hạn gói',
            onPressed: () => _push(RenewalPage(apiClient: widget.apiClient)),
          ),
        ],
      ),
    );
  }

  Widget _weekStrip(DateTime today) => Row(
    children: [
      for (var i = 0; i < 7; i++)
        Expanded(child: _dayTile(_weekStart.add(Duration(days: i)), today)),
    ],
  );

  Widget _dayTile(DateTime day, DateTime today) {
    final isToday = DateUtils.isSameDay(day, today);
    final planned = _sessions.any((x) => DateUtils.isSameDay(x.date, day));
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: InkWell(
        borderRadius: BorderRadius.circular(FitRadius.button),
        onTap: widget.onOpenSchedule,
        child: Container(
          height: 72,
          decoration: BoxDecoration(
            color: isToday ? FitColors.t1 : null,
            borderRadius: BorderRadius.circular(FitRadius.button),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                fitWeekdayShort(day.weekday),
                style: FitText.label12.copyWith(
                  color: isToday ? FitColors.onDarkMuted : FitColors.t3,
                ),
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${day.day}',
                  maxLines: 1,
                  style: FitText.number(
                    22,
                    color: isToday ? Colors.white : FitColors.t1,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Container(
                width: 8,
                height: 12,
                decoration: BoxDecoration(
                  color: !planned
                      ? Colors.transparent
                      : isToday
                      ? FitColors.accent
                      : FitColors.plateOff,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _todayCard(MemberSession? session, List<MemberSession> upcoming) {
    if (_plan == null) {
      return FitCard(
        child: FitEmptyState(
          icon: LucideIcons300.calendarPlus,
          message:
              'Chưa có kế hoạch tập. Đề xuất kế hoạch theo mục tiêu của bạn',
          actionLabel: 'Đề xuất kế hoạch',
          onAction: () => _push(PlanPreviewPage(apiClient: widget.apiClient)),
        ),
      );
    }
    if (session == null) {
      final next = upcoming.firstOrNull;
      return FitCard(
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Hôm nay nghỉ', style: FitText.title22),
                  const SizedBox(height: 4),
                  Text(
                    next == null
                        ? 'Chưa có buổi tập nào sắp tới'
                        : 'Buổi tiếp theo: ${fitWeekdayLong(next.date.weekday)}, ${fitShortDate(next.date)}',
                    style: FitText.caption13,
                  ),
                ],
              ),
            ),
            const Icon(LucideIcons300.moon, size: 24, color: FitColors.t3),
          ],
        ),
      );
    }
    final exercises = _exercisesFor(session.date);
    final groups = _groupsFor(exercises);
    final sets = exercises.fold<int>(0, (sum, x) => sum + x.sets);
    final first = exercises.firstOrNull;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: FitColors.t1,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      session.completed
                          ? 'Đã tập xong hôm nay'
                          : 'Buổi hôm nay',
                      style: FitText.caption13.copyWith(
                        color: FitColors.onDarkMuted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _titleFor(exercises),
                      style: FitText.title28.copyWith(color: Colors.white),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 16,
                      runSpacing: 4,
                      children: [
                        _fact('${exercises.length}', 'bài'),
                        _fact('$sets', 'hiệp'),
                        _fact('${session.minutes}', 'phút'),
                      ],
                    ),
                    if (first != null) ...[
                      const SizedBox(height: 14),
                      Text(
                        'Bài đầu tiên',
                        style: FitText.label12.copyWith(
                          color: FitColors.onDarkFaint,
                        ),
                      ),
                      Text(
                        '${first.name} · ${first.sets} × ${first.reps}',
                        style: FitText.body15.copyWith(color: Colors.white),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              BodyFigure(
                fills: highlight(groups, FitColors.plateRed),
                side: preferredSide(groups),
                height: 160,
                base: const Color(0xFF3A3833),
                empty: const Color(0xFF4A4741),
              ),
            ],
          ),
          if (!session.completed) ...[
            const SizedBox(height: 16),
            FitButton(
              label: 'Bắt đầu buổi tập',
              icon: LucideIcons300.play,
              onPressed: () => _push(
                WorkoutLogPage(
                  apiClient: widget.apiClient,
                  sessionId: session.id,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // Number and unit as one text run so the pair reads (and is found) as "3 bài".
  Widget _fact(String value, String unit) => Text.rich(
    TextSpan(
      children: [
        TextSpan(
          text: value,
          style: FitText.number(26, color: Colors.white),
        ),
        TextSpan(
          text: ' $unit',
          style: FitText.caption13.copyWith(color: FitColors.onDarkMuted),
        ),
      ],
    ),
  );

  Widget _weekProgress(List<MemberSession> week) {
    final done = week.where((x) => x.completed).length;
    return FitCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Tuần này', style: FitText.label12),
                const SizedBox(height: 2),
                Text(
                  '$done trên ${week.length} buổi',
                  style: FitText.section15,
                ),
              ],
            ),
          ),
          PlateRow(total: week.length, done: done, size: PlateSize.large),
        ],
      ),
    );
  }

  Widget _upcomingRow(MemberSession s) {
    final exercises = _exercisesFor(s.date);
    return InkWell(
      onTap: widget.onOpenSchedule,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            SizedBox(
              width: 36,
              child: Column(
                children: [
                  Text(fitWeekdayShort(s.date.weekday), style: FitText.label12),
                  Text('${s.date.day}', style: FitText.number(20)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_titleFor(exercises), style: FitText.body15),
                  Text(
                    '${exercises.length} bài · ${s.minutes} phút',
                    style: FitText.label12,
                  ),
                ],
              ),
            ),
            const Icon(
              LucideIcons300.chevronRight,
              size: 18,
              color: FitColors.t3,
            ),
          ],
        ),
      ),
    );
  }
}
