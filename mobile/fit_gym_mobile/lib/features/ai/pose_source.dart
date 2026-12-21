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

  /// Returns the in-memory downsampled camera frames captured during this set.
  List<RecordedVideoFrame> takeRecordedFrames() => const [];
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
  int _lastCaptureMs = -9999;
  double _aspect = 4 / 3;
  bool _stopping = false;
  final List<RecordedVideoFrame> _clips = [];
  static const int _maxClipFrames = 200;
  static const int _captureIntervalMs = 140;
  static const int _clipWidth = 240;
  static const int _clipHeight = 180;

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
    _stopping = false;
    _clips.clear();
    _lastCaptureMs = -9999;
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
    if (task == null || _stopping) return;
    final now = _clock.elapsedMilliseconds;
    _lastTimestamp = now > _lastTimestamp ? now : _lastTimestamp + 1;
    if (now - _lastCaptureMs >= _captureIntervalMs && frame.planes.isNotEmpty) {
      _lastCaptureMs = now;
      _captureDownsampled(frame, _lastTimestamp);
    }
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

  void _captureDownsampled(CameraImage frame, int ms) {
    final srcW = frame.width;
    final srcH = frame.height;
    if (srcW <= 0 || srcH <= 0) return;
    final plane = frame.planes.single;
    final src = plane.bytes;
    final stride = plane.bytesPerRow;
    if (src.length < srcH * stride) return;

    final dstW = _clipWidth;
    final dstH = _clipHeight;
    final out = Uint8List(dstW * dstH * 4);
    for (var y = 0; y < dstH; y++) {
      final sy = (y * srcH) ~/ dstH;
      final srcRow = sy * stride;
      final dstRow = y * dstW * 4;
      for (var x = 0; x < dstW; x++) {
        final sx = (x * srcW) ~/ dstW;
        final si = srcRow + sx * 4;
        final di = dstRow + x * 4;
        if (si + 3 < src.length) {
          out[di] = src[si];
          out[di + 1] = src[si + 1];
          out[di + 2] = src[si + 2];
          out[di + 3] = 255;
        }
      }
    }
    if (_clips.length >= _maxClipFrames) {
      _clips.removeAt(0);
    }
    _clips.add(
      RecordedVideoFrame(ms: ms, width: dstW, height: dstH, bgra: out),
    );
  }

  @override
  List<RecordedVideoFrame> takeRecordedFrames() {
    final copy = List<RecordedVideoFrame>.unmodifiable(_clips);
    _clips.clear();
    return copy;
  }

  @override
  Future<void> stop() async {
    _stopping = true;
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
    if (_stopping) return null;
    final camera = _camera;
    return camera != null && camera.value.isInitialized
        ? CameraPreview(camera)
        : null;
  }
}
