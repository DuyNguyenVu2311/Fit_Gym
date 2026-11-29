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
import 'package:fit_gym_mobile/core/theme/app_theme.dart';
import 'package:fit_gym_mobile/features/auth/login_page.dart';
import 'package:fit_gym_mobile/features/home/member_home_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final api = ApiClient(client: MockClient(response));
  await api.login('visual-fixture', 'visual-fixture');
  runApp(CaptureApp(api: api));
}

class CaptureApp extends StatefulWidget {
  const CaptureApp({super.key, required this.api});
  final ApiClient api;
  @override
  State<CaptureApp> createState() => _CaptureAppState();
}

class _CaptureAppState extends State<CaptureApp> {
  final boundary = GlobalKey();
  int screen = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => capture());
  }

  Future<void> capture() async {
    final directory = Directory('artifacts/design-01-04')
      ..createSync(recursive: true);
    debugPrint('DESIGN_CAPTURE directory=${directory.absolute.path}');
    for (var i = 0; i < 4; i++) {
      setState(() => screen = i);
      await Future<void>.delayed(const Duration(seconds: 2));
      await WidgetsBinding.instance.endOfFrame;
      final render =
          boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await render.toImage(pixelRatio: 1);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File('${directory.path}/0${i + 1}_windows.png')
          .writeAsBytes(bytes!.buffer.asUint8List());
      debugPrint(
        'DESIGN_CAPTURE screen=${i + 1} size=${image.width}x${image.height} fixture=true',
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
        theme: AppTheme.dark,
        home: screen == 0
            ? LoginPage(
                apiClient: widget.api,
                organizationName: 'FitGym',
                onLoggedIn: () {},
              )
            : MemberHomePage(
                key: ValueKey(screen),
                apiClient: widget.api,
                initialTab: screen - 1,
                onLogout: () {},
              ),
      ),
    ),
  );
}

Future<http.Response> response(http.Request request) async {
  final today = DateUtils.dateOnly(DateTime.now());
  String date(DateTime d) => d.toIso8601String();
  final exercises = [
    {
      'maBaiTap': 1,
      'tenBaiTap': 'Squat với tạ đơn',
      'nhomCoChinh': 'Chân',
      'hoTroAI': true,
    },
    {
      'maBaiTap': 2,
      'tenBaiTap': 'Hít đất',
      'nhomCoChinh': 'Ngực',
      'hoTroAI': true,
    },
    {
      'maBaiTap': 3,
      'tenBaiTap': 'Đẩy tạ nằm',
      'nhomCoChinh': 'Ngực',
      'hoTroAI': false,
    },
    {
      'maBaiTap': 4,
      'tenBaiTap': 'Kéo xô',
      'nhomCoChinh': 'Lưng',
      'hoTroAI': false,
    },
  ];
  final planExercises = [
    {
      'maBaiTap': 3,
      'tenBaiTap': 'Đẩy tạ nằm',
      'nhomCoChinh': 'Ngực',
      'soHiep': 4,
      'soLan': 8,
      'nghiGiay': 90,
    },
    {
      'maBaiTap': 5,
      'tenBaiTap': 'Đẩy vai với tạ đơn',
      'nhomCoChinh': 'Vai',
      'soHiep': 3,
      'soLan': 10,
      'nghiGiay': 60,
    },
    {
      'maBaiTap': 2,
      'tenBaiTap': 'Hít đất',
      'nhomCoChinh': 'Ngực',
      'soHiep': 3,
      'soLan': 12,
      'nghiGiay': 60,
    },
  ];
  Object body;
  switch (request.url.path) {
    case '/api/auth/login':
      body = {'accessToken': 'visual-only'};
    case '/api/member/me':
      body = {
        'memberId': 128,
        'fullName': 'Hội viên mẫu',
        'phoneNumber': '0900000000',
        'joinedDate': date(today),
        'status': 'HoatDong',
        'hasActiveBiometricConsent': false,
        'hasActiveFaceData': false,
      };
    case '/api/member/subscriptions/current':
      body = {
        'registrationId': 1,
        'packageName': 'Gói 3 tháng',
        'startDate': date(today.subtract(const Duration(days: 37))),
        'endDate': date(today.add(const Duration(days: 53))),
        'totalAmount': 1800000,
        'registrationStatus': 'HieuLuc',
      };
    case '/api/member/check-ins':
      body = [
        {
          'registrationId': 1,
          'checkedInAt': date(today.subtract(const Duration(hours: 6))),
          'method': 'QR',
          'status': 'ThanhCong',
        },
      ];
    case '/api/member/payments':
    case '/api/member/subscriptions':
      body = [];
    case '/api/member/training-plans/current':
      body = {
        'maKeHoach': 1,
        'tenKeHoach': 'Ngực và vai',
        'ngayBatDau': date(today),
        'ngayKetThuc': date(today.add(const Duration(days: 30))),
        'baiTap': [
          for (var i = 0; i < planExercises.length; i++)
            {
              ...planExercises[i],
              'thuTrongTuan': today.weekday,
              'thuTu': i + 1,
            },
        ],
      };
    case '/api/member/training-sessions':
      body = [
        for (var i = 0; i < 3; i++)
          {
            'maBuoiTap': i + 1,
            'maKeHoach': 1,
            'ngayTap': date(today.add(Duration(days: i * 2))),
            'thoiLuongPhut': 45,
            'trangThai': 'DaLenLich',
          },
      ];
    case '/api/member/exercises':
      body = exercises;
    default:
      if (request.url.path.endsWith('/analyses')) {
        body = [
          {
            'maPhanTich': 1,
            'maBaiTap': 1,
            'soLanDemDuoc': 10,
            'doTinCay': 0.86,
            'ngayPhanTich': date(today),
            'phienBanMoHinh': 'visual-fixture',
            'nhanXet': 'Lưng giữ thẳng, xuống chưa đủ sâu ở các lần cuối.',
          },
        ];
      } else {
        return http.Response('[]', 200);
      }
  }
  return http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    200,
    headers: {'content-type': 'application/json'},
  );
}
