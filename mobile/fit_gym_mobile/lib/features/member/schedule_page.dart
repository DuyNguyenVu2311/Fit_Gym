import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/network/api_client.dart';
import '../../core/ui/body_figure.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import '../../core/ui/muscle_groups.dart';
import 'exercises_page.dart';
import 'plan_models.dart';
import 'plan_preview_page.dart';

class SchedulePage extends StatefulWidget {
  const SchedulePage({super.key, required this.apiClient});
  final ApiClient apiClient;
  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage> {
  MemberPlan? plan;
  List<MemberSession> sessions = [];
  // Date only: week bounds below compare against sessions dated at 00:00.
  DateTime selected = DateUtils.dateOnly(DateTime.now());
  String? error;
  bool loading = true;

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
      final today = DateUtils.dateOnly(DateTime.now());
      final week = today.subtract(Duration(days: today.weekday - 1));
      final results = await Future.wait<dynamic>([
        widget.apiClient.loadCurrentPlan(),
        widget.apiClient.loadSessions(
          week.subtract(const Duration(days: 21)),
          week.add(const Duration(days: 34)),
        ),
      ]);
      if (mounted) {
        setState(() {
          plan = results[0] as MemberPlan?;
          sessions = results[1] as List<MemberSession>;
          // No session on the selected day: jump to the next upcoming one (e.g. plan applied on a rest day).
          if (!sessions.any((x) => DateUtils.isSameDay(x.date, selected))) {
            final next = sessions
                .where((x) => !x.date.isBefore(selected))
                .firstOrNull;
            if (next != null) selected = DateUtils.dateOnly(next.date);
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

  void _shiftWeek(int weeks) =>
      setState(() => selected = selected.add(Duration(days: 7 * weeks)));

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
    final start = selected.subtract(Duration(days: selected.weekday - 1));
    final days = List.generate(7, (i) => start.add(Duration(days: i)));
    final weekSessions = sessions
        .where(
          (x) =>
              !x.date.isBefore(start) &&
              x.date.isBefore(start.add(const Duration(days: 7))),
        )
        .toList();
    final daySession = sessions
        .where((x) => DateUtils.isSameDay(x.date, selected))
        .firstOrNull;
    final exercises = plan!.exercises
        .where((x) => x.weekday == selected.weekday)
        .toList();
    final today = DateUtils.dateOnly(DateTime.now());
    return RefreshIndicator(
      onRefresh: load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        children: [
          Text('Lịch tập', style: FitText.title28),
          const SizedBox(height: 4),
          Text(plan!.title, style: FitText.section15),
          const SizedBox(height: 2),
          Text(
            'Tuần ${fitShortDate(start)} – ${fitShortDate(days.last)} · Đã tập ${weekSessions.where((x) => x.completed).length}/${weekSessions.length} buổi',
            style: FitText.caption13,
          ),
          const SizedBox(height: 16),
          GestureDetector(
            onHorizontalDragEnd: (d) =>
                _shiftWeek((d.primaryVelocity ?? 0) < 0 ? 1 : -1),
            child: Row(
              children: [
                _chevron(LucideIcons300.chevronLeft, 'Tuần trước', -1),
                for (final day in days)
                  Expanded(child: _dayTile(day, today, weekSessions)),
                _chevron(LucideIcons300.chevronRight, 'Tuần sau', 1),
              ],
            ),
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
                    : '${daySession.minutes} phút · ${daySession.completed ? 'Đã tập' : 'Chưa tập'}',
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
                        _exerciseRow(x, daySession.completed),
                      ],
                    ],
                  ),
          ),
          if (daySession != null) ...[
            const SizedBox(height: 12),
            FitButton(
              label: daySession.completed
                  ? 'Đã hoàn thành'
                  : 'Đánh dấu hoàn thành',
              kind: FitButtonKind.dark,
              onPressed: daySession.completed
                  ? null
                  : () async {
                      try {
                        await widget.apiClient.completeSession(daySession.id);
                        await load();
                      } on ApiException catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context)
                              .showSnackBar(SnackBar(content: Text(e.message)));
                        }
                      }
                    },
            ),
          ],
          const SizedBox(height: 8),
          FitButton(
            label: 'Đề xuất kế hoạch mới',
            kind: FitButtonKind.ghost,
            onPressed: suggestPlan,
          ),
        ],
      ),
    );
  }

  Widget _chevron(IconData icon, String tooltip, int weeks) => SizedBox(
    width: 32,
    child: IconButton(
      tooltip: tooltip,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 32, minHeight: 44),
      onPressed: () => _shiftWeek(weeks),
      icon: Icon(icon, size: 18, color: FitColors.t2),
    ),
  );

  Widget _dayTile(DateTime day, DateTime today, List<MemberSession> week) {
    final active = DateUtils.isSameDay(day, selected);
    final session = week
        .where((x) => DateUtils.isSameDay(x.date, day))
        .firstOrNull;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 1),
      child: InkWell(
        borderRadius: BorderRadius.circular(FitRadius.button),
        onTap: () => setState(() => selected = day),
        child: Container(
          height: 68,
          decoration: BoxDecoration(
            color: active ? FitColors.t1 : null,
            borderRadius: BorderRadius.circular(FitRadius.button),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                fitWeekdayShort(day.weekday),
                style: FitText.label12.copyWith(
                  color: active ? FitColors.onDarkMuted : FitColors.t3,
                ),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${day.day}',
                  maxLines: 1,
                  style: FitText.number(
                    20,
                    color: active
                        ? Colors.white
                        : DateUtils.isSameDay(day, today)
                        ? FitColors.accent
                        : FitColors.t1,
                  ),
                ),
              ),
              const SizedBox(height: 5),
              Container(
                width: 8,
                height: 12,
                decoration: BoxDecoration(
                  color: session == null
                      ? Colors.transparent
                      : session.completed
                      ? (active ? Colors.white : FitColors.t1)
                      : (active ? FitColors.accent : FitColors.plateOff),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _exerciseRow(PlanExercise x, bool completed) {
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
            Container(
              width: 44,
              height: 56,
              decoration: BoxDecoration(
                color: FitColors.raised,
                borderRadius: BorderRadius.circular(FitRadius.control),
              ),
              alignment: Alignment.center,
              child: BodyFigure(
                fills: highlight(groups, FitColors.plateRed),
                side: preferredSide(groups),
                height: 50,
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
                    '${x.sets} hiệp × ${x.reps} lần · nghỉ ${x.restSeconds} giây',
                    style: FitText.label12,
                  ),
                ],
              ),
            ),
            PlateRow(total: x.sets, done: completed ? x.sets : 0),
          ],
        ),
      ),
    );
  }
}

class SessionPage extends StatefulWidget {
  const SessionPage({
    super.key,
    required this.apiClient,
    required this.session,
    required this.exercises,
  });
  final ApiClient apiClient;
  final MemberSession session;
  final List<PlanExercise> exercises;
  @override
  State<SessionPage> createState() => _SessionPageState();
}

class _SessionPageState extends State<SessionPage> {
  final Map<int, int> done = {};
  Timer? timer;
  int remaining = 0;
  bool saving = false;
  String? error;

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  void finishSet(PlanExercise exercise) {
    setState(() {
      done[exercise.order] = (done[exercise.order] ?? 0) + 1;
      remaining = exercise.restSeconds;
    });
    timer?.cancel();
    timer = Timer.periodic(const Duration(seconds: 1), (value) {
      if (!mounted) return;
      if (remaining <= 1) {
        value.cancel();
        setState(() => remaining = 0);
      } else {
        setState(() => remaining--);
      }
    });
  }

  Future<void> finish() async {
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await widget.apiClient.completeSession(widget.session.id);
      if (mounted) Navigator.pop(context);
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = widget.exercises
        .where((x) => (done[x.order] ?? 0) < x.sets)
        .firstOrNull;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const FitBackHeader('Buổi tập'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                children: [
                  Text(
                    '${fitWeekdayLong(widget.session.date.weekday)}, ${fitShortDate(widget.session.date)}',
                    style: FitText.caption13,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    current?.name ?? 'Đã xong các hiệp',
                    style: FitText.title28,
                  ),
                  if (current != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Hiệp ${(done[current.order] ?? 0) + 1}/${current.sets} · ${current.reps} lần · nghỉ ${current.restSeconds} giây',
                      style: FitText.body14,
                    ),
                    const SizedBox(height: 16),
                    PlateRow(
                      total: current.sets,
                      done: done[current.order] ?? 0,
                      size: PlateSize.large,
                    ),
                  ],
                  const SizedBox(height: 20),
                  FitCard(
                    child: Column(
                      children: [
                        Text('Nghỉ giữa hiệp', style: FitText.caption13),
                        const SizedBox(height: 8),
                        Text(
                          '${remaining ~/ 60}:${(remaining % 60).toString().padLeft(2, '0')}',
                          style: FitText.number(
                            72,
                            color: remaining > 0
                                ? FitColors.accent
                                : FitColors.plateOff,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (current != null)
                    FitButton(
                      label: 'Hoàn thành hiệp',
                      kind: FitButtonKind.dark,
                      onPressed: () => finishSet(current),
                    ),
                  const SizedBox(height: 24),
                  const FitSectionTitle('Các bài trong buổi'),
                  FitCard(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: [
                        for (final (i, x) in widget.exercises.indexed) ...[
                          if (i > 0) const Divider(),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(x.name, style: FitText.body15),
                                ),
                                PlateRow(
                                  total: x.sets,
                                  done: done[x.order] ?? 0,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      error!,
                      style: FitText.body14.copyWith(color: FitColors.negative),
                    ),
                  ],
                  const SizedBox(height: 16),
                  FitButton(
                    label: 'Kết thúc buổi tập',
                    busy: saving,
                    onPressed: finish,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
