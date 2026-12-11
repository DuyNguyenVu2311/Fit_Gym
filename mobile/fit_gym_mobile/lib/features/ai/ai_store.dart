import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';

import 'squat_analyzer.dart';

/// On-device AI data: camera consent, the last run's landmarks and the
/// evaluation log. Nothing here is sent to the server.
abstract interface class AiLocalStore {
  Future<bool> hasConsent();
  Future<void> saveConsent();
  Future<void> saveRun(SquatAnalysis analysis);

  /// Appends [row] to the exercise's evaluation log, writing [header] first in a new file.
  Future<void> appendEval(String exerciseName, String header, String row);
  Future<void> clear();
}

class DeviceAiStore implements AiLocalStore {
  const DeviceAiStore();

  static const _storage = FlutterSecureStorage();
  static const _consentKey = 'fitgym.ai.cameraConsentAt';
  // Each exercise has its own fault columns, so each gets its own file.
  static const _evalFiles = ['ai_eval.csv', 'ai_eval_pushup.csv'];
  static String _evalFile(String exerciseName) =>
      exerciseName == 'Push-up' ? _evalFiles[1] : _evalFiles[0];

  Future<File> _file(String name) async =>
      File('${(await getApplicationSupportDirectory()).path}/$name');

  @override
  Future<bool> hasConsent() async =>
      await _storage.read(key: _consentKey) != null;

  @override
  Future<void> saveConsent() => _storage.write(
    key: _consentKey,
    value: DateTime.now().toUtc().toIso8601String(),
  );

  @override
  Future<void> saveRun(SquatAnalysis analysis) async {
    final file = await _file('ai_last_squat.json');
    await file.writeAsString(
      jsonEncode({
        'version': analysis.version,
        'frames': [for (final f in analysis.frames) f.toJson()],
      }),
    );
  }

  @override
  Future<void> appendEval(
    String exerciseName,
    String header,
    String row,
  ) async {
    final file = await _file(_evalFile(exerciseName));
    final head = await file.exists() ? '' : '$header\n';
    await file.writeAsString('$head$row\n', mode: FileMode.append);
  }

  @override
  Future<void> clear() async {
    await _storage.delete(key: _consentKey);
    for (final name in ['ai_last_squat.json', ..._evalFiles]) {
      final file = await _file(name);
      if (await file.exists()) await file.delete();
    }
  }
}
