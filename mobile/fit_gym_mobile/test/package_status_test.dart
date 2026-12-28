import 'dart:convert';

import 'package:fit_gym_mobile/core/network/api_client.dart';
import 'package:fit_gym_mobile/core/ui/fit_theme.dart';
import 'package:fit_gym_mobile/features/home/home_tab.dart';
import 'package:fit_gym_mobile/features/home/member_home_page.dart';
import 'package:fit_gym_mobile/features/member/renewal_page.dart';
import 'package:fit_gym_mobile/features/member/subscriptions_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

final _today = DateUtils.dateOnly(DateTime.now());
DateTime _in(int days) => DateUtils.addDaysToDate(_today, days);
String _short(DateTime x) =>
    '${x.day.toString().padLeft(2, '0')}/${x.month.toString().padLeft(2, '0')}';

Map<String, Object?> _reg(
  int id,
  String validity,
  int from,
  int to, {
  String payment = 'ThanhCong',
  String name = 'Gói 1 tháng',
}) => {
  'registrationId': id,
  'packageName': name,
  'startDate': _in(from).toIso8601String(),
  'endDate': _in(to).toIso8601String(),
  'registrationStatus': 'HieuLuc',
  'paymentStatus': payment,
  'validity': validity,
};

Map<String, Object?> _payment(String status) => {
  'paymentId': 9,
  'registrationId': 2,
  'amount': 300000,
  'paymentDate': '2026-12-27T08:00:00',
  'method': 'QR',
  'status': status,
  'requestCode': 'ABC',
};

/// Mutable routes: a test changes the "server" while the screen is open.
class _Server {
  final routes = <String, Object>{
    '/api/member/me': {
      'memberId': 7,
      'fullName': 'Trần Văn Bảo',
      'phoneNumber': '0900000007',
      'joinedDate': '2026-11-19T00:00:00',
      'status': 'HoatDong',
      'hasActiveBiometricConsent': false,
      'hasActiveFaceData': false,
    },
    '/api/member/subscriptions/current': http.Response('', 204),
    '/api/member/subscriptions': <Object>[],
    '/api/member/payments': <Object>[],
    '/api/member/check-ins': <Object>[],
    '/api/member/notifications': <Object>[],
    '/api/member/training-plans/current': http.Response('', 204),
    '/api/member/training-sessions': <Object>[],
    '/api/member/training-profile': http.Response('', 204),
    '/api/member/gym': http.Response('', 204),
  };

  void current({required int end, int? effectiveEnd, int? frozenTo}) =>
      routes['/api/member/subscriptions/current'] = {
        'registrationId': 1,
        'packageName': 'Gói 1 tháng',
        'startDate': _in(-20).toIso8601String(),
        'endDate': _in(end).toIso8601String(),
        'effectiveEndDate': _in(effectiveEnd ?? end).toIso8601String(),
        if (frozenTo != null) 'frozenUntil': _in(frozenTo).toIso8601String(),
        'totalAmount': 300000,
        'registrationStatus': 'HieuLuc',
        'paymentStatus': 'ThanhCong',
      };

  Future<ApiClient> api() async {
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
}

Future<void> _pump(WidgetTester tester, Widget page) async {
  tester.view.physicalSize = const Size(393, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  await tester.pumpWidget(MaterialApp(theme: buildFitTheme(), home: page));
  await tester.pumpAndSettle();
}

Future<void> _pumpHome(WidgetTester tester, _Server server) async => _pump(
  tester,
  Scaffold(
    body: HomeTab(apiClient: await server.api(), onOpenSchedule: () {}),
  ),
);

void main() {
  testWidgets('home counts the days added by a freeze', (tester) async {
    final server = _Server()..current(end: 3, effectiveEnd: 10);
    await _pumpHome(tester, server);
    expect(find.text('11'), findsOneWidget);
    expect(find.text(_short(_in(10))), findsOneWidget);
    expect(find.text('Sắp hết hạn'), findsNothing);
  });

  testWidgets('home says the package is frozen', (tester) async {
    final server = _Server()..current(end: 20, frozenTo: 4);
    await _pumpHome(tester, server);
    expect(find.text('Bảo lưu đến ${_short(_in(4))}'), findsOneWidget);
    expect(find.text('Đang hiệu lực'), findsNothing);
  });

  testWidgets('a paid renewal shows on home and removes the expiry warning', (
    tester,
  ) async {
    final server = _Server()..current(end: 2);
    server.routes['/api/member/subscriptions'] = [
      _reg(2, 'NotStarted', 3, 33),
      _reg(1, 'Usable', -20, 2),
    ];
    await _pumpHome(tester, server);
    expect(
      find.text('Gói tiếp theo: Gói 1 tháng, từ ${_short(_in(3))}'),
      findsOneWidget,
    );
    expect(find.text('Sắp hết hạn'), findsNothing);
    expect(find.text('Đang hiệu lực'), findsOneWidget);
  });

  testWidgets('an unpaid renewal keeps the warning and says it is waiting', (
    tester,
  ) async {
    final server = _Server()..current(end: 2);
    server.routes['/api/member/subscriptions'] = [
      _reg(2, 'PaymentUnconfirmed', 3, 33, payment: 'ChoThanhToan'),
      _reg(1, 'Usable', -20, 2),
    ];
    await _pumpHome(tester, server);
    expect(
      find.text('Gói 1 tháng gia hạn đang chờ xác nhận thanh toán'),
      findsOneWidget,
    );
    expect(find.text('Sắp hết hạn'), findsOneWidget);
  });

  testWidgets('visits cover 30 days even across a renewal', (tester) async {
    final server = _Server()..current(end: 20);
    server.routes['/api/member/check-ins'] = [
      for (final id in [1, 77])
        {
          'registrationId': id,
          'checkedInAt': _today.toIso8601String(),
          'method': 'QR',
          'status': 'ThanhCong',
        },
    ];
    await _pumpHome(tester, server);
    expect(find.text('Lượt vào 30 ngày'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('pull to refresh also brings new package prices', (tester) async {
    final server = _Server()..current(end: 20);
    Object price(int x) => [
      {'packageId': 1, 'name': 'Gói 1 tháng', 'durationMonths': 1, 'price': x},
    ];
    server.routes['/api/member/packages'] = price(300000);
    await _pumpHome(tester, server);
    expect(find.text('300.000 ₫'), findsOneWidget);
    server.routes['/api/member/packages'] = price(350000);
    await tester.fling(find.text('Chào Bảo'), const Offset(0, 500), 1200);
    await tester.pumpAndSettle();
    expect(find.text('350.000 ₫'), findsOneWidget);
  });

  testWidgets('returning to the app refreshes home', (tester) async {
    final server = _Server()..current(end: 20);
    await _pumpHome(tester, server);
    server.current(end: 25);
    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pumpAndSettle();
    expect(find.text('26'), findsOneWidget);
  });

  testWidgets('the QR page notices the desk confirmation by itself', (
    tester,
  ) async {
    final server = _Server();
    server.routes['/api/member/payments'] = [_payment('ChoThanhToan')];
    final page = PaymentQrPage(
      apiClient: await server.api(),
      paymentId: 9,
      requestCode: 'ABC',
      amount: 300000,
    );
    await _pump(tester, page);
    expect(find.text('Chờ xác nhận'), findsOneWidget);
    expect(find.text('Huỷ'), findsNothing); // it never cancelled the request
    expect(find.text('Đóng'), findsOneWidget);

    server.routes['/api/member/payments'] = [_payment('ThanhCong')];
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(find.text('Đã xác nhận'), findsOneWidget);
    expect(find.text('Tôi đã chuyển khoản'), findsNothing);
    expect(find.text('Mã QR giao dịch'), findsNothing);
  });

  testWidgets('the QR page says so when the desk cancels the request', (
    tester,
  ) async {
    final server = _Server();
    server.routes['/api/member/payments'] = [_payment('ThatBai')];
    final page = PaymentQrPage(
      apiClient: await server.api(),
      paymentId: 9,
      requestCode: 'ABC',
      amount: 300000,
    );
    await _pump(tester, page);
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(find.text('Đã hủy'), findsOneWidget);
    expect(find.text('Mã QR giao dịch'), findsNothing);
  });

  testWidgets('a cancelled request is not shown as waiting', (tester) async {
    final server = _Server();
    server.routes['/api/member/subscriptions'] = [
      _reg(2, 'Cancelled', 3, 33, payment: 'ThatBai'),
    ];
    server.routes['/api/member/payments'] = [_payment('ThatBai')];
    await _pump(tester, SubscriptionsPage(apiClient: await server.api()));
    expect(find.text('Đã hủy · Chuyển khoản QR'), findsOneWidget);
    expect(find.textContaining('Chờ xác nhận'), findsNothing);
  });

  testWidgets('a refused renewal reloads the price and keeps the reason', (
    tester,
  ) async {
    final server = _Server();
    Map<String, Object> quote(int total) => {
      'startDate': _in(1).toIso8601String(),
      'endDate': _in(31).toIso8601String(),
      'totalAmount': total,
    };
    server.routes['/api/member/subscriptions'] = [_reg(1, 'Usable', -20, 0)];
    server.routes['/api/member/packages'] = [
      {
        'packageId': 1,
        'name': 'Gói 1 tháng',
        'durationMonths': 1,
        'price': 300000,
      },
    ];
    server.routes['/api/member/renewals/quote'] = quote(300000);
    server.routes['/api/member/renewals'] = http.Response.bytes(
      utf8.encode('{"message":"Giá gói vừa thay đổi."}'),
      409,
    );
    await _pump(tester, RenewalPage(apiClient: await server.api()));
    server.routes['/api/member/renewals/quote'] = quote(320000);
    await tester.tap(find.text('Gia hạn bằng mã QR'));
    await tester.pumpAndSettle();
    expect(find.text('Giá gói vừa thay đổi.'), findsOneWidget);
    expect(find.text('320.000 ₫'), findsOneWidget);
  });

  testWidgets('leaving the QR page with the back arrow reloads the renewal', (
    tester,
  ) async {
    final server = _Server();
    server.routes['/api/member/subscriptions'] = [_reg(1, 'Usable', -20, 0)];
    server.routes['/api/member/packages'] = [
      {
        'packageId': 1,
        'name': 'Gói 1 tháng',
        'durationMonths': 1,
        'price': 300000,
      },
    ];
    server.routes['/api/member/renewals/quote'] = {
      'startDate': _in(1).toIso8601String(),
      'endDate': _in(31).toIso8601String(),
      'totalAmount': 300000,
    };
    server.routes['/api/member/renewals'] = {
      'registrationId': 2,
      'paymentId': 9,
      'paymentRequestCode': 'ABC',
    };
    server.routes['/api/member/payments'] = [_payment('ChoThanhToan')];
    await _pump(tester, RenewalPage(apiClient: await server.api()));
    await tester.tap(find.text('Gia hạn bằng mã QR'));
    await tester.pumpAndSettle();
    expect(find.text('Mã QR giao dịch'), findsOneWidget);
    server.routes['/api/member/subscriptions'] = [
      _reg(1, 'Usable', -20, 0),
      _reg(2, 'PendingPayment', 1, 31, payment: 'ChoThanhToan'),
    ];
    server.routes['/api/member/renewals/quote'] = http.Response.bytes(
      utf8.encode(
        '{"message":"Hội viên đang có một giao dịch chờ thanh toán."}',
      ),
      400,
    );
    await tester.tap(find.byType(BackButton).last);
    await tester.pumpAndSettle();
    expect(find.text('Xem mã QR thanh toán'), findsNothing);
    expect(
      find.textContaining('yêu cầu gia hạn đang chờ xác nhận'),
      findsOneWidget,
    );
    expect(
      find.text('Hội viên đang có một giao dịch chờ thanh toán.'),
      findsNothing,
    );
  });

  testWidgets('the account page follows data that changed at the desk', (
    tester,
  ) async {
    final server = _Server()..current(end: 20);
    await _pump(
      tester,
      MemberHomePage(apiClient: await server.api(), onLogout: () {}),
    );
    server.current(end: 25);
    await tester.tap(find.byKey(const ValueKey('member-avatar-button')));
    await tester.pumpAndSettle();
    expect(find.text('Gói 1 tháng · còn 26 ngày'), findsOneWidget);
    server.current(end: 28);
    await tester.fling(find.text('Tôi'), const Offset(0, 500), 1200);
    await tester.pumpAndSettle();
    expect(find.text('Gói 1 tháng · còn 29 ngày'), findsOneWidget);
  });
}
