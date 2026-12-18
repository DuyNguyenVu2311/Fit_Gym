import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/network/api_client.dart';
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
  }) : kg = TextEditingController(text: kg),
       value = TextEditingController(text: value);

  final TextEditingController kg, value;
  // Typed by the member but not saved with ✓ yet; leaving the page would lose it.
  bool done, warmup, saving = false, edited = false;

  void dispose() {
    kg.dispose();
    value.dispose();
  }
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
  SessionLog? _log;
  String? _error;
  bool _finishing = false;
  Timer? _ticker, _restTimer;
  int _restLeft = 0;

  @override
  void initState() {
    super.initState();
    _load();
    _ticker = Timer.periodic(
      const Duration(seconds: 1),
      (_) => mounted ? setState(() {}) : null,
    );
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _restTimer?.cancel();
    for (final rows in _rows.values) {
      for (final row in rows) {
        row.dispose();
      }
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
        for (final x in log.exercises) {
          _rows[x.exerciseId] = _buildRows(x);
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
            row.done = false;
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
        row.done = true;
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
    setState(() => _restLeft = seconds);
    _restTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _restLeft--);
      if (_restLeft <= 0) {
        t.cancel();
        // The member is usually not looking at the screen between sets.
        HapticFeedback.vibrate();
      }
    });
  }

  void _skipRest() {
    _restTimer?.cancel();
    setState(() => _restLeft = 0);
  }

  void _addSet(ExerciseLog x) {
    final rows = _rows[x.exerciseId]!;
    final last = rows.last;
    setState(() => rows.add(_SetRow(kg: last.kg.text, value: last.value.text)));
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
      setState(() => rows.removeLast());
      last.dispose();
    } on ApiException catch (e) {
      _snack(e.message);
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
          builder: (_) => WorkoutSummaryPage(summary: summary),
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

  String _clock(int seconds) =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final log = _log;
    final elapsed = DateTime.now().difference(_startedAt).inSeconds;
    final canEdit = log != null && sessionOpen(log.date, gymToday());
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
                trailing: Text(
                  _clock(elapsed),
                  style: FitText.number(22, color: FitColors.t2),
                ),
              ),
              Expanded(
                child: _error != null
                    ? FitEmptyState(
                        icon: LucideIcons300.cloudOff,
                        message: _error!,
                        onAction: _load,
                      )
                    : log == null
                    ? const Center(child: CircularProgressIndicator())
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                        children: [
                          Text(
                            '${fitWeekdayLong(log.date.weekday)}, ${fitShortDate(log.date)}',
                            style: FitText.caption13,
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
                          for (final x in log.exercises) ...[
                            _exerciseCard(x, canEdit),
                            const SizedBox(height: 12),
                          ],
                          const SizedBox(height: 8),
                          if (canEdit && !log.completed)
                            FitButton(
                              label: 'Kết thúc buổi tập',
                              busy: _finishing,
                              onPressed: _finish,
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
              if (_restLeft > 0) _restBar(),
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
    final header = FitText.label12.copyWith(color: FitColors.t3);
    return FitCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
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
              if (x.supportsAi)
                IconButton(
                  tooltip: 'Kiểm tra tư thế bằng AI',
                  onPressed: () => _checkForm(x),
                  icon: const Icon(
                    LucideIcons300.scanLine,
                    size: 20,
                    color: FitColors.accent,
                  ),
                ),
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
              SizedBox(width: 32, child: Text('Hiệp', style: header)),
              Expanded(child: Text('Lần trước', style: header)),
              if (x.usesWeight)
                SizedBox(
                  width: 64,
                  child: Text('kg', style: header, textAlign: TextAlign.center),
                ),
              SizedBox(
                width: 60,
                child: Text(
                  'Lần',
                  style: header,
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(width: 48),
            ],
          ),
          for (final (i, row) in rows.indexed) _setRow(x, i, row, canEdit),
          if (canEdit)
            Wrap(
              children: [
                TextButton.icon(
                  onPressed: () => _addSet(x),
                  icon: const Icon(LucideIcons300.plus, size: 16),
                  label: const Text('Thêm hiệp'),
                ),
                if (rows.length > 1)
                  TextButton.icon(
                    onPressed: () => _removeSet(x),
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
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.symmetric(vertical: 2),
      decoration: BoxDecoration(
        color: row.done ? FitColors.accent.withValues(alpha: 0.08) : null,
        borderRadius: BorderRadius.circular(FitRadius.control),
      ),
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(
                width: 32,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$n',
                      style: FitText.number(
                        20,
                        color: muted ? FitColors.t3 : FitColors.t2,
                      ),
                    ),
                    if (muted)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: FitColors.raised,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          'KĐ',
                          style: FitText.label12.copyWith(
                            fontSize: 10,
                            color: FitColors.t3,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: Text(
                  prevText,
                  style: FitText.caption13.copyWith(
                    color: muted ? FitColors.t3 : null,
                  ),
                ),
              ),
              if (x.usesWeight)
                SizedBox(
                  width: 64,
                  child: _field(
                    'kg-${x.exerciseId}-$n',
                    row,
                    row.kg,
                    row.done || !canEdit,
                    true,
                  ),
                ),
              SizedBox(
                width: 60,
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
                child: IconButton(
                  key: ValueKey('done-${x.exerciseId}-$n'),
                  tooltip: row.done ? 'Bỏ đánh dấu hiệp $n' : 'Xong hiệp $n',
                  onPressed: canEdit ? () => _toggle(x, i) : null,
                  icon: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: row.done ? FitColors.accent : FitColors.raised,
                      borderRadius: BorderRadius.circular(FitRadius.chip),
                    ),
                    child: Icon(
                      LucideIcons300.check,
                      size: 18,
                      color: row.done ? FitColors.onAccent : FitColors.t3,
                    ),
                  ),
                ),
              ),
            ],
          ),
          Row(
            children: [
              const SizedBox(width: 32),
              Text(
                'Khởi động',
                style: FitText.label12.copyWith(
                  color: muted ? FitColors.t2 : FitColors.t3,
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
        ],
      ),
    );
  }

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
      style: FitText.number(20, color: row.warmup ? FitColors.t3 : FitColors.t1),
      decoration: const InputDecoration(
        isDense: true,
        contentPadding: EdgeInsets.symmetric(vertical: 8),
      ),
    ),
  );

  Widget _restBar() => Container(
    color: FitColors.t1,
    padding: const EdgeInsets.fromLTRB(20, 10, 12, 10),
    child: Row(
      children: [
        Text(
          'Nghỉ',
          style: FitText.body15.copyWith(color: FitColors.onDarkMuted),
        ),
        const SizedBox(width: 12),
        Text(
          _clock(_restLeft),
          style: FitText.number(32, color: FitColors.onAccent),
        ),
        const Spacer(),
        TextButton(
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
