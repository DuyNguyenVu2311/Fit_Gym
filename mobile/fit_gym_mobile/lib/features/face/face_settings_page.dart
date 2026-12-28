import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/network/api_client.dart';
import '../../core/ui/fit_art.dart';
import '../../core/ui/fit_art_scenes.dart';
import '../../core/ui/fit_effects.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import '../onboarding/onboarding_models.dart';
import 'face_enroll_page.dart';
import 'face_source.dart';

/// Tôi → Khuôn mặt vào cửa: see the status, enrol again or delete the data.
class FaceSettingsPage extends StatefulWidget {
  const FaceSettingsPage({
    super.key,
    required this.apiClient,
    this.sourceFactory,
  });

  final ApiClient apiClient;
  final FaceSource Function()? sourceFactory;

  @override
  State<FaceSettingsPage> createState() => _FaceSettingsPageState();
}

class _FaceSettingsPageState extends State<FaceSettingsPage> {
  FaceEnrolment? _status;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final status = await widget.apiClient.loadFaceStatus();
      if (mounted) setState(() => _status = status);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Không tải được trạng thái, hãy thử lại');
      }
    }
  }

  Future<void> _enrol() async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => FaceEnrollPage(
          apiClient: widget.apiClient,
          source: widget.sourceFactory?.call(),
        ),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Xóa dữ liệu khuôn mặt?'),
        content: const Text(
          'Bạn sẽ vào cửa bằng mã QR cho tới khi đăng ký lại.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            style: TextButton.styleFrom(foregroundColor: FitColors.negative),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await widget.apiClient.deleteFace();
      await _load();
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Không xóa được khuôn mặt, hãy thử lại'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          const FitBackHeader('Khuôn mặt vào cửa'),
          Expanded(child: FitStateSwitcher(child: _body())),
        ],
      ),
    ),
  );

  Widget _body() {
    if (_error != null) {
      return KeyedSubtree(
        key: const ValueKey('face-settings-error'),
        child: FitEmptyState(
          icon: LucideIcons300.cloudOff,
          message: _error!,
          onAction: _load,
        ),
      );
    }
    final s = _status;
    if (s == null) {
      return const KeyedSubtree(
        key: ValueKey('face-settings-loading'),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return KeyedSubtree(
      key: ValueKey('face-settings-${s.enrolled}'),
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
              children: [
                const FitArt(faceScene, seconds: 1.8, stripe: false),
                const SizedBox(height: 16),
                FitStaggerEntrance(
                  index: 0,
                  child: FitCard(
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: s.enrolled
                                ? FitColors.positiveSoft
                                : FitColors.raised,
                            borderRadius: BorderRadius.circular(
                              FitRadius.button,
                            ),
                          ),
                          child: Icon(
                            s.enrolled
                                ? LucideIcons300.scanFace
                                : LucideIcons300.qrCode,
                            size: 22,
                            color: s.enrolled
                                ? FitColors.positive
                                : FitColors.t3,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            alignment: WrapAlignment.spaceBetween,
                            children: [
                              Text('Trạng thái', style: FitText.section15),
                              s.enrolled
                                  ? const FitStatusChip('Đã đăng ký')
                                  : const FitStatusChip(
                                      'Chưa đăng ký',
                                      tone: FitTone.off,
                                    ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                FitStaggerEntrance(
                  index: 1,
                  child: FitCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    child: Column(
                      children: [
                        for (final (i, (icon, title)) in const [
                          (
                            LucideIcons300.doorOpen,
                            'Nhìn vào máy ở cửa là vào',
                          ),
                          (LucideIcons300.shieldCheck, 'Không lưu ảnh của bạn'),
                          (LucideIcons300.trash2, 'Xóa bất cứ lúc nào'),
                        ].indexed) ...[
                          if (i > 0)
                            const Divider(height: 1, color: FitColors.line),
                          ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 52),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Row(
                                children: [
                                  Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: FitColors.accentSoft,
                                      borderRadius: BorderRadius.circular(
                                        FitRadius.control,
                                      ),
                                    ),
                                    child: Icon(
                                      icon,
                                      size: 18,
                                      color: FitColors.accent,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(title, style: FitText.body15),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: FitStaggerEntrance(
              index: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FitButton(
                    label: s.enrolled ? 'Đăng ký lại' : 'Đăng ký khuôn mặt',
                    kind: FitButtonKind.dark,
                    onPressed: _enrol,
                  ),
                  if (s.enrolled) ...[
                    const SizedBox(height: 8),
                    FitButton(
                      label: 'Xóa dữ liệu khuôn mặt',
                      kind: FitButtonKind.danger,
                      onPressed: _delete,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
