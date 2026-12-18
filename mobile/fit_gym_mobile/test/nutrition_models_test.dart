import 'package:flutter_test/flutter_test.dart';
import 'package:fit_gym_mobile/features/nutrition/nutrition_models.dart';

void main() {
  test(
    'nutrition profile parses targets and returns the API request shape',
    () {
      final profile = NutritionProfileModel.fromJson({
        'enabled': true,
        'goal': 'Duy trì',
        'activityFactor': 1.55,
        'dailyBudgetVnd': 80000,
        'kidneyDisease': false,
        'pregnant': false,
        'breastfeeding': false,
        'otherCondition': false,
        'targets': {
          'kcal': 1980,
          'proteinG': 120,
          'fatG': 55,
          'carbG': 250,
          'status': 'BinhThuong',
          'notes': <String>[],
        },
        'recommendation': null,
        'budgetTiers': <Object>[],
      });

      expect(profile.targets?.kcal, 1980);
      expect(profile.enabled, isTrue);
      expect(
        NutritionProfileUpdateModel(
          goal: 'Duy trì',
          activityFactor: 1.55,
          dailyBudgetVnd: 80000,
          kidneyDisease: true,
        ).toJson(),
        {
          'goal': 'Duy trì',
          'activityFactor': 1.55,
          'dailyBudgetVnd': 80000,
          'kidneyDisease': true,
          'pregnant': false,
          'breastfeeding': false,
          'otherCondition': false,
        },
      );
    },
  );

  test('nutrition week parses meal dates and status updates serialize', () {
    final week = NutritionWeekModel.fromJson({
      'start': '2026-12-21T00:00:00',
      'meals': [
        {
          'id': 12,
          'date': '2026-12-21T00:00:00',
          'meal': 'Sang',
          'dish': 'Cháo gà',
          'kcal': 400,
          'proteinG': 25,
          'costVnd': 12000,
          'status': 'GoiY',
        },
      ],
      'minBudgetPerDayVnd': 50000,
      'notes': <String>[],
    });

    expect(week.meals.single.date, DateTime(2026, 12, 21));
    expect(week.meals.single.status, 'GoiY');
    expect(NutritionMealStatusUpdateModel('AnKhac').toJson(), {
      'status': 'AnKhac',
    });
  });
}
