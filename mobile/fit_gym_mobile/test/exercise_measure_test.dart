import 'package:fit_gym_mobile/features/member/plan_models.dart';
import 'package:fit_gym_mobile/features/member/training_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('exercise summary reads measure type and weight flag', () {
    final plank = ExerciseSummary.fromJson({
      'maBaiTap': 152,
      'tenBaiTap': 'Plank',
      'nhomCoChinh': 'Bụng',
      'hoTroAI': false,
      'loaiDoLuong': 'ThoiGian',
      'coTa': false,
    });
    expect(plank.timed, isTrue);
    expect(plank.usesWeight, isFalse);
  });

  test('older payloads default to reps with weight', () {
    final squat = ExerciseSummary.fromJson({
      'maBaiTap': 144,
      'tenBaiTap': 'Squat',
      'nhomCoChinh': 'Đùi trước',
      'hoTroAI': true,
    });
    expect(squat.timed, isFalse);
    expect(squat.usesWeight, isTrue);
  });

  test('plan exercise reads timed seconds', () {
    final plank = PlanExercise.fromJson({
      'maBaiTap': 152,
      'tenBaiTap': 'Plank',
      'nhomCoChinh': 'Bụng',
      'thuTrongTuan': 1,
      'thuTu': 5,
      'soHiep': 2,
      'soLan': 1,
      'nghiGiay': 30,
      'thoiGianGiay': 30,
    });
    expect(plank.seconds, 30);
  });
}
