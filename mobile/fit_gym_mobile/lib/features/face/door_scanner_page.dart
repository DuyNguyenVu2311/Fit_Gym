import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/network/api_client.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import 'face_source.dart';

/// Stand-in for a face scanner mounted at the gym door: watches for one face that
/// blinks, sends one photo to /api/gate/face and shows the answer for a few seconds.
class DoorScannerPage extends StatefulWidget {
  const DoorScannerPage({
    super.key,
    required this.apiClient,
    this.source,
    this.gateKey = const String.fromEnvironment('FITGYM_GATE_KEY'),
  });

  final ApiClient apiClient;
  final FaceSource? source;
  final String gateKey;

  @override
  State<DoorScannerPage> createState() => _DoorScannerPageState();
}

class _DoorScannerPageState extends State<DoorScannerPage> {
  late final FaceSource _source = widget.source ?? WebcamFaceSource();
  final _detector = BlinkDetector();
  StreamSubscription<FaceSignal>? _sub;
  Timer? _clear;
  FaceSignal? _last;
  bool _busy = false, _cameraOn = false;
  ({bool ok, String title, String? detail})? _result;
  String? _error;

  bool get _configured => widget.gateKey.length >= 32;

  @override
  void initState() {
    super.initState();
    if (_configured) _start();
  }

  @override
  void dispose() {
    _clear?.cancel();
    _sub?.cancel();
    if (_cameraOn) unawaited(_source.stop());
    super.dispose();
  }

  Future<void> _start() async {
    _sub = _source.signals.listen((s) {
      if (!mounted || _busy || _result != null) return;
      _detector.add(s);
      setState(() => _last = s);
      if (_detector.passed) _check();
    });
    try {
      await _source.start();
      _cameraOn = true;
    } catch (e) {
      if (mounted) setState(() => _error = e is StateError ? e.message : '$e');
    }
  }

  static String _eventId() {
    final r = Random.secure();
    return List.generate(
      16,
      (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  Future<void> _check() async {
    setState(() => _busy = true);
    ({bool ok, String title, String? detail}) result;
    try {
      final image = await _source.capture();
      final answer = await widget.apiClient.gateFace(
        image,
        _eventId(),
        widget.gateKey,
      );
      result = answer['allowOpen'] == true
          ? (
              ok: true,
              title: 'Mời vào',
              detail: answer['memberName'] as String?,
            )
          : (
              ok: false,
              title: answer['message'] as String? ?? 'Không vào được',
              detail: answer['memberName'] as String?,
            );
    } on ApiException catch (e) {
      result = (ok: false, title: e.message, detail: null);
    } catch (_) {
      result = (
        ok: false,
        title: 'Lỗi kết nối, hãy thử lại hoặc dùng mã QR',
        detail: null,
      );
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _result = result;
    });
    _clear = Timer(const Duration(seconds: 3), () {
      if (!mounted) return;
      _detector.reset();
      setState(() => _result = null);
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          const FitBackHeader('Máy quét cửa'),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              children: [
                Text(
                  'Mô phỏng máy quét khuôn mặt đặt ở cửa phòng tập. Khi triển khai thật, thiết bị chuyên dụng gọi cùng API này.',
                  style: FitText.caption13,
                ),
                const SizedBox(height: 12),
                if (!_configured)
                  FitCard(
                    child: Text(
                      'Thiết bị chưa có khóa cửa. Chạy app với --dart-define=FITGYM_GATE_KEY=<khóa trong cấu hình Gate:ApiKey của API>.',
                      style: FitText.body15,
                    ),
                  )
                else ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(FitRadius.card),
                    child: AspectRatio(
                      aspectRatio: 4 / 3,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          _source.preview() ??
                              const ColoredBox(color: FitColors.t1),
                          if (_result != null) _banner(_result!),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _error ??
                        (_busy
                            ? 'Đang kiểm tra…'
                            : _last == null || _last!.faces == 0
                            ? 'Mời bạn nhìn vào camera và nháy mắt'
                            : _last!.faces > 1
                            ? 'Mỗi lần chỉ một người'
                            : 'Nháy mắt một lần để vào'),
                    style: FitText.body15,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _banner(({bool ok, String title, String? detail}) r) => ColoredBox(
    color: (r.ok ? FitColors.positive : FitColors.negative).withValues(
      alpha: 0.88,
    ),
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              r.ok ? LucideIcons300.doorOpen : LucideIcons300.circleX,
              color: Colors.white,
              size: 40,
            ),
            const SizedBox(height: 8),
            Text(
              r.title,
              textAlign: TextAlign.center,
              style: FitText.title22.copyWith(color: Colors.white),
            ),
            if (r.detail != null)
              Text(
                r.detail!,
                textAlign: TextAlign.center,
                style: FitText.body15.copyWith(color: Colors.white),
              ),
          ],
        ),
      ),
    ),
  );
}
