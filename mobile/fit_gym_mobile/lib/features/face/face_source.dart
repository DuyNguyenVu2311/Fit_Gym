import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:mediapipe_vision/mediapipe_vision.dart';

import '../../core/ui/fit_tokens.dart';

/// What the camera sees right now: how many faces, and how closed the eyes are (0 open, 1 shut).
class FaceSignal {
  const FaceSignal(this.faces, this.blink);
  final int faces;
  final double blink;
}

/// Oval the member puts their face in at the door. Only a face inside it counts, and only
/// the area around it is sent, so people walking behind do not block the scan.
/// Values are fractions of the camera frame; the oval is centred, so a mirrored preview matches.
class FaceGuide {
  static const cx = 0.5, cy = 0.48, rx = 0.2, ry = 0.36;

  /// A face narrower than this is someone further back, not the person at the door.
  static const minWidth = 0.16;

  /// Whether a face spanning these bounds sits in the oval and is close enough.
  static bool holds(double minX, double maxX, double minY, double maxY) {
    final dx = ((minX + maxX) / 2 - cx) / rx;
    final dy = ((minY + maxY) / 2 - cy) / ry;
    return dx * dx + dy * dy <= 1 && maxX - minX >= minWidth;
  }

  /// Pixel box around the oval (with a 15% margin) for a frame of this size.
  static ({int left, int top, int width, int height}) box(
    int width,
    int height,
  ) {
    final left = ((cx - rx * 1.15) * width).floor().clamp(0, width);
    final right = ((cx + rx * 1.15) * width).ceil().clamp(0, width);
    final top = ((cy - ry * 1.15) * height).floor().clamp(0, height);
    final bottom = ((cy + ry * 1.15) * height).ceil().clamp(0, height);
    return (left: left, top: top, width: right - left, height: bottom - top);
  }

  /// Copies the guide box out of a BGRA frame; rows of the result are tightly packed.
  static Uint8List cropBgra(
    Uint8List bgra,
    int width,
    int height,
    int rowBytes,
  ) {
    final b = box(width, height);
    final out = Uint8List(b.width * b.height * 4);
    for (var y = 0; y < b.height; y++) {
      final from = (b.top + y) * rowBytes + b.left * 4;
      out.setRange(y * b.width * 4, (y + 1) * b.width * 4, bgra, from);
    }
    return out;
  }
}

/// Draws the [FaceGuide] oval over a camera preview: dims the outside, outline turns
/// green once a face is in it.
class FaceGuideOverlay extends StatelessWidget {
  const FaceGuideOverlay({super.key, required this.held});
  final bool held;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _GuidePainter(held));
}

class _GuidePainter extends CustomPainter {
  const _GuidePainter(this.held);
  final bool held;

  @override
  void paint(Canvas canvas, Size size) {
    final oval = Rect.fromCenter(
      center: Offset(FaceGuide.cx * size.width, FaceGuide.cy * size.height),
      width: FaceGuide.rx * 2 * size.width,
      height: FaceGuide.ry * 2 * size.height,
    );
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Offset.zero & size)
        ..addOval(oval),
      Paint()..color = const Color(0x73000000),
    );
    canvas.drawOval(
      oval,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = held ? FitColors.positive : const Color(0xFFFFFFFF),
    );
  }

  @override
  bool shouldRepaint(_GuidePainter old) => old.held != held;
}

/// Basic liveness: eyes open, then shut, then open again, with exactly one face in view.
/// A printed photo never blinks; a replayed video still can, so this is only a first barrier.
class BlinkDetector {
  static const openBelow = 0.3, shutAbove = 0.6;
  bool _open = false, _shut = false;
  bool passed = false;

  void add(FaceSignal s) {
    if (s.faces != 1) return;
    if (s.blink < openBelow) {
      if (_shut) passed = true;
      _open = true;
    } else if (s.blink > shutAbove && _open) {
      _shut = true;
    }
  }

  void reset() => _open = _shut = passed = false;
}

/// Live face signals from a camera plus a still capture. Photos stay in memory.
abstract interface class FaceSource {
  Stream<FaceSignal> get signals;
  Future<void> start();
  Future<void> stop();
  Widget? preview();

  /// PNG of the next camera frame.
  Future<Uint8List> capture();
}

/// Webcam + MediaPipe Face Landmarker (blendshapes give eyeBlinkLeft/Right).
class WebcamFaceSource implements FaceSource {
  /// [guided]: count only the face inside [FaceGuide] and send only that area (door scanner).
  WebcamFaceSource({this.guided = false});
  final bool guided;
  final _out = StreamController<FaceSignal>.broadcast();
  final _clock = Stopwatch();
  CameraController? _camera;
  FaceLandmarker? _landmarker;
  StreamSubscription<FaceLandmarkerResult>? _results;
  Completer<Uint8List>? _capture;
  Future<void>? _stoppingFuture;
  bool _stopping = false;
  int _lastTimestamp = -1;

  @override
  Stream<FaceSignal> get signals => _out.stream;

  @override
  Future<void> start() async {
    if (_stoppingFuture != null) {
      await _stoppingFuture;
    }
    if (defaultTargetPlatform != TargetPlatform.windows) {
      throw StateError('Quét khuôn mặt hiện chỉ chạy với webcam trên Windows');
    }
    final cameras = await availableCameras();
    if (cameras.isEmpty) {
      throw StateError(
        'Không tìm thấy webcam. Hãy bật quyền camera trong Cài đặt Windows',
      );
    }
    final landmarker = await FaceLandmarker.create(
      FaceLandmarkerOptions(
        model: VisionModels.faceLandmarker,
        runningMode: RunningMode.liveStream,
        delegate: Delegate.cpu,
        // Guided mode looks past a few bystanders to find the face in the oval.
        numFaces: guided ? 4 : 2,
        outputFaceBlendshapes: true,
      ),
    );
    final camera = CameraController(
      cameras.first,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.bgra8888,
    );
    _stopping = false;
    _lastTimestamp = -1;
    try {
      _results = landmarker.results.listen(_onResult, onError: _out.addError);
      await camera.initialize();
      _landmarker = landmarker;
      _camera = camera;
      _clock
        ..reset()
        ..start();
      await camera.startImageStream(_onFrame);
    } catch (_) {
      final ownsCamera = _camera == null;
      final ownsLandmarker = _landmarker == null;
      await stop();
      if (ownsCamera) await camera.dispose();
      if (ownsLandmarker) await landmarker.dispose();
      rethrow;
    }
  }

  void _onFrame(CameraImage frame) {
    if (_stopping) return;
    final plane = frame.planes.single;
    final pending = _capture;
    if (pending != null && !pending.isCompleted) {
      _capture = null;
      final b = guided ? FaceGuide.box(frame.width, frame.height) : null;
      final shot = b != null
          ? _encode(
              FaceGuide.cropBgra(
                plane.bytes,
                frame.width,
                frame.height,
                plane.bytesPerRow,
              ),
              b.width,
              b.height,
              b.width * 4,
            )
          : _encode(
              Uint8List.fromList(plane.bytes),
              frame.width,
              frame.height,
              plane.bytesPerRow,
            );
      shot.then(pending.complete, onError: pending.completeError);
    }
    final task = _landmarker;
    if (task == null) return;
    final now = _clock.elapsedMilliseconds;
    _lastTimestamp = now > _lastTimestamp ? now : _lastTimestamp + 1;
    try {
      task.detectAsync(
        VisionImage.deferred(
          () => VisionImage.fromPixels(
            pixels: plane.bytes,
            width: frame.width,
            height: frame.height,
            bytesPerRow: plane.bytesPerRow,
            format: VisionPixelFormat.bgra,
          ),
        ),
        timestampMilliseconds: _lastTimestamp,
      );
    } catch (error) {
      _out.addError(error);
    }
  }

  static Future<Uint8List> _encode(
    Uint8List bgra,
    int width,
    int height,
    int rowBytes,
  ) {
    final done = Completer<Uint8List>();
    ui.decodeImageFromPixels(bgra, width, height, ui.PixelFormat.bgra8888, (
      image,
    ) async {
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      png == null
          ? done.completeError(StateError('Không mã hóa được ảnh'))
          : done.complete(png.buffer.asUint8List());
    }, rowBytes: rowBytes);
    return done.future;
  }

  void _onResult(FaceLandmarkerResult result) {
    // Indexes of the faces that count: all of them, or only those in the oval.
    final counted = [
      for (final (i, points) in result.faceLandmarks.indexed)
        if (!guided ||
            FaceGuide.holds(
              points.map((p) => p.x).reduce(min),
              points.map((p) => p.x).reduce(max),
              points.map((p) => p.y).reduce(min),
              points.map((p) => p.y).reduce(max),
            ))
          i,
    ];
    var blink = 0.0;
    if (counted.isNotEmpty && counted.first < result.faceBlendshapes.length) {
      for (final c in result.faceBlendshapes[counted.first]) {
        if (c.categoryName == 'eyeBlinkLeft' ||
            c.categoryName == 'eyeBlinkRight') {
          if (c.score > blink) blink = c.score;
        }
      }
    }
    _out.add(FaceSignal(counted.length, blink));
  }

  @override
  Future<Uint8List> capture() {
    if (_camera == null) return Future.error(StateError('Camera chưa mở'));
    return (_capture ??= Completer<Uint8List>()).future;
  }

  @override
  Future<void> stop() {
    if (_stoppingFuture != null) return _stoppingFuture!;
    _stopping = true;
    final pending = _capture;
    _capture = null;
    if (pending != null && !pending.isCompleted) {
      pending.completeError(StateError('Camera đã tắt'));
    }
    final camera = _camera, task = _landmarker, results = _results;
    _camera = null;
    _landmarker = null;
    _results = null;
    _clock.stop();

    final future = () async {
      try {
        if (camera != null) {
          if (camera.value.isStreamingImages) {
            await camera.stopImageStream();
          }
          // Let CameraPreview unmount on the current frame before disposing the controller.
          await Future<void>.delayed(const Duration(milliseconds: 50));
          await camera.dispose();
        }
        await task?.dispose();
        await results?.cancel();
      } finally {
        _stopping = false;
        _stoppingFuture = null;
      }
    }();
    _stoppingFuture = future;
    return future;
  }

  @override
  Widget? preview() {
    if (_stopping) return null;
    final camera = _camera;
    return camera != null && camera.value.isInitialized
        ? CameraPreview(camera)
        : null;
  }
}
