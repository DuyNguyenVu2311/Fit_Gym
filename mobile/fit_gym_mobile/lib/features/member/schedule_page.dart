import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/network/api_client.dart';
import '../../core/ui/body_figure.dart';
import '../../core/ui/exercise_infographic.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import '../../core/ui/muscle_groups.dart';
import 'exercises_page.dart';
import 'member_models.dart';
import 'plan_models.dart';
import 'plan_preview_page.dart';
import '../workout/workout_log_page.dart';

/// Exercises a session of [minutes] should hold; mirrors PlanRuleSettings.ExercisesFor on the server.
int exercisesForMinutes(int minutes) => minutes <= 30
    ? 3
    : minutes <= 45
    ? 4
    : minutes <= 60
    ? 5
    : 6;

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
  // Sets saved per exercise for the selected unfinished session, so its plates show real progress.
  int? _countsFor;
  Map<int, int> _counts = {};

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      // The shown month plus a week, so a rest day at month end can still jump ahead.
      final first = DateTime(selected.year, selected.month);
      final results = await Future.wait<dynamic>([
        widget.apiClient.loadCurrentPlan(),
        widget.apiClient.loadSessions(
          first,
          DateTime(selected.year, selected.month + 1, 7),
        ),
        // Optional: without visits the calendar still shows sessions.
        widget.apiClient.loadCheckIns().catchError((_) => <MemberCheckIn>[]),
      ]);
      if (mounted) {
        setState(() {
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
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Không tải được lịch tập, hãy thử lại');
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
    if (mounted) _countsForSelected();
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
    final first = DateTime(selected.year, selected.month + months);
    final today = DateUtils.dateOnly(DateTime.now());
    selected = DateUtils.isSameMonth(first, today) ? today : first;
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
    if (loading) return const Center(child: CircularProgressIndicator());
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
    final short = _shortDay();
    return RefreshIndicator(
      onRefresh: load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        children: [
          Text('Tập luyện', style: FitText.title28),
          const SizedBox(height: 4),
          Text(plan!.title, style: FitText.caption13),
          const SizedBox(height: 16),
          FitCard(
            child: Column(
              children: [
                Row(
                  children: [
                    _chevron(LucideIcons300.chevronLeft, 'Tháng trước', -1),
                    Expanded(
                      child: Text(
                        'Tháng ${selected.month}, ${selected.year}',
                        textAlign: TextAlign.center,
                        style: FitText.section15,
                      ),
                    ),
                    _chevron(LucideIcons300.chevronRight, 'Tháng sau', 1),
                  ],
                ),
                const SizedBox(height: 8),
                FitMonthCalendar(
                  month: selected,
                  today: today,
                  marks: marks,
                  selected: selected,
                  onSelect: _select,
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 16,
                  runSpacing: 6,
                  children: [
                    _legend(FitColors.accent, 'Hoàn thành buổi tập'),
                    _legend(FitColors.accentSoft, 'Chỉ vào phòng'),
                    _legend(null, 'Đang dở'),
                    _legend(null, 'Hôm nay', border: FitColors.t1, width: 2),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FitStatTile(value: '$activeDays', label: 'Ngày có tập'),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FitStatTile(
                  value: '$missed',
                  label: 'Buổi bỏ lỡ',
                  valueColor: missed == 0 ? FitColors.t3 : FitColors.t1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${fitWeekdayLong(selected.weekday)}, ${fitShortDate(selected)}',
                  style: FitText.section15.copyWith(fontSize: 17),
                ),
              ),
              Text(
                daySession == null
                    ? 'Nghỉ'
                    : daySession.completed
                    ? '${daySession.minutes} phút · Đã tập'
                    : daySession.inProgress
                    ? 'Đang dở · ${daySession.loggedSets} hiệp đã ghi'
                    : '${daySession.minutes} phút · Chưa tập',
                style: FitText.caption13,
              ),
            ],
          ),
          const SizedBox(height: 12),
          FitCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: daySession == null || exercises.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'Không có buổi tập ngày này',
                      style: FitText.body14,
                    ),
                  )
                : Column(
                    children: [
                      for (final (i, x) in exercises.indexed) ...[
                        if (i > 0) const Divider(),
                        _exerciseRow(
                          x,
                          daySession.completed
                              ? x.sets
                              : daySession.inProgress
                              ? _counts[x.id] ?? 0
                              : 0,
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
                    if (i > 0) const Divider(),
                    _visitRow(v),
                  ],
                ],
              ),
            ),
          ],
          if (daySession != null && exercises.isNotEmpty) ...[
            const SizedBox(height: 12),
            if (open || daySession.completed || daySession.inProgress)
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
                onPressed: () => _openLog(daySession),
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
          // The warning card replaces the plain button: same action, with the reason.
          if (short != null) ...[
            const SizedBox(height: 16),
            _shortCard(short),
          ] else ...[
            const SizedBox(height: 8),
            FitButton(
              label: 'Đề xuất kế hoạch mới',
              kind: FitButtonKind.ghost,
              onPressed: suggestPlan,
            ),
          ],
        ],
      ),
    );
  }

  /// First plan weekday holding fewer exercises than its session length calls for, as
  /// (weekday, count, expected); exercises dropped from the catalog leave such gaps.
  /// shortcut: also fires when the library has too few exercises for the member's equipment, so a new
  /// suggestion cannot fill the day either; tell those apart once the API reports why a day is short.
  (int, int, int)? _shortDay() {
    final minutes = sessions.firstOrNull?.minutes;
    if (minutes == null) return null;
    final expected = exercisesForMinutes(minutes);
    final counts = <int, int>{};
    for (final x in plan!.exercises) {
      counts[x.weekday] = (counts[x.weekday] ?? 0) + 1;
    }
    final days = counts.keys.toList()..sort();
    for (final d in days) {
      if (counts[d]! < expected) return (d, counts[d]!, expected);
    }
    return null;
  }

  Widget _shortCard((int, int, int) short) {
    final (weekday, count, expected) = short;
    return FitCard(
      key: const ValueKey('plan-short'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                LucideIcons300.listChecks,
                size: 18,
                color: FitColors.accent,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text('Kế hoạch thiếu bài', style: FitText.section15),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Buổi ${fitWeekdayLong(weekday)} chỉ còn $count bài, ít hơn $expected bài '
            'của một buổi ${sessions.first.minutes} phút. Danh mục bài tập vừa thay đổi, '
            'tạo đề xuất mới để đủ bài.',
            style: FitText.body14,
          ),
          const SizedBox(height: 12),
          FitButton(
            label: 'Đề xuất kế hoạch mới',
            kind: FitButtonKind.dark,
            onPressed: suggestPlan,
          ),
        ],
      ),
    );
  }

  Widget _chevron(IconData icon, String tooltip, int months) => IconButton(
    tooltip: tooltip,
    style: IconButton.styleFrom(backgroundColor: FitColors.raised),
    onPressed: () => _shiftMonth(months),
    icon: Icon(icon, size: 18, color: FitColors.t2),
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

  Widget _exerciseRow(PlanExercise x, int done) {
    final groups = muscleGroupsFor(x.group);
    return InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) =>
              ExerciseDetailPage(apiClient: widget.apiClient, id: x.id),
        ),
      ),
      child: Padding(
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
                  color: FitColors.t1,
                  borderRadius: BorderRadius.circular(FitRadius.control),
                ),
                alignment: Alignment.center,
                // Same dark tile as the home "Buổi hôm nay" card, so the figure reads at thumbnail size.
                child: BodyFigure(
                  fills: highlight(groups, FitColors.plateRed),
                  side: preferredSide(groups),
                  height: 50,
                  base: const Color(0xFF3A3833),
                  empty: const Color(0xFF4A4741),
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
                ],
              ),
            ),
            PlateRow(total: x.sets, done: done.clamp(0, x.sets)),
          ],
        ),
      ),
    );
  }
}
