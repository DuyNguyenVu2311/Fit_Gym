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
              'goiYMucTieu': [
                {'tenMucTieu': 'Giảm mỡ', 'soHiep': 3, 'soLanToiThieu': 12, 'soLanToiDa': 15, 'nghiGiay': 45},
                {'tenMucTieu': 'Tăng cơ', 'soHiep': 3, 'soLanToiThieu': 6, 'soLanToiDa': 8, 'nghiGiay': 120},
                {'tenMucTieu': 'Duy trì sức khỏe', 'soHiep': 2, 'soLanToiThieu': 8, 'soLanToiDa': 12, 'nghiGiay': 90},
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
  return client;
}

void main() {
  test('the separate motion clips are no longer bundled', () {
    expect(
      File('pubspec.yaml').readAsStringSync(),
      isNot(contains('exercise_motions')),
    );
    expect(Directory('assets/exercise_motions').existsSync(), isFalse);
  });

  test('alternatives are listed for barbell, machine and cable lifts only', () {
    expect(
      exerciseAlternativesByMotion['squat'],
      'Bodyweight Squat, Dumbbell Goblet Squat, Leg Press',
    );
    expect(exerciseAlternativesByMotion, hasLength(19));
    expect(exerciseAlternativesByMotion['pushUp'], isNull);
    // Every key is a real catalog motion.
    expect(
      exerciseMotionByName.values.toSet().containsAll(
        exerciseAlternativesByMotion.keys,
      ),
      isTrue,
    );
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
    expect(exerciseKind('cableCrunch'), 'Core');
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
      // Summary pills: group, single- or multi-joint, equipment.
      expect(find.text('Chân'), findsOneWidget);
      expect(find.text('Compound'), findsOneWidget);
      expect(find.text('Tạ đòn'), findsOneWidget);
      // Tab 0 (Hướng dẫn): steps, breathing, rep table.
      expect(find.text('Tư thế cần giữ'), findsOneWidget);
      expect(find.text('Lưng phẳng, ngực mở suốt động tác'), findsOneWidget);
      expect(find.text('Hạ người rồi đứng lên'), findsNothing);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('rep-table')),
        300,
      );
      expect(find.text('Tăng cơ'), findsOneWidget);
      expect(find.text('Duy trì sức khỏe'), findsOneWidget);
      expect(find.text('6–8'), findsOneWidget);
      expect(find.text('120 giây'), findsOneWidget);
      expect(find.text('Tăng sức mạnh'), findsNothing);

      // Tab 1 (Lỗi & Mẹo): mistakes, tips, alternatives, safety.
      final tipsTab = find.byKey(const ValueKey('guide-tab-tips'));
      await tester.scrollUntilVisible(tipsTab, -300);
      await tester.ensureVisible(tipsTab);
      await tester.tap(tipsTab);
      await tester.pumpAndSettle();
      final alt = find.byKey(const ValueKey('alternatives'));
      await tester.scrollUntilVisible(alt, 300);
      expect(
        find.descendant(
          of: alt,
          matching: find.text(
            'Bài thay thế: Bodyweight Squat, Dumbbell Goblet Squat, Leg Press',
            findRichText: true,
          ),
        ),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(find.text('Lưu ý an toàn'), 300);

      // Tab 2 (Giải phẫu): muscles and collapsed sources.
      final anatomyTab = find.byKey(const ValueKey('guide-tab-anatomy'));
      await tester.scrollUntilVisible(anatomyTab, -300);
      await tester.ensureVisible(anatomyTab);
      await tester.tap(anatomyTab);
      await tester.pumpAndSettle();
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
      expect(find.textContaining('trên mô hình'), findsNothing);
      expect(
        find.descendant(of: quads, matching: find.byType(InkWell)),
        findsNothing,
      );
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
    const stretch = ('Stretch (Duỗi)', '${dir}squat_stretch.png');
    const mid = ('Mid-range (Giữa)', '${dir}squat_mid.png');
    const contract = ('Contract (Co)', '${dir}squat_contract.png');

    test('three phases, two, one, single image, none', () {
      expect(
        musclePhaseImages('squat', {
          stretch.$2,
          mid.$2,
          contract.$2,
          '${dir}squat.png',
        }),
        [stretch, mid, contract],
      );
      // A phase not rendered yet is skipped, not shown as a broken image.
      expect(
        musclePhaseImages('squat', {stretch.$2, contract.$2}),
        [stretch, contract],
      );
      expect(
        musclePhaseImages('squat', {contract.$2, '${dir}squat.png'}),
        [contract],
      );
      expect(musclePhaseImages('squat', {'${dir}squat.png'}), [
        ('', '${dir}squat.png'),
      ]);
      expect(musclePhaseImages('cableCrunch', {'${dir}squat.png'}), isEmpty);
    });

    test('the loop runs contract, mid, stretch, mid; two phases alternate', () {
      expect(phaseCycle(3), [2, 1, 0, 1]);
      expect(phaseCycle(2), [1, 0]);
      expect(phaseCycle(1), [0]);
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
        expect(primaryVisualAsset('cableCrunch', all), isNull);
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

      await thumb('Cable Crunch');
      expect(find.byType(Image), findsNothing);
      expect(find.byKey(const ValueKey('fallback')), findsOneWidget);
    });

    Future<void> pump(
      WidgetTester tester,
      Set<String> assets, {
      bool reduceMotion = false,
    }) => tester.pumpWidget(
          MaterialApp(
            theme: buildFitTheme(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(disableAnimations: reduceMotion),
              child: child!,
            ),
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

    // The incoming image is the last one while the cross-fade runs.
    String shown(WidgetTester tester) =>
        ((tester
                    .widgetList<Image>(
                      find.descendant(
                        of: find.byKey(const ValueKey('muscle-visual')),
                        matching: find.byType(Image),
                      ),
                    )
                    .last
                    .image)
                as AssetImage)
            .assetName;

    final three = {stretch.$2, mid.$2, contract.$2};
    const tick = Duration(milliseconds: 900);

    testWidgets('image fills the card width and sits centred on a wide screen', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1000, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pump(tester, {stretch.$2, contract.$2});
      await tester.pump();
      final card = tester.getRect(find.byKey(const ValueKey('muscle-visual')));
      final image = tester.getRect(
        find.byKey(const ValueKey('muscle-phase-image')).last,
      );
      expect(image.width, greaterThan(card.width - 80));
      expect((image.center.dx - card.center.dx).abs(), lessThan(1));
    });

    testWidgets('three phases loop on their own: contract, mid, stretch, mid', (
      tester,
    ) async {
      await pump(tester, three);
      await tester.pump();
      expect(find.text('Đang phát · Contract (Co)'), findsOneWidget);
      expect(shown(tester), contract.$2);
      for (final p in [mid, stretch, mid, contract]) {
        await tester.pump(tick);
        expect(shown(tester), p.$2);
        expect(find.text('Đang phát · ${p.$1}'), findsOneWidget);
      }
      // Frames swap without a blank flash.
      expect(
        tester
            .widgetList<Image>(
              find.descendant(
                of: find.byKey(const ValueKey('muscle-visual')),
                matching: find.byType(Image),
              ),
            )
            .every((i) => i.gaplessPlayback),
        isTrue,
      );
      expect(
        find.text('Cơ chính: Đùi trước', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('Cơ phụ: Đùi sau', findRichText: true), findsOneWidget);
    });

    testWidgets('picking a phase pauses the loop on that phase', (
      tester,
    ) async {
      // The full-width render pushes the tab row below the default 800x600 view.
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pump(tester, three);
      await tester.pump();
      await tester.tap(find.text('Stretch (Duỗi)'));
      await tester.pump();
      await tester.pump(tick * 3);
      expect(shown(tester), stretch.$2);
      expect(find.text('Đang dừng · Stretch (Duỗi)'), findsOneWidget);

      // Play resumes from the picked phase.
      await tester.tap(find.byTooltip('Phát lại'));
      await tester.pump();
      expect(find.text('Đang phát · Stretch (Duỗi)'), findsOneWidget);
      await tester.pump(tick);
      expect(shown(tester), mid.$2);

      // Pause holds the current phase.
      await tester.tap(find.byTooltip('Tạm dừng'));
      await tester.pump();
      await tester.pump(tick * 3);
      expect(shown(tester), mid.$2);
      expect(find.text('Đang dừng · Mid-range (Giữa)'), findsOneWidget);
    });

    testWidgets('reduce motion starts paused and lets pumpAndSettle finish', (
      tester,
    ) async {
      await pump(tester, three, reduceMotion: true);
      await tester.pumpAndSettle();
      expect(find.text('Đang dừng · Contract (Co)'), findsOneWidget);
      expect(find.byTooltip('Phát lại'), findsOneWidget);

      // Tapping the render opens the shown phase full screen with pinch zoom.
      await tester.tap(find.bySemanticsLabel(RegExp('chạm để phóng to')));
      await tester.pumpAndSettle();
      expect(find.byType(InteractiveViewer), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('visual-close')));
      await tester.pumpAndSettle();
      expect(find.byType(InteractiveViewer), findsNothing);
    });

    testWidgets('two phases alternate', (tester) async {
      await pump(tester, {stretch.$2, contract.$2});
      await tester.pump();
      expect(shown(tester), contract.$2);
      expect(find.text('Mid-range (Giữa)'), findsNothing);
      await tester.pump(tick);
      expect(shown(tester), stretch.$2);
      await tester.pump(tick);
      expect(shown(tester), contract.$2);
    });

    testWidgets('phase buttons and play button are at least 44 px on a 360 px phone', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        debugDefaultTargetPlatformOverride = null;
      });
      await pump(tester, three, reduceMotion: true);
      await tester.pump();
      final play = tester.getSize(find.byTooltip('Phát lại'));
      expect(play.width, greaterThanOrEqualTo(44));
      expect(play.height, greaterThanOrEqualTo(44));
      for (final label in [stretch.$1, mid.$1, contract.$1]) {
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
      expect(tester.takeException(), isNull);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('one phase shows without a switch or player; none hides the card', (
      tester,
    ) async {
      await pump(tester, {stretch.$2});
      await tester.pump();
      expect(find.byType(SegmentedButton<int>), findsNothing);
      expect(find.byTooltip('Tạm dừng'), findsNothing);
      expect(find.text('Stretch (Duỗi)'), findsOneWidget);
      expect(shown(tester), stretch.$2);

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
