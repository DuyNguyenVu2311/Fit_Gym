/// Models for /api/member/progress/insights, rest check-in and member settings,
/// plus the one-line "bước tiếp theo" under each progress figure (docs/QUYET_DINH_THIET_KE_LAI.md, mục Tiến độ).
library;

double _d(Object? v) => (v as num).toDouble();

/// 10880.3 -> "10.880,3", 920 -> "920", 1500 -> "1.500", 0.5 -> "0,5" (Vietnamese format).
String fmtNumber(double v) {
  final rounded = (v * 10).round() / 10;
  final sign = rounded < 0 ? '-' : '';
  final parts = rounded.abs().toStringAsFixed(1).split('.');
  final intPart = parts[0].replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
  return parts[1] == '0' ? '$sign$intPart' : '$sign$intPart,${parts[1]}';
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

class MuscleSorenessEntry {
  const MuscleSorenessEntry({required this.group, required this.level});

  factory MuscleSorenessEntry.fromJson(Map<String, dynamic> j) =>
      MuscleSorenessEntry(
        group: j['group'] as String,
        level: (j['level'] as num).toInt(),
      );

  final String group;
  final int level;

  Map<String, dynamic> toJson() => {'group': group, 'level': level};
}

/// Member's own answers (hội viên tự khai).
class RecoveryCheckIn {
  const RecoveryCheckIn(
    this.date,
    this.sleepHours,
    this.energy,
    this.soreness, {
    this.health = 'Khoe',
    this.mood = 3,
    this.weightKg,
    this.muscleSoreness = const [],
  });
  factory RecoveryCheckIn.fromJson(Map<String, dynamic> j) => RecoveryCheckIn(
    DateTime.parse(j['date'] as String),
    _d(j['sleepHours']),
    j['energy'] as int,
    j['soreness'] as int,
    health: (j['health'] as String?) ?? 'Khoe',
    mood: (j['mood'] as num?)?.toInt() ?? 3,
    weightKg: (j['weightKg'] as num?)?.toDouble(),
    muscleSoreness: [
      for (final x in (j['muscleSoreness'] as List?) ?? const [])
        MuscleSorenessEntry.fromJson(x as Map<String, dynamic>),
    ],
  );
  final DateTime date;
  final double sleepHours;
  final int energy, soreness;
  final String health;
  final int mood;
  final double? weightKg;
  final List<MuscleSorenessEntry> muscleSoreness;
}

class RecoveryAdvice {
  const RecoveryAdvice(
    this.reduceLoad,
    this.message, {
    this.shouldRest = false,
    this.affectedGroups = const [],
  });
  factory RecoveryAdvice.fromJson(Map<String, dynamic> j) => RecoveryAdvice(
    j['reduceLoad'] as bool,
    j['message'] as String,
    shouldRest: (j['shouldRest'] as bool?) ?? false,
    affectedGroups: [
      for (final x in (j['affectedGroups'] as List?) ?? const []) x as String,
    ],
  );
  final bool reduceLoad;
  final bool shouldRest;
  final String message;
  final List<String> affectedGroups;
}

class DailyCheckInSummary {
  const DailyCheckInSummary({
    required this.checkedIn,
    required this.deferredToday,
    required this.shouldPrompt,
  });

  factory DailyCheckInSummary.fromJson(Map<String, dynamic> j) =>
      DailyCheckInSummary(
        checkedIn: (j['checkedIn'] as bool?) ?? false,
        deferredToday: (j['deferredToday'] as bool?) ?? false,
        shouldPrompt: (j['shouldPrompt'] as bool?) ?? false,
      );

  final bool checkedIn;
  final bool deferredToday;
  final bool shouldPrompt;
}

class DailyCheckInToday {
  const DailyCheckInToday({
    required this.date,
    required this.checkedIn,
    required this.deferredToday,
    required this.shouldPrompt,
    this.checkIn,
    this.advice,
  });

  factory DailyCheckInToday.fromJson(Map<String, dynamic> j) =>
      DailyCheckInToday(
        date: (j['date'] as String?) ?? '',
        checkedIn: (j['checkedIn'] as bool?) ?? false,
        deferredToday: (j['deferredToday'] as bool?) ?? false,
        shouldPrompt: (j['shouldPrompt'] as bool?) ?? false,
        checkIn: j['checkIn'] == null
            ? null
            : RecoveryCheckIn.fromJson(j['checkIn'] as Map<String, dynamic>),
        advice: j['advice'] == null
            ? null
            : RecoveryAdvice.fromJson(j['advice'] as Map<String, dynamic>),
      );

  final String date;
  final bool checkedIn;
  final bool deferredToday;
  final bool shouldPrompt;
  final RecoveryCheckIn? checkIn;
  final RecoveryAdvice? advice;
}

class ComparisonMetric {
  const ComparisonMetric({
    required this.current,
    required this.previous,
    required this.delta,
    required this.percentChange,
    required this.hasEnoughData,
    required this.label,
  });

  factory ComparisonMetric.fromJson(Map<String, dynamic> j) =>
      ComparisonMetric(
        current: (j['current'] as num?)?.toDouble(),
        previous: (j['previous'] as num?)?.toDouble(),
        delta: (j['delta'] as num?)?.toDouble(),
        percentChange: (j['percentChange'] as num?)?.toDouble(),
        hasEnoughData: (j['hasEnoughData'] as bool?) ?? false,
        label: (j['label'] as String?) ?? 'Chưa đủ dữ liệu',
      );

  final double? current;
  final double? previous;
  final double? delta;
  final double? percentChange;
  final bool hasEnoughData;
  final String label;
}

class SevenDayComparison {
  const SevenDayComparison({
    required this.currentFrom,
    required this.currentTo,
    required this.previousFrom,
    required this.previousTo,
    required this.sessions,
    required this.volumeKg,
    required this.weightKg,
  });

  factory SevenDayComparison.fromJson(Map<String, dynamic> j) =>
      SevenDayComparison(
        currentFrom: (j['currentFrom'] as String?) ?? '',
        currentTo: (j['currentTo'] as String?) ?? '',
        previousFrom: (j['previousFrom'] as String?) ?? '',
        previousTo: (j['previousTo'] as String?) ?? '',
        sessions: ComparisonMetric.fromJson(
          j['sessions'] as Map<String, dynamic>,
        ),
        volumeKg: ComparisonMetric.fromJson(
          j['volumeKg'] as Map<String, dynamic>,
        ),
        weightKg: ComparisonMetric.fromJson(
          j['weightKg'] as Map<String, dynamic>,
        ),
      );

  final String currentFrom;
  final String currentTo;
  final String previousFrom;
  final String previousTo;
  final ComparisonMetric sessions;
  final ComparisonMetric volumeKg;
  final ComparisonMetric weightKg;
}

class PlanAdherenceWeek {
  const PlanAdherenceWeek({
    required this.weekStart,
    required this.planned,
    required this.completed,
    required this.percent,
    required this.skippedDueToFreeze,
  });

  factory PlanAdherenceWeek.fromJson(Map<String, dynamic> j) =>
      PlanAdherenceWeek(
        weekStart: (j['weekStart'] as String?) ?? '',
        planned: (j['planned'] as num?)?.toInt() ?? 0,
        completed: (j['completed'] as num?)?.toInt() ?? 0,
        percent: (j['percent'] as num?)?.toDouble() ?? 0,
        skippedDueToFreeze: (j['skippedDueToFreeze'] as bool?) ?? false,
      );

  final String weekStart;
  final int planned;
  final int completed;
  final double percent;
  final bool skippedDueToFreeze;
}

class PlanAdherence {
  const PlanAdherence({
    required this.hasActivePlan,
    this.planName,
    required this.overallPercent,
    required this.completedSessions,
    required this.plannedSessions,
    required this.canLapKeHoachMoi,
    this.weeks = const [],
  });

  factory PlanAdherence.fromJson(Map<String, dynamic> j) => PlanAdherence(
    hasActivePlan: (j['hasActivePlan'] as bool?) ?? false,
    planName: j['planName'] as String?,
    overallPercent: (j['overallPercent'] as num?)?.toDouble() ?? 0,
    completedSessions: (j['completedSessions'] as num?)?.toInt() ?? 0,
    plannedSessions: (j['plannedSessions'] as num?)?.toInt() ?? 0,
    canLapKeHoachMoi: (j['canLapKeHoachMoi'] as bool?) ?? false,
    weeks: [
      for (final x in (j['weeks'] as List?) ?? const [])
        PlanAdherenceWeek.fromJson(x as Map<String, dynamic>),
    ],
  );

  final bool hasActivePlan;
  final String? planName;
  final double overallPercent;
  final int completedSessions;
  final int plannedSessions;
  final bool canLapKeHoachMoi;
  final List<PlanAdherenceWeek> weeks;
}

class MuscleRecoveryItem {
  const MuscleRecoveryItem({
    required this.group,
    required this.sets,
    this.lastTrainedUtc,
    required this.state,
    this.secondaryOnly = false,
    this.sorenessLevel = 0,
    this.shouldRest = false,
  });

  factory MuscleRecoveryItem.fromJson(Map<String, dynamic> j) =>
      MuscleRecoveryItem(
        group: j['group'] as String,
        sets: (j['sets'] as num?)?.toDouble() ?? 0,
        lastTrainedUtc: j['lastTrainedUtc'] == null
            ? null
            : DateTime.tryParse(j['lastTrainedUtc'] as String),
        state: (j['state'] as String?) ?? 'ChuaTap',
        secondaryOnly: (j['secondaryOnly'] as bool?) ?? false,
        sorenessLevel: (j['sorenessLevel'] as num?)?.toInt() ?? 0,
        shouldRest: (j['shouldRest'] as bool?) ?? false,
      );

  final String group;
  final double sets;
  final DateTime? lastTrainedUtc;
  final String state;
  final bool secondaryOnly;
  final int sorenessLevel;
  final bool shouldRest;
}

class ProgressInsights {
  const ProgressInsights(
    this.muscleSets,
    this.aiFaults,
    this.weight,
    this.recovery, {
    this.dailyCheckIn,
    this.comparison,
    this.adherence,
    this.advice,
    this.muscleRecovery = const [],
  });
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
    dailyCheckIn: j['dailyCheckIn'] == null
        ? null
        : DailyCheckInSummary.fromJson(
            j['dailyCheckIn'] as Map<String, dynamic>,
          ),
    comparison: j['comparison'] == null
        ? null
        : SevenDayComparison.fromJson(j['comparison'] as Map<String, dynamic>),
    adherence: j['adherence'] == null
        ? null
        : PlanAdherence.fromJson(j['adherence'] as Map<String, dynamic>),
    advice: j['advice'] == null
        ? null
        : RecoveryAdvice.fromJson(j['advice'] as Map<String, dynamic>),
    muscleRecovery: [
      for (final x in (j['muscleRecovery'] as List?) ?? const [])
        MuscleRecoveryItem.fromJson(x as Map<String, dynamic>),
    ],
  );
  final List<MuscleWeekSets> muscleSets;
  final List<AiFaultWeek> aiFaults;
  final List<WeightPoint> weight;
  final RecoveryCheckIn? recovery;
  final DailyCheckInSummary? dailyCheckIn;
  final SevenDayComparison? comparison;
  final PlanAdherence? adherence;
  final RecoveryAdvice? advice;
  final List<MuscleRecoveryItem> muscleRecovery;
}

/// Rest reminder time and switches (CAI_DAT_HOI_VIEN).
class MemberSettings {
  const MemberSettings({
    this.reminderHour = 7,
    this.reminderMinute = 0,
    this.reminderOn = true,
    this.nutritionOn = false,
    this.deferredCheckInDate,
  });
  factory MemberSettings.fromJson(Map<String, dynamic> j) {
    final parts = (j['reminderTime'] as String).split(':');
    return MemberSettings(
      reminderHour: int.parse(parts[0]),
      reminderMinute: int.parse(parts[1]),
      reminderOn: j['reminderOn'] as bool,
      nutritionOn: j['nutritionOn'] as bool,
      deferredCheckInDate: j['deferredCheckInDate'] as String?,
    );
  }
  final int reminderHour, reminderMinute;
  final bool reminderOn, nutritionOn;
  final String? deferredCheckInDate;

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
