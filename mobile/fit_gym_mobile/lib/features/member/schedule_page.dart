import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/member_ui.dart';
import 'plan_models.dart';
import 'exercises_page.dart';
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
      final today = DateTime.now();
      final week = DateTime(
        today.year,
        today.month,
        today.day,
      ).subtract(Duration(days: today.weekday - 1));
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
      if (mounted) setState(() => error = 'Không thể tải lịch tập.');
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

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (error != null) {
      return MemberState(
        icon: Icons.cloud_off_outlined,
        message: error!,
        onRetry: load,
      );
    }
    if (plan == null) {
      return MemberState(
        icon: Icons.calendar_month_outlined,
        message:
            'Chưa có kế hoạch tập. Đề xuất kế hoạch theo mục tiêu của bạn.',
        actionLabel: 'Đề xuất kế hoạch',
        onRetry: suggestPlan,
      );
    }
    final start = selected.subtract(Duration(days: selected.weekday - 1));
    final days = List.generate(
      7,
      (i) => DateTime(start.year, start.month, start.day + i),
    );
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
    return RefreshIndicator(
      onRefresh: load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 59, 20, 32),
        children: [
          Text(
            'L\u1ecbch t\u1eadp',
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          const SizedBox(height: 6),
          Text(
            'Tu\u1ea7n ${shortDate(start)} - ${shortDate(days.last)} \u00b7 \u0110\u00e3 t\u1eadp ${weekSessions.where((x) => x.completed).length}/${weekSessions.length} bu\u1ed5i',
            style: const TextStyle(color: AppTheme.faint, fontSize: 13),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: suggestPlan,
              child: const Text('Đề xuất kế hoạch mới'),
            ),
          ),
          const SizedBox(height: 6),
          GestureDetector(
            onHorizontalDragEnd: (details) => setState(
              () => selected = selected.add(
                Duration(days: details.primaryVelocity! < 0 ? 7 : -7),
              ),
            ),
            child: Row(
              children: days.map((day) {
                final active = DateUtils.isSameDay(day, selected);
                final hasSession = sessions.any(
                  (x) => DateUtils.isSameDay(x.date, day),
                );
                return Expanded(
                  child: InkWell(
                    onTap: () => setState(() => selected = day),
                    child: Container(
                      height: 64,
                      margin: const EdgeInsets.only(right: 4),
                      decoration: BoxDecoration(
                        color: active ? AppTheme.raised : null,
                        borderRadius: BorderRadius.circular(12),
                        border: active
                            ? Border.all(color: const Color(0xFF38383A))
                            : null,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            day.weekday == 7 ? 'CN' : 'T${day.weekday + 1}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.faint,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${day.day}',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w500,
                              color: active ? AppTheme.ink : AppTheme.muted,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Container(
                            width: 4,
                            height: 4,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: hasSession
                                  ? active
                                        ? AppTheme.accent
                                        : AppTheme.faint
                                  : Colors.transparent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(
                  plan!.title,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              Text(
                daySession == null
                    ? 'Ngh\u1ec9'
                    : '${daySession.minutes} ph\u00fat \u00b7 ${daySession.completed ? '\u0110\u00e3 t\u1eadp' : 'Ch\u01b0a t\u1eadp'}',
                style: const TextStyle(color: AppTheme.faint, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 14),
          MemberPanel(
            child: Column(
              children: [
                if (daySession == null)
                  const Text(
                    'Kh\u00f4ng c\u00f3 bu\u1ed5i t\u1eadp ng\u00e0y n\u00e0y.',
                    style: TextStyle(color: AppTheme.muted),
                  ),
                for (
                  var i = 0;
                  daySession != null && i < exercises.length;
                  i++
                ) ...[
                  if (i > 0) const Divider(height: 28),
                  InkWell(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => ExerciseDetailPage(
                          apiClient: widget.apiClient,
                          id: exercises[i].id,
                        ),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                exercises[i].name,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            SetDots(
                              count: exercises[i].sets,
                              completed: daySession.completed
                                  ? exercises[i].sets
                                  : 0,
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${exercises[i].sets} hi\u1ec7p \u00d7 ${exercises[i].reps} l\u1ea7n \u00b7 ngh\u1ec9 ${exercises[i].restSeconds} gi\u00e2y',
                          style: const TextStyle(
                            color: AppTheme.faint,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (daySession != null) ...[
            const SizedBox(height: 12),
            FilledButton(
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
              child: Text(
                daySession.completed
                    ? '\u0110\u00e3 ho\u00e0n th\u00e0nh'
                    : '\u0110\u00e1nh d\u1ea5u ho\u00e0n th\u00e0nh',
              ),
            ),
          ],
        ],
      ),
    );
  }
}

String shortDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';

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
      if (remaining <= 1) {
        value.cancel();
        if (mounted) {
          setState(() => remaining = 0);
        }
      } else if (mounted) {
        setState(() => remaining--);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final current = widget.exercises
        .where((x) => (done[x.order] ?? 0) < x.sets)
        .firstOrNull;
    return Scaffold(
      appBar: AppBar(title: const Text('Buổi tập')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            memberDate(widget.session.date),
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          const SizedBox(height: 8),
          Text(
            '${widget.session.minutes} phút · ${widget.exercises.length} bài tập',
            style: const TextStyle(color: AppTheme.muted),
          ),
          const SizedBox(height: 24),
          if (current != null)
            MemberPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Bài hiện tại',
                    style: TextStyle(color: AppTheme.muted),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    current.name,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Hiệp ${(done[current.order] ?? 0) + 1}/${current.sets} · ${current.reps} lần · nghỉ ${current.restSeconds} giây',
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => finishSet(current),
                    child: const Text('Hoàn thành hiệp'),
                  ),
                ],
              ),
            ),
          if (remaining > 0) ...[
            const SizedBox(height: 20),
            MemberPanel(
              child: Column(
                children: [
                  const Text('Nghỉ giữa hiệp'),
                  const SizedBox(height: 8),
                  Text(
                    '${remaining ~/ 60}:${(remaining % 60).toString().padLeft(2, '0')}',
                    style: const TextStyle(
                      color: AppTheme.accent,
                      fontSize: 42,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),
          for (final exercise in widget.exercises) ...[
            MemberPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    exercise.name,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: List.generate(
                      exercise.sets,
                      (i) => Container(
                        margin: const EdgeInsets.only(right: 8),
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i < (done[exercise.order] ?? 0)
                              ? AppTheme.accent
                              : Colors.transparent,
                          border: Border.all(
                            color: i < (done[exercise.order] ?? 0)
                                ? AppTheme.accent
                                : AppTheme.faint,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          if (error != null)
            Text(error!, style: const TextStyle(color: AppTheme.negative)),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: saving
                ? null
                : () async {
                    setState(() {
                      saving = true;
                      error = null;
                    });
                    try {
                      await widget.apiClient.completeSession(widget.session.id);
                      if (context.mounted) Navigator.pop(context);
                    } on ApiException catch (e) {
                      if (mounted) setState(() => error = e.message);
                    } finally {
                      if (mounted) setState(() => saving = false);
                    }
                  },
            child: Text(saving ? 'Đang lưu...' : 'Kết thúc buổi tập'),
          ),
        ],
      ),
    );
  }
}
