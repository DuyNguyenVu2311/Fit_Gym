import 'package:flutter/material.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';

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
        setState(() => _error = 'Không thể đổi mật khẩu. Vui lòng thử lại.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Đổi mật khẩu')),
    body: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 36),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Đổi mật khẩu',
              style: Theme.of(context).textTheme.headlineLarge,
            ),
            const SizedBox(height: 12),
            const Text(
              'Cập nhật mật khẩu tài khoản hội viên',
              style: TextStyle(color: AppTheme.muted),
            ),
            const SizedBox(height: 32),
            _field('Mật khẩu hiện tại', _current),
            const SizedBox(height: 20),
            _field('Mật khẩu mới', _next),
            const SizedBox(height: 20),
            _field(
              'Nhập lại mật khẩu mới',
              _confirm,
              validator: (value) =>
                  value != _next.text ? 'Mật khẩu xác nhận không khớp' : null,
            ),
            const SizedBox(height: 20),
            const Text(
              'Tối thiểu 8 ký tự, gồm chữ hoa, chữ thường, số và ký tự đặc biệt',
              style: TextStyle(color: AppTheme.faint, fontSize: 13),
            ),
            if (_error != null) ...[
              const SizedBox(height: 18),
              Text(_error!, style: const TextStyle(color: AppTheme.negative)),
            ],
            const SizedBox(height: 36),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Đang cập nhật...' : 'Cập nhật mật khẩu'),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _field(
    String label,
    TextEditingController controller, {
    String? Function(String?)? validator,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: const TextStyle(color: AppTheme.muted, fontSize: 13)),
      const SizedBox(height: 8),
      TextFormField(
        controller: controller,
        obscureText: true,
        autocorrect: false,
        enableSuggestions: false,
        validator: (value) => value == null || value.isEmpty
            ? 'Vui lòng nhập $label'
            : validator?.call(value),
      ),
    ],
  );
}
