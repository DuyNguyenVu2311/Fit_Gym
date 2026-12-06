import 'package:flutter/material.dart';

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

  /// One set's target: "30 giây" for timed exercises, "12 lần" otherwise.
  String get perSet => seconds != null ? '$seconds giây' : '$reps lần';
}

/// Mirrors the server rule: a session is logged on its day or up to 6 days later, never ahead.
const sessionWindowDays = 7;

/// Today at the gym (UTC+7), the day the server checks against, whatever the phone's time zone.
DateTime gymToday() =>
    DateUtils.dateOnly(DateTime.now().toUtc().add(const Duration(hours: 7)));
bool sessionOpen(DateTime date, DateTime today) {
  final d = DateUtils.dateOnly(date), t = DateUtils.dateOnly(today);
  return !d.isAfter(t) &&
      d.isAfter(t.subtract(const Duration(days: sessionWindowDays)));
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
    this.status, {
    this.loggedSets = 0,
  });
  factory MemberSession.fromJson(Map<String, dynamic> json) => MemberSession(
    json['maBuoiTap'] as int,
    json['maKeHoach'] as int,
    DateTime.parse(json['ngayTap'] as String),
    json['thoiLuongPhut'] as int,
    json['trangThai'] as String,
    loggedSets: json['loggedSets'] as int? ?? 0,
  );
  final int id, planId, minutes, loggedSets;
  final DateTime date;
  final String status;
  bool get completed => status == 'HoanThanh';

  /// Sets saved but the session not finished yet.
  bool get inProgress => !completed && loggedSets > 0;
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
