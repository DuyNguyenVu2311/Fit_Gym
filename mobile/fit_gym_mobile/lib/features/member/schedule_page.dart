import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/network/api_client.dart';
import '../../core/ui/body_figure.dart' hide BodyFigure;
import '../../core/ui/body_map_image.dart';
import '../../core/ui/exercise_infographic.dart';
import '../../core/ui/fit_art.dart';
import '../../core/ui/fit_art_scenes.dart';
import '../../core/ui/fit_effects.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import '../../core/ui/muscle_groups.dart';
import 'exercises_page.dart';
import 'member_models.dart';
import 'plan_models.dart';
import 'plan_preview_page.dart';
import '../workout/workout_log_page.dart';

class SchedulePage extends StatefulWidget {
  const SchedulePage({super.key, required this.apiClient});
  final ApiClient apiClient;
  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage> {
  MemberPlan? plan;
  List<MemberSession> sessions = [];
  List<MemberCheckIn> checkIns = [];
  // Date only: week bounds below compare against sessions dated at 00:00.
  DateTime selected = DateUtils.dateOnly(DateTime.now());
  String? error;
  bool loading = true;
  int _loads = 0;

  /// Day to select once its month has loaded.
  DateTime? _opening;
  // Sets saved per exercise for the selected unfinished session, so its plates show real progress.
  int? _countsFor;
  Map<int, int> _counts = {};

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final ticket = ++_loads;
    // The month being opened stays off screen until its sessions are here.
    final day = _opening ?? selected;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      // The shown month plus a week, so a rest day at month end can still jump ahead.
      final first = DateTime(day.year, day.month);
      final results = await Future.wait<dynamic>([
        widget.apiClient.loadCurrentPlan(),
        widget.apiClient.loadSessions(
          first,
          DateTime(day.year, day.month + 1, 7),
        ),
        // Optional: without visits the calendar still shows sessions.
        widget.apiClient.loadCheckIns().catchError((_) => <MemberCheckIn>[]),
      ]);
      if (mounted && ticket == _loads) {
        setState(() {
          _showOpening();
          plan = results[0] as MemberPlan?;
          sessions = results[1] as List<MemberSession>;
          checkIns = (results[2] as List<MemberCheckIn>)
              .where((x) => x.status == 'ThanhCong')
              .toList();
          _countsFor = null;
          // No session on the selected day: jump to the next upcoming one (e.g. plan applied on a rest day).
          if (!sessions.any((x) => DateUtils.isSameDay(x.date, selected))) {
            final next = sessions
                .where((x) => !x.date.isBefore(selected))
                .firstOrNull;
            if (next != null && DateUtils.isSameMonth(next.date, selected)) {
              selected = DateUtils.dateOnly(next.date);
            }
          }
        });
      }
    } on ApiException catch (e) {
      _failed(ticket, e.message);
    } catch (_) {
      _failed(ticket, 'Không tải được lịch tập, hãy thử lại');
    } finally {
      if (mounted && ticket == _loads) setState(() => loading = false);
    }
    if (mounted && ticket == _loads) _countsForSelected();
  }

  void _showOpening() {
    selected = _opening ?? selected;
    _opening = null;
  }

  void _failed(int ticket, String message) {
    if (!mounted || ticket != _loads) return;
    setState(() {
      _showOpening();
      error = message;
    });
  }

  Future<void> suggestPlan() async {
    final applied = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => PlanPreviewPage(apiClient: widget.apiClient),
      ),
    );
    if (applied == true) await load();
  }

  Future<void> _shiftMonth(int months) async {
    final from = _opening ?? selected;
    final first = DateTime(from.year, from.month + months);
    final today = DateUtils.dateOnly(DateTime.now());
    _opening = DateUtils.isSameMonth(first, today) ? today : first;
    await load();
  }

  Map<DateTime, FitDayMark> _marks() => {
    for (final c in checkIns)
      DateUtils.dateOnly(c.checkedInAt): FitDayMark.visited,
    for (final x in sessions.where((x) => x.inProgress))
      DateUtils.dateOnly(x.date): FitDayMark.started,
    for (final x in sessions.where((x) => x.completed))
      DateUtils.dateOnly(x.date): FitDayMark.trained,
  };

  void _select(DateTime d) {
    setState(() => selected = d);
    _countsForSelected();
  }

  // Per-exercise plates only matter for an unfinished session that already has sets.
  void _countsForSelected() {
    final session = sessions
        .where((x) => DateUtils.isSameDay(x.date, selected))
        .firstOrNull;
    if (session == null || !session.inProgress) return;
    if (_countsFor == session.id) return;
    setState(() => _counts = {});
    _loadCounts(session);
  }

  Future<void> _loadCounts(MemberSession session) async {
    _countsFor = session.id;
    try {
      final log = await widget.apiClient.loadSessionLog(session.id);
      if (!mounted || _countsFor != session.id) return;
      setState(
        () => _counts = {
          for (final x in log.exercises) x.exerciseId: x.sets.length,
        },
      );
    } catch (_) {
      // Optional: without it the plates stay empty and the header still says how many sets are saved.
      if (_countsFor == session.id) _countsFor = null;
    }
  }

  void _haptic() {
    if (!MediaQuery.disableAnimationsOf(context)) {
      HapticFeedback.lightImpact();
    }
  }

  Future<void> _openLog(MemberSession session) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) =>
            WorkoutLogPage(apiClient: widget.apiClient, sessionId: session.id),
      ),
    );
    _countsFor = null;
    await load();
  }

  @override
  Widget build(BuildContext context) {
    // Later loads keep the page, so the next month can turn over the old one.
    if (loading && plan == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (error != null) {
      return FitEmptyState(
        icon: LucideIcons300.cloudOff,
        message: error!,
        actionLabel: 'Thử lại',
        onAction: load,
      );
    }
    if (plan == null) {
      return FitEmptyState(
        icon: LucideIcons300.calendarPlus,
        message: 'Chưa có kế hoạch tập. Đề xuất kế hoạch theo mục tiêu của bạn',
        actionLabel: 'Đề xuất kế hoạch',
        onAction: suggestPlan,
      );
    }
    final daySession = sessions
        .where((x) => DateUtils.isSameDay(x.date, selected))
        .firstOrNull;
    final exercises = plan!.exercises
        .where((x) => x.weekday == selected.weekday)
        .toList();
    final today = DateUtils.dateOnly(DateTime.now());
    final open = daySession != null && sessionOpen(daySession.date, gymToday());
    final marks = _marks();
    final activeDays = marks.keys
        .where((d) => DateUtils.isSameMonth(d, selected))
        .length;
    final missed = sessions
        .where(
          (x) =>
              DateUtils.isSameMonth(x.date, selected) &&
              x.date.isBefore(today) &&
              !x.completed &&
              // Started sessions are unfinished, not missed.
              x.loggedSets == 0,
        )
        .length;
    final visits = checkIns
        .where((x) => DateUtils.isSameDay(x.checkedInAt, selected))
        .toList();
    final monthSessions = sessions
        .where((x) => DateUtils.isSameMonth(x.date, selected))
        .toList();
    final completedInMonth = monthSessions.where((x) => x.completed).length;
    final stackLayout =
        MediaQuery.textScalerOf(context).scale(1) > 1.25 ||
        MediaQuery.sizeOf(context).width < 360;
    final dayStatusText = daySession == null
        ? 'Nghỉ'
        : daySession.completed
        ? '${daySession.minutes} phút · Đã tập'
        : daySession.inProgress
        ? 'Đang dở · ${daySession.loggedSets} hiệp đã ghi'
        : '${daySession.minutes} phút · Chưa tập';
    final (statusBg, statusFg) = daySession == null
        ? (FitColors.raised, FitColors.t2)
        : daySession.completed
        ? (FitColors.positiveSoft, FitColors.positive)
        : daySession.inProgress
        ? (FitColors.accentSoft, FitColors.accent)
        : (FitColors.raised, FitColors.t2);
    final activeCard = FitCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: FitCountUp(
                    activeDays,
                    style: FitText.number(36, color: FitColors.accent),
                  ),
                ),
                const SizedBox(height: 4),
                Text('Ngày có tập', style: FitText.label12),
              ],
            ),
          ),
          if (monthSessions.isNotEmpty) ...[
            const SizedBox(width: 8),
            FitProgressRing(
              progress: completedInMonth / monthSessions.length,
              size: 48,
              strokeWidth: 5,
              color: FitColors.accent,
              trackColor: FitColors.raised,
              semanticsLabel:
                  'Hoàn thành $completedInMonth trên ${monthSessions.length} buổi trong tháng',
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '$completedInMonth/${monthSessions.length}',
                  style: FitText.number(13, color: FitColors.t1),
                ),
              ),
            ),
          ],
        ],
      ),
    );
    final missedCard = FitCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              '$missed',
              style: FitText.number(
                36,
                color: missed == 0 ? FitColors.t3 : FitColors.t1,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text('Buổi bỏ lỡ', style: FitText.label12),
        ],
      ),
    );
    final dayTitleText = [
      '${fitWeekdayLong(selected.weekday)}, ${fitShortDate(selected)}',
      if (daySession != null) ?exercises.firstOrNull?.dayName,
    ].join(' · ');
    final statusBadge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: statusBg,
        borderRadius: BorderRadius.circular(FitRadius.pill),
      ),
      child: Text(
        dayStatusText,
        style: FitText.label12.copyWith(
          color: statusFg,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
    return RefreshIndicator(
      onRefresh: load,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          FitHero(title: 'Tập luyện', subtitle: plan!.title, scene: trainHero),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FitStaggerEntrance(
                  index: 1,
                  child: FitCard(
                    child: Column(
                      children: [
                        Row(
                          children: [
                            _chevron(
                              LucideIcons300.chevronLeft,
                              'Tháng trước',
                              -1,
                            ),
                            Expanded(
                              child: Text(
                                'Tháng ${selected.month}, ${selected.year}',
                                textAlign: TextAlign.center,
                                style: FitText.section15,
                              ),
                            ),
                            _chevron(
                              LucideIcons300.chevronRight,
                              'Tháng sau',
                              1,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        FitFoldSwitcher(
                          child: FitMonthCalendar(
                            key: ValueKey(
                              'month-${selected.year}-${selected.month}',
                            ),
                            month: selected,
                            today: today,
                            marks: marks,
                            selected: selected,
                            onSelect: (d) {
                              _haptic();
                              _select(d);
                            },
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 16,
                          runSpacing: 6,
                          children: [
                            _legend(FitColors.accent, 'Hoàn thành buổi tập'),
                            _legend(FitColors.accentSoft, 'Chỉ vào phòng'),
                            _legend(null, 'Đang dở'),
                            _legend(
                              null,
                              'Hôm nay',
                              border: FitColors.t1,
                              width: 2,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                FitStaggerEntrance(
                  index: 2,
                  child: stackLayout
                      ? Column(
                          children: [
                            activeCard,
                            const SizedBox(height: 10),
                            missedCard,
                          ],
                        )
                      : Row(
                          children: [
                            Expanded(child: activeCard),
                            const SizedBox(width: 10),
                            Expanded(child: missedCard),
                          ],
                        ),
                ),
                const SizedBox(height: 20),
                FitStaggerEntrance(
                  index: 3,
                  child: FitStateSwitcher(
                    child: Column(
                      key: ValueKey(
                        'day-${selected.year}-${selected.month}-${selected.day}-${daySession?.id ?? 0}',
                      ),
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (stackLayout) ...[
                          Text(
                            dayTitleText,
                            style: FitText.section15.copyWith(fontSize: 17),
                          ),
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: statusBadge,
                          ),
                        ] else
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  dayTitleText,
                                  style: FitText.section15.copyWith(
                                    fontSize: 17,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(child: statusBadge),
                            ],
                          ),
                        const SizedBox(height: 12),
                        FitCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 4,
                          ),
                          child: daySession == null || exercises.isEmpty
                              ? Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                  ),
                                  child: Text(
                                    'Không có buổi tập ngày này',
                                    style: FitText.body14,
                                  ),
                                )
                              : Column(
                                  children: [
                                    for (final (i, x) in exercises.indexed) ...[
                                      if (i > 0) const Divider(height: 1),
                                      _exerciseRow(
                                        x,
                                        daySession.completed
                                            ? x.sets
                                            : daySession.inProgress
                                            ? _counts[x.id] ?? 0
                                            : 0,
                                        stackLayout,
                                      ),
                                    ],
                                  ],
                                ),
                        ),
                        if (visits.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          FitCard(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Column(
                              children: [
                                for (final (i, v) in visits.indexed) ...[
                                  if (i > 0) const Divider(height: 1),
                                  _visitRow(v),
                                ],
                              ],
                            ),
                          ),
                        ],
                        if (daySession != null && exercises.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          if (open ||
                              daySession.completed ||
                              daySession.inProgress)
                            FitButton(
                              label: daySession.completed || !open
                                  ? 'Xem lại buổi tập'
                                  : daySession.inProgress
                                  ? 'Tiếp tục buổi tập'
                                  : 'Bắt đầu buổi tập',
                              icon: daySession.completed || !open
                                  ? null
                                  : LucideIcons300.play,
                              kind: FitButtonKind.dark,
                              onPressed: () {
                                _haptic();
                                _openLog(daySession);
                              },
                            ),
                          if (!open)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                daySession.date.isAfter(gymToday())
                                    ? 'Buổi này mở vào ${fitShortDate(daySession.date)}. Chỉ ghi được buổi đã đến ngày.'
                                    : 'Đã quá 7 ngày nên không ghi bù được nữa, chỉ xem lại.',
                                style: FitText.caption13,
                                textAlign: TextAlign.center,
                              ),
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                FitButton(
                  label: 'Đề xuất kế hoạch mới',
                  kind: FitButtonKind.ghost,
                  onPressed: () {
                    _haptic();
                    suggestPlan();
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _chevron(IconData icon, String tooltip, int months) => Semantics(
    button: true,
    label: tooltip,
    child: IconButton(
      tooltip: tooltip,
      style: IconButton.styleFrom(
        backgroundColor: FitColors.raised,
        minimumSize: const Size(48, 48),
        fixedSize: const Size(48, 48),
      ),
      onPressed: () {
        _haptic();
        _shiftMonth(months);
      },
      icon: Icon(icon, size: 18, color: FitColors.t2),
    ),
  );

  // A null colour draws an outlined swatch ("Đang dở", "Hôm nay").
  Widget _legend(
    Color? color,
    String label, {
    Color border = FitColors.accent,
    double width = 1.5,
  }) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: color,
          border: color == null
              ? Border.all(color: border, width: width)
              : null,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
      const SizedBox(width: 6),
      Text(label, style: FitText.label12),
    ],
  );

  Widget _visitRow(MemberCheckIn v) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: FitColors.raised,
            borderRadius: BorderRadius.circular(FitRadius.control),
          ),
          child: const Icon(
            LucideIcons300.doorOpen,
            size: 20,
            color: FitColors.t2,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            'Vào phòng ${v.checkedInAt.hour.toString().padLeft(2, '0')}:${v.checkedInAt.minute.toString().padLeft(2, '0')}',
            style: FitText.body15,
          ),
        ),
        Text(v.methodLabel, style: FitText.label12),
      ],
    ),
  );

  Widget _exerciseRow(PlanExercise x, int done, bool stackLayout) {
    final groups = muscleGroupsFor(x.group);
    final plates = PlateRow(total: x.sets, done: done.clamp(0, x.sets));
    return FitHapticPress(
      enabled: true,
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) =>
              ExerciseDetailPage(apiClient: widget.apiClient, id: x.id),
        ),
      ),
      builder: (context, pressed) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Container(
          decoration: BoxDecoration(
            color: pressed ? FitColors.raised.withValues(alpha: 0.5) : null,
            borderRadius: BorderRadius.circular(FitRadius.control),
          ),
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              ExerciseVisualThumb(
                exerciseName: x.name,
                size: 52,
                radius: FitRadius.control,
                fallback: Container(
                  width: 44,
                  height: 56,
                  decoration: BoxDecoration(
                    color: FitColors.raised,
                    borderRadius: BorderRadius.circular(FitRadius.control),
                  ),
                  alignment: Alignment.center,
                  child: BodyMapImage(
                    fills: highlight(groups, musclePrimary),
                    side: preferredSide(groups),
                    height: 50,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(x.name, style: FitText.body15),
                    const SizedBox(height: 2),
                    Text(
                      '${x.sets} hiệp × ${x.perSet} · nghỉ ${x.restSeconds} giây',
                      style: FitText.label12,
                    ),
                    if (stackLayout) ...[const SizedBox(height: 6), plates],
                  ],
                ),
              ),
              if (!stackLayout) ...[const SizedBox(width: 8), plates],
            ],
          ),
        ),
      ),
    );
  }
}
