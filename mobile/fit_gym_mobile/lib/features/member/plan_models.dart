class PlanExercise {
  const PlanExercise(
    this.id,
    this.name,
    this.group,
    this.weekday,
    this.order,
    this.sets,
    this.reps,
    this.restSeconds, {
    this.seconds,
  });
  factory PlanExercise.fromJson(Map<String, dynamic> json) => PlanExercise(
    json['maBaiTap'] as int,
    json['tenBaiTap'] as String,
    json['nhomCoChinh'] as String,
    json['thuTrongTuan'] as int,
    json['thuTu'] as int,
    json['soHiep'] as int,
    json['soLan'] as int,
    json['nghiGiay'] as int,
    seconds: json['thoiGianGiay'] as int?,
  );
  final int id, weekday, order, sets, reps, restSeconds;

  /// Seconds per set for timed exercises; null means reps.
  final int? seconds;
  final String name, group;
}

class MemberPlan {
  const MemberPlan(
    this.id,
    this.title,
    this.start,
    this.end,
    this.exercises, {
    this.conditions,
  });
  factory MemberPlan.fromJson(Map<String, dynamic> json) => MemberPlan(
    json['maKeHoach'] as int,
    json['tenKeHoach'] as String,
    DateTime.parse(json['ngayBatDau'] as String),
    DateTime.parse(json['ngayKetThuc'] as String),
    (json['baiTap'] as List<dynamic>)
        .map((x) => PlanExercise.fromJson(x as Map<String, dynamic>))
        .toList(),
    conditions: json['dieuKienTap'] as String?,
  );
  final int id;
  final String title;
  final String? conditions;
  final DateTime start, end;
  final List<PlanExercise> exercises;
}

class MemberSession {
  const MemberSession(
    this.id,
    this.planId,
    this.date,
    this.minutes,
    this.status,
  );
  factory MemberSession.fromJson(Map<String, dynamic> json) => MemberSession(
    json['maBuoiTap'] as int,
    json['maKeHoach'] as int,
    DateTime.parse(json['ngayTap'] as String),
    json['thoiLuongPhut'] as int,
    json['trangThai'] as String,
  );
  final int id, planId, minutes;
  final DateTime date;
  final String status;
  bool get completed => status == 'HoanThanh';
}

class MemberProgress {
  const MemberProgress(this.completed, this.target, this.weeks);
  factory MemberProgress.fromJson(Map<String, dynamic> json) => MemberProgress(
    json['completed'] as int,
    json['target'] as int,
    (json['weeks'] as List<dynamic>)
        .map((x) => ProgressWeek.fromJson(x as Map<String, dynamic>))
        .toList(),
  );
  final int completed, target;
  final List<ProgressWeek> weeks;
}

class ProgressWeek {
  const ProgressWeek(this.start, this.completed);
  factory ProgressWeek.fromJson(Map<String, dynamic> json) => ProgressWeek(
    DateTime.parse(json['weekStart'] as String),
    json['completed'] as int,
  );
  final DateTime start;
  final int completed;
}

class MemberNotice {
  const MemberNotice(this.id, this.title, this.message, this.type, this.date);
  factory MemberNotice.fromJson(Map<String, dynamic> json) => MemberNotice(
    json['id'] as String,
    json['title'] as String,
    json['message'] as String,
    json['type'] as String,
    DateTime.parse(json['date'] as String),
  );
  final String id, title, message, type;
  final DateTime date;
}
