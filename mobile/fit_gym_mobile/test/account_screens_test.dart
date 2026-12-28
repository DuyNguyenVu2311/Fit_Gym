import 'dart:convert';

import 'package:fit_gym_mobile/core/network/api_client.dart';
import 'package:fit_gym_mobile/core/ui/fit_art.dart';
import 'package:fit_gym_mobile/core/ui/fit_theme.dart';
import 'package:fit_gym_mobile/core/ui/fit_tokens.dart';
import 'package:fit_gym_mobile/features/home/member_home_page.dart';
import 'package:fit_gym_mobile/features/member/change_password_page.dart';
import 'package:fit_gym_mobile/features/member/history_page.dart';
import 'package:fit_gym_mobile/features/member/notice_store.dart';
import 'package:fit_gym_mobile/features/member/notifications_page.dart';
import 'package:fit_gym_mobile/features/member/renewal_models.dart';
import 'package:fit_gym_mobile/features/member/subscriptions_page.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/cut_text.dart';

String _day(DateTime x) =>
    '${x.year.toString().padLeft(4, '0')}-${x.month.toString().padLeft(2, '0')}-${x.day.toString().padLeft(2, '0')}';

Future<ApiClient> _api(
  Map<String, Object> routes, {
  http.Response? Function(http.Request request)? intercept,
}) async {
  final api = ApiClient(
    client: MockClient((request) async {
      if (request.url.path == '/api/auth/login') {
        return http.Response('{"accessToken":"t"}', 200);
      }
      final response = intercept?.call(request);
      if (response != null) return response;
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

Map<String, Object> _memberAccountRoutes({
  int maxFreezeDays = 0,
  bool pendingFreeze = false,
  DateTime? effectiveEndDate,
  List<Object> freezes = const [],
}) {
  final today = DateUtils.dateOnly(DateTime.now());
  return {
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
    '/api/member/subscriptions/current': {
      'registrationId': 3,
      'packageName': 'Gói 3 tháng',
      'startDate': '2026-09-11T00:00:00',
      'endDate': today.add(const Duration(days: 20)).toIso8601String(),
      if (effectiveEndDate != null)
        'effectiveEndDate': effectiveEndDate.toIso8601String(),
      'totalAmount': 1500000,
      'registrationStatus': 'HoatDong',
      'maxFreezeDays': maxFreezeDays,
      'pendingFreeze': pendingFreeze,
    },
    '/api/member/training-profile': http.Response('', 204),
    '/api/member/gym': http.Response('', 204),
    '/api/member/analyses': [],
    '/api/member/freezes': freezes,
  };
}

Future<void> _showAccount(
  WidgetTester tester,
  Map<String, Object> routes, {
  http.Response? Function(http.Request request)? intercept,
  Size size = const Size(393, 852),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  await tester.pumpWidget(
    MaterialApp(
      theme: buildFitTheme(),
      home: MemberHomePage(
        apiClient: await _api(routes, intercept: intercept),
        onLogout: () {},
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('member-avatar-button')));
  await tester.pumpAndSettle();
}

String _displayDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year.toString().padLeft(4, '0')}';

void main() {
  setUpAll(loadAppFonts);
  _accountTabTests();
  testWidgets('notifications group by day, split by topic and mark as read', (
    tester,
  ) async {
    final today = DateTime.now();
    final store = _MemoryNoticeStore();
    final api = await _api({
      '/api/member/notifications': [
        {
          'id': 'payment-1',
          'title': 'Thanh toán',
          'message': 'Thanh toán đã được xác nhận.',
          'type': 'payment',
          'date': '${_day(today)}T09:15:00',
        },
        {
          'id': 'plan-1',
          'title': 'Kế hoạch tập',
          'message': 'Kế hoạch tập mới đã được áp dụng.',
          'type': 'plan',
          'date': _day(today.subtract(const Duration(days: 1))),
        },
        {
          'id': 'registration-1',
          'title': 'Gói tập',
          'message': 'Gói tập đã hết hạn.',
          'type': 'subscription',
          'date': _day(DateTime(2026, 11, 13)),
        },
      ],
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: buildFitTheme(),
        home: NotificationsPage(apiClient: api, store: store),
      ),
    );
    await tester.pumpAndSettle();
    // Newest notice is a payment, so that topic opens first.
    expect(find.text('Hôm nay'), findsOneWidget);
    expect(find.text('13/11/2026'), findsOneWidget);
    expect(find.text('09:15'), findsOneWidget);
    expect(find.text('Kế hoạch tập mới đã được áp dụng.'), findsNothing);
    expect(find.text('Mới'), findsNWidgets(2));

    await tester.tap(find.text('Tập luyện'));
    await tester.pumpAndSettle();
    expect(find.text('Hôm qua'), findsOneWidget);
    expect(find.text('Kế hoạch tập mới đã được áp dụng.'), findsOneWidget);
    expect(find.text('Thanh toán đã được xác nhận.'), findsNothing);

    FitArt bell() => tester.widget<FitArt>(find.byType(FitArt));
    expect(bell().value, 0);
    await tester.tap(find.text('Đánh dấu đã đọc'));
    await tester.pumpAndSettle();
    expect(bell().value, 1); // the number has dropped off
    expect(find.text('Mới'), findsNothing);
    expect(store.ids, {'payment-1', 'plan-1', 'registration-1'});
    expect(find.text('Đánh dấu đã đọc'), findsNothing);
  });

  testWidgets('no label is cut on a 360 px phone', (tester) async {
    await _showAccount(
      tester,
      _memberAccountRoutes(),
      size: const Size(360, 2600),
    );
    expect(cutTexts(tester), isEmpty);
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();
    for (var tab = 0; tab < 5; tab++) {
      await tester.tap(find.byKey(ValueKey('tab-$tab')));
      await tester.pumpAndSettle();
      expect(cutTexts(tester), isEmpty, reason: 'tab $tab');
    }

    await tester.pumpWidget(
      MaterialApp(
        theme: buildFitTheme(),
        home: NotificationsPage(
          apiClient: await _api({
            '/api/member/notifications': [
              {
                'id': 'payment-1',
                'title': 'Thanh toán',
                'message': 'Thanh toán đã được xác nhận.',
                'type': 'payment',
                'date': _day(DateTime.now()),
              },
            ],
          }),
          store: _MemoryNoticeStore(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Gói tập & thanh toán'), findsOneWidget);
    expect(cutTexts(tester), isEmpty);
  });

  test('read ids are pruned to the notices that still exist', () {
    expect(
      mergeReadIds({'old-1', 'payment-1'}, ['plan-1'], {'payment-1', 'plan-1'}),
      {'payment-1', 'plan-1'},
    );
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
    // One step of the drawn lock per change of the rules, none for a mere letter.
    FitArt lock() => tester.widget<FitArt>(find.byType(FitArt));
    expect(lock().value, 2);
    await tester.enterText(find.byType(TextFormField).at(1), 'New@123456');
    await tester.pump();
    expect(lock().value, 2);
    await tester.pumpAndSettle();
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

  test('registration validity reads as a status label', () {
    MemberRegistration reg(String validity) => MemberRegistration(
      registrationId: 1,
      packageName: 'Gói 1 tháng',
      startDate: DateTime(2027),
      endDate: DateTime(2027, 1, 31),
      registrationStatus: 'HieuLuc',
      paymentStatus: 'ThanhCong',
      validity: validity,
    );
    expect(reg('Usable').validityLabel, 'Còn hiệu lực');
    expect(reg('NotStarted').validityLabel, 'Chưa bắt đầu');
    expect(reg('Expired').validityLabel, 'Hết hạn');
    expect(reg('PaymentUnconfirmed').validityLabel, 'Chờ thanh toán');
    expect(reg('Cancelled').validityLabel, 'Đã huỷ');
  });

  testWidgets('subscriptions list contracts and filter by status', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final today = DateUtils.dateOnly(DateTime.now());
    Map<String, Object?> reg(
      int id,
      String validity,
      String payment,
      int fromDays,
      int toDays,
    ) => {
      'registrationId': id,
      'packageName': 'Gói $id',
      'startDate': _day(today.add(Duration(days: fromDays))),
      'endDate': _day(today.add(Duration(days: toDays))),
      'registrationStatus': validity == 'PaymentUnconfirmed'
          ? 'ChoThanhToan'
          : 'HieuLuc',
      'paymentStatus': payment,
      'validity': validity,
    };
    final api = await _api({
      '/api/member/subscriptions': [
        reg(1376, 'NotStarted', 'ThanhCong', 29, 59),
        reg(1375, 'Usable', 'ThanhCong', -2, 28),
        reg(1377, 'PaymentUnconfirmed', 'ChoThanhToan', 60, 90),
        reg(1300, 'Expired', 'ThanhCong', -60, -30),
      ],
      '/api/member/payments': [
        {
          'paymentId': 9,
          'registrationId': 1377,
          'amount': 300000,
          'paymentDate': '${_day(today)}T08:00:00',
          'method': 'QR',
          'status': 'ChoThanhToan',
          'requestCode': 'ABC',
        },
        {
          'paymentId': 8,
          'registrationId': 1375,
          'amount': 300000,
          'paymentDate': '${_day(today)}T07:00:00',
          'method': 'TienMat',
          'status': 'ThanhCong',
          'requestCode': 'DEF',
        },
      ],
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: buildFitTheme(),
        home: SubscriptionsPage(apiClient: api),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    for (final label in ['Còn hiệu lực', 'Chưa bắt đầu', 'Hết hạn']) {
      expect(find.text(label), findsWidgets);
    }
    expect(find.text('Còn 29 ngày'), findsOneWidget);
    expect(find.text('Đã thanh toán · Tiền mặt'), findsOneWidget);
    expect(find.text('Mở mã QR thanh toán'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Chờ thanh toán'));
    await tester.pumpAndSettle();
    expect(find.text('Gói 1377'), findsOneWidget);
    expect(find.text('Gói 1375'), findsNothing);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Hết hạn'));
    await tester.pumpAndSettle();
    expect(find.text('Gói 1300'), findsOneWidget);
    expect(find.text('Gói 1376'), findsNothing);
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
        home: MemberHomePage(apiClient: api, onLogout: () => loggedOut++),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('member-avatar-button')));
    await tester.pumpAndSettle();
    expect(find.text('HV-00012 · Chưa có gói'), findsOneWidget);
    expect(find.text('0900000000'), findsOneWidget);
    // Pull to refresh keeps the tab on screen instead of a full-page spinner.
    await tester.fling(
      find.text('HV-00012 · Chưa có gói'),
      const Offset(0, 400),
      1000,
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('HV-00012 · Chưa có gói'), findsOneWidget);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Đăng xuất'), 200);
    await tester.ensureVisible(find.text('Đăng xuất'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đăng xuất'));
    await tester.pumpAndSettle();
    expect(find.text('Đăng xuất khỏi tài khoản?'), findsOneWidget);
    expect(loggedOut, 0);
    await tester.tap(find.widgetWithText(TextButton, 'Đăng xuất'));
    await tester.pumpAndSettle();
    expect(loggedOut, 1);
  });
}

void _accountTabTests() {
  testWidgets(
    'account tab shows the package, warns near expiry, the gym and AI history',
    (tester) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      final end = DateUtils.dateOnly(DateTime.now())
          .add(const Duration(days: 5));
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
        '/api/member/subscriptions/current': {
          'registrationId': 3,
          'packageName': 'Gói 3 tháng',
          'startDate': '2026-09-11T00:00:00',
          'endDate': end.toIso8601String(),
          'totalAmount': 1500000,
          'registrationStatus': 'HoatDong',
        },
        '/api/member/training-profile': http.Response('', 204),
        '/api/member/gym': {
          'name': 'Fit_Gym',
          'siteName': 'Fit_Gym Q9',
          'siteAddress': '129 Tây Hòa, Phước Long A',
          'phone': '0281234567',
          'email': null,
        },
        '/api/member/analyses': [
          {
            'id': 5,
            'sessionId': 9,
            'sessionDate': '2026-12-05T00:00:00',
            'analyzedUtc': '2026-12-05T10:00:00',
            'exerciseId': 1,
            'exerciseName': 'Squat',
            'reps': 8,
            'confidence': 0.86,
            'note': 'Xuống chưa đủ sâu ở 2 lần cuối',
          },
        ],
      });
      await tester.pumpWidget(
        MaterialApp(
          theme: buildFitTheme(),
          home: MemberHomePage(apiClient: api, onLogout: () {}),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('member-avatar-button')));
      await tester.pumpAndSettle();
      expect(find.text('HV-00012 · Gói 3 tháng'), findsOneWidget);
      final package = tester.widget<Text>(
        find.text('Gói 3 tháng · còn 6 ngày'),
      );
      expect(package.style?.color, FitColors.warn);

      await tester.scrollUntilVisible(find.text('Gọi quầy'), 200);
      expect(find.text('Fit_Gym Q9'), findsOneWidget);
      expect(find.text('129 Tây Hòa, Phước Long A'), findsOneWidget);
      expect(find.text('0281234567'), findsOneWidget);
      expect(find.text('Gửi email'), findsNothing); // no email on file

      await tester.scrollUntilVisible(
        find.text('Lịch sử AI đánh giá tư thế'),
        -200,
      );
      await tester.tap(find.text('Lịch sử AI đánh giá tư thế'));
      await tester.pumpAndSettle();
      expect(find.text('Squat'), findsOneWidget);
      expect(find.text('8 lần'), findsOneWidget);
      expect(find.text('Buổi 05/12/2026'), findsOneWidget);
      expect(find.text('Camera nhìn rõ 86%'), findsOneWidget);
    },
  );

  testWidgets('freeze is unavailable when the package has no freeze days', (
    tester,
  ) async {
    await _showAccount(tester, _memberAccountRoutes());
    await tester.ensureVisible(find.text('Bảo lưu'));
    await tester.tap(find.text('Bảo lưu'));
    await tester.pumpAndSettle();
    expect(find.text('Gói hiện tại không áp dụng bảo lưu'), findsOneWidget);
    expect(find.text('Đóng'), findsOneWidget);
    expect(find.byKey(const ValueKey('freeze-submit')), findsNothing);
  });

  testWidgets(
    'pending freeze shows its date and does not allow another request',
    (tester) async {
      final start = DateUtils.dateOnly(DateTime.now());
      await _showAccount(
        tester,
        _memberAccountRoutes(
          pendingFreeze: true,
          maxFreezeDays: 10,
          freezes: [
            {
              'id': 8,
              'registrationId': 3,
              'packageName': 'Gói 3 tháng',
              'start': _day(start),
              'days': 5,
              'reason': 'Đi công tác',
              'status': 'ChoDuyet',
              'createdAt': start.toIso8601String(),
            },
          ],
        ),
      );
      await tester.ensureVisible(find.text('Bảo lưu'));
      await tester.tap(find.text('Bảo lưu'));
      await tester.pumpAndSettle();
      expect(find.text('Đang chờ quầy duyệt'), findsOneWidget);
      expect(
        find.text('Bắt đầu ${_displayDate(start)} · 5 ngày'),
        findsOneWidget,
      );
      expect(find.text('Lý do: Đi công tác'), findsOneWidget);
      expect(find.byKey(const ValueKey('freeze-submit')), findsNothing);
    },
  );

  testWidgets('valid freeze request sends the API body and confirmation', (
    tester,
  ) async {
    Map<String, dynamic>? submitted;
    await _showAccount(
      tester,
      _memberAccountRoutes(maxFreezeDays: 10),
      intercept: (request) {
        if (request.url.path != '/api/member/freezes' ||
            request.method != 'POST') {
          return null;
        }
        submitted = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response('{"id":9}', 200);
      },
    );
    await tester.ensureVisible(find.text('Bảo lưu'));
    await tester.tap(find.text('Bảo lưu'));
    await tester.pumpAndSettle();
    final daysField = find.byKey(const ValueKey('freeze-days'));
    await tester.ensureVisible(daysField);
    FitArt ice() => tester.widget<FitArt>(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(FitArt),
      ),
    );
    for (final (typed, days) in [('', 0), ('25', 10), ('4', 4)]) {
      await tester.enterText(daysField, typed);
      await tester.pump();
      expect(ice().value, days, reason: 'gõ "$typed"');
    }
    final reasonField = find.byKey(const ValueKey('freeze-reason'));
    await tester.ensureVisible(reasonField);
    await tester.enterText(reasonField, 'Đi công tác');
    final submit = find.byKey(const ValueKey('freeze-submit'));
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(submitted, {
      'start': _day(DateTime.now()),
      'days': 4,
      'reason': 'Đi công tác',
    });
    expect(find.text('Đã gửi yêu cầu bảo lưu, chờ quầy duyệt'), findsOneWidget);
  });

  testWidgets('freeze request shows the server 400 message', (tester) async {
    await _showAccount(
      tester,
      _memberAccountRoutes(maxFreezeDays: 10),
      intercept: (request) {
        if (request.url.path == '/api/member/freezes' &&
            request.method == 'POST') {
          // Vietnamese text needs UTF-8 bytes; a String body is encoded as Latin-1.
          return http.Response.bytes(
            utf8.encode('{"message":"Ngày bảo lưu không hợp lệ"}'),
            400,
          );
        }
        return null;
      },
    );
    await tester.ensureVisible(find.text('Bảo lưu'));
    await tester.tap(find.text('Bảo lưu'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('freeze-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Ngày bảo lưu không hợp lệ'), findsOneWidget);
    expect(find.byKey(const ValueKey('freeze-submit')), findsOneWidget);
  });

  testWidgets('package card marks an effective end date extended by freeze', (
    tester,
  ) async {
    final effectiveEnd = DateUtils.dateOnly(DateTime.now())
        .add(const Duration(days: 30));
    await _showAccount(
      tester,
      _memberAccountRoutes(effectiveEndDate: effectiveEnd),
    );
    expect(
      find.text('Hạn đến ${_displayDate(effectiveEnd)} (đã cộng ngày bảo lưu)'),
      findsOneWidget,
    );
  });
}

class _MemoryNoticeStore implements NoticeReadStore {
  Set<String> ids = {};

  @override
  Future<Set<String>> readIds() async => {...ids};

  @override
  Future<void> markRead(
    Iterable<String> read, {
    required Set<String> keep,
  }) async => ids = mergeReadIds(ids, read, keep);
}
