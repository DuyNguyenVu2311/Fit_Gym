/// Models for /api/member/progress/insights, rest check-in and member settings,
/// plus the one-line "bước tiếp theo" under each progress figure (docs/QUYET_DINH_THIET_KE_LAI.md, mục Tiến độ).
library;

double _d(Object? v) => (v as num).toDouble();

/// 6.5 -> "6,5", 4.0 -> "4" (Vietnamese decimal comma).
String fmtNumber(double v) {
  final rounded = (v * 10).round() / 10;
  return rounded == rounded.roundToDouble()
      ? rounded.toInt().toString()
      : rounded.toStringAsFixed(1).replaceAll('.', ',');
}

class MuscleWeekSets {
  const MuscleWeekSets(this.group, this.thisWeek, this.lastWeek);
  factory MuscleWeekSets.fromJson(Map<String, dynamic> j) => MuscleWeekSets(
    j['group'] as String,
    _d(j['thisWeek']),
    _d(j['lastWeek']),
  );
  final String group;
  final double thisWeek, lastWeek;
}

class AiFaultWeek {
  const AiFaultWeek(this.weekStart, this.code, this.name, this.reps);
  factory AiFaultWeek.fromJson(Map<String, dynamic> j) => AiFaultWeek(
    DateTime.parse(j['weekStart'] as String),
    j['code'] as String,
    j['name'] as String,
    j['reps'] as int,
  );
  final DateTime weekStart;
  final String code, name;
  final int reps;
}

class WeightPoint {
  const WeightPoint(this.date, this.kg, this.trendKg);
  factory WeightPoint.fromJson(Map<String, dynamic> j) => WeightPoint(
    DateTime.parse(j['date'] as String),
    _d(j['kg']),
    _d(j['trendKg']),
  );
  final DateTime date;
  final double kg, trendKg;
}

/// Member's own answers (hội viên tự khai).
class RecoveryCheckIn {
  const RecoveryCheckIn(this.date, this.sleepHours, this.energy, this.soreness);
  factory RecoveryCheckIn.fromJson(Map<String, dynamic> j) => RecoveryCheckIn(
    DateTime.parse(j['date'] as String),
    _d(j['sleepHours']),
    j['energy'] as int,
    j['soreness'] as int,
  );
  final DateTime date;
  final double sleepHours;
  final int energy, soreness;
}

class RecoveryAdvice {
  const RecoveryAdvice(this.reduceLoad, this.message);
  factory RecoveryAdvice.fromJson(Map<String, dynamic> j) =>
      RecoveryAdvice(j['reduceLoad'] as bool, j['message'] as String);
  final bool reduceLoad;
  final String message;
}

class ProgressInsights {
  const ProgressInsights(
    this.muscleSets,
    this.aiFaults,
    this.weight,
    this.recovery,
  );
  factory ProgressInsights.fromJson(Map<String, dynamic> j) => ProgressInsights(
    [
      for (final x in j['muscleSets'] as List)
        MuscleWeekSets.fromJson(x as Map<String, dynamic>),
    ],
    [
      for (final x in j['aiFaults'] as List)
        AiFaultWeek.fromJson(x as Map<String, dynamic>),
    ],
    [
      for (final x in j['weight'] as List)
        WeightPoint.fromJson(x as Map<String, dynamic>),
    ],
    j['recovery'] == null
        ? null
        : RecoveryCheckIn.fromJson(j['recovery'] as Map<String, dynamic>),
  );
  final List<MuscleWeekSets> muscleSets;
  final List<AiFaultWeek> aiFaults;
  final List<WeightPoint> weight;
  final RecoveryCheckIn? recovery;
}

/// Rest reminder time and switches (CAI_DAT_HOI_VIEN).
class MemberSettings {
  const MemberSettings({
    this.reminderHour = 7,
    this.reminderMinute = 0,
    this.reminderOn = true,
    this.nutritionOn = false,
  });
  factory MemberSettings.fromJson(Map<String, dynamic> j) {
    final parts = (j['reminderTime'] as String).split(':');
    return MemberSettings(
      reminderHour: int.parse(parts[0]),
      reminderMinute: int.parse(parts[1]),
      reminderOn: j['reminderOn'] as bool,
      nutritionOn: j['nutritionOn'] as bool,
    );
  }
  final int reminderHour, reminderMinute;
  final bool reminderOn, nutritionOn;

  String get reminderTime =>
      '${reminderHour.toString().padLeft(2, '0')}:${reminderMinute.toString().padLeft(2, '0')}';

  MemberSettings copyWith({
    int? reminderHour,
    int? reminderMinute,
    bool? reminderOn,
    bool? nutritionOn,
  }) => MemberSettings(
    reminderHour: reminderHour ?? this.reminderHour,
    reminderMinute: reminderMinute ?? this.reminderMinute,
    reminderOn: reminderOn ?? this.reminderOn,
    nutritionOn: nutritionOn ?? this.nutritionOn,
  );

  Map<String, dynamic> toJson() => {
    'reminderTime': reminderTime,
    'reminderOn': reminderOn,
    'nutritionOn': nutritionOn,
  };
}

/// The group with the biggest drop against last week, or a keep-going line. Missed sessions are not called failures.
String setsNextStep(List<MuscleWeekSets> sets) {
  if (sets.every((x) => x.thisWeek == 0 && x.lastWeek == 0)) {
    return 'Ghi buổi tập để xem số hiệp theo nhóm cơ.';
  }
  final drops = sets.where((x) => x.thisWeek < x.lastWeek).toList()
    ..sort(
      (a, b) => (b.lastWeek - b.thisWeek).compareTo(a.lastWeek - a.thisWeek),
    );
  if (drops.isEmpty) {
    return 'Số hiệp giữ bằng hoặc hơn tuần trước. Giữ nhịp này.';
  }
  final g = drops.first;
  return '${g.group}: ${fmtNumber(g.thisWeek)} hiệp, tuần trước ${fmtNumber(g.lastWeek)}. '
      'Thêm ${(g.lastWeek - g.thisWeek).ceil()} hiệp để giữ nhịp tuần trước.';
}

/// The most flagged fault of the latest week against the week before.
String aiNextStep(List<AiFaultWeek> faults) {
  if (faults.isEmpty) {
    return 'Chưa có kết quả AI. Thử AI đánh giá ở bài Squat hoặc Push-up.';
  }
  final latest = faults
      .map((x) => x.weekStart)
      .reduce((a, b) => a.isAfter(b) ? a : b);
  final top = faults
      .where((x) => x.weekStart == latest)
      .reduce((a, b) => b.reps > a.reps ? b : a);
  final before = faults
      .where(
        (x) =>
            x.code == top.code &&
            x.weekStart == latest.subtract(const Duration(days: 7)),
      )
      .fold<int>(0, (s, x) => s + x.reps);
  final advice = top.reps < before
      ? 'Tiếp tục bài sửa.'
      : 'Xem lại kế hoạch cải thiện và bài sửa.';
  // The latest week with faults may be weeks ago, so name it by date instead of "tuần này".
  final week =
      '${latest.day.toString().padLeft(2, '0')}/${latest.month.toString().padLeft(2, '0')}';
  return '${top.name}: ${top.reps} Reps tuần $week, tuần trước đó $before. $advice';
}

/// Trend change since the first weigh-in; one weigh-in is never judged alone.
String weightNextStep(List<WeightPoint> points) {
  if (points.isEmpty) return 'Chưa có số đo cân nặng.';
  if (points.length == 1) return 'Cần thêm số đo để vẽ đường xu hướng.';
  final change = points.last.trendKg - points.first.trendKg;
  final d = points.first.date;
  final since =
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';
  final dir = change.abs() < 0.05
      ? 'giữ nguyên'
      : change > 0
      ? 'tăng ${fmtNumber(change)} kg'
      : 'giảm ${fmtNumber(-change)} kg';
  return 'Xu hướng $dir từ $since. Đo cùng giờ mỗi tuần để đường xu hướng chính xác hơn.';
}

class PlanWeekProgress {
  const PlanWeekProgress({
    required this.planned,
    required this.completed,
    required this.missed,
  });
  factory PlanWeekProgress.fromJson(Map<String, dynamic> json) =>
      PlanWeekProgress(
        planned: json['planned'] as int,
        completed: json['completed'] as int,
        missed: json['missed'] as int,
      );
  final int planned;
  final int completed;
  final int missed;
}

class PlanRecentProgress {
  const PlanRecentProgress({
    required this.checkInDays,
    required this.trainedDays,
    required this.checkInWithoutTraining,
  });
  factory PlanRecentProgress.fromJson(Map<String, dynamic> json) =>
      PlanRecentProgress(
        checkInDays: json['checkInDays'] as int,
        trainedDays: json['trainedDays'] as int,
        checkInWithoutTraining: json['checkInWithoutTraining'] as int,
      );
  final int checkInDays;
  final int trainedDays;
  final int checkInWithoutTraining;
}

class PlanProgress {
  const PlanProgress({
    required this.planName,
    required this.weekIndex,
    required this.totalWeeks,
    required this.endDate,
    required this.thisWeek,
    required this.sessionsLeft,
    required this.last4Weeks,
  });

  factory PlanProgress.fromJson(Map<String, dynamic> json) => PlanProgress(
    planName: json['planName'] as String,
    weekIndex: json['weekIndex'] as int,
    totalWeeks: json['totalWeeks'] as int,
    endDate: DateTime.parse(json['endDate'] as String),
    thisWeek: PlanWeekProgress.fromJson(
      json['thisWeek'] as Map<String, dynamic>,
    ),
    sessionsLeft: json['sessionsLeft'] as int,
    last4Weeks: PlanRecentProgress.fromJson(
      json['last4Weeks'] as Map<String, dynamic>,
    ),
  );

  final String planName;
  final int weekIndex;
  final int totalWeeks;
  final DateTime endDate;
  final PlanWeekProgress thisWeek;
  final int sessionsLeft;
  final PlanRecentProgress last4Weeks;
}
