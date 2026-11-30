import 'dart:convert';

import 'package:fit_gym_mobile/core/network/api_client.dart';
import 'package:fit_gym_mobile/core/ui/fit_theme.dart';
import 'package:fit_gym_mobile/features/home/member_home_page.dart';
import 'package:fit_gym_mobile/features/member/change_password_page.dart';
import 'package:fit_gym_mobile/features/member/history_page.dart';
import 'package:fit_gym_mobile/features/member/notifications_page.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

String _day(DateTime x) =>
    '${x.year.toString().padLeft(4, '0')}-${x.month.toString().padLeft(2, '0')}-${x.day.toString().padLeft(2, '0')}';

Future<ApiClient> _api(Map<String, Object> routes) async {
  final api = ApiClient(
    client: MockClient((request) async {
      if (request.url.path == '/api/auth/login') {
        return http.Response('{"accessToken":"t"}', 200);
      }
      final body = routes[request.url.path];
      if (body is http.Response) return body;
      return body == null
          ? http.Response('not found', 404)
          : http.Response.bytes(utf8.encode(jsonEncode(body)), 200);
    }),
  );
  await api.login('m', 'p');
  return api;
}

void main() {
  testWidgets('notifications split into recent and earlier', (tester) async {
    final today = DateTime.now();
    final api = await _api({
      '/api/member/notifications': [
        {
          'id': 'payment-1',
          'title': 'Thanh toán',
          'message': 'Thanh toán đã được xác nhận.',
          'type': 'payment',
          'date': _day(today),
        },
        {
          'id': 'registration-1',
          'title': 'Gói tập',
          'message': 'Gói tập đã hết hạn.',
          'type': 'subscription',
          'date': _day(today.subtract(const Duration(days: 20))),
        },
      ],
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: buildFitTheme(),
        home: NotificationsPage(apiClient: api),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Mới'), findsOneWidget);
    expect(find.text('Trước đó'), findsOneWidget);
    final recent = tester
        .getTopLeft(find.text('Thanh toán đã được xác nhận.'))
        .dy;
    final earlier = tester.getTopLeft(find.text('Gói tập đã hết hạn.')).dy;
    final divider = tester.getTopLeft(find.text('Trước đó')).dy;
    expect(recent < divider && divider < earlier, isTrue);
  });

  testWidgets('password rules tick as the member types', (tester) async {
    final api = await _api({});
    await tester.pumpWidget(
      MaterialApp(
        theme: buildFitTheme(),
        home: ChangePasswordPage(apiClient: api, onPasswordChanged: () {}),
      ),
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'abc');
    await tester.pump();
    expect(find.byIcon(LucideIcons300.circleCheck), findsNWidgets(1));
    await tester.enterText(find.byType(TextFormField).at(1), 'New@12345');
    await tester.pump();
    expect(find.byIcon(LucideIcons300.circleCheck), findsNWidgets(5));
  });

  testWidgets('history summarises visits and paid total', (tester) async {
    final api = await _api({
      '/api/member/payments': [
        {
          'paymentId': 1,
          'registrationId': 5,
          'amount': 850000,
          'paymentDate': '2026-11-19T10:00:00',
          'method': 'TienMat',
          'status': 'ThanhCong',
          'requestCode': 'A',
        },
        {
          'paymentId': 2,
          'registrationId': 6,
          'amount': 300000,
          'paymentDate': '2026-11-28T10:00:00',
          'method': 'QR',
          'status': 'ChoThanhToan',
          'requestCode': 'B',
        },
      ],
      '/api/member/check-ins': [
        {
          'registrationId': 5,
          'checkedInAt': '2026-11-28T07:00:00',
          'method': 'ThuCong',
          'status': 'ThanhCong',
        },
        {
          'registrationId': 5,
          'checkedInAt': '2026-11-29T07:00:00',
          'method': 'ThuCong',
          'status': 'ThanhCong',
        },
      ],
      '/api/member/subscriptions': [],
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: buildFitTheme(),
        home: HistoryPage(apiClient: api),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Lượt vào 30 ngày'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('850.000 ₫'), findsWidgets);
    expect(find.text('Xem mã QR'), findsOneWidget);
  });

  testWidgets('logout asks for confirmation', (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    var loggedOut = 0;
    final api = await _api({
      '/api/member/me': {
        'memberId': 12,
        'fullName': 'Hội viên A',
        'phoneNumber': '0900000000',
        'joinedDate': '2026-11-01T00:00:00',
        'status': 'HoatDong',
        'hasActiveBiometricConsent': false,
        'hasActiveFaceData': false,
      },
      '/api/member/payments': [],
      '/api/member/check-ins': [],
      '/api/member/subscriptions': [],
      '/api/member/notifications': [],
      '/api/member/subscriptions/current': http.Response('', 204),
      '/api/member/training-profile': http.Response('', 204),
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: buildFitTheme(),
        home: MemberHomePage(
          apiClient: api,
          onLogout: () => loggedOut++,
          initialTab: 4,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('HV-000012 · 0900000000'), findsOneWidget);
    await tester.ensureVisible(find.text('Đăng xuất'));
    await tester.tap(find.text('Đăng xuất'));
    await tester.pumpAndSettle();
    expect(find.text('Đăng xuất khỏi tài khoản?'), findsOneWidget);
    expect(loggedOut, 0);
    await tester.tap(find.widgetWithText(TextButton, 'Đăng xuất'));
    await tester.pumpAndSettle();
    expect(loggedOut, 1);
  });
}
