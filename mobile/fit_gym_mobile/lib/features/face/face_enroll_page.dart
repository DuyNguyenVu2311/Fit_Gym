import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/network/api_client.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import 'face_source.dart';

enum _Step { consent, scanning, saving, done, failed }

/// Consent, then a blink, then three photos sent to the server. Pops true when enrolled,
/// false when the member declines (they keep using the QR code).
class FaceEnrollPage extends StatefulWidget {
  const FaceEnrollPage({
    super.key,
    required this.apiClient,
    this.source,
    this.firstRun = false,
  });

  final ApiClient apiClient;
  final FaceSource? source;
  final bool firstRun;

  @override
  State<FaceEnrollPage> createState() => _FaceEnrollPageState();
}

class _FaceEnrollPageState extends State<FaceEnrollPage> {
  late final FaceSource _source =
      widget.source ?? WebcamFaceSource(guided: true);
  final _detector = BlinkDetector();
  StreamSubscription<FaceSignal>? _sub;
  FaceSignal? _last;
  _Step _step = _Step.consent;
  String? _error;
  bool _cameraOn = false;

  @override
  void dispose() {
    _sub?.cancel();
    if (_cameraOn) unawaited(_source.stop());
    super.dispose();
  }

  Future<void> _scan() async {
    _detector.reset();
    setState(() {
      _step = _Step.scanning;
      _error = null;
    });
    _sub ??= _source.signals.listen((s) {
      if (!mounted || _step != _Step.scanning) return;
      _detector.add(s);
      setState(() => _last = s);
      if (_detector.passed) _captureAndSend();
    });
    try {
      await _source.start();
      _cameraOn = true;
    } catch (e) {
      if (mounted) {
        setState(() {
          _step = _Step.failed;
          _error = e is StateError ? e.message : '$e';
        });
      }
    }
  }

  Future<void> _captureAndSend() async {
    setState(() => _step = _Step.saving);
    try {
      final images = <Uint8List>[];
      for (var i = 0; i < 3; i++) {
        // Small gaps give three slightly different frames of the same person.
        await Future<void>.delayed(const Duration(milliseconds: 300));
        images.add(await _source.capture());
      }
      await _source.stop();
      _cameraOn = false;
      await widget.apiClient.enrollFace(images);
      if (mounted) setState(() => _step = _Step.done);
    } on ApiException catch (e) {
      _fail(e.message);
    } catch (_) {
      _fail('Không đăng ký được khuôn mặt, hãy thử lại');
    }
  }

  void _fail(String message) {
    if (_cameraOn) unawaited(_source.stop());
    _cameraOn = false;
    if (mounted) {
      setState(() {
        _step = _Step.failed;
        _error = message;
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    // Leaving is always allowed except while the photos are being saved.
    canPop: _step != _Step.saving,
    child: Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            FitBackHeader(
              widget.firstRun ? 'Vào cửa bằng khuôn mặt' : 'Đăng ký khuôn mặt',
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                children: switch (_step) {
                  _Step.consent => _consent(),
                  _Step.done => _done(),
                  _ => _camera(),
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );

  List<Widget> _consent() => [
    Text('Dùng khuôn mặt để vào cửa', style: FitText.title28),
    const SizedBox(height: 12),
    for (final (icon, text) in const [
      (
        LucideIcons300.scanFace,
        'Tới phòng tập, bạn nhìn vào máy quét ở cửa là được ghi nhận vào phòng, không cần mở mã QR.',
      ),
      (
        LucideIcons300.shieldCheck,
        'Hệ thống chỉ lưu dãy số đặc trưng của khuôn mặt, không lưu ảnh của bạn.',
      ),
      (
        LucideIcons300.trash2,
        'Bạn xóa dữ liệu khuôn mặt bất cứ lúc nào trong mục Tôi.',
      ),
      (
        LucideIcons300.qrCode,
        'Không đồng ý vẫn được: bạn vào cửa bằng mã QR hoặc check-in tại quầy.',
      ),
    ])
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: FitColors.accent),
            const SizedBox(width: 12),
            Expanded(child: Text(text, style: FitText.body15)),
          ],
        ),
      ),
    const SizedBox(height: 12),
    FitButton(label: 'Đồng ý và đăng ký khuôn mặt', onPressed: _scan),
    const SizedBox(height: 8),
    FitButton(
      label: 'Tôi không đồng ý',
      kind: FitButtonKind.ghost,
      onPressed: () => Navigator.pop(context, false),
    ),
  ];

  List<Widget> _camera() {
    final preview = _source.preview();
    final s = _last;
    final hint = _step == _Step.saving
        ? 'Đang lưu, giữ yên trong giây lát…'
        : s == null || s.faces == 0
        ? 'Đưa khuôn mặt vào khung, nhìn thẳng rồi nháy mắt một lần'
        : s.faces > 1
        ? 'Chỉ một người trong khung'
        : 'Nhìn thẳng vào camera rồi nháy mắt một lần';
    return [
      ClipRRect(
        borderRadius: BorderRadius.circular(FitRadius.card),
        child: AspectRatio(
          aspectRatio: 4 / 3,
          child: Stack(
            fit: StackFit.expand,
            children: [
              preview ?? const ColoredBox(color: FitColors.t1),
              FaceGuideOverlay(
                key: const ValueKey('face-guide'),
                held: s != null && s.faces == 1,
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 16),
      if (_step == _Step.failed) ...[
        Text(
          _error ?? '',
          style: FitText.body15.copyWith(color: FitColors.negative),
        ),
        const SizedBox(height: 16),
        FitButton(
          label: 'Chụp lại',
          kind: FitButtonKind.dark,
          onPressed: _scan,
        ),
        const SizedBox(height: 8),
        FitButton(
          label: 'Để sau, dùng mã QR',
          kind: FitButtonKind.ghost,
          onPressed: () => Navigator.pop(context, false),
        ),
      ] else
        Text(hint, style: FitText.body15),
      if (_step == _Step.saving) ...[
        const SizedBox(height: 16),
        const LinearProgressIndicator(),
      ],
    ];
  }

  List<Widget> _done() => [
    const Icon(LucideIcons300.circleCheck, size: 48, color: FitColors.positive),
    const SizedBox(height: 12),
    Text('Đã đăng ký khuôn mặt', style: FitText.title28),
    const SizedBox(height: 8),
    Text(
      'Lần sau tới phòng tập, bạn nhìn vào máy quét ở cửa để vào.',
      style: FitText.body15,
    ),
    const SizedBox(height: 24),
    FitButton(label: 'Tiếp tục', onPressed: () => Navigator.pop(context, true)),
  ];
}
