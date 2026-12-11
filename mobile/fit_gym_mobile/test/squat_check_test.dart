import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fit_gym_mobile/core/network/api_client.dart';
import 'package:fit_gym_mobile/core/ui/fit_theme.dart';
import 'package:fit_gym_mobile/features/ai/ai_store.dart';
import 'package:fit_gym_mobile/features/ai/pose_frame.dart';
import 'package:fit_gym_mobile/features/ai/pose_source.dart';
import 'package:fit_gym_mobile/features/ai/squat_analyzer.dart';
import 'package:fit_gym_mobile/features/ai/squat_check.dart';
import 'package:fit_gym_mobile/features/ai/squat_replay_page.dart';
import 'package:fit_gym_mobile/features/workout/workout_log_page.dart';
import 'package:fit_gym_mobile/features/workout/workout_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/squat_frames.dart';

final _config = SquatConfig.fromJson(
  jsonDecode(File('assets/ai/squat_rules.json').readAsStringSync())
      as Map<String, dynamic>,
);

class _FakeSource implements PoseSource {
  _FakeSource(this._frames);
  final List<PoseFrame> _frames;
  final _controller = StreamController<PoseFrame>.broadcast();
  bool started = false, stopped = false;

  @override
  Stream<PoseFrame> get frames => _controller.stream;
  @override
  double get fps => 24;
  @override
  double get aspectRatio => 1;
  @override
  Widget? preview() => null;

  @override
  Future<void> start() async {
    started = true;
    Timer.run(() => _frames.forEach(_controller.add));
  }

  @override
  Future<void> stop() async => stopped = true;
}

class _FakeStore implements AiLocalStore {
  _FakeStore({this.consent = false});
  bool consent, cleared = false;
  final evalRows = <String>[];
  SquatAnalysis? lastRun;

  @override
  Future<bool> hasConsent() async => consent;
  @override
  Future<void> saveConsent() async => consent = true;
  @override
  Future<void> saveRun(SquatAnalysis analysis) async => lastRun = analysis;
  @override
  Future<void> appendEval(
    String exerciseName,
    String header,
    String row,
  ) async => evalRows.add(row);
  @override
  Future<void> clear() async => cleared = true;
}

const _squat = ExerciseLog(
  exerciseId: 1,
  name: 'Squat',
  muscleGroup: 'Đùi trước',
  timed: false,
  usesWeight: true,
  plannedSets: 2,
  plannedReps: 10,
  restSeconds: 90,
  sets: [],
  previous: [],
  supportsAi: true,
);

void _size(WidgetTester tester, [Size size = const Size(393, 852)]) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

Future<ApiClient> _api(List<Map<String, dynamic>> posts) async {
  final api = ApiClient(
    client: MockClient((request) async {
      if (request.url.path == '/api/auth/login') {
        return http.Response('{"accessToken":"t"}', 200);
      }
      if (request.url.path == '/api/member/training-sessions/3/analyses') {
        posts.add(jsonDecode(request.body) as Map<String, dynamic>);
        return http.Response('{"maPhanTich":9}', 201);
      }
      return http.Response('not found', 404);
    }),
  );
  await api.login('m', 'p');
  return api;
}

/// Pumps a launcher; returns a getter for the flow result.
Future<int? Function()> _launch(
  WidgetTester tester,
  ApiClient api,
  PoseSource source,
  AiLocalStore store, {
  int? sessionId = 3,
}) async {
  int? result;
  await tester.pumpWidget(
    MaterialApp(
      theme: buildFitTheme(),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async => result = await openSquatCheck(
              context,
              api: api,
              sessionId: sessionId,
              exerciseId: _squat.exerciseId,
              exerciseName: _squat.name,
              source: source,
              store: store,
              config: _config,
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return () => result;
}

void main() {
  testWidgets('declining consent never opens the camera', (tester) async {
    _size(tester);
    final source = _FakeSource(squatFrames([const RepSpec()]));
    final result = await _launch(tester, await _api([]), source, _FakeStore());
    expect(find.text('Cho phép và bắt đầu'), findsOneWidget);
    await tester.tap(find.text('Để sau'));
    await tester.pumpAndSettle();
    expect(source.started, isFalse);
    expect(result(), isNull);
  });

  testWidgets('counted reps are saved to the session and the eval log', (
    tester,
  ) async {
    _size(tester);
    final posts = <Map<String, dynamic>>[];
    final store = _FakeStore();
    final source = _FakeSource(squatFrames(List.filled(3, const RepSpec())));
    final result = await _launch(tester, await _api(posts), source, store);
    await tester.tap(find.text('Cho phép và bắt đầu'));
    await tester.pumpAndSettle();
    expect(store.consent, isTrue);
    expect(source.started, isTrue);
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('rep-count'))).data,
      '3',
    );
    await tester.tap(find.text('Dừng và xem kết quả'));
    await tester.pumpAndSettle();
    expect(source.stopped, isTrue);
    expect(find.text('3 lần'), findsOneWidget);
    expect(find.textContaining('Kết quả thử nghiệm'), findsWidgets);
    await tester.enterText(find.byKey(const ValueKey('manual-count')), '3');
    await tester.ensureVisible(find.text('Lưu vào buổi tập'));
    await tester.tap(find.text('Lưu vào buổi tập'));
    await tester.pumpAndSettle();
    expect(posts.single['exerciseId'], 1);
    expect(posts.single['reps'], 3);
    expect(posts.single['modelVersion'], 'mediapipe-pose-lite + luat-1.0');
    expect(posts.single['confidence'], closeTo(0.9, 0.01));
    expect(store.evalRows.single, contains(',3,3,'));
    expect(store.lastRun, isNotNull);
    expect(result(), 3);
  });

  testWidgets('a practice run from the library stays on this device', (
    tester,
  ) async {
    _size(tester);
    final posts = <Map<String, dynamic>>[];
    final store = _FakeStore();
    final source = _FakeSource(squatFrames(List.filled(2, const RepSpec())));
    final result = await _launch(
      tester,
      await _api(posts),
      source,
      store,
      sessionId: null,
    );
    await tester.tap(find.text('Cho phép và bắt đầu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dừng và xem kết quả'));
    await tester.pumpAndSettle();
    expect(find.text('Lưu vào buổi tập'), findsNothing);
    await tester.ensureVisible(find.text('Lưu trên máy'));
    await tester.tap(find.text('Lưu trên máy'));
    await tester.pumpAndSettle();
    expect(posts, isEmpty);
    expect(store.lastRun, isNotNull);
    expect(result(), 2);
  });

  testWidgets('remembered consent goes straight to the camera', (tester) async {
    _size(tester);
    final source = _FakeSource(squatFrames([const RepSpec()]));
    await _launch(tester, await _api([]), source, _FakeStore(consent: true));
    expect(find.text('Cho phép và bắt đầu'), findsNothing);
    expect(source.started, isTrue);
  });

  testWidgets('a shallow rep shows the depth fault card', (tester) async {
    _size(tester);
    final source = _FakeSource(
      squatFrames([const RepSpec(), const RepSpec(bottom: 105)]),
    );
    await _launch(tester, await _api([]), source, _FakeStore(consent: true));
    await tester.tap(find.text('Dừng và xem kết quả'));
    await tester.pumpAndSettle();
    expect(find.text('Xuống chưa đủ sâu'), findsOneWidget);
    expect(find.textContaining('Ngồi hông ra sau'), findsOneWidget);
    expect(find.textContaining('Lần 2'), findsOneWidget);
  });

  testWidgets('replay draws the model and switches modes at 360 px', (
    tester,
  ) async {
    _size(tester, const Size(360, 780));
    final analyzer = SquatAnalyzer(_config);
    squatFrames([const RepSpec(), const RepSpec(bottom: 105)])
        .forEach(analyzer.add);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildFitTheme(),
        home: SquatReplayPage(analysis: analyzer.finish()),
      ),
    );
    await tester.pump();
    expect(find.textContaining('không phải ảnh của bạn'), findsOneWidget);
    await tester.tap(find.text('Khung xương'));
    await tester.pump();
    await tester.tap(find.byTooltip('Phát'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.drag(
      find.byKey(const ValueKey('replay-canvas')),
      const Offset(80, 0),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('the logger fills the next set from the AI count', (
    tester,
  ) async {
    _size(tester);
    final api = ApiClient(
      client: MockClient((request) async {
        if (request.url.path == '/api/auth/login') {
          return http.Response('{"accessToken":"t"}', 200);
        }
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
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
                  'restSeconds': 90,
                  'sets': [],
                  'previous': [],
                  'supportsAi': true,
                },
              ],
            }),
          ),
          200,
        );
      }),
    );
    await api.login('m', 'p');
    await tester.pumpWidget(
      MaterialApp(
        theme: buildFitTheme(),
        home: WorkoutLogPage(
          apiClient: api,
          sessionId: 3,
          squatCheck: (context, exercise) async => 12,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byTooltip('Kiểm tra tư thế bằng AI'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('reps-1-1')))
          .controller!
          .text,
      '12',
    );
  });
}
