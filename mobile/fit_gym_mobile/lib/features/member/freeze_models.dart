class MemberFreeze {
  const MemberFreeze({
    required this.id,
    required this.registrationId,
    required this.packageName,
    required this.start,
    required this.days,
    required this.status,
    required this.createdAt,
    this.reason,
  });

  factory MemberFreeze.fromJson(Map<String, dynamic> json) => MemberFreeze(
    id: json['id'] as int,
    registrationId: json['registrationId'] as int,
    packageName: json['packageName'] as String,
    start: DateTime.parse(json['start'] as String),
    days: json['days'] as int,
    reason: json['reason'] as String?,
    status: json['status'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
  );

  final int id;
  final int registrationId;
  final String packageName;
  final DateTime start;
  final int days;
  final String? reason;
  final String status;
  final DateTime createdAt;
}

class FreezeRequest {
  const FreezeRequest({required this.start, required this.days, this.reason});

  final DateTime start;
  final int days;
  final String? reason;

  Map<String, dynamic> toJson() => {
    'start':
        '${start.year.toString().padLeft(4, '0')}-${start.month.toString().padLeft(2, '0')}-${start.day.toString().padLeft(2, '0')}',
    'days': days,
    'reason': reason,
  };
}
