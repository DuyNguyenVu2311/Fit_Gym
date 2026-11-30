import 'dart:async';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/network/api_client.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import '../member/member_models.dart';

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
