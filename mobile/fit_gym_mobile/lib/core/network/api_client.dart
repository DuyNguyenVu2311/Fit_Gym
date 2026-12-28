import 'dart:convert';
import 'dart:async';

import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';

import '../../features/member/member_models.dart';
import '../../features/member/freeze_models.dart';
import '../../features/member/renewal_models.dart';
import '../../features/member/training_models.dart';
import '../../features/member/plan_models.dart';
import '../../features/member/progress_models.dart';
import '../../features/nutrition/nutrition_models.dart';
import '../../features/organization/organization_brand.dart';
import '../../features/onboarding/onboarding_models.dart';
import '../../features/workout/workout_models.dart';
import 'token_store.dart';

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode, this.code});

  final String message;
  final int? statusCode;
  final String? code;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({http.Client? client, this.tokenStore})
    : _client = client ?? http.Client();

  static const String _configuredBaseUrl = String.fromEnvironment(
    'FITGYM_API_URL',
  );
  static String get baseUrl => _configuredBaseUrl.isNotEmpty
      ? _configuredBaseUrl
      : !kIsWeb && defaultTargetPlatform == TargetPlatform.android
      ? 'http://10.0.2.2:5202'
      : 'http://localhost:5202';

  final http.Client _client;
  final TokenStore? tokenStore;
  Future<void> _storageTask = Future.value();
  String? _accessToken;
  String? _refreshToken;
  Future<bool>? _refreshing;
  void Function()? onSessionExpired;
  void Function()? onPasswordChangeRequired;

  /// The desk locked this member: the session is over and the reason must be shown.
  void Function(String message)? onAccountLocked;

  Future<OrganizationBrand> loadBrand() async {
    final response = await _client
        .get(
          Uri.parse('$baseUrl/api/organization'),
          headers: {'Accept': 'application/json'},
        )
        .timeout(const Duration(seconds: 8));
    if (response.statusCode != 200) {
      throw ApiException(
        'Không thể tải thông tin đơn vị.',
        statusCode: response.statusCode,
      );
    }
    return OrganizationBrand.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
    );
  }

  Future<void> login(String userNameOrEmail, String password) async {
    final response = await _client
        .post(
          Uri.parse('$baseUrl/api/auth/login'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'userNameOrEmail': userNameOrEmail,
            'password': password,
          }),
        )
        .timeout(const Duration(seconds: 12));
    if (response.statusCode == 403) {
      throw ApiException(
        _message(response) ??
            'Tài khoản nhân viên hoặc quản lý đăng nhập trên trang web.',
        statusCode: 403,
      );
    }
    if (response.statusCode == 429) {
      throw ApiException(
        _message(response) ?? 'Bạn thử quá nhiều lần. Vui lòng đợi một phút.',
        statusCode: 429,
      );
    }
    if (response.statusCode == 423) {
      throw ApiException(
        _message(response) ??
            'Tài khoản tạm khóa do nhập sai mật khẩu nhiều lần.',
        statusCode: 423,
      );
    }
    if (response.statusCode != 200) {
      throw ApiException(
        'Tài khoản hoặc mật khẩu không đúng.',
        statusCode: response.statusCode,
      );
    }
    final json =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final token = json['accessToken'] as String?;
    if (token == null || token.isEmpty) {
      throw const ApiException('Máy chủ không trả về access token.');
    }
    try {
      await _saveSession(token, json['refreshToken'] as String?);
    } catch (_) {
      throw const ApiException('Không thể lưu phiên đăng nhập an toàn.');
    }
  }

  Future<bool> restoreSession() async {
    if (tokenStore == null) return false;
    try {
      await _storageTask;
      final stored = await tokenStore!.read();
      if (stored == null || stored.isEmpty) return false;
      // Sessions saved before refresh tokens were a bare access token.
      if (stored.startsWith('{')) {
        final json = jsonDecode(stored) as Map<String, dynamic>;
        _accessToken = json['access'] as String?;
        _refreshToken = json['refresh'] as String?;
      } else {
        _accessToken = stored;
      }
      return _accessToken != null;
    } catch (_) {
      return false;
    }
  }

  Future<void> _saveSession(String access, String? refresh) async {
    if (tokenStore != null) {
      await _enqueueStorage(
        () => tokenStore!.write(
          jsonEncode({'access': access, 'refresh': ?refresh}),
        ),
      );
    }
    _accessToken = access;
    _refreshToken = refresh;
  }

  /// Trades the refresh token for a new access token once; concurrent 401s share it.
  /// False when the server refuses it; network errors propagate so being offline never signs out.
  Future<bool> _refresh() =>
      _refreshing ??= _requestRefresh().whenComplete(() => _refreshing = null);

  Future<bool> _requestRefresh() async {
    final refresh = _refreshToken;
    if (refresh == null) return false;
    final response = await _client
        .post(
          Uri.parse('$baseUrl/api/auth/refresh'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'refreshToken': refresh}),
        )
        .timeout(const Duration(seconds: 12));
    if (_code(response) == 'ACCOUNT_LOCKED') _ensureSuccess(response);
    if (response.statusCode != 200) return false;
    final json =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    await _saveSession(
      json['accessToken'] as String,
      json['refreshToken'] as String?,
    );
    return true;
  }

  /// Sends an authorised request; on 401 refreshes the session once and retries.
  Future<http.Response> _send(
    Future<http.Response> Function(Map<String, String> headers) request,
  ) async {
    var response = await request(_authorizedHeaders())
        .timeout(const Duration(seconds: 12));
    if (response.statusCode == 401 && await _refresh()) {
      response = await request(_authorizedHeaders())
          .timeout(const Duration(seconds: 12));
    }
    return response;
  }

  Future<void> clearSession() async {
    _accessToken = null;
    _refreshToken = null;
    if (tokenStore != null) {
      await _enqueueStorage(() => tokenStore!.clear());
    }
  }

  void logout() {
    final token = _accessToken;
    if (token != null) {
      unawaited(
        _client
            .post(
              Uri.parse('$baseUrl/api/auth/logout'),
              headers: {
                'Authorization': 'Bearer $token',
                'Accept': 'application/json',
              },
            )
            .timeout(const Duration(seconds: 6))
            .catchError((Object _) => http.Response('', 204)),
      );
    }
    unawaited(clearSession().catchError((Object _) {}));
  }

  Future<String> forgotPassword(String phoneNumber, {String? note}) async {
    final response = await _client
        .post(
          Uri.parse('$baseUrl/api/auth/forgot-password'),
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode({
            'phoneNumber': phoneNumber.trim(),
            if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
          }),
        )
        .timeout(const Duration(seconds: 12));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        _message(response) ?? 'Không gửi được yêu cầu đặt lại mật khẩu.',
        statusCode: response.statusCode,
        code: _code(response),
      );
    }
    final json =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return (json['message'] as String?) ??
        'Nếu số điện thoại đã đăng ký tài khoản hội viên, yêu cầu đặt lại mật khẩu đã được gửi tới nhân viên phòng tập.';
  }

  Future<void> _enqueueStorage(Future<void> Function() action) {
    final task = _storageTask.then((_) => action());
    _storageTask = task.catchError((Object _) {});
    return task;
  }

  Future<TrainingProfile?> loadTrainingProfile() async {
    final result = await _get(
      '/api/member/training-profile',
      allowNoContent: true,
    );
    return result == null
        ? null
        : TrainingProfile.fromJson(result as Map<String, dynamic>);
  }

  Future<MemberPlan?> loadCurrentPlan() async {
    final row = await _get(
      '/api/member/training-plans/current',
      allowNoContent: true,
    );
    return row == null
        ? null
        : MemberPlan.fromJson(row as Map<String, dynamic>);
  }

  Future<CheckInCode> loadCheckInCode() async => CheckInCode.fromJson(
    await _get('/api/member/check-in-code') as Map<String, dynamic>,
  );

  Future<MemberPlan> suggestPlan() async => MemberPlan.fromJson(
    await _post('/api/member/training-plans/suggest', {})
        as Map<String, dynamic>,
  );

  Future<MemberPlan> applyPlan(int id) async => MemberPlan.fromJson(
    await _post('/api/member/training-plans/$id/apply', {})
        as Map<String, dynamic>,
  );

  Future<List<MemberSession>> loadSessions(DateTime from, DateTime to) async {
    String date(DateTime x) =>
        '${x.year.toString().padLeft(4, '0')}-${x.month.toString().padLeft(2, '0')}-${x.day.toString().padLeft(2, '0')}';
    final rows = await _get(
      '/api/member/training-sessions?from=${date(from)}&to=${date(to)}',
    ) as List<dynamic>;
    return rows
        .map((x) => MemberSession.fromJson(x as Map<String, dynamic>))
        .toList();
  }

  Future<SessionLog> loadSessionLog(int sessionId) async => SessionLog.fromJson(
    await _get('/api/member/training-sessions/$sessionId/log')
        as Map<String, dynamic>,
  );

  Future<void> saveSet(int sessionId, LoggedSet set) => _put(
    '/api/member/training-sessions/$sessionId/sets',
    set.toJson(),
    allowNoContent: true,
  );

  Future<void> deleteSet(int sessionId, int exerciseId, int setNumber) =>
      _delete(
        '/api/member/training-sessions/$sessionId/sets/$exerciseId/$setNumber',
      );

  /// Stores one form check in KET_QUA_PHAN_TICH_AI with its fault counts (CHI_TIET_LOI_AI).
  /// [sessionId] null is a practice run from the library, owned by the member.
  /// Returns the new row's id, the name its clip is kept under on this device.
  Future<int?> saveAnalysis(
    int? sessionId, {
    required int exerciseId,
    required int reps,
    required double confidence,
    required String note,
    required String modelVersion,
    int? manualReps,
    double? fps,
    String? device,
    List<({String code, int count})> faults = const [],
    List<Map<String, Object?>> repDetails = const [],
    String? painArea,
    String? tiredArea,
  }) async => switch (await _post(
    sessionId == null
        ? '/api/member/analyses'
        : '/api/member/training-sessions/$sessionId/analyses',
    {
      'exerciseId': exerciseId,
      'reps': reps,
      'confidence': double.parse(confidence.toStringAsFixed(4)),
      'note': note,
      'modelVersion': modelVersion,
      'manualReps': manualReps,
      if (fps != null) 'fps': double.parse(fps.toStringAsFixed(1)),
      'device': device,
      'faults': [
        for (final f in faults) {'code': f.code, 'count': f.count},
      ],
      'repDetails': repDetails,
      'painArea': painArea,
      'tiredArea': tiredArea,
    },
  )) {
    {'maPhanTich': final int id} => id,
    _ => null,
  };

  /// Form rules of an AI-checked exercise from SQL, in the shape SquatConfig.fromJson reads.
  Future<Map<String, dynamic>> aiRules(int exerciseId) async =>
      await _get('/api/member/exercises/$exerciseId/ai-rules')
          as Map<String, dynamic>;

  /// Adds a corrective of [faultCode] to the next scheduled session (BAI_THEM_BUOI_TAP); returns that session's id.
  Future<int> addCorrective(String faultCode, int exerciseId) async =>
      ((await _post('/api/member/correctives', {
            'faultCode': faultCode,
            'exerciseId': exerciseId,
          })) as Map<String, dynamic>)['sessionId']
          as int;

  /// Weekly sets per group, AI faults per week, weight trend and today's rest check-in.
  Future<ProgressInsights> progressInsights() async =>
      ProgressInsights.fromJson(
        await _get('/api/member/progress/insights') as Map<String, dynamic>,
      );

  Future<NutritionProfileModel> nutritionProfile() async =>
      NutritionProfileModel.fromJson(
        await _get('/api/member/nutrition/profile') as Map<String, dynamic>,
      );

  Future<NutritionProfileModel> saveNutritionProfile(
    NutritionProfileUpdateModel profile,
  ) async => NutritionProfileModel.fromJson(
    await _put('/api/member/nutrition/profile', profile.toJson())
        as Map<String, dynamic>,
  );

  Future<NutritionWeekModel> nutritionWeek({DateTime? start}) async =>
      NutritionWeekModel.fromJson(
        await _get('/api/member/nutrition/week${nutritionDayQuery(start)}')
            as Map<String, dynamic>,
      );

  Future<NutritionWeekModel> createNutritionWeek(DateTime start) async =>
      NutritionWeekModel.fromJson(
        await _post('/api/member/nutrition/week', {
          'start': start.toIso8601String().substring(0, 10),
        }) as Map<String, dynamic>,
      );

  Future<void> updateNutritionMeal(
    int mealId,
    NutritionMealStatusUpdateModel update,
  ) => _put(
    '/api/member/nutrition/meals/$mealId',
    update.toJson(),
    allowNoContent: true,
  );

  Future<List<NutritionDishOptionModel>> nutritionAlternativeDishes(
    String meal,
  ) async => [
    for (final dish in await _get(
      '/api/member/nutrition/dishes?meal=${Uri.encodeQueryComponent(meal)}',
    ) as List)
      NutritionDishOptionModel.fromJson(dish as Map<String, dynamic>),
  ];

  Future<void> swapNutritionMealDish(int mealId, int dishId) => _put(
    '/api/member/nutrition/meals/$mealId/dish',
    {'dishId': dishId},
    allowNoContent: true,
  );

  Future<void> setFoodBought(DateTime weekStart, int foodId, bool bought) =>
      _put('/api/member/nutrition/shopping/$foodId', {
        'start': weekStart.toIso8601String().substring(0, 10),
        'bought': bought,
      }, allowNoContent: true);

  Future<List<NutritionPriceModel>> nutritionPrices() async => [
    for (final price in await _get('/api/member/nutrition/prices') as List)
      NutritionPriceModel.fromJson(price as Map<String, dynamic>),
  ];

  Future<void> saveNutritionPrice(NutritionPriceUpdateModel price) => _put(
    '/api/member/nutrition/prices',
    price.toJson(),
    allowNoContent: true,
  );

  Future<List<NutritionSafetyAlertModel>> nutritionWarnings({
    DateTime? start,
  }) async => [
    for (final alert in await _get(
      '/api/member/nutrition/warnings${nutritionDayQuery(start)}',
    ) as List)
      NutritionSafetyAlertModel.fromJson(alert as Map<String, dynamic>),
  ];

  /// Saves today's rest check-in (CHECKIN_NGHI_NGOI, hội viên tự khai) and returns whether to train lighter.
  Future<RecoveryAdvice> saveRecovery(
    double sleepHours,
    int energy,
    int soreness, {
    String? health,
    int? mood,
    double? weightKg,
    List<MuscleSorenessEntry>? muscleSoreness,
  }) async => RecoveryAdvice.fromJson(
    await _post('/api/member/recovery-checkins', {
      'sleepHours': sleepHours,
      'energy': energy,
      'soreness': soreness,
      'health': ?health,
      'mood': ?mood,
      'weightKg': ?weightKg,
      if (muscleSoreness != null && muscleSoreness.isNotEmpty)
        'muscleSoreness': [for (final x in muscleSoreness) x.toJson()],
    }) as Map<String, dynamic>,
  );

  Future<DailyCheckInToday> loadDailyCheckInToday() async =>
      DailyCheckInToday.fromJson(
        await _get('/api/member/daily-checkin/today') as Map<String, dynamic>,
      );

  Future<void> deferDailyCheckIn() =>
      _post('/api/member/daily-checkin/defer', {}, allowNoContent: true);

  Future<MemberSettings> settings() async => MemberSettings.fromJson(
    await _get('/api/member/settings') as Map<String, dynamic>,
  );

  Future<void> saveSettings(MemberSettings settings) =>
      _put('/api/member/settings', settings.toJson(), allowNoContent: true);

  /// Ids of the notices the member has read (THONG_BAO_DA_DOC).
  Future<Set<String>> loadReadNoticeIds() async =>
      ((await _get('/api/member/notifications/read')) as List<dynamic>)
          .cast<String>()
          .toSet();

  Future<void> markNoticesRead(Iterable<String> ids) => _post(
    '/api/member/notifications/read',
    {'ids': ids.toList()},
    allowNoContent: true,
  );

  static const faceConsentVersion = 'FITGYM-FACE-CONSENT-001';

  Future<FaceEnrolment> loadFaceStatus() async => FaceEnrolment.fromJson(
    await _get('/api/member/face') as Map<String, dynamic>,
  );

  Future<FaceEnrolment> enrollFace(List<Uint8List> images) async =>
      FaceEnrolment.fromJson(
        await _post('/api/member/face', {
          'images': [for (final i in images) base64Encode(i)],
          'consentVersion': faceConsentVersion,
        }) as Map<String, dynamic>,
      );

  Future<void> deleteFace() => _delete('/api/member/face');

  /// Door device call: identified by the gate key, not by a member token.
  Future<Map<String, dynamic>> gateFace(
    Uint8List image,
    String eventId,
    String gateKey,
  ) async {
    final response = await _client
        .post(
          Uri.parse('$baseUrl/api/gate/face'),
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'X-FitGym-Gate-Key': gateKey,
          },
          body: jsonEncode({'image': base64Encode(image), 'eventId': eventId}),
        )
        .timeout(const Duration(seconds: 12));
    if (response.statusCode == 401) {
      throw const ApiException(
        'Khóa thiết bị cửa không đúng.',
        statusCode: 401,
      );
    }
    _ensureSuccess(response);
    return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
  }

  Future<OnboardingProfile> loadOnboarding() async =>
      OnboardingProfile.fromJson(
        await _get('/api/member/onboarding') as Map<String, dynamic>,
      );

  /// Sends only the given answers; the server keeps the rest.
  Future<OnboardingProfile> saveOnboarding(
    Map<String, dynamic> answers,
  ) async => OnboardingProfile.fromJson(
    await _put('/api/member/onboarding', answers) as Map<String, dynamic>,
  );

  Future<List<BodyMetric>> loadBodyMetrics() async => [
    for (final x in await _get('/api/member/body-metrics') as List<dynamic>)
      BodyMetric.fromJson(x as Map<String, dynamic>),
  ];

  Future<ProgressSummary> loadProgressSummary({int weeks = 8}) async =>
      ProgressSummary.fromJson(
        await _get('/api/member/progress/summary?weeks=$weeks')
            as Map<String, dynamic>,
      );

  Future<List<HistoryPoint>> loadExerciseHistory(int exerciseId) async => [
    for (final x in await _get(
      '/api/member/exercises/$exerciseId/history',
    ) as List<dynamic>)
      HistoryPoint.fromJson(x as Map<String, dynamic>),
  ];

  Future<List<AnalysisRecord>> loadAnalyses() async => [
    for (final x in await _get('/api/member/analyses') as List<dynamic>)
      AnalysisRecord.fromJson(x as Map<String, dynamic>),
  ];

  /// Desk contact of the gym; null before the gym is set up.
  Future<GymContact?> loadGym() async {
    final row = await _get('/api/member/gym', allowNoContent: true);
    return row == null
        ? null
        : GymContact.fromJson(row as Map<String, dynamic>);
  }

  Future<List<MuscleActivity>> loadMuscleActivity({int days = 7}) async => [
    for (final x in await _get(
      '/api/member/muscle-activity?days=$days',
    ) as List<dynamic>)
      MuscleActivity.fromJson(x as Map<String, dynamic>),
  ];

  Future<SessionSummary> finishSession(
    int sessionId,
    DateTime startedAt,
  ) async => SessionSummary.fromJson(
    await _post('/api/member/training-sessions/$sessionId/finish', {
      'startedAtUtc': startedAt.toUtc().toIso8601String(),
    }) as Map<String, dynamic>,
  );

  Future<List<MemberFreeze>> loadFreezes() async => [
    for (final row in await _get('/api/member/freezes') as List<dynamic>)
      MemberFreeze.fromJson(row as Map<String, dynamic>),
  ];

  Future<int> requestFreeze(FreezeRequest request) async =>
      (await _post('/api/member/freezes', request.toJson())
              as Map<String, dynamic>)['id']
          as int;

  Future<PlanProgress?> loadPlanProgress() async {
    final row = await _get('/api/member/progress/plan', allowNoContent: true);
    return row == null
        ? null
        : PlanProgress.fromJson(row as Map<String, dynamic>);
  }

  Future<MemberProgress> loadProgress(String period) async =>
      MemberProgress.fromJson(
        await _get('/api/member/progress?period=$period')
            as Map<String, dynamic>,
      );

  Future<List<MemberNotice>> loadNotices() async {
    final rows = await _get('/api/member/notifications') as List<dynamic>;
    return rows
        .map((x) => MemberNotice.fromJson(x as Map<String, dynamic>))
        .toList();
  }

  Future<TrainingProfile> saveTrainingProfile(
    TrainingProfileInput input,
  ) async {
    final result = await _put('/api/member/training-profile', input.toJson());
    return TrainingProfile.fromJson(result as Map<String, dynamic>);
  }

  Future<List<ExerciseSummary>> loadExercises({String? search}) async {
    final query = search == null || search.trim().isEmpty
        ? ''
        : '?search=${Uri.encodeQueryComponent(search.trim())}';
    final rows = await _get('/api/member/exercises$query') as List<dynamic>;
    return rows
        .map((row) => ExerciseSummary.fromJson(row as Map<String, dynamic>))
        .toList();
  }

  Future<Map<String, dynamic>?> loadLatestAnalysis() async {
    final now = DateTime.now();
    final sessions = await loadSessions(
      now.subtract(const Duration(days: 90)),
      now,
    );
    sessions.sort((a, b) => b.date.compareTo(a.date));
    Map<String, dynamic>? latest;
    for (final session in sessions) {
      final rows = await _get(
        '/api/member/training-sessions/${session.id}/analyses',
      ) as List<dynamic>;
      for (final row in rows.cast<Map<String, dynamic>>()) {
        if (latest == null ||
            DateTime.parse(row['ngayPhanTich'] as String)
                .isAfter(DateTime.parse(latest['ngayPhanTich'] as String))) {
          latest = row;
        }
      }
    }
    return latest;
  }

  Future<ExerciseDetail> loadExercise(int id) async => ExerciseDetail.fromJson(
    await _get('/api/member/exercises/$id') as Map<String, dynamic>,
  );

  Future<void> changePassword(
    String currentPassword,
    String newPassword,
    String confirmPassword,
  ) async {
    await _post('/api/auth/change-password', {
      'currentPassword': currentPassword,
      'newPassword': newPassword,
      'confirmPassword': confirmPassword,
    }, allowNoContent: true);
    await clearSession();
  }

  Future<MemberDashboardData> loadDashboard() async {
    final results = await Future.wait<dynamic>([
      _get('/api/member/me'),
      _get('/api/member/subscriptions/current', allowNoContent: true),
      _get('/api/member/payments'),
      _get('/api/member/check-ins'),
      _get('/api/member/subscriptions'),
    ]);
    return MemberDashboardData(
      profile: MemberProfile.fromJson(results[0] as Map<String, dynamic>),
      subscription: results[1] == null
          ? null
          : CurrentSubscription.fromJson(results[1] as Map<String, dynamic>),
      payments: (results[2] as List<dynamic>)
          .map((item) => MemberPayment.fromJson(item as Map<String, dynamic>))
          .toList(),
      checkIns: (results[3] as List<dynamic>)
          .map((item) => MemberCheckIn.fromJson(item as Map<String, dynamic>))
          .toList(),
      subscriptions: (results[4] as List<dynamic>)
          .map(
            (item) => MemberRegistration.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
    );
  }

  Future<List<MemberRegistration>> loadSubscriptions() async {
    final rows = await _get('/api/member/subscriptions') as List<dynamic>;
    return rows
        .map((row) => MemberRegistration.fromJson(row as Map<String, dynamic>))
        .toList();
  }

  Future<List<MemberPayment>> loadPayments() async {
    final rows = await _get('/api/member/payments') as List<dynamic>;
    return rows
        .map((row) => MemberPayment.fromJson(row as Map<String, dynamic>))
        .toList();
  }

  Future<List<MemberCheckIn>> loadCheckIns() async {
    final rows = await _get('/api/member/check-ins') as List<dynamic>;
    return rows
        .map((row) => MemberCheckIn.fromJson(row as Map<String, dynamic>))
        .toList();
  }

  Future<List<MemberPackage>> loadPackages() async {
    final rows = await _get('/api/member/packages') as List<dynamic>;
    return rows
        .map((row) => MemberPackage.fromJson(row as Map<String, dynamic>))
        .toList();
  }

  Future<RenewalQuote> quoteRenewal(int registrationId, int packageId) async {
    final uri = Uri(
      path: '/api/member/renewals/quote',
      queryParameters: {
        'registrationId': '$registrationId',
        'packageId': '$packageId',
      },
    );
    return RenewalQuote.fromJson(
      await _get(uri.toString()) as Map<String, dynamic>,
    );
  }

  Future<RenewalResult> createRenewal(
    int registrationId,
    int packageId,
    RenewalQuote quote,
    String requestKey,
  ) async {
    final result = await _post('/api/member/renewals', {
      'sourceRegistrationId': registrationId,
      'packageId': packageId,
      'expectedStartDate': quote.startDate.toIso8601String(),
      'expectedEndDate': quote.endDate.toIso8601String(),
      'expectedTotalAmount': quote.totalAmount,
      'requestKey': requestKey,
    });
    return RenewalResult.fromJson(result as Map<String, dynamic>);
  }

  Future<List<int>> loadPaymentQr(int paymentId) async {
    final response = await _send(
      (headers) => _client.get(
        Uri.parse('$baseUrl/api/member/payments/$paymentId/qr'),
        headers: headers,
      ),
    );
    _ensureSuccess(response);
    if (response.headers['content-type']?.startsWith('image/png') != true) {
      throw const ApiException('Không thể tải mã QR thanh toán.');
    }
    return response.bodyBytes;
  }

  Future<dynamic> _post(
    String path,
    Map<String, dynamic> body, {
    bool allowNoContent = false,
  }) async {
    final response = await _send(
      (headers) => _client.post(
        Uri.parse('$baseUrl$path'),
        headers: {...headers, 'Content-Type': 'application/json'},
        body: jsonEncode(body),
      ),
    );
    _ensureSuccess(response);
    if (allowNoContent && response.statusCode == 204) return null;
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  Future<dynamic> _put(
    String path,
    Map<String, dynamic> body, {
    bool allowNoContent = false,
  }) async {
    final response = await _send(
      (headers) => _client.put(
        Uri.parse('$baseUrl$path'),
        headers: {...headers, 'Content-Type': 'application/json'},
        body: jsonEncode(body),
      ),
    );
    _ensureSuccess(response);
    if (allowNoContent && response.statusCode == 204) return null;
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  Future<void> _delete(String path) async {
    final response = await _send(
      (headers) => _client.delete(Uri.parse('$baseUrl$path'), headers: headers),
    );
    _ensureSuccess(response);
  }

  Map<String, String> _authorizedHeaders() {
    final token = _accessToken;
    if (token == null) {
      throw const ApiException('Phiên đăng nhập đã kết thúc.', statusCode: 401);
    }
    return {'Authorization': 'Bearer $token', 'Accept': 'application/json'};
  }

  void _ensureSuccess(http.Response response) {
    if (response.statusCode == 401) {
      _expireSession();
      throw const ApiException('Phiên đăng nhập đã hết hạn.', statusCode: 401);
    }
    if (response.statusCode == 403) {
      final code = _code(response);
      if (code == 'PASSWORD_CHANGE_REQUIRED') {
        onPasswordChangeRequired?.call();
      }
      if (code == 'ACCOUNT_LOCKED' && _accessToken != null) {
        logout();
        onAccountLocked?.call(
          _message(response) ?? 'Tài khoản đã bị khóa, liên hệ quầy.',
        );
      }
      throw ApiException(
        _message(response) ?? 'Không có quyền thực hiện thao tác này.',
        statusCode: 403,
        code: code,
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        _message(response) ?? 'Không thể xử lý yêu cầu.',
        statusCode: response.statusCode,
        code: _code(response),
      );
    }
  }

  String? _code(http.Response response) {
    try {
      final body =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      return body['code'] as String?;
    } catch (_) {
      return null;
    }
  }

  String? _message(http.Response response) {
    try {
      final body =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      return body['message'] as String?;
    } catch (_) {
      return null; // The server may return a non-JSON error.
    }
  }

  Future<dynamic> _get(String path, {bool allowNoContent = false}) async {
    final response = await _send(
      (headers) => _client.get(Uri.parse('$baseUrl$path'), headers: headers),
    );
    if (allowNoContent && response.statusCode == 204) return null;
    _ensureSuccess(response);
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  void _expireSession() {
    if (_accessToken == null) return;
    logout();
    onSessionExpired?.call();
  }
}
