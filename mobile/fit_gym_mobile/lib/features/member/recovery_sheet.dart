import 'package:flutter/material.dart';

import '../../core/network/api_client.dart';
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

  Future<void> _save() async {
    if (_saving) return;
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
      if (mounted) Navigator.pop(context, advice);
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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Check-in nghỉ ngơi', style: FitText.title22),
          const SizedBox(height: 4),
          Text(
            'Hội viên tự khai để điều chỉnh mức tập hôm nay',
            style: FitText.caption13,
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Giờ ngủ đêm qua', style: FitText.section15),
              Text(
                '${fmtNumber(_sleepHours)} giờ',
                style: FitText.number(22, color: FitColors.accent),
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
                : (v) => setState(() => _sleepHours = (v * 2).round() / 2),
          ),
          const SizedBox(height: 12),
          _scaleSelector(
            title: 'Năng lượng',
            hint: '1 rất mệt · 5 sung sức',
            value: _energy,
            keyPrefix: 'recovery-energy',
            onSelect: (v) => setState(() => _energy = v),
          ),
          const SizedBox(height: 16),
          _scaleSelector(
            title: 'Đau cơ',
            hint: '1 không đau · 5 rất đau',
            value: _soreness,
            keyPrefix: 'recovery-soreness',
            onSelect: (v) => setState(() => _soreness = v),
          ),
          if (_error != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: FitColors.negativeSoft,
                borderRadius: BorderRadius.circular(FitRadius.control),
              ),
              child: Text(
                _error!,
                style: FitText.caption13.copyWith(color: FitColors.negative),
              ),
            ),
          ],
          const SizedBox(height: 18),
          FitButton(
            key: const Key('recovery-save'),
            label: _saving ? 'Đang lưu…' : 'Lưu',
            busy: _saving,
            onPressed: _saving ? null : _save,
          ),
        ],
      ),
    ),
  );

  Widget _scaleSelector({
    required String title,
    required String hint,
    required int value,
    required String keyPrefix,
    required ValueChanged<int> onSelect,
  }) => Column(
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
      const SizedBox(height: 8),
      Row(
        children: [
          for (var i = 1; i <= 5; i++) ...[
            if (i > 1) const SizedBox(width: 8),
            Expanded(
              child: Semantics(
                button: true,
                selected: value == i,
                label: '$title mức $i',
                child: InkWell(
                  key: Key('$keyPrefix-$i'),
                  borderRadius: BorderRadius.circular(FitRadius.control),
                  onTap: _saving ? null : () => onSelect(i),
                  child: Container(
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: value == i ? FitColors.accent : FitColors.raised,
                      borderRadius: BorderRadius.circular(FitRadius.control),
                      border: Border.all(
                        color: value == i ? FitColors.accent : FitColors.line,
                      ),
                    ),
                    child: Text(
                      '$i',
                      style: FitText.number(
                        20,
                        color: value == i ? FitColors.onAccent : FitColors.t1,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    ],
  );
}
