import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mediapipe_vision/mediapipe_vision.dart';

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
    return Scaffold(
      appBar: AppBar(title: const Text('Thử camera và khung xương')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('MediaPipe Pose Landmarker Lite · CPU · Windows'),
              const SizedBox(height: 10),
              const Text('Chỉ xử lý trong bộ nhớ. Không lưu ảnh hoặc video.'),
              const SizedBox(height: 14),
              Expanded(
                child: Center(
                  child: camera == null || !camera.value.isInitialized
                      ? const Text('Nhấn “Bắt đầu camera” để dùng webcam')
                      : AspectRatio(
                          aspectRatio: camera.value.aspectRatio,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              CameraPreview(camera),
                              CustomPaint(
                                painter: _PosePainter(_pose, mirror: true),
                              ),
                            ],
                          ),
                        ),
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    _error!,
                    style: const TextStyle(color: Colors.redAccent),
                  ),
                ),
              Text('FPS suy luận (5 giây): ${_fps.toStringAsFixed(1)}'),
              Text('Khung MediaPipe bỏ: $_dropped'),
              Text('Khung nhận: $_received · kết quả: $_completed'),
              Text('Khớp đang vẽ: ${_pose.length}/33'),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: _starting
                    ? null
                    : camera == null
                    ? _start
                    : _stop,
                child: Text(
                  _starting
                      ? 'Đang mở camera…'
                      : camera == null
                      ? 'Bắt đầu camera'
                      : 'Dừng camera',
                ),
              ),
            ],
          ),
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
      ..color = const Color(0xFFFF6A2B)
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
