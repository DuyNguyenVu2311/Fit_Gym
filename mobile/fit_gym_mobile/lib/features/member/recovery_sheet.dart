import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/network/api_client.dart';
import '../../core/ui/fit_effects.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import 'progress_models.dart';

/// Opens the rest check-in bottom sheet (giờ ngủ, năng lượng, đau cơ).
/// Returns [RecoveryAdvice] when saved, or null if dismissed.
Future<RecoveryAdvice?> showRecoverySheet(
  BuildContext context,
  ApiClient api,
) => showModalBottomSheet<RecoveryAdvice>(
  context: context,
  isScrollControlled: true,
  builder: (_) => _RecoverySheet(api: api),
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
  const _RecoverySheet({required this.api});

  final ApiClient api;

  @override
  State<_RecoverySheet> createState() => _RecoverySheetState();
}

class _RecoverySheetState extends State<_RecoverySheet> {
  double _sleepHours = 7.0;
  int _energy = 3;
  int _soreness = 2;
  bool _saving = false;
  String? _error;
  RecoveryAdvice? _savedAdvice;
  bool _popped = false;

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

  Future<void> _save() async {
    if (_saving || _savedAdvice != null) return;
    _haptic();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final advice = await widget.api.saveRecovery(
        _sleepHours,
        _energy,
        _soreness,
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
                            max: 12,
                            divisions: 24,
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
                  FitStaggerEntrance(
                    index: 3,
                    child: FitCard(
                      padding: const EdgeInsets.all(14),
                      child: _scaleSelector(
                        title: 'Đau cơ',
                        hint: '1 không đau · 5 rất đau',
                        value: _soreness,
                        keyPrefix: 'recovery-soreness',
                        onSelect: (v) => setState(() => _soreness = v),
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
                      onPressed: _saving ? null : _save,
                    ),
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
