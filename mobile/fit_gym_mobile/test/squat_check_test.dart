import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:fit_gym_mobile/core/network/api_client.dart';
import 'package:fit_gym_mobile/core/ui/fit_theme.dart';
import 'package:fit_gym_mobile/features/ai/ai_store.dart';
import 'package:fit_gym_mobile/features/ai/camera_pixels.dart';
import 'package:fit_gym_mobile/features/ai/clip_store.dart';
import 'package:fit_gym_mobile/features/ai/fault_stops.dart';
import 'package:fit_gym_mobile/features/ai/form_questions.dart';
import 'package:fit_gym_mobile/features/ai/pose_frame.dart';
import 'package:fit_gym_mobile/features/ai/pose_source.dart';
import 'package:fit_gym_mobile/features/ai/squat_analyzer.dart';
import 'package:fit_gym_mobile/features/ai/squat_check.dart';
import 'package:fit_gym_mobile/features/ai/squat_replay_page.dart';
import 'package:fit_gym_mobile/features/ai/video_analysis.dart';
import 'package:fit_gym_mobile/features/workout/workout_log_page.dart';
import 'package:fit_gym_mobile/features/workout/workout_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/cut_text.dart';
import 'support/squat_frames.dart';

final _config = SquatConfig.fromJson(
  jsonDecode(
    File('../../tools/ai_eval/luat/squat_rules.json').readAsStringSync(),
  ) as Map<String, dynamic>,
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
  int recordings = 0;
  String? clip;
  @override
  Future<void> startRecording() async => recordings++;
  @override
  Future<String?> stopRecording() async => clip;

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

  @override
  Future<bool> hasConsent() async => consent;
  @override
  Future<void> saveConsent() async => consent = true;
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

/// Notes what is kept without touching the disk.
class _FakeClips extends ClipStore {
  final saved = <int, String>{};
  @override
  Future<void> clean({DateTime? now, Directory? temp}) async {}
  @override
  Future<void> save(String path, int id) async => saved[id] = path;
}

/// Ends the set and leaves both questions unanswered.
Future<void> _stopAndSkip(WidgetTester tester) async {
  await tester.tap(find.text('Dừng và xem kết quả'));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text('Bỏ qua và xem kết quả'));
  await tester.tap(find.text('Bỏ qua và xem kết quả'));
  await tester.pumpAndSettle();
}

/// Pumps a launcher; returns a getter for the flow result.
Future<int? Function()> _launch(
  WidgetTester tester,
  ApiClient api,
  PoseSource source,
  AiLocalStore store, {
  int? sessionId = 3,
  ClipStore? clips,
  VideoAnalyzer? analyze,
  Future<String?> Function()? pickVideo,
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
              clips: clips ?? _FakeClips(),
              analyze: analyze ?? analyzeVideo,
              upload: pickVideo != null,
              pickVideo: pickVideo ?? pickOwnVideo,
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

SquatAnalysis clipAnalysis() {
  final analyzer = SquatAnalyzer(_config);
  squatFrames([
    const RepSpec(),
    const RepSpec(bottom: 125),
    const RepSpec(bottom: 125),
  ]).forEach(analyzer.add);
  final a = analyzer.finish();
  return a.withRecordedFrames([
    for (final f in a.frames)
      RecordedVideoFrame(ms: f.ms, width: 4, height: 3, rgb565: Uint16List(12)),
  ]);
}

void main() {
  setUpAll(loadAppFonts);
  test('rules come from the API and correctives are posted to it', () async {
    final rulesJson = File('../../tools/ai_eval/luat/squat_rules.json')
        .readAsStringSync();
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
    expect(config.version, 'luat-1.4');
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
      const RepSpec(bottom: 125),
      const RepSpec(bottom: 125),
    ]).forEach(analyzer.add);
    final added = <(String, int)>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: buildFitTheme(),
        home: SquatResultPage(
          run: LiveRun(analyzer.finish(), 24),
          exerciseName: 'Squat',
          onSave: (_) async => true,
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

  Future<void> showResult(
    WidgetTester tester,
    List<RepSpec> reps,
    String? pain,
  ) async {
    _size(tester, const Size(360, 2400));
    final analyzer = SquatAnalyzer(_config);
    squatFrames(reps).forEach(analyzer.add);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildFitTheme(),
        home: SquatResultPage(
          run: LiveRun(analyzer.finish(), 24),
          exerciseName: 'Squat',
          pain: pain,
          onSave: (_) async => true,
          onClear: () async {},
          onAddFix: (_, _) async {},
        ),
      ),
    );
  }

  const shallow = [RepSpec(bottom: 125), RepSpec(bottom: 125)];

  testWidgets('no result label is cut on a 360 px phone', (tester) async {
    await showResult(tester, shallow, null);
    expect(find.byKey(const ValueKey('manual-count')), findsOneWidget);
    expect(cutTexts(tester), isEmpty);
  });

  testWidgets('pain shows a warning and no extra exercises, faults stay', (
    tester,
  ) async {
    for (final pain in painAreas.skip(1)) {
      await showResult(tester, shallow, pain);
      expect(find.text('Bạn báo đau: ${pain.toLowerCase()}'), findsOneWidget);
      expect(find.textContaining('nên đi khám'), findsOneWidget);
      expect(find.text('Xuống chưa đủ sâu'), findsOneWidget);
      expect(find.text('Kế hoạch cải thiện'), findsNothing);
      expect(find.text('Thêm vào buổi tập tới'), findsNothing);
    }
  });

  testWidgets('the pain warning shows even when no rep was counted', (
    tester,
  ) async {
    await showResult(tester, const [RepSpec(bottom: 150)], 'Đầu gối');
    expect(find.text('0 lần'), findsOneWidget);
    expect(find.text('Bạn báo đau: đầu gối'), findsOneWidget);
  });

  testWidgets('no pain or no answer keeps the plan and shows no warning', (
    tester,
  ) async {
    for (final pain in [null, 'Không đau']) {
      await showResult(tester, shallow, pain);
      expect(find.textContaining('Bạn báo đau'), findsNothing);
      expect(find.text('Kế hoạch cải thiện'), findsOneWidget);
    }
  });

  testWidgets('too few reps give the reason, not a score out of 0 or 1', (
    tester,
  ) async {
    await showResult(tester, const [RepSpec()], null);
    expect(find.text('Không đánh giá được'), findsOneWidget);
    expect(find.textContaining('Mới đếm được 1 lần'), findsOneWidget);
    expect(find.textContaining('Đạt 1/1'), findsNothing);
    expect(find.text('Kế hoạch cải thiện'), findsNothing);

    await showResult(tester, const [RepSpec(bottom: 150)], null);
    expect(find.textContaining('Gối mới gập tới 151°'), findsOneWidget);
    expect(find.textContaining('Đạt 0/0'), findsNothing);
    expect(find.textContaining('Đứng nghiêng'), findsOneWidget);
  });

  testWidgets('one wrong rep in a set that passes is named, without a plan', (
    tester,
  ) async {
    await showResult(tester, const [
      RepSpec(),
      RepSpec(bottom: 125),
      RepSpec(),
    ], null);
    expect(find.text('Lỗi gặp ở một lần'), findsOneWidget);
    expect(find.text('Cần sửa'), findsNothing);
    expect(find.text('Xuống chưa đủ sâu'), findsOneWidget);
    expect(find.text('Lần 2'), findsOneWidget);
    expect(find.text('Kế hoạch cải thiện'), findsNothing);
  });

  testWidgets('hints have their own section and the rep still passes', (
    tester,
  ) async {
    await showResult(tester, const [
      RepSpec(),
      RepSpec(bottom: 110),
      RepSpec(),
    ], null);
    expect(find.text('Gợi ý'), findsOneWidget);
    expect(find.text('Có thể xuống sâu hơn ở lần 2.'), findsOneWidget);
    expect(find.textContaining('Đạt 3/3'), findsOneWidget);
    expect(find.text('Đạt, xuống sâu hơn được'), findsOneWidget);
    expect(find.text('Cần sửa'), findsNothing);
    expect(
      find.textContaining('Quay ngang không thấy gối chụm'),
      findsOneWidget,
    );
  });

  testWidgets('a third kind of fault is named in one line', (tester) async {
    await showResult(tester, const [
      RepSpec(torso: 62),
      RepSpec(bottom: 125),
      RepSpec(heelRise: 0.1, shin: 45),
      RepSpec(),
    ], null);
    expect(find.text('Cần sửa'), findsOneWidget);
    expect(find.textContaining('Còn gặp: '), findsOneWidget);
  });

  test('each camera side says what it cannot see', () {
    expect(viewLimit(PoseViewAngle.side), contains('Quay ngang'));
    expect(viewLimit(PoseViewAngle.diagonal45), contains('Quay chéo'));
    expect(viewLimit(PoseViewAngle.front), contains('Quay chính diện'));
  });

  test('every rep is sent with its shin lean and what was found in it', () {
    final analyzer = SquatAnalyzer(_config);
    squatFrames(const [RepSpec(), RepSpec(bottom: 125, shin: 45), RepSpec()])
        .forEach(analyzer.add);
    final a = analyzer.finish();
    final sent = repDetails(a);
    expect(sent[0]['faults'], isEmpty);
    expect(sent[1]['faults'], ['SQ-DEPTH', 'SQ-KNEE-FORWARD']);
    expect(sent[1]['passed'], isFalse);
    expect(sent[1]['shinDeg'], inInclusiveRange(35, 45));
    // The totals per rule are the same reps counted again.
    for (final f in faultCounts(a, _config)) {
      final reps = sent.where((r) => (r['faults'] as List).contains(f.code));
      expect(f.count, reps.length, reason: f.code);
    }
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
    await _stopAndSkip(tester);
    expect(source.stopped, isTrue);
    expect(find.text('3 lần'), findsOneWidget);
    expect(find.textContaining('Kết quả thử nghiệm'), findsWidgets);
    await tester.enterText(find.byKey(const ValueKey('manual-count')), '3');
    await tester.scrollUntilVisible(
      find.text('Lưu vào buổi tập'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Lưu vào buổi tập'));
    await tester.pumpAndSettle();
    expect(posts.single['exerciseId'], 1);
    expect(posts.single['reps'], 3);
    expect(posts.single['modelVersion'], 'mediapipe-pose-lite + luat-1.4');
    expect(posts.single['confidence'], closeTo(0.9, 0.01));
    // The accuracy data goes to SQL with the analysis, not to a CSV on the phone.
    expect(posts.single['_path'], '/api/member/training-sessions/3/analyses');
    expect(posts.single['manualReps'], 3);
    expect(posts.single['fps'], isA<num>());
    expect(posts.single['device'], isNotEmpty);
    expect([
      for (final f in posts.single['faults'] as List) f['code'],
    ], contains('SQ-DEPTH'));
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
    await _stopAndSkip(tester);
    expect(find.text('Lưu vào buổi tập'), findsNothing);
    await tester.ensureVisible(find.text('Lưu kết quả'));
    await tester.tap(find.text('Lưu kết quả'));
    await tester.pumpAndSettle();
    expect(posts.single['_path'], '/api/member/analyses');
    expect(posts.single['reps'], 2);
    expect(result(), 2);
  });

  testWidgets('the consent page says where the clip goes and for how long', (
    tester,
  ) async {
    _size(tester, const Size(393, 1400));
    await _launch(tester, await _api([]), _FakeSource([]), _FakeStore());
    expect(find.textContaining('không gửi lên máy chủ'), findsOneWidget);
    expect(find.textContaining('giữ trong app 14 ngày'), findsOneWidget);
    expect(find.textContaining('Không lưu hình'), findsNothing);
  });

  testWidgets('the answers and every rep are saved with the check', (
    tester,
  ) async {
    _size(tester, const Size(393, 1600));
    final posts = <Map<String, dynamic>>[];
    final source = _FakeSource(
      squatFrames([
        const RepSpec(),
        const RepSpec(bottom: 125),
        const RepSpec(),
      ]),
    );
    await _launch(tester, await _api(posts), source, _FakeStore(consent: true));
    expect(source.recordings, 1);
    await tester.tap(find.text('Dừng và xem kết quả'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đầu gối'));
    await tester.pumpAndSettle();
    expect(find.textContaining('nên đi khám'), findsOneWidget);
    await tester.ensureVisible(find.text('Chưa thấy mỏi'));
    await tester.tap(find.text('Chưa thấy mỏi'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Xem kết quả'));
    await tester.tap(find.text('Xem kết quả'));
    await tester.pumpAndSettle();
    expect(find.text('Bạn báo đau: đầu gối'), findsOneWidget);
    await tester.ensureVisible(find.text('Lưu vào buổi tập'));
    await tester.tap(find.text('Lưu vào buổi tập'));
    await tester.pumpAndSettle();
    final post = posts.single;
    expect(post['painArea'], 'Đầu gối');
    expect(post['tiredArea'], 'Chưa thấy mỏi');
    final reps = (post['repDetails'] as List).cast<Map<String, dynamic>>();
    expect(reps.length, post['reps']);
    expect(reps.length, 3);
    expect(
      [for (final r in reps) r['index']],
      [for (var i = 1; i <= reps.length; i++) i],
    );
    expect(reps.first['kneeDeg'], inInclusiveRange(0, 180));
  });

  test('a pace nobody saw is sent as unknown, not as a number', () {
    SquatRep rep(bool seen) => SquatRep(
      index: 1,
      startMs: 0,
      bottomMs: 1500,
      endMs: 3000,
      descentSeen: seen,
      values: const {'minKneeDeg': 90},
    );
    double? sent(bool seen) =>
        repDetails(analyzeReps(_config, [rep(seen)], const [], 1))
                .single['descentSeconds']
            as double?;
    expect(sent(true), 1.5);
    expect(sent(false), isNull);
  });

  testWidgets('the result comes from the clip, and only a saved clip is kept', (
    tester,
  ) async {
    _size(tester);
    for (final save in [true, false]) {
      final posts = <Map<String, dynamic>>[];
      final clips = _FakeClips();
      final source = _FakeSource(squatFrames(List.filled(3, const RepSpec())))
        ..clip = 'no-such-folder/camera_desktop_video_1.mp4';
      await _launch(
        tester,
        await _api(posts),
        source,
        _FakeStore(consent: true),
        clips: clips,
        analyze: (path, analyzer, {onProgress, cancelled}) async {
          squatFrames(List.filled(2, const RepSpec())).forEach(analyzer.add);
          return analyzer.finish();
        },
      );
      await _stopAndSkip(tester);
      expect(find.text('2 lần'), findsOneWidget);
      if (save) {
        await tester.ensureVisible(find.text('Lưu vào buổi tập'));
        await tester.tap(find.text('Lưu vào buổi tập'));
        await tester.pumpAndSettle();
        expect(posts.single['reps'], 2);
        expect(clips.saved, {9: source.clip});
      } else {
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(posts, isEmpty);
        expect(clips.saved, isEmpty);
      }
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('an own video is judged, copied, and never deleted', (
    tester,
  ) async {
    _size(tester);
    final dir = Directory.systemTemp.createTempSync('fitgym_own');
    addTearDown(() => dir.deleteSync(recursive: true));
    final own = File('${dir.path}/tap_chan.mp4')..writeAsBytesSync([1, 2]);
    final posts = <Map<String, dynamic>>[];
    final clips = _FakeClips();
    final source = _FakeSource(const []);
    final result = await _launch(
      tester,
      await _api(posts),
      source,
      _FakeStore(consent: true),
      sessionId: null,
      clips: clips,
      pickVideo: () async => own.path,
      analyze: (path, analyzer, {onProgress, cancelled}) async {
        squatFrames(List.filled(2, const RepSpec())).forEach(analyzer.add);
        return analyzer.finish();
      },
    );
    await tester.tap(find.text('Bỏ qua và xem kết quả'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Lưu kết quả'));
    await tester.tap(find.text('Lưu kết quả'));
    await tester.pumpAndSettle();
    expect(source.started, isFalse);
    expect(result(), 2);
    expect(posts.single['device'], 'Video tải lên');
    expect(posts.single.containsKey('fps'), isFalse);
    expect(clips.saved, {9: own.path});
    // Real file work ends outside the fake clock.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    expect(own.existsSync(), isTrue);
  });

  testWidgets(
    'a video that cannot be used says why, a cancelled pick does nothing',
    (tester) async {
      _size(tester);
      await _launch(
        tester,
        await _api([]),
        _FakeSource(const []),
        _FakeStore(consent: true),
        pickVideo: () async => 'long.mp4',
        analyze: (path, analyzer, {onProgress, cancelled}) async =>
            throw const FormatException('Video dài quá 2 phút.'),
      );
      expect(find.text('Video dài quá 2 phút.'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      final result = await _launch(
        tester,
        await _api([]),
        _FakeSource(const []),
        _FakeStore(consent: true),
        pickVideo: () async => null,
      );
      expect(find.text('open'), findsOneWidget);
      expect(result(), isNull);
    },
  );

  testWidgets('an unreadable clip falls back to the live result', (
    tester,
  ) async {
    _size(tester);
    final source = _FakeSource(squatFrames(List.filled(3, const RepSpec())))
      ..clip = 'no-such-folder/camera_desktop_video_1.mp4';
    await _launch(
      tester,
      await _api([]),
      source,
      _FakeStore(consent: true),
      analyze: (path, analyzer, {onProgress, cancelled}) async =>
          throw const FormatException('broken'),
    );
    await _stopAndSkip(tester);
    expect(find.text('3 lần'), findsOneWidget);
  });

  testWidgets('the replay goes to each fault in turn and steps one picture', (
    tester,
  ) async {
    _size(tester, const Size(360, 780));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildFitTheme(),
        home: SquatReplayPage(analysis: clipAnalysis(), initialRepIndex: null),
      ),
    );
    await tester.pump();
    double at() => tester.widget<Slider>(find.byType(Slider)).value;
    final seen = <double>[];
    for (var i = 0; i < 3; i++) {
      await tester.ensureVisible(find.text('Lỗi kế tiếp'));
      await tester.tap(find.text('Lỗi kế tiếp'));
      await tester.pump();
      seen.add(at());
    }
    expect(seen[1], greaterThan(seen[0]));
    expect(seen[2], seen[0]);
    await tester.tap(find.byTooltip('Tiến một hình'));
    await tester.pump();
    expect(at(), greaterThan(seen[0]));
    await tester.tap(find.byTooltip('Lùi một hình'));
    await tester.pump();
    expect(at(), seen[0]);
    expect(tester.takeException(), isNull);
  });

  test('a rep that alone misses the depth fails and is named', () {
    final analyzer = SquatAnalyzer(_config);
    squatFrames([const RepSpec(), const RepSpec(bottom: 125), const RepSpec()])
        .forEach(analyzer.add);
    final a = analyzer.finish();
    expect(a.reps.length, 3);
    expect(a.faults.single.reps, [2]);
    expect(a.verdict, FormVerdict.pass);
    expect(a.repPassed(1), isTrue);
    expect(a.repPassed(2), isFalse);
    expect(a.passedReps, 2);
    expect(faultStops(a).single.rep.index, 2);
  });

  test('an angle within 5 degrees of its limit is near, a time never is', () {
    SquatRule rule(String code) =>
        _config.rules.firstWhere((r) => r.code == code);
    final depth = rule('SQ-DEPTH');
    expect(depth.isNear(depth.max! - 5), isTrue);
    expect(depth.isNear(depth.max! + 5), isTrue);
    expect(depth.isNear(depth.max! - 5.1), isFalse);
    expect(rule('SQ-TEMPO').isNear(rule('SQ-TEMPO').min!), isFalse);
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
        const RepSpec(bottom: 125),
        const RepSpec(bottom: 125),
      ]),
    );
    await _launch(tester, await _api([]), source, _FakeStore(consent: true));
    await _stopAndSkip(tester);
    expect(find.text('Xuống chưa đủ sâu'), findsOneWidget);
    expect(find.textContaining('Ngồi hông ra sau'), findsOneWidget);
    expect(find.textContaining('Lần 2'), findsOneWidget);
  });

  testWidgets('replay draws the model and switches modes at 360 px', (
    tester,
  ) async {
    _size(tester, const Size(360, 780));
    final analyzer = SquatAnalyzer(_config);
    squatFrames([const RepSpec(), const RepSpec(bottom: 125)])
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

  testWidgets('a picked rep plays its clip and freezes on the fault', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    _size(tester, const Size(360, 780));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildFitTheme(),
        home: SquatReplayPage(analysis: clipAnalysis(), initialRepIndex: 2),
      ),
    );
    await tester.pump();
    expect(find.textContaining('khung xương'), findsNothing);
    expect(find.byTooltip('Tạm dừng'), findsOneWidget);
    final marked = find.bySemanticsLabel(RegExp('Lỗi trên clip: Chưa đủ sâu'));
    var waited = 0;
    while (marked.evaluate().isEmpty && waited < 10000) {
      await tester.pump(const Duration(milliseconds: 33));
      waited += 33;
    }
    expect(marked, findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(marked, findsOneWidget);
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 33));
    }
    expect(marked, findsNothing);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  test('stops sit at the bottom of the flagged reps only', () {
    final a = clipAnalysis();
    final stops = faultStops(a);
    expect(stops.map((s) => s.rep.index), [2, 3]);
    expect(stops.map((s) => s.ms), [a.reps[1].bottomMs, a.reps[2].bottomMs]);
    expect(stops.first.faults.single.code, 'SQ-DEPTH');
  });

  test('the replay clock slows down, holds, then goes on', () {
    final clock = ReplayClock([1000], 0)..advance(100, 1);
    expect(clock.ms, 100);
    clock
      ..ms = 600
      ..advance(100, 1);
    expect(clock.ms, closeTo(650, 0.01));
    clock.advance(5000, 1);
    expect(clock.ms, 1000);
    clock.advance(ReplayClock.holdMs - 1, 1);
    expect(clock.ms, 1000);
    clock
      ..advance(1, 1)
      ..advance(100, 1);
    expect(clock.ms, 1100);
  });

  test('16-bit clip pixels come back as BGRA', () {
    final frame = RecordedVideoFrame(
      ms: 0,
      width: 3,
      height: 1,
      rgb565: Uint16List.fromList([0xF800, 0x07E0, 0xFFFF]),
    );
    expect(frame.toBgra(), [
      0,
      0,
      255,
      255,
      0,
      255,
      0,
      255,
      255,
      255,
      255,
      255,
    ]);
  });

  test('clip pictures keep the shape of the camera', () {
    expect(clipSize(640, 480), (240, 180));
    expect(clipSize(1280, 720), (320, 180));
    expect(clipSize(480, 720), (180, 270));
  });

  test('a full clip buffer keeps the first rep', () {
    final clips = [for (var i = 0; i < 7; i++) i];
    thinOut(clips);
    expect(clips, [0, 2, 4, 6]);
  });

  test(
    'replay mannequin sorts body parts back-to-front and tracks rotation',
    () {
      final frame = squatFrame(1000, 95, 28, 0);
      final frontRight = replayMannequinParts(frame, yaw: 0.6, pitch: 0.15);
      expect(frontRight.length, greaterThanOrEqualTo(12));
      // Parts must be sorted by depth ascending (farther drawn first, nearer on top).
      for (var i = 1; i < frontRight.length; i++) {
        expect(
          frontRight[i].depth,
          greaterThanOrEqualTo(frontRight[i - 1].depth),
        );
      }
      final ids = frontRight.map((p) => p.id).toSet();
      expect(
        ids,
        containsAll(['torso', 'head', 'thighL', 'thighR', 'calfL', 'calfR']),
      );

      final flipped = replayMannequinParts(
        frame,
        yaw: 0.6 + 3.1415926535,
        pitch: 0.15,
      );
      final depthL0 = frontRight.firstWhere((p) => p.id == 'thighL').depth;
      final depthR0 = frontRight.firstWhere((p) => p.id == 'thighR').depth;
      final depthL1 = flipped.firstWhere((p) => p.id == 'thighL').depth;
      final depthR1 = flipped.firstWhere((p) => p.id == 'thighR').depth;
      // Rotating 180 degrees flips which thigh is nearer to the camera.
      expect((depthL0 - depthR0) * (depthL1 - depthR1), lessThanOrEqualTo(0));
    },
  );

  test('the descent is timed from standing, not from a half-bent knee', () {
    // Knee angles every 80 ms traced from a real squat clip; its bottom is at 1.48 s.
    const traced = [
      177, 176, 176, 175, 173, 170, 166, 162, 157, 149, 143, 130, 119, //
      113, 99, 93, 72, 54, 47, 51, 67, 87, 99, 114, 127, 142, 158, 167, 175,
    ];
    final analyzer = SquatAnalyzer(_config);
    var ms = 0;
    for (var i = 0; i < traced.length - 1; i++) {
      for (final part in [0.0, 0.5]) {
        final knee = traced[i] + (traced[i + 1] - traced[i]) * part;
        analyzer.add(squatFrame(ms, knee, 20, 0));
        ms += 40;
      }
    }
    final rep = analyzer.finish().reps.single;
    expect(rep.descentSeconds, inInclusiveRange(1.0, 1.35));
  });

  test(
    'rep 1 descentSeconds ignores long standing wait before squatting down',
    () {
      final analyzer = SquatAnalyzer(_config);
      // 10 seconds of standing with slight knee bend (145 deg, below standAboveDeg=150)
      // before actually descending into rep 1.
      final frames = <PoseFrame>[
        squatFrame(0, 170, 5, 0),
        for (var t = 1000; t <= 10000; t += 1000) squatFrame(t, 145, 8, 0),
        for (final f in squatFrames([const RepSpec()]))
          PoseFrame(f.ms + 10500, f.joints, f.world),
      ];
      for (final f in frames) {
        analyzer.add(f);
      }
      final result = analyzer.finish();
      expect(result.reps, hasLength(1));
      expect(result.reps.single.descentSeconds, lessThan(4.0));
    },
  );

  test('SQ-HEEL ignores single-frame jitter and requires sustained rise', () {
    final analyzer = SquatAnalyzer(_config);
    // 2 reps with small heel jitter (0.025 of the picture is 0.05 of the leg): must NOT flag SQ-HEEL.
    squatFrames([
      const RepSpec(heelRise: 0.025),
      const RepSpec(heelRise: 0.025),
    ]).forEach(analyzer.add);
    final clean = analyzer.finish();
    expect(clean.allFaults.where((f) => f.code == 'SQ-HEEL'), isEmpty);

    // 2 reps with sustained heel rise (0.19 of the leg, limit 0.12), shin far forward: MUST flag SQ-HEEL.
    final analyzer2 = SquatAnalyzer(_config);
    squatFrames(List.filled(2, const RepSpec(heelRise: 0.1, shin: 45)))
        .forEach(analyzer2.add);
    final flagged = analyzer2.finish();
    expect(flagged.allFaults.where((f) => f.code == 'SQ-HEEL'), hasLength(1));
  });

  test(
    'detectPoseViewAngle classifies side, diagonal45, and front stances',
    () {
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
    },
  );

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
      const RepSpec(bottom: 125),
      const RepSpec(bottom: 125),
      const RepSpec(),
    ]).forEach(analyzer.add);
    final analysis = analyzer.finish();
    await tester.pumpWidget(
      MaterialApp(
        theme: buildFitTheme(),
        home: SquatResultPage(
          run: LiveRun(analysis, 24),
          exerciseName: 'Squat',
          onSave: (_) async => true,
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
    expect(find.text(analysis.reps.first.pace), findsWidgets);
    expect(find.textContaining('không chấm nhịp'), findsNothing);
  });

  testWidgets('an unknown pace is explained under the rep table', (
    tester,
  ) async {
    _size(tester, const Size(393, 2400));
    const rep = SquatRep(
      index: 1,
      startMs: 0,
      bottomMs: 1500,
      endMs: 3000,
      descentSeen: false,
      values: {'minKneeDeg': 90},
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: buildFitTheme(),
        home: SquatResultPage(
          run: LiveRun(analyzeReps(_config, [rep], const [], 1), 24),
          exerciseName: 'Squat',
          onSave: (_) async => true,
          onClear: () async {},
        ),
      ),
    );
    expect(find.text('--'), findsWidgets);
    expect(find.textContaining('không chấm nhịp'), findsOneWidget);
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
