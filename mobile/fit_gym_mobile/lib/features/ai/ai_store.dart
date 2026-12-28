import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';

/// Camera consent. The clip of a saved check stays on the device in ClipStore; the counts,
/// measures and answers go to SQL through the API.
abstract interface class AiLocalStore {
  Future<bool> hasConsent();
  Future<void> saveConsent();
  Future<void> clear();
}

class DeviceAiStore implements AiLocalStore {
  const DeviceAiStore();

  static const _storage = FlutterSecureStorage();
  // v2: the text now says a saved clip is kept for 14 days, so earlier consent does not cover it.
  static const _consentKey = 'fitgym.ai.cameraConsentAt.v2';
  static const _oldConsentKey = 'fitgym.ai.cameraConsentAt';
  // Written by versions before 24/12/2026; deleted on clear so no stray copy stays on the phone.
  static const _oldFiles = [
    'ai_last_squat.json',
    'ai_eval.csv',
    'ai_eval_pushup.csv',
  ];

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
  Future<void> clear() async {
    await _storage.delete(key: _consentKey);
    await _storage.delete(key: _oldConsentKey);
    for (final name in _oldFiles) {
      final file = await _file(name);
      if (await file.exists()) await file.delete();
    }
  }
}
