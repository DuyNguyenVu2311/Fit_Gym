import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/network/api_client.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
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
  bool _showPassword = false;
  String? _error;

  @override
  void dispose() {
    _account.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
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
        setState(() => _error = 'Không kết nối được máy chủ, hãy thử lại');
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(text, style: FitText.caption13),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    floatingActionButton: kDebugMode
        ? PopupMenuButton<String>(
            tooltip: 'Công cụ thử nghiệm',
            icon: const Icon(
              LucideIcons300.ellipsis,
              color: FitColors.t3,
              size: 18,
            ),
            // The door check-in simulator lives in the app (Tôi → Khuôn mặt vào cửa), after sign-in.
            onSelected: (_) => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const PoseCameraTestPage(),
              ),
            ),
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'camera', child: Text('Thử camera')),
            ],
          )
        : null,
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
                padding: const EdgeInsets.fromLTRB(20, 64, 20, 32),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          if (widget.logoUrl != null)
                            Padding(
                              padding: const EdgeInsets.only(right: 12),
                              child: Image.network(
                                widget.logoUrl!,
                                height: 40,
                                fit: BoxFit.contain,
                                errorBuilder: (_, _, _) =>
                                    const SizedBox.shrink(),
                              ),
                            ),
                          const ExcludeSemantics(
                            child: PlateRow(
                              total: 3,
                              done: 3,
                              size: PlateSize.large,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 32),
                      Text(widget.organizationName, style: FitText.number(48)),
                      const SizedBox(height: 8),
                      Text(
                        'Đăng nhập bằng tài khoản phòng tập cấp cho bạn',
                        style: FitText.body15.copyWith(color: FitColors.t2),
                      ),
                      const SizedBox(height: 40),
                      _label('Tên đăng nhập hoặc email'),
                      Semantics(
                        label: 'Tên đăng nhập hoặc email',
                        child: TextFormField(
                          controller: _account,
                          autofillHints: const [AutofillHints.username],
                          textInputAction: TextInputAction.next,
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                              ? 'Nhập tên đăng nhập hoặc email'
                              : null,
                        ),
                      ),
                      const SizedBox(height: 20),
                      _label('Mật khẩu'),
                      Semantics(
                        label: 'Mật khẩu',
                        child: TextFormField(
                          controller: _password,
                          obscureText: !_showPassword,
                          autofillHints: const [AutofillHints.password],
                          onFieldSubmitted: (_) => _submit(),
                          decoration: InputDecoration(
                            suffixIcon: IconButton(
                              tooltip: _showPassword
                                  ? 'Ẩn mật khẩu'
                                  : 'Hiện mật khẩu',
                              onPressed: () => setState(
                                () => _showPassword = !_showPassword,
                              ),
                              icon: Icon(
                                _showPassword
                                    ? LucideIcons300.eyeOff
                                    : LucideIcons300.eye,
                                size: 18,
                                color: FitColors.t3,
                              ),
                            ),
                          ),
                          validator: (value) => value == null || value.isEmpty
                              ? 'Nhập mật khẩu'
                              : null,
                        ),
                      ),
                      const SizedBox(height: 32),
                      FitButton(
                        label: 'Đăng nhập',
                        busy: _submitting,
                        onPressed: _submit,
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          _error!,
                          style: FitText.body14.copyWith(
                            color: FitColors.negative,
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      Text(
                        'Chưa có tài khoản? Nhân viên tại quầy sẽ cấp cho bạn',
                        textAlign: TextAlign.center,
                        style: FitText.caption13.copyWith(color: FitColors.t3),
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
