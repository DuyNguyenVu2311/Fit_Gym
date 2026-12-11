import 'package:flutter_driver/flutter_driver.dart' as driver;
import 'package:integration_test/integration_test_driver.dart';

/// Writes the frame timing summary of integration_test/figure_perf_test.dart to build/.
Future<void> main() => integrationDriver(
  responseDataCallback: (data) async {
    final timeline = driver.Timeline.fromJson(
      data!['figure_perf'] as Map<String, dynamic>,
    );
    await driver.TimelineSummary.summarize(timeline)
        .writeTimelineToFile('figure_perf', pretty: true, includeSummary: true);
  },
);
