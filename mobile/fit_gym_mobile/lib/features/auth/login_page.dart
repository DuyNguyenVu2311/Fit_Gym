import 'package:flutter/material.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../pose/pose_camera_test_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({
    super.key,
    required this.apiClient,
    required this.onLoggedIn,
    this.organizationName = 'Fit_Gym',
    this.logoUrl,
  });

  final ApiClient apiClient;
  final VoidCallback onLoggedIn;
  final String organizationName;
  final String? logoUrl;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _account = TextEditingController();
  final _password = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _account.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await widget.apiClient.login(_account.text.trim(), _password.text);
      if (mounted) widget.onLoggedIn();
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Không thể kết nối máy chủ. Vui lòng thử lại.');
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    floatingActionButton: PopupMenuButton<String>(
      tooltip: 'Công cụ thử nghiệm',
      icon: const Icon(Icons.more_horiz, color: AppTheme.faint, size: 18),
      onSelected: (_) => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const PoseCameraTestPage()),
      ),
      itemBuilder: (_) => [
        const PopupMenuItem(value: 'camera', child: Text('Thử camera')),
      ],
    ),
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 440,
                minHeight: constraints.maxHeight,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 155, 20, 50),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (widget.logoUrl != null) ...[
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Image.network(
                            widget.logoUrl!,
                            height: 44,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => const SizedBox.shrink(),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      Text(
                        widget.organizationName,
                        style: Theme.of(context).textTheme.headlineLarge,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Đăng nhập bằng tài khoản phòng tập cấp cho bạn',
                        style: TextStyle(
                          color: AppTheme.muted,
                          fontSize: 15,
                          letterSpacing: -0.45,
                        ),
                      ),
                      const SizedBox(height: 52),
                      const Text(
                        'Tên đăng nhập hoặc email',
                        style: TextStyle(color: AppTheme.muted, fontSize: 13),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _account,
                        autofillHints: const [AutofillHints.username],
                        textInputAction: TextInputAction.next,
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? 'Vui lòng nhập tài khoản'
                            : null,
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Mật khẩu',
                        style: TextStyle(color: AppTheme.muted, fontSize: 13),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _password,
                        obscureText: true,
                        autofillHints: const [AutofillHints.password],
                        onFieldSubmitted: (_) {
                          if (!_submitting) _submit();
                        },
                        validator: (value) => value == null || value.isEmpty
                            ? 'Vui lòng nhập mật khẩu'
                            : null,
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 16),
                        Text(
                          _error!,
                          style: const TextStyle(color: AppTheme.negative),
                        ),
                      ],
                      SizedBox(
                        height: constraints.maxHeight > 720
                            ? constraints.maxHeight - 599
                            : 32,
                      ),
                      FilledButton(
                        onPressed: _submitting ? null : _submit,
                        child: _submitting
                            ? const SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Đăng nhập'),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Chưa có tài khoản? Liên hệ nhân viên tại quầy để được cấp',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppTheme.faint, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
