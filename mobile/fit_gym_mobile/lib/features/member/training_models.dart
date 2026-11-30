class TrainingProfileInput {
  const TrainingProfileInput({
    required this.goal,
    required this.level,
    required this.daysPerWeek,
    required this.minutesPerSession,
    this.conditions,
  });

  final String goal;
  final String level;
  final int daysPerWeek;
  final int minutesPerSession;
  final String? conditions;

  Map<String, dynamic> toJson() => {
    'mucTieu': goal,
    'trinhDo': level,
    'soNgayTuan': daysPerWeek,
    'soPhutBuoi': minutesPerSession,
    'dieuKienTap': conditions,
  };
}

class TrainingProfile {
  const TrainingProfile({
    required this.id,
    required this.goal,
    required this.level,
    required this.daysPerWeek,
    required this.minutesPerSession,
    this.conditions,
  });

  factory TrainingProfile.fromJson(Map<String, dynamic> json) =>
      TrainingProfile(
        id: json['maHoSo'] as int,
        goal: json['mucTieu'] as String,
        level: json['trinhDo'] as String,
        daysPerWeek: json['soNgayTuan'] as int,
        minutesPerSession: json['soPhutBuoi'] as int,
        conditions: json['dieuKienTap'] as String?,
      );

  final int id;
  final String goal;
  final String level;
  final int daysPerWeek;
  final int minutesPerSession;
  final String? conditions;
}

class ExerciseSummary {
  const ExerciseSummary({
    required this.id,
    required this.name,
    required this.muscleGroup,
    required this.supportsAi,
    this.timed = false,
    this.usesWeight = true,
    this.equipment,
  });

  factory ExerciseSummary.fromJson(Map<String, dynamic> json) =>
      ExerciseSummary(
        id: json['maBaiTap'] as int,
        name: json['tenBaiTap'] as String,
        muscleGroup: json['nhomCoChinh'] as String,
        supportsAi: json['hoTroAI'] as bool,
        timed: json['loaiDoLuong'] == 'ThoiGian',
        usesWeight: json['coTa'] as bool? ?? true,
        equipment: json['dungCu'] as String?,
      );

  /// Equipment code (Dumbbell, Barbell, ...), null for bodyweight.
  final String? equipment;
  final int id;
  final String name;
  final String muscleGroup;
  final bool supportsAi;

  /// Measured in seconds held (e.g. Plank) instead of reps.
  final bool timed;
  final bool usesWeight;
}

class ExerciseDetail extends ExerciseSummary {
  const ExerciseDetail({
    required super.id,
    required super.name,
    required super.muscleGroup,
    required super.supportsAi,
    super.timed,
    super.usesWeight,
    this.description,
    this.videoUrl,
  });

  factory ExerciseDetail.fromJson(Map<String, dynamic> json) => ExerciseDetail(
    id: json['maBaiTap'] as int,
    name: json['tenBaiTap'] as String,
    muscleGroup: json['nhomCoChinh'] as String,
    supportsAi: json['hoTroAI'] as bool,
    timed: json['loaiDoLuong'] == 'ThoiGian',
    usesWeight: json['coTa'] as bool? ?? true,
    description: json['moTa'] as String?,
    videoUrl: json['linkVideo'] as String?,
  );

  final String? description;
  final String? videoUrl;
}
