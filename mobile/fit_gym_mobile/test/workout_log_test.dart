import 'dart:convert';

import 'package:fit_gym_mobile/core/network/api_client.dart';
import 'package:fit_gym_mobile/core/ui/fit_theme.dart';
import 'package:fit_gym_mobile/features/workout/workout_log_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response _json(Object body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status);

class _Server {
  final puts = <Map<String, dynamic>>[];
  final deletes = <String>[];
  int finishes = 0;

  ApiClient client() => ApiClient(
    client: MockClient((request) async {
      final path = request.url.path;
      if (path == '/api/auth/login') {
        return http.Response('{"accessToken":"t"}', 200);
      }
      if (path == '/api/member/training-sessions/3/log') {
        return _json({
          'sessionId': 3,
          'date': '2026-11-30T00:00:00',
          'status': 'DaLenLich',
          'exercises': [
            {
              'exerciseId': 1,
              'name': 'Squat',
              'muscleGroup': 'Đùi trước',
              'measure': 'SoLan',
              'usesWeight': true,
              'plannedSets': 2,
              'plannedReps': 10,
              'plannedSeconds': null,
              'restSeconds': 90,
              'sets': [],
              'previous': [
                {'exerciseId': 1, 'setNumber': 1, 'reps': 10, 'weightKg': 40},
                {'exerciseId': 1, 'setNumber': 2, 'reps': 8, 'weightKg': 40},
              ],
            },
            {
              'exerciseId': 2,
              'name': 'Plank',
              'muscleGroup': 'Bụng',
              'measure': 'ThoiGian',
              'usesWeight': false,
              'plannedSets': 1,
              'plannedReps': null,
              'plannedSeconds': 30,
              'restSeconds': 30,
              'sets': [],
              'previous': [],
            },
          ],
        });
      }
      if (path == '/api/member/training-sessions/3/sets' &&
          request.method == 'PUT') {
        puts.add(jsonDecode(request.body) as Map<String, dynamic>);
        return http.Response('', 204);
      }
      if (path.startsWith('/api/member/training-sessions/3/sets/') &&
          request.method == 'DELETE') {
        deletes.add(path);
        return http.Response('', 204);
      }
      if (path == '/api/member/training-sessions/3/finish') {
        finishes++;
        return _json({
          'sessionId': 3,
          'sets': 3,
          'volumeKg': 720,
          'minutes': 30,
          'newRecords': ['Squat'],
        });
      }
      return http.Response('not found', 404);
    }),
  );
}

Future<_Server> _pump(WidgetTester tester) async {
  tester.view.physicalSize = const Size(393, 852);
  tester.view.devicePixelRatio = 1;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  final server = _Server();
  final api = server.client();
  await api.login('m', 'p');
  await tester.pumpWidget(
    MaterialApp(
      theme: buildFitTheme(),
      home: WorkoutLogPage(apiClient: api, sessionId: 3),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  return server;
}

String _field(WidgetTester tester, String key) =>
    tester.widget<TextField>(find.byKey(ValueKey(key))).controller!.text;

void main() {
  testWidgets('sets are prefilled from the previous session', (tester) async {
    await _pump(tester);
    expect(find.text('Squat'), findsOneWidget);
    expect(_field(tester, 'kg-1-1'), '40');
    expect(_field(tester, 'reps-1-1'), '10');
    expect(_field(tester, 'reps-1-2'), '8');
    expect(find.text('40 kg × 10'), findsOneWidget);
  });

  testWidgets('timed exercise shows only a seconds field', (tester) async {
    await _pump(tester);
    expect(_field(tester, 'reps-2-1'), '30');
    expect(find.byKey(const ValueKey('kg-2-1')), findsNothing);
    expect(find.text('Giây'), findsOneWidget);
  });

  testWidgets('tick saves the edited set and starts the rest timer', (
    tester,
  ) async {
    final server = await _pump(tester);
    await tester.enterText(find.byKey(const ValueKey('kg-1-1')), '42,5');
    await tester.tap(find.byKey(const ValueKey('done-1-1')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(server.puts.single, {
      'exerciseId': 1,
      'setNumber': 1,
      'reps': 10,
      'seconds': null,
      'weightKg': 42.5,
    });
    expect(find.text('1:30'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('done-1-1')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(server.deletes.single, '/api/member/training-sessions/3/sets/1/1');
  });

  testWidgets('finishing shows the session summary', (tester) async {
    final server = await _pump(tester);
    await tester.tap(find.byKey(const ValueKey('done-1-1')));
    await tester.pump();
    await tester.ensureVisible(find.text('Kết thúc buổi tập'));
    await tester.tap(find.text('Kết thúc buổi tập'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(server.finishes, 1);
    expect(find.text('720 kg'), findsOneWidget);
    expect(find.text('30 phút'), findsOneWidget);
    expect(find.text('Squat'), findsOneWidget);
  });

  testWidgets('logger fits a 360 px window', (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    await _pump(tester);
    expect(tester.takeException(), isNull);
  });
}
