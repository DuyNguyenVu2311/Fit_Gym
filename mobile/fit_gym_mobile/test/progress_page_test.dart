import 'dart:convert';

import 'package:fit_gym_mobile/core/network/api_client.dart';
import 'package:fit_gym_mobile/core/ui/body_figure.dart';
import 'package:fit_gym_mobile/core/ui/body_map_image.dart';
import 'package:fit_gym_mobile/core/ui/fit_art.dart';
import 'package:fit_gym_mobile/core/ui/fit_theme.dart';
import 'package:fit_gym_mobile/core/ui/fit_tokens.dart';
import 'package:fit_gym_mobile/core/ui/fit_widgets.dart';
import 'package:fit_gym_mobile/core/ui/muscle_groups.dart';
import 'package:fit_gym_mobile/features/member/progress_page.dart';
import 'package:fit_gym_mobile/features/workout/workout_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/cut_text.dart';

http.Response _json(Object body) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), 200);

Future<ApiClient> _api({
  bool emptyHistory = false,
  bool bodyweightOnly = false,
  Set<String> failing = const {},
  int target = 3,
  List<Object?>? saved,
  http.Response? planProgressResponse,
}) async {
  final api = ApiClient(
    client: MockClient((request) async {
      if (failing.contains(request.url.path)) {
        return http.Response('{"message":"lỗi máy chủ"}', 500);
      }
      switch (request.url.path) {
        case '/api/auth/login':
          return http.Response('{"accessToken":"t"}', 200);
        case '/api/member/progress':
          return _json({
            'period': 'week',
            'completed': 2,
            'target': target,
            'weeks': [],
          });
        case '/api/member/progress/summary':
          return _json({
            'weeks': [
              {
                'weekStart': '2026-11-16',
                'sessions': 3,
                'volumeKg': 400,
                'reps': 30,
              },
              {
                'weekStart': '2026-11-23',
                'sessions': 2,
                'volumeKg': 920,
                'reps': 0,
              },
            ],
            'records': [
              if (!bodyweightOnly)
                {
                  'exerciseId': 1,
                  'name': 'Squat',
                  'bestWeightKg': 50,
                  'bestReps': 5,
                  'estimated1RmKg': 58.3,
                  'heaviestKg': 50,
                  'bestSetVolumeKg': 400,
                  'mostReps': 10,
                  'date': '2026-11-25',
                },
              {
                'exerciseId': 3,
                'name': 'Push-up',
                'bestReps': 12,
                'heaviestKg': null,
                'bestSetVolumeKg': null,
                'mostReps': 12,
                // Set this week, so it carries the "Mới" badge.
                'date': DateTime.now().toIso8601String().substring(0, 10),
              },
            ],
          });
        case '/api/member/progress/plan':
          return planProgressResponse ?? http.Response('', 204);
        case '/api/member/progress/insights':
          return _json({
            'comparison': {
              'currentFrom': '2026-11-23',
              'currentTo': '2026-11-29',
              'previousFrom': '2026-11-16',
              'previousTo': '2026-11-22',
              'sessions': {
                'current': 2,
                'previous': 3,
                'delta': -1,
                'percentChange': -33.3,
                'hasEnoughData': true,
                'label': '−1 buổi',
              },
              'volumeKg': {
                'current': 920,
                'previous': 400,
                'delta': 520,
                'percentChange': 130,
                'hasEnoughData': true,
                'label': '+130%',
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
            'muscleSets': [
              {'group': 'Đùi trước', 'thisWeek': 5, 'lastWeek': 5},
              {'group': 'Lưng', 'thisWeek': 2, 'lastWeek': 3},
            ],
            'aiFaults': [
              {
                'weekStart': '2026-12-14',
                'code': 'knee_valgus',
                'name': 'Gối đổ vào trong',
                'reps': 2,
              },
            ],
            'weight': [
              {'date': '2026-11-01', 'kg': 69.5, 'trendKg': 69.5},
              {'date': '2026-12-01', 'kg': 68, 'trendKg': 68},
            ],
            'recovery': {
              'date': DateTime.now().toIso8601String(),
              'sleepHours': 7,
              'energy': 4,
              'soreness': 1,
            },
          });
        case '/api/member/muscle-activity':
          return _json([
            {'group': 'Đùi trước', 'sets': 5, 'state': 'VuaTap'},
            {'group': 'Lưng', 'sets': 2, 'state': 'DangHoiPhuc'},
            {'group': 'Ngực', 'sets': 0, 'state': 'SanSang'},
            // Sent by the server since recovery wave 1; must not crash the tab.
            {
              'group': 'Mông',
              'sets': 0,
              'state': 'ChuaTap',
              'secondaryOnly': false,
            },
          ]);
        case '/api/member/body-metrics':
          return _json([
            {'date': '2026-11-01T00:00:00', 'heightCm': 170, 'weightKg': 69.5},
            {'date': '2026-12-01T00:00:00', 'heightCm': 170, 'weightKg': 68},
          ]);
        case '/api/member/onboarding':
          if (request.method == 'PUT') saved?.add(jsonDecode(request.body));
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
                    {
                      'sessionId': 7,
                      'date': '2026-11-27T00:00:00',
                      'sets': 1,
                      'bestWeightKg': 0,
                      'bestReps': 20,
                      'volumeKg': 0,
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

Future<void> _expandEightWeeks(WidgetTester tester) async {
  final toggle = find.byKey(const ValueKey('toggle-8-weeks'));
  await tester.scrollUntilVisible(toggle, 200);
  await tester.ensureVisible(toggle);
  await tester.pumpAndSettle();
  await tester.tap(toggle);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);
  testWidgets('progress has exactly 4 FitSectionTitle blocks in order', (
    tester,
  ) async {
    await _pump(
      tester,
      ProgressPage(
        apiClient: await _api(
          planProgressResponse: _json({
            'planName': 'Kế hoạch tăng cơ',
            'weekIndex': 4,
            'totalWeeks': 8,
            'endDate': '2027-01-12T00:00:00',
            'thisWeek': {'planned': 3, 'completed': 2, 'missed': 1},
            'sessionsLeft': 5,
            'last4Weeks': {
              'checkInDays': 12,
              'trainedDays': 9,
              'checkInWithoutTraining': 3,
            },
          }),
        ),
      ),
    );
    tester.view.physicalSize = const Size(393, 12000);
    await tester.pumpAndSettle();
    final titles = tester
        .widgetList<FitSectionTitle>(find.byType(FitSectionTitle))
        .map((w) => w.title)
        .toList();
    expect(titles, [
      '7 ngày gần nhất so với 7 ngày trước',
      'Bám kế hoạch',
      'Hồi phục nhóm cơ',
      'Kỷ lục và lỗi động tác AI',
    ]);
  });

  testWidgets('progress shows each section once', (tester) async {
    await _pump(tester, ProgressPage(apiClient: await _api()));
    tester.view.physicalSize = const Size(393, 12000); // tall enough to build every section
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('toggle-8-weeks')));
    await tester.tap(find.byKey(const ValueKey('toggle-muscle-sets')));
    await tester.pumpAndSettle();
    for (final t in ['Sets theo nhóm cơ', 'Tập đều', '8 tuần gần nhất']) {
      expect(find.text(t, skipOffstage: false), findsOneWidget, reason: t);
    }
  });

  testWidgets('progress keeps four blocks without the old week card', (
    tester,
  ) async {
    await _pump(tester, ProgressPage(apiClient: await _api()));
    await tester.pumpAndSettle();
    expect(find.text('Tuần này so với tuần trước'), findsNothing);
    expect(find.byKey(const ValueKey('this-week')), findsNothing);
  });

  testWidgets('progress shows consistency, week change, records and recovery', (
    tester,
  ) async {
    await _pump(tester, ProgressPage(apiClient: await _api()));
    await tester.pumpAndSettle();
    final comparison = find.byKey(const ValueKey('progress-7day-comparison'));
    for (final text in ['2 buổi', '−1 buổi', '920 kg', '+130%']) {
      expect(
        find.descendant(of: comparison, matching: find.text(text)),
        findsOneWidget,
        reason: text,
      );
    }
    await _expandEightWeeks(tester);
    final consistency = find.byKey(const ValueKey('consistency'));
    await tester.scrollUntilVisible(consistency, 200);
    // Last week reached 3, this week (2) is still open: a streak of 1.
    expect(
      find.descendant(of: consistency, matching: find.text('1')),
      findsOneWidget,
    );

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('recovery')),
      200,
    );
    final maps = tester.widgetList<BodyMapImage>(find.byType(BodyMapImage));
    expect(maps.map((x) => x.side), [BodySide.front, BodySide.back]);
    final fills = maps.first.fills;
    expect(fills[MuscleGroup.quads], const Color(0xFFDC2626));
    expect(fills[MuscleGroup.back], const Color(0xFFF59E0B));
    expect(fills[MuscleGroup.chest], const Color(0xFF0284C7));
    expect(fills.containsKey(MuscleGroup.glutes), isFalse);
    expect(find.text('Chưa ghi nhận'), findsOneWidget);
    expect(find.text('Mông'), findsOneWidget);

    // Records sit below the recovery card.
    final list = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('Kỷ lục cá nhân'),
      200,
      scrollable: list,
    );
    await tester.scrollUntilVisible(find.text('Squat'), 200, scrollable: list);
    await tester.ensureVisible(find.text('Squat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Squat'));
    await tester.pumpAndSettle();
    for (final label in ['Nặng nhất', '1RM ước tính', 'Hiệp nhiều kg nhất']) {
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text(label),
        ),
        findsOneWidget,
        reason: label,
      );
    }
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('50 kg'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('58,3 kg'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('400 kg'),
      ),
      findsOneWidget,
    );

    // Close the record sheet by tapping its barrier.
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Push-up'),
      200,
      scrollable: list,
    );
    await tester.ensureVisible(find.text('Push-up'));
    await tester.pumpAndSettle();
    expect(find.text('12 Reps'), findsOneWidget);
    expect(find.text('Mới'), findsOneWidget);
    await tester.tap(find.text('Push-up'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Nhiều Reps nhất'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('12 Reps'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('bodyweight PR shows only the most reps', (tester) async {
    await _pump(
      tester,
      ProgressPage(apiClient: await _api(bodyweightOnly: true)),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Push-up'), 200);
    await tester.ensureVisible(find.text('Push-up'));
    await tester.pumpAndSettle();
    expect(find.text('12 Reps'), findsOneWidget);
    await tester.tap(find.text('Push-up'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Nhiều Reps nhất'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('12 Reps'),
      ),
      findsOneWidget,
    );
    for (final label in ['Nặng nhất', '1RM ước tính', 'Hiệp nhiều kg nhất']) {
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text(label),
        ),
        findsNothing,
        reason: label,
      );
    }
  });

  testWidgets('the chart switches between kg and reps', (tester) async {
    await _pump(tester, ProgressPage(apiClient: await _api()));
    await tester.pumpAndSettle();
    await _expandEightWeeks(tester);
    await tester.scrollUntilVisible(
      find.text('Khối lượng nâng theo tuần (kg) · tổng kg × số lần'),
      200,
    );
    final chip = find.widgetWithText(ChoiceChip, 'Số lần không tạ');
    await tester.ensureVisible(chip);
    await tester.pumpAndSettle();
    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(find.text('Số lần không tạ theo tuần (lần)'), findsOneWidget);
  });

  test('a week streak stops at a missed week but waits on the current one', () {
    WeekVolume w(int sessions) => WeekVolume(DateTime(2026), sessions, 0);
    expect(weekStreak([w(3), w(1), w(3), w(4), w(2)], 3), 2);
    expect(weekStreak([w(3), w(1), w(3), w(4), w(3)], 3), 3);
    expect(weekStreak([w(3), w(3)], 0), 0);
    expect(weekStreak([w(0), w(0)], 3), 0);
  });

  testWidgets('progress shows weight over time and logs today', (tester) async {
    final saved = <Object?>[];
    await _pump(tester, ProgressPage(apiClient: await _api(saved: saved)));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Ghi cân nặng hôm nay'), 200);
    expect(find.text('68 kg'), findsOneWidget);
    expect(find.textContaining('−1,5 kg so với 01/11'), findsOneWidget);
    expect(find.textContaining('Mục tiêu 72 kg, còn 4 kg'), findsOneWidget);
    await tester.ensureVisible(find.text('Ghi cân nặng hôm nay'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ghi cân nặng hôm nay'));
    await tester.pumpAndSettle();
    expect(find.text('Cân nặng hôm nay'), findsOneWidget);
    final field = find.byKey(const ValueKey('weight-field'));
    await tester.enterText(field, 'NaN');
    await tester.tap(find.text('Lưu'));
    await tester.pump();
    expect(find.text('Nhập cân nặng từ 20 đến 300 kg'), findsOneWidget);
    await tester.enterText(field, '5');
    await tester.tap(find.text('Lưu'));
    await tester.pump();
    expect(find.text('Nhập cân nặng từ 20 đến 300 kg'), findsOneWidget);
    expect(saved, isEmpty);
    await tester.enterText(field, '67,5');
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(find.text('Cân nặng hôm nay'), findsNothing);
    expect(saved, [
      {'weightKg': 67.5},
    ]);
  });

  testWidgets('the dial follows the weight being typed, within its range', (
    tester,
  ) async {
    await _pump(tester, ProgressPage(apiClient: await _api()));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Ghi cân nặng hôm nay'), 200);
    await tester.ensureVisible(find.text('Ghi cân nặng hôm nay'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ghi cân nặng hôm nay'));
    await tester.pumpAndSettle();
    double dial() => tester.widget<FitArt>(find.byType(FitArt)).value;
    final field = find.byKey(const ValueKey('weight-field'));
    expect(dial(), 68);
    await tester.enterText(field, '70,5');
    await tester.pumpAndSettle();
    expect(dial(), 70.5);
    // Half-typed or impossible numbers leave the needle on the last weight.
    await tester.enterText(field, '7');
    await tester.pumpAndSettle();
    expect(dial(), 68);
  });

  testWidgets('a failing recovery call only hides the recovery card', (
    tester,
  ) async {
    await _pump(
      tester,
      ProgressPage(
        apiClient: await _api(failing: {'/api/member/muscle-activity'}),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('2 buổi'), findsOneWidget);
    expect(find.text('Hồi phục nhóm cơ'), findsNothing);
    await tester.scrollUntilVisible(find.text('Squat'), 200);
    expect(find.text('Squat'), findsOneWidget);
  });

  testWidgets(
    'without a weekly target it shows the count and offers to set one',
    (tester) async {
      await _pump(tester, ProgressPage(apiClient: await _api(target: 0)));
      await tester.pumpAndSettle();
      expect(find.text('2/0'), findsNothing);
      await _expandEightWeeks(tester);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('consistency')),
        200,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('consistency')),
          matching: find.text('2'),
        ),
        // The plain count and this week's cell under the grid.
        findsNWidgets(2),
      );
      expect(find.text('tuần liên tiếp đạt'), findsNothing);
      await tester.ensureVisible(find.text('Đặt mục tiêu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Đặt mục tiêu'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('days-3')), findsOneWidget);
    },
  );

  testWidgets('the weight card stays when the questionnaire fails to load', (
    tester,
  ) async {
    await _pump(
      tester,
      ProgressPage(apiClient: await _api(failing: {'/api/member/onboarding'})),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Ghi cân nặng hôm nay'), 200);
    expect(find.text('68 kg'), findsOneWidget);
    expect(find.textContaining('Mục tiêu'), findsNothing);
  });

  testWidgets('the current week is accented and a bar tap tells its numbers', (
    tester,
  ) async {
    await _pump(tester, ProgressPage(apiClient: await _api()));
    await tester.pumpAndSettle();
    await _expandEightWeeks(tester);
    // Newer cards push the 8-week chart below the lazily built part of the list.
    await tester.scrollUntilVisible(
      find.text('8 tuần gần nhất'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    // The title can be built at the cache edge before the bars are.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(Tooltip).last);
    await tester.pumpAndSettle();
    final colors = [
      for (final c in tester.widgetList<Container>(
        find.descendant(
          of: find.byType(Tooltip),
          matching: find.byType(Container),
        ),
      ))
        if (c.decoration case BoxDecoration(:final color?)) color,
    ];
    expect(colors, [FitColors.t1, FitColors.accent]);
    await tester.ensureVisible(find.byType(Tooltip).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Tooltip).last);
    await tester.pumpAndSettle();
    expect(find.text('Tuần này: 2 buổi, 920 kg'), findsOneWidget);
  });

  testWidgets('progress fits a 360 px window', (tester) async {
    await _pump(tester, ProgressPage(apiClient: await _api()), width: 360);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('progress fits a 360 px window at 1.5× text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _pump(tester, ProgressPage(apiClient: await _api()), width: 360);
    await tester.pumpAndSettle();
    for (var i = 0; i < 8; i++) {
      await tester.drag(find.byType(ListView), const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('plan progress shows this week and the last four weeks', (
    tester,
  ) async {
    await _pump(
      tester,
      ProgressPage(
        apiClient: await _api(
          planProgressResponse: _json({
            'planName': 'Kế hoạch tăng cơ',
            'weekIndex': 4,
            'totalWeeks': 8,
            'endDate': '2027-01-12T00:00:00',
            'thisWeek': {'planned': 3, 'completed': 2, 'missed': 1},
            'sessionsLeft': 5,
            'last4Weeks': {
              'checkInDays': 12,
              'trainedDays': 9,
              'checkInWithoutTraining': 3,
            },
          }),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final card = find.byKey(const ValueKey('plan-progress'));
    await tester.scrollUntilVisible(card, 200);
    for (final text in [
      'Kế hoạch tăng cơ',
      'Tuần 4/8',
      'Hoàn thành 2/3 buổi tuần này',
      '1 buổi lỡ',
      'Có thể dời buổi lỡ sang ngày trống trong tuần',
      'Còn 5 buổi · kết thúc 12/01/2027',
      '4 tuần gần nhất',
      'Ngày check-in cửa',
      'Ngày có ghi hiệp',
      'Ngày vào không ghi hiệp',
    ]) {
      expect(
        find.descendant(of: card, matching: find.text(text)),
        findsOneWidget,
        reason: text,
      );
    }
    for (final count in ['12', '9', '3']) {
      expect(
        find.descendant(of: card, matching: find.text(count)),
        findsOneWidget,
        reason: count,
      );
    }
    expect(cutTexts(tester), isEmpty);
  });

  testWidgets('missing plan progress shows the invitation card', (
    tester,
  ) async {
    await _pump(
      tester,
      ProgressPage(
        apiClient: await _api(planProgressResponse: http.Response('', 204)),
      ),
    );
    await tester.pumpAndSettle();
    final card = find.byKey(const ValueKey('plan-progress'));
    await tester.scrollUntilVisible(card, 200);
    expect(
      find.descendant(
        of: card,
        matching: find.text('Áp dụng một kế hoạch để theo dõi tiến độ'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a failed plan progress call hides only its card', (
    tester,
  ) async {
    await _pump(
      tester,
      ProgressPage(
        apiClient: await _api(failing: {'/api/member/progress/plan'}),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('plan-progress')), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('progress-7day-comparison')),
        matching: find.text('2 buổi'),
      ),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(find.text('Squat'), 200);
    expect(find.text('Squat'), findsOneWidget);
  });
}
