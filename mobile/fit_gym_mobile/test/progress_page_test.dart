import 'dart:convert';

import 'package:fit_gym_mobile/core/network/api_client.dart';
import 'package:fit_gym_mobile/core/ui/body_figure.dart';
import 'package:fit_gym_mobile/core/ui/fit_theme.dart';
import 'package:fit_gym_mobile/core/ui/fit_tokens.dart';
import 'package:fit_gym_mobile/core/ui/muscle_groups.dart';
import 'package:fit_gym_mobile/features/member/exercises_page.dart';
import 'package:fit_gym_mobile/features/member/progress_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response _json(Object body) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), 200);

Future<ApiClient> _api({bool emptyHistory = false}) async {
  final api = ApiClient(
    client: MockClient((request) async {
      switch (request.url.path) {
        case '/api/auth/login':
          return http.Response('{"accessToken":"t"}', 200);
        case '/api/member/progress':
          return _json({
            'period': 'week',
            'completed': 2,
            'target': 3,
            'weeks': [],
          });
        case '/api/member/progress/summary':
          return _json({
            'weeks': [
              {'weekStart': '2026-11-16', 'sessions': 1, 'volumeKg': 400},
              {'weekStart': '2026-11-23', 'sessions': 2, 'volumeKg': 920},
            ],
            'records': [
              {
                'exerciseId': 1,
                'name': 'Squat',
                'measure': 'SoLan',
                'bestWeightKg': 50,
                'bestReps': 5,
                'date': '2026-11-25',
              },
              {
                'exerciseId': 2,
                'name': 'Plank',
                'measure': 'ThoiGian',
                'bestSeconds': 45,
                'date': '2026-11-24',
              },
              {
                'exerciseId': 3,
                'name': 'Push-up',
                'measure': 'SoLan',
                'bestReps': 12,
                'date': '2026-11-23',
              },
            ],
          });
        case '/api/member/muscle-activity':
          return _json([
            {'group': 'Đùi trước', 'sets': 5, 'state': 'VuaTap'},
            {'group': 'Lưng', 'sets': 2, 'state': 'DangHoiPhuc'},
            {'group': 'Ngực', 'sets': 0, 'state': 'SanSang'},
          ]);
        case '/api/member/body-metrics':
          return _json([
            {'date': '2026-11-01T00:00:00', 'heightCm': 170, 'weightKg': 69.5},
            {'date': '2026-12-01T00:00:00', 'heightCm': 170, 'weightKg': 68},
          ]);
        case '/api/member/onboarding':
          return _json({
            'hasProfile': true,
            'heightCm': 170,
            'weightKg': 68,
            'targetWeightKg': 72,
            'focusGroups': [],
            'missing': [],
          });
        case '/api/member/exercises/1':
          return _json({
            'maBaiTap': 1,
            'tenBaiTap': 'Squat',
            'nhomCoChinh': 'Đùi trước',
            'hoTroAI': true,
            'loaiDoLuong': 'SoLan',
            'coTa': true,
          });
        case '/api/member/exercises/1/history':
          return _json(
            emptyHistory
                ? []
                : [
                    {
                      'sessionId': 3,
                      'date': '2026-11-23T00:00:00',
                      'sets': 2,
                      'bestWeightKg': 40,
                      'bestReps': 10,
                      'volumeKg': 720,
                    },
                    {
                      'sessionId': 5,
                      'date': '2026-11-25T00:00:00',
                      'sets': 1,
                      'bestWeightKg': 50,
                      'bestReps': 5,
                      'volumeKg': 250,
                    },
                  ],
          );
      }
      return http.Response('not found', 404);
    }),
  );
  await api.login('m', 'p');
  return api;
}

Future<void> _pump(WidgetTester tester, Widget child, {double width = 393}) {
  tester.view.physicalSize = Size(width, 852);
  tester.view.devicePixelRatio = 1;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  return tester.pumpWidget(
    MaterialApp(
      theme: buildFitTheme(),
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  testWidgets('progress shows volume, records and recovery', (tester) async {
    await _pump(tester, ProgressPage(apiClient: await _api()));
    await tester.pumpAndSettle();
    expect(find.text('2/3'), findsOneWidget);
    expect(find.text('1.320 kg'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Vừa tập'), 200);
    final fills = tester
        .widgetList<BodyFigure>(find.byType(BodyFigure))
        .map((x) => x.fills)
        .first;
    expect(fills[MuscleGroup.quads], FitColors.plateRed);
    expect(fills[MuscleGroup.back], FitColors.plateYellow);
    expect(fills[MuscleGroup.chest], FitColors.plateGreen);
    await tester.scrollUntilVisible(find.text('12 lần'), 200);
    expect(find.text('50 kg'), findsOneWidget);
    expect(find.text('45 giây'), findsOneWidget);
  });

  testWidgets('progress shows weight over time and logs today', (tester) async {
    await _pump(tester, ProgressPage(apiClient: await _api()));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Ghi cân nặng hôm nay'), 200);
    expect(find.text('68 kg'), findsOneWidget);
    expect(find.textContaining('−1,5 kg so với 01/11'), findsOneWidget);
    expect(find.textContaining('Mục tiêu 72 kg'), findsOneWidget);
    await tester.tap(find.text('Ghi cân nặng hôm nay'));
    await tester.pumpAndSettle();
    expect(find.text('Cân nặng hiện tại?'), findsOneWidget);
  });

  testWidgets('progress fits a 360 px window', (tester) async {
    await _pump(tester, ProgressPage(apiClient: await _api()), width: 360);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('exercise detail shows the member history', (tester) async {
    await _pump(tester, ExerciseDetailPage(apiClient: await _api(), id: 1));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Lịch sử của bạn'), 200);
    expect(find.textContaining('2 hiệp · tốt nhất 40 kg'), findsOneWidget);
    expect(find.textContaining('1 hiệp · tốt nhất 50 kg'), findsOneWidget);
  });

  testWidgets('exercise detail with no history says so', (tester) async {
    await _pump(
      tester,
      ExerciseDetailPage(apiClient: await _api(emptyHistory: true), id: 1),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Bạn chưa ghi hiệp nào với bài này'),
      200,
    );
  });
}
