import 'dart:convert';

import 'package:fit_gym_mobile/core/network/api_client.dart';
import 'package:fit_gym_mobile/core/ui/fit_theme.dart';
import 'package:fit_gym_mobile/features/member/exercises_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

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
              '[{"maBaiTap":7,"tenBaiTap":"Squat","nhomCoChinh":"Chân","hoTroAI":true},'
              '{"maBaiTap":8,"tenBaiTap":"Đẩy ngực với tạ đơn trên ghế phẳng","nhomCoChinh":"Ngực","hoTroAI":false}]',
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
    await tester.tap(find.widgetWithText(ChoiceChip, 'Ngực'));
    await tester.pumpAndSettle();
    expect(find.text('Squat'), findsNothing);
    expect(find.text('Đẩy ngực với tạ đơn trên ghế phẳng'), findsOneWidget);
    await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Đùi trước'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Đùi trước'));
    await tester.pumpAndSettle();
    expect(find.text('Squat'), findsOneWidget);
    expect(find.text('Đẩy ngực với tạ đơn trên ghế phẳng'), findsNothing);
  });

  testWidgets('exercise list fits 360 px', (tester) async {
    await pumpList(tester, const Size(360, 780));
    expect(tester.takeException(), isNull);
  });
}
