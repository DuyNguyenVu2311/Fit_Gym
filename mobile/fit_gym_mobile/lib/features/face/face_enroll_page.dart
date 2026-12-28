import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/network/api_client.dart';
import '../../core/ui/fit_effects.dart';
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
  bool _cameraReady = false;

  @override
  void dispose() {
    _sub?.cancel();
    _cameraReady = false;
    if (_cameraOn) unawaited(_source.stop());
    super.dispose();
  }

  Future<void> _scan() async {
    _detector.reset();
    setState(() {
      _step = _Step.scanning;
      _error = null;
      _cameraReady = false;
    });
    _sub ??= _source.signals.listen((s) {
      if (!mounted || _step != _Step.scanning) return;
      _detector.add(s);
      setState(() => _last = s);
      if (_detector.passed) _captureAndSend();
    });
    try {
      await _source.start();
      if (!mounted) {
        await _source.stop();
        return;
      }
      _cameraOn = true;
      setState(() => _cameraReady = true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _step = _Step.failed;
          _cameraReady = false;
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
      if (mounted) setState(() => _cameraReady = false);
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
    if (mounted) {
      setState(() {
        _step = _Step.failed;
        _cameraReady = false;
        _error = message;
      });
    }
    if (_cameraOn) unawaited(_source.stop());
    _cameraOn = false;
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
              child: FitStateSwitcher(
                child: ListView(
                  key: ValueKey(
                    _step == _Step.consent
                        ? 'face-consent'
                        : _step == _Step.done
                        ? 'face-done'
                        : 'face-camera',
                  ),
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  children: switch (_step) {
                    _Step.consent => _consent(),
                    _Step.done => _done(),
                    _ => _camera(),
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  List<Widget> _consent() => [
    FitStaggerEntrance(
      index: 0,
      child: Text('Dùng khuôn mặt để vào cửa', style: FitText.title28),
    ),
    const SizedBox(height: 16),
    FitStaggerEntrance(
      index: 1,
      child: FitCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Column(
          children: [
            for (final (i, (icon, text)) in const [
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
            ].indexed) ...[
              if (i > 0) const Divider(height: 1, color: FitColors.line),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: FitColors.accentSoft,
                        borderRadius: BorderRadius.circular(FitRadius.control),
                      ),
                      child: Icon(icon, size: 18, color: FitColors.accent),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Text(text, style: FitText.body15)),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    ),
    const SizedBox(height: 20),
    FitStaggerEntrance(
      index: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FitButton(label: 'Đồng ý và đăng ký khuôn mặt', onPressed: _scan),
          const SizedBox(height: 8),
          FitButton(
            label: 'Tôi không đồng ý',
            kind: FitButtonKind.ghost,
            onPressed: () => Navigator.pop(context, false),
          ),
        ],
      ),
    ),
  ];

  List<Widget> _camera() {
    final preview = _cameraReady ? _source.preview() : null;
    final s = _last;
    final held = s != null && s.faces == 1;
    final hint = _step == _Step.saving
        ? 'Đang lưu, giữ yên trong giây lát…'
        : s == null || s.faces == 0
        ? 'Đưa khuôn mặt vào khung, nhìn thẳng rồi nháy mắt một lần'
        : s.faces > 1
        ? 'Chỉ một người trong khung'
        : 'Nhìn thẳng vào camera rồi nháy mắt một lần';
    final statusColor = _step == _Step.failed
        ? FitColors.negative
        : _step == _Step.saving
        ? FitColors.accent
        : held
        ? FitColors.positive
        : FitColors.t3;
    return [
      FitCard(
        padding: const EdgeInsets.all(6),
        color: FitColors.t1,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(FitRadius.button),
          child: AspectRatio(
            aspectRatio: 4 / 3,
            child: Stack(
              fit: StackFit.expand,
              children: [
                preview ?? const ColoredBox(color: FitColors.t1),
                FaceGuideOverlay(
                  key: const ValueKey('face-guide'),
                  held: held,
                ),
              ],
            ),
          ),
        ),
      ),
      const SizedBox(height: 16),
      if (_step == _Step.failed) ...[
        Semantics(
          liveRegion: true,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: FitColors.negativeSoft,
              borderRadius: BorderRadius.circular(FitRadius.card),
              border: Border.all(color: FitColors.negative),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Icon(
                    Icons.error_outline,
                    size: 18,
                    color: FitColors.negative,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _error ?? '',
                    style: FitText.body15.copyWith(color: FitColors.negative),
                  ),
                ),
              ],
            ),
          ),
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
        FitCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    margin: const EdgeInsets.only(top: 6),
                    decoration: BoxDecoration(
                      color: statusColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(hint, style: FitText.body15)),
                ],
              ),
              if (_step == _Step.saving) ...[
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(FitRadius.pill),
                  child: const LinearProgressIndicator(
                    minHeight: 6,
                    color: FitColors.accent,
                    backgroundColor: FitColors.raised,
                  ),
                ),
              ],
            ],
          ),
        ),
    ];
  }

  List<Widget> _done() => [
    const SizedBox(height: 12),
    const FitStaggerEntrance(
      index: 0,
      child: Align(
        alignment: Alignment.centerLeft,
        child: FitCompletionBurst(
          size: 64,
          color: FitColors.positive,
          softColor: FitColors.positiveSoft,
        ),
      ),
    ),
    const SizedBox(height: 16),
    FitStaggerEntrance(
      index: 1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Đã đăng ký khuôn mặt', style: FitText.title28),
          const SizedBox(height: 8),
          Text(
            'Lần sau tới phòng tập, bạn nhìn vào máy quét ở cửa để vào.',
            style: FitText.body15,
          ),
        ],
      ),
    ),
    const SizedBox(height: 24),
    FitStaggerEntrance(
      index: 2,
      child: FitButton(
        label: 'Tiếp tục',
        onPressed: () => Navigator.pop(context, true),
      ),
    ),
  ];
}
