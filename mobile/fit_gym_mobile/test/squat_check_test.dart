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
  jsonDecode(File('../../tools/ai_eval/luat/squat_rules.json').readAsStringSync())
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
  List<RecordedVideoFrame> takeRecordedFrames() => const [];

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
  SquatAnalysis? lastRun;

  @override
  Future<bool> hasConsent() async => consent;
  @override
  Future<void> saveConsent() async => consent = true;
  @override
  Future<void> saveRun(SquatAnalysis analysis) async => lastRun = analysis;
  @override
  Future<void> clear() async => cleared = true;
}

const _squat = ExerciseLog(
  exerciseId: 1,
  name: 'Squat',
  muscleGroup: 'Đùi trước',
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
      if (request.url.path == '/api/member/training-sessions/3/analyses' ||
          request.url.path == '/api/member/analyses') {
        posts.add({
          ...jsonDecode(request.body) as Map<String, dynamic>,
          '_path': request.url.path,
        });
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
      // Reduced motion skips the 3-2-1 countdown so the fake frames are counted.
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: child!,
      ),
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
  test('rules come from the API and correctives are posted to it', () async {
    final rulesJson = File(
      '../../tools/ai_eval/luat/squat_rules.json',
    ).readAsStringSync();
    final posted = <Map<String, dynamic>>[];
    final api = ApiClient(
      client: MockClient((request) async {
        if (request.url.path == '/api/auth/login') {
          return http.Response('{"accessToken":"t"}', 200);
        }
        if (request.url.path == '/api/member/exercises/144/ai-rules') {
          return http.Response.bytes(utf8.encode(rulesJson), 200);
        }
        if (request.url.path == '/api/member/correctives') {
          posted.add(jsonDecode(request.body) as Map<String, dynamic>);
          return http.Response('{"sessionId":77}', 200);
        }
        return http.Response('not found', 404);
      }),
    );
    await api.login('m', 'p');
    final config = await loadFormConfig(api, 144);
    expect(config.version, 'luat-1.1');
    expect(config.minFaultReps, 2);
    expect(config.rules.first.fixes.first.name, 'Leg Press');
    expect(await api.addCorrective('SQ-HEEL', 237), 77);
    expect(posted.single, {'faultCode': 'SQ-HEEL', 'exerciseId': 237});
  });

  testWidgets('the result gives a verdict and a plan with correctives', (
    tester,
  ) async {
    _size(tester, const Size(393, 2400));
    final analyzer = SquatAnalyzer(_config);
    squatFrames([
      const RepSpec(),
      const RepSpec(bottom: 105),
      const RepSpec(bottom: 105),
    ]).forEach(analyzer.add);
    final added = <(String, int)>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: buildFitTheme(),
        home: SquatResultPage(
          run: LiveRun(analyzer.finish(), 24),
          exerciseName: 'Squat',
          onSave: (_) async {},
          onClear: () async {},
          onAddFix: (code, exerciseId) async => added.add((code, exerciseId)),
        ),
      ),
    );
    expect(find.text('Cần chỉnh'), findsOneWidget);
    expect(find.text('Kế hoạch cải thiện'), findsOneWidget);
    expect(find.text('Leg Press'), findsOneWidget);
    expect(find.text('3 × 12'), findsOneWidget);
    await tester.tap(find.text('Thêm vào buổi tập tới').first);
    await tester.pumpAndSettle();
    expect(added, [('SQ-DEPTH', 232)]);
    expect(find.text('Đã thêm vào buổi tập tới'), findsOneWidget);
  });

  testWidgets('one rep only cannot be judged', (tester) async {
    _size(tester, const Size(393, 1600));
    final analyzer = SquatAnalyzer(_config);
    squatFrames([const RepSpec()]).forEach(analyzer.add);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildFitTheme(),
        home: SquatResultPage(
          run: LiveRun(analyzer.finish(), 24),
          exerciseName: 'Squat',
          onSave: (_) async {},
          onClear: () async {},
        ),
      ),
    );
    expect(find.text('Không đánh giá được'), findsOneWidget);
    expect(find.text('Kế hoạch cải thiện'), findsNothing);
  });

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
    expect(posts.single['modelVersion'], 'mediapipe-pose-lite + luat-1.1');
    expect(posts.single['confidence'], closeTo(0.9, 0.01));
    // The accuracy data goes to SQL with the analysis, not to a CSV on the phone.
    expect(posts.single['_path'], '/api/member/training-sessions/3/analyses');
    expect(posts.single['manualReps'], 3);
    expect(posts.single['fps'], isA<num>());
    expect(posts.single['device'], isNotEmpty);
    expect(
      [for (final f in posts.single['faults'] as List) f['code']],
      contains('SQ-DEPTH'),
    );
    expect(store.lastRun, isNotNull);
    expect(result(), 3);
  });

  testWidgets('a practice run from the library is saved for the member', (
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
    await tester.ensureVisible(find.text('Lưu kết quả'));
    await tester.tap(find.text('Lưu kết quả'));
    await tester.pumpAndSettle();
    expect(posts.single['_path'], '/api/member/analyses');
    expect(posts.single['reps'], 2);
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
      squatFrames([
        const RepSpec(),
        const RepSpec(bottom: 105),
        const RepSpec(bottom: 105),
      ]),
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

  test('replay mannequin sorts body parts back-to-front and tracks rotation', () {
    final frame = squatFrame(1000, 95, 28, 0);
    final frontRight = replayMannequinParts(frame, yaw: 0.6, pitch: 0.15);
    expect(frontRight.length, greaterThanOrEqualTo(12));
    // Parts must be sorted by depth ascending (farther drawn first, nearer on top).
    for (var i = 1; i < frontRight.length; i++) {
      expect(frontRight[i].depth, greaterThanOrEqualTo(frontRight[i - 1].depth));
    }
    final ids = frontRight.map((p) => p.id).toSet();
    expect(ids, containsAll(['torso', 'head', 'thighL', 'thighR', 'calfL', 'calfR']));

    final flipped = replayMannequinParts(frame, yaw: 0.6 + 3.1415926535, pitch: 0.15);
    final depthL0 = frontRight.firstWhere((p) => p.id == 'thighL').depth;
    final depthR0 = frontRight.firstWhere((p) => p.id == 'thighR').depth;
    final depthL1 = flipped.firstWhere((p) => p.id == 'thighL').depth;
    final depthR1 = flipped.firstWhere((p) => p.id == 'thighR').depth;
    // Rotating 180 degrees flips which thigh is nearer to the camera.
    expect((depthL0 - depthR0) * (depthL1 - depthR1), lessThanOrEqualTo(0));
  });

  test('rep 1 descentSeconds ignores long standing wait before squatting down', () {
    final analyzer = SquatAnalyzer(_config);
    // 10 seconds of standing with slight knee bend (155 deg, below standAboveDeg=160)
    // before actually descending into rep 1.
    final frames = <PoseFrame>[
      squatFrame(0, 170, 5, 0),
      for (var t = 1000; t <= 10000; t += 1000) squatFrame(t, 155, 8, 0),
      for (final f in squatFrames([const RepSpec()]))
        PoseFrame(f.ms + 10500, f.joints, f.world),
    ];
    for (final f in frames) {
      analyzer.add(f);
    }
    final result = analyzer.finish();
    expect(result.reps, hasLength(1));
    expect(result.reps.single.descentSeconds, lessThan(4.0));
  });

  test('SQ-HEEL ignores single-frame jitter and requires sustained rise', () {
    final analyzer = SquatAnalyzer(_config);
    // 2 reps with small heel jitter (0.025 < 0.045): must NOT flag SQ-HEEL.
    squatFrames([
      const RepSpec(heelRise: 0.025),
      const RepSpec(heelRise: 0.025),
    ]).forEach(analyzer.add);
    final clean = analyzer.finish();
    expect(clean.allFaults.where((f) => f.code == 'SQ-HEEL'), isEmpty);

    // 2 reps with sustained heel rise (0.06 >= 0.045): MUST flag SQ-HEEL.
    final analyzer2 = SquatAnalyzer(_config);
    squatFrames([
      const RepSpec(heelRise: 0.06),
      const RepSpec(heelRise: 0.06),
    ]).forEach(analyzer2.add);
    final flagged = analyzer2.finish();
    expect(flagged.allFaults.where((f) => f.code == 'SQ-HEEL'), hasLength(1));
  });

  test('detectPoseViewAngle classifies side, diagonal45, and front stances', () {
    PoseFrame stanceFrame(double shoulderDx) {
      final joints = List<Joint>.filled(33, const Joint(0.5, 0.5, 0, 0.9));
      joints[11] = Joint(0.5 - shoulderDx / 2, 0.25, 0, 0.95);
      joints[12] = Joint(0.5 + shoulderDx / 2, 0.25, 0, 0.95);
      joints[23] = Joint(0.5 - shoulderDx / 2, 0.60, 0, 0.95);
      joints[24] = Joint(0.5 + shoulderDx / 2, 0.60, 0, 0.95);
      return PoseFrame(100, joints);
    }

    expect(detectPoseViewAngle(stanceFrame(0.04)), PoseViewAngle.side);
    expect(detectPoseViewAngle(stanceFrame(0.16)), PoseViewAngle.diagonal45);
    expect(detectPoseViewAngle(stanceFrame(0.32)), PoseViewAngle.front);
  });

  test('telemetry follows the latest frame and resets when the body is lost', () {
    final analyzer = SquatAnalyzer(_config);
    expect(analyzer.telemetry.kneeDeg, isNull);
    expect(analyzer.telemetry.depthTargetDeg, 100);
    // Standing frames and the whole descent of one rep, stopping at the bottom.
    squatFrames([const RepSpec()]).take(60).forEach(analyzer.add);
    final live = analyzer.telemetry;
    expect(live.fullBodyVisible, isTrue);
    expect(live.kneeDeg, lessThanOrEqualTo(100));
    expect(live.torsoDeg, closeTo(30, 1));
    expect(live.depthReached, isTrue);
    analyzer.add(squatFrame(2100, 90, 30, 0, visibility: 0.1));
    expect(analyzer.telemetry.fullBodyVisible, isFalse);
    expect(analyzer.telemetry.kneeDeg, isNull);
    expect(analyzer.telemetry.torsoDeg, isNull);
    expect(analyzer.telemetry.depthReached, isFalse);
  });

  Widget livePage(PoseSource source, {int countdown = 3, bool still = false}) =>
      MaterialApp(
        theme: buildFitTheme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: still),
          child: child!,
        ),
        home: SquatLivePage(
          source: source,
          config: _config,
          countdownSeconds: countdown,
        ),
      );

  testWidgets('a 3-2-1 countdown runs before reps are counted', (tester) async {
    _size(tester);
    final source = _FakeSource(squatFrames([const RepSpec()]));
    await tester.pumpWidget(livePage(source));
    await tester.pump();
    await tester.pump();
    expect(find.text('3'), findsOneWidget);
    expect(find.text('Chuẩn bị vào tư thế…'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('2'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('1'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Chuẩn bị vào tư thế…'), findsNothing);
    // Frames sent during the countdown are not counted.
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('rep-count'))).data,
      '0',
    );
  });

  testWidgets('reduced motion and countdownSeconds 0 skip the countdown', (
    tester,
  ) async {
    _size(tester);
    for (final (countdown, still) in [(3, true), (0, false)]) {
      final source = _FakeSource(squatFrames([const RepSpec()]));
      await tester.pumpWidget(
        livePage(source, countdown: countdown, still: still),
      );
      await tester.pumpAndSettle();
      expect(find.text('Chuẩn bị vào tư thế…'), findsNothing);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('rep-count'))).data,
        '1',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('the HUD shows knee, torso, framing and depth', (tester) async {
    _size(tester);
    final source = _FakeSource(
      squatFrames([const RepSpec()]).take(60).toList(),
    );
    await tester.pumpWidget(livePage(source, countdown: 0));
    await tester.pumpAndSettle();
    expect(find.text('Đủ toàn thân'), findsOneWidget);
    expect(find.textContaining('Góc gối: '), findsOneWidget);
    expect(find.text('Thân: 30°'), findsOneWidget);
    expect(find.text('Đạt độ sâu'), findsOneWidget);
  });

  testWidgets('the result lists each rep with its measures', (tester) async {
    _size(tester, const Size(393, 2400));
    final analyzer = SquatAnalyzer(_config);
    squatFrames([
      const RepSpec(),
      const RepSpec(bottom: 105),
      const RepSpec(bottom: 105),
    ]).forEach(analyzer.add);
    final analysis = analyzer.finish();
    await tester.pumpWidget(
      MaterialApp(
        theme: buildFitTheme(),
        home: SquatResultPage(
          run: LiveRun(analysis, 24),
          exerciseName: 'Squat',
          onSave: (_) async {},
          onClear: () async {},
        ),
      ),
    );
    expect(find.text('Chi tiết từng lần'), findsOneWidget);
    for (final head in ['Lần', 'Góc gối', 'Thân', 'Nhịp', 'Kết quả']) {
      expect(find.text(head), findsOneWidget);
    }
    expect(find.text('Đạt'), findsOneWidget);
    expect(find.text('Chưa đủ sâu'), findsNWidgets(2));
    expect(find.text('SQ-DEPTH'), findsNothing);
    final pace = analysis.reps.first.descentSeconds
        .toStringAsFixed(1)
        .replaceAll('.', ',');
    expect(find.text('${pace}s'), findsWidgets);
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
