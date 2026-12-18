import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/network/api_client.dart';
import '../../core/ui/fit_effects.dart';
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
  bool _submittedOnce = false;
  bool _showPassword = false;
  String? _error;

  @override
  void dispose() {
    _account.dispose();
    _password.dispose();
    super.dispose();
  }

  void _clearServerError() {
    if (_error != null) {
      setState(() => _error = null);
    }
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (!_submittedOnce) {
      setState(() => _submittedOnce = true);
    }
    if (!_formKey.currentState!.validate()) {
      _clearServerError();
      return;
    }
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
    child: Text(
      text,
      style: FitText.caption13.copyWith(
        color: FitColors.t1,
        fontWeight: FontWeight.w500,
      ),
    ),
  );

  Widget _errorBanner(String message) => Semantics(
    liveRegion: true,
    child: Container(
      key: const ValueKey('login-error-banner'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: FitColors.negativeSoft,
        borderRadius: BorderRadius.circular(FitRadius.control),
        border: Border.all(color: FitColors.negative),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(
              Icons.error_outline,
              size: 18,
              color: FitColors.negative,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: FitText.body14.copyWith(color: FitColors.negative),
            ),
          ),
        ],
      ),
    ),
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
                padding: const EdgeInsets.fromLTRB(20, 48, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FitEntrance(
                      offsetY: 10,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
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
                                  doneColor: FitColors.accent,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              widget.organizationName,
                              style: FitText.number(48),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Đăng nhập bằng tài khoản phòng tập cấp cho bạn',
                            style: FitText.body15.copyWith(color: FitColors.t2),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),
                    FitEntrance(
                      offsetY: 16,
                      child: FitCard(
                        padding: const EdgeInsets.all(20),
                        child: Form(
                          key: _formKey,
                          autovalidateMode: _submittedOnce
                              ? AutovalidateMode.onUserInteraction
                              : AutovalidateMode.disabled,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _label('Tên đăng nhập hoặc email'),
                              Semantics(
                                label: 'Tên đăng nhập hoặc email',
                                child: TextFormField(
                                  key: const ValueKey('login-account-field'),
                                  controller: _account,
                                  autofillHints: const [AutofillHints.username],
                                  textInputAction: TextInputAction.next,
                                  onChanged: (_) => _clearServerError(),
                                  validator: (value) =>
                                      value == null || value.trim().isEmpty
                                      ? 'Nhập tên đăng nhập hoặc email'
                                      : null,
                                ),
                              ),
                              const SizedBox(height: 18),
                              _label('Mật khẩu'),
                              Semantics(
                                label: 'Mật khẩu',
                                child: TextFormField(
                                  key: const ValueKey('login-password-field'),
                                  controller: _password,
                                  obscureText: !_showPassword,
                                  autofillHints: const [AutofillHints.password],
                                  onChanged: (_) => _clearServerError(),
                                  onFieldSubmitted: (_) => _submit(),
                                  decoration: InputDecoration(
                                    suffixIcon: IconButton(
                                      tooltip: _showPassword
                                          ? 'Ẩn mật khẩu'
                                          : 'Hiện mật khẩu',
                                      constraints: const BoxConstraints(
                                        minWidth: 48,
                                        minHeight: 48,
                                      ),
                                      onPressed: () {
                                        if (!MediaQuery.disableAnimationsOf(
                                          context,
                                        )) {
                                          HapticFeedback.lightImpact();
                                        }
                                        setState(
                                          () => _showPassword = !_showPassword,
                                        );
                                      },
                                      icon: Icon(
                                        _showPassword
                                            ? LucideIcons300.eyeOff
                                            : LucideIcons300.eye,
                                        size: 18,
                                        color: FitColors.t3,
                                      ),
                                    ),
                                  ),
                                  validator: (value) =>
                                      value == null || value.isEmpty
                                      ? 'Nhập mật khẩu'
                                      : null,
                                ),
                              ),
                              FitStateSwitcher(
                                child: _error != null
                                    ? Padding(
                                        key: ValueKey(_error),
                                        padding: const EdgeInsets.only(top: 16),
                                        child: _errorBanner(_error!),
                                      )
                                    : const SizedBox.shrink(
                                        key: ValueKey('no-error'),
                                      ),
                              ),
                              const SizedBox(height: 24),
                              FitButton(
                                label: 'Đăng nhập',
                                busy: _submitting,
                                onPressed: _submit,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    FitStaggerEntrance(
                      index: 2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: FitColors.raised,
                          borderRadius: BorderRadius.circular(
                            FitRadius.control,
                          ),
                        ),
                        child: Text(
                          'Chưa có tài khoản? Nhân viên tại quầy sẽ cấp cho bạn',
                          textAlign: TextAlign.center,
                          style: FitText.caption13.copyWith(
                            color: FitColors.t2,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
