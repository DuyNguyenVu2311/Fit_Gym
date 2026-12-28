import 'dart:async';
import 'dart:convert';

import 'package:fit_gym_mobile/core/network/api_client.dart';
import 'package:fit_gym_mobile/core/ui/fit_widgets.dart';
import 'package:fit_gym_mobile/features/member/plan_models.dart';
import 'package:fit_gym_mobile/features/member/plan_preview_page.dart';
import 'package:fit_gym_mobile/features/member/schedule_page.dart';
import 'package:fit_gym_mobile/features/member/progress_page.dart';
import 'package:fit_gym_mobile/features/member/notifications_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  http.Response jsonResponse(Object body) =>
      http.Response.bytes(utf8.encode(jsonEncode(body)), 200);
  testWidgets('approved plan shows today session and completion posts once', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final now = DateTime.now();
    String day(DateTime x) =>
        '${x.year.toString().padLeft(4, '0')}-${x.month.toString().padLeft(2, '0')}-${x.day.toString().padLeft(2, '0')}';
    var logLoads = 0;
    final api = ApiClient(
      client: MockClient((request) async {
        if (request.url.path == '/api/auth/login') {
          return http.Response('{"accessToken":"test"}', 200);
        }
        if (request.url.path == '/api/member/training-plans/current') {
          return jsonResponse({
            'maKeHoach': 1,
            'tenKeHoach': 'Kế hoạch tăng cơ',
            'ngayBatDau': day(now),
            'ngayKetThuc': day(now.add(const Duration(days: 27))),
            'baiTap': [
              {
                'maBaiTap': 8,
                'tenBaiTap': 'Squat',
                'nhomCoChinh': 'Chân',
                'thuTrongTuan': now.weekday,
                'thuTu': 1,
                'soHiep': 2,
                'soLan': 8,
                'nghiGiay': 90,
                'tenBuoi': 'Legs',
              },
            ],
          });
        }
        if (request.url.path == '/api/member/training-sessions') {
          return jsonResponse([
            {
              'maBuoiTap': 3,
              'maKeHoach': 1,
              'ngayTap': day(now),
              'thoiLuongPhut': 60,
              'trangThai': 'DaLenLich',
            },
          ]);
        }
        if (request.url.path == '/api/member/training-sessions/3/log') {
          logLoads++;
          return jsonResponse({
            'sessionId': 3,
            'date': '${day(now)}T00:00:00',
            'status': 'DaLenLich',
            'exercises': [],
          });
        }
        return http.Response('not found', 404);
      }),
    );
    await api.login('member', 'password');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SchedulePage(apiClient: api)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Squat'), findsOneWidget);
    // The template's session name follows the date.
    expect(find.textContaining('· Legs'), findsOneWidget);
    expect(find.text('Đánh dấu hoàn thành'), findsNothing);
    await tester.ensureVisible(find.text('Bắt đầu buổi tập'));
    await tester.pump();
    await tester.tap(find.text('Bắt đầu buổi tập'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(logLoads, 1);
    expect(find.text('Kết thúc buổi tập'), findsOneWidget);
  });

  testWidgets('member suggests, previews and applies a plan', (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final now = DateTime.now();
    String day(DateTime x) =>
        '${x.year.toString().padLeft(4, '0')}-${x.month.toString().padLeft(2, '0')}-${x.day.toString().padLeft(2, '0')}';
    Map<String, Object?> plan(String status) => {
      'maKeHoach': 7,
      'tenKeHoach': 'Kế hoạch Tăng cơ',
      'ngayBatDau': day(now),
      'ngayKetThuc': day(now.add(const Duration(days: 27))),
      'trangThai': status,
      'dieuKienTap': 'Đau gối',
      'baiTap': [
        {
          'maBaiTap': 8,
          'tenBaiTap': 'Squat',
          'nhomCoChinh': 'Chân',
          'thuTrongTuan': now.weekday,
          'thuTu': 1,
          'soHiep': 3,
          'soLan': 12,
          'nghiGiay': 60,
          'tenBuoi': 'Legs',
        },
      ],
    };
    var applied = false;
    var applies = 0;
    final api = ApiClient(
      client: MockClient((request) async {
        switch (request.url.path) {
          case '/api/auth/login':
            return http.Response('{"accessToken":"test"}', 200);
          case '/api/member/training-plans/current':
            return applied
                ? jsonResponse(plan('DangApDung'))
                : http.Response('', 204);
          case '/api/member/training-sessions':
            return jsonResponse(
              applied
                  ? [
                      {
                        'maBuoiTap': 3,
                        'maKeHoach': 7,
                        'ngayTap': day(now),
                        'thoiLuongPhut': 60,
                        'trangThai': 'DaLenLich',
                      },
                    ]
                  : [],
            );
          case '/api/member/training-plans/suggest':
            expect(request.method, 'POST');
            return jsonResponse(plan('DeXuat'));
          case '/api/member/training-plans/7/apply':
            applies++;
            applied = true;
            return jsonResponse(plan('DangApDung'));
        }
        return http.Response('not found', 404);
      }),
    );
    await api.login('member', 'password');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SchedulePage(apiClient: api)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đề xuất kế hoạch'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Squat'), findsOneWidget);
    expect(find.text('Legs · Chân'), findsOneWidget);
    expect(find.textContaining('Đau gối'), findsOneWidget);
    expect(applies, 0);
    await tester.tap(find.text('Áp dụng kế hoạch'));
    await tester.pumpAndSettle();
    expect(applies, 1);
    expect(find.text('Kế hoạch Tăng cơ'), findsOneWidget);
    expect(find.text('Đánh dấu hoàn thành'), findsNothing);
    expect(find.text('Bắt đầu buổi tập'), findsOneWidget);
  });

  testWidgets('rest day opens on the next session', (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final tomorrow = DateUtils.dateOnly(DateTime.now())
        .add(const Duration(days: 1));
    String day(DateTime x) =>
        '${x.year.toString().padLeft(4, '0')}-${x.month.toString().padLeft(2, '0')}-${x.day.toString().padLeft(2, '0')}';
    final api = ApiClient(
      client: MockClient((request) async {
        switch (request.url.path) {
          case '/api/auth/login':
            return http.Response('{"accessToken":"test"}', 200);
          case '/api/member/training-plans/current':
            return jsonResponse({
              'maKeHoach': 1,
              'tenKeHoach': 'Kế hoạch Tăng cơ',
              'ngayBatDau': day(tomorrow),
              'ngayKetThuc': day(tomorrow.add(const Duration(days: 27))),
              'baiTap': [
                {
                  'maBaiTap': 8,
                  'tenBaiTap': 'Squat',
                  'nhomCoChinh': 'Chân',
                  'thuTrongTuan': tomorrow.weekday,
                  'thuTu': 1,
                  'soHiep': 2,
                  'soLan': 12,
                  'nghiGiay': 60,
                },
              ],
            });
          case '/api/member/training-sessions':
            return jsonResponse([
              {
                'maBuoiTap': 3,
                'maKeHoach': 1,
                'ngayTap': '${day(tomorrow)}T00:00:00',
                'thoiLuongPhut': 60,
                'trangThai': 'DaLenLich',
              },
            ]);
        }
        return http.Response('not found', 404);
      }),
    );
    await api.login('member', 'password');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SchedulePage(apiClient: api)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Squat'), findsOneWidget);
  });

  testWidgets('month calendar marks trained days and lists the visit', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final today = DateUtils.dateOnly(DateTime.now());
    String day(DateTime x) =>
        '${x.year.toString().padLeft(4, '0')}-${x.month.toString().padLeft(2, '0')}-${x.day.toString().padLeft(2, '0')}';
    final api = ApiClient(
      client: MockClient((request) async {
        switch (request.url.path) {
          case '/api/auth/login':
            return http.Response('{"accessToken":"test"}', 200);
          case '/api/member/training-plans/current':
            return jsonResponse({
              'maKeHoach': 1,
              'tenKeHoach': 'Kế hoạch Tăng cơ',
              'ngayBatDau': day(today),
              'ngayKetThuc': day(today.add(const Duration(days: 27))),
              'baiTap': [
                {
                  'maBaiTap': 8,
                  'tenBaiTap': 'Squat',
                  'nhomCoChinh': 'Chân',
                  'thuTrongTuan': today.weekday,
                  'thuTu': 1,
                  'soHiep': 2,
                  'soLan': 12,
                  'nghiGiay': 60,
                },
              ],
            });
          case '/api/member/training-sessions':
            return jsonResponse([
              {
                'maBuoiTap': 3,
                'maKeHoach': 1,
                'ngayTap': '${day(today)}T00:00:00',
                'thoiLuongPhut': 60,
                'trangThai': 'HoanThanh',
              },
            ]);
          case '/api/member/check-ins':
            return jsonResponse([
              {
                'registrationId': 1,
                'checkedInAt': '${day(today)}T17:42:00',
                'method': 'KhuonMat',
                'status': 'ThanhCong',
              },
              {
                'registrationId': 1,
                'checkedInAt': '${day(today)}T17:40:00',
                'method': 'KhuonMat',
                'status': 'NhanDienThatBai',
              },
            ]);
        }
        return http.Response('not found', 404);
      }),
    );
    await api.login('member', 'password');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SchedulePage(apiClient: api)),
      ),
    );
    await tester.pumpAndSettle();
    final cell = tester.widget<Container>(
      find.byKey(ValueKey('day-${today.year}-${today.month}-${today.day}')),
    );
    // Today is selected, so it is drawn dark; the stats still count it.
    expect((cell.decoration! as BoxDecoration).color, isNotNull);
    expect(find.text('Ngày có tập'), findsOneWidget);
    expect(find.text('Vào phòng 17:42'), findsOneWidget);
    expect(find.text('Khuôn mặt'), findsOneWidget); // failed scan not listed
    expect(tester.takeException(), isNull);
  });

  test('sessions are writable from their day up to 6 days later', () {
    final today = DateTime(2026, 12, 6, 15);
    expect(sessionOpen(DateTime(2026, 12, 6), today), isTrue);
    expect(sessionOpen(DateTime(2026, 11, 30), today), isTrue);
    expect(sessionOpen(DateTime(2026, 11, 29), today), isFalse);
    expect(sessionOpen(DateTime(2026, 12, 7), today), isFalse);
  });

  testWidgets(
    'an unfinished session shows its progress, seconds and a resume button',
    (tester) async {
      tester.view.physicalSize = const Size(393, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      final today = DateUtils.dateOnly(DateTime.now());
      final tomorrow = today.add(const Duration(days: 1));
      String day(DateTime x) => x.toIso8601String().substring(0, 10);
      final api = ApiClient(
        client: MockClient((request) async {
          switch (request.url.path) {
            case '/api/auth/login':
              return http.Response('{"accessToken":"test"}', 200);
            case '/api/member/training-plans/current':
              return jsonResponse({
                'maKeHoach': 1,
                'tenKeHoach': 'Kế hoạch Tăng cơ',
                'ngayBatDau': day(today),
                'ngayKetThuc': day(today.add(const Duration(days: 27))),
                'baiTap': [
                  for (final w in [today.weekday, tomorrow.weekday]) ...[
                    {
                      'maBaiTap': 8,
                      'tenBaiTap': 'Squat',
                      'nhomCoChinh': 'Đùi trước',
                      'thuTrongTuan': w,
                      'thuTu': 1,
                      'soHiep': 3,
                      'soLan': 8,
                      'nghiGiay': 90,
                    },
                    {
                      'maBaiTap': 9,
                      'tenBaiTap': 'Cable Crunch',
                      'nhomCoChinh': 'Bụng',
                      'thuTrongTuan': w,
                      'thuTu': 2,
                      'soHiep': 2,
                      'soLan': 15,
                      'nghiGiay': 30,
                    },
                  ],
                ],
              });
            case '/api/member/training-sessions':
              return jsonResponse([
                {
                  'maBuoiTap': 3,
                  'maKeHoach': 1,
                  'ngayTap': '${day(today)}T00:00:00',
                  'thoiLuongPhut': 60,
                  'trangThai': 'DaLenLich',
                  'loggedSets': 2,
                },
                {
                  'maBuoiTap': 4,
                  'maKeHoach': 1,
                  'ngayTap': '${day(tomorrow)}T00:00:00',
                  'thoiLuongPhut': 60,
                  'trangThai': 'DaLenLich',
                  'loggedSets': 0,
                },
              ]);
            case '/api/member/training-sessions/3/log':
              return jsonResponse({
                'sessionId': 3,
                'date': '${day(today)}T00:00:00',
                'status': 'DaLenLich',
                'exercises': [
                  {
                    'exerciseId': 8,
                    'name': 'Squat',
                    'muscleGroup': 'Đùi trước',
                    'usesWeight': true,
                    'plannedSets': 3,
                    'plannedReps': 8,
                    'restSeconds': 90,
                    'sets': [
                      {
                        'exerciseId': 8,
                        'setNumber': 1,
                        'reps': 8,
                        'weightKg': 40,
                      },
                      {
                        'exerciseId': 8,
                        'setNumber': 2,
                        'reps': 8,
                        'weightKg': 40,
                      },
                    ],
                    'previous': [],
                  },
                ],
              });
          }
          return http.Response('not found', 404);
        }),
      );
      await api.login('member', 'password');
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: SchedulePage(apiClient: api)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Đang dở · 2 hiệp đã ghi'), findsOneWidget);
      expect(find.text('Tiếp tục buổi tập'), findsOneWidget);
      expect(find.text('2 hiệp × 15 lần · nghỉ 30 giây'), findsOneWidget);
      expect(
        tester.widgetList<PlateRow>(find.byType(PlateRow)).map((x) => x.done),
        [2, 0],
      );
      expect(find.text('Đang dở'), findsOneWidget); // legend
      expect(find.text('Hôm nay'), findsOneWidget); // legend
      // A day ahead can be looked at but not started yet.
      if (DateUtils.isSameMonth(tomorrow, today)) {
        await tester.tap(
          find.byKey(
            ValueKey('day-${tomorrow.year}-${tomorrow.month}-${tomorrow.day}'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Bắt đầu buổi tập'), findsNothing);
        expect(find.textContaining('Buổi này mở vào'), findsOneWidget);
        // Sets saved today must not leak onto the plates of another day.
        expect(
          tester.widgetList<PlateRow>(find.byType(PlateRow)).map((x) => x.done),
          [0, 0],
        );
      }
    },
  );

  testWidgets('the old month stays until the next one is loaded', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final gates = <Completer<http.Response>>[];
    final api = ApiClient(
      client: MockClient((request) async {
        if (request.url.path == '/api/auth/login') {
          return http.Response('{"accessToken":"t"}', 200);
        }
        if (request.url.path == '/api/member/training-plans/current') {
          return jsonResponse({
            'maKeHoach': 1,
            'tenKeHoach': 'Kế hoạch Tăng cơ',
            'ngayBatDau': '2026-11-30',
            'ngayKetThuc': '2026-12-27',
            'baiTap': [],
          });
        }
        if (request.url.path == '/api/member/training-sessions') {
          final gate = Completer<http.Response>();
          gates.add(gate);
          return gate.future;
        }
        return http.Response('[]', 200);
      }),
    );
    await api.login('m', 'p');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SchedulePage(apiClient: api)),
      ),
    );
    await tester.pump();
    gates[0].complete(http.Response('[]', 200));
    await tester.pumpAndSettle();
    final now = DateTime.now();
    String title(int plus) {
      final d = DateTime(now.year, now.month + plus);
      return 'Tháng ${d.month}, ${d.year}';
    }

    // Two quick taps go two months ahead; the late answer of the first is dropped.
    await tester.tap(find.byTooltip('Tháng sau'));
    await tester.tap(find.byTooltip('Tháng sau'));
    await tester.pump();
    expect(find.text(title(0)), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    gates[2].complete(http.Response('[]', 200));
    await tester.pumpAndSettle();
    expect(find.text(title(2)), findsOneWidget);
    gates[1].complete(http.Response('[]', 200));
    await tester.pumpAndSettle();
    expect(find.text(title(2)), findsOneWidget);
  });

  testWidgets('month chevrons move one month', (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final api = ApiClient(
      client: MockClient((request) async {
        switch (request.url.path) {
          case '/api/auth/login':
            return http.Response('{"accessToken":"test"}', 200);
          case '/api/member/training-plans/current':
            return jsonResponse({
              'maKeHoach': 1,
              'tenKeHoach': 'Kế hoạch Tăng cơ',
              'ngayBatDau': '2026-11-30',
              'ngayKetThuc': '2026-12-27',
              'baiTap': [],
            });
          case '/api/member/training-sessions':
            return jsonResponse([]);
        }
        return http.Response('not found', 404);
      }),
    );
    await api.login('member', 'password');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SchedulePage(apiClient: api)),
      ),
    );
    await tester.pumpAndSettle();
    final today = DateUtils.dateOnly(DateTime.now());
    final next = DateTime(today.year, today.month + 1);
    expect(find.text('Tháng ${today.month}, ${today.year}'), findsOneWidget);
    await tester.tap(find.byTooltip('Tháng sau'));
    await tester.pumpAndSettle();
    expect(find.text('Tháng ${next.month}, ${next.year}'), findsOneWidget);
  });

  testWidgets('progress and notifications show server data', (tester) async {
    final api = ApiClient(
      client: MockClient((request) async {
        if (request.url.path == '/api/auth/login') {
          return http.Response('{"accessToken":"test"}', 200);
        }
        if (request.url.path == '/api/member/progress') {
          return http.Response(
            '{"period":"week","completed":2,"target":3,"weeks":[{"weekStart":"2026-11-23","completed":2}]}',
            200,
          );
        }
        if (request.url.path == '/api/member/training-sessions') {
          return http.Response('[]', 200);
        }
        if (request.url.path == '/api/member/progress/summary') {
          return http.Response('{"weeks":[],"records":[]}', 200);
        }
        if (request.url.path == '/api/member/muscle-activity') {
          return http.Response('[]', 200);
        }
        if (request.url.path == '/api/member/notifications') {
          return jsonResponse([
            {
              'id': 'plan-1',
              'title': 'Kế hoạch tập',
              'message': 'Kế hoạch tập mới đã được duyệt.',
              'type': 'plan',
              'date': '2026-11-27',
            },
          ]);
        }
        return http.Response('not found', 404);
      }),
    );
    await api.login('member', 'password');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ProgressPage(apiClient: api)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tiến bộ'), findsOneWidget);
    // Consistency now sits behind the 8-week toggle inside the 7-day block.
    await tester.ensureVisible(find.text('Xem 8 tuần'));
    await tester.tap(find.text('Xem 8 tuần'));
    await tester.pumpAndSettle();
    expect(find.text('2/3'), findsOneWidget);
    await tester.pumpWidget(
      MaterialApp(home: NotificationsPage(apiClient: api)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Kế hoạch tập mới đã được duyệt.'), findsOneWidget);
  });

  // Lift counts now come from the goal and the schedule template on the server (a fat-loss day holds 4,
  // a 5-day Lower day 3), so the app no longer guesses a minimum from the session length.
  group('a plan day with few exercises is not flagged by the app', () {
    Future<void> pumpPlan(WidgetTester tester, int count) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      final now = DateTime.now();
      String day(DateTime x) =>
          '${x.year.toString().padLeft(4, '0')}-${x.month.toString().padLeft(2, '0')}-${x.day.toString().padLeft(2, '0')}';
      final api = ApiClient(
        client: MockClient((request) async {
          if (request.url.path == '/api/auth/login') {
            return http.Response('{"accessToken":"test"}', 200);
          }
          if (request.url.path == '/api/member/training-plans/current') {
            return jsonResponse({
              'maKeHoach': 1,
              'tenKeHoach': 'Kế hoạch tăng cơ',
              'ngayBatDau': day(now),
              'ngayKetThuc': day(now.add(const Duration(days: 27))),
              'baiTap': [
                for (var i = 0; i < count; i++)
                  {
                    'maBaiTap': 10 + i,
                    'tenBaiTap': 'Bài $i',
                    'nhomCoChinh': 'Chân',
                    'thuTrongTuan': now.weekday,
                    'thuTu': i + 1,
                    'soHiep': 3,
                    'soLan': 10,
                    'nghiGiay': 60,
                  },
              ],
            });
          }
          if (request.url.path == '/api/member/training-sessions') {
            return jsonResponse([
              {
                'maBuoiTap': 3,
                'maKeHoach': 1,
                'ngayTap': day(now),
                'thoiLuongPhut': 60,
                'trangThai': 'DaLenLich',
              },
            ]);
          }
          return http.Response('not found', 404);
        }),
      );
      await api.login('member', 'password');
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: SchedulePage(apiClient: api)),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('three exercises show the plain suggest button, no warning', (
      tester,
    ) async {
      await pumpPlan(tester, 3);
      await tester.scrollUntilVisible(
        find.text('Đề xuất kế hoạch mới'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Kế hoạch thiếu bài'), findsNothing);
      expect(find.text('Đề xuất kế hoạch mới'), findsOneWidget);
    });
  });

  group('a bodyweight-only profile is told the library leans on gym equipment', () {
    Future<void> pumpPreview(
      WidgetTester tester,
      Object? equipment, {
      Map<String, Object?> extra = const {},
    }) async {
      final now = DateTime.now();
      String day(DateTime x) =>
          '${x.year.toString().padLeft(4, '0')}-${x.month.toString().padLeft(2, '0')}-${x.day.toString().padLeft(2, '0')}';
      final api = ApiClient(
        client: MockClient((request) async {
          switch (request.url.path) {
            case '/api/auth/login':
              return http.Response('{"accessToken":"test"}', 200);
            case '/api/member/training-plans/suggest':
              return jsonResponse({
                'maKeHoach': 7,
                'tenKeHoach': 'Kế hoạch Tăng cơ',
                'ngayBatDau': day(now),
                'ngayKetThuc': day(now.add(const Duration(days: 27))),
                'trangThai': 'DeXuat',
                ...extra,
                'baiTap': [
                  {
                    'maBaiTap': 3,
                    'tenBaiTap': 'Push-up',
                    'nhomCoChinh': 'Ngực',
                    'thuTrongTuan': now.weekday,
                    'thuTu': 1,
                    'soHiep': 3,
                    'soLan': 12,
                    'nghiGiay': 60,
                  },
                ],
              });
            case '/api/member/onboarding':
              return equipment == 'error'
                  ? http.Response('boom', 500)
                  : jsonResponse({
                      'hasProfile': true,
                      'missing': <String>[],
                      'equipment': equipment,
                    });
          }
          return http.Response('not found', 404);
        }),
      );
      await api.login('member', 'password');
      await tester.pumpWidget(
        MaterialApp(home: PlanPreviewPage(apiClient: api)),
      );
      await tester.pumpAndSettle();
    }

    final note = find.byKey(const ValueKey('bodyweight-note'));

    testWidgets('no equipment shows the note naming Push-up', (tester) async {
      await pumpPreview(tester, <String>[]);
      expect(note, findsOneWidget);
      expect(
        find.textContaining('chỉ có Push-up tập được hoàn toàn tay không'),
        findsOneWidget,
      );
    });

    testWidgets('some equipment, or a profile that fails to load, shows none', (
      tester,
    ) async {
      await pumpPreview(tester, ['Dumbbell']);
      expect(note, findsNothing);
      await pumpPreview(tester, 'error');
      expect(note, findsNothing);
      expect(find.textContaining('Push-up ·'), findsOneWidget);
      expect(find.byKey(const ValueKey('cardio-note')), findsNothing);
      expect(find.byKey(const ValueKey('safe-loss-note')), findsNothing);
    });

    testWidgets('fat loss shows the rep range, cardio and the safe pace', (
      tester,
    ) async {
      await pumpPreview(
        tester,
        ['Dumbbell'],
        extra: {
          'phutCardioMoiBuoi': 20,
          'giamCanAnToan': {
            'kgMoiTuanToiThieu': 0.5,
            'kgMoiTuanToiDa': 1,
            'tuanToiThieu': 5,
            'tuanToiDa': 10,
          },
        },
      );
      expect(find.byKey(const ValueKey('cardio-note')), findsOneWidget);
      expect(find.textContaining('cardio 20 phút'), findsOneWidget);
      expect(find.textContaining('20 phút/tuần'), findsOneWidget);
      expect(find.byKey(const ValueKey('safe-loss-note')), findsOneWidget);
      expect(find.textContaining('0,5–1 kg mỗi tuần'), findsOneWidget);
      expect(find.textContaining('5–10 tuần'), findsOneWidget);
    });
  });
}
