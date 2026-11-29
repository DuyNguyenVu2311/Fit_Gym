import 'dart:convert';

import 'package:fit_gym_mobile/core/network/api_client.dart';
import 'package:fit_gym_mobile/features/member/schedule_page.dart';
import 'package:fit_gym_mobile/features/member/progress_page.dart';
import 'package:fit_gym_mobile/features/member/notifications_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  http.Response jsonResponse(Object body) =>
      http.Response.bytes(utf8.encode(jsonEncode(body)), 200);
  testWidgets('approved plan shows today session and completion posts once', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final now = DateTime.now();
    String day(DateTime x) =>
        '${x.year.toString().padLeft(4, '0')}-${x.month.toString().padLeft(2, '0')}-${x.day.toString().padLeft(2, '0')}';
    var completed = false;
    var posts = 0;
    final api = ApiClient(
      client: MockClient((request) async {
        if (request.url.path == '/api/auth/login') {
          return http.Response('{"accessToken":"test"}', 200);
        }
        if (request.url.path == '/api/member/training-plans/current') {
          return jsonResponse({
            'maKeHoach': 1,
            'tenKeHoach': 'Kế hoạch tăng cơ',
            'ngayBatDau': day(now),
            'ngayKetThuc': day(now.add(const Duration(days: 27))),
            'baiTap': [
              {
                'maBaiTap': 8,
                'tenBaiTap': 'Squat',
                'nhomCoChinh': 'Chân',
                'thuTrongTuan': now.weekday,
                'thuTu': 1,
                'soHiep': 2,
                'soLan': 8,
                'nghiGiay': 90,
              },
            ],
          });
        }
        if (request.url.path == '/api/member/training-sessions') {
          return jsonResponse([
            {
              'maBuoiTap': 3,
              'maKeHoach': 1,
              'ngayTap': day(now),
              'thoiLuongPhut': 60,
              'trangThai': completed ? 'HoanThanh' : 'DaLenLich',
            },
          ]);
        }
        if (request.url.path == '/api/member/training-sessions/3/complete') {
          posts++;
          completed = true;
          return jsonResponse({
            'maBuoiTap': 3,
            'maKeHoach': 1,
            'ngayTap': day(now),
            'thoiLuongPhut': 60,
            'trangThai': 'HoanThanh',
          });
        }
        return http.Response('not found', 404);
      }),
    );
    await api.login('member', 'password');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SchedulePage(apiClient: api)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Squat'), findsOneWidget);
    await tester.tap(find.text('\u0110\u00e1nh d\u1ea5u ho\u00e0n th\u00e0nh'));
    await tester.pumpAndSettle();
    expect(posts, 1);
    expect(find.text('Đã hoàn thành'), findsOneWidget);
  });

  testWidgets('progress and notifications show server data', (tester) async {
    final api = ApiClient(
      client: MockClient((request) async {
        if (request.url.path == '/api/auth/login') {
          return http.Response('{"accessToken":"test"}', 200);
        }
        if (request.url.path == '/api/member/progress') {
          return http.Response(
            '{"period":"week","completed":2,"target":3,"weeks":[{"weekStart":"2026-11-23","completed":2}]}',
            200,
          );
        }
        if (request.url.path == '/api/member/training-sessions') {
          return http.Response('[]', 200);
        }
        if (request.url.path == '/api/member/notifications') {
          return jsonResponse([
            {
              'id': 'plan-1',
              'title': 'Kế hoạch tập',
              'message': 'Kế hoạch tập mới đã được duyệt.',
              'type': 'plan',
              'date': '2026-11-27',
            },
          ]);
        }
        return http.Response('not found', 404);
      }),
    );
    await api.login('member', 'password');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ProgressPage(apiClient: api)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('2/3'), findsOneWidget);
    await tester.pumpWidget(
      MaterialApp(home: NotificationsPage(apiClient: api)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Kế hoạch tập mới đã được duyệt.'), findsOneWidget);
  });
}
