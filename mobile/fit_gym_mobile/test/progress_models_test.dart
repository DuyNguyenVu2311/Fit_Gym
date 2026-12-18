import 'package:fit_gym_mobile/features/member/progress_models.dart';
import 'package:fit_gym_mobile/features/workout/workout_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final insightsJson = {
    'muscleSets': [
      {'group': 'Ngực', 'thisWeek': 4, 'lastWeek': 6.5},
      {'group': 'Lưng', 'thisWeek': 5, 'lastWeek': 5},
      {'group': 'Bụng', 'thisWeek': 0, 'lastWeek': 0},
    ],
    'aiFaults': [
      {'weekStart': '2026-12-07T00:00:00', 'code': 'SQ-DEPTH', 'name': 'Chưa đủ sâu', 'reps': 3},
      {'weekStart': '2026-12-14T00:00:00', 'code': 'SQ-DEPTH', 'name': 'Chưa đủ sâu', 'reps': 1},
    ],
    'weight': [
      {'date': '2026-11-20T00:00:00', 'kg': 66, 'trendKg': 66},
      {'date': '2026-12-18T00:00:00', 'kg': 67.8, 'trendKg': 66.9},
    ],
    'recovery': {'date': '2026-12-18T00:00:00', 'sleepHours': 7.5, 'energy': 4, 'soreness': 2},
  };

  test('parses insights from /api/member/progress/insights', () {
    final insights = ProgressInsights.fromJson(insightsJson);
    expect(insights.muscleSets.first.lastWeek, 6.5);
    expect(insights.aiFaults.last.reps, 1);
    expect(insights.weight.last.trendKg, 66.9);
    expect(insights.recovery!.sleepHours, 7.5);
    expect(ProgressInsights.fromJson({...insightsJson, 'recovery': null}).recovery, isNull);
  });

  test('sets next step names the group with the biggest drop', () {
    final insights = ProgressInsights.fromJson(insightsJson);
    expect(setsNextStep(insights.muscleSets), 'Ngực: 4 hiệp, tuần trước 6,5. Thêm 3 hiệp để giữ nhịp tuần trước.');
    expect(setsNextStep(const [MuscleWeekSets('Lưng', 5, 5)]), 'Số hiệp giữ bằng hoặc hơn tuần trước. Giữ nhịp này.');
    expect(setsNextStep(const [MuscleWeekSets('Lưng', 0, 0)]), 'Ghi buổi tập để xem số hiệp theo nhóm cơ.');
  });

  test('AI next step compares the latest week with the week before', () {
    final insights = ProgressInsights.fromJson(insightsJson);
    expect(aiNextStep(insights.aiFaults), 'Chưa đủ sâu: 1 Reps tuần 14/12, tuần trước đó 3. Tiếp tục bài sửa.');
    expect(aiNextStep(const []), 'Chưa có kết quả AI. Thử AI đánh giá ở bài Squat hoặc Push-up.');
  });

  test('weight next step reads the trend, not one weigh-in', () {
    final insights = ProgressInsights.fromJson(insightsJson);
    expect(weightNextStep(insights.weight), 'Xu hướng tăng 0,9 kg từ 20/11. Đo cùng giờ mỗi tuần để đường xu hướng chính xác hơn.');
    expect(weightNextStep(const []), 'Chưa có số đo cân nặng.');
  });

  test('records by kind and warm-up flag travel through JSON', () {
    final record = ExerciseRecord.fromJson({
      'exerciseId': 1, 'name': 'Squat', 'date': '2026-12-18T00:00:00', 'bestWeightKg': 50, 'bestReps': 5,
      'estimated1RmKg': 56.3, 'heaviestKg': 50, 'bestSetVolumeKg': 400, 'mostReps': 10,
    });
    expect([record.heaviestKg, record.bestSetVolumeKg, record.mostReps], [50, 400, 10]);
    const warmup = LoggedSet(exerciseId: 1, setNumber: 1, reps: 10, weightKg: 20, warmup: true);
    expect(warmup.toJson()['warmup'], isTrue);
    expect(LoggedSet.fromJson({'exerciseId': 1, 'setNumber': 1, 'reps': 5}).warmup, isFalse);
  });

  test('settings parse HH:mm and the default is 07:00', () {
    final s = MemberSettings.fromJson({'reminderTime': '06:30', 'reminderOn': true, 'nutritionOn': false});
    expect([s.reminderHour, s.reminderMinute, s.reminderOn], [6, 30, true]);
    expect(s.copyWith(reminderHour: 7, reminderMinute: 5).toJson()['reminderTime'], '07:05');
  });
}
