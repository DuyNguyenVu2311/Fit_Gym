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
