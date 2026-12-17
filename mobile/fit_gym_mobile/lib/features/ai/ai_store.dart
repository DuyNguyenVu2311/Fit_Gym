import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';

import 'squat_analyzer.dart';

/// On-device AI data: camera consent and the last run's joint landmarks. Landmarks stay on the
/// phone by design (docs/AI_FORM_CHECK.md); the counts and fault totals go to SQL through the API.
abstract interface class AiLocalStore {
  Future<bool> hasConsent();
  Future<void> saveConsent();
  Future<void> saveRun(SquatAnalysis analysis);
  Future<void> clear();
}

class DeviceAiStore implements AiLocalStore {
  const DeviceAiStore();

  static const _storage = FlutterSecureStorage();
  static const _consentKey = 'fitgym.ai.cameraConsentAt';
  // Evaluation logs from before 17/12/2026; deleted on clear so no stray copy stays on the phone.
  static const _oldEvalFiles = ['ai_eval.csv', 'ai_eval_pushup.csv'];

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
  Future<void> clear() async {
    await _storage.delete(key: _consentKey);
    for (final name in ['ai_last_squat.json', ..._oldEvalFiles]) {
      final file = await _file(name);
      if (await file.exists()) await file.delete();
    }
  }
}
