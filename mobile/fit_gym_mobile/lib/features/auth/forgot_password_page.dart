import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/network/api_client.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key, required this.apiClient});

  final ApiClient apiClient;

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _note = TextEditingController();
  bool _submitting = false;
  String? _error;
  String? _submittedMessage;

  static final _vnPhone = RegExp(r'^0[0-9]{9}$');

  @override
  void dispose() {
    _phone.dispose();
    _note.dispose();
    super.dispose();
  }

  InputDecoration _darkInputDecoration({String? hintText}) {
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
      errorMaxLines: 2,
      errorStyle: FitText.caption13.copyWith(color: const Color(0xFFFCA5A5)),
    );
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final msg = await widget.apiClient.forgotPassword(
        _phone.text.trim(),
        note: _note.text.trim(),
      );
      if (mounted) {
        setState(() => _submittedMessage = msg);
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Không gửi được yêu cầu đặt lại mật khẩu, hãy thử lại';
        });
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: FitColors.darkBg,
    appBar: AppBar(
      backgroundColor: FitColors.darkBg,
      foregroundColor: FitColors.onDark,
      title: const Text('Quên mật khẩu'),
    ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            child: _submittedMessage != null
                ? Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: FitColors.darkCard,
                      borderRadius: BorderRadius.circular(FitRadius.card),
                      border: Border.all(color: FitColors.darkLine),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: Icon(
                            LucideIcons300.circleCheck,
                            color: FitColors.volt,
                            size: 28,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Đã tiếp nhận yêu cầu',
                          style: FitText.title22.copyWith(
                            color: FitColors.onDark,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _submittedMessage!,
                          style: FitText.body14.copyWith(
                            color: FitColors.onDarkMuted,
                          ),
                        ),
                        const SizedBox(height: 20),
                        FitButton(
                          label: 'Quay lại đăng nhập',
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                  )
                : Container(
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
                            'Gửi yêu cầu đặt lại mật khẩu',
                            style: FitText.section15.copyWith(
                              color: FitColors.onDark,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Nhập số điện thoại hội viên để quầy hỗ trợ đặt lại mật khẩu.',
                            style: FitText.caption13.copyWith(
                              color: FitColors.onDarkMuted,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Số điện thoại',
                            style: FitText.caption13.copyWith(
                              color: FitColors.onDarkMuted,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            key: const ValueKey('forgot-phone-field'),
                            controller: _phone,
                            keyboardType: TextInputType.phone,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(10),
                            ],
                            style: FitText.body15.copyWith(
                              color: FitColors.onDark,
                            ),
                            cursorColor: FitColors.volt,
                            decoration: _darkInputDecoration(
                              hintText: '09xxxxxxxx',
                            ),
                            validator: (v) {
                              final text = v?.trim() ?? '';
                              if (!_vnPhone.hasMatch(text)) {
                                return 'Số điện thoại gồm 10 chữ số, bắt đầu bằng 0';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Ghi chú cho quầy (tùy chọn)',
                            style: FitText.caption13.copyWith(
                              color: FitColors.onDarkMuted,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            key: const ValueKey('forgot-note-field'),
                            controller: _note,
                            maxLength: 300,
                            maxLines: 2,
                            style: FitText.body15.copyWith(
                              color: FitColors.onDark,
                            ),
                            cursorColor: FitColors.volt,
                            decoration: _darkInputDecoration(
                              hintText: 'Ví dụ: không nhớ mật khẩu',
                            ),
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
                          const SizedBox(height: 16),
                          FitButton(
                            key: const ValueKey('forgot-submit-button'),
                            label: 'Gửi yêu cầu',
                            busy: _submitting,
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
