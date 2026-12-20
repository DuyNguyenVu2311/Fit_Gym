import 'dart:convert';

import 'package:fit_gym_mobile/app.dart';
import 'package:fit_gym_mobile/core/network/api_client.dart';
import 'package:fit_gym_mobile/core/ui/fit_widgets.dart';
import 'package:fit_gym_mobile/features/nutrition/nutrition_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('member can open exercises, goals and password from five tabs', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    Map<String, dynamic>? savedGoal;
    Map<String, dynamic>? changedPassword;
    final client = ApiClient(
      client: MockClient((request) async {
        switch (request.url.path) {
          case '/api/organization':
            return http.Response('{"isConfigured":false}', 200);
          case '/api/auth/login':
            return http.Response('{"accessToken":"member-token"}', 200);
          case '/api/auth/change-password':
            changedPassword = jsonDecode(request.body) as Map<String, dynamic>;
            return http.Response('', 204);
          case '/api/member/me':
            return http.Response.bytes(
              utf8.encode(
                '{"memberId":12,"fullName":"Hội viên A","phoneNumber":"0900000000",'
                '"joinedDate":"2026-11-01T00:00:00","status":"HoatDong",'
                '"hasActiveBiometricConsent":false,"hasActiveFaceData":false}',
              ),
              200,
            );
          case '/api/member/subscriptions/current':
          case '/api/member/training-plans/current':
            return http.Response('', 204);
          case '/api/member/training-profile':
            if (request.method == 'PUT') {
              savedGoal = jsonDecode(request.body) as Map<String, dynamic>;
              return http.Response.bytes(
                utf8.encode(
                  '{"maHoSo":1,"mucTieu":"Tăng cơ","trinhDo":"Mới bắt đầu",'
                  '"soNgayTuan":3,"soPhutBuoi":60,"dieuKienTap":""}',
                ),
                200,
              );
            }
            return http.Response('', 204);
          case '/api/member/onboarding':
            if (request.method == 'PUT') {
              savedGoal = jsonDecode(request.body) as Map<String, dynamic>;
            }
            return http.Response.bytes(
              utf8.encode(
                '{"hasProfile":true,"goal":"${savedGoal == null ? 'Duy trì sức khỏe' : 'Tăng cơ'}",'
                '"level":"Mới bắt đầu","daysPerWeek":3,"minutesPerSession":60,'
                '"focusGroups":[],"missing":["gender"]}',
              ),
              200,
            );
          case '/api/member/payments':
          case '/api/member/check-ins':
          case '/api/member/subscriptions':
          case '/api/member/exercises':
          case '/api/member/training-sessions':
          case '/api/member/notifications':
            return http.Response('[]', 200);
        }
        return http.Response('not found', 404);
      }),
    );
    await tester.pumpWidget(FitGymApp(apiClient: client));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'member');
    await tester.enterText(find.byType(TextFormField).at(1), 'secret');
    await tester.tap(find.widgetWithText(FitButton, 'Đăng nhập'));
    await tester.pumpAndSettle();

    const tabs = ['Hôm nay', 'Tập luyện', 'Tiến bộ', 'Dinh dưỡng', 'Thư viện'];
    for (var i = 0; i < tabs.length; i++) {
      expect(
        find.descendant(
          of: find.byKey(ValueKey('tab-$i')),
          matching: find.text(tabs[i]),
        ),
        findsOneWidget,
      );
    }
    expect(find.text('Tiến độ'), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('tab-4')),
        matching: find.text('Tôi'),
      ),
      findsNothing,
    );

    final avatarFinder = find.byKey(const ValueKey('member-avatar-button'));
    final noticeFinder = find.byKey(const ValueKey('member-notice-button'));
    expect(avatarFinder, findsOneWidget);
    expect(noticeFinder, findsOneWidget);
    expect(tester.getSize(avatarFinder).width, greaterThanOrEqualTo(44));
    expect(tester.getSize(avatarFinder).height, greaterThanOrEqualTo(44));
    expect(tester.getSize(noticeFinder).width, greaterThanOrEqualTo(44));
    expect(tester.getSize(noticeFinder).height, greaterThanOrEqualTo(44));

    // Tab 3 opens NutritionPage directly.
    await tester.tap(find.byKey(const ValueKey('tab-3')));
    await tester.pumpAndSettle();
    expect(find.byType(NutritionPage), findsOneWidget);

    // Tab 4 opens ExercisesPage.
    await tester.tap(find.byKey(const ValueKey('tab-4')));
    await tester.pumpAndSettle();
    expect(find.text('Thư viện chưa có bài tập'), findsOneWidget);

    // Avatar button opens the existing Account ("Tôi") screen.
    await tester.tap(avatarFinder);
    await tester.pumpAndSettle();
    expect(find.text('Tôi'), findsOneWidget);
    await tester.tap(find.text('Chưa có gói tập'));
    await tester.pumpAndSettle();
    expect(find.text('Chưa có gói tập'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Thanh toán'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Thanh toán'));
    await tester.pumpAndSettle();
    expect(find.text('Chưa có giao dịch thanh toán'), findsOneWidget);
    expect(find.text('Chưa có lượt vào phòng trong 30 ngày'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Check-in'));
    await tester.tap(find.text('Check-in'));
    await tester.pumpAndSettle();
    expect(find.text('Chưa có lượt vào phòng trong 30 ngày'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Hồ sơ tập luyện'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hồ sơ tập luyện'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mục tiêu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tăng cơ'));
    await tester.pump();
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(savedGoal, {'goal': 'Tăng cơ'});
    await tester.tap(find.text('Để sau'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Đổi mật khẩu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đổi mật khẩu'));
    await tester.pumpAndSettle();
    expect(find.text('Cập nhật mật khẩu'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(0), 'old');
    await tester.enterText(find.byType(TextFormField).at(1), 'New@12345');
    await tester.enterText(find.byType(TextFormField).at(2), 'New@12345');
    await tester.ensureVisible(find.text('Cập nhật mật khẩu'));
    await tester.tap(find.text('Cập nhật mật khẩu'));
    await tester.pumpAndSettle();
    expect(changedPassword?['currentPassword'], 'old');
    await tester.tap(find.text('Đăng nhập lại'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FitButton, 'Đăng nhập'), findsOneWidget);
  });
}
