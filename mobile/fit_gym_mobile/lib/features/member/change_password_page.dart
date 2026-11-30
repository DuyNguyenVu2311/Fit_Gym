import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/network/api_client.dart';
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
          title: const Text('Đã cập nhật mật khẩu'),
          content: const Text('Vui lòng đăng nhập lại bằng mật khẩu mới'),
          actions: [
            TextButton(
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
  Widget build(BuildContext context) => Scaffold(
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
                    Text(
                      'Sau khi đổi, bạn đăng nhập lại bằng mật khẩu mới',
                      style: FitText.body14,
                    ),
                    const SizedBox(height: 24),
                    _field('Mật khẩu hiện tại', _current),
                    const SizedBox(height: 20),
                    _field('Mật khẩu mới', _next),
                    const SizedBox(height: 12),
                    ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _next,
                      builder: (_, value, _) => FitCard(
                        color: FitColors.raised,
                        child: Column(
                          children: [
                            for (final (label, test) in _rules)
                              _rule(label, test(value.text)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    _field(
                      'Nhập lại mật khẩu mới',
                      _confirm,
                      validator: (value) => value != _next.text
                          ? 'Mật khẩu xác nhận không khớp'
                          : null,
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        _error!,
                        style: FitText.body14.copyWith(
                          color: FitColors.negative,
                        ),
                      ),
                    ],
                    const SizedBox(height: 28),
                    FitButton(
                      label: 'Cập nhật mật khẩu',
                      busy: _saving,
                      onPressed: _save,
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

  Widget _rule(String label, bool met) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        Icon(
          met ? LucideIcons300.circleCheck : LucideIcons300.circle,
          size: 16,
          color: met ? FitColors.positive : FitColors.t3,
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: FitText.caption13.copyWith(
            color: met ? FitColors.t1 : FitColors.t2,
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
