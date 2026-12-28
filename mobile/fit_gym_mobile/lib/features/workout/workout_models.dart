class LoggedSet {
  const LoggedSet({
    required this.exerciseId,
    required this.setNumber,
    this.reps,
    this.weightKg,
    this.warmup = false,
  });

  factory LoggedSet.fromJson(Map<String, dynamic> json) => LoggedSet(
    exerciseId: json['exerciseId'] as int,
    setNumber: json['setNumber'] as int,
    reps: json['reps'] as int?,
    weightKg: (json['weightKg'] as num?)?.toDouble(),
    warmup: json['warmup'] as bool? ?? false,
  );

  final int exerciseId, setNumber;
  final int? reps;
  final double? weightKg;

  /// Warm-up sets stay in the log but not in records, volume or weekly sets.
  final bool warmup;

  Map<String, dynamic> toJson() => {
    'exerciseId': exerciseId,
    'setNumber': setNumber,
    'reps': reps,
    'weightKg': weightKg,
    'warmup': warmup,
  };
}

class ExerciseLog {
  const ExerciseLog({
    required this.exerciseId,
    required this.name,
    required this.muscleGroup,
    required this.usesWeight,
    required this.plannedSets,
    this.plannedReps,
    required this.restSeconds,
    required this.sets,
    required this.previous,
    this.supportsAi = false,
  });

  factory ExerciseLog.fromJson(Map<String, dynamic> json) {
    List<LoggedSet> sets(String key) => (json[key] as List<dynamic>? ?? [])
        .map((x) => LoggedSet.fromJson(x as Map<String, dynamic>))
        .toList();
    return ExerciseLog(
      exerciseId: json['exerciseId'] as int,
      name: json['name'] as String,
      muscleGroup: json['muscleGroup'] as String? ?? '',
      usesWeight: json['usesWeight'] as bool? ?? true,
      plannedSets: json['plannedSets'] as int,
      plannedReps: json['plannedReps'] as int?,
      restSeconds: json['restSeconds'] as int,
      sets: sets('sets'),
      previous: sets('previous'),
      supportsAi: json['supportsAi'] as bool? ?? false,
    );
  }

  final int exerciseId;
  final String name, muscleGroup;
  final bool usesWeight, supportsAi;
  final int plannedSets, restSeconds;
  final int? plannedReps;
  final List<LoggedSet> sets, previous;
}

class SessionLog {
  const SessionLog({
    required this.sessionId,
    required this.date,
    required this.completed,
    required this.exercises,
  });

  factory SessionLog.fromJson(Map<String, dynamic> json) => SessionLog(
    sessionId: json['sessionId'] as int,
    date: DateTime.parse(json['date'] as String),
    completed: json['status'] == 'HoanThanh',
    exercises: (json['exercises'] as List<dynamic>)
        .map((x) => ExerciseLog.fromJson(x as Map<String, dynamic>))
        .toList(),
  );

  final int sessionId;
  final DateTime date;
  final bool completed;
  final List<ExerciseLog> exercises;
}

class SessionSummary {
  const SessionSummary({
    required this.sets,
    required this.volumeKg,
    required this.minutes,
    required this.newRecords,
  });

  factory SessionSummary.fromJson(Map<String, dynamic> json) => SessionSummary(
    sets: json['sets'] as int,
    volumeKg: (json['volumeKg'] as num).toDouble(),
    minutes: json['minutes'] as int,
    newRecords: (json['newRecords'] as List<dynamic>).cast<String>(),
  );

  final int sets, minutes;
  final double volumeKg;
  final List<String> newRecords;
}

class WeekVolume {
  const WeekVolume(
    this.weekStart,
    this.sessions,
    this.volumeKg, {
    this.reps = 0,
  });
  factory WeekVolume.fromJson(Map<String, dynamic> json) => WeekVolume(
    DateTime.parse(json['weekStart'] as String),
    json['sessions'] as int,
    (json['volumeKg'] as num).toDouble(),
    reps: json['reps'] as int? ?? 0,
  );
  final DateTime weekStart;
  final int sessions;
  final double volumeKg;

  /// Reps of sets without weight, which volumeKg leaves out.
  final int reps;
}

class ExerciseRecord {
  const ExerciseRecord({
    required this.exerciseId,
    required this.name,
    required this.date,
    this.bestWeightKg,
    this.bestReps,
    this.estimated1RmKg,
    this.heaviestKg,
    this.bestSetVolumeKg,
    this.mostReps,
  });
  factory ExerciseRecord.fromJson(Map<String, dynamic> json) => ExerciseRecord(
    exerciseId: json['exerciseId'] as int,
    name: json['name'] as String,
    date: DateTime.parse(json['date'] as String),
    bestWeightKg: (json['bestWeightKg'] as num?)?.toDouble(),
    bestReps: json['bestReps'] as int?,
    estimated1RmKg: (json['estimated1RmKg'] as num?)?.toDouble(),
    heaviestKg: (json['heaviestKg'] as num?)?.toDouble(),
    bestSetVolumeKg: (json['bestSetVolumeKg'] as num?)?.toDouble(),
    mostReps: json['mostReps'] as int?,
  );

  /// Brzycki estimate from the record set (server side, 1–10 reps only).
  final double? estimated1RmKg;

  /// Records by kind, warm-ups excluded: heaviest kg and best kg x reps set (weighted only), most reps.
  final double? heaviestKg, bestSetVolumeKg;
  final int? mostReps;
  final int exerciseId;
  final String name;
  final DateTime date;
  final double? bestWeightKg;
  final int? bestReps;
}

class ProgressSummary {
  const ProgressSummary(this.weeks, this.records);
  factory ProgressSummary.fromJson(Map<String, dynamic> json) =>
      ProgressSummary(
        [
          for (final x in json['weeks'] as List<dynamic>)
            WeekVolume.fromJson(x as Map<String, dynamic>),
        ],
        [
          for (final x in json['records'] as List<dynamic>)
            ExerciseRecord.fromJson(x as Map<String, dynamic>),
        ],
      );
  final List<WeekVolume> weeks;
  final List<ExerciseRecord> records;
}

class HistoryPoint {
  const HistoryPoint({
    required this.date,
    required this.sets,
    required this.volumeKg,
    this.bestWeightKg,
    this.bestReps,
  });
  factory HistoryPoint.fromJson(Map<String, dynamic> json) => HistoryPoint(
    date: DateTime.parse(json['date'] as String),
    sets: json['sets'] as int,
    volumeKg: (json['volumeKg'] as num).toDouble(),
    bestWeightKg: (json['bestWeightKg'] as num?)?.toDouble(),
    bestReps: json['bestReps'] as int?,
  );
  final DateTime date;
  final int sets;
  final double volumeKg;
  final double? bestWeightKg;
  final int? bestReps;
}

/// state: VuaTap (< 48 h), DangHoiPhuc (48–96 h), SanSang.
class MuscleActivity {
  const MuscleActivity(
    this.group,
    this.sets,
    this.state, {
    this.secondaryOnly = false,
  });
  factory MuscleActivity.fromJson(Map<String, dynamic> json) => MuscleActivity(
    json['group'] as String,
    json['sets'] as int,
    json['state'] as String,
    secondaryOnly: json['secondaryOnly'] as bool? ?? false,
  );
  final String group, state;
  final int sets;

  /// Worked only as a secondary muscle (per the exercise guides).
  final bool secondaryOnly;
}

class BodyMetric {
  const BodyMetric(this.date, this.heightCm, this.weightKg);
  factory BodyMetric.fromJson(Map<String, dynamic> json) => BodyMetric(
    DateTime.parse(json['date'] as String),
    (json['heightCm'] as num).toDouble(),
    (json['weightKg'] as num).toDouble(),
  );
  final DateTime date;
  final double heightCm, weightKg;
}

/// One saved AI form check, newest first from `/api/member/analyses`.
class AnalysisRecord {
  const AnalysisRecord({
    required this.id,
    required this.exerciseId,
    required this.analyzedAt,
    this.sessionDate,
    required this.exerciseName,
    required this.reps,
    required this.confidence,
    this.note,
    this.passedReps,
    this.painArea,
    this.tiredArea,
    this.ruleVersion,
  });
  factory AnalysisRecord.fromJson(Map<String, dynamic> json) => AnalysisRecord(
    id: json['id'] as int,
    exerciseId: json['exerciseId'] as int,
    // The API sends UTC without a zone mark.
    analyzedAt: DateTime.parse(
      '${(json['analyzedUtc'] as String).replaceFirst('Z', '')}Z',
    ).toLocal(),
    sessionDate: switch (json['sessionDate']) {
      final String date => DateTime.parse(date),
      _ => null,
    },
    passedReps: json['passedReps'] as int?,
    painArea: json['painArea'] as String?,
    tiredArea: json['tiredArea'] as String?,
    // "mediapipe-pose-lite + luat-1.4"
    ruleVersion: (json['modelVersion'] as String?)?.split(' + ').last,
    exerciseName: json['exerciseName'] as String,
    reps: json['reps'] as int,
    confidence: (json['confidence'] as num).toDouble(),
    note: json['note'] as String?,
  );
  final int id, exerciseId, reps;
  final DateTime analyzedAt;

  /// Null for a practice run opened from the library.
  final DateTime? sessionDate;
  final String exerciseName;
  final double confidence;
  final String? note, painArea, tiredArea;

  /// The rules the saved result was judged by.
  final String? ruleVersion;

  /// Null for checks saved before each rep was stored.
  final int? passedReps;
}
