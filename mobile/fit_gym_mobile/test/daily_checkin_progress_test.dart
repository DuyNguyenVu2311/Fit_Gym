import 'dart:convert';

import 'package:fit_gym_mobile/core/network/api_client.dart';
import 'package:fit_gym_mobile/core/ui/body_figure.dart';
import 'package:fit_gym_mobile/core/ui/body_map_image.dart';
import 'package:fit_gym_mobile/core/ui/fit_theme.dart';
import 'package:fit_gym_mobile/features/home/home_tab.dart';
import 'package:fit_gym_mobile/features/member/progress_page.dart';
import 'package:fit_gym_mobile/features/member/recovery_sheet.dart';
import 'package:fit_gym_mobile/features/onboarding/onboarding_page.dart';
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
  testWidgets(
    'Daily check-in sheet has health, mood, 10 muscle groups and defer button',
    (tester) async {
      var deferred = 0;
      final api = ApiClient(
        client: MockClient((request) async {
          if (request.url.path == '/api/auth/login') {
            return _json({'accessToken': 't'});
          }
          if (request.url.path == '/api/member/daily-checkin/defer') {
            deferred++;
            return http.Response('', 204);
          }
          return _json({});
        }),
      );
      await api.login('0909000369', 'secret');

      await tester.pumpWidget(
        MaterialApp(
          theme: buildFitTheme(),
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => showRecoverySheet(context, api),
                child: const Text('Mở'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Mở'));
      await tester.pumpAndSettle();

      expect(find.text('Khỏe'), findsOneWidget);
      expect(find.text('Mệt'), findsOneWidget);
      expect(find.text('Ốm'), findsOneWidget);
      expect(find.text('Tâm trạng'), findsOneWidget);
      expect(find.byKey(const ValueKey('recovery-weight')), findsOneWidget);
      expect(find.text('Ngực'), findsOneWidget);
      expect(find.text('Bắp chân'), findsOneWidget);

      await tester.ensureVisible(find.byKey(const ValueKey('recovery-defer')));
      await tester.tap(find.byKey(const ValueKey('recovery-defer')));
      await tester.pumpAndSettle();
      expect(deferred, 1);
    },
  );

  testWidgets(
    'Energy, mood and soreness are sliders; sore muscles are picked only when sore',
    (tester) async {
      Map<String, dynamic>? saved;
      final api = ApiClient(
        client: MockClient((request) async {
          if (request.url.path == '/api/auth/login') {
            return _json({'accessToken': 't'});
          }
          if (request.url.path == '/api/member/recovery-checkins') {
            saved = jsonDecode(request.body) as Map<String, dynamic>;
            return _json({'trainLighter': false, 'reasons': <String>[]});
          }
          return _json({});
        }),
      );
      await api.login('0909000369', 'secret');
      await tester.binding.setSurfaceSize(const Size(393, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          theme: buildFitTheme(),
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => showRecoverySheet(context, api),
                child: const Text('Mở'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Mở'));
      await tester.pumpAndSettle();

      for (final key in [
        'recovery-energy',
        'recovery-mood',
        'recovery-soreness',
      ]) {
        expect(find.byKey(Key(key)), findsOneWidget, reason: key);
        expect(tester.widget(find.byKey(Key(key))), isA<Slider>(), reason: key);
      }
      expect(find.byKey(const Key('recovery-energy-3')), findsNothing);
      // Bong bóng giá trị đè lên nhãn ở góc phải; số to đã đủ.
      for (final key in [
        'recovery-energy',
        'recovery-mood',
        'recovery-soreness',
      ]) {
        expect(
          tester.widget<Slider>(find.byKey(Key(key))).label,
          isNull,
          reason: key,
        );
      }
      final sleep = tester.widget<Slider>(
        find.byKey(const Key('recovery-sleep')),
      );
      expect(sleep.semanticFormatterCallback?.call(7), 'Giờ ngủ: 7 giờ');

      // Không đau: không hỏi nhóm cơ.
      await tester.drag(
        find.byKey(const Key('recovery-soreness')),
        const Offset(-600, 0),
      );
      await tester.pumpAndSettle();
      expect(find.text('Ngực'), findsNothing);

      // Rất đau: chọn chỗ đau, mức của nhóm cơ theo thanh Đau cơ.
      await tester.drag(
        find.byKey(const Key('recovery-soreness')),
        const Offset(600, 0),
      );
      await tester.pumpAndSettle();
      final next = find.byKey(const ValueKey('recovery-muscle-back'));
      final nextBefore = tester.getTopLeft(next);
      await tester.tap(find.byKey(const ValueKey('recovery-muscle-chest')));
      await tester.pumpAndSettle();
      // Chọn một chip không được đẩy các chip sau sang chỗ khác (bấm nhầm).
      expect(tester.getTopLeft(next), nextBefore);
      await tester.ensureVisible(find.byKey(const Key('recovery-save')));
      await tester.tap(find.byKey(const Key('recovery-save')));
      await tester.pumpAndSettle();

      expect(saved?['soreness'], 5);
      expect(saved?['muscleSoreness'], [
        {'group': 'Ngực', 'level': 5},
      ]);
    },
  );

  testWidgets(
    'HomeTab auto-prompts daily check-in once and shows reminder card',
    (tester) async {
      final today = DateTime.now().toIso8601String().substring(0, 10);
      final api = ApiClient(
        client: MockClient((request) async {
          switch (request.url.path) {
            case '/api/auth/login':
              return _json({'accessToken': 't'});
            case '/api/member/me':
              return _json({
                'memberId': 1,
                'fullName': 'Nguyễn Văn A',
                'phoneNumber': '0909000369',
                'joinedDate': '${today}T00:00:00',
                'status': 'HoatDong',
                'hasActiveBiometricConsent': false,
                'hasActiveFaceData': false,
              });
            case '/api/member/subscriptions/current':
              return http.Response('', 204);
            case '/api/member/payments':
            case '/api/member/check-ins':
            case '/api/member/subscriptions':
            case '/api/member/training-sessions':
            case '/api/member/packages':
              return _json([]);
            case '/api/member/training-plans/current':
            case '/api/member/progress/insights':
              return http.Response('', 204);
            case '/api/member/daily-checkin/today':
              return _json({
                'date': today,
                'checkedIn': false,
                'deferredToday': false,
                'shouldPrompt': true,
                'checkIn': null,
                'advice': null,
              });
            case '/api/member/daily-checkin/defer':
              return http.Response('', 204);
          }
          return http.Response('', 204);
        }),
      );
      await api.login('0909000369', 'secret');

      await tester.pumpWidget(
        MaterialApp(
          theme: buildFitTheme(),
          home: Scaffold(
            body: HomeTab(apiClient: api, onOpenSchedule: () {}),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('recovery-defer')), findsOneWidget);
      await tester.ensureVisible(find.byKey(const ValueKey('recovery-defer')));
      await tester.tap(find.byKey(const ValueKey('recovery-defer')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('home-daily-checkin-card')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Closing the auto-opened daily check-in sheet with Back defers it for today',
    (tester) async {
      var deferred = 0;
      final today = DateTime.now().toIso8601String().substring(0, 10);
      final api = ApiClient(
        client: MockClient((request) async {
          switch (request.url.path) {
            case '/api/auth/login':
              return _json({'accessToken': 't'});
            case '/api/member/me':
              return _json({
                'memberId': 1,
                'fullName': 'Nguyễn Văn A',
                'phoneNumber': '0909000369',
                'joinedDate': '${today}T00:00:00',
                'status': 'HoatDong',
                'hasActiveBiometricConsent': false,
                'hasActiveFaceData': false,
              });
            case '/api/member/subscriptions/current':
              return http.Response('', 204);
            case '/api/member/payments':
            case '/api/member/check-ins':
            case '/api/member/subscriptions':
            case '/api/member/training-sessions':
            case '/api/member/packages':
              return _json([]);
            case '/api/member/training-plans/current':
            case '/api/member/progress/insights':
              return http.Response('', 204);
            case '/api/member/daily-checkin/today':
              return _json({
                'date': today,
                'checkedIn': false,
                'deferredToday': false,
                'shouldPrompt': true,
                'checkIn': null,
                'advice': null,
              });
            case '/api/member/daily-checkin/defer':
              deferred++;
              return http.Response('', 204);
          }
          return http.Response('', 204);
        }),
      );
      await api.login('0909000369', 'secret');

      await tester.pumpWidget(
        MaterialApp(
          theme: buildFitTheme(),
          home: Scaffold(
            body: HomeTab(apiClient: api, onOpenSchedule: () {}),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('recovery-defer')), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('recovery-defer')), findsNothing);
      expect(deferred, 1);
    },
  );

  testWidgets(
    'ProgressPage renders 4 blocks and OnboardingPage uses BodyMapImage',
    (tester) async {
      final api = ApiClient(
        client: MockClient((request) async {
          switch (request.url.path) {
            case '/api/auth/login':
              return _json({'accessToken': 't'});
            case '/api/member/progress':
              return _json({
                'period': 'week',
                'completed': 1,
                'target': 4,
                'weeks': [],
              });
            case '/api/member/progress/summary':
              return _json({'weeks': [], 'records': []});
            case '/api/member/progress/insights':
              return _json({
                'muscleSets': [],
                'aiFaults': [],
                'weight': [],
                'recovery': null,
                'comparison': {
                  'currentFrom': '2026-12-14',
                  'currentTo': '2026-12-20',
                  'previousFrom': '2026-12-07',
                  'previousTo': '2026-12-13',
                  'sessions': {
                    'current': 2,
                    'previous': 0,
                    'delta': 2,
                    'percentChange': null,
                    'hasEnoughData': false,
                    'label': 'Chưa đủ dữ liệu',
                  },
                  'volumeKg': {
                    'current': 1200,
                    'previous': 1000,
                    'delta': 200,
                    'percentChange': 20.0,
                    'hasEnoughData': true,
                    'label': '+20.0%',
                  },
                  'weightKg': {
                    'current': null,
                    'previous': null,
                    'delta': null,
                    'percentChange': null,
                    'hasEnoughData': false,
                    'label': 'Chưa đủ dữ liệu',
                  },
                },
                'adherence': {
                  'hasActivePlan': true,
                  'planName': 'Kế hoạch Tăng cơ',
                  'overallPercent': 25.0,
                  'completedSessions': 2,
                  'plannedSessions': 8,
                  'canLapKeHoachMoi': true,
                  'weeks': [
                    {
                      'weekStart': '2026-11-30',
                      'planned': 4,
                      'completed': 1,
                      'percent': 25.0,
                      'skippedDueToFreeze': false,
                    },
                    {
                      'weekStart': '2026-12-07',
                      'planned': 4,
                      'completed': 1,
                      'percent': 25.0,
                      'skippedDueToFreeze': false,
                    },
                  ],
                },
                'advice': {
                  'reduceLoad': true,
                  'shouldRest': true,
                  'message': 'Hôm nay nên nghỉ ngơi.',
                  'affectedGroups': ['Đùi trước'],
                },
                'muscleRecovery': [
                  {
                    'group': 'Đùi trước',
                    'sets': 6,
                    'state': 'VuaTap',
                    'secondaryOnly': false,
                    'sorenessLevel': 4,
                    'shouldRest': true,
                  },
                ],
              });
            case '/api/member/muscle-activity':
              return _json([]);
            case '/api/member/body-metrics':
              return _json([]);
            case '/api/member/onboarding':
              return _json({
                'hasProfile': true,
                'focusGroups': ['Ngực'],
                'missing': [],
              });
          }
          return http.Response('', 204);
        }),
      );
      await api.login('0909000369', 'secret');

      await tester.pumpWidget(
        MaterialApp(
          theme: buildFitTheme(),
          home: Scaffold(body: ProgressPage(apiClient: api)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('7 ngày gần nhất so với 7 ngày trước'), findsOneWidget);
      expect(find.text('Chưa đủ dữ liệu'), findsWidgets);
      for (final heading in ['Bám kế hoạch', 'Lập kế hoạch mới']) {
        await tester.scrollUntilVisible(find.text(heading), 200);
        await tester.pumpAndSettle();
        expect(find.text(heading), findsOneWidget);
      }
      await tester.scrollUntilVisible(find.text('Hồi phục nhóm cơ'), 200);
      expect(find.text('Hồi phục nhóm cơ'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Trước'), 200);
      await tester.pumpAndSettle();
      expect(find.text('Cần nghỉ ngơi (< 48h)'), findsAtLeastNWidgets(1));
      expect(find.text('Đang hồi phục (48–96h)'), findsAtLeastNWidgets(1));
      expect(find.text('Sẵn sàng tập (> 96h)'), findsAtLeastNWidgets(1));
      expect(find.byType(BodyMapImage), findsWidgets);
      expect(find.byType(BodyFigure), findsNothing);
      await tester.scrollUntilVisible(
        find.text('Kỷ lục và lỗi động tác AI'),
        200,
      );
      expect(find.text('Kỷ lục và lỗi động tác AI'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          theme: buildFitTheme(),
          home: OnboardingPage(apiClient: api, steps: const ['focusGroups']),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(BodyMapImage), findsNWidgets(2));
      expect(find.byType(BodyFigure), findsNothing);
    },
  );
}
