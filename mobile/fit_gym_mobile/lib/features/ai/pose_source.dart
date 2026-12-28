import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:mediapipe_vision/mediapipe_vision.dart';

import '../pose/frame_rate_tracker.dart';
import 'camera_pixels.dart';
import 'clip_store.dart';
import 'pose_frame.dart';
import 'video_analysis.dart';

/// Live pose landmarks from a camera. Frames stay in memory.
abstract interface class PoseSource {
  Stream<PoseFrame> get frames;
  double get fps;

  /// Camera width / height, used to place landmarks on the preview.
  double get aspectRatio;
  Future<void> start();
  Future<void> stop();
  Widget? preview();

  /// Starts keeping the set, from the first counted moment.
  Future<void> startRecording();

  /// Ends the recording; the path of the MP4, or null when there is none.
  Future<String?> stopRecording();

  /// Pictures kept in memory because the set could not be recorded.
  List<RecordedVideoFrame> takeRecordedFrames() => const [];
}

/// Camera + MediaPipe Pose Landmarker Lite on the CPU (Windows webcam, Android).
class WebcamPoseSource implements PoseSource {
  final _out = StreamController<PoseFrame>.broadcast();
  final _clock = Stopwatch();
  final _rate = FrameRateTracker();
  CameraController? _camera;
  PoseLandmarker? _landmarker;
  StreamSubscription<PoseLandmarkerResult>? _results;
  int _lastTimestamp = -1;
  double _aspect = 4 / 3;
  int _rotation = 0;
  bool _stopping = false;
  ClipBuffer? _clips;
  bool get _desktop => defaultTargetPlatform == TargetPlatform.windows;

  @override
  Stream<PoseFrame> get frames => _out.stream;
  @override
  double get fps => _rate.fps(_clock.elapsed);
  @override
  double get aspectRatio => _aspect;

  @override
  Future<void> start() async {
    final android = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    if (!android && defaultTargetPlatform != TargetPlatform.windows) {
      throw StateError('Kiểm tra tư thế hiện chỉ chạy trên Windows và Android');
    }
    final cameras = await availableCameras();
    if (cameras.isEmpty) {
      throw StateError(
        android ? 'Không tìm thấy camera trên máy' : 'Không tìm thấy webcam. Hãy bật quyền camera trong Cài đặt Windows',
      );
    }
    // The front camera faces the member and, like the webcam, has a mirrored preview.
    final lens = cameras.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.front,
      orElse: () => cameras.first,
    );
    // shortcut: assumes the phone is held upright, read the device rotation when landscape is supported.
    _rotation = android ? lens.sensorOrientation : 0;
    final landmarker = await PoseLandmarker.create(
      PoseLandmarkerOptions(
        model: VisionModels.poseLandmarker,
        runningMode: RunningMode.liveStream,
        delegate: Delegate.cpu,
      ),
    );
    _stopping = false;
    _clips = null;
    final camera = CameraController(
      android ? lens : cameras.first,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: android
          ? ImageFormatGroup.yuv420
          : ImageFormatGroup.bgra8888,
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
    late final image = toUprightBgra(frame, _rotation);
    if (_clips != null && frame.planes.isNotEmpty) {
      _clips!.add(image, _lastTimestamp);
    }
    try {
      task.detectAsync(
        VisionImage.deferred(
          () => VisionImage.fromPixels(
            pixels: image.bytes,
            width: image.width,
            height: image.height,
            bytesPerRow: image.bytesPerRow,
            format: VisionPixelFormat.bgra,
          ),
        ),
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
    _out.add(poseFrameOf(result, ms, _aspect));
  }

  /// Records the set to an MP4 beside the live analysis. When the camera cannot do that,
  /// pictures are kept in memory instead, so the replay still works.
  @override
  Future<void> startRecording() async {
    final camera = _camera;
    if (camera == null) return;
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        await camera.stopImageStream();
        await camera.startVideoRecording(onAvailable: _onFrame);
      } else {
        // camera_desktop records only when the image stream was started on its own before.
        await camera.startVideoRecording();
      }
    } catch (_) {
      _clips = ClipBuffer();
      if (!_stopping && !_desktop && !camera.value.isStreamingImages) {
        await camera.startImageStream(_onFrame);
      }
    }
  }

  @override
  Future<String?> stopRecording() async {
    final camera = _camera;
    if (camera == null || !camera.value.isRecordingVideo) return null;
    try {
      return (await camera.stopVideoRecording()).path;
    } catch (_) {
      return null;
    }
  }

  @override
  List<RecordedVideoFrame> takeRecordedFrames() => _clips?.take() ?? const [];

  @override
  Future<void> stop() async {
    _stopping = true;
    final camera = _camera, task = _landmarker, results = _results;
    _camera = null;
    _landmarker = null;
    _results = null;
    _clock.stop();
    if (camera?.value.isRecordingVideo ?? false) {
      // Left without finishing: nobody asked to keep this recording.
      try {
        await deleteQuietly((await camera!.stopVideoRecording()).path);
      } catch (_) {}
    }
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
