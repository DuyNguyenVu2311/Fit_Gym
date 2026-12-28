import 'dart:math';

import 'package:mediapipe_vision/mediapipe_vision.dart';
import 'package:video_frames/video_frames.dart';

import 'camera_pixels.dart';
import 'pose_frame.dart';
import 'squat_analyzer.dart';

/// Picks frames of a video at 30 a second at most. The rules smooth over a number of frames,
/// so a 60 fps phone video must not be judged on half the time a webcam clip is.
class FramePacer {
  static const _stepUs = 1000000 / 30;
  double _nextUs = 0;

  bool take(int us) {
    // A few ms early still counts: real timestamps jitter around the frame rate.
    if (us + 4000 < _nextUs) return false;
    _nextUs = max(_nextUs + _stepUs, us.toDouble());
    return true;
  }
}

/// Short side of the replay pictures, as sharp as fits in about 200 MB for the whole clip.
int replayShortSide(int pictures, double longPerShort) =>
    sqrt(200e6 / (2 * max(1, pictures) * max(1, longPerShort)))
        .clamp(180, 480)
        .round();

/// Longest video the app takes: a set of 20 slow reps fits, and the wait stays bearable.
const maxVideo = Duration(minutes: 2);

/// Runs [analyzer] over the video at [path], on this device. The recorded set and an uploaded
/// video both go through here, so the saved result can be reproduced from the clip.
Future<SquatAnalysis> analyzeVideo(
  String path,
  FormAnalyzer analyzer, {
  void Function(double progress)? onProgress,
  bool Function()? cancelled,
}) async {
  final reader = await VideoFileReader.open(path);
  PoseLandmarker? task;
  try {
    // A second of slack: phones round the length up.
    if ((reader.duration ?? Duration.zero) >
        maxVideo + const Duration(seconds: 1)) {
      throw const FormatException(
        'Video dài quá 2 phút. Hãy cắt còn một hiệp rồi tải lại.',
      );
    }
    task = await PoseLandmarker.create(
      PoseLandmarkerOptions(
        model: VisionModels.poseLandmarker,
        runningMode: RunningMode.video,
        delegate: Delegate.cpu,
      ),
    );
    final totalUs = reader.duration?.inMicroseconds ?? 0;
    final rate = min(30.0, reader.frameRate ?? 30);
    final pacer = FramePacer();
    ClipBuffer? clips;
    var lastMs = -1;
    while (!(cancelled?.call() ?? false)) {
      final frame = await reader.next();
      if (frame == null) break;
      final us = frame.timestampMicroseconds;
      if (!pacer.take(us)) continue;
      final image = uprightVideoFrame(frame, reader.rotationDegrees);
      lastMs = max(lastMs + 1, us ~/ 1000);
      clips ??= ClipBuffer(
        shortSide: replayShortSide(
          (totalUs / 1e6 * rate).ceil(),
          max(image.width, image.height) / min(image.width, image.height),
        ),
      );
      clips.add(image, lastMs);
      final result = await task.detectForVideo(
        VisionImage.fromPixels(
          pixels: image.bytes,
          width: image.width,
          height: image.height,
          bytesPerRow: image.bytesPerRow,
          format: VisionPixelFormat.bgra,
        ),
        timestampMilliseconds: lastMs,
      );
      analyzer.add(poseFrameOf(result, lastMs, image.width / image.height));
      if (totalUs > 0) onProgress?.call((us / totalUs).clamp(0, 1));
    }
    if (lastMs < 0) throw const FormatException('Video không có hình.');
    return analyzer.finish().withRecordedFrames(clips?.take() ?? const []);
  } finally {
    await reader.close();
    await task?.dispose();
  }
}

/// [result] as a [PoseFrame]: x is multiplied by width / height so both axes share one scale.
PoseFrame poseFrameOf(PoseLandmarkerResult result, int ms, double aspect) =>
    PoseFrame(
      ms,
      [
        if (result.poseLandmarks.isNotEmpty)
          for (final p in result.poseLandmarks.first)
            Joint(p.x * aspect, p.y, p.z * aspect, p.visibility ?? 0),
      ],
      [
        if (result.poseLandmarks.isNotEmpty &&
            result.poseWorldLandmarks.isNotEmpty)
          for (final p in result.poseWorldLandmarks.first)
            Joint(p.x, p.y, p.z, p.visibility ?? 0),
      ],
    );
