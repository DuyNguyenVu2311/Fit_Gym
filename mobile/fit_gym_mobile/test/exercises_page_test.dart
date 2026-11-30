import 'dart:convert';

import 'package:fit_gym_mobile/core/network/api_client.dart';
import 'package:fit_gym_mobile/core/ui/fit_theme.dart';
import 'package:fit_gym_mobile/features/member/exercises_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Chip rows scroll sideways and build lazily: scroll to the chip, then tap.
Future<void> _tapChip(WidgetTester tester, String label, String row) async {
  final chip = find.widgetWithText(ChoiceChip, label);
  await tester.scrollUntilVisible(
    chip,
    80,
    scrollable: find.descendant(
      of: find.byKey(ValueKey(row)),
      matching: find.byType(Scrollable),
    ),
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
    expect(find.text('Sao chép liên kết video'), findsOneWidget);
  });

  Future<void> pumpList(WidgetTester tester, Size size) async {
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
              '{"maBaiTap":9,"tenBaiTap":"Plank","nhomCoChinh":"Bụng","hoTroAI":false,"dungCu":null}]',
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

  testWidgets('equipment chip filters the list', (tester) async {
    await pumpList(tester, const Size(393, 852));
    expect(find.widgetWithText(ChoiceChip, 'Máy tập'), findsNothing);
    await _tapChip(tester, 'Tạ đòn', 'tool-chips');
    expect(find.text('Squat'), findsOneWidget);
    expect(find.text('Plank'), findsNothing);
    await _tapChip(tester, 'Tay không', 'tool-chips');
    expect(find.text('Plank'), findsOneWidget);
    expect(find.text('Squat'), findsNothing);
  });

  testWidgets('exercise list fits 360 px', (tester) async {
    await pumpList(tester, const Size(360, 780));
    expect(tester.takeException(), isNull);
  });
}
