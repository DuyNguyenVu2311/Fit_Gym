import 'package:flutter/material.dart';

import 'app.dart';
import 'core/ui/exercise_infographic.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Read the asset manifest before any screen is built: on Windows the first read started
  // inside a FutureBuilder never completed, so every exercise image fell back or vanished (20/12/2026).
  await exerciseVisualAssets();
  runApp(const FitGymApp());
}
