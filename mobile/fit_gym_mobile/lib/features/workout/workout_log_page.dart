import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/network/api_client.dart';
import '../../core/ui/fit_art.dart';
import '../../core/ui/fit_art_scenes.dart';
import '../../core/ui/fit_effects.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import '../member/plan_models.dart';
import 'workout_models.dart';
import 'workout_summary_page.dart';
import '../ai/squat_check.dart';

class _SetRow {
  _SetRow({
    String kg = '',
    String value = '',
    this.done = false,
    this.warmup = false,
    this.added = false,
  }) : kg = TextEditingController(text: kg),
       value = TextEditingController(text: value);

  final TextEditingController kg, value;
  // Typed by the member but not saved with ✓ yet; leaving the page would lose it.
  bool done, warmup, saving = false, edited = false;

  /// Added with "Thêm hiệp", so the row swings open.
  final bool added;

  void dispose() {
    kg.dispose();
    value.dispose();
  }
}

String _clock(int seconds) =>
    '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

/// Time since [startedAt], ticking on its own.
class _SessionClock extends StatefulWidget {
  const _SessionClock(this.startedAt);

  final DateTime startedAt;

  @override
  State<_SessionClock> createState() => _SessionClockState();
}

class _SessionClockState extends State<_SessionClock> {
  late final Timer _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(
      const Duration(seconds: 1),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Text(
    _clock(DateTime.now().difference(widget.startedAt).inSeconds),
    style: FitText.number(22, color: FitColors.t1),
  );
}

class WorkoutLogPage extends StatefulWidget {
  const WorkoutLogPage({
    super.key,
    required this.apiClient,
    required this.sessionId,
    this.squatCheck,
  });

  final ApiClient apiClient;
  final int sessionId;

  /// Opens the AI form check and returns counted reps; tests inject a fake.
  final Future<int?> Function(BuildContext context, ExerciseLog exercise)?
  squatCheck;

  @override
  State<WorkoutLogPage> createState() => _WorkoutLogPageState();
}

class _WorkoutLogPageState extends State<WorkoutLogPage> {
  final DateTime _startedAt = DateTime.now();
  final Map<int, List<_SetRow>> _rows = {};

  /// Rows just removed, shown until they have folded away.
  final Map<int, _SetRow> _folding = {};

  /// Exercise index of each pair of plates, in the order the sets were saved.
  /// Entries past the number of saved sets are pairs sliding off the bar.
  final List<int> _plates = [];
  SessionLog? _log;
  String? _error;
  bool _finishing = false;
  Timer? _restTimer;

  /// Seconds of rest left. Only the rest bar listens, so a tick never rebuilds the sets.
  final _restLeft = ValueNotifier(0);
  int _restTotal = 0;

  void _haptic() {
    if (!MediaQuery.disableAnimationsOf(context)) {
      HapticFeedback.lightImpact();
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _restTimer?.cancel();
    _restLeft.dispose();
    for (final row in [..._rows.values.expand((x) => x), ..._folding.values]) {
      row.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final log = await widget.apiClient.loadSessionLog(widget.sessionId);
      if (!mounted) return;
      setState(() {
        _log = log;
        for (final (i, x) in log.exercises.indexed) {
          _rows[x.exerciseId] = _buildRows(x);
          _plates.addAll(List.filled(x.sets.length, i));
        }
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Không tải được buổi tập');
    }
  }

  // Logged sets keep their values; others start from last time, else the plan.
  List<_SetRow> _buildRows(ExerciseLog x) {
    final count = [
      x.plannedSets,
      ...x.sets.map((s) => s.setNumber),
    ].reduce((a, b) => a > b ? a : b);
    return [for (var n = 1; n <= count; n++) _rowFor(x, n)];
  }

  _SetRow _rowFor(ExerciseLog x, int n) {
    final logged = x.sets.where((s) => s.setNumber == n).firstOrNull;
    final source =
        logged ??
        (x.previous.isEmpty
            ? null
            : x.previous[(n - 1).clamp(0, x.previous.length - 1)]);
    final value = source?.reps ?? x.plannedReps;
    return _SetRow(
      kg: source?.weightKg == null ? '' : fitKg(source!.weightKg!),
      value: value?.toString() ?? '',
      done: logged != null,
      warmup: logged?.warmup ?? source?.warmup ?? false,
    );
  }

  int get _saved => _rows.values.expand((x) => x).where((r) => r.done).length;

  /// Marks the set and moves one pair of plates; call inside setState.
  void _mark(ExerciseLog x, _SetRow row, bool done) {
    final kind = _log!.exercises.indexOf(x);
    if (done) {
      _plates
        ..length = _saved
        ..add(kind);
    } else {
      // The pair that leaves goes last, the bar only takes off the outer one.
      final at = _plates.lastIndexOf(kind, _saved - 1);
      if (at >= 0) _plates.insert(_saved - 1, _plates.removeAt(at));
    }
    row.done = done;
  }

  Future<void> _toggle(ExerciseLog x, int index) async {
    final row = _rows[x.exerciseId]![index];
    if (row.saving) return;
    final setNumber = index + 1;
    setState(() => row.saving = true);
    try {
      if (row.done) {
        await widget.apiClient.deleteSet(
          widget.sessionId,
          x.exerciseId,
          setNumber,
        );
        // The numbers stay in the row, so leaving now must warn again.
        if (mounted) {
          setState(() {
            _mark(x, row, false);
            row.edited = true;
          });
        }
        return;
      }
      final value = int.tryParse(row.value.text.trim());
      if (value == null) {
        _snack('Nhập số lần của hiệp');
        return;
      }
      final kg = double.tryParse(row.kg.text.trim().replaceAll(',', '.'));
      await widget.apiClient.saveSet(
        widget.sessionId,
        LoggedSet(
          exerciseId: x.exerciseId,
          setNumber: setNumber,
          reps: value,
          weightKg: x.usesWeight ? kg : null,
          warmup: row.warmup,
        ),
      );
      if (!mounted) return;
      setState(() {
        _mark(x, row, true);
        row.edited = false;
      });
      _startRest(x.restSeconds);
    } on ApiException catch (e) {
      _snack(e.message);
    } catch (_) {
      _snack('Không lưu được hiệp, hãy thử lại');
    } finally {
      if (mounted) setState(() => row.saving = false);
    }
  }

  void _startRest(int seconds) {
    _restTimer?.cancel();
    _restTotal = seconds;
    _restLeft.value = seconds;
    _restTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      _restLeft.value--;
      if (_restLeft.value <= 0) {
        t.cancel();
        // The member is usually not looking at the screen between sets.
        HapticFeedback.vibrate();
      }
    });
  }

  void _skipRest() {
    _haptic();
    _restTimer?.cancel();
    _restLeft.value = 0;
  }

  void _addSet(ExerciseLog x) {
    final rows = _rows[x.exerciseId]!;
    final last = rows.last;
    setState(() {
      _folding.remove(x.exerciseId)?.dispose();
      rows.add(_SetRow(kg: last.kg.text, value: last.value.text, added: true));
    });
  }

  Future<void> _removeSet(ExerciseLog x) async {
    final rows = _rows[x.exerciseId]!;
    if (rows.length <= 1) return;
    final last = rows.last;
    try {
      if (last.done) {
        await widget.apiClient.deleteSet(
          widget.sessionId,
          x.exerciseId,
          rows.length,
        );
      }
      if (!mounted) return;
      setState(() {
        if (last.done) _mark(x, last, false);
        rows.remove(last);
        _folding.remove(x.exerciseId)?.dispose();
        _folding[x.exerciseId] = last;
      });
    } on ApiException catch (e) {
      _snack(e.message);
    } catch (_) {
      _snack('Không xóa được hiệp tập, hãy thử lại');
    }
  }

  Future<void> _finish() async {
    // Finishing replaces this page, so typed but unticked sets would be lost without a word.
    if (_rows.values.any((rows) => rows.any((r) => r.saving))) return;
    if (_unsaved) {
      _snack(
        'Còn hiệp đã nhập số nhưng chưa bấm ✓. Bấm ✓ để lưu, hoặc xóa số đó.',
      );
      return;
    }
    setState(() => _finishing = true);
    try {
      final summary = await widget.apiClient.finishSession(
        widget.sessionId,
        _startedAt,
      );
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => WorkoutSummaryPage(
            summary: summary,
            plates: _plates.take(_saved).toList(),
          ),
        ),
      );
    } on ApiException catch (e) {
      _snack(e.message);
    } catch (_) {
      _snack('Không kết thúc được buổi tập, hãy thử lại');
    } finally {
      if (mounted) setState(() => _finishing = false);
    }
  }

  Future<void> _checkForm(ExerciseLog x) async {
    final reps =
        await (widget.squatCheck ??
            (context, x) => openSquatCheck(
              context,
              api: widget.apiClient,
              sessionId: widget.sessionId,
              exerciseId: x.exerciseId,
              exerciseName: x.name,
            ))(context, x);
    if (reps == null || !mounted) return;
    final rows = _rows[x.exerciseId]!;
    var index = rows.indexWhere((r) => !r.done);
    if (index < 0) {
      _addSet(x);
      index = rows.length - 1;
    }
    setState(
      () => rows[index]
        ..value.text = '$reps'
        ..edited = true,
    );
    _snack('Đã điền $reps lần vào hiệp ${index + 1}. Bấm ✓ để lưu hiệp.');
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  // A cleared field counts as dropped, so "xóa số đó" in the finish hint really clears the warning.
  bool get _unsaved => _rows.values.any(
    (rows) =>
        rows.any((r) => r.edited && !r.done && r.value.text.trim().isNotEmpty),
  );

  Future<void> _confirmLeave() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rời buổi tập?'),
        content: const Text(
          'Có hiệp đã nhập số nhưng chưa bấm ✓, rời trang sẽ mất số đó. Các hiệp đã ✓ vẫn được lưu.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Ở lại'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Rời đi'),
          ),
        ],
      ),
    );
    if (leave == true && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final log = _log;
    final canEdit = log != null && sessionOpen(log.date, gymToday());
    final totalSets = log == null
        ? 0
        : log.exercises.fold<int>(
            0,
            (sum, x) => sum + (_rows[x.exerciseId]?.length ?? x.plannedSets),
          );
    final doneSets = _saved;
    // The bar stays in sight while the sets scroll, unless the keyboard needs the room.
    final view = MediaQuery.of(context);
    final showBar =
        log != null &&
        log.exercises.isNotEmpty &&
        view.size.height - view.viewInsets.bottom > 560;
    return PopScope(
      canPop: !_unsaved,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              FitBackHeader(
                'Buổi tập',
                trailing: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: FitColors.raised,
                    borderRadius: BorderRadius.circular(FitRadius.pill),
                  ),
                  child: _SessionClock(_startedAt),
                ),
              ),
              if (showBar)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: FitArt(
                    loadBarScene(_plates, totalSets),
                    seconds: 0.6,
                    replay: doneSets,
                    value: doneSets.toDouble(),
                    valueSeconds: 0.34,
                    valueCurve: ArtCurve.fall,
                    stripe: false,
                    board: const Size(358, 104),
                  ),
                ),
              Expanded(
                child: FitStateSwitcher(
                  child: _error != null
                      ? FitEmptyState(
                          key: const ValueKey('workout-log-error'),
                          icon: LucideIcons300.cloudOff,
                          message: _error!,
                          onAction: _load,
                        )
                      : log == null
                      ? const Center(
                          key: ValueKey('workout-log-loading'),
                          child: CircularProgressIndicator(),
                        )
                      : ListView(
                          key: ValueKey('workout-log-${log.sessionId}'),
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                          children: [
                            FitStaggerEntrance(
                              index: 0,
                              child: FitCard(
                                padding: const EdgeInsets.all(14),
                                child: Row(
                                  children: [
                                    FitProgressRing(
                                      progress: totalSets == 0
                                          ? 0
                                          : doneSets / totalSets,
                                      size: 56,
                                      strokeWidth: 6,
                                      color:
                                          doneSets == totalSets && totalSets > 0
                                          ? FitColors.positive
                                          : FitColors.accent,
                                      trackColor: FitColors.raised,
                                      semanticsLabel:
                                          'Đã ghi $doneSets trên $totalSets hiệp',
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          '$doneSets/$totalSets',
                                          style: FitText.number(
                                            16,
                                            color: FitColors.t1,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${fitWeekdayLong(log.date.weekday)}, ${fitShortDate(log.date)}',
                                            style: FitText.caption13,
                                          ),
                                          const SizedBox(height: 4),
                                          Wrap(
                                            crossAxisAlignment:
                                                WrapCrossAlignment.end,
                                            spacing: 6,
                                            children: [
                                              FitRollText(
                                                '$doneSets/$totalSets',
                                                style: FitText.number(
                                                  28,
                                                  color: FitColors.t1,
                                                ),
                                              ),
                                              Padding(
                                                padding: const EdgeInsets.only(
                                                  bottom: 2,
                                                ),
                                                child: Text(
                                                  'hiệp đã ghi',
                                                  style: FitText.label12,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            if (log.exercises.isEmpty)
                              Text(
                                'Ngày này không có bài trong kế hoạch',
                                style: FitText.body14,
                              ),
                            if (!canEdit) ...[
                              _note(
                                log.date.isAfter(gymToday())
                                    ? 'Buổi này chưa đến ngày nên chưa ghi được.'
                                    : 'Đã quá 7 ngày nên chỉ xem lại, không sửa được.',
                              ),
                              const SizedBox(height: 12),
                            ],
                            for (final (idx, x) in log.exercises.indexed) ...[
                              FitStaggerEntrance(
                                index: idx + 1,
                                child: _exerciseCard(x, canEdit),
                              ),
                              const SizedBox(height: 12),
                            ],
                            const SizedBox(height: 8),
                            if (canEdit && !log.completed)
                              FitButton(
                                label: 'Kết thúc buổi tập',
                                busy: _finishing,
                                onPressed: () {
                                  _haptic();
                                  _finish();
                                },
                              )
                            else if (log.completed)
                              _note(
                                canEdit
                                    ? 'Buổi đã kết thúc. Sửa hiệp vẫn được lưu, thời lượng giữ nguyên.'
                                    : 'Buổi đã kết thúc.',
                              ),
                          ],
                        ),
                ),
              ),
              ValueListenableBuilder(
                valueListenable: _restLeft,
                builder: (context, left, _) => FitStateSwitcher(
                  child: left > 0
                      ? _restBar(left)
                      : const SizedBox.shrink(key: ValueKey('rest-idle')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _note(String text) =>
      Text(text, style: FitText.caption13, textAlign: TextAlign.center);

  Widget _exerciseCard(ExerciseLog x, bool canEdit) {
    final rows = _rows[x.exerciseId]!;
    final doneInEx = rows.where((r) => r.done).length;
    final header = FitText.label12.copyWith(color: FitColors.t3);
    return FitCard(
      padding: const EdgeInsets.fromLTRB(12, 14, 8, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  x.name,
                  style: FitText.section15.copyWith(fontSize: 17),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: doneInEx == rows.length && rows.isNotEmpty
                      ? FitColors.positiveSoft
                      : FitColors.raised,
                  borderRadius: BorderRadius.circular(FitRadius.pill),
                ),
                child: Text(
                  '$doneInEx/${rows.length}',
                  style: FitText.number(
                    16,
                    color: doneInEx == rows.length && rows.isNotEmpty
                        ? FitColors.positive
                        : FitColors.t2,
                  ),
                ),
              ),
              if (x.supportsAi) ...[
                const SizedBox(width: 4),
                Semantics(
                  button: true,
                  label: 'Kiểm tra tư thế bằng AI',
                  child: IconButton(
                    tooltip: 'Kiểm tra tư thế bằng AI',
                    style: IconButton.styleFrom(
                      backgroundColor: FitColors.accentSoft,
                      minimumSize: const Size(48, 48),
                      fixedSize: const Size(48, 48),
                    ),
                    onPressed: () {
                      _haptic();
                      _checkForm(x);
                    },
                    icon: const Icon(
                      LucideIcons300.scanLine,
                      size: 20,
                      color: FitColors.accent,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 2),
          Text(
            '${x.muscleGroup} · nghỉ ${x.restSeconds} giây',
            style: FitText.label12,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              SizedBox(width: 28, child: Text('Hiệp', style: header)),
              Expanded(child: Text('Lần trước', style: header)),
              if (x.usesWeight)
                SizedBox(
                  width: 60,
                  child: Text('kg', style: header, textAlign: TextAlign.center),
                ),
              SizedBox(
                width: 56,
                child: Text('Lần', style: header, textAlign: TextAlign.center),
              ),
              const SizedBox(width: 48),
            ],
          ),
          for (final (i, row) in rows.indexed)
            FitHinge(
              key: ObjectKey(row),
              appear: row.added,
              child: _setRow(x, i, row, canEdit),
            ),
          if (_folding[x.exerciseId] case final row?)
            FitHinge(
              key: ObjectKey(row),
              open: false,
              appear: false,
              onClosed: () => setState(() {
                _folding.remove(x.exerciseId);
                row.dispose();
              }),
              child: IgnorePointer(child: _setRow(x, rows.length, row, false)),
            ),
          if (canEdit)
            Wrap(
              spacing: 4,
              children: [
                TextButton.icon(
                  style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                  onPressed: () {
                    _haptic();
                    _addSet(x);
                  },
                  icon: const Icon(LucideIcons300.plus, size: 16),
                  label: const Text('Thêm hiệp'),
                ),
                if (rows.length > 1)
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: () {
                      _haptic();
                      _removeSet(x);
                    },
                    icon: const Icon(LucideIcons300.minus, size: 16),
                    label: const Text('Bớt hiệp'),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _setRow(ExerciseLog x, int i, _SetRow row, bool canEdit) {
    final n = i + 1;
    final prev = x.previous.where((s) => s.setNumber == n).firstOrNull;
    final prevText = prev == null
        ? '—'
        : prev.weightKg == null
        ? '${prev.reps} lần'
        : '${fitKg(prev.weightKg!)} kg × ${prev.reps}';
    final muted = row.warmup;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final animDuration = reduceMotion ? Duration.zero : FitMotion.press;
    return AnimatedContainer(
      duration: animDuration,
      curve: FitMotion.curve,
      margin: const EdgeInsets.only(top: 6),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: row.done ? FitColors.accent.withValues(alpha: 0.08) : null,
        borderRadius: BorderRadius.circular(FitRadius.control),
      ),
      child: _warmBand(
        muted,
        Column(
          children: [
            Row(
              children: [
                SizedBox(
                  width: 28,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$n',
                        style: FitText.number(20, color: FitColors.t2),
                      ),
                      if (muted)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: FitColors.card,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'KĐ',
                            style: FitText.label12.copyWith(
                              fontSize: 10,
                              color: FitColors.warn,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: Text(
                    prevText,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: FitText.caption13,
                  ),
                ),
                if (x.usesWeight)
                  SizedBox(
                    width: 60,
                    child: _field(
                      'kg-${x.exerciseId}-$n',
                      row,
                      row.kg,
                      row.done || !canEdit,
                      true,
                    ),
                  ),
                SizedBox(
                  width: 56,
                  child: _field(
                    'reps-${x.exerciseId}-$n',
                    row,
                    row.value,
                    row.done || !canEdit,
                    false,
                  ),
                ),
                SizedBox(
                  width: 48,
                  child: Semantics(
                    button: true,
                    label: row.done ? 'Bỏ đánh dấu hiệp $n' : 'Xong hiệp $n',
                    child: IconButton(
                      key: ValueKey('done-${x.exerciseId}-$n'),
                      tooltip: row.done
                          ? 'Bỏ đánh dấu hiệp $n'
                          : 'Xong hiệp $n',
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      onPressed: canEdit ? () => _toggle(x, i) : null,
                      icon: AnimatedContainer(
                        duration: animDuration,
                        curve: FitMotion.curve,
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: row.done ? FitColors.accent : FitColors.raised,
                          borderRadius: BorderRadius.circular(FitRadius.chip),
                        ),
                        alignment: Alignment.center,
                        child: row.done
                            ? const FitDrawnCheck(size: 18)
                            : const Icon(
                                LucideIcons300.check,
                                size: 18,
                                color: FitColors.t3,
                              ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            MergeSemantics(
              child: Row(
                children: [
                  const SizedBox(width: 28),
                  Text(
                    'Khởi động',
                    style: FitText.label12.copyWith(
                      color: muted ? FitColors.t1 : FitColors.t3,
                    ),
                  ),
                  const SizedBox(width: 6),
                  SizedBox(
                    height: 28,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Switch(
                        key: Key('warmup-${x.exerciseId}-$n'),
                        value: row.warmup,
                        onChanged: canEdit && !row.done
                            ? (v) => setState(() => row.warmup = v)
                            : null,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Warm-up rows heat up from left to right.
  Widget _warmBand(bool warm, Widget child) => Stack(
    children: [
      Positioned.fill(
        child: AnimatedFractionallySizedBox(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 450),
          curve: FitMotion.curve,
          alignment: Alignment.centerLeft,
          widthFactor: warm ? 1 : 0,
          child: const ColoredBox(color: FitColors.warnSoft),
        ),
      ),
      Padding(padding: const EdgeInsets.symmetric(vertical: 2), child: child),
    ],
  );

  Widget _field(
    String key,
    _SetRow row,
    TextEditingController c,
    bool readOnly,
    bool decimal,
  ) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4),
    child: TextField(
      key: ValueKey(key),
      controller: c,
      readOnly: readOnly,
      // setState so the leave guard (PopScope) sees the change at once.
      onChanged: (_) {
        if (!row.edited) setState(() => row.edited = true);
      },
      textAlign: TextAlign.center,
      keyboardType: TextInputType.numberWithOptions(decimal: decimal),
      inputFormatters: [
        FilteringTextInputFormatter.allow(
          decimal ? RegExp(r'[0-9.,]') : RegExp(r'[0-9]'),
        ),
      ],
      style: FitText.number(
        20,
        color: row.warmup ? FitColors.t3 : FitColors.t1,
      ),
      decoration: const InputDecoration(
        isDense: true,
        contentPadding: EdgeInsets.symmetric(vertical: 8),
      ),
    ),
  );

  Widget _restBar(int left) => Container(
    key: const ValueKey('rest-active'),
    color: FitColors.t1,
    padding: const EdgeInsets.fromLTRB(20, 10, 12, 10),
    child: Row(
      children: [
        FitProgressRing(
          progress: left / _restTotal,
          size: 36,
          strokeWidth: 4,
          color: FitColors.accent,
          trackColor: FitColors.fieldLine,
          semanticsLabel: 'Còn $left giây nghỉ',
        ),
        const SizedBox(width: 12),
        Text(
          'Nghỉ',
          style: FitText.body15.copyWith(color: FitColors.onDarkMuted),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                _clock(left),
                style: FitText.number(34, color: FitColors.onAccent),
              ),
            ),
          ),
        ),
        TextButton(
          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: _skipRest,
          child: Text(
            'Bỏ qua',
            style: FitText.body15.copyWith(color: FitColors.onAccent),
          ),
        ),
      ],
    ),
  );
}
