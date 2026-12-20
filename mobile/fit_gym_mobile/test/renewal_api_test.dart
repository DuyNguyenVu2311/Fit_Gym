import 'dart:async';
import 'dart:convert';

import 'package:fit_gym_mobile/core/network/api_client.dart';
import 'package:fit_gym_mobile/core/ui/fit_widgets.dart';
import 'package:fit_gym_mobile/features/member/renewal_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('renewal keeps the server quote and one request key', () async {
    final requests = <http.Request>[];
    final client = ApiClient(
      client: MockClient((request) async {
        requests.add(request);
        if (request.url.path == '/api/auth/login') {
          return http.Response('{"accessToken":"member-token"}', 200);
        }
        expect(request.headers['Authorization'], 'Bearer member-token');
        if (request.url.path == '/api/member/subscriptions') {
          return http.Response.bytes(
            utf8.encode(
              jsonEncode([
                {
                  'registrationId': 4,
                  'sourceRegistrationId': null,
                  'packageId': 2,
                  'packageName': 'Gói 1 tháng',
                  'startDate': '2026-11-01T00:00:00',
                  'endDate': '2026-11-30T00:00:00',
                  'totalAmount': 300000,
                  'registrationStatus': 'HieuLuc',
                  'paymentStatus': 'ThanhCong',
                  'validity': 'Usable',
                },
              ]),
            ),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.url.path == '/api/member/packages') {
          return http.Response.bytes(
            utf8.encode(
              '[{"packageId":2,"name":"Gói 1 tháng","durationMonths":1,"price":300000}]',
            ),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.url.path == '/api/member/renewals/quote') {
          expect(request.url.queryParameters['registrationId'], '4');
          expect(request.url.queryParameters['packageId'], '2');
          return http.Response(
            '{"startDate":"2026-12-01T00:00:00","endDate":"2026-12-31T00:00:00","totalAmount":300000}',
            200,
          );
        }
        if (request.url.path == '/api/member/renewals') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['sourceRegistrationId'], 4);
          expect(body['packageId'], 2);
          expect(body['expectedTotalAmount'], 300000);
          expect((body['requestKey'] as String).isNotEmpty, isTrue);
          return http.Response(
            '{"registrationId":5,"paymentId":8,"paymentRequestCode":"TT-8"}',
            200,
          );
        }
        if (request.url.path == '/api/member/payments/8/qr') {
          return http.Response.bytes(
            [137, 80, 78, 71],
            200,
            headers: {'content-type': 'image/png'},
          );
        }
        return http.Response('not found', 404);
      }),
    );

    await client.login('member', 'password');
    expect((await client.loadSubscriptions()).single.isUsable, isTrue);
    expect((await client.loadPackages()).single.price, 300000);
    final quote = await client.quoteRenewal(4, 2);
    final result = await client.createRenewal(
      4,
      2,
      quote,
      '0123456789abcdef0123456789abcdef',
    );
    expect(result.paymentId, 8);
    expect(await client.loadPaymentQr(8), [137, 80, 78, 71]);
    expect(
      requests.where((r) => r.url.path == '/api/member/renewals').length,
      1,
    );
  });

  testWidgets('member sees the server quote before creating a pending renewal', (
    tester,
  ) async {
    final qrResponse = Completer<http.Response>();
    final client = ApiClient(
      client: MockClient((request) async {
        switch (request.url.path) {
          case '/api/auth/login':
            return http.Response('{"accessToken":"member-token"}', 200);
          case '/api/member/subscriptions':
            return http.Response.bytes(
              utf8.encode(
                '[{"registrationId":4,"packageName":"Gói 1 tháng","startDate":"2026-11-01T00:00:00","endDate":"2026-11-30T00:00:00","registrationStatus":"HieuLuc","paymentStatus":"ThanhCong","validity":"Usable"}]',
              ),
              200,
            );
          case '/api/member/packages':
            return http.Response.bytes(
              utf8.encode(
                '[{"packageId":2,"name":"Gói 1 tháng","durationMonths":1,"price":300000}]',
              ),
              200,
            );
          case '/api/member/renewals/quote':
            return http.Response(
              '{"startDate":"2026-12-01T00:00:00","endDate":"2026-12-31T00:00:00","totalAmount":300000}',
              200,
            );
          case '/api/member/renewals':
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            expect((body['requestKey'] as String).length, 32);
            return http.Response(
              '{"registrationId":5,"paymentId":8,"paymentRequestCode":"TT-8"}',
              200,
            );
          case '/api/member/payments/8/qr':
            return qrResponse.future;
        }
        return http.Response('not found', 404);
      }),
    );
    await client.login('member', 'password');
    await tester.pumpWidget(MaterialApp(home: RenewalPage(apiClient: client)));
    await tester.pumpAndSettle();
    expect(find.text('300.000 ₫'), findsWidgets);
    expect(find.text('Khuyến mãi'), findsNothing);
    expect(find.text('Gia hạn bằng mã QR'), findsOneWidget);
    await tester.ensureVisible(find.text('Gia hạn bằng mã QR'));
    await tester.tap(find.text('Gia hạn bằng mã QR'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Thanh toán bằng QR'), findsWidgets);
    expect(find.text('Mã yêu cầu: TT-8'), findsOneWidget);
    qrResponse.complete(
      http.Response.bytes(
        base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAusB9YsIuGQAAAAASUVORK5CYII=',
        ),
        200,
        headers: {'content-type': 'image/png'},
      ),
    );
    await tester.pumpAndSettle();
  });

  testWidgets('a quote below the package price shows the promotion discount', (
    tester,
  ) async {
    final client = ApiClient(
      client: MockClient((request) async {
        switch (request.url.path) {
          case '/api/auth/login':
            return http.Response('{"accessToken":"member-token"}', 200);
          case '/api/member/subscriptions':
            return http.Response.bytes(
              utf8.encode(
                '[{"registrationId":4,"packageName":"Gói 3 tháng","startDate":"2026-11-01T00:00:00","endDate":"2027-01-29T00:00:00","registrationStatus":"HieuLuc","paymentStatus":"ThanhCong","validity":"Usable"}]',
              ),
              200,
            );
          case '/api/member/packages':
            return http.Response.bytes(
              utf8.encode(
                '[{"packageId":2,"name":"Gói 3 tháng","durationMonths":3,"price":850000}]',
              ),
              200,
            );
          case '/api/member/renewals/quote':
            return http.Response(
              '{"startDate":"2027-01-30T00:00:00","endDate":"2027-04-29T00:00:00","totalAmount":765000}',
              200,
            );
        }
        return http.Response('not found', 404);
      }),
    );
    await client.login('member', 'password');
    await tester.pumpWidget(MaterialApp(home: RenewalPage(apiClient: client)));
    await tester.pumpAndSettle();
    expect(find.text('Khuyến mãi'), findsOneWidget);
    expect(find.text('−85.000 ₫'), findsOneWidget);
    expect(find.text('765.000 ₫'), findsOneWidget);
  });

  testWidgets('pending payment blocks a second renewal request', (
    tester,
  ) async {
    var created = 0;
    final client = ApiClient(
      client: MockClient((request) async {
        switch (request.url.path) {
          case '/api/auth/login':
            return http.Response('{"accessToken":"member-token"}', 200);
          case '/api/member/subscriptions':
            return http.Response.bytes(
              utf8.encode(
                '[{"registrationId":4,"packageName":"Gói 1 tháng",'
                '"startDate":"2026-11-01T00:00:00","endDate":"2026-11-30T00:00:00",'
                '"registrationStatus":"HieuLuc","paymentStatus":"ThanhCong","validity":"Usable"},'
                '{"registrationId":5,"packageName":"Gói 1 tháng",'
                '"startDate":"2026-12-01T00:00:00","endDate":"2026-12-31T00:00:00",'
                '"registrationStatus":"ChoThanhToan","paymentStatus":"ChoThanhToan","validity":"Pending"}]',
              ),
              200,
            );
          case '/api/member/packages':
            return http.Response.bytes(
              utf8.encode(
                '[{"packageId":2,"name":"Gói 1 tháng","durationMonths":1,"price":300000}]',
              ),
              200,
            );
          case '/api/member/renewals/quote':
            return http.Response(
              '{"startDate":"2026-12-01T00:00:00","endDate":"2026-12-31T00:00:00","totalAmount":300000}',
              200,
            );
          case '/api/member/renewals':
            created++;
            return http.Response('{}', 200);
        }
        return http.Response('not found', 404);
      }),
    );
    await client.login('member', 'password');
    await tester.pumpWidget(MaterialApp(home: RenewalPage(apiClient: client)));
    await tester.pumpAndSettle();
    expect(find.textContaining('đang chờ xác nhận'), findsWidgets);
    final button = tester.widget<FitButton>(
      find.widgetWithText(FitButton, 'Gia hạn bằng mã QR'),
    );
    expect(button.onPressed, isNull);
    expect(created, 0);
  });
}
