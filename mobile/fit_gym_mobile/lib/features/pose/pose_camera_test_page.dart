import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:mediapipe_vision/mediapipe_vision.dart';

import '../../core/ui/fit_effects.dart';
import '../../core/ui/fit_tokens.dart';
import '../../core/ui/fit_widgets.dart';
import 'frame_rate_tracker.dart';

/// Isolated live-camera experiment. Frames and landmarks stay in memory.
class PoseCameraTestPage extends StatefulWidget {
  const PoseCameraTestPage({super.key});

  @override
  State<PoseCameraTestPage> createState() => _PoseCameraTestPageState();
}

class _PoseCameraTestPageState extends State<PoseCameraTestPage> {
  CameraController? _camera;
  PoseLandmarker? _landmarker;
  StreamSubscription<PoseLandmarkerResult>? _results;
  Timer? _ticker;
  final Stopwatch _clock = Stopwatch();
  FrameRateTracker _rate = FrameRateTracker();
  List<NormalizedLandmark> _pose = const [];
  String? _error;
  bool _starting = false;
  double _fps = 0;
  int _dropped = 0;
  int _received = 0;
  int _completed = 0;
  int _lastTimestamp = -1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_start());
    });
  }

  Future<void> _start() async {
    if (_starting || _camera != null) return;
    _clock.reset();
    _rate = FrameRateTracker();
    _pose = const [];
    _fps = 0;
    _dropped = 0;
    _received = 0;
    _completed = 0;
    _lastTimestamp = -1;
    setState(() {
      _starting = true;
      _error = null;
    });
    CameraController? camera;
    PoseLandmarker? landmarker;
    StreamSubscription<PoseLandmarkerResult>? results;
    try {
      if (defaultTargetPlatform != TargetPlatform.windows) {
        throw StateError('Màn thử này cần webcam trên Windows');
      }
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        throw StateError(
          'Không tìm thấy webcam. Hãy bật quyền camera trong Windows',
        );
      }
      landmarker = await PoseLandmarker.create(
        PoseLandmarkerOptions(
          model: VisionModels.poseLandmarker, // Google's Lite task bundle.
          runningMode: RunningMode.liveStream,
          delegate: Delegate.cpu,
        ),
      );
      results = landmarker.results.listen(_onResult, onError: _onStreamError);
      camera = CameraController(
        cameras.first,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.bgra8888,
      );
      await camera.initialize();
      if (!mounted) throw StateError('Màn camera đã đóng');
      _landmarker = landmarker;
      _results = results;
      _camera = camera;
      _clock.start();
      _ticker = Timer.periodic(
        const Duration(seconds: 1),
        (_) => _updateMetrics(),
      );
      await camera.startImageStream(_onFrame);
      if (mounted) setState(() => _starting = false);
    } catch (error) {
      await results?.cancel();
      await camera?.dispose();
      await landmarker?.dispose();
      _camera = null;
      _landmarker = null;
      _results = null;
      _ticker?.cancel();
      _clock.stop();
      if (mounted) {
        setState(() {
          _starting = false;
          _error = 'Không mở được camera hoặc mô hình: $error';
        });
      }
    }
  }

  void _onFrame(CameraImage frame) {
    final task = _landmarker;
    if (task == null) return;
    _received++;
    final now = _clock.elapsedMilliseconds;
    _lastTimestamp = now > _lastTimestamp ? now : _lastTimestamp + 1;
    try {
      task.detectAsync(
        VisionImage.deferred(() {
          if (frame.format.group != ImageFormatGroup.bgra8888 ||
              frame.planes.length != 1) {
            throw StateError('Webcam không xuất khung hình BGRA');
          }
          final plane = frame.planes.single;
          return VisionImage.fromPixels(
            pixels: plane.bytes,
            width: frame.width,
            height: frame.height,
            bytesPerRow: plane.bytesPerRow,
            format: VisionPixelFormat.bgra,
          );
        }),
        timestampMilliseconds: _lastTimestamp,
      );
    } catch (error) {
      _onStreamError(error);
    }
  }

  void _onResult(PoseLandmarkerResult result) {
    _completed++;
    _rate.record(_clock.elapsed);
    if (mounted) {
      setState(
        () => _pose = result.poseLandmarks.isEmpty
            ? const []
            : result.poseLandmarks.first,
      );
    }
  }

  void _onStreamError(Object error) {
    if (mounted) {
      setState(() => _error = 'Phân tích khung hình thất bại: $error');
    }
  }

  void _updateMetrics() {
    final task = _landmarker;
    if (task == null || !mounted) return;
    setState(() {
      _fps = _rate.fps(_clock.elapsed);
      _dropped = task.droppedFrames;
    });
    if (_clock.elapsed.inSeconds % 5 == 0) {
      debugPrint(
        'POSE_CAMERA_METRICS platform=Windows model=Lite delegate=CPU '
        'elapsed_s=${_clock.elapsed.inSeconds} fps=${_fps.toStringAsFixed(1)} '
        'received=$_received completed=$_completed dropped=$_dropped',
      );
    }
  }

  Future<void> _stop() async {
    _ticker?.cancel();
    _ticker = null;
    final camera = _camera;
    final task = _landmarker;
    final results = _results;
    _camera = null;
    _landmarker = null;
    _results = null;
    _clock.stop();
    if (camera?.value.isStreamingImages ?? false) {
      await camera!.stopImageStream();
    }
    await camera?.dispose();
    await task?.dispose();
    await results?.cancel();
    if (mounted) setState(() => _pose = const []);
  }

  @override
  void dispose() {
    unawaited(_stop());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final camera = _camera;
    final active = camera != null && camera.value.isInitialized;
    final ringColor = _pose.length == 33
        ? FitColors.positive
        : FitColors.accent;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const FitBackHeader('Thử camera và khung xương'),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FitStaggerEntrance(
                      index: 0,
                      child: FitCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'MediaPipe Pose Landmarker Lite · CPU · Windows',
                              style: FitText.section15,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Chỉ xử lý trong bộ nhớ. Không lưu ảnh hoặc video.',
                              style: FitText.caption13,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: FitColors.t1,
                          borderRadius: BorderRadius.circular(FitRadius.card),
                          border: Border.all(color: FitColors.line),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(FitRadius.card),
                          child: FitStateSwitcher(
                            child: active
                                ? Center(
                                    key: const ValueKey('camera-active'),
                                    child: AspectRatio(
                                      aspectRatio: camera.value.aspectRatio,
                                      child: Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          CameraPreview(camera),
                                          CustomPaint(
                                            painter: _PosePainter(
                                              _pose,
                                              mirror: true,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  )
                                : Center(
                                    key: const ValueKey('camera-idle'),
                                    child: Padding(
                                      padding: const EdgeInsets.all(20),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            LucideIcons300.camera,
                                            size: 28,
                                            color: FitColors.onDarkFaint,
                                          ),
                                          const SizedBox(height: 10),
                                          Text(
                                            'Nhấn “Bắt đầu camera” để dùng webcam',
                                            textAlign: TextAlign.center,
                                            style: FitText.body14.copyWith(
                                              color: FitColors.onDarkMuted,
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
                    if (_error != null) ...[
                      const SizedBox(height: 10),
                      FitCard(
                        color: FitColors.negativeSoft,
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          _error!,
                          style: FitText.caption13.copyWith(
                            color: FitColors.negative,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    FitStaggerEntrance(
                      index: 1,
                      child: FitCard(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                FitProgressRing(
                                  progress: (_pose.length / 33).clamp(0.0, 1.0),
                                  size: 50,
                                  strokeWidth: 5,
                                  color: ringColor,
                                  semanticsLabel:
                                      'Khớp đang vẽ ${_pose.length} trên 33',
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      '${_pose.length}',
                                      style: FitText.number(
                                        18,
                                        color: ringColor,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            FittedBox(
                                              fit: BoxFit.scaleDown,
                                              alignment: Alignment.centerLeft,
                                              child: Text(
                                                _fps.toStringAsFixed(1),
                                                style: FitText.number(28),
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text('FPS', style: FitText.label12),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            FittedBox(
                                              fit: BoxFit.scaleDown,
                                              alignment: Alignment.centerLeft,
                                              child: Text(
                                                '${_pose.length}/33',
                                                style: FitText.number(
                                                  28,
                                                  color: ringColor,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              'Điểm khớp',
                                              style: FitText.label12,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            const Divider(height: 1),
                            const SizedBox(height: 8),
                            Text(
                              'FPS suy luận (5 giây): ${_fps.toStringAsFixed(1)}',
                              style: FitText.caption13,
                            ),
                            Text(
                              'Khung MediaPipe bỏ: $_dropped',
                              style: FitText.caption13,
                            ),
                            Text(
                              'Khung nhận: $_received · kết quả: $_completed',
                              style: FitText.caption13,
                            ),
                            Text(
                              'Khớp đang vẽ: ${_pose.length}/33',
                              style: FitText.caption13,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    FitButton(
                      label: _starting
                          ? 'Đang mở camera…'
                          : camera == null
                          ? 'Bắt đầu camera'
                          : 'Dừng camera',
                      icon: camera == null
                          ? LucideIcons300.camera
                          : LucideIcons300.square,
                      kind: camera == null
                          ? FitButtonKind.primary
                          : FitButtonKind.dark,
                      onPressed: _starting
                          ? null
                          : () {
                              if (!MediaQuery.disableAnimationsOf(context)) {
                                HapticFeedback.lightImpact();
                              }
                              if (camera == null) {
                                _start();
                              } else {
                                _stop();
                              }
                            },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PosePainter extends CustomPainter {
  const _PosePainter(this.pose, {required this.mirror});
  final List<NormalizedLandmark> pose;
  final bool mirror;

  @override
  void paint(Canvas canvas, Size size) {
    if (pose.length != 33) return;
    final line = Paint()
      ..color = FitColors.plateRed
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final dot = Paint()..color = Colors.white;
    Offset point(int index) => Offset(
      (mirror ? 1 - pose[index].x : pose[index].x) * size.width,
      pose[index].y * size.height,
    );
    for (final (start, end) in PoseLandmarksConnections.all) {
      canvas.drawLine(point(start), point(end), line);
    }
    for (var i = 0; i < 33; i++) {
      canvas.drawCircle(point(i), 3.5, dot);
    }
  }

  @override
  bool shouldRepaint(covariant _PosePainter oldDelegate) =>
      oldDelegate.pose != pose || oldDelegate.mirror != mirror;
}
