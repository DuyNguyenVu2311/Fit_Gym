import 'dart:convert';

import 'package:fit_gym_mobile/core/network/api_client.dart';
import 'package:fit_gym_mobile/core/ui/fit_theme.dart';
import 'package:fit_gym_mobile/features/auth/first_password_page.dart';
import 'package:fit_gym_mobile/features/auth/forgot_password_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response _json(Object body, [int status = 200]) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  test('403 PASSWORD_CHANGE_REQUIRED triggers callback and exposes code', () async {
    var triggered = 0;
    final api = ApiClient(
      client: MockClient((request) async {
        if (request.url.path == '/api/auth/login') {
          return _json({'accessToken': 'tok'});
        }
        return _json({
          'code': 'PASSWORD_CHANGE_REQUIRED',
          'message': 'Bạn cần đổi mật khẩu lần đầu trước khi tiếp tục sử dụng ứng dụng.',
        }, 403);
      }),
    )..onPasswordChangeRequired = () => triggered++;

    await api.login('0909000369', 'secret');
    await expectLater(
      api.loadCheckInCode(),
      throwsA(
        isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 403)
            .having((e) => e.code, 'code', 'PASSWORD_CHANGE_REQUIRED'),
      ),
    );
    expect(triggered, 1);
  });

  testWidgets('ForgotPasswordPage validates phone and shows neutral message', (
    tester,
  ) async {
    var called = 0;
    final api = ApiClient(
      client: MockClient((request) async {
        called++;
        expect(request.url.path, '/api/auth/forgot-password');
        return _json({
          'message':
              'Nếu số điện thoại đã đăng ký tài khoản hội viên, yêu cầu đặt lại mật khẩu đã được gửi tới nhân viên phòng tập.',
        });
      }),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: buildFitTheme(),
        home: ForgotPasswordPage(apiClient: api),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const ValueKey('forgot-phone-field')), '123');
    await tester.tap(find.byKey(const ValueKey('forgot-submit-button')));
    await tester.pumpAndSettle();
    expect(called, 0);
    expect(
      find.text('Số điện thoại gồm 10 chữ số, bắt đầu bằng 0'),
      findsOneWidget,
    );

    await tester.enterText(
      find.byKey(const ValueKey('forgot-phone-field')),
      '0909000369',
    );
    await tester.tap(find.byKey(const ValueKey('forgot-submit-button')));
    await tester.pumpAndSettle();

    expect(called, 1);
    expect(
      find.textContaining('Nếu số điện thoại đã đăng ký tài khoản hội viên'),
      findsOneWidget,
    );
  });

  testWidgets('FirstPasswordPage rejects weak/default password and never shows default', (
    tester,
  ) async {
    var changed = 0;
    var apiCalls = 0;
    final api = ApiClient(
      client: MockClient((request) async {
        if (request.url.path == '/api/auth/login') {
          return _json({'accessToken': 'tok'});
        }
        if (request.url.path == '/api/auth/change-password') {
          apiCalls++;
          return http.Response('', 204);
        }
        return http.Response('', 204);
      }),
    );
    await api.login('0909000369', '1');

    await tester.pumpWidget(
      MaterialApp(
        theme: buildFitTheme(),
        home: FirstPasswordPage(
          apiClient: api,
          onCompleted: () => changed++,
          onLogout: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('"1"'), findsNothing);

    await tester.enterText(find.byKey(const ValueKey('first-pw-current')), 'old');
    await tester.enterText(find.byKey(const ValueKey('first-pw-next')), '1');
    await tester.enterText(find.byKey(const ValueKey('first-pw-confirm')), '1');
    await tester.ensureVisible(find.byKey(const ValueKey('first-pw-submit')));
    await tester.tap(find.byKey(const ValueKey('first-pw-submit')));
    await tester.pumpAndSettle();
    expect(apiCalls, 0);

    await tester.enterText(
      find.byKey(const ValueKey('first-pw-next')),
      'MatKhauKhongSo@',
    );
    await tester.enterText(
      find.byKey(const ValueKey('first-pw-confirm')),
      'MatKhauKhongSo@',
    );
    await tester.ensureVisible(find.byKey(const ValueKey('first-pw-submit')));
    await tester.tap(find.byKey(const ValueKey('first-pw-submit')));
    await tester.pumpAndSettle();
    expect(apiCalls, 0);

    await tester.enterText(
      find.byKey(const ValueKey('first-pw-next')),
      'MatKhauMoi@2026',
    );
    await tester.enterText(
      find.byKey(const ValueKey('first-pw-confirm')),
      'MatKhauMoi@2026',
    );
    await tester.ensureVisible(find.byKey(const ValueKey('first-pw-submit')));
    await tester.tap(find.byKey(const ValueKey('first-pw-submit')));
    await tester.pumpAndSettle();

    expect(apiCalls, 1);
    expect(changed, 1);
  });
}
