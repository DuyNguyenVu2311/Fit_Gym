import 'package:fit_gym_mobile/core/notifications/rest_reminder.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('next reminder is today when the time is still ahead, else tomorrow', () {
    expect(nextReminderTimes(DateTime(2026, 12, 18, 6, 0), 7, 0, 1), [DateTime(2026, 12, 18, 7, 0)]);
    expect(nextReminderTimes(DateTime(2026, 12, 18, 7, 0), 7, 0, 1), [DateTime(2026, 12, 19, 7, 0)]);
    expect(nextReminderTimes(DateTime(2026, 12, 31, 22, 0), 6, 30, 2),
        [DateTime(2027, 1, 1, 6, 30), DateTime(2027, 1, 2, 6, 30)]);
  });
}
