import 'dart:convert';

import 'package:fit_gym_mobile/core/network/api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

ApiClient _client(http.Response Function(http.Request) handler) => ApiClient(
  client: MockClient((request) async {
    if (request.url.path == '/api/auth/login') {
      return http.Response('{"accessToken":"t"}', 200);
    }
    return handler(request);
  }),
);

void main() {
  test('parses the check-in code with a UTC expiry', () async {
    final api = _client(
      (r) => http.Response(
        '{"code":"ABC.123","expiresAtUtc":"2026-11-30T03:00:00Z","registrationId":1246}',
        200,
      ),
    );
    await api.login('m', 'p');
    final code = await api.loadCheckInCode();
    expect(code.code, 'ABC.123');
    expect(code.registrationId, 1246);
    expect(code.expiresAtUtc.isUtc, isTrue);
    expect(code.expiresAtUtc, DateTime.utc(2026, 11, 30, 3));
  });

  test('404 carries the server message', () async {
    final api = _client(
      (r) => http.Response.bytes(
        utf8.encode('{"message":"Bạn chưa có gói tập dùng được hôm nay."}'),
        404,
      ),
    );
    await api.login('m', 'p');
    expect(
      api.loadCheckInCode(),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'message',
          'Bạn chưa có gói tập dùng được hôm nay.',
        ),
      ),
    );
  });
}
