import 'dart:async';
import 'dart:ui' as ui;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:mediapipe_vision/mediapipe_vision.dart';

/// What the camera sees right now: how many faces, and how closed the eyes are (0 open, 1 shut).
class FaceSignal {
  const FaceSignal(this.faces, this.blink);
  final int faces;
  final double blink;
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
  final _out = StreamController<FaceSignal>.broadcast();
  final _clock = Stopwatch();
  CameraController? _camera;
  FaceLandmarker? _landmarker;
  StreamSubscription<FaceLandmarkerResult>? _results;
  Completer<Uint8List>? _capture;
  int _lastTimestamp = -1;

  @override
  Stream<FaceSignal> get signals => _out.stream;

  @override
  Future<void> start() async {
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
        numFaces: 2,
        outputFaceBlendshapes: true,
      ),
    );
    final camera = CameraController(
      cameras.first,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.bgra8888,
    );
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
      await stop();
      await camera.dispose();
      await landmarker.dispose();
      rethrow;
    }
  }

  void _onFrame(CameraImage frame) {
    final plane = frame.planes.single;
    final pending = _capture;
    if (pending != null && !pending.isCompleted) {
      _capture = null;
      _encode(
        Uint8List.fromList(plane.bytes),
        frame.width,
        frame.height,
        plane.bytesPerRow,
      ).then(pending.complete, onError: pending.completeError);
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
    var blink = 0.0;
    if (result.faceBlendshapes.isNotEmpty) {
      for (final c in result.faceBlendshapes.first) {
        if (c.categoryName == 'eyeBlinkLeft' ||
            c.categoryName == 'eyeBlinkRight') {
          if (c.score > blink) blink = c.score;
        }
      }
    }
    _out.add(FaceSignal(result.faceLandmarks.length, blink));
  }

  @override
  Future<Uint8List> capture() {
    if (_camera == null) return Future.error(StateError('Camera chưa mở'));
    return (_capture ??= Completer<Uint8List>()).future;
  }

  @override
  Future<void> stop() async {
    final camera = _camera, task = _landmarker, results = _results;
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
  }

  @override
  Widget? preview() {
    final camera = _camera;
    return camera != null && camera.value.isInitialized
        ? CameraPreview(camera)
        : null;
  }
}
