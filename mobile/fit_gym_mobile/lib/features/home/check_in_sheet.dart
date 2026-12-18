import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/network/api_client.dart';
import '../../core/ui/fit_effects.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import '../face/door_scanner_page.dart';
import '../face/face_settings_page.dart';
import '../face/face_source.dart';
import '../member/member_models.dart';

/// Home "Check-in": pick the QR code or the face scan at the door.
/// The face scan is the door-device simulator; it needs the device key, so a
/// build without `FITGYM_GATE_KEY` (any release for members) opens the QR code directly.
Future<void> showCheckInChooser(
  BuildContext context,
  ApiClient apiClient, {
  FaceSource Function()? sourceFactory,
  String gateKey = const String.fromEnvironment('FITGYM_GATE_KEY'),
}) => gateKey.isEmpty
    ? showCheckInSheet(context, apiClient)
    : showModalBottomSheet<void>(
        context: context,
        builder: (sheet) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Check-in',
                  style: FitText.title22,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                FitStaggerEntrance(
                  index: 0,
                  child: FitCard(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: [
                        _option(LucideIcons300.qrCode, 'Mã QR', () {
                          Navigator.pop(sheet);
                          showCheckInSheet(context, apiClient);
                        }),
                        const Divider(height: 1),
                        _option(LucideIcons300.scanFace, 'Quét khuôn mặt', () {
                          Navigator.pop(sheet);
                          _openFaceScan(
                            context,
                            apiClient,
                            sourceFactory,
                            gateKey,
                          );
                        }),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

Widget _option(IconData icon, String title, VoidCallback onTap) =>
    FitHapticPress(
      enabled: true,
      scale: 0.98,
      onTap: onTap,
      builder: (context, pressed) {
        final reduceMotion = MediaQuery.disableAnimationsOf(context);
        return ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: reduceMotion ? Duration.zero : FitMotion.press,
                  curve: FitMotion.curve,
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: pressed ? FitColors.accentSoft : FitColors.raised,
                    borderRadius: BorderRadius.circular(FitRadius.control),
                  ),
                  alignment: Alignment.center,
                  child: Icon(icon, size: 20, color: FitColors.accent),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    title,
                    style: FitText.body15.copyWith(fontWeight: FontWeight.w500),
                  ),
                ),
                const Icon(
                  LucideIcons300.chevronRight,
                  size: 18,
                  color: FitColors.t3,
                ),
              ],
            ),
          ),
        );
      },
    );

/// Not enrolled yet → the face screen to enrol first; the scanner would never match.
Future<void> _openFaceScan(
  BuildContext context,
  ApiClient apiClient,
  FaceSource Function()? sourceFactory,
  String gateKey,
) async {
  final bool enrolled;
  try {
    enrolled = (await apiClient.loadFaceStatus()).enrolled;
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is ApiException
                ? e.message
                : 'Không tải được trạng thái khuôn mặt, hãy thử lại',
          ),
        ),
      );
    }
    return;
  }
  if (!context.mounted) return;
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => enrolled
          ? DoorScannerPage(
              apiClient: apiClient,
              source: sourceFactory?.call(),
              gateKey: gateKey,
            )
          : FaceSettingsPage(
              apiClient: apiClient,
              sourceFactory: sourceFactory,
            ),
    ),
  );
}

/// Bottom sheet with the signed check-in code the desk scanner reads.
Future<void> showCheckInSheet(
  BuildContext context,
  ApiClient apiClient, {
  DateTime Function()? now,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (_) => _CheckInSheet(apiClient: apiClient, now: now ?? DateTime.now),
);

class _CheckInSheet extends StatefulWidget {
  const _CheckInSheet({required this.apiClient, required this.now});

  final ApiClient apiClient;
  final DateTime Function() now;

  @override
  State<_CheckInSheet> createState() => _CheckInSheetState();
}

class _CheckInSheetState extends State<_CheckInSheet> {
  CheckInCode? _code;
  String? _error;
  bool _loading = true;
  int _remaining = 0;
  int _totalSeconds = 60;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _fetch() async {
    _timer?.cancel();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final code = await widget.apiClient.loadCheckInCode();
      if (!mounted) return;
      final leftMs = code.expiresAtUtc
          .difference(widget.now().toUtc())
          .inMilliseconds;
      // A device clock ahead of the server would make every code look expired
      // and refetch in a loop; fall back to a fixed window instead.
      final remaining = leftMs <= 0 ? 55 : (leftMs / 1000).ceil().clamp(1, 60);
      setState(() {
        _code = code;
        _remaining = remaining;
        _totalSeconds = remaining;
      });
      if (!MediaQuery.disableAnimationsOf(context)) {
        HapticFeedback.lightImpact();
      }
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        if (_remaining <= 1) {
          _fetch();
        } else {
          setState(() => _remaining--);
        }
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Không lấy được mã, hãy thử lại');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final warn = _remaining <= 10;
    final progress = _totalSeconds > 0
        ? (_remaining / _totalSeconds).clamp(0.0, 1.0)
        : 0.0;
    final ringColor = warn ? FitColors.warn : FitColors.accent;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FitStaggerEntrance(
              index: 0,
              child: Column(
                children: [
                  Text(
                    'Mã vào cửa',
                    style: FitText.title22,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Đưa mã này cho máy quét tại quầy',
                    style: FitText.body14,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            FitStaggerEntrance(
              index: 1,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final qrSize = math.min(
                    220.0,
                    (constraints.maxWidth - 32).clamp(160.0, 220.0),
                  );
                  return ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 240),
                    child: Center(
                      child: FitStateSwitcher(
                        child: _error != null
                            ? Column(
                                key: const ValueKey('qr-error'),
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    _error!,
                                    textAlign: TextAlign.center,
                                    style: FitText.body15,
                                  ),
                                  const SizedBox(height: 16),
                                  SizedBox(
                                    width: 160,
                                    child: FitButton(
                                      label: 'Thử lại',
                                      kind: FitButtonKind.dark,
                                      onPressed: () {
                                        if (!MediaQuery.disableAnimationsOf(
                                          context,
                                        )) {
                                          HapticFeedback.lightImpact();
                                        }
                                        _fetch();
                                      },
                                    ),
                                  ),
                                ],
                              )
                            : _code == null
                            ? const CircularProgressIndicator(
                                key: ValueKey('qr-loading'),
                              )
                            : Container(
                                key: ValueKey(_code!.code),
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: FitColors.card,
                                  borderRadius: BorderRadius.circular(
                                    FitRadius.card,
                                  ),
                                  border: Border.all(color: FitColors.line),
                                ),
                                child: QrImageView(
                                  data: _code!.code,
                                  size: qrSize,
                                  padding: EdgeInsets.zero,
                                  semanticsLabel: 'Mã QR vào cửa',
                                ),
                              ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            if (_code != null && _error == null)
              FitStaggerEntrance(
                index: 2,
                child: FitCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      FitCompletionBurst(
                        key: ValueKey('burst-${_code!.code}'),
                        size: 32,
                        color: FitColors.positive,
                        softColor: FitColors.positiveSoft,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _loading
                              ? 'Đang lấy mã mới'
                              : 'Mã đổi sau $_remaining giây',
                          style: FitText.caption13.copyWith(
                            color: warn ? FitColors.warn : FitColors.t2,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      FitProgressRing(
                        progress: progress,
                        size: 42,
                        strokeWidth: 4.5,
                        color: ringColor,
                        trackColor: FitColors.raised,
                        semanticsLabel: 'Còn $_remaining giây',
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '$_remaining',
                            style: FitText.number(
                              17,
                              color: warn ? FitColors.warn : FitColors.t1,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 16),
            FitButton(
              label: 'Đóng',
              kind: FitButtonKind.ghost,
              onPressed: () {
                if (!MediaQuery.disableAnimationsOf(context)) {
                  HapticFeedback.lightImpact();
                }
                Navigator.of(context).pop();
              },
            ),
          ],
        ),
      ),
    );
  }
}
