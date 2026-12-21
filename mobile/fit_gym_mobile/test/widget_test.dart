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
  testWidgets(
    'back header hides the arrow when there is nothing to go back to',
    (tester) async {
      final nav = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: nav,
          home: const Scaffold(body: FitBackHeader('Dinh dưỡng')),
        ),
      );
      expect(find.byType(BackButton), findsNothing);

      nav.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: FitBackHeader('Chi tiết')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(BackButton), findsOneWidget);
    },
  );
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
    expect(find.widgetWithText(FitButton, 'Đăng nhập'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows the member login screen with hero image and phone field', (
    tester,
  ) async {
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
    // Chỉ một dòng hướng dẫn, không còn ghi chú nhỏ (người dùng chốt 20/12/2026).
    expect(find.text('Ứng dụng hội viên'), findsNothing);
    expect(
      find.text('Dùng số điện thoại đã đăng ký tại phòng tập'),
      findsNothing,
    );
    expect(
      find.text('Liên hệ nhân viên tại quầy để cấp tài khoản'),
      findsOneWidget,
    );
    expect(find.text('Số điện thoại'), findsOneWidget);
    expect(find.text('Mật khẩu'), findsOneWidget);
    expect(find.text('Quên mật khẩu?'), findsOneWidget);
    expect(find.widgetWithText(FitButton, 'Đăng nhập'), findsOneWidget);
    expect(find.byKey(const ValueKey('login-hero-image')), findsOneWidget);
    final forgotSize = tester.getSize(
      find.byKey(const ValueKey('login-forgot-button')),
    );
    expect(forgotSize.height, greaterThanOrEqualTo(44));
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
    expect(find.widgetWithText(FitButton, 'Đăng nhập'), findsOneWidget);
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
    expect(find.text('Nhập số điện thoại'), findsOneWidget);
    expect(find.text('Nhập mật khẩu'), findsOneWidget);
  });

  testWidgets('forgot password navigates to /forgot-password when registered', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildFitTheme(),
        routes: {
          '/forgot-password': (_) =>
              const Scaffold(body: Text('Màn quên mật khẩu W3')),
        },
        home: LoginPage(
          apiClient: ApiClient(
            client: MockClient((_) async => http.Response('{}', 200)),
          ),
          onLoggedIn: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('login-forgot-button')));
    await tester.pumpAndSettle();

    expect(find.text('Màn quên mật khẩu W3'), findsOneWidget);
  });

  testWidgets(
    'forgot password shows SnackBar fallback when route is not registered',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildFitTheme(),
          home: LoginPage(
            apiClient: ApiClient(
              client: MockClient((_) async => http.Response('{}', 200)),
            ),
            onLoggedIn: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('login-forgot-button')));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Liên hệ quầy để đặt lại mật khẩu'), findsOneWidget);
    },
  );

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
      '0901234567',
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
