import 'dart:io';

import 'package:fit_gym_mobile/app.dart';
import 'package:fit_gym_mobile/core/network/api_client.dart';
import 'package:fit_gym_mobile/features/ai/ai_store.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _SpyStore extends DeviceAiStore {
  _SpyStore();
  int cleared = 0;
  @override
  Future<void> clear() async => cleared++;
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('signing out clears the AI data of the member who leaves', (
    tester,
  ) async {
    final store = _SpyStore();
    final client = ApiClient(
      client: MockClient(
        (_) async => http.Response('{"isConfigured":false}', 200),
      ),
    );
    await tester.pumpWidget(FitGymApp(apiClient: client, aiStore: store));
    await tester.pumpAndSettle();
    expect(store.cleared, 0);

    client.onSessionExpired!();
    await tester.pumpAndSettle();
    expect(store.cleared, 1);
  });

  test(
    'clear removes the consent and landmark files of older versions',
    () async {
      const oldKey = 'fitgym.ai.cameraConsentAt';
      FlutterSecureStorage.setMockInitialValues({oldKey: '2026-12-01'});
      final dir = await Directory.systemTemp.createTemp('fitgym_ai_store');
      addTearDown(() => dir.delete(recursive: true));
      const channel = MethodChannel('plugins.flutter.io/path_provider');
      binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        (_) async => dir.path,
      );
      addTearDown(
        () => binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          null,
        ),
      );
      final old = File('${dir.path}/ai_last_squat.json')
        ..writeAsStringSync('{}');
      const store = DeviceAiStore();
      // The old consent did not cover keeping a clip, so it is asked again.
      expect(await store.hasConsent(), isFalse);
      await store.saveConsent();
      expect(await store.hasConsent(), isTrue);

      await store.clear();
      expect(await store.hasConsent(), isFalse);
      expect(await const FlutterSecureStorage().read(key: oldKey), isNull);
      expect(old.existsSync(), isFalse);
    },
  );
}
