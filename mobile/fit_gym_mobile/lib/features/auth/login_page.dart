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
        color: FitColors.onDarkMuted,
        fontWeight: FontWeight.w500,
      ),
    ),
  );

  InputDecoration _darkInputDecoration({
    String? hintText,
    Widget? suffixIcon,
  }) {
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(FitRadius.control),
          borderSide: BorderSide(color: color, width: width),
        );
    return InputDecoration(
      filled: true,
      fillColor: FitColors.darkInput,
      hintText: hintText,
      hintStyle: FitText.body14.copyWith(color: FitColors.onDarkFaint),
      border: border(FitColors.darkLine),
      enabledBorder: border(FitColors.darkLine),
      focusedBorder: border(FitColors.volt, 1.5),
      errorBorder: border(FitColors.negative),
      focusedErrorBorder: border(FitColors.negative, 1.5),
      errorStyle: FitText.caption13.copyWith(color: const Color(0xFFFCA5A5)),
      suffixIcon: suffixIcon,
    );
  }

  void _openForgotPassword() {
    try {
      Navigator.of(context).pushNamed('/forgot-password');
    } catch (_) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Liên hệ quầy để đặt lại mật khẩu')),
        );
    }
  }

  Widget _errorBanner(String message) => Semantics(
    liveRegion: true,
    child: Container(
      key: const ValueKey('login-error-banner'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF2A1215),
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
              color: Color(0xFFFCA5A5),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: FitText.body14.copyWith(color: const Color(0xFFFCA5A5)),
            ),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: FitColors.darkBg,
    floatingActionButton: kDebugMode
        ? PopupMenuButton<String>(
            tooltip: 'Công cụ thử nghiệm',
            icon: const Icon(
              LucideIcons300.ellipsis,
              color: FitColors.onDarkMuted,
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
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FitEntrance(
                      offsetY: 10,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(FitRadius.card),
                        child: SizedBox(
                          height: 176,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.asset(
                                'assets/branding/login_hero.jpg',
                                key: const ValueKey('login-hero-image'),
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => const ColoredBox(
                                  color: FitColors.darkCard,
                                ),
                              ),
                              const DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Color(0x550B0D10),
                                      Color(0xE60B0D10),
                                    ],
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(18),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        if (widget.logoUrl != null)
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              right: 10,
                                            ),
                                            child: Image.network(
                                              widget.logoUrl!,
                                              height: 32,
                                              fit: BoxFit.contain,
                                              errorBuilder: (_, _, _) =>
                                                  const SizedBox.shrink(),
                                            ),
                                          ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: FitColors.darkCard
                                                .withValues(alpha: 0.85),
                                            borderRadius: BorderRadius.circular(
                                              FitRadius.pill,
                                            ),
                                            border: Border.all(
                                              color: FitColors.darkLine,
                                            ),
                                          ),
                                          child: Text(
                                            'Ứng dụng hội viên',
                                            style: FitText.label12.copyWith(
                                              color: FitColors.volt,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: Alignment.centerLeft,
                                          child: Text(
                                            widget.organizationName,
                                            style: FitText.number(
                                              40,
                                              color: FitColors.onDark,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Dùng số điện thoại đã đăng ký tại phòng tập',
                                          style: FitText.caption13.copyWith(
                                            color: FitColors.onDarkMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    FitEntrance(
                      offsetY: 16,
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: FitColors.darkCard,
                          borderRadius: BorderRadius.circular(FitRadius.card),
                          border: Border.all(color: FitColors.darkLine),
                        ),
                        child: Form(
                          key: _formKey,
                          autovalidateMode: _submittedOnce
                              ? AutovalidateMode.onUserInteraction
                              : AutovalidateMode.disabled,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _label('Số điện thoại'),
                              Semantics(
                                label: 'Số điện thoại',
                                child: TextFormField(
                                  key: const ValueKey('login-account-field'),
                                  controller: _account,
                                  keyboardType: TextInputType.phone,
                                  style: FitText.body15.copyWith(
                                    color: FitColors.onDark,
                                  ),
                                  cursorColor: FitColors.volt,
                                  autofillHints: const [
                                    AutofillHints.telephoneNumber,
                                  ],
                                  textInputAction: TextInputAction.next,
                                  decoration: _darkInputDecoration(
                                    hintText: '09xxxxxxxx',
                                  ),
                                  onChanged: (_) => _clearServerError(),
                                  validator: (value) =>
                                      value == null || value.trim().isEmpty
                                      ? 'Nhập số điện thoại'
                                      : null,
                                ),
                              ),
                              const SizedBox(height: 16),
                              _label('Mật khẩu'),
                              Semantics(
                                label: 'Mật khẩu',
                                child: TextFormField(
                                  key: const ValueKey('login-password-field'),
                                  controller: _password,
                                  obscureText: !_showPassword,
                                  style: FitText.body15.copyWith(
                                    color: FitColors.onDark,
                                  ),
                                  cursorColor: FitColors.volt,
                                  autofillHints: const [AutofillHints.password],
                                  onChanged: (_) => _clearServerError(),
                                  onFieldSubmitted: (_) => _submit(),
                                  decoration: _darkInputDecoration(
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
                                        color: FitColors.onDarkMuted,
                                      ),
                                    ),
                                  ),
                                  validator: (value) =>
                                      value == null || value.isEmpty
                                      ? 'Nhập mật khẩu'
                                      : null,
                                ),
                              ),
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  key: const ValueKey('login-forgot-button'),
                                  style: TextButton.styleFrom(
                                    minimumSize: const Size(44, 44),
                                    foregroundColor: FitColors.volt,
                                  ),
                                  onPressed: _submitting
                                      ? null
                                      : _openForgotPassword,
                                  child: const Text('Quên mật khẩu?'),
                                ),
                              ),
                              FitStateSwitcher(
                                child: _error != null
                                    ? Padding(
                                        key: ValueKey(_error),
                                        padding: const EdgeInsets.only(top: 8),
                                        child: _errorBanner(_error!),
                                      )
                                    : const SizedBox.shrink(
                                        key: ValueKey('no-error'),
                                      ),
                              ),
                              const SizedBox(height: 16),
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
                    const SizedBox(height: 16),
                    FitStaggerEntrance(
                      index: 2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: FitColors.darkCard,
                          borderRadius: BorderRadius.circular(
                            FitRadius.control,
                          ),
                          border: Border.all(color: FitColors.darkLine),
                        ),
                        child: Text(
                          'Chưa có tài khoản? Nhân viên tại quầy sẽ cấp cho bạn',
                          textAlign: TextAlign.center,
                          style: FitText.caption13.copyWith(
                            color: FitColors.onDarkMuted,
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
