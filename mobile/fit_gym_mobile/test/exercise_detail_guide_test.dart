import 'dart:convert';
import 'dart:io';

import 'package:fit_gym_mobile/core/network/api_client.dart';
import 'package:fit_gym_mobile/core/ui/exercise_motions.dart';
import 'package:fit_gym_mobile/core/ui/figure3d.dart';
import 'package:fit_gym_mobile/core/ui/fit_theme.dart';
import 'package:fit_gym_mobile/core/ui/muscle_groups.dart';
import 'package:fit_gym_mobile/features/member/exercises_page.dart';
import 'package:fit_gym_mobile/features/member/training_models.dart';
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

void main() {
  test('every catalog guide parses and has a 3D motion', () {
    final names =
        ((jsonDecode(
                  File('../../docs/exercise-guides/guides.json')
                      .readAsStringSync(),
                ) as Map<String, dynamic>)['exercises']
                as Map<String, dynamic>)
            .keys;
    // 10 original exercises + 16 added with the catalog (Leg Extension has no ACE steps, so no guide).
    expect(names, hasLength(26));
    for (final name in names) {
      final g = ExerciseGuide.fromJson(_guide(name));
      expect(exerciseMotions[g.motion], isNotNull, reason: name);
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

  testWidgets(
    'a guided exercise shows the worked groups, the 3D figure, steps and focuses a tapped muscle',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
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
                  'moTa': 'Hạ người rồi đứng lên',
                  'guide': guide,
                }),
              ),
              200,
            );
          }
          if (request.url.path == '/api/member/exercises/1/history') {
            return http.Response('[]', 200);
          }
          return http.Response('not found', 404);
        }),
      );
      await client.login('member', 'secret');
      await tester.pumpWidget(
        MaterialApp(
          theme: buildFitTheme(),
          // The figure loops forever; reduced motion holds one pose so pumpAndSettle can finish.
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: ExerciseDetailPage(apiClient: client, id: 1),
        ),
      );
      await tester.pumpAndSettle();

      final worked = find.byKey(const ValueKey('worked-muscles'));
      expect(
        find.descendant(
          of: worked,
          matching: find.text('Cơ chính: Mông, Đùi trước', findRichText: true),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: worked,
          matching: find.text('Cơ phụ: Đùi sau, Lưng', findRichText: true),
        ),
        findsOneWidget,
      );
      expect(find.byType(ExerciseFigure3D), findsOneWidget);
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
      await tester.ensureVisible(quads);
      await tester.pumpAndSettle();
      await tester.tap(quads);
      await tester.pumpAndSettle();
      final figure = find.byType(ExerciseFigure3D);
      expect(tester.widget<ExerciseFigure3D>(figure).focus, 'quadriceps');
      // The page scrolls back up so the labelled origin and insertion are in view.
      expect(tester.getRect(figure).top, inInclusiveRange(0, 780));

      await tester.scrollUntilVisible(find.text('An toàn'), 300);
      // Sources the guide cites are listed last, numbered as in the steps' citations.
      await tester.scrollUntilVisible(find.byKey(const ValueKey('ref-2')), 300);
      expect(find.text('Nguồn tham khảo'), findsOneWidget);
      expect(find.textContaining('ACE Exercise Library'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );
}
