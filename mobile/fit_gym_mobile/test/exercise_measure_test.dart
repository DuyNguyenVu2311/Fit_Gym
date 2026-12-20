import 'package:fit_gym_mobile/features/member/plan_models.dart';
import 'package:fit_gym_mobile/features/member/training_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('exercise summary reads the weight flag', () {
    final pushUp = ExerciseSummary.fromJson({
      'maBaiTap': 152,
      'tenBaiTap': 'Push-up',
      'nhomCoChinh': 'Ngực',
      'hoTroAI': false,
      'coTa': false,
    });
    expect(pushUp.usesWeight, isFalse);
  });

  test('older payloads default to weighted', () {
    final squat = ExerciseSummary.fromJson({
      'maBaiTap': 144,
      'tenBaiTap': 'Squat',
      'nhomCoChinh': 'Đùi trước',
      'hoTroAI': true,
    });
    expect(squat.usesWeight, isTrue);
  });

  test('plan exercise shows its target as reps', () {
    final crunch = PlanExercise.fromJson({
      'maBaiTap': 152,
      'tenBaiTap': 'Cable Crunch',
      'nhomCoChinh': 'Bụng',
      'thuTrongTuan': 1,
      'thuTu': 5,
      'soHiep': 3,
      'soLan': 15,
      'nghiGiay': 60,
    });
    expect(crunch.perSet, '15 lần');
    final squat = PlanExercise.fromJson({
      'maBaiTap': 144,
      'tenBaiTap': 'Squat',
      'nhomCoChinh': 'Đùi trước',
      'thuTrongTuan': 1,
      'thuTu': 1,
      'soHiep': 2,
      'soLan': 6,
      'soLanToiDa': 8,
      'nghiGiay': 120,
    });
    expect(squat.perSet, '6–8 lần');
  });
}
