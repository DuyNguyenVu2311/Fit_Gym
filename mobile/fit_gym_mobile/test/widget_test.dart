import 'package:fit_gym_mobile/app.dart';
import 'package:fit_gym_mobile/core/network/api_client.dart';
import 'package:fit_gym_mobile/core/ui/fit_theme.dart';
import 'package:fit_gym_mobile/core/ui/fit_widgets.dart';
import 'package:fit_gym_mobile/features/auth/login_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('branding outage keeps the member login usable', (tester) async {
    await tester.pumpWidget(
      FitGymApp(
        apiClient: ApiClient(
          client: MockClient(
            (_) async => throw http.ClientException('offline'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Fit_Gym'), findsOneWidget);
    expect(find.text('Đăng nhập'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows the member login screen', (tester) async {
    await tester.pumpWidget(
      FitGymApp(
        apiClient: ApiClient(
          client: MockClient(
            (_) async => http.Response('{"isConfigured":false}', 200),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Fit_Gym'), findsOneWidget);
    expect(
      find.text('Đăng nhập bằng tài khoản phòng tập cấp cho bạn'),
      findsOneWidget,
    );
    expect(find.text('Tên đăng nhập hoặc email'), findsOneWidget);
    expect(find.text('Mật khẩu'), findsOneWidget);
    expect(find.widgetWithText(FitButton, 'Đăng nhập'), findsOneWidget);
  });

  testWidgets('shows the configured customer name without a tenant selector', (
    tester,
  ) async {
    await tester.pumpWidget(
      FitGymApp(
        apiClient: ApiClient(
          client: MockClient(
            (_) async => http.Response(
              '{"isConfigured":true,"displayName":"Gym A","hasLogo":false}',
              200,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Gym A'), findsOneWidget);
    expect(find.text('Đăng nhập'), findsOneWidget);
  });

  testWidgets('empty login fields show inline errors before calling API', (
    tester,
  ) async {
    var apiCalls = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildFitTheme(),
        home: LoginPage(
          apiClient: ApiClient(
            client: MockClient((_) async {
              apiCalls++;
              return http.Response('{}', 200);
            }),
          ),
          onLoggedIn: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FitButton, 'Đăng nhập'));
    await tester.pumpAndSettle();

    expect(apiCalls, 0);
    expect(find.text('Nhập tên đăng nhập hoặc email'), findsOneWidget);
    expect(find.text('Nhập mật khẩu'), findsOneWidget);
  });

  testWidgets('login network failure shows error banner with message', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildFitTheme(),
        home: LoginPage(
          apiClient: ApiClient(
            client: MockClient(
              (_) async => throw http.ClientException('offline'),
            ),
          ),
          onLoggedIn: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('login-account-field')),
      'hoi.vien01',
    );
    await tester.enterText(
      find.byKey(const ValueKey('login-password-field')),
      'secret123',
    );
    await tester.tap(find.widgetWithText(FitButton, 'Đăng nhập'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('login-error-banner')), findsOneWidget);
    expect(
      find.text('Không kết nối được máy chủ, hãy thử lại'),
      findsOneWidget,
    );
  });
}
