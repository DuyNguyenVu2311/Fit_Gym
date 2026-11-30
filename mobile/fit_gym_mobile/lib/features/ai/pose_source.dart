import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:mediapipe_vision/mediapipe_vision.dart';

import '../pose/frame_rate_tracker.dart';
import 'pose_frame.dart';

/// Live pose landmarks from a camera. Frames stay in memory.
abstract interface class PoseSource {
  Stream<PoseFrame> get frames;
  double get fps;

  /// Camera width / height, used to place landmarks on the preview.
  double get aspectRatio;
  Future<void> start();
  Future<void> stop();
  Widget? preview();
}

/// Webcam + MediaPipe Pose Landmarker Lite on the CPU (Windows).
class WebcamPoseSource implements PoseSource {
  final _out = StreamController<PoseFrame>.broadcast();
  final _clock = Stopwatch();
  final _rate = FrameRateTracker();
  CameraController? _camera;
  PoseLandmarker? _landmarker;
  StreamSubscription<PoseLandmarkerResult>? _results;
  int _lastTimestamp = -1;
  double _aspect = 4 / 3;

  @override
  Stream<PoseFrame> get frames => _out.stream;
  @override
  double get fps => _rate.fps(_clock.elapsed);
  @override
  double get aspectRatio => _aspect;

  @override
  Future<void> start() async {
    if (defaultTargetPlatform != TargetPlatform.windows) {
      throw StateError('Kiểm tra tư thế hiện chỉ chạy với webcam trên Windows');
    }
    final cameras = await availableCameras();
    if (cameras.isEmpty) {
      throw StateError(
        'Không tìm thấy webcam. Hãy bật quyền camera trong Cài đặt Windows',
      );
    }
    final landmarker = await PoseLandmarker.create(
      PoseLandmarkerOptions(
        model: VisionModels.poseLandmarker,
        runningMode: RunningMode.liveStream,
        delegate: Delegate.cpu,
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
    final task = _landmarker;
    if (task == null) return;
    final now = _clock.elapsedMilliseconds;
    _lastTimestamp = now > _lastTimestamp ? now : _lastTimestamp + 1;
    try {
      task.detectAsync(
        VisionImage.deferred(() {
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
      _out.addError(error);
    }
  }

  void _onResult(PoseLandmarkerResult result) {
    _rate.record(_clock.elapsed);
    if (result.imageHeight > 0) {
      _aspect = result.imageWidth / result.imageHeight;
    }
    final ms = result.timestampMilliseconds ?? _clock.elapsedMilliseconds;
    if (result.poseLandmarks.isEmpty) {
      _out.add(PoseFrame(ms, const []));
      return;
    }
    _out.add(
      PoseFrame(
        ms,
        [
          for (final p in result.poseLandmarks.first)
            Joint(p.x * _aspect, p.y, p.z * _aspect, p.visibility ?? 0),
        ],
        [
          if (result.poseWorldLandmarks.isNotEmpty)
            for (final p in result.poseWorldLandmarks.first)
              Joint(p.x, p.y, p.z, p.visibility ?? 0),
        ],
      ),
    );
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
