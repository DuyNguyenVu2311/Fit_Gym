import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/network/api_client.dart';
import '../../core/ui/body_figure.dart';
import '../../core/ui/exercise_infographic.dart';
import '../../core/ui/fit_effects.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import '../../core/ui/muscle_groups.dart';
import '../face/face_settings_page.dart';
import '../member/history_page.dart';
import '../member/member_models.dart';
import '../member/notifications_page.dart';
import '../member/plan_models.dart';
import '../member/plan_preview_page.dart';
import '../member/progress_models.dart';
import '../member/progress_page.dart';
import '../member/recovery_sheet.dart';
import '../member/renewal_models.dart';
import '../member/renewal_page.dart';
import '../onboarding/onboarding_models.dart';
import '../onboarding/onboarding_page.dart';
import '../organization/organization_brand.dart';
import '../workout/workout_log_page.dart';
import '../workout/workout_models.dart';
import 'check_in_sheet.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({
    super.key,
    required this.apiClient,
    required this.onOpenSchedule,
    this.noticeCount,
    this.onOpenNotices,
  });

  final ApiClient apiClient;
  final VoidCallback onOpenSchedule;

  /// Badge on the bell; hidden when null or 0.
  final int? noticeCount;

  /// Lets the parent refresh the badge after the member reads; defaults to a plain push.
  final Future<void> Function()? onOpenNotices;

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
  OrganizationBrand _brand = OrganizationBrand.fallback;
  List<MemberPackage> _packages = const [];
  ProgressInsights? _insights;

  DateTime get _today => DateUtils.dateOnly(DateTime.now());
  DateTime get _weekStart =>
      _today.subtract(Duration(days: _today.weekday - 1));

  @override
  void initState() {
    super.initState();
    _load();
    _loadOnboarding();
    _loadExtras();
    _loadInsights();
  }

  // Optional: a failure only hides the rest check-in button on today's card.
  Future<void> _loadInsights() async {
    try {
      final insights = await widget.apiClient.progressInsights();
      if (mounted) setState(() => _insights = insights);
    } catch (_) {}
  }

  Future<void> _openRecoveryCheckIn() async {
    final advice = await showRecoverySheet(context, widget.apiClient);
    if (advice == null || !mounted) return;
    showRecoveryAdviceSnackBar(context, advice);
    await _loadInsights();
  }

  // Optional: the gym name falls back to Fit_Gym, the package row hides.
  Future<void> _loadExtras() async {
    try {
      final brand = await widget.apiClient.loadBrand();
      if (mounted) setState(() => _brand = brand);
    } catch (_) {}
    try {
      final packages = await widget.apiClient.loadPackages();
      if (mounted) setState(() => _packages = packages);
    } catch (_) {}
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
    if (names.isEmpty) return 'Buổi tập';
    return [?exercises.first.dayName, names.join(', ')].join(' · ');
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
      onRefresh: () => Future.wait([_load(), _loadInsights()]),
      child: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          _hero(today),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: _sections(todaySession, upcoming, weekSessions),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _sections(
    MemberSession? todaySession,
    List<MemberSession> upcoming,
    List<MemberSession> weekSessions,
  ) => [
    _utilities(),
    if (_invite case final card?) ...[const SizedBox(height: 16), card],
    const SizedBox(height: 20),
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
    if (_packages.isNotEmpty) ...[
      const SizedBox(height: 24),
      const FitSectionTitle('Gói tập'),
      _packageRow(),
    ],
  ];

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

  /// Dark band with the gym name and the bell; the membership card sits on
  /// its lower edge.
  Widget _hero(DateTime today) {
    final name = _data!.profile.fullName.trim().split(' ').last;
    final count = widget.noticeCount ?? 0;
    return Stack(
      children: [
        const Positioned(
          left: 0,
          right: 0,
          top: 0,
          bottom: 56,
          child: ColoredBox(color: FitColors.t1),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: FitColors.onAccent, // sits on the dark band, like the web rail mark
                      borderRadius: BorderRadius.circular(FitRadius.control),
                    ),
                    child: Text(
                      _brand.displayName.characters.first.toUpperCase(),
                      style: FitText.number(20, color: FitColors.t1),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _brand.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: FitText.section15.copyWith(
                        color: FitColors.onAccent,
                      ),
                    ),
                  ),
                  Badge(
                    isLabelVisible: count > 0,
                    label: Text('$count'),
                    backgroundColor: FitColors.onAccent,
                    textColor: FitColors.t1,
                    offset: const Offset(-6, 6),
                    child: IconButton(
                      tooltip: 'Thông báo',
                      style: IconButton.styleFrom(
                        backgroundColor: FitColors.onAccent.withValues(
                          alpha: 0.08,
                        ),
                        fixedSize: const Size(44, 44),
                      ),
                      onPressed: () =>
                          widget.onOpenNotices?.call() ??
                          _push(NotificationsPage(apiClient: widget.apiClient)),
                      icon: const Icon(
                        LucideIcons300.bell,
                        size: 20,
                        color: FitColors.onAccent,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                'Chào $name',
                style: FitText.title22.copyWith(color: FitColors.onAccent),
              ),
              const SizedBox(height: 4),
              Text(
                '${fitWeekdayLong(today.weekday)}, ${fitShortDate(today)}',
                style: FitText.caption13.copyWith(color: FitColors.onDarkMuted),
              ),
              const SizedBox(height: 20),
              _membershipCard(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _membershipCard() {
    final data = _data!;
    final sub = data.subscription;
    if (sub != null) {
      final left = fitDaysLeft(sub.endDate, _today);
      final visits = data.checkIns
          .where(
            (x) =>
                x.registrationId == sub.registrationId &&
                x.status == 'ThanhCong',
          )
          .length;
      return FitCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Gói đang dùng', style: FitText.label12),
                      Text(sub.packageName, style: FitText.section15),
                    ],
                  ),
                ),
                left <= 7
                    ? const FitStatusChip('Sắp hết hạn', tone: FitTone.warn)
                    : const FitStatusChip('Đang hiệu lực'),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),
            IntrinsicHeight(
              child: Row(
                children: [
                  _cardStat('$visits', 'Lượt vào'),
                  const VerticalDivider(width: 24),
                  _cardStat('$left', 'Ngày còn lại'),
                  const VerticalDivider(width: 24),
                  _cardStat(fitShortDate(sub.endDate), 'Ngày hết hạn'),
                ],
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

  Widget _cardStat(String value, String label) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(value, style: FitText.number(26)),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(label, style: FitText.label12),
        ),
      ],
    ),
  );

  Widget _utilities() {
    final tiles = [
      FitUtilityTile(
        icon: LucideIcons300.doorOpen,
        label: 'Check-in',
        onTap: () => showCheckInChooser(context, widget.apiClient),
      ),
      FitUtilityTile(
        icon: LucideIcons300.scanFace,
        label: 'Khuôn mặt',
        onTap: () => _push(FaceSettingsPage(apiClient: widget.apiClient)),
      ),
      FitUtilityTile(
        icon: LucideIcons300.refreshCw,
        label: 'Gia hạn',
        onTap: () => _push(RenewalPage(apiClient: widget.apiClient)),
      ),
      FitUtilityTile(
        icon: LucideIcons300.history,
        label: 'Lịch sử',
        onTap: () => _push(HistoryPage(apiClient: widget.apiClient)),
      ),
    ];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [for (final t in tiles) Expanded(child: t)],
    );
  }

  Widget _packageRow() {
    final current = _data!.subscription?.packageName;
    return SizedBox(
      height: 104,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _packages.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, i) {
          final p = _packages[i];
          final mine = p.name == current;
          return FitPressEffect(
            enabled: true,
            onTap: () => _push(RenewalPage(apiClient: widget.apiClient)),
            builder: (context, pressed) => Container(
              width: 156,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: pressed ? FitColors.raised : FitColors.card,
                borderRadius: BorderRadius.circular(FitRadius.card),
                border: Border.all(
                  color: mine ? FitColors.accent : FitColors.line,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: FitText.caption13,
                  ),
                  const SizedBox(height: 6),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(fitMoney(p.price), style: FitText.number(22)),
                  ),
                  const Spacer(),
                  Text(
                    mine ? 'Gói đang dùng' : '${p.durationMonths} tháng',
                    style: FitText.label12.copyWith(
                      color: mine ? FitColors.accent : FitColors.t3,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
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
    return FitEntrance(
      child: Container(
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
                            : session.inProgress
                            ? 'Buổi hôm nay · đang dở, ${session.loggedSets} hiệp đã ghi'
                            : 'Buổi hôm nay',
                        style: FitText.caption13.copyWith(
                          color: FitColors.onDarkMuted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _titleFor(exercises),
                        style: FitText.title28.copyWith(
                          color: FitColors.onAccent,
                        ),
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
                          '${first.name} · ${first.sets} × ${first.perSet}',
                          style: FitText.body15.copyWith(
                            color: FitColors.onAccent,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                ExerciseVisualThumb(
                  exerciseName: first?.name ?? '',
                  size: 104,
                  fallback: BodyFigure(
                    fills: highlight(groups, musclePrimary),
                    side: preferredSide(groups),
                    height: 160,
                    base: FitColors.t2,
                    empty: FitColors.fieldLine,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: FitColors.onAccent,
                    minimumSize: const Size(0, 44),
                    padding: EdgeInsets.zero,
                  ),
                  icon: const Icon(LucideIcons300.activity, size: 18),
                  label: const Text('Xem hồi phục nhóm cơ'),
                  onPressed: _showRecovery,
                ),
                if (_insights != null && _insights!.recovery == null)
                  TextButton.icon(
                    key: const Key('home-recovery-checkin'),
                    style: TextButton.styleFrom(
                      foregroundColor: FitColors.onAccent,
                      minimumSize: const Size(0, 44),
                      padding: EdgeInsets.zero,
                    ),
                    icon: const Icon(LucideIcons300.moon, size: 18),
                    label: const Text('Check-in nghỉ ngơi'),
                    onPressed: _openRecoveryCheckIn,
                  ),
              ],
            ),
            if (!session.completed) ...[
              const SizedBox(height: 8),
              FitButton(
                label: session.inProgress
                    ? 'Tiếp tục buổi tập'
                    : 'Bắt đầu buổi tập',
                icon: LucideIcons300.play,
                kind: FitButtonKind.light,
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
      ),
    );
  }

  void _showRecovery() => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: FutureBuilder<List<MuscleActivity>>(
          future: widget.apiClient.loadMuscleActivity(days: 7),
          builder: (context, snap) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Hồi phục nhóm cơ 7 ngày', style: FitText.title22),
              const SizedBox(height: 12),
              if (snap.hasError)
                Text(
                  'Không tải được dữ liệu hồi phục. Kiểm tra kết nối rồi mở lại.',
                  style: FitText.body14,
                )
              else if (snap.data case final rows?)
                MuscleRecoveryCard(rows)
              else
                const Center(child: CircularProgressIndicator()),
            ],
          ),
        ),
      ),
    ),
  );

  // Number and unit as one text run so the pair reads (and is found) as "3 bài".
  Widget _fact(String value, String unit) => Text.rich(
    TextSpan(
      children: [
        TextSpan(
          text: value,
          style: FitText.number(26, color: FitColors.onAccent),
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
