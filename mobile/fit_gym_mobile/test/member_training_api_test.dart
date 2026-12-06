import 'dart:convert';

import 'package:fit_gym_mobile/core/network/api_client.dart';
import 'package:fit_gym_mobile/features/member/training_models.dart';
import 'package:fit_gym_mobile/core/network/token_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test(
    'an expired access token is refreshed once and the request retried',
    () async {
      final store = _MemoryTokenStore();
      var refreshes = 0, expired = 0;
      final client = ApiClient(
        tokenStore: store,
        client: MockClient((request) async {
          switch (request.url.path) {
            case '/api/auth/login':
              return http.Response(
                '{"accessToken":"old","refreshToken":"r1"}',
                200,
              );
            case '/api/auth/refresh':
              refreshes++;
              expect(jsonDecode(request.body), {'refreshToken': 'r1'});
              return http.Response(
                '{"accessToken":"new","refreshToken":"r2"}',
                200,
              );
          }
          return request.headers['Authorization'] == 'Bearer new'
              ? http.Response('[]', 200)
              : http.Response('', 401);
        }),
      )..onSessionExpired = () => expired++;
      await client.login('member', 'secret');
      // Two calls at once share one refresh.
      await Future.wait([client.loadExercises(), client.loadExercises()]);
      expect(refreshes, 1);
      expect(expired, 0);
      expect(jsonDecode(store.value!), {'access': 'new', 'refresh': 'r2'});
    },
  );

  test('a refused refresh signs the member out', () async {
    var expired = 0;
    final client = ApiClient(
      client: MockClient(
        (request) async => switch (request.url.path) {
          '/api/auth/login' => http.Response(
            '{"accessToken":"a","refreshToken":"r"}',
            200,
          ),
          _ => http.Response('', 401),
        },
      ),
    )..onSessionExpired = () => expired++;
    await client.login('member', 'secret');
    await expectLater(client.loadExercises(), throwsA(isA<ApiException>()));
    expect(expired, 1);
  });

  test('a locked account shows the lockout message', () async {
    final client = ApiClient(
      client: MockClient(
        (_) async => http.Response.bytes(
          utf8.encode('{"message":"Tài khoản tạm khóa. Thử lại sau 15 phút."}'),
          423,
        ),
      ),
    );
    await expectLater(
      client.login('member', 'wrong'),
      throwsA(
        isA<ApiException>()
            .having((e) => e.statusCode, 'status', 423)
            .having((e) => e.message, 'message', contains('tạm khóa')),
      ),
    );
  });

  test('a session saved before refresh tokens still restores', () async {
    final store = _MemoryTokenStore()..value = 'legacy-token';
    final client = ApiClient(
      tokenStore: store,
      client: MockClient((request) async {
        expect(request.headers['Authorization'], 'Bearer legacy-token');
        return http.Response('[]', 200);
      }),
    );
    expect(await client.restoreSession(), isTrue);
    expect(await client.loadExercises(), isEmpty);
  });

  test('stores, restores and clears a member token', () async {
    final store = _MemoryTokenStore();
    final transport = MockClient((request) async {
      if (request.url.path == '/api/auth/login') {
        return http.Response('{"accessToken":"member-token"}', 200);
      }
      expect(request.headers['Authorization'], 'Bearer member-token');
      return http.Response('[]', 200);
    });
    final first = ApiClient(client: transport, tokenStore: store);
    await first.login('member', 'secret');
    expect(jsonDecode(store.value!), {'access': 'member-token'});
    final restored = ApiClient(client: transport, tokenStore: store);
    expect(await restored.restoreSession(), isTrue);
    expect(await restored.loadExercises(), isEmpty);
    await restored.clearSession();
    expect(store.value, isNull);
    expect(
      await ApiClient(client: transport, tokenStore: store).restoreSession(),
      isFalse,
    );
  });

  test(
    'profile save uses the signed-in member and reads the saved fields',
    () async {
      final requests = <http.Request>[];
      final client = ApiClient(
        client: MockClient((request) async {
          requests.add(request);
          if (request.url.path == '/api/auth/login') {
            return http.Response('{"accessToken":"member-token"}', 200);
          }
          if (request.url.path == '/api/member/training-profile' &&
              request.method == 'GET') {
            return http.Response('', 204);
          }
          if (request.url.path == '/api/member/training-profile' &&
              request.method == 'PUT') {
            return http.Response.bytes(
              utf8.encode(
                '{"maHoSo":9,"mucTieu":"Tăng cơ","trinhDo":"Mới bắt đầu",'
                '"soNgayTuan":3,"soPhutBuoi":60,"dieuKienTap":"Đau gối"}',
              ),
              200,
            );
          }
          return http.Response('not found', 404);
        }),
      );
      await client.login('member', 'secret');
      expect(await client.loadTrainingProfile(), isNull);
      final saved = await client.saveTrainingProfile(
        const TrainingProfileInput(
          goal: 'Tăng cơ',
          level: 'Mới bắt đầu',
          daysPerWeek: 3,
          minutesPerSession: 60,
          conditions: 'Đau gối',
        ),
      );
      expect(saved.daysPerWeek, 3);
      expect(saved.conditions, 'Đau gối');
      final body = jsonDecode(requests.last.body) as Map<String, dynamic>;
      expect(requests.last.method, 'PUT');
      expect(body['mucTieu'], 'Tăng cơ');
      expect(body.containsKey('maHoiVien'), isFalse);
      expect(requests.last.headers['Authorization'], 'Bearer member-token');
    },
  );

  test('exercise search and detail map actual API fields', () async {
    final client = ApiClient(
      client: MockClient((request) async {
        if (request.url.path == '/api/auth/login') {
          return http.Response('{"accessToken":"member-token"}', 200);
        }
        if (request.url.path == '/api/member/exercises' &&
            request.url.queryParameters['search'] == 'squat') {
          return http.Response.bytes(
            utf8.encode(
              '[{"maBaiTap":7,"tenBaiTap":"Squat","nhomCoChinh":"Chân","hoTroAI":true}]',
            ),
            200,
          );
        }
        if (request.url.path == '/api/member/exercises/7') {
          return http.Response.bytes(
            utf8.encode(
              '{"maBaiTap":7,"tenBaiTap":"Squat","nhomCoChinh":"Chân",'
              '"moTa":"Hạ người","linkVideo":"https://example.test/squat","hoTroAI":true}',
            ),
            200,
          );
        }
        return http.Response('not found', 404);
      }),
    );
    await client.login('member', 'secret');
    final rows = await client.loadExercises(search: 'squat');
    expect(rows.single.name, 'Squat');
    expect(rows.single.supportsAi, isTrue);
    final detail = await client.loadExercise(7);
    expect(detail.description, 'Hạ người');
    expect(detail.videoUrl, 'https://example.test/squat');
  });

  test('password change sends all fields and clears the old token', () async {
    Map<String, dynamic>? sent;
    final client = ApiClient(
      client: MockClient((request) async {
        if (request.url.path == '/api/auth/login') {
          return http.Response('{"accessToken":"member-token"}', 200);
        }
        if (request.url.path == '/api/auth/change-password') {
          sent = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response('', 204);
        }
        return http.Response('not found', 404);
      }),
    );
    await client.login('member', 'old');
    await client.changePassword('old', 'New@12345', 'New@12345');
    expect(sent, {
      'currentPassword': 'old',
      'newPassword': 'New@12345',
      'confirmPassword': 'New@12345',
    });
    expect(() => client.loadTrainingProfile(), throwsA(isA<ApiException>()));
  });

  test('401 clears the token and reports session expiry once', () async {
    var expired = 0;
    final client = ApiClient(
      client: MockClient((request) async {
        if (request.url.path == '/api/auth/login') {
          return http.Response('{"accessToken":"member-token"}', 200);
        }
        return http.Response('', 401);
      }),
    );
    client.onSessionExpired = () => expired++;
    await client.login('member', 'secret');
    await expectLater(client.loadExercises(), throwsA(isA<ApiException>()));
    await expectLater(client.loadExercises(), throwsA(isA<ApiException>()));
    expect(expired, 1);
  });
}

class _MemoryTokenStore implements TokenStore {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String token) async {
    value = token;
  }

  @override
  Future<void> clear() async {
    value = null;
  }
}
