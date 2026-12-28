import 'dart:convert';
import 'dart:io';

import 'package:fit_gym_mobile/core/network/api_client.dart';
import 'package:fit_gym_mobile/core/ui/fit_theme.dart';
import 'package:fit_gym_mobile/features/ai/ai_history_page.dart';
import 'package:fit_gym_mobile/features/ai/clip_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/squat_frames.dart';

class _FakeClips extends ClipStore {
  _FakeClips(this.kept);
  final Set<int> kept;
  final exported = <int, String>{};
  @override
  Future<void> clean({DateTime? now, Directory? temp}) async {}
  @override
  Future<Set<int>> ids() async => kept;
  @override
  Future<File?> find(int id) async => File('$id.mp4');
  @override
  Future<String> export(int id, String name) async {
    exported[id] = name;
    return 'D:/Downloads/$name';
  }
}

Map<String, dynamic> _row(
  int id, {
  String name = 'Squat',
  int? passed,
  String rules = 'luat-1.3',
}) => {
  'id': id,
  'sessionId': null,
  'sessionDate': null,
  'analyzedUtc': '2026-12-26T03:05:00',
  'exerciseId': 144,
  'exerciseName': name,
  'reps': 8,
  'confidence': 0.91,
  'note': null,
  'passedReps': passed,
  'painArea': passed == null ? null : 'Đầu gối',
  'tiredArea': passed == null ? null : 'Chưa thấy mỏi',
  'modelVersion': 'mediapipe-pose-lite + $rules',
};

const _exercises = [
  {
    'maBaiTap': 150,
    'tenBaiTap': 'Bulgarian Split Squat',
    'nhomCoChinh': 'Đùi',
    'dungCu': null,
    'hoTroAI': false,
  },
  {
    'maBaiTap': 144,
    'tenBaiTap': 'Squat',
    'nhomCoChinh': 'Đùi',
    'dungCu': null,
    'hoTroAI': true,
  },
];

void main() {
  testWidgets('an old clip judged by new rules says so', (tester) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final rules = File('../../tools/ai_eval/luat/squat_rules.json')
        .readAsStringSync();
    final api = ApiClient(
      client: MockClient(
        (r) async => http.Response.bytes(
          utf8.encode(switch (r.url.path) {
            '/api/auth/login' => '{"accessToken":"t"}',
            '/api/member/exercises/144/ai-rules' => rules,
            _ => jsonEncode([_row(30), _row(31, rules: 'luat-1.4')]),
          }),
          200,
        ),
      ),
    );
    await api.login('m', 'p');
    await tester.pumpWidget(
      MaterialApp(
        theme: buildFitTheme(),
        home: AiHistoryPage(
          apiClient: api,
          clips: _FakeClips({30, 31}),
          analyze: (path, analyzer, {onProgress, cancelled}) async {
            squatFrames(List.filled(2, const RepSpec())).forEach(analyzer.add);
            return analyzer.finish();
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final (at, old) in [(0, true), (1, false)]) {
      await tester.ensureVisible(find.text('Xem lại clip').at(at));
      await tester.tap(find.text('Xem lại clip').at(at));
      await tester.pumpAndSettle();
      expect(find.text('Xem lại động tác'), findsOneWidget);
      expect(
        find.textContaining('Chấm lại theo luat-1.4'),
        old ? findsOneWidget : findsNothing,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('history shows Squat checks, answers, and clips still here', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final rows = [_row(30, passed: 6), _row(20), _row(10, name: 'Push-up')];
    final api = ApiClient(
      client: MockClient(
        (r) async => r.url.path == '/api/auth/login'
            ? http.Response('{"accessToken":"t"}', 200)
            : http.Response.bytes(
                utf8.encode(
                  jsonEncode(
                    r.url.path == '/api/member/exercises' ? _exercises : rows,
                  ),
                ),
                200,
              ),
      ),
    );
    await api.login('m', 'p');
    final clips = _FakeClips({30, 10});
    final uploadedFor = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: buildFitTheme(),
        home: AiHistoryPage(
          apiClient: api,
          clips: clips,
          upload: (_, id) async {
            uploadedFor.add(id);
            rows.insert(0, _row(31, passed: 8));
            return 8;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Push-up'), findsNothing);
    expect(find.text('Squat'), findsNWidgets(2));
    // The total ring leaves out the check that has no reps stored one by one.
    expect(find.text('6/8'), findsNWidgets(2));
    expect(find.text('--'), findsOneWidget);
    expect(
      find.textContaining('Vòng tròn chỉ tính 8 Reps có lưu số đo từng lần'),
      findsOneWidget,
    );
    expect(find.text('Tập thử 26/12/2026'), findsNWidgets(2));
    expect(find.text('Đau: đầu gối · Chưa thấy mỏi'), findsOneWidget);
    expect(find.text('Xem lại clip'), findsOneWidget);
    expect(find.text('Clip tự xóa ngày 09/01/2027'), findsOneWidget);

    expect(find.textContaining('Không có clip trên máy này'), findsOneWidget);

    await tester.tap(find.text('Tải về máy'));
    await tester.pumpAndSettle();
    expect(clips.exported.keys, [30]);
    expect(clips.exported[30], matches(r'^Squat_\d{8}_\d{4}_30\.mp4$'));
    expect(find.textContaining('Đã tải về'), findsOneWidget);

    // The new check shows up without leaving the page.
    await tester.tap(find.text('Tải video Squat lên'));
    await tester.pumpAndSettle();
    expect(uploadedFor, [144]);
    expect(find.text('Squat'), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });
}
