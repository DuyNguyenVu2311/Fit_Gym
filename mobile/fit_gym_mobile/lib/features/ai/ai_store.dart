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
  Future<void> appendEval(String row);
  Future<void> clear();
}

class DeviceAiStore implements AiLocalStore {
  const DeviceAiStore();

  static const _storage = FlutterSecureStorage();
  static const _consentKey = 'fitgym.ai.cameraConsentAt';
  static const evalHeader =
      'thoiDiem,soLanApp,soLanDemTay,SQ-DEPTH,SQ-TORSO,SQ-HEEL,SQ-TEMPO,SQ-FATIGUE,doTinCay,fps,may';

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
  Future<void> appendEval(String row) async {
    final file = await _file('ai_eval.csv');
    final header = await file.exists() ? '' : '$evalHeader\n';
    await file.writeAsString('$header$row\n', mode: FileMode.append);
  }

  @override
  Future<void> clear() async {
    await _storage.delete(key: _consentKey);
    for (final name in ['ai_last_squat.json', 'ai_eval.csv']) {
      final file = await _file(name);
      if (await file.exists()) await file.delete();
    }
  }
}
