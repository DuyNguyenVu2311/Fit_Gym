import 'dart:convert';

import 'package:fit_gym_mobile/core/network/api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test(
    'latest analysis uses analysis time across sessions, not session order',
    () async {
      http.Response json(Object body) => http.Response(jsonEncode(body), 200);
      final api = ApiClient(
        client: MockClient((request) async {
          switch (request.url.path) {
            case '/api/auth/login':
              return json({'accessToken': 'test'});
            case '/api/member/training-sessions':
              return json([
                {
                  'maBuoiTap': 1,
                  'maKeHoach': 1,
                  'ngayTap': '2026-11-26',
                  'thoiLuongPhut': 45,
                  'trangThai': 'HoanThanh',
                },
                {
                  'maBuoiTap': 2,
                  'maKeHoach': 1,
                  'ngayTap': '2026-11-25',
                  'thoiLuongPhut': 45,
                  'trangThai': 'HoanThanh',
                },
              ]);
            case '/api/member/training-sessions/1/analyses':
              return json([
                {'maPhanTich': 1, 'ngayPhanTich': '2026-11-26'},
              ]);
            case '/api/member/training-sessions/2/analyses':
              return json([
                {'maPhanTich': 2, 'ngayPhanTich': '2026-11-27'},
              ]);
          }
          return http.Response('', 404);
        }),
      );
      await api.login('test', 'test');
      expect((await api.loadLatestAnalysis())?['maPhanTich'], 2);
    },
  );
}
