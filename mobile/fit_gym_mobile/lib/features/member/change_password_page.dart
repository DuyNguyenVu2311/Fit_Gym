import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/network/api_client.dart';
import '../../core/ui/fit_art.dart';
import '../../core/ui/fit_art_scenes.dart';
import '../../core/ui/fit_effects.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';

class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({
    super.key,
    required this.apiClient,
    required this.onPasswordChanged,
  });
  final ApiClient apiClient;
  final VoidCallback onPasswordChanged;

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  bool _saving = false;
  String? _error;

  // Pins of the drawn lock: one per rule, before and after the last change.
  List<bool> _was = List.filled(_rules.length, false);
  List<bool> _now = List.filled(_rules.length, false);
  int _step = 0;

  @override
  void initState() {
    super.initState();
    _next.addListener(_movePins);
  }

  void _movePins() {
    final met = [for (final (_, test) in _rules) test(_next.text)];
    if (listEquals(met, _now)) return;
    setState(() {
      _was = _now;
      _now = met;
      _step++;
    });
  }

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.apiClient.changePassword(
        _current.text,
        _next.text,
        _confirm.text,
      );
      if (!mounted) return;
      setState(() => _saving = false);
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          icon: const FitCompletionBurst(size: 52),
          title: const Text('Đã cập nhật mật khẩu'),
          content: const Text('Vui lòng đăng nhập lại bằng mật khẩu mới'),
          actions: [
            TextButton(
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: () => Navigator.pop(context),
              child: const Text('Đăng nhập lại'),
            ),
          ],
        ),
      );
      widget.onPasswordChanged();
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Không đổi được mật khẩu, hãy thử lại');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  static final _rules = <(String, bool Function(String))>[
    ('Ít nhất 8 ký tự', (v) => v.length >= 8),
    ('Có chữ hoa', (v) => v.contains(RegExp('[A-Z]'))),
    ('Có chữ thường', (v) => v.contains(RegExp('[a-z]'))),
    ('Có chữ số', (v) => v.contains(RegExp('[0-9]'))),
    ('Có ký tự đặc biệt', (v) => v.contains(RegExp(r'[^A-Za-z0-9]'))),
  ];

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final animDuration = reduceMotion ? Duration.zero : FitMotion.press;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const FitBackHeader('Đổi mật khẩu'),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FitStaggerEntrance(
                        index: 0,
                        child: Text(
                          'Sau khi đổi, bạn đăng nhập lại bằng mật khẩu mới',
                          style: FitText.body14,
                        ),
                      ),
                      const SizedBox(height: 16),
                      FitArt(
                        lockScene(_was, _now, _step),
                        value: _step.toDouble(),
                        valueSeconds: 0.6,
                        valueCurve: Curves.linear,
                      ),
                      const SizedBox(height: 16),
                      FitStaggerEntrance(
                        index: 1,
                        child: FitCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _field('Mật khẩu hiện tại', _current),
                              const SizedBox(height: 20),
                              _field('Mật khẩu mới', _next),
                              const SizedBox(height: 14),
                              ValueListenableBuilder<TextEditingValue>(
                                valueListenable: _next,
                                builder: (_, value, _) {
                                  final results = [
                                    for (final (_, test) in _rules)
                                      test(value.text),
                                  ];
                                  final metCount = results
                                      .where((ok) => ok)
                                      .length;
                                  final allMet = metCount == _rules.length;
                                  return Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: FitColors.bg,
                                      borderRadius: BorderRadius.circular(
                                        FitRadius.button,
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Row(
                                                children: [
                                                  for (
                                                    var i = 0;
                                                    i < _rules.length;
                                                    i++
                                                  ) ...[
                                                    if (i > 0)
                                                      const SizedBox(width: 4),
                                                    Expanded(
                                                      child: AnimatedContainer(
                                                        duration: animDuration,
                                                        curve: FitMotion.curve,
                                                        height: 5,
                                                        decoration: BoxDecoration(
                                                          color: i < metCount
                                                              ? (allMet
                                                                    ? FitColors
                                                                          .positive
                                                                    : FitColors
                                                                          .accent)
                                                              : FitColors.line,
                                                          borderRadius:
                                                              BorderRadius.circular(
                                                                FitRadius.pill,
                                                              ),
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Text(
                                                '$metCount/${_rules.length}',
                                                style: FitText.number(
                                                  18,
                                                  color: allMet
                                                      ? FitColors.positive
                                                      : FitColors.t2,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 10),
                                        for (final (i, rule) in _rules.indexed)
                                          _rule(
                                            rule.$1,
                                            results[i],
                                            animDuration,
                                          ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(height: 20),
                              _field(
                                'Nhập lại mật khẩu mới',
                                _confirm,
                                validator: (value) => value != _next.text
                                    ? 'Mật khẩu xác nhận không khớp'
                                    : null,
                              ),
                            ],
                          ),
                        ),
                      ),
                      FitStateSwitcher(
                        child: _error != null
                            ? Padding(
                                key: ValueKey('err-${_error!}'),
                                padding: const EdgeInsets.only(top: 16),
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: FitColors.negativeSoft,
                                    borderRadius: BorderRadius.circular(
                                      FitRadius.button,
                                    ),
                                  ),
                                  child: Text(
                                    _error!,
                                    style: FitText.body14.copyWith(
                                      color: FitColors.negative,
                                    ),
                                  ),
                                ),
                              )
                            : const SizedBox.shrink(key: ValueKey('no-err')),
                      ),
                      const SizedBox(height: 24),
                      FitStaggerEntrance(
                        index: 2,
                        child: FitButton(
                          label: 'Cập nhật mật khẩu',
                          busy: _saving,
                          onPressed: _save,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _rule(String label, bool met, Duration duration) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        Icon(
          met ? LucideIcons300.circleCheck : LucideIcons300.circle,
          size: 16,
          color: met ? FitColors.positive : FitColors.t3,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: AnimatedDefaultTextStyle(
            duration: duration,
            style: FitText.caption13.copyWith(
              color: met ? FitColors.t1 : FitColors.t2,
              fontWeight: met ? FontWeight.w500 : FontWeight.w400,
            ),
            child: Text(label),
          ),
        ),
      ],
    ),
  );

  Widget _field(
    String label,
    TextEditingController controller, {
    String? Function(String?)? validator,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: FitText.caption13),
      const SizedBox(height: 8),
      TextFormField(
        controller: controller,
        obscureText: true,
        autocorrect: false,
        enableSuggestions: false,
        validator: (value) => value == null || value.isEmpty
            ? 'Nhập ${label.toLowerCase()}'
            : validator?.call(value),
      ),
    ],
  );
}
