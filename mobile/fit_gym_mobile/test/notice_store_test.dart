import 'dart:convert';

import 'package:fit_gym_mobile/core/network/api_client.dart';
import 'package:fit_gym_mobile/features/member/notice_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  // Read state lives in THONG_BAO_DA_DOC on the server, so it follows the member to any phone.
  test('read notices come from and go to the server', () async {
    final posted = <Object?>[];
    final api = ApiClient(
      client: MockClient((request) async {
        if (request.url.path == '/api/auth/login') {
          return http.Response('{"accessToken":"t"}', 200);
        }
        if (request.url.path == '/api/member/notifications/read') {
          if (request.method == 'GET') {
            return http.Response('["plan-1","payment-2"]', 200);
          }
          posted.add(jsonDecode(request.body));
          return http.Response('', 204);
        }
        return http.Response('not found', 404);
      }),
    );
    await api.login('m', 'p');
    final store = ApiNoticeStore(api);

    expect(await store.readIds(), {'plan-1', 'payment-2'});
    await store.markRead(['plan-3'], keep: {'plan-3'});
    expect(posted.single, {
      'ids': ['plan-3'],
    });
  });

  test('a server error shows every notice as new instead of failing', () async {
    final api = ApiClient(
      client: MockClient((_) async => http.Response('boom', 500)),
    );
    expect(await ApiNoticeStore(api).readIds(), isEmpty);
    await ApiNoticeStore(api).markRead(['plan-1'], keep: {'plan-1'});
  });
}
