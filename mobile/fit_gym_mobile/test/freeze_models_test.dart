import 'package:flutter_test/flutter_test.dart';
import 'package:fit_gym_mobile/features/member/freeze_models.dart';

void main() {
  test(
    'freeze history parses and request serializes the agreed API fields',
    () {
      final freeze = MemberFreeze.fromJson({
        'id': 14,
        'registrationId': 8,
        'packageName': 'Gói 3 tháng',
        'start': '2026-12-20T00:00:00',
        'days': 7,
        'reason': 'Nghỉ phục hồi',
        'status': 'ChoDuyet',
        'createdAt': '2026-12-18T08:30:00',
      });

      expect(freeze.id, 14);
      expect(freeze.registrationId, 8);
      expect(freeze.start, DateTime(2026, 12, 20));
      expect(freeze.reason, 'Nghỉ phục hồi');
      expect(freeze.status, 'ChoDuyet');

      expect(
        FreezeRequest(
          start: DateTime(2026, 12, 20),
          days: 7,
          reason: 'Nghỉ',
        ).toJson(),
        {'start': '2026-12-20', 'days': 7, 'reason': 'Nghỉ'},
      );
    },
  );
}
