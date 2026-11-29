/// Counts completed inference results in the most recent five seconds.
class FrameRateTracker {
  static const window = Duration(seconds: 5);
  final List<Duration> _results = [];

  void record(Duration elapsed) {
    _results.add(elapsed);
    _prune(elapsed);
  }

  double fps(Duration elapsed) {
    _prune(elapsed);
    final seconds = elapsed < window
        ? elapsed.inMicroseconds / Duration.microsecondsPerSecond
        : window.inSeconds.toDouble();
    return seconds <= 0 ? 0 : _results.length / seconds;
  }

  void _prune(Duration elapsed) {
    _results.removeWhere((time) => elapsed - time > window);
  }
}
