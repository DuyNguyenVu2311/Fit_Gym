// Windows visual verification only. Sample HTTP responses never enter main.dart.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:fit_gym_mobile/core/network/api_client.dart';
import 'package:fit_gym_mobile/core/ui/fit_theme.dart';
import 'package:fit_gym_mobile/features/onboarding/training_profile_page.dart';
import 'package:fit_gym_mobile/features/member/renewal_page.dart';
import 'package:fit_gym_mobile/features/member/history_page.dart';

import 'capture_design.dart' as previous;

import 'package:fit_gym_mobile/features/home/member_home_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final api = ApiClient(client: MockClient(response509));
  await api.login('visual-fixture', 'visual-fixture');
  runApp(CaptureApp(api: api));
}

class CaptureApp extends StatefulWidget {
  const CaptureApp({super.key, required this.api});
  final ApiClient api;
  @override
  State<CaptureApp> createState() => _CaptureAppState();
}

Future<http.Response> response509(http.Request request) async {
  final today = DateUtils.dateOnly(DateTime.now());
  String date(DateTime d) => d.toIso8601String();
  Object body;
  switch (request.url.path) {
    case '/api/member/me':
      body = {
        'memberId': 128,
        'fullName': 'Trần Minh Khoa',
        'phoneNumber': '0900000000',
        'joinedDate': date(today),
        'status': 'HoatDong',
        'hasActiveBiometricConsent': false,
        'hasActiveFaceData': false,
      };
    case '/api/member/training-profile':
      body = {
        'maHoSo': 1,
        'mucTieu': 'Tăng cơ',
        'trinhDo': 'Trung bình',
        'soNgayTuan': 3,
        'soPhutBuoi': 60,
        'dieuKienTap': '',
      };
    case '/api/member/onboarding':
      body = {
        'hasProfile': true,
        'gender': 'Nam',
        'birthYear': 1999,
        'heightCm': 172,
        'weightKg': 68,
        'level': 'Trung bình',
        'place': 'PhongGym',
        'equipment': ['Dumbbell', 'Barbell', 'PullUpBar'],
        'goal': 'Tăng cơ',
        'focusGroups': ['Ngực', 'Đùi trước'],
        'daysPerWeek': 3,
        'minutesPerSession': 60,
        'tdee': 2510,
        'missing': <String>[],
      };
    case '/api/member/notifications':
      body = [
        for (var i = 0; i < 2; i++)
          {
            'id': 'sample-$i',
            'title': 'Kế hoạch tập',
            'message': 'Dữ liệu kiểm tra giao diện',
            'type': 'plan',
            'date': date(today),
          },
      ];
    case '/api/member/progress':
      body = {
        'completed': 2,
        'target': 3,
        'weeks': [
          for (var i = 0; i < 6; i++)
            {
              'weekStart': date(
                today.subtract(Duration(days: (5 - i) * 7 + today.weekday - 1)),
              ),
              'completed': [2, 3, 3, 1, 3, 0][i],
            },
        ],
      };
    case '/api/member/training-sessions':
      body = [
        for (var i = 0; i < 3; i++)
          {
            'maBuoiTap': i + 1,
            'maKeHoach': 1,
            'ngayTap': date(today.subtract(Duration(days: i * 2 + 1))),
            'thoiLuongPhut': [60, 55, 45][i],
            'trangThai': 'HoanThanh',
          },
      ];
    case '/api/member/subscriptions':
      body = [
        {
          'registrationId': 1,
          'packageName': 'Gói 3 tháng',
          'startDate': date(today.subtract(const Duration(days: 37))),
          'endDate': date(today.add(const Duration(days: 53))),
          'registrationStatus': 'HieuLuc',
          'paymentStatus': 'ThanhCong',
          'validity': 'Usable',
        },
      ];
    case '/api/member/packages':
      body = [
        {
          'packageId': 1,
          'name': 'Gói 1 tháng',
          'durationMonths': 1,
          'price': 500000,
        },
        {
          'packageId': 2,
          'name': 'Gói 3 tháng',
          'durationMonths': 3,
          'price': 1350000,
        },
        {
          'packageId': 3,
          'name': 'Gói 6 tháng',
          'durationMonths': 6,
          'price': 2400000,
        },
      ];
    case '/api/member/renewals/quote':
      body = {
        'startDate': date(today.add(const Duration(days: 54))),
        'endDate': date(today.add(const Duration(days: 144))),
        'totalAmount': request.url.queryParameters['packageId'] == '1'
            ? 500000
            : 1350000,
      };
    case '/api/member/payments':
      body = [
        for (var i = 0; i < 2; i++)
          {
            'paymentId': i + 1,
            'registrationId': 1,
            'amount': 1350000,
            'paymentDate': date(today.subtract(Duration(days: i * 30))),
            'method': i == 0 ? 'QR' : 'TienMat',
            'status': i == 0 ? 'ChoThanhToan' : 'ThanhCong',
            'requestCode': 'SAMPLE-$i',
          },
      ];
    case '/api/member/check-ins':
      body = [
        for (var i = 0; i < 4; i++)
          {
            'registrationId': 1,
            'checkedInAt': date(
              today
                  .subtract(Duration(days: i * 2 + 1))
                  .add(const Duration(hours: 18, minutes: 12)),
            ),
            'method': 'ThuCong',
            'status': 'ThanhCong',
          },
      ];
    default:
      return previous.response(request);
  }
  return http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    200,
    headers: {'content-type': 'application/json'},
  );
}

class _CaptureAppState extends State<CaptureApp> {
  final boundary = GlobalKey();
  int screen = 5;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => capture());
  }

  Future<void> capture() async {
    final directory = Directory('artifacts/design-05-09')
      ..createSync(recursive: true);
    debugPrint('DESIGN_CAPTURE directory=${directory.absolute.path}');
    for (var i = 5; i <= 9; i++) {
      setState(() => screen = i);
      await Future<void>.delayed(const Duration(seconds: 2));
      await WidgetsBinding.instance.endOfFrame;
      final render =
          boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await render.toImage(pixelRatio: 1);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File('${directory.path}/0${i}_windows.png')
          .writeAsBytes(bytes!.buffer.asUint8List());
      debugPrint(
        'DESIGN_CAPTURE screen=$i size=${image.width}x${image.height} fixture=true',
      );
      image.dispose();
    }
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    key: boundary,
    child: IgnorePointer(
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildFitTheme(),
        home: switch (screen) {
          5 => MemberHomePage(
            key: const ValueKey(5),
            apiClient: widget.api,
            initialTab: 3,
            onLogout: () {},
          ),
          6 => MemberHomePage(
            key: const ValueKey(6),
            apiClient: widget.api,
            initialTab: 4,
            onLogout: () {},
          ),
          7 => TrainingProfilePage(apiClient: widget.api),
          8 => RenewalPage(apiClient: widget.api),
          _ => HistoryPage(apiClient: widget.api),
        },
      ),
    ),
  );
}
