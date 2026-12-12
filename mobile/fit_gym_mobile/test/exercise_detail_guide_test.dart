import 'dart:convert';
import 'dart:io';

import 'package:fit_gym_mobile/core/network/api_client.dart';
import 'package:fit_gym_mobile/core/ui/exercise_infographic.dart';
import 'package:fit_gym_mobile/core/ui/fit_theme.dart';
import 'package:fit_gym_mobile/core/ui/muscle_groups.dart';
import 'package:fit_gym_mobile/features/member/exercises_page.dart';
import 'package:fit_gym_mobile/features/member/training_models.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// The Squat guide as the API serves it: the same expansion as docs/exercise-guides/build_migration.py.
Map<String, dynamic> _guide(String name) {
  final data = jsonDecode(
    File('../../docs/exercise-guides/guides.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final ex = Map<String, dynamic>.of(
    (data['exercises'] as Map<String, dynamic>)[name] as Map<String, dynamic>,
  );
  final muscles = data['muscles'] as Map<String, dynamic>;
  final keys = {
    ...ex['primary'] as List,
    ...ex['secondary'] as List,
    for (final p in ex['phases'] as List) ...[
      ...(p as Map)['contract'] as List,
      ...p['lengthen'] as List,
    ],
  };
  ex['muscles'] = [
    for (final k in keys) {...muscles[k] as Map<String, dynamic>, 'key': k},
  ];
  ex['safety'] = data['safety'];
  ex['refs'] = [
    for (final MapEntry(:key, :value)
        in (data['refs'] as Map<String, dynamic>).entries)
      {'n': int.parse(key), 'text': value},
  ];
  return ex;
}

/// A member API serving the cited Squat guide as exercise 1.
Future<ApiClient> _squatClient() async {
  final guide = _guide('Squat');
  final client = ApiClient(
    client: MockClient((request) async {
      if (request.url.path == '/api/auth/login') {
        return http.Response('{"accessToken":"member-token"}', 200);
      }
      if (request.url.path == '/api/member/exercises/1') {
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'maBaiTap': 1,
              'tenBaiTap': 'Squat',
              'nhomCoChinh': 'Chân',
              'hoTroAI': true,
              'dungCu': 'Barbell',
              'moTa': 'Hạ người rồi đứng lên',
              'guide': guide,
            }),
          ),
          200,
        );
      }
      return http.Response('not found', 404);
    }),
  );
  await client.login('member', 'secret');
  return client;
}

void main() {
  test('a motion clip is found only as <motion>.webp', () {
    const clip = 'assets/exercise_motions/squat.webp';
    expect(motionWebpAsset('squat', {clip}), clip);
    expect(motionWebpAsset('plank', {clip}), isNull);
    expect(
      motionWebpAsset('squat', {'assets/exercise_visuals/squat.png'}),
      isNull,
    );
  });

  testWidgets('a shipped motion clip plays at the top of the guide', (
    tester,
  ) async {
    final client = await _squatClient();
    debugExerciseVisualAssets = {'assets/exercise_motions/squat.webp'};
    addTearDown(() => debugExerciseVisualAssets = null);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildFitTheme(),
        home: ExerciseDetailPage(apiClient: client, id: 1),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ExerciseMotionVisual), findsOneWidget);
    // A small corner tag says it is an illustration; frames swap without a blank flash.
    expect(find.text('Chuyển động minh họa'), findsOneWidget);
    final clip = tester.widget<Image>(
      find.descendant(
        of: find.byType(ExerciseMotionVisual),
        matching: find.byType(Image),
      ),
    );
    expect(clip.gaplessPlayback, isTrue);
    expect(tester.takeException(), isNull);
  });

  test('every catalog guide parses and has a known motion', () {
    final names =
        ((jsonDecode(
                  File('../../docs/exercise-guides/guides.json')
                      .readAsStringSync(),
                ) as Map<String, dynamic>)['exercises']
                as Map<String, dynamic>)
            .keys;
    // 27 exercises: five bodyweight ones were swapped for gym lifts (refs 56 to 60).
    expect(names, hasLength(27));
    expect(exerciseMotionByName.keys.toSet(), names.toSet());
    for (final name in names) {
      final g = ExerciseGuide.fromJson(_guide(name));
      expect(exerciseMotionByName[name], g.motion, reason: name);
      expect(g.steps, isNotEmpty, reason: name);
      expect(g.muscles, isNotEmpty, reason: name);
      for (final m in g.muscles) {
        expect(guideMuscleGroups[m.key], isNotNull, reason: '$name: ${m.key}');
      }
      // Every cited source number resolves to a reference.
      for (final x in [...g.setup, ...g.steps, ...g.posture, ...g.notes]) {
        for (final n in x.src) {
          expect(g.refs.containsKey(n), isTrue, reason: '$name [$n]');
        }
      }
    }
  });

  test('the swapped-in exercises get their joint type', () {
    expect(exerciseKind('deadlift'), 'Compound');
    expect(exerciseKind('barbellRow'), 'Compound');
    // Face Pull moves the shoulder and the elbow.
    expect(exerciseKind('facePull'), 'Compound');
    for (final m in ['cableFly', 'overheadTriceps', 'calfRaise']) {
      expect(exerciseKind(m), 'Isolation', reason: m);
    }
    expect(exerciseKind('plank'), 'Core');
  });

  testWidgets(
    'a guided exercise without a clip shows the render, badges, muscles and collapsed sources',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      final client = await _squatClient();
      // The manifest is real file I/O that never settles under FakeAsync; inject what Squat ships.
      debugExerciseVisualAssets = {'assets/exercise_visuals/squat_stretch.png'};
      addTearDown(() => debugExerciseVisualAssets = null);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildFitTheme(),
          home: ExerciseDetailPage(apiClient: client, id: 1),
        ),
      );
      await tester.pumpAndSettle();

      // Squat ships an AI render, so the duplicate 2D map is dropped for the render card.
      expect(find.byKey(const ValueKey('worked-muscles')), findsNothing);
      expect(find.byKey(const ValueKey('muscle-visual')), findsOneWidget);
      expect(find.text('Lịch sử của bạn'), findsNothing);
      // No motion clip ships for Squat here: nothing takes its place.
      expect(find.byType(ExerciseMotionVisual), findsNothing);
      // Summary badges: group, single- or multi-joint, equipment.
      expect(find.text('Nhóm cơ chính'), findsOneWidget);
      expect(find.text('Compound'), findsOneWidget);
      // The equipment badge uses the short catalog label; the long text stays under the title.
      expect(find.text('Tạ đòn'), findsOneWidget);
      expect(find.text('Tư thế cần giữ'), findsOneWidget);
      expect(find.text('Lưng phẳng, ngực mở suốt động tác'), findsOneWidget);
      // The guide replaces the plain description.
      expect(find.text('Hạ người rồi đứng lên'), findsNothing);

      final quads = find.byKey(const ValueKey('muscle-quadriceps'));
      await tester.scrollUntilVisible(quads, 300);
      expect(
        find.descendant(of: quads, matching: find.text('Cơ chính')),
        findsOneWidget,
      );
      for (final label in ['Nguyên ủy: ', 'Bám tận: ', 'Chức năng: ']) {
        expect(
          find.descendant(
            of: quads,
            matching: find.textContaining(label, findRichText: true),
          ),
          findsOneWidget,
          reason: label,
        );
      }
      // The cards are plain text now: no hint about a model to tap.
      expect(find.textContaining('trên mô hình'), findsNothing);
      expect(
        find.descendant(of: quads, matching: find.byType(InkWell)),
        findsNothing,
      );

      await tester.scrollUntilVisible(find.text('Lưu ý an toàn'), 300);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('rep-table')),
        300,
      );
      expect(find.text('Tăng cơ'), findsOneWidget);
      // Sources sit last, collapsed; opening lists them numbered as in the steps' citations.
      final refs = find.textContaining('Nguồn tham khảo (');
      await tester.scrollUntilVisible(refs, 300);
      expect(find.byKey(const ValueKey('ref-2')), findsNothing);
      await tester.tap(refs);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.byKey(const ValueKey('ref-2')), 300);
      expect(find.textContaining('ACE Exercise Library'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  group('muscle render phases', () {
    const dir = 'assets/exercise_visuals/';
    test('both phases, one phase, single image, none', () {
      expect(
        musclePhaseImages('squat', {
          '${dir}squat_stretch.png',
          '${dir}squat_contract.png',
          '${dir}squat.png',
        }),
        [
          ('Pha duỗi cơ', '${dir}squat_stretch.png'),
          ('Pha co cơ', '${dir}squat_contract.png'),
        ],
      );
      // A missing phase falls back to the one that exists, not to the generic image.
      expect(
        musclePhaseImages('squat', {
          '${dir}squat_contract.png',
          '${dir}squat.png',
        }),
        [('Pha co cơ', '${dir}squat_contract.png')],
      );
      expect(musclePhaseImages('squat', {'${dir}squat.png'}), [
        ('', '${dir}squat.png'),
      ]);
      expect(musclePhaseImages('plank', {'${dir}squat.png'}), isEmpty);
    });

    test(
      'thumbnail render: contract, else stretch, else single, else none',
      () {
        final all = {
          '${dir}squat_stretch.png',
          '${dir}squat_contract.png',
          '${dir}squat.png',
        };
        expect(primaryVisualAsset('squat', all), '${dir}squat_contract.png');
        expect(
          primaryVisualAsset('squat', all..remove('${dir}squat_contract.png')),
          '${dir}squat_stretch.png',
        );
        expect(
          primaryVisualAsset('squat', {'${dir}squat.png'}),
          '${dir}squat.png',
        );
        expect(primaryVisualAsset('plank', all), isNull);
        expect(exerciseMotionByName, hasLength(27));
      },
    );

    testWidgets('thumbnail shows the AI render, else the fallback', (
      tester,
    ) async {
      debugExerciseVisualAssets = {'${dir}squat_stretch.png'};
      addTearDown(() => debugExerciseVisualAssets = null);
      const fallback = SizedBox(key: ValueKey('fallback'));
      Future<void> thumb(String name) async {
        await tester.pumpWidget(
          MaterialApp(
            home: ExerciseVisualThumb(exerciseName: name, fallback: fallback),
          ),
        );
        await tester.pump();
      }

      await thumb('Squat');
      expect(
        (tester.widget<Image>(find.byType(Image)).image as AssetImage)
            .assetName,
        primaryVisualAsset('squat', {'${dir}squat_stretch.png'}),
      );
      expect(find.byKey(const ValueKey('fallback')), findsNothing);

      await thumb('Plank');
      expect(find.byType(Image), findsNothing);
      expect(find.byKey(const ValueKey('fallback')), findsOneWidget);
    });

    Future<void> pump(WidgetTester tester, Set<String> assets) =>
        tester.pumpWidget(
          MaterialApp(
            theme: buildFitTheme(),
            home: Scaffold(
              body: SingleChildScrollView(
                child: ExerciseMuscleVisual(
                  motion: 'squat',
                  primary: const ['Đùi trước'],
                  secondary: const ['Đùi sau'],
                  assets: assets,
                ),
              ),
            ),
          ),
        );

    String shown(WidgetTester tester) =>
        ((tester
                    .widget<Image>(
                      find.descendant(
                        of: find.byKey(const ValueKey('muscle-visual')),
                        matching: find.byType(Image),
                      ),
                    )
                    .image)
                as AssetImage)
            .assetName;

    testWidgets('the switch flips between stretch and contract', (
      tester,
    ) async {
      await pump(tester, {
        '${dir}squat_stretch.png',
        '${dir}squat_contract.png',
      });
      await tester.pump();
      expect(shown(tester), '${dir}squat_stretch.png');
      await tester.tap(find.text('Pha co cơ'));
      await tester.pump();
      expect(shown(tester), '${dir}squat_contract.png');
      expect(
        find.text('Cơ chính: Đùi trước', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('Cơ phụ: Đùi sau', findRichText: true), findsOneWidget);

      // Tapping the render opens it full screen with pinch zoom.
      await tester.tap(find.bySemanticsLabel(RegExp('chạm để phóng to')));
      await tester.pumpAndSettle();
      expect(find.byType(InteractiveViewer), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('visual-close')));
      await tester.pumpAndSettle();
      expect(find.byType(InteractiveViewer), findsNothing);
    });

    testWidgets('the phase switch is at least 44 px tall on desktop density', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      await pump(tester, {
        '${dir}squat_stretch.png',
        '${dir}squat_contract.png',
      });
      await tester.pump();
      for (final label in ['Pha duỗi cơ', 'Pha co cơ']) {
        final segment = find
            .ancestor(
              of: find.text(label),
              matching: find.byWidgetPredicate(
                (w) => w is InkWell || w is TextButton,
              ),
            )
            .first;
        expect(
          tester.getSize(segment).height,
          greaterThanOrEqualTo(44),
          reason: label,
        );
      }
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('one phase shows without a switch; none hides the card', (
      tester,
    ) async {
      await pump(tester, {'${dir}squat_stretch.png'});
      await tester.pump();
      expect(find.byType(SegmentedButton<int>), findsNothing);
      expect(find.text('Pha duỗi cơ'), findsOneWidget);
      expect(shown(tester), '${dir}squat_stretch.png');

      await tester.pumpWidget(const SizedBox());
      await pump(tester, {});
      await tester.pump();
      expect(find.byKey(const ValueKey('muscle-visual')), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  test(
    'video: the exercise link wins, else a YouTube source the guide cites',
    () {
      final json = _guide('Lat Pulldown');
      // Uncited YouTube sources (other exercises' videos) are ignored; a cited one is used.
      (json['steps'] as List).first['src'] = [99];
      (json['refs'] as List).add({
        'n': 99,
        'text':
            'Demo, YouTube. Available: https://www.youtube.com/watch?v=cited',
      });
      final g = ExerciseGuide.fromJson(json);
      ExerciseDetail detail(String? url) => ExerciseDetail(
        id: 1,
        name: 'Lat Pulldown',
        muscleGroup: 'Lưng',
        supportsAi: false,
        videoUrl: url,
        guide: g,
      );
      expect(
        exerciseVideoUrl(detail('https://example.com/v')),
        'https://example.com/v',
      );
      expect(
        exerciseVideoUrl(detail(null)),
        'https://www.youtube.com/watch?v=cited',
      );
      // The real Lat Pulldown guide cites no video source: no button.
      final plain = ExerciseDetail(
        id: 1,
        name: 'Lat Pulldown',
        muscleGroup: 'Lưng',
        supportsAi: false,
        guide: ExerciseGuide.fromJson(_guide('Lat Pulldown')),
      );
      expect(exerciseVideoUrl(plain), isNull);
    },
  );
}
