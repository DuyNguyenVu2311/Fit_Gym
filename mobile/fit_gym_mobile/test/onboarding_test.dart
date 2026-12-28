import 'dart:convert';

import 'package:fit_gym_mobile/core/network/api_client.dart';
import 'package:fit_gym_mobile/core/ui/fit_theme.dart';
import 'package:fit_gym_mobile/features/home/member_home_page.dart';
import 'package:fit_gym_mobile/features/onboarding/onboarding_models.dart';
import 'package:fit_gym_mobile/features/onboarding/onboarding_page.dart';
import 'package:fit_gym_mobile/features/onboarding/training_profile_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/cut_text.dart';

const _saved = {
  'hasProfile': true,
  'gender': 'Nam',
  'birthYear': 1998,
  'heightCm': 170,
  'weightKg': 68,
  'level': 'Trung bình',
  'place': 'PhongGym',
  'equipment': ['Dumbbell', 'Barbell'],
  'goal': 'Tăng cơ',
  'focusGroups': ['Ngực'],
  'daysPerWeek': 3,
  'minutesPerSession': 60,
  'conditions': null,
  'targetWeightKg': null,
  'tdee': 2450,
  'missing': <String>[],
};

class _Server {
  _Server({this.onboarding = _saved});
  final Map<String, Object?> onboarding;
  final puts = <Map<String, dynamic>>[];

  Future<ApiClient> client() async {
    final api = ApiClient(
      client: MockClient((request) async {
        final path = request.url.path;
        if (path == '/api/auth/login') {
          return http.Response('{"accessToken":"t"}', 200);
        }
        if (path == '/api/member/onboarding') {
          if (request.method == 'PUT') {
            puts.add(jsonDecode(request.body) as Map<String, dynamic>);
            return http.Response.bytes(utf8.encode(jsonEncode(_saved)), 200);
          }
          return http.Response.bytes(utf8.encode(jsonEncode(onboarding)), 200);
        }
        return http.Response('not found', 404);
      }),
    );
    await api.login('m', 'p');
    return api;
  }
}

void _size(WidgetTester tester, [Size size = const Size(393, 852)]) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

Future<bool? Function()> _open(WidgetTester tester, Widget page) async {
  bool? result;
  await tester.pumpWidget(
    MaterialApp(
      theme: buildFitTheme(),
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async => result = await Navigator.push<bool>(
              context,
              MaterialPageRoute(builder: (_) => page),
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

Future<void> _next(WidgetTester tester, [String label = 'Tiếp']) async {
  await tester.pump(); // rebuild after a choice so the button is enabled
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

void _expectOneLine(WidgetTester tester, String text) {
  final p = tester.renderObject<RenderParagraph>(find.text(text));
  expect(
    p.size.width,
    greaterThanOrEqualTo(p.getMaxIntrinsicWidth(double.infinity) - 0.5),
  );
}

void main() {
  setUpAll(loadAppFonts);
  testWidgets('first run walks 12 steps, saves once and shows TDEE', (
    tester,
  ) async {
    _size(tester);
    final server = _Server();
    await _open(
      tester,
      OnboardingPage(apiClient: await server.client(), firstRun: true),
    );
    expect(find.text('Bước 1/12'), findsOneWidget);
    await _next(tester); // nothing chosen yet: stays on step 1
    expect(find.text('Bước 1/12'), findsOneWidget);
    await tester.tap(find.text('Nam'));
    await tester.pumpAndSettle();
    await _next(tester); // gender
    await _next(tester); // birth year default
    await _next(tester); // height default
    await _next(tester); // weight default
    await tester.tap(find.text('Trung bình'));
    await _next(tester);
    await tester.tap(find.text('Tại phòng gym'));
    await _next(tester);
    expect(find.text('Bước 7/12'), findsOneWidget); // gym preselects all
    await _next(tester);
    await tester.tap(find.text('Tăng cơ'));
    await _next(tester);
    await tester.tap(find.text('Ngực'));
    await _next(tester);
    await tester.tap(find.byKey(const ValueKey('days-3')));
    await tester.ensureVisible(find.byKey(const ValueKey('minutes-60')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('minutes-60')));
    await _next(tester);
    await tester.pump();
    _expectOneLine(tester, 'Bỏ qua'); // the 72 px slot must not wrap it
    await _next(tester, 'Bỏ qua'); // conditions
    expect(find.text('Hoàn tất'), findsOneWidget);
    await _next(tester, 'Bỏ qua'); // target weight is the last step
    final body = server.puts.single;
    expect(body['gender'], 'Nam');
    expect(body['equipment'], equipmentLabels.keys.toList());
    expect(body['goal'], 'Tăng cơ');
    expect(body['focusGroups'], ['Ngực']);
    expect(body['daysPerWeek'], 3);
    expect(body['minutesPerSession'], 60);
    expect(body.containsKey('conditions'), isFalse);
    expect(body['heightCm'], isNotNull);
    expect(find.text('2.450 kcal/ngày'), findsOneWidget);
    expect(find.text('Xem kế hoạch đề xuất'), findsOneWidget);
  });

  testWidgets('editing one answer sends only that answer', (tester) async {
    _size(tester);
    final server = _Server();
    final api = await server.client();
    final result = await _open(
      tester,
      OnboardingPage(
        apiClient: api,
        initial: OnboardingProfile.fromJson(_saved),
        steps: const ['goal'],
      ),
    );
    expect(find.text('Bước 1/1'), findsNothing);
    await tester.tap(find.text('Giảm mỡ'));
    await _next(tester, 'Lưu');
    expect(server.puts.single, {'goal': 'Giảm mỡ'});
    expect(result(), isTrue);
  });

  for (final byBack in [false, true]) {
    testWidgets(
      'a saved goal shows its picture, ${byBack ? 'Back' : 'a tap'} closes it early',
      (tester) async {
        _size(tester);
        final server = _Server();
        final result = await _open(
          tester,
          OnboardingPage(
            apiClient: await server.client(),
            initial: OnboardingProfile.fromJson(_saved),
            steps: const ['goal'],
          ),
        );
        await tester.tap(find.text('Lưu'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Đã lưu mục tiêu tập'), findsOneWidget);
        if (byBack) {
          await tester.binding.handlePopRoute();
        } else {
          await tester.tap(find.text('Đã lưu mục tiêu tập'));
        }
        await tester.pumpAndSettle();
        expect(result(), isTrue);
        // The timer that would have closed it must not close the page underneath.
        await tester.pump(const Duration(seconds: 2));
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('no equipment clears the other choices', (tester) async {
    _size(tester);
    final server = _Server();
    await _open(
      tester,
      OnboardingPage(
        apiClient: await server.client(),
        initial: OnboardingProfile.fromJson(_saved),
        steps: const ['equipment'],
      ),
    );
    await tester.tap(find.text('Không có dụng cụ'));
    await _next(tester, 'Lưu');
    expect(server.puts.single, {'equipment': <String>[]});
  });

  testWidgets('profile list edits a row and offers a new plan', (tester) async {
    _size(tester);
    final server = _Server();
    await _open(tester, TrainingProfilePage(apiClient: await server.client()));
    expect(find.text('170 cm'), findsOneWidget);
    expect(find.text('Tạ đơn, Tạ đòn'), findsOneWidget);
    expect(find.text('Thêm'), findsNWidgets(2)); // conditions, target weight
    await tester.ensureVisible(find.text('Mục tiêu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mục tiêu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Giảm mỡ'));
    await _next(tester, 'Lưu');
    expect(server.puts.single, {'goal': 'Giảm mỡ'});
    expect(find.text('Đề xuất kế hoạch mới?'), findsOneWidget);
    await tester.tap(find.text('Để sau'));
    await tester.pumpAndSettle();
    expect(find.text('Đề xuất kế hoạch mới?'), findsNothing);
  });

  testWidgets('no profile label is cut on a 360 px phone', (tester) async {
    _size(tester, const Size(360, 2000));
    final server = _Server();
    await _open(tester, TrainingProfilePage(apiClient: await server.client()));
    expect(find.text('Cân mục tiêu'), findsWidgets);
    expect(cutTexts(tester), isEmpty);
  });

  testWidgets('a member without a profile must answer after sign-in', (
    tester,
  ) async {
    _size(tester);
    final server = _Server(
      onboarding: {..._saved, 'hasProfile': false, 'tdee': null},
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: buildFitTheme(),
        home: MemberHomePage(
          organizationName: 'Fit_Gym',
          apiClient: await server.client(),
          onLogout: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    // A new account is asked for face check-in first; declining keeps the QR code.
    expect(find.text('Đồng ý và đăng ký khuôn mặt'), findsOneWidget);
    await tester.ensureVisible(find.text('Tôi không đồng ý'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tôi không đồng ý'));
    await tester.pumpAndSettle();
    expect(find.text('Bước 1/12'), findsOneWidget);
  });
}
