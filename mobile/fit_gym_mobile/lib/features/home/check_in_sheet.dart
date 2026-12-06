import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/network/api_client.dart';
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
                FitCard(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    children: [
                      _option(LucideIcons300.qrCode, 'Mã QR', () {
                        Navigator.pop(sheet);
                        showCheckInSheet(context, apiClient);
                      }),
                      const Divider(),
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
              ],
            ),
          ),
        ),
      );

Widget _option(IconData icon, String title, VoidCallback onTap) => InkWell(
  onTap: onTap,
  child: ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 56),
    child: Row(
      children: [
        Icon(icon, size: 22, color: FitColors.accent),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            title,
            style: FitText.body15.copyWith(fontWeight: FontWeight.w500),
          ),
        ),
        const Icon(LucideIcons300.chevronRight, size: 18, color: FitColors.t3),
      ],
    ),
  ),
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
      setState(() {
        _code = code;
        _remaining = leftMs <= 0 ? 55 : (leftMs / 1000).ceil().clamp(1, 60);
      });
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
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Mã vào cửa', style: FitText.title22),
          const SizedBox(height: 6),
          Text(
            'Đưa mã này cho máy quét tại quầy',
            style: FitText.body14,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 240,
            child: Center(
              child: _error != null
                  ? Column(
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
                            onPressed: _fetch,
                          ),
                        ),
                      ],
                    )
                  : _code == null
                  ? const CircularProgressIndicator()
                  : QrImageView(
                      data: _code!.code,
                      size: 240,
                      padding: EdgeInsets.zero,
                      semanticsLabel: 'Mã QR vào cửa',
                    ),
            ),
          ),
          const SizedBox(height: 20),
          if (_code != null && _error == null)
            Text(
              _loading ? 'Đang lấy mã mới' : 'Mã đổi sau $_remaining giây',
              style: FitText.caption13,
            ),
          const SizedBox(height: 16),
          FitButton(
            label: 'Đóng',
            kind: FitButtonKind.ghost,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    ),
  );
}
