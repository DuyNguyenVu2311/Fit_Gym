import 'dart:convert';

import 'package:fit_gym_mobile/core/network/api_client.dart';
import 'package:fit_gym_mobile/core/ui/exercise_infographic.dart';
import 'package:fit_gym_mobile/core/ui/fit_theme.dart';
import 'package:fit_gym_mobile/features/member/exercises_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Chip rows scroll sideways and build lazily: scroll to the chip, then tap.
bool _shown = true;

Future<void> _tapChip(WidgetTester tester, String label, String row) async {
  final chip = find.descendant(
    of: find.byKey(ValueKey(row)),
    matching: find.widgetWithText(ChoiceChip, label),
  );
  await tester.ensureVisible(chip);
  await tester.pumpAndSettle();
  await tester.tap(chip);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('exercise search opens the server detail and video link', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final queries = <String>[];
    final client = ApiClient(
      client: MockClient((request) async {
        if (request.url.path == '/api/auth/login') {
          return http.Response('{"accessToken":"member-token"}', 200);
        }
        if (request.url.path == '/api/member/exercises') {
          queries.add(request.url.queryParameters['search'] ?? '');
          return http.Response.bytes(
            utf8.encode(
              '[{"maBaiTap":7,"tenBaiTap":"Squat","nhomCoChinh":"Chân","hoTroAI":true}]',
            ),
            200,
          );
        }
        if (request.url.path == '/api/member/exercises/7') {
          return http.Response.bytes(
            utf8.encode(
              '{"maBaiTap":7,"tenBaiTap":"Squat","nhomCoChinh":"Chân",'
              '"hoTroAI":true,"moTa":"Hạ người rồi đứng lên",'
              '"linkVideo":"https://example.test/squat"}',
            ),
            200,
          );
        }
        return http.Response('not found', 404);
      }),
    );
    await client.login('member', 'secret');
    await tester.pumpWidget(
      MaterialApp(
        theme: buildFitTheme(),
        home: Scaffold(body: ExercisesPage(apiClient: client)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Squat'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'squat');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(queries, contains('squat'));
    await tester.tap(find.text('Squat'));
    await tester.pumpAndSettle();
    expect(find.text('Hạ người rồi đứng lên'), findsOneWidget);
    expect(find.text('Xem video hướng dẫn'), findsOneWidget);
  });

  Future<void> pumpList(WidgetTester tester, Size size) async {
    _shown = true;
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final client = ApiClient(
      client: MockClient((request) async {
        if (request.url.path == '/api/auth/login') {
          return http.Response('{"accessToken":"member-token"}', 200);
        }
        if (request.url.path == '/api/member/exercises') {
          return http.Response.bytes(
            utf8.encode(
              '[{"maBaiTap":7,"tenBaiTap":"Squat","nhomCoChinh":"Chân","hoTroAI":true,"dungCu":"Barbell"},'
              '{"maBaiTap":8,"tenBaiTap":"Đẩy ngực với tạ đơn trên ghế phẳng","nhomCoChinh":"Ngực","hoTroAI":false,"dungCu":"Dumbbell"},'
              '{"maBaiTap":9,"tenBaiTap":"Push-up","nhomCoChinh":"Ngực","hoTroAI":false,"dungCu":null}]',
            ),
            200,
          );
        }
        if (request.url.path == '/api/member/training-plans/current') {
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'maKeHoach': 1,
                'tenKeHoach': 'Tăng cơ',
                'ngayBatDau': '2026-12-01T00:00:00',
                'ngayKetThuc': '2026-12-28T00:00:00',
                'baiTap': [
                  {
                    'maBaiTap': 8,
                    'tenBaiTap': 'Đẩy ngực với tạ đơn trên ghế phẳng',
                    'nhomCoChinh': 'Ngực',
                    'thuTrongTuan': 1,
                    'thuTu': 1,
                    'soHiep': 3,
                    'soLan': 10,
                    'nghiGiay': 90,
                  },
                ],
              }),
            ),
            200,
          );
        }
        return http.Response('not found', 404);
      }),
    );
    await client.login('member', 'secret');
    await tester.pumpWidget(
      MaterialApp(
        theme: buildFitTheme(),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => Column(
              children: [
                // Stands in for the tab bar: swapping the page away and back must keep the filters.
                TextButton(
                  key: const ValueKey('swap'),
                  onPressed: () => setState(() => _shown = !_shown),
                  child: const Text('swap'),
                ),
                Expanded(
                  child: _shown
                      ? ExercisesPage(apiClient: client)
                      : const SizedBox(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('group chip filters the list', (tester) async {
    await pumpList(tester, const Size(393, 852));
    await _tapChip(tester, 'Ngực', 'group-chips');
    expect(find.text('Squat'), findsNothing);
    expect(find.text('Đẩy ngực với tạ đơn trên ghế phẳng'), findsOneWidget);
    await _tapChip(tester, 'Đùi trước', 'group-chips');
    expect(find.text('Squat'), findsOneWidget);
    expect(find.text('Đẩy ngực với tạ đơn trên ghế phẳng'), findsNothing);
  });

  testWidgets('a row that no longer matches folds away, the next glides up', (
    tester,
  ) async {
    await pumpList(tester, const Size(393, 852));
    final top = tester.getTopLeft(find.text('Squat')).dy;
    final before = tester.getTopLeft(find.text('Push-up')).dy;
    final chip = find.descendant(
      of: find.byKey(const ValueKey('group-chips')),
      matching: find.widgetWithText(ChoiceChip, 'Ngực'),
    );
    await tester.ensureVisible(chip);
    await tester.pumpAndSettle();
    await tester.tap(chip);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.text('Squat'), findsOneWidget);
    final midway = tester.getTopLeft(find.text('Push-up')).dy;
    await tester.pumpAndSettle();
    expect(find.text('Squat'), findsNothing);
    final after = tester.getTopLeft(find.text('Push-up')).dy;
    expect(after, lessThan(midway));
    expect(midway, lessThan(before + 60)); // "Bỏ lọc" opens a line above
    expect(top, lessThan(before));
  });

  testWidgets('a row opens on its own picture, never on a spinner', (
    tester,
  ) async {
    debugExerciseVisualAssets = {'assets/exercise_visuals/squat_contract.png'};
    addTearDown(() => debugExerciseVisualAssets = null);
    await pumpList(tester, const Size(393, 852));
    await tester.tap(find.text('Squat'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final page = find.byType(ExerciseDetailPage);
    expect(
      find.descendant(of: page, matching: find.text('Squat')),
      findsOneWidget,
    );
    expect(find.byType(CircularProgressIndicator), findsNothing);
    // The answer is a 404 here: the picture must not stay once it is known.
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: page, matching: find.text('Squat')),
      findsNothing,
    );
  });

  testWidgets('equipment chip filters the list', (tester) async {
    await pumpList(tester, const Size(393, 852));
    expect(find.widgetWithText(ChoiceChip, 'Máy tập'), findsNothing);
    await _tapChip(tester, 'Tạ đòn', 'tool-chips');
    expect(find.text('Squat'), findsOneWidget);
    expect(find.text('Push-up'), findsNothing);
    await _tapChip(tester, 'Tay không', 'tool-chips');
    expect(find.text('Push-up'), findsOneWidget);
    expect(find.text('Squat'), findsNothing);
  });

  testWidgets('rows say equipment and AI, the count follows the filter', (
    tester,
  ) async {
    await pumpList(tester, const Size(393, 852));
    expect(find.text('Chân · Tạ đòn'), findsOneWidget);
    expect(find.text('Ngực · Tay không'), findsOneWidget);
    expect(find.text('AI'), findsOneWidget);
    expect(find.text('3 bài'), findsOneWidget);
    expect(find.text('Bỏ lọc'), findsNothing);
    await _tapChip(tester, 'Tay không', 'tool-chips');
    expect(find.text('1 bài'), findsOneWidget);
    await tester.tap(find.text('Bỏ lọc'));
    await tester.pumpAndSettle();
    expect(find.text('3 bài'), findsOneWidget);
  });

  testWidgets('the plan chip shows only exercises of the applied plan', (
    tester,
  ) async {
    await pumpList(tester, const Size(393, 852));
    await _tapChip(tester, 'Trong kế hoạch', 'group-chips');
    expect(find.text('Đẩy ngực với tạ đơn trên ghế phẳng'), findsOneWidget);
    expect(find.text('Squat'), findsNothing);
    expect(find.text('1 bài'), findsOneWidget);
  });

  testWidgets('filters survive leaving the tab and coming back', (
    tester,
  ) async {
    await pumpList(tester, const Size(393, 852));
    await _tapChip(tester, 'Tạ đòn', 'tool-chips');
    expect(find.text('1 bài'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('swap')));
    await tester.pumpAndSettle();
    expect(find.byType(ExercisesPage), findsNothing);
    await tester.tap(find.byKey(const ValueKey('swap')));
    await tester.pumpAndSettle();
    expect(find.text('1 bài'), findsOneWidget);
    expect(find.text('Squat'), findsOneWidget);
  });

  testWidgets(
    'detail opens a practice AI check and falls back to copying the video',
    (tester) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      final client = ApiClient(
        client: MockClient((request) async {
          if (request.url.path == '/api/auth/login') {
            return http.Response('{"accessToken":"member-token"}', 200);
          }
          if (request.url.path == '/api/member/exercises/7') {
            return http.Response.bytes(
              utf8.encode(
                '{"maBaiTap":7,"tenBaiTap":"Squat","nhomCoChinh":"Chân",'
                '"hoTroAI":true,"moTa":"Hạ người rồi đứng lên",'
                '"linkVideo":"https://example.test/squat"}',
              ),
              200,
            );
          }
          if (request.url.path == '/api/member/exercises/7/history') {
            return http.Response('[]', 200);
          }
          return http.Response('not found', 404);
        }),
      );
      await client.login('member', 'secret');
      String? copied;
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      });
      // The browser refuses the link, as on a device with no browser.
      const launcher = MethodChannel('plugins.flutter.io/url_launcher');
      messenger.setMockMethodCallHandler(launcher, (_) async => false);
      addTearDown(() {
        messenger.setMockMethodCallHandler(SystemChannels.platform, null);
        messenger.setMockMethodCallHandler(launcher, null);
      });
      var opened = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildFitTheme(),
          home: ExerciseDetailPage(
            apiClient: client,
            id: 7,
            squatCheck: (_) async {
              opened++;
              return 4;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kiểm tra tư thế (tập thử)'));
      await tester.pumpAndSettle();
      expect(opened, 1);
      expect(
        find.textContaining('Đếm được 4 lần, đã lưu vào Lịch sử'),
        findsOneWidget,
      );
      ScaffoldMessenger.of(tester.element(find.byType(ExerciseDetailPage)))
          .removeCurrentSnackBar();
      await tester.pumpAndSettle();

      // No browser plugin in tests, so opening fails and the link is copied instead.
      await tester.ensureVisible(find.text('Xem video hướng dẫn'));
      await tester.tap(find.text('Xem video hướng dẫn'));
      await tester.pumpAndSettle();
      expect(
        find.text('Không mở được video, đã sao chép liên kết'),
        findsOneWidget,
      );
      expect(copied, 'https://example.test/squat');
    },
  );

  testWidgets('exercise list fits 360 px', (tester) async {
    await pumpList(tester, const Size(360, 780));
    expect(tester.takeException(), isNull);
  });
}
