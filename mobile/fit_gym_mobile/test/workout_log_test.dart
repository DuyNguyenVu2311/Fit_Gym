import 'dart:convert';

import 'package:fit_gym_mobile/core/network/api_client.dart';
import 'package:fit_gym_mobile/core/ui/fit_theme.dart';
import 'package:fit_gym_mobile/features/workout/workout_log_page.dart';
import 'package:fit_gym_mobile/features/workout/workout_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response _json(Object body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status);

class _Server {
  _Server({this.daysAgo = 0, this.status = 'DaLenLich', this.pushup = false});

  /// Days between the session and today: sessions are writable for 0–6 days.
  final int daysAgo;
  final String status;

  /// Adds Push-up (exercise 4), the second exercise with the AI form check.
  final bool pushup;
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
          'date': DateUtils.dateOnly(DateTime.now())
              .subtract(Duration(days: daysAgo))
              .toIso8601String(),
          'status': status,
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
            if (pushup)
              {
                'exerciseId': 4,
                'name': 'Push-up',
                'muscleGroup': 'Ngực',
                'measure': 'SoLan',
                'usesWeight': false,
                'supportsAi': true,
                'plannedSets': 2,
                'plannedReps': 10,
                'plannedSeconds': null,
                'restSeconds': 60,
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

Future<_Server> _pump(
  WidgetTester tester, {
  int daysAgo = 0,
  String status = 'DaLenLich',
  bool pushup = false,
  Future<int?> Function(BuildContext context, ExerciseLog exercise)? squatCheck,
}) async {
  tester.view.physicalSize = const Size(393, 852);
  tester.view.devicePixelRatio = 1;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  final server = _Server(daysAgo: daysAgo, status: status, pushup: pushup);
  final api = server.client();
  await api.login('m', 'p');
  // Opened over another page, like the schedule, so leaving can be tested.
  final navigator = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    MaterialApp(
      navigatorKey: navigator,
      theme: buildFitTheme(),
      home: const Scaffold(body: Text('Trang trước')),
    ),
  );
  navigator.currentState!.push(
    MaterialPageRoute<void>(
      builder: (_) =>
          WorkoutLogPage(apiClient: api, sessionId: 3, squatCheck: squatCheck),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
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

  testWidgets('the AI check opens for Push-up and fills its counted reps', (
    tester,
  ) async {
    final checked = <ExerciseLog>[];
    await _pump(
      tester,
      pushup: true,
      squatCheck: (context, x) async {
        checked.add(x);
        return 12;
      },
    );
    // Only Push-up supports the check in this session (Squat here has hoTroAI off).
    final button = find.byTooltip('Kiểm tra tư thế bằng AI');
    expect(button, findsOneWidget);
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pump();
    expect(checked.single.name, 'Push-up');
    expect(checked.single.exerciseId, 4);
    expect(_field(tester, 'reps-4-1'), '12');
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

  testWidgets('the phone vibrates when the rest ends', (tester) async {
    final calls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        calls.add(call);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await _pump(tester);
    await tester.tap(find.byKey(const ValueKey('done-1-1')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(calls.where((c) => c.method == 'HapticFeedback.vibrate'), isEmpty);
    for (var i = 0; i < 91; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(find.text('Bỏ qua'), findsNothing);
    expect(
      calls.where((c) => c.method == 'HapticFeedback.vibrate'),
      isNotEmpty,
    );
  });

  testWidgets('leaving with a typed but unsaved set asks first', (
    tester,
  ) async {
    await _pump(tester);
    await tester.enterText(find.byKey(const ValueKey('reps-1-1')), '12');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Rời buổi tập?'), findsOneWidget);
    await tester.tap(find.text('Ở lại'));
    await tester.pumpAndSettle();
    expect(find.text('Squat'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rời đi'));
    await tester.pumpAndSettle();
    expect(find.text('Trang trước'), findsOneWidget);
  });

  testWidgets('finishing with a typed but unticked set asks to save it', (
    tester,
  ) async {
    final server = await _pump(tester);
    await tester.tap(find.byKey(const ValueKey('done-1-1')));
    await tester.pump();
    await tester.enterText(find.byKey(const ValueKey('reps-1-2')), '9');
    await tester.ensureVisible(find.text('Kết thúc buổi tập'));
    await tester.tap(find.text('Kết thúc buổi tập'));
    await tester.pump();
    expect(server.finishes, 0);
    expect(find.textContaining('chưa bấm ✓'), findsWidgets);
    // Clearing the typed number drops it, as the hint says.
    await tester.enterText(find.byKey(const ValueKey('reps-1-2')), '');
    await tester.tap(find.text('Kết thúc buổi tập'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(server.finishes, 1);
  });

  testWidgets('leaving without unsaved input does not ask', (tester) async {
    await _pump(tester);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Rời buổi tập?'), findsNothing);
    expect(find.text('Trang trước'), findsOneWidget);
  });

  testWidgets('a finished session cannot be finished again', (tester) async {
    await _pump(tester, status: 'HoanThanh');
    await tester.scrollUntilVisible(
      find.textContaining('Buổi đã kết thúc'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Kết thúc buổi tập'), findsNothing);
    // Within the 7 days the sets can still be corrected.
    expect(
      tester
          .widget<IconButton>(find.byKey(const ValueKey('done-1-1')))
          .onPressed,
      isNotNull,
    );
  });

  testWidgets('a session older than 7 days is read-only', (tester) async {
    await _pump(tester, daysAgo: 7, status: 'HoanThanh');
    expect(find.textContaining('Đã quá 7 ngày'), findsOneWidget);
    expect(
      tester
          .widget<IconButton>(find.byKey(const ValueKey('done-1-1')))
          .onPressed,
      isNull,
    );
    expect(
      tester.widget<TextField>(find.byKey(const ValueKey('kg-1-1'))).readOnly,
      isTrue,
    );
    expect(find.text('Thêm hiệp'), findsNothing);
    expect(find.text('Kết thúc buổi tập'), findsNothing);
  });

  testWidgets('logger fits a 360 px window', (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    await _pump(tester);
    expect(tester.takeException(), isNull);
  });
}
