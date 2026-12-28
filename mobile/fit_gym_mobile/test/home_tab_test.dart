import 'dart:convert';

import 'package:fit_gym_mobile/core/network/api_client.dart';
import 'package:fit_gym_mobile/core/ui/fit_theme.dart';
import 'package:fit_gym_mobile/features/home/check_in_sheet.dart';
import 'package:fit_gym_mobile/features/home/home_tab.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:qr_flutter/qr_flutter.dart';

String _day(DateTime x) =>
    '${x.year.toString().padLeft(4, '0')}-${x.month.toString().padLeft(2, '0')}-${x.day.toString().padLeft(2, '0')}';

http.Response _json(Object body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status);

class _Fixture {
  _Fixture({
    this.hasPlan = true,
    this.sessionToday = true,
    this.completedToday = false,
    this.usablePackage = true,
    this.codeResponses = const [],
    this.missing = const [],
  });

  final bool hasPlan, sessionToday, completedToday, usablePackage;
  final List<http.Response Function()> codeResponses;
  final List<String> missing;
  int codeRequests = 0;

  DateTime get today => DateUtils.dateOnly(DateTime.now());

  ApiClient client() => ApiClient(
    client: MockClient((request) async {
      switch (request.url.path) {
        case '/api/auth/login':
          return http.Response('{"accessToken":"t"}', 200);
        case '/api/member/me':
          return _json({
            'memberId': 7,
            'fullName': 'Hội viên demo tuần 7',
            'phoneNumber': '0900007777',
            'joinedDate': '2026-11-19T00:00:00',
            'status': 'HoatDong',
            'hasActiveBiometricConsent': false,
            'hasActiveFaceData': false,
          });
        case '/api/member/subscriptions/current':
          if (!usablePackage) return http.Response('', 204);
          return _json({
            'registrationId': 1246,
            'packageName': 'Gói 3 tháng',
            'startDate':
                '${_day(today.subtract(const Duration(days: 10)))}T00:00:00',
            'endDate': '${_day(today.add(const Duration(days: 80)))}T00:00:00',
            'totalAmount': 850000,
            'registrationStatus': 'HieuLuc',
            'paymentMethod': 'TienMat',
            'paymentStatus': 'ThanhCong',
            'paymentRequestCode': 'X',
          });
        case '/api/member/payments':
        case '/api/member/subscriptions':
          return http.Response('[]', 200);
        case '/api/member/check-ins':
          return _json([
            for (final status in ['ThanhCong', 'ThanhCong', 'NhanDienThatBai'])
              {
                'registrationId': 1246,
                'checkedInAt': '${_day(today)}T07:00:00',
                'method': 'KhuonMat',
                'status': status,
              },
          ]);
        case '/api/organization':
          return _json({
            'isConfigured': true,
            'displayName': 'Fit_Gym Q9',
            'hasLogo': false,
          });
        case '/api/member/packages':
          return _json([
            {
              'packageId': 1,
              'name': 'Gói 1 tháng',
              'durationMonths': 1,
              'price': 300000,
            },
            {
              'packageId': 3,
              'name': 'Gói 3 tháng',
              'durationMonths': 3,
              'price': 850000,
            },
          ]);
        case '/api/member/training-plans/current':
          if (!hasPlan) return http.Response('', 204);
          final weekday = today.weekday;
          final next = (weekday % 7) + 1;
          return _json({
            'maKeHoach': 1,
            'tenKeHoach': 'Kế hoạch Tăng cơ',
            'ngayBatDau': _day(today),
            'ngayKetThuc': _day(today.add(const Duration(days: 27))),
            'baiTap': [
              for (final (i, name, group) in [
                (1, 'Squat', 'Đùi trước'),
                (2, 'Lunge', 'Mông'),
                (3, 'Romanian deadlift', 'Đùi sau'),
              ])
                {
                  'maBaiTap': i,
                  'tenBaiTap': name,
                  'nhomCoChinh': group,
                  'thuTrongTuan': weekday,
                  'thuTu': i,
                  'soHiep': 2,
                  'soLan': 12,
                  'nghiGiay': 60,
                  'tenBuoi': 'Legs',
                },
              {
                'maBaiTap': 9,
                'tenBaiTap': 'Chèo tạ đơn',
                'nhomCoChinh': 'Lưng',
                'thuTrongTuan': next,
                'thuTu': 1,
                'soHiep': 2,
                'soLan': 12,
                'nghiGiay': 60,
              },
            ],
          });
        case '/api/member/training-sessions':
          if (!hasPlan) return http.Response('[]', 200);
          return _json([
            if (sessionToday)
              {
                'maBuoiTap': 3,
                'maKeHoach': 1,
                'ngayTap': '${_day(today)}T00:00:00',
                'thoiLuongPhut': 60,
                'trangThai': completedToday ? 'HoanThanh' : 'DaLenLich',
              },
            {
              'maBuoiTap': 4,
              'maKeHoach': 1,
              'ngayTap': '${_day(today.add(const Duration(days: 1)))}T00:00:00',
              'thoiLuongPhut': 60,
              'trangThai': 'DaLenLich',
            },
          ]);
        case '/api/member/onboarding':
          return _json({
            'hasProfile': true,
            'goal': 'Tăng cơ',
            'level': 'Trung bình',
            'daysPerWeek': 3,
            'minutesPerSession': 60,
            'focusGroups': [],
            'missing': missing,
          });
        case '/api/member/muscle-activity':
          return _json([
            {'group': 'Ngực', 'sets': 6, 'state': 'VuaTap'},
            {'group': 'Lưng', 'sets': 4, 'state': 'DangHoiPhuc'},
            {'group': 'Mông', 'sets': 0, 'state': 'ChuaTap'},
          ]);
        case '/api/member/check-in-code':
          final index = codeRequests++;
          return codeResponses[index.clamp(0, codeResponses.length - 1)]();
      }
      return http.Response('not found', 404);
    }),
  );
}

http.Response Function() _code(Duration validFor) =>
    () => _json({
      'code': 'FITGYM-CODE-${DateTime.now().microsecondsSinceEpoch}',
      'expiresAtUtc': DateTime.now().toUtc().add(validFor).toIso8601String(),
      'registrationId': 1246,
    });

Future<void> _pumpHome(
  WidgetTester tester,
  _Fixture f, {
  Size size = const Size(393, 852),
  Future<void> Function()? onOpenNotices,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  final api = f.client();
  await api.login('m', 'p');
  await tester.pumpWidget(
    MaterialApp(
      theme: buildFitTheme(),
      home: Scaffold(
        body: HomeTab(
          apiClient: api,
          onOpenSchedule: () {},
          onOpenNotices: onOpenNotices,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _pumpSheet(
  WidgetTester tester,
  _Fixture f, {
  DateTime Function()? now,
}) async {
  final api = f.client();
  await api.login('m', 'p');
  await tester.pumpWidget(
    MaterialApp(
      theme: buildFitTheme(),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showCheckInSheet(context, api, now: now),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  testWidgets('today card opens the muscle recovery map in a sheet', (
    tester,
  ) async {
    await _pumpHome(tester, _Fixture());
    await tester.ensureVisible(find.text('Xem hồi phục nhóm cơ'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xem hồi phục nhóm cơ'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('recovery')), findsOneWidget);
    expect(find.text('Cần nghỉ ngơi (< 48h)'), findsAtLeastNWidgets(1));
    expect(find.text('Ngực'), findsAtLeastNWidgets(1));
    expect(find.text('Đang hồi phục (48–96h)'), findsAtLeastNWidgets(1));
    expect(find.text('Lưng'), findsAtLeastNWidgets(1));
    expect(find.text('Chưa ghi nhận'), findsAtLeastNWidgets(1));
    expect(find.text('Mông'), findsAtLeastNWidgets(1));
    expect(find.textContaining('Không đo độ mỏi thật'), findsOneWidget);
  });

  testWidgets(
    'today session shows exercise count, set count and start button',
    (tester) async {
      await _pumpHome(tester, _Fixture());
      expect(find.text('3 bài'), findsOneWidget);
      expect(find.text('6 hiệp'), findsOneWidget);
      // The session name from the schedule template leads the title.
      expect(find.text('Legs · Đùi trước, Mông, Đùi sau'), findsOneWidget);
      expect(find.text('Bắt đầu buổi tập'), findsOneWidget);
      expect(find.text('AI Squat'), findsNothing);
      // Without the door-device key (a member release) Check-in opens the QR code directly.
      await tester.tap(find.text('Check-in'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Mã vào cửa'), findsOneWidget);
    },
  );

  testWidgets('inside the member shell the hero leaves name and bell to the top bar', (
    tester,
  ) async {
    await _pumpHome(tester, _Fixture(), onOpenNotices: () async {});
    expect(find.text('Fit_Gym Q9'), findsNothing);
    expect(find.byTooltip('Thông báo'), findsNothing);
    expect(find.text('Chào 7'), findsOneWidget);
  });

  testWidgets('hero shows the gym, the member and the package card', (
    tester,
  ) async {
    await _pumpHome(tester, _Fixture());
    expect(find.text('Fit_Gym Q9'), findsOneWidget);
    expect(find.text('Chào 7'), findsOneWidget); // last word of the name
    expect(find.text('Đang hiệu lực'), findsOneWidget);
    expect(find.text('2'), findsOneWidget); // failed face scans do not count
    expect(find.text('81'), findsOneWidget); // end day counts, like the web
    for (final label in ['Check-in', 'Khuôn mặt', 'Gia hạn', 'Lịch sử']) {
      expect(find.text(label), findsOneWidget);
    }
    await tester.scrollUntilVisible(
      find.text('850.000 ₫'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Gói đang dùng'), findsNWidgets(2));
    expect(find.text('850.000 ₫'), findsOneWidget);
  });

  testWidgets('package card labels stay whole at 360 px', (tester) async {
    await _pumpHome(tester, _Fixture(), size: const Size(360, 732));
    for (final label in ['Lượt vào 30 ngày', 'Ngày còn lại', 'Ngày hết hạn']) {
      final p = tester.renderObject<RenderParagraph>(find.text(label));
      expect(
        p.size.width,
        greaterThanOrEqualTo(p.getMaxIntrinsicWidth(double.infinity) - 0.5),
        reason: label,
      );
    }
  });

  testWidgets('completed today shows done state', (tester) async {
    await _pumpHome(tester, _Fixture(completedToday: true));
    expect(find.text('Đã tập xong hôm nay'), findsOneWidget);
    expect(find.text('Bắt đầu buổi tập'), findsNothing);
  });

  testWidgets('rest day shows next session', (tester) async {
    await _pumpHome(tester, _Fixture(sessionToday: false));
    expect(find.text('Hôm nay nghỉ'), findsOneWidget);
  });

  testWidgets('no plan shows suggestion action', (tester) async {
    await _pumpHome(tester, _Fixture(hasPlan: false));
    expect(find.text('Đề xuất kế hoạch'), findsOneWidget);
  });

  testWidgets('no usable package offers renewal', (tester) async {
    await _pumpHome(tester, _Fixture(usablePackage: false));
    expect(find.text('Gia hạn gói'), findsOneWidget);
    expect(find.text('Đang hiệu lực'), findsNothing);
  });

  testWidgets('check-in sheet shows QR and countdown', (tester) async {
    await _pumpSheet(
      tester,
      _Fixture(codeResponses: [_code(const Duration(seconds: 45))]),
    );
    expect(find.byType(QrImageView), findsOneWidget);
    expect(
      find.textContaining(RegExp(r'Mã đổi sau 4[45] giây')),
      findsOneWidget,
    );
  });

  testWidgets('check-in sheet refreshes after expiry', (tester) async {
    final f = _Fixture(
      codeResponses: [
        _code(const Duration(seconds: 1)),
        _code(const Duration(seconds: 45)),
      ],
    );
    await _pumpSheet(tester, f);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(f.codeRequests, 2);
  });

  testWidgets('clock ahead does not loop', (tester) async {
    final f = _Fixture(codeResponses: [_code(const Duration(seconds: 60))]);
    await _pumpSheet(
      tester,
      f,
      now: () => DateTime.now().add(const Duration(minutes: 5)),
    );
    await tester.pump(const Duration(seconds: 10));
    expect(f.codeRequests, 1);
    expect(find.byType(QrImageView), findsOneWidget);
  });

  testWidgets('check-in 404 shows server message', (tester) async {
    await _pumpSheet(
      tester,
      _Fixture(
        codeResponses: [
          () =>
              _json({'message': 'Bạn chưa có gói tập dùng được hôm nay.'}, 404),
        ],
      ),
    );
    expect(find.text('Bạn chưa có gói tập dùng được hôm nay.'), findsOneWidget);
    expect(find.byType(QrImageView), findsNothing);
    expect(find.text('Thử lại'), findsOneWidget);
  });

  testWidgets('an incomplete profile shows an invite that closes', (
    tester,
  ) async {
    await _pumpHome(tester, _Fixture(missing: const ['height', 'weight']));
    expect(find.text('Bổ sung hồ sơ để kế hoạch sát hơn'), findsOneWidget);
    expect(
      find.textContaining('Còn 2 câu: chiều cao, cân nặng'),
      findsOneWidget,
    );
    await tester.ensureVisible(find.text('Để sau'));
    await tester.tap(find.text('Để sau'));
    await tester.pumpAndSettle();
    expect(find.text('Bổ sung hồ sơ để kế hoạch sát hơn'), findsNothing);
  });

  testWidgets('a complete profile shows no invite', (tester) async {
    await _pumpHome(tester, _Fixture());
    expect(find.text('Bổ sung hồ sơ để kế hoạch sát hơn'), findsNothing);
  });

  testWidgets('daily check-in card description caps at 2 lines', (
    tester,
  ) async {
    await _pumpHome(tester, _Fixture());
    final card = find.byKey(const ValueKey('home-daily-checkin-card'));
    final desc = tester.widget<Text>(
      find.descendant(
        of: card,
        matching: find.text('Cân nặng, giấc ngủ, mỏi cơ'),
      ),
    );
    expect(desc.maxLines, 2);
  });

  testWidgets('home fits a 360 px window', (tester) async {
    await _pumpHome(tester, _Fixture(), size: const Size(360, 780));
    expect(tester.takeException(), isNull);
  });
}
