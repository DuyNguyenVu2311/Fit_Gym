import 'package:flutter/foundation.dart';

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
    this.usesWeight = true,
    this.equipment,
  });

  factory ExerciseSummary.fromJson(Map<String, dynamic> json) =>
      ExerciseSummary(
        id: json['maBaiTap'] as int,
        name: json['tenBaiTap'] as String,
        muscleGroup: json['nhomCoChinh'] as String,
        supportsAi: json['hoTroAI'] as bool,
        usesWeight: json['coTa'] as bool? ?? true,
        equipment: json['dungCu'] as String?,
      );

  /// Equipment code (Dumbbell, Barbell, ...), null for bodyweight.
  final String? equipment;
  final int id;
  final String name;
  final String muscleGroup;
  final bool supportsAi;

  final bool usesWeight;
}

class ExerciseDetail extends ExerciseSummary {
  const ExerciseDetail({
    required super.id,
    required super.name,
    required super.muscleGroup,
    required super.supportsAi,
    super.usesWeight,
    super.equipment,
    this.description,
    this.videoUrl,
    this.guide,
    this.goalRules = const [],
  });

  factory ExerciseDetail.fromJson(Map<String, dynamic> json) => ExerciseDetail(
    id: json['maBaiTap'] as int,
    name: json['tenBaiTap'] as String,
    muscleGroup: json['nhomCoChinh'] as String,
    supportsAi: json['hoTroAI'] as bool,
    usesWeight: json['coTa'] as bool? ?? true,
    equipment: json['dungCu'] as String?,
    description: json['moTa'] as String?,
    videoUrl: json['linkVideo'] as String?,
    guide: json['guide'] is Map<String, dynamic>
        ? ExerciseGuide.fromJson(json['guide'] as Map<String, dynamic>)
        : null,
    goalRules: [
      for (final x in json['goiYMucTieu'] as List? ?? const [])
        GoalRule.fromJson(x as Map<String, dynamic>),
    ],
  );

  final String? description;
  final String? videoUrl;

  /// Step-by-step guide with sources (BAI_TAP.HuongDan); null when the exercise has only a description.
  final ExerciseGuide? guide;

  /// Sets, reps and rest per goal for this exercise (MUC_TIEU_TAP), as plan suggestion uses them.
  final List<GoalRule> goalRules;
}

class GoalRule {
  const GoalRule(this.goal, this.sets, this.repsMin, this.repsMax, this.restSeconds);
  factory GoalRule.fromJson(Map<String, dynamic> json) => GoalRule(
    json['tenMucTieu'] as String,
    json['soHiep'] as int,
    json['soLanToiThieu'] as int,
    json['soLanToiDa'] as int,
    json['nghiGiay'] as int,
  );
  final String goal;
  final int sets, repsMin, repsMax, restSeconds;
}

List<int> _src(Object? v) => [
  for (final n in v as List? ?? const []) (n as num).toInt(),
];

/// A sentence of the guide and the sources it comes from; [at] places posture cues on the figure.
class GuideItem {
  const GuideItem(this.text, {this.src = const [], this.at});

  factory GuideItem.fromJson(Map<String, dynamic> j) => GuideItem(
    j['text'] as String,
    src: _src(j['src']),
    at: j['at'] as String?,
  );

  final String text;
  final List<int> src;
  final String? at;
}

class GuideMuscle {
  const GuideMuscle({
    required this.key,
    required this.name,
    required this.latin,
    required this.origin,
    required this.insertion,
    required this.action,
    this.src = const [],
  });

  factory GuideMuscle.fromJson(Map<String, dynamic> j) => GuideMuscle(
    key: j['key'] as String,
    name: j['name'] as String,
    latin: j['latin'] as String? ?? '',
    origin: j['origin'] as String,
    insertion: j['insertion'] as String,
    action: j['action'] as String,
    src: _src(j['src']),
  );

  final String key, name, latin, origin, insertion, action;
  final List<int> src;
}

class GuideMistake {
  const GuideMistake(this.error, this.fix, {this.src = const []});

  factory GuideMistake.fromJson(Map<String, dynamic> j) => GuideMistake(
    j['error'] as String,
    j['fix'] as String,
    src: _src(j['src']),
  );

  final String error, fix;
  final List<int> src;
}

class ExerciseGuide {
  const ExerciseGuide({
    required this.motion,
    required this.equipment,
    required this.primary,
    required this.secondary,
    required this.setup,
    required this.steps,
    required this.posture,
    required this.force,
    required this.breathing,
    required this.generalBreathing,
    required this.phases,
    required this.mistakes,
    required this.notes,
    required this.muscles,
    required this.safety,
    required this.refs,
  });

  factory ExerciseGuide.fromJson(Map<String, dynamic> j) {
    List<T> list<T>(String k, T Function(Map<String, dynamic>) f) => [
      for (final x in j[k] as List? ?? const []) f(x as Map<String, dynamic>),
    ];
    List<String> keys(String k) => [
      for (final x in j[k] as List? ?? const []) x as String,
    ];
    final breathing = j['breathing'] as Map<String, dynamic>?;
    return ExerciseGuide(
      motion: j['motion'] as String? ?? '',
      equipment: j['equipment'] as String? ?? '',
      primary: keys('primary'),
      secondary: keys('secondary'),
      setup: list('setup', GuideItem.fromJson),
      steps: list('steps', GuideItem.fromJson),
      posture: list('posture', GuideItem.fromJson),
      force: j['force'] == null
          ? null
          : GuideItem.fromJson(j['force'] as Map<String, dynamic>),
      breathing: breathing == null ? null : GuideItem.fromJson(breathing),
      generalBreathing: breathing?['general'] == true,
      phases: list('phases', MotionPhase.fromJson),
      mistakes: list('mistakes', GuideMistake.fromJson),
      notes: list('notes', GuideItem.fromJson),
      muscles: list('muscles', GuideMuscle.fromJson),
      safety: list('safety', GuideItem.fromJson),
      refs: {
        for (final x in j['refs'] as List? ?? const [])
          ((x as Map<String, dynamic>)['n'] as num).toInt():
              x['text'] as String,
      },
    );
  }

  final String motion, equipment;
  final List<String> primary, secondary;
  final List<GuideItem> setup, steps, posture, notes, safety;
  final GuideItem? force, breathing;
  final bool generalBreathing;
  final List<MotionPhase> phases;
  final List<GuideMistake> mistakes;
  final List<GuideMuscle> muscles;
  final Map<int, String> refs;
}

/// One phase of the guide: muscles that shorten (co) or lengthen (giãn) during it.
@immutable
class MotionPhase {
  const MotionPhase(
    this.name, {
    this.contract = const [],
    this.lengthen = const [],
    this.isometric = false,
  });

  factory MotionPhase.fromJson(Map<String, dynamic> j) => MotionPhase(
    j['name'] as String,
    contract: [for (final k in j['contract'] as List? ?? const []) k as String],
    lengthen: [for (final k in j['lengthen'] as List? ?? const []) k as String],
    isometric: j['isometric'] == true,
  );

  final String name;
  final List<String> contract, lengthen;
  final bool isometric;
}
