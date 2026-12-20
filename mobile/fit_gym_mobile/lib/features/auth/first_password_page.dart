import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/network/api_client.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';

class FirstPasswordPage extends StatefulWidget {
  const FirstPasswordPage({
    super.key,
    required this.apiClient,
    required this.onCompleted,
    required this.onLogout,
  });

  final ApiClient apiClient;
  final VoidCallback onCompleted;
  final VoidCallback onLogout;

  @override
  State<FirstPasswordPage> createState() => _FirstPasswordPageState();
}

class _FirstPasswordPageState extends State<FirstPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  bool _saving = false;
  bool _showCurrent = false;
  bool _showNext = false;
  String? _error;

  static final _rules = <(String, bool Function(String))>[
    ('Ít nhất 8 ký tự', (v) => v.length >= 8),
    ('Có chữ hoa', (v) => v.contains(RegExp('[A-Z]'))),
    ('Có chữ thường', (v) => v.contains(RegExp('[a-z]'))),
    ('Có chữ số', (v) => v.contains(RegExp('[0-9]'))),
    ('Có ký tự đặc biệt', (v) => v.contains(RegExp(r'[^A-Za-z0-9]'))),
  ];

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  InputDecoration _darkInputDecoration({Widget? suffixIcon}) {
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(FitRadius.control),
          borderSide: BorderSide(color: color, width: width),
        );
    return InputDecoration(
      filled: true,
      fillColor: FitColors.darkInput,
      border: border(FitColors.darkLine),
      enabledBorder: border(FitColors.darkLine),
      focusedBorder: border(FitColors.volt, 1.5),
      errorBorder: border(FitColors.negative),
      focusedErrorBorder: border(FitColors.negative, 1.5),
      errorStyle: FitText.caption13.copyWith(color: const Color(0xFFFCA5A5)),
      suffixIcon: suffixIcon,
    );
  }

  Future<void> _submit() async {
    if (_saving) return;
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
      if (mounted) widget.onCompleted();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Không đổi được mật khẩu, hãy thử lại');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String? _validateNewPassword(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Nhập mật khẩu mới';
    if (v == _current.text) return 'Mật khẩu mới phải khác mật khẩu hiện tại';
    if (v.length < 8) return 'Mật khẩu mới tối thiểu 8 ký tự';
    if (!v.contains(RegExp('[0-9]'))) return 'Mật khẩu mới cần có chữ số';
    if (!v.contains(RegExp('[A-Z]')) ||
        !v.contains(RegExp('[a-z]')) ||
        !v.contains(RegExp(r'[^A-Za-z0-9]'))) {
      return 'Mật khẩu mới cần chữ hoa, chữ thường và ký tự đặc biệt';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: FitColors.darkBg,
    appBar: AppBar(
      backgroundColor: FitColors.darkBg,
      foregroundColor: FitColors.onDark,
      automaticallyImplyLeading: false,
      title: const Text('Đổi mật khẩu lần đầu'),
      actions: [
        TextButton(
          onPressed: _saving ? null : widget.onLogout,
          style: TextButton.styleFrom(
            foregroundColor: FitColors.onDarkMuted,
            minimumSize: const Size(44, 44),
          ),
          child: const Text('Đăng xuất'),
        ),
      ],
    ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: FitColors.darkCard,
                borderRadius: BorderRadius.circular(FitRadius.card),
                border: Border.all(color: FitColors.darkLine),
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Bạn cần đặt mật khẩu mới trước khi tiếp tục sử dụng ứng dụng.',
                      style: FitText.body14.copyWith(
                        color: FitColors.onDarkMuted,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Mật khẩu hiện tại',
                      style: FitText.caption13.copyWith(
                        color: FitColors.onDarkMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      key: const ValueKey('first-pw-current'),
                      controller: _current,
                      obscureText: !_showCurrent,
                      style: FitText.body15.copyWith(color: FitColors.onDark),
                      cursorColor: FitColors.volt,
                      decoration: _darkInputDecoration(
                        suffixIcon: IconButton(
                          tooltip: _showCurrent
                              ? 'Ẩn mật khẩu'
                              : 'Hiện mật khẩu',
                          onPressed: () =>
                              setState(() => _showCurrent = !_showCurrent),
                          icon: Icon(
                            _showCurrent
                                ? LucideIcons300.eyeOff
                                : LucideIcons300.eye,
                            size: 18,
                            color: FitColors.onDarkMuted,
                          ),
                        ),
                      ),
                      validator: (v) => v == null || v.isEmpty
                          ? 'Nhập mật khẩu hiện tại'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Mật khẩu mới',
                      style: FitText.caption13.copyWith(
                        color: FitColors.onDarkMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      key: const ValueKey('first-pw-next'),
                      controller: _next,
                      obscureText: !_showNext,
                      onChanged: (_) => setState(() {}),
                      style: FitText.body15.copyWith(color: FitColors.onDark),
                      cursorColor: FitColors.volt,
                      decoration: _darkInputDecoration(
                        suffixIcon: IconButton(
                          tooltip: _showNext ? 'Ẩn mật khẩu' : 'Hiện mật khẩu',
                          onPressed: () =>
                              setState(() => _showNext = !_showNext),
                          icon: Icon(
                            _showNext
                                ? LucideIcons300.eyeOff
                                : LucideIcons300.eye,
                            size: 18,
                            color: FitColors.onDarkMuted,
                          ),
                        ),
                      ),
                      validator: _validateNewPassword,
                    ),
                    const SizedBox(height: 10),
                    for (final (label, ok) in _rules)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          children: [
                            Icon(
                              ok(_next.text)
                                  ? LucideIcons300.circleCheck
                                  : LucideIcons300.circle,
                              size: 14,
                              color: ok(_next.text)
                                  ? FitColors.volt
                                  : FitColors.onDarkFaint,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              label,
                              style: FitText.label12.copyWith(
                                color: ok(_next.text)
                                    ? FitColors.onDark
                                    : FitColors.onDarkMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 14),
                    Text(
                      'Nhập lại mật khẩu mới',
                      style: FitText.caption13.copyWith(
                        color: FitColors.onDarkMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      key: const ValueKey('first-pw-confirm'),
                      controller: _confirm,
                      obscureText: !_showNext,
                      style: FitText.body15.copyWith(color: FitColors.onDark),
                      cursorColor: FitColors.volt,
                      decoration: _darkInputDecoration(),
                      validator: (v) {
                        if (v == null || v.isEmpty) {
                          return 'Nhập lại mật khẩu mới';
                        }
                        if (v != _next.text) return 'Mật khẩu nhập lại chưa khớp';
                        return null;
                      },
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _error!,
                        style: FitText.caption13.copyWith(
                          color: const Color(0xFFFCA5A5),
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    FitButton(
                      key: const ValueKey('first-pw-submit'),
                      label: 'Cập nhật mật khẩu',
                      busy: _saving,
                      onPressed: _submit,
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
