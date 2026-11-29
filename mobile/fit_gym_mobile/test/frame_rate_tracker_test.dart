import 'package:fit_gym_mobile/features/pose/frame_rate_tracker.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'FPS counts completed results and drops results older than five seconds',
    () {
      final tracker = FrameRateTracker();
      tracker.record(const Duration(milliseconds: 500));
      tracker.record(const Duration(seconds: 1));
      expect(tracker.fps(const Duration(seconds: 1)), 2);
      tracker.record(const Duration(seconds: 6));
      expect(tracker.fps(const Duration(seconds: 6)), 0.4);
    },
  );
}
