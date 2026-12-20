import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/network/api_client.dart';
import '../../core/ui/fit_effects.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import '../../core/ui/muscle_groups.dart';
import 'progress_models.dart';

/// Opens the daily check-in bottom sheet (cân nặng, giờ ngủ, sức khỏe, tâm trạng, năng lượng, đau cơ 10 nhóm).
/// Returns [RecoveryAdvice] when saved, or null if dismissed or deferred.
Future<RecoveryAdvice?> showRecoverySheet(
  BuildContext context,
  ApiClient api, {
  RecoveryCheckIn? initial,
  VoidCallback? onDeferred,
}) => showModalBottomSheet<RecoveryAdvice>(
  context: context,
  isScrollControlled: true,
  builder: (_) => _RecoverySheet(
    api: api,
    initial: initial,
    onDeferred: onDeferred,
  ),
);

/// Displays the server's recovery advice in a SnackBar; uses [FitColors.warn] when [RecoveryAdvice.reduceLoad] is true.
void showRecoveryAdviceSnackBar(BuildContext context, RecoveryAdvice advice) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(advice.message),
        backgroundColor: advice.reduceLoad ? FitColors.warn : null,
      ),
    );
}

class _RecoverySheet extends StatefulWidget {
  const _RecoverySheet({required this.api, this.initial, this.onDeferred});

  final ApiClient api;
  final RecoveryCheckIn? initial;
  final VoidCallback? onDeferred;

  @override
  State<_RecoverySheet> createState() => _RecoverySheetState();
}

class _RecoverySheetState extends State<_RecoverySheet> {
  static const _healthOptions = [
    ('Khoe', 'Khỏe'),
    ('Met', 'Mệt'),
    ('Om', 'Ốm'),
  ];

  late final TextEditingController _weightController;
  late double _sleepHours;
  late int _energy;
  late int _soreness;
  late String _health;
  late int _mood;
  final Map<MuscleGroup, int> _muscleSoreness = {};
  bool _saving = false;
  bool _deferring = false;
  String? _error;
  RecoveryAdvice? _savedAdvice;
  bool _popped = false;

  @override
  void initState() {
    super.initState();
    final init = widget.initial;
    _sleepHours = init?.sleepHours.clamp(0.0, 16.0).toDouble() ?? 7.0;
    _energy = init?.energy.clamp(1, 5) ?? 3;
    _soreness = init?.soreness.clamp(1, 5) ?? 2;
    _health = init?.health ?? 'Khoe';
    _mood = init?.mood.clamp(1, 5) ?? 3;
    _weightController = TextEditingController(
      text: init?.weightKg != null ? init!.weightKg!.toStringAsFixed(1) : '',
    );
    if (init != null) {
      for (final entry in init.muscleSoreness) {
        final match = MuscleGroup.values.where((g) => g.label == entry.group);
        if (match.isNotEmpty) {
          _muscleSoreness[match.first] = entry.level.clamp(1, 5);
        }
      }
    }
  }

  @override
  void dispose() {
    _weightController.dispose();
    super.dispose();
  }

  void _haptic() {
    if (!MediaQuery.disableAnimationsOf(context)) {
      HapticFeedback.lightImpact();
    }
  }

  void _completeWith(RecoveryAdvice advice) {
    if (_popped || !mounted) return;
    _popped = true;
    Navigator.pop(context, advice);
  }

  Future<void> _defer() async {
    if (_saving || _deferring || _savedAdvice != null) return;
    setState(() {
      _deferring = true;
      _error = null;
    });
    try {
      await widget.api.deferDailyCheckIn();
      widget.onDeferred?.call();
      if (mounted && !_popped) {
        _popped = true;
        Navigator.pop(context, null);
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Không hoãn được check-in, hãy thử lại');
      }
    } finally {
      if (mounted) setState(() => _deferring = false);
    }
  }

  Future<void> _save() async {
    if (_saving || _deferring || _savedAdvice != null) return;
    double? weightKg;
    final rawWeight = _weightController.text.trim().replaceAll(',', '.');
    if (rawWeight.isNotEmpty) {
      weightKg = double.tryParse(rawWeight);
      if (weightKg == null || weightKg < 20 || weightKg > 300) {
        setState(() => _error = 'Cân nặng hợp lệ từ 20 đến 300 kg');
        return;
      }
    }
    _haptic();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final groups = [
        for (final entry in _muscleSoreness.entries)
          if (entry.value > 1)
            MuscleSorenessEntry(group: entry.key.label, level: entry.value),
      ];
      final advice = await widget.api.saveRecovery(
        _sleepHours,
        _energy,
        _soreness,
        health: _health,
        mood: _mood,
        weightKg: weightKg,
        muscleSoreness: groups,
      );
      if (!mounted) return;
      _haptic();
      setState(() => _savedAdvice = advice);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Không lưu được check-in, hãy thử lại');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: FitStateSwitcher(
        child: _savedAdvice != null
            ? Padding(
                key: const ValueKey('recovery-done'),
                padding: const EdgeInsets.symmetric(vertical: 28),
                child: Center(
                  child: FitCompletionBurst(
                    size: 72,
                    color: FitColors.positive,
                    softColor: FitColors.positiveSoft,
                    label: 'Đã lưu check-in nghỉ ngơi',
                    onCompleted: () => _completeWith(_savedAdvice!),
                  ),
                ),
              )
            : Column(
                key: const ValueKey('recovery-form'),
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FitStaggerEntrance(
                    index: 0,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Check-in nghỉ ngơi', style: FitText.title22),
                        const SizedBox(height: 4),
                        Text(
                          'Hội viên tự khai để điều chỉnh mức tập hôm nay',
                          style: FitText.caption13,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  FitStaggerEntrance(
                    index: 1,
                    child: FitCard(
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Text(
                                  'Giờ ngủ đêm qua',
                                  style: FitText.section15,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${fmtNumber(_sleepHours)} giờ',
                                style: FitText.number(
                                  28,
                                  color: FitColors.accent,
                                ),
                              ),
                            ],
                          ),
                          Slider(
                            key: const Key('recovery-sleep'),
                            value: _sleepHours,
                            min: 0,
                            max: 16,
                            divisions: 32,
                            activeColor: FitColors.accent,
                            label: '${fmtNumber(_sleepHours)} giờ',
                            onChanged: _saving
                                ? null
                                : (v) {
                                    final next = (v * 2).round() / 2;
                                    if (next != _sleepHours) {
                                      _haptic();
                                      setState(() => _sleepHours = next);
                                    }
                                  },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FitCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Sức khỏe hôm nay', style: FitText.section15),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            for (final (i, item) in _healthOptions.indexed) ...[
                              if (i > 0) const SizedBox(width: 8),
                              Expanded(
                                child: ChoiceChip(
                                  key: ValueKey('recovery-health-${item.$1}'),
                                  label: Center(child: Text(item.$2)),
                                  selected: _health == item.$1,
                                  onSelected: _saving
                                      ? null
                                      : (_) => setState(() => _health = item.$1),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          key: const ValueKey('recovery-weight'),
                          controller: _weightController,
                          enabled: !_saving,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Cân nặng hôm nay (kg, tùy chọn)',
                            hintText: '68.5',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  FitStaggerEntrance(
                    index: 2,
                    child: FitCard(
                      padding: const EdgeInsets.all(14),
                      child: _scaleSelector(
                        title: 'Năng lượng',
                        hint: '1 rất mệt · 5 sung sức',
                        value: _energy,
                        keyPrefix: 'recovery-energy',
                        onSelect: (v) => setState(() => _energy = v),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FitCard(
                    padding: const EdgeInsets.all(14),
                    child: _scaleSelector(
                      title: 'Tâm trạng',
                      hint: '1 căng thẳng · 5 thoải mái',
                      value: _mood,
                      keyPrefix: 'recovery-mood',
                      onSelect: (v) => setState(() => _mood = v),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FitStaggerEntrance(
                    index: 3,
                    child: FitCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _scaleSelector(
                            title: 'Đau cơ',
                            hint: '1 không đau · 5 rất đau',
                            value: _soreness,
                            keyPrefix: 'recovery-soreness',
                            onSelect: (v) => setState(() => _soreness = v),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Đau theo nhóm cơ (chạm để tăng mức 1–5)',
                            style: FitText.caption13,
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final group in MuscleGroup.values)
                                ActionChip(
                                  key: ValueKey('recovery-muscle-${group.name}'),
                                  backgroundColor:
                                      (_muscleSoreness[group] ?? 1) >= 4
                                      ? FitColors.warnSoft
                                      : (_muscleSoreness[group] ?? 1) > 1
                                      ? FitColors.accentSoft
                                      : FitColors.raised,
                                  label: Text(
                                    (_muscleSoreness[group] ?? 1) > 1
                                        ? '${group.label} · ${_muscleSoreness[group]}'
                                        : group.label,
                                  ),
                                  onPressed: _saving
                                      ? null
                                      : () {
                                          final current =
                                              _muscleSoreness[group] ?? 1;
                                          final next = current >= 5
                                              ? 1
                                              : current + 1;
                                          setState(() {
                                            if (next == 1) {
                                              _muscleSoreness.remove(group);
                                            } else {
                                              _muscleSoreness[group] = next;
                                            }
                                          });
                                        },
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  FitStateSwitcher(
                    child: _error != null
                        ? Padding(
                            key: ValueKey(_error),
                            padding: const EdgeInsets.only(top: 14),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: FitColors.negativeSoft,
                                borderRadius: BorderRadius.circular(
                                  FitRadius.control,
                                ),
                              ),
                              child: Text(
                                _error!,
                                style: FitText.caption13.copyWith(
                                  color: FitColors.negative,
                                ),
                              ),
                            ),
                          )
                        : const SizedBox.shrink(
                            key: ValueKey('recovery-no-error'),
                          ),
                  ),
                  const SizedBox(height: 18),
                  FitStaggerEntrance(
                    index: 4,
                    child: FitButton(
                      key: const Key('recovery-save'),
                      label: _saving ? 'Đang lưu…' : 'Lưu',
                      busy: _saving,
                      onPressed: _saving || _deferring ? null : _save,
                    ),
                  ),
                  const SizedBox(height: 8),
                  FitButton(
                    key: const ValueKey('recovery-defer'),
                    label: 'Để sau',
                    kind: FitButtonKind.ghost,
                    busy: _deferring,
                    onPressed: _saving || _deferring ? null : _defer,
                  ),
                ],
              ),
      ),
    ),
  );

  Widget _scaleSelector({
    required String title,
    required String hint,
    required int value,
    required String keyPrefix,
    required ValueChanged<int> onSelect,
  }) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(child: Text(title, style: FitText.section15)),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                hint,
                style: FitText.label12,
                textAlign: TextAlign.end,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            for (var i = 1; i <= 5; i++) ...[
              if (i > 1) const SizedBox(width: 8),
              Expanded(
                child: Semantics(
                  button: true,
                  selected: value == i,
                  label: '$title mức $i',
                  excludeSemantics: true,
                  child: FitHapticPress(
                    key: Key('$keyPrefix-$i'),
                    enabled: !_saving,
                    scale: 0.94,
                    onTap: () => onSelect(i),
                    builder: (context, pressed) {
                      final selected = value == i;
                      return AnimatedContainer(
                        duration: reduceMotion
                            ? Duration.zero
                            : FitMotion.press,
                        curve: FitMotion.curve,
                        height: 48,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: selected
                              ? FitColors.accent
                              : pressed
                              ? FitColors.accentSoft
                              : FitColors.raised,
                          borderRadius: BorderRadius.circular(
                            FitRadius.control,
                          ),
                          border: Border.all(
                            color: selected || pressed
                                ? FitColors.accent
                                : FitColors.line,
                          ),
                        ),
                        child: Text(
                          '$i',
                          style: FitText.number(
                            22,
                            color: selected ? FitColors.onAccent : FitColors.t1,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
