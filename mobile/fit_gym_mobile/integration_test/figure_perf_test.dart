// Frame timing of the exercise 3D figure, measured on the device it runs on (not in a test VM).
// Run: flutter drive --profile -d windows --driver=test_driver/perf_driver.dart --target=integration_test/figure_perf_test.dart
// The summary goes to build/figure_perf.timeline_summary.json.
import 'package:fit_gym_mobile/core/ui/exercise_motions.dart';
import 'package:fit_gym_mobile/core/ui/figure3d.dart';
import 'package:fit_gym_mobile/core/ui/fit_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('figure_perf', (tester) async {
    // Squat with its worked muscles, as on the exercise detail page.
    await tester.pumpWidget(
      MaterialApp(
        theme: buildFitTheme(),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 400,
              child: ExerciseFigure3D(
                motion: exerciseMotions['squat']!,
                phases: const [
                  MotionPhase(
                    'Hạ xuống',
                    lengthen: ['gluteusMaximus', 'quadriceps'],
                  ),
                  MotionPhase(
                    'Đứng lên',
                    contract: ['gluteusMaximus', 'quadriceps'],
                  ),
                ],
                primary: const ['gluteusMaximus', 'quadriceps'],
                secondary: const ['hamstrings', 'erectorSpinae'],
              ),
            ),
          ),
        ),
      ),
    );
    binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
    await binding.traceAction(
      () => Future<void>.delayed(const Duration(seconds: 10)),
      reportKey: 'figure_perf',
    );
  });
}
