class LoggedSet {
  const LoggedSet({
    required this.exerciseId,
    required this.setNumber,
    this.reps,
    this.seconds,
    this.weightKg,
  });

  factory LoggedSet.fromJson(Map<String, dynamic> json) => LoggedSet(
    exerciseId: json['exerciseId'] as int,
    setNumber: json['setNumber'] as int,
    reps: json['reps'] as int?,
    seconds: json['seconds'] as int?,
    weightKg: (json['weightKg'] as num?)?.toDouble(),
  );

  final int exerciseId, setNumber;
  final int? reps, seconds;
  final double? weightKg;

  Map<String, dynamic> toJson() => {
    'exerciseId': exerciseId,
    'setNumber': setNumber,
    'reps': reps,
    'seconds': seconds,
    'weightKg': weightKg,
  };
}

class ExerciseLog {
  const ExerciseLog({
    required this.exerciseId,
    required this.name,
    required this.muscleGroup,
    required this.timed,
    required this.usesWeight,
    required this.plannedSets,
    this.plannedReps,
    this.plannedSeconds,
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
      timed: json['measure'] == 'ThoiGian',
      usesWeight: json['usesWeight'] as bool? ?? true,
      plannedSets: json['plannedSets'] as int,
      plannedReps: json['plannedReps'] as int?,
      plannedSeconds: json['plannedSeconds'] as int?,
      restSeconds: json['restSeconds'] as int,
      sets: sets('sets'),
      previous: sets('previous'),
      supportsAi: json['supportsAi'] as bool? ?? false,
    );
  }

  final int exerciseId;
  final String name, muscleGroup;
  final bool timed, usesWeight, supportsAi;
  final int plannedSets, restSeconds;
  final int? plannedReps, plannedSeconds;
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
    this.seconds = 0,
  });
  factory WeekVolume.fromJson(Map<String, dynamic> json) => WeekVolume(
    DateTime.parse(json['weekStart'] as String),
    json['sessions'] as int,
    (json['volumeKg'] as num).toDouble(),
    reps: json['reps'] as int? ?? 0,
    seconds: json['seconds'] as int? ?? 0,
  );
  final DateTime weekStart;
  final int sessions;
  final double volumeKg;

  /// Reps of sets without weight and seconds of timed sets, which volumeKg leaves out.
  final int reps, seconds;
}

class ExerciseRecord {
  const ExerciseRecord({
    required this.exerciseId,
    required this.name,
    required this.date,
    this.bestWeightKg,
    this.bestReps,
    this.bestSeconds,
    this.estimated1RmKg,
  });
  factory ExerciseRecord.fromJson(Map<String, dynamic> json) => ExerciseRecord(
    exerciseId: json['exerciseId'] as int,
    name: json['name'] as String,
    date: DateTime.parse(json['date'] as String),
    bestWeightKg: (json['bestWeightKg'] as num?)?.toDouble(),
    bestReps: json['bestReps'] as int?,
    bestSeconds: json['bestSeconds'] as int?,
    estimated1RmKg: (json['estimated1RmKg'] as num?)?.toDouble(),
  );

  /// Epley estimate from the record set (server side, 1–10 reps only).
  final double? estimated1RmKg;
  final int exerciseId;
  final String name;
  final DateTime date;
  final double? bestWeightKg;
  final int? bestReps, bestSeconds;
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
    this.bestSeconds,
  });
  factory HistoryPoint.fromJson(Map<String, dynamic> json) => HistoryPoint(
    date: DateTime.parse(json['date'] as String),
    sets: json['sets'] as int,
    volumeKg: (json['volumeKg'] as num).toDouble(),
    bestWeightKg: (json['bestWeightKg'] as num?)?.toDouble(),
    bestReps: json['bestReps'] as int?,
    bestSeconds: json['bestSeconds'] as int?,
  );
  final DateTime date;
  final int sets;
  final double volumeKg;
  final double? bestWeightKg;
  final int? bestReps, bestSeconds;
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
    required this.sessionDate,
    required this.exerciseName,
    required this.reps,
    required this.confidence,
    this.note,
  });
  factory AnalysisRecord.fromJson(Map<String, dynamic> json) => AnalysisRecord(
    id: json['id'] as int,
    sessionDate: DateTime.parse(json['sessionDate'] as String),
    exerciseName: json['exerciseName'] as String,
    reps: json['reps'] as int,
    confidence: (json['confidence'] as num).toDouble(),
    note: json['note'] as String?,
  );
  final int id, reps;
  final DateTime sessionDate;
  final String exerciseName;
  final double confidence;
  final String? note;
}
