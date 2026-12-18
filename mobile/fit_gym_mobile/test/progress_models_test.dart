import 'package:flutter_test/flutter_test.dart';
import 'package:fit_gym_mobile/features/member/member_models.dart';
import 'package:fit_gym_mobile/features/member/progress_models.dart';

void main() {
  test(
    'plan progress parses the nested schedule and recent activity contract',
    () {
      final progress = PlanProgress.fromJson({
        'planName': 'Upper / Lower',
        'weekIndex': 3,
        'totalWeeks': 8,
        'endDate': '2027-01-22T00:00:00',
        'thisWeek': {'planned': 4, 'completed': 2, 'missed': 1},
        'sessionsLeft': 9,
        'last4Weeks': {
          'checkInDays': 8,
          'trainedDays': 6,
          'checkInWithoutTraining': 3,
        },
      });

      expect(progress.weekIndex, 3);
      expect(progress.thisWeek.completed, 2);
      expect(progress.last4Weeks.checkInWithoutTraining, 3);
      expect(progress.sessionsLeft, 9);
    },
  );

  test('current subscription parses freeze fields while retaining the package end date', () {
    final subscription = CurrentSubscription.fromJson({
      'registrationId': 8,
      'packageName': 'Gói 3 tháng',
      'startDate': '2026-10-01T00:00:00',
      'endDate': '2027-01-01T00:00:00',
      'effectiveEndDate': '2027-01-08T00:00:00',
      'frozenUntil': '2026-12-25T00:00:00',
      'maxFreezeDays': 7,
      'pendingFreeze': true,
      'totalAmount': 900000,
      'registrationStatus': 'HieuLuc',
      'paymentMethod': 'TienMat',
      'paymentStatus': 'ThanhCong',
      'paymentRequestCode': 'PAY-8',
    });

    expect(subscription.endDate, DateTime(2027, 1, 1));
    expect(subscription.effectiveEndDate, DateTime(2027, 1, 8));
    expect(subscription.frozenUntil, DateTime(2026, 12, 25));
    expect(subscription.maxFreezeDays, 7);
    expect(subscription.pendingFreeze, isTrue);
  });
}
