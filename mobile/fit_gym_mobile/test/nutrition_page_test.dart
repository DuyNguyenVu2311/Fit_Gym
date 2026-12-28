import 'dart:convert';

import 'package:fit_gym_mobile/core/network/api_client.dart';
import 'package:fit_gym_mobile/core/ui/fit_theme.dart';
import 'package:fit_gym_mobile/features/nutrition/nutrition_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/cut_text.dart';

http.Response _json(Object body, {int status = 200}) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

DateTime _weekStart() {
  final today = DateUtils.dateOnly(DateTime.now());
  return today.subtract(Duration(days: today.weekday - 1));
}

Map<String, dynamic> _profile({
  String goal = 'Duy trì',
  num dailyBudgetVnd = 180000,
  int kcal = 2347,
  num proteinG = 123.5,
  bool kidneyDisease = false,
  bool pregnant = false,
  bool breastfeeding = false,
  bool otherCondition = false,
}) => {
  'enabled': true,
  'goal': goal,
  'activityFactor': 1.55,
  'dailyBudgetVnd': dailyBudgetVnd,
  'kidneyDisease': kidneyDisease,
  'pregnant': pregnant,
  'breastfeeding': breastfeeding,
  'otherCondition': otherCondition,
  'targets': {
    'kcal': kcal,
    'proteinG': proteinG,
    'fatG': 65,
    'carbG': 280,
    'status': 'BinhThuong',
    'notes': <String>[],
  },
  'recommendation': null,
  'budgetTiers': <Object>[],
};

Map<String, dynamic> _meal({
  int id = 41,
  DateTime? date,
  String status = 'GoiY',
  String dish = 'Yến mạch, sữa chua và chuối',
  num portion = 1,
}) => {
  'id': id,
  'date': (date ?? _weekStart()).toIso8601String(),
  'meal': 'Sang',
  'dish': dish,
  'kcal': 512,
  'proteinG': 28.5,
  'costVnd': 24000,
  'portion': portion,
  'status': status,
};

Map<String, dynamic> _week({
  DateTime? start,
  List<Map<String, dynamic>> meals = const [],
}) => {
  'start': (start ?? _weekStart()).toIso8601String(),
  'meals': meals,
  'minBudgetPerDayVnd': 0,
  'notes': <String>[],
};

class _NutritionServer {
  _NutritionServer({
    this.hasProfile = true,
    this.errorPath,
    this.errorMessage = 'Máy chủ đang bảo trì, thử lại sau.',
    Map<String, dynamic>? initialProfile,
    Map<String, dynamic>? initialWeek,
    List<Object?>? initialPrices,
    List<Object?>? initialWarnings,
  }) : profile = initialProfile ?? _profile(),
       week = initialWeek ?? _week(),
       prices = initialPrices ?? [],
       warnings = initialWarnings ?? [];

  bool hasProfile;
  final String? errorPath;
  final String errorMessage;
  Map<String, dynamic> profile;
  Map<String, dynamic> week;
  final List<Object?> prices;
  final List<Object?> warnings;
  final requests = <http.Request>[];
  bool swapFails = false;

  Future<ApiClient> client() async {
    final api = ApiClient(client: MockClient(_respond));
    await api.login('member', 'password');
    return api;
  }

  Future<http.Response> _respond(http.Request request) async {
    requests.add(request);
    if (request.url.path == '/api/auth/login') {
      return _json({'accessToken': 'test-token'});
    }
    if (request.url.path == errorPath) {
      return _json({'message': errorMessage}, status: 503);
    }

    switch ('${request.method} ${request.url.path}') {
      case 'GET /api/member/nutrition/profile':
        if (!hasProfile) {
          return _json({'message': 'Chưa có hồ sơ dinh dưỡng.'}, status: 404);
        }
        return _json(profile);
      case 'PUT /api/member/nutrition/profile':
        final body = _requestBody(request);
        hasProfile = true;
        profile = _profile(
          goal: body['goal'] as String,
          dailyBudgetVnd: body['dailyBudgetVnd'] as num,
        );
        return _json(profile);
      case 'GET /api/member/nutrition/week':
        return _json(week);
      case 'POST /api/member/nutrition/week':
        final body = _requestBody(request);
        week = _week(start: DateTime.parse(body['start'] as String));
        return _json(week);
      case final path
          when path.startsWith('PUT /api/member/nutrition/shopping/'):
        return http.Response('', 204);
      case 'PUT /api/member/nutrition/meals/41':
        return http.Response('', 204);
      case 'GET /api/member/nutrition/dishes':
        return _json([
          for (final (id, name) in [(1, 'Bún và đậu phụ'), (2, 'Miến trứng')])
            {
              'dishId': id,
              'name': name,
              'meal': 'Sang',
              'kcal': 480,
              'proteinG': 25,
              'carbG': 60,
              'fatG': 12,
              'costVnd': 21000,
            },
        ]);
      case 'PUT /api/member/nutrition/meals/41/dish':
        if (swapFails) {
          return _json({'message': 'Món này vượt ngân sách.'}, status: 400);
        }
        week = _week(meals: [_meal(dish: 'Bún và đậu phụ')]);
        return http.Response('', 204);
      case 'GET /api/member/nutrition/warnings':
        return _json(warnings);
      case 'GET /api/member/nutrition/prices':
        return _json(prices);
      default:
        return _json({'message': 'Không tìm thấy endpoint.'}, status: 404);
    }
  }

  Map<String, dynamic> _requestBody(http.Request request) =>
      jsonDecode(utf8.decode(request.bodyBytes)) as Map<String, dynamic>;

  Iterable<http.Request> requestsTo(String method, String path) => requests
      .where((request) => request.method == method && request.url.path == path);
}

Future<void> _pump(
  WidgetTester tester,
  ApiClient api, {
  double width = 393,
}) async {
  tester.view.physicalSize = Size(width, 852);
  tester.view.devicePixelRatio = 1;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  await tester.pumpWidget(
    MaterialApp(
      theme: buildFitTheme(),
      home: NutritionPage(apiClient: api),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _expectDashboardFits(
  WidgetTester tester, {
  required double width,
  bool largeText = false,
}) async {
  if (largeText) {
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }
  final server = _NutritionServer(
    initialWeek: _week(meals: [_meal()]),
    initialWarnings: [
      {
        'date': _weekStart().toIso8601String(),
        'alert': {
          'code': 'protein_limit',
          'level': 'red',
          'message': 'Mức đạm trong thực đơn vượt ngưỡng an toàn đã khai báo, cần kiểm tra lại khẩu phần và thông tin sức khỏe.',
          'source': 'Ngưỡng dinh dưỡng an toàn',
        },
      },
    ],
  );
  await _pump(tester, await server.client(), width: width);
  expect(tester.takeException(), isNull);
  expect(cutTexts(tester), isEmpty);

  final list = find.byType(Scrollable).first;
  for (final target in [
    find.textContaining('Cảnh báo an toàn'),
    find.byKey(const Key('meal-eaten-41')),
  ]) {
    await tester.scrollUntilVisible(target, 220, scrollable: list);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }
  await tester.scrollUntilVisible(
    find.byKey(const Key('nutrition-tab-catalog')),
    -220,
    scrollable: list,
  );
  await tester.ensureVisible(find.byKey(const Key('nutrition-tab-catalog')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('nutrition-tab-catalog')));
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
  if (!largeText) expect(cutTexts(tester), isEmpty);
}

Future<Map<String, dynamic>> _saveProfileWithGoal(
  WidgetTester tester,
  String goalCode,
) async {
  final server = _NutritionServer(hasProfile: false);
  await _pump(tester, await server.client());
  expect(find.text('Thiết lập dinh dưỡng'), findsOneWidget);
  final list = find.byType(Scrollable).first;
  final goal = find.byKey(Key('nutrition-goal-$goalCode'));
  await tester.scrollUntilVisible(goal, 220, scrollable: list);
  await tester.tap(goal);
  // Only one text field on the setup form; `.first` would throw before it is built.
  final budget = find.byType(TextField);
  await tester.scrollUntilVisible(budget, 220, scrollable: list);
  await tester.enterText(budget, '185000');
  final save = find.byKey(const Key('nutrition-save-profile'));
  await tester.scrollUntilVisible(save, 220, scrollable: list);
  await tester.tap(save);
  await tester.pumpAndSettle();

  final requests = server
      .requestsTo('PUT', '/api/member/nutrition/profile')
      .toList();
  expect(requests, hasLength(1));
  return jsonDecode(utf8.decode(requests.single.bodyBytes))
      as Map<String, dynamic>;
}

List<Map<String, dynamic>> _foods(int count) => [
  for (var id = 1; id <= count; id++)
    {
      'foodId': id,
      'foodName': 'Món $id',
      'grams': 100,
      'kcal': 100,
      'proteinG': 1,
      'carbG': 1,
      'fatG': 1,
      'fiberG': 1,
      'potassiumMg': 1,
      'costVnd': 1000,
    },
];

/// One meal and its day, with [count] foods to buy.
Map<String, dynamic> _shoppingWeek({
  int count = 10,
  List<int> bought = const [],
}) => {
  ..._week(
    meals: [
      {..._meal(), 'ingredients': _foods(count)},
    ],
  ),
  'boughtFoodIds': bought,
  'dailySummaries': [
    {
      'date': _weekStart().toIso8601String(),
      'totalKcal': 1000,
      'totalProteinG': 10,
      'totalCarbG': 10,
      'totalFatG': 10,
      'totalFiberG': 10,
      'totalPotassiumMg': 10,
      'totalCostVnd': 10000,
      'dailyBudgetVnd': 80000,
      'budgetOverrunVnd': 0,
      'budgetOverrunPercent': 0,
      'budgetOverrunReason': null,
      'ingredients': _foods(count),
    },
  ],
};

Future<void> _openShopping(WidgetTester tester) async {
  final open = find.byKey(const Key('nutrition-shopping-list'));
  await tester.ensureVisible(open);
  await tester.pumpAndSettle();
  await tester.tap(open);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);
  for (final (code, value) in const [
    ('giam-can', 'Giảm cân'),
    ('tang-can', 'Tăng cân'),
    ('duy-tri', 'Duy trì'),
    ('tang-co-giam-mo', 'Tăng cơ giảm mỡ'),
  ]) {
    testWidgets('profile PUT sends the CHECK goal "$value"', (tester) async {
      final body = await _saveProfileWithGoal(tester, code);
      expect(body, {
        'goal': value,
        'activityFactor': 1.55,
        'dailyBudgetVnd': 185000.0,
        'kidneyDisease': false,
        'pregnant': false,
        'breastfeeding': false,
        'otherCondition': false,
      });
    });
  }

  testWidgets('daily kcal and protein are rendered from the profile response', (
    tester,
  ) async {
    final server = _NutritionServer(
      initialProfile: _profile(kcal: 2347, proteinG: 123.5),
    );
    await _pump(tester, await server.client());

    expect(find.text('kcal / ngày'), findsOneWidget);
    expect(find.text('2.347'), findsOneWidget);
    expect(find.text('Đạm'), findsOneWidget);
    expect(find.text('123,5'), findsOneWidget);
  });

  testWidgets('meal row shows its portion beside the dish name', (
    tester,
  ) async {
    final server = _NutritionServer(
      initialWeek: _week(meals: [_meal(portion: 1.5)]),
    );
    await _pump(tester, await server.client());

    final portion = find.textContaining('1,5 phần');
    await tester.scrollUntilVisible(
      portion,
      220,
      scrollable: find.byType(Scrollable).first,
    );
    expect(portion, findsOneWidget);
  });

  testWidgets('an empty week can be created with a POST request', (
    tester,
  ) async {
    final server = _NutritionServer(initialWeek: _week());
    await _pump(tester, await server.client());

    final create = find.byKey(const Key('nutrition-create-week'));
    await tester.scrollUntilVisible(
      create,
      220,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Tạo thực đơn tuần'), findsOneWidget);
    await tester.tap(create);
    await tester.pumpAndSettle();

    final requests = server
        .requestsTo('POST', '/api/member/nutrition/week')
        .toList();
    expect(requests, hasLength(1));
    final body = jsonDecode(utf8.decode(requests.single.bodyBytes));
    expect(body, isA<Map<String, dynamic>>());
    expect((body as Map<String, dynamic>).keys.toSet(), {'start'});
    expect(DateTime.tryParse(body['start'] as String), isNotNull);
  });

  testWidgets(
    'safety flag hides create week button, shows reason and edit profile button',
    (tester) async {
      final server = _NutritionServer(
        initialProfile: _profile(otherCondition: true),
        initialWeek: _week(),
      );
      await _pump(tester, await server.client());

      final emptyTitle = find.text('Chưa có thực đơn cho tuần này');
      await tester.scrollUntilVisible(
        emptyTitle,
        220,
        scrollable: find.byType(Scrollable).first,
      );

      expect(find.text('Tạo thực đơn tuần'), findsNothing);
      expect(find.byKey(const Key('nutrition-create-week')), findsNothing);
      expect(find.textContaining('Bệnh nền khác'), findsOneWidget);
      final editButton = find.byKey(
        const Key('nutrition-edit-profile-blocked'),
      );
      expect(editButton, findsOneWidget);
      expect(
        find.descendant(of: editButton, matching: find.text('Sửa hồ sơ')),
        findsOneWidget,
      );
      expect(
        server.requestsTo('POST', '/api/member/nutrition/week'),
        isEmpty,
      );

      await tester.scrollUntilVisible(
        editButton,
        220,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(editButton);
      await tester.pumpAndSettle();
      expect(find.text('Thiết lập dinh dưỡng'), findsOneWidget);
    },
  );

  testWidgets('multiple safety flags are joined with commas in empty week card', (
    tester,
  ) async {
    final server = _NutritionServer(
      initialProfile: _profile(kidneyDisease: true, otherCondition: true),
      initialWeek: _week(),
    );
    await _pump(tester, await server.client());

    final reason = find.textContaining('Bệnh thận, Bệnh nền khác');
    await tester.scrollUntilVisible(
      reason,
      220,
      scrollable: find.byType(Scrollable).first,
    );
    expect(reason, findsOneWidget);
    expect(find.text('Tạo thực đơn tuần'), findsNothing);
  });

  testWidgets('marking a meal eaten sends its ID and status', (tester) async {
    final server = _NutritionServer(initialWeek: _week(meals: [_meal()]));
    await _pump(tester, await server.client());

    final eaten = find.byKey(const Key('meal-eaten-41'));
    await tester.scrollUntilVisible(
      eaten,
      220,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(eaten);
    await tester.pumpAndSettle();
    await tester.tap(eaten);
    await tester.pumpAndSettle();

    final requests = server
        .requestsTo('PUT', '/api/member/nutrition/meals/41')
        .toList();
    expect(requests, hasLength(1));
    expect(jsonDecode(utf8.decode(requests.single.bodyBytes)), {
      'status': 'DaAn',
    });
  });

  testWidgets('warnings returned by the server are shown', (tester) async {
    const message = 'Kiểm tra lượng đạm trong thực đơn.';
    final server = _NutritionServer(
      initialWarnings: [
        {
          'date': _weekStart().toIso8601String(),
          'alert': {
            'code': 'protein_limit',
            'level': 'red',
            'message': message,
            'source': 'Ngưỡng dinh dưỡng an toàn',
          },
        },
      ],
    );
    await _pump(tester, await server.client());
    await tester.scrollUntilVisible(find.text(message), 220);

    expect(find.text(message), findsOneWidget);
    expect(
      server.requestsTo('GET', '/api/member/nutrition/warnings'),
      isNotEmpty,
    );
  });

  testWidgets('an unpriced food can be opened in the price editor', (
    tester,
  ) async {
    final server = _NutritionServer(
      initialPrices: [
        {
          'foodId': 99,
          'foodName': 'Đậu nành',
          'priceVnd': null,
          'packageWeightGram': null,
          'recordedAt': null,
          'seller': null,
          'memberOverride': false,
          'sampleData': false,
          'sourceUrl': null,
        },
      ],
    );
    await _pump(tester, await server.client());

    await tester.tap(find.byKey(const Key('nutrition-tab-catalog')));
    await tester.pumpAndSettle();

    final edit = find.byKey(const Key('price-edit-99'));
    await tester.scrollUntilVisible(
      edit,
      220,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Chưa có giá'), findsOneWidget);
    await tester.tap(edit);
    await tester.pumpAndSettle();

    expect(find.textContaining('Sửa giá riêng'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(TextField),
      ),
      findsNWidgets(2),
    );
  });

  testWidgets('server error messages are displayed without rewriting', (
    tester,
  ) async {
    const message = 'Hồ sơ dinh dưỡng tạm khóa, vui lòng thử lại sau.';
    final server = _NutritionServer(
      errorPath: '/api/member/nutrition/profile',
      errorMessage: message,
    );
    await _pump(tester, await server.client());

    expect(find.text(message), findsOneWidget);
  });

  Future<void> openSwap(WidgetTester tester) async {
    final swap = find.byKey(const Key('meal-swap-41'));
    await tester.scrollUntilVisible(
      swap,
      220,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(swap);
    await tester.pumpAndSettle();
    await tester.tap(swap);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('swap-dish-1')));
    await tester.pumpAndSettle();
  }

  testWidgets('a swapped dish closes the sheet and turns the meal card over', (
    tester,
  ) async {
    final server = _NutritionServer(initialWeek: _week(meals: [_meal()]));
    await _pump(tester, await server.client());
    await openSwap(tester);

    expect(find.text('Đổi món ăn'), findsNothing);
    expect(find.text('Bún và đậu phụ'), findsOneWidget);
    expect(find.text('Yến mạch, sữa chua và chuối'), findsNothing);
    expect(
      server.requestsTo('PUT', '/api/member/nutrition/meals/41/dish'),
      hasLength(1),
    );
  });

  testWidgets('a refused swap keeps the sheet open and can be tried again', (
    tester,
  ) async {
    final server = _NutritionServer(initialWeek: _week(meals: [_meal()]))
      ..swapFails = true;
    await _pump(tester, await server.client());
    await openSwap(tester);
    expect(find.text('Món này vượt ngân sách.'), findsOneWidget);

    server.swapFails = false;
    await tester.tap(find.byKey(const Key('swap-dish-1')));
    await tester.pumpAndSettle();
    expect(find.text('Đổi món ăn'), findsNothing);
  });

  testWidgets('marking a meal keeps its foods, its day and the shopping list', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393, 1600);
    final server = _NutritionServer(initialWeek: _shoppingWeek(count: 3));
    await _pump(tester, await server.client());
    // One on the meal card, one on the card of the day.
    expect(find.textContaining('3 nguyên liệu'), findsNWidgets(2));

    final eaten = find.byKey(const Key('meal-eaten-41'));
    await tester.ensureVisible(eaten);
    await tester.pumpAndSettle();
    await tester.tap(eaten);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('nutrition-shopping-list')), findsOneWidget);
    expect(find.textContaining('3 nguyên liệu'), findsNWidgets(2));
  });

  testWidgets('a bought food is saved and still ticked when opened again', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393, 1600);
    final server = _NutritionServer(
      initialWeek: _shoppingWeek(count: 3, bought: [2, 99]),
    );
    await _pump(tester, await server.client());
    await _openShopping(tester);
    // Food 99 was bought for a dish that has left the menu.
    expect(find.text('Đã mua 1 trên 3 món'), findsOneWidget);

    await tester.tap(find.byKey(const Key('shop-item-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('shop-item-2')));
    await tester.pumpAndSettle();
    final start = _weekStart().toIso8601String().substring(0, 10);
    expect(
      [
        for (final id in [1, 2])
          for (final request in server.requestsTo(
            'PUT',
            '/api/member/nutrition/shopping/$id',
          ))
            jsonDecode(utf8.decode(request.bodyBytes)),
      ],
      [
        {'start': start, 'bought': true},
        {'start': start, 'bought': false},
      ],
    );

    await tester.tap(find.text('Đóng'));
    await tester.pumpAndSettle();
    await _openShopping(tester);
    expect(find.text('Đã mua 1 trên 3 món'), findsOneWidget);
    expect(
      tester.widget<Icon>(
        find.descendant(
          of: find.byKey(const Key('shop-item-1')),
          matching: find.byType(Icon),
        ),
      ).icon,
      Icons.check_box_rounded,
    );
  });

  testWidgets('a tick the server refuses is taken back with its message', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393, 1600);
    final server = _NutritionServer(
      initialWeek: _shoppingWeek(count: 3),
      errorPath: '/api/member/nutrition/shopping/1',
    );
    await _pump(tester, await server.client());
    await _openShopping(tester);
    await tester.tap(find.byKey(const Key('shop-item-1')));
    await tester.pumpAndSettle();
    expect(find.text('Đã mua 0 trên 3 món'), findsOneWidget);
    expect(find.text(server.errorMessage), findsOneWidget);
  });

  testWidgets('bought foods are counted, also when the cart is full', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393, 1600);
    final server = _NutritionServer(initialWeek: _shoppingWeek());
    await _pump(tester, await server.client());
    await _openShopping(tester);
    expect(find.text('Đã mua 0 trên 10 món'), findsOneWidget);

    Future<void> tapFood(int id) async {
      final row = find.byKey(Key('shop-item-$id'));
      await tester.scrollUntilVisible(
        row,
        60,
        scrollable: find
            .ancestor(
              of: find.textContaining('Món'),
              matching: find.byType(Scrollable),
            )
            .last,
      );
      await tester.tap(row);
      await tester.pumpAndSettle();
    }

    for (var id = 1; id <= 9; id++) {
      await tapFood(id);
    }
    expect(find.text('Đã mua 9 trên 10 món'), findsOneWidget);
    // Food 1 was covered by the ninth; taking it back must still work.
    await tester.drag(
      find.byKey(const Key('shop-item-9')),
      const Offset(0, 600),
    );
    await tester.pumpAndSettle();
    await tapFood(1);
    expect(find.text('Đã mua 8 trên 10 món'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('meal ingredients, daily summary and +20% overrun reason render', (
    tester,
  ) async {
    final day = DateTime(2026, 12, 21);
    final server = _NutritionServer(
      initialWeek: {
        'start': '2026-12-21',
        'minBudgetPerDayVnd': 70000,
        'notes': <String>[],
        'meals': [
          {
            'id': 10,
            'date': '2026-12-21',
            'meal': 'Trua',
            'dish': 'Cơm gạo tẻ, cá nục hấp cà chua và rau muống',
            'kcal': 650,
            'proteinG': 38.5,
            'carbG': 68.0,
            'fatG': 6.2,
            'fiberG': 3.5,
            'potassiumMg': 890,
            'costVnd': 24500,
            'portion': 1.0,
            'status': 'GoiY',
            'ingredients': [
              {
                'foodId': 101,
                'foodName': 'Cá nục, sống',
                'grams': 130.0,
                'kcal': 144.3,
                'proteinG': 26.3,
                'carbG': 0.0,
                'fatG': 4.3,
                'fiberG': 0.0,
                'potassiumMg': 468,
                'costVnd': 14300,
              },
            ],
          },
        ],
        'dailySummaries': [
          {
            'date': '2026-12-21',
            'totalKcal': 2450,
            'totalProteinG': 115.0,
            'totalCarbG': 310.0,
            'totalFatG': 58.0,
            'totalFiberG': 24.0,
            'totalPotassiumMg': 2850,
            'totalCostVnd': 92000,
            'dailyBudgetVnd': 80000,
            'budgetOverrunVnd': 12000,
            'budgetOverrunPercent': 15.0,
            'budgetOverrunReason':
                'Vượt ngân sách 15% (+12.000 đ) trong mức đệm tối đa 20% để đảm bảo đủ đạm.',
            'ingredients': [
              {
                'foodId': 101,
                'foodName': 'Cá nục, sống',
                'grams': 130.0,
                'kcal': 144.3,
                'proteinG': 26.3,
                'carbG': 0.0,
                'fatG': 4.3,
                'fiberG': 0.0,
                'potassiumMg': 468,
                'costVnd': 14300,
              },
            ],
          },
        ],
      },
    );
    await _pump(tester, await server.client());

    final expand = find.byKey(const Key('meal-expand-10'));
    await tester.scrollUntilVisible(
      expand,
      220,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(expand);
    await tester.pumpAndSettle();
    await tester.tap(expand);
    await tester.pumpAndSettle();
    expect(find.textContaining('Kali 468 mg'), findsOneWidget);

    final summaryTitle = find.text('Tổng kết thực đơn ngày');
    await tester.scrollUntilVisible(
      summaryTitle,
      220,
      scrollable: find.byType(Scrollable).first,
    );
    expect(summaryTitle, findsOneWidget);
    expect(find.textContaining('Cá nục, sống'), findsWidgets);
    expect(find.text('Thành tiền 1 ngày'), findsOneWidget);
    expect(find.textContaining('Vượt ngân sách 15%'), findsOneWidget);
    expect(day.day, 21);
  });

  testWidgets(
    'food catalog deduplicates foodId, filters 6 categories, searches without diacritics and sorts',
    (tester) async {
      final server = _NutritionServer(
        initialPrices: [
          {
            'foodId': 46,
            'foodName': 'Ức gà phi lê không da, sống',
            'priceVnd': 42000,
            'packageWeightGram': 500,
            'recordedAt': '2026-12-21',
            'seller': 'Bách Hóa Xanh',
            'memberOverride': false,
            'sampleData': false,
            'sourceUrl': null,
            'category': 'ThitCa',
            'kcalPer100G': 120,
            'proteinPer100G': 22.5,
            'carbPer100G': 0,
            'fatPer100G': 2.6,
            'fiberPer100G': 0,
            'potassiumPer100G': 256,
          },
          // Duplicate seller for foodId 46 (dearer) must be deduplicated.
          {
            'foodId': 46,
            'foodName': 'Ức gà phi lê không da, sống',
            'priceVnd': 50000,
            'packageWeightGram': 500,
            'recordedAt': '2026-12-21',
            'seller': 'WinMart',
            'memberOverride': false,
            'sampleData': false,
            'sourceUrl': null,
            'category': 'ThitCa',
            'kcalPer100G': 120,
            'proteinPer100G': 22.5,
            'carbPer100G': 0,
            'fatPer100G': 2.6,
            'fiberPer100G': 0,
            'potassiumPer100G': 256,
          },
          {
            'foodId': 17,
            'foodName': 'Gạo tẻ máy',
            'priceVnd': 22000,
            'packageWeightGram': 1000,
            'recordedAt': '2026-12-21',
            'seller': 'Bách Hóa Xanh',
            'memberOverride': false,
            'sampleData': false,
            'sourceUrl': null,
            'category': 'TinhBot',
            'kcalPer100G': 344,
            'proteinPer100G': 7.9,
            'carbPer100G': 75.9,
            'fatPer100G': 1.0,
            'fiberPer100G': 0.4,
            'potassiumPer100G': 86,
          },
        ],
      );
      await _pump(tester, await server.client());
      await tester.tap(find.byKey(const Key('nutrition-tab-catalog')));
      await tester.pumpAndSettle();

      // 2 unique foods (not 3).
      expect(find.textContaining('2 thực phẩm'), findsOneWidget);
      expect(find.text('22,5g đạm / 100g ức gà phi lê'), findsOneWidget);
      expect(find.text('75,9g tinh bột / 100g gạo tẻ máy'), findsOneWidget);

      // Filter by category ThitCa.
      await tester.tap(find.byKey(const Key('food-cat-ThitCa')));
      await tester.pumpAndSettle();
      expect(find.textContaining('1 thực phẩm'), findsOneWidget);
      expect(find.text('Ức gà phi lê không da, sống'), findsOneWidget);
      expect(find.text('Gạo tẻ máy'), findsNothing);

      // Reset to ALL and search without Vietnamese diacritics ("uc ga").
      await tester.tap(find.byKey(const Key('food-cat-ALL')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('food-search-input')),
        'uc ga',
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('1 thực phẩm'), findsOneWidget);
      expect(find.text('Ức gà phi lê không da, sống'), findsOneWidget);
    },
  );

  testWidgets('safety-blocked member can still browse food catalog tab', (
    tester,
  ) async {
    final server = _NutritionServer(
      initialProfile: _profile(otherCondition: true),
      initialPrices: [
        {
          'foodId': 46,
          'foodName': 'Ức gà phi lê không da, sống',
          'priceVnd': 42000,
          'packageWeightGram': 500,
          'recordedAt': '2026-12-21',
          'seller': 'Bách Hóa Xanh',
          'memberOverride': false,
          'sampleData': false,
          'sourceUrl': null,
          'category': 'ThitCa',
          'kcalPer100G': 120,
          'proteinPer100G': 22.5,
          'carbPer100G': 0,
          'fatPer100G': 2.6,
          'fiberPer100G': 0,
          'potassiumPer100G': 256,
        },
      ],
    );
    await _pump(tester, await server.client());
    await tester.tap(find.byKey(const Key('nutrition-tab-catalog')));
    await tester.pumpAndSettle();

    expect(find.text('Ức gà phi lê không da, sống'), findsOneWidget);
    expect(find.text('22,5g đạm / 100g ức gà phi lê'), findsOneWidget);
  });

  testWidgets('dashboard fits a 360 px window', (tester) async {
    await _expectDashboardFits(tester, width: 360);
  });

  testWidgets('dashboard fits a 360 px window at 1.5× text', (tester) async {
    await _expectDashboardFits(tester, width: 360, largeText: true);
  });
}
