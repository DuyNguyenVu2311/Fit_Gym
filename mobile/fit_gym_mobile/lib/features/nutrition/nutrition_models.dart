double _number(Object? value) => (value as num).toDouble();
DateTime _dateOnly(String value) => DateTime.parse(value.split('T').first);
String _day(DateTime value) => value.toIso8601String().substring(0, 10);

class NutritionTargetModel {
  const NutritionTargetModel({
    required this.kcal,
    required this.proteinG,
    required this.fatG,
    required this.carbG,
    required this.status,
    required this.notes,
  });

  factory NutritionTargetModel.fromJson(Map<String, dynamic> json) =>
      NutritionTargetModel(
        kcal: json['kcal'] as int,
        proteinG: _number(json['proteinG']),
        fatG: _number(json['fatG']),
        carbG: _number(json['carbG']),
        status: json['status'] as String,
        notes: (json['notes'] as List).cast<String>(),
      );

  final int kcal;
  final double proteinG;
  final double fatG;
  final double carbG;
  final String status;
  final List<String> notes;
}

class NutritionBudgetTierModel {
  const NutritionBudgetTierModel({
    required this.name,
    required this.dailyMinVnd,
    required this.dailyMaxVnd,
    required this.weeklyMinVnd,
    required this.weeklyMaxVnd,
  });

  factory NutritionBudgetTierModel.fromJson(Map<String, dynamic> json) =>
      NutritionBudgetTierModel(
        name: json['name'] as String,
        dailyMinVnd: _number(json['dailyMinVnd']),
        dailyMaxVnd: _number(json['dailyMaxVnd']),
        weeklyMinVnd: _number(json['weeklyMinVnd']),
        weeklyMaxVnd: _number(json['weeklyMaxVnd']),
      );

  final String name;
  final double dailyMinVnd;
  final double dailyMaxVnd;
  final double weeklyMinVnd;
  final double weeklyMaxVnd;
}

class NutritionProfileModel {
  const NutritionProfileModel({
    required this.enabled,
    required this.goal,
    required this.activityFactor,
    required this.dailyBudgetVnd,
    required this.kidneyDisease,
    required this.pregnant,
    required this.breastfeeding,
    required this.otherCondition,
    required this.targets,
    required this.recommendation,
    required this.budgetTiers,
  });

  factory NutritionProfileModel.fromJson(Map<String, dynamic> json) =>
      NutritionProfileModel(
        enabled: json['enabled'] as bool,
        goal: json['goal'] as String?,
        activityFactor: json['activityFactor'] == null
            ? null
            : _number(json['activityFactor']),
        dailyBudgetVnd: json['dailyBudgetVnd'] == null
            ? null
            : _number(json['dailyBudgetVnd']),
        kidneyDisease: json['kidneyDisease'] as bool,
        pregnant: json['pregnant'] as bool,
        breastfeeding: json['breastfeeding'] as bool,
        otherCondition: json['otherCondition'] as bool,
        targets: json['targets'] == null
            ? null
            : NutritionTargetModel.fromJson(
                json['targets'] as Map<String, dynamic>,
              ),
        recommendation: json['recommendation'] as String?,
        budgetTiers: [
          for (final tier in json['budgetTiers'] as List)
            NutritionBudgetTierModel.fromJson(tier as Map<String, dynamic>),
        ],
      );

  final bool enabled;
  final String? goal;
  final double? activityFactor;
  final double? dailyBudgetVnd;
  final bool kidneyDisease;
  final bool pregnant;
  final bool breastfeeding;
  final bool otherCondition;
  final NutritionTargetModel? targets;
  final String? recommendation;
  final List<NutritionBudgetTierModel> budgetTiers;
}

class NutritionProfileUpdateModel {
  const NutritionProfileUpdateModel({
    required this.goal,
    required this.activityFactor,
    required this.dailyBudgetVnd,
    this.kidneyDisease = false,
    this.pregnant = false,
    this.breastfeeding = false,
    this.otherCondition = false,
  });

  final String goal;
  final double activityFactor;
  final double dailyBudgetVnd;
  final bool kidneyDisease;
  final bool pregnant;
  final bool breastfeeding;
  final bool otherCondition;

  Map<String, dynamic> toJson() => {
    'goal': goal,
    'activityFactor': activityFactor,
    'dailyBudgetVnd': dailyBudgetVnd,
    'kidneyDisease': kidneyDisease,
    'pregnant': pregnant,
    'breastfeeding': breastfeeding,
    'otherCondition': otherCondition,
  };
}

class NutritionMealModel {
  const NutritionMealModel({
    required this.id,
    required this.date,
    required this.meal,
    required this.dish,
    required this.kcal,
    required this.proteinG,
    required this.costVnd,
    required this.portion,
    required this.status,
  });

  factory NutritionMealModel.fromJson(Map<String, dynamic> json) =>
      NutritionMealModel(
        id: json['id'] as int,
        date: _dateOnly(json['date'] as String),
        meal: json['meal'] as String,
        dish: json['dish'] as String,
        kcal: _number(json['kcal']),
        proteinG: _number(json['proteinG']),
        costVnd: _number(json['costVnd']),
        portion: json['portion'] == null ? 1 : _number(json['portion']),
        status: json['status'] as String,
      );

  final int id;
  final DateTime date;
  final String meal;
  final String dish;
  final double kcal;
  final double proteinG;
  final double costVnd;
  final double portion;
  final String status;
}

class NutritionWeekModel {
  const NutritionWeekModel({
    required this.start,
    required this.meals,
    required this.minBudgetPerDayVnd,
    required this.notes,
  });

  factory NutritionWeekModel.fromJson(Map<String, dynamic> json) =>
      NutritionWeekModel(
        start: _dateOnly(json['start'] as String),
        meals: [
          for (final meal in json['meals'] as List)
            NutritionMealModel.fromJson(meal as Map<String, dynamic>),
        ],
        minBudgetPerDayVnd: _number(json['minBudgetPerDayVnd']),
        notes: (json['notes'] as List).cast<String>(),
      );

  final DateTime start;
  final List<NutritionMealModel> meals;
  final double minBudgetPerDayVnd;
  final List<String> notes;
}

class NutritionMealStatusUpdateModel {
  const NutritionMealStatusUpdateModel(this.status);

  final String status;

  Map<String, dynamic> toJson() => {'status': status};
}

class NutritionPriceModel {
  const NutritionPriceModel({
    required this.foodId,
    required this.foodName,
    required this.priceVnd,
    required this.packageWeightGram,
    required this.recordedAt,
    required this.seller,
    required this.memberOverride,
    required this.sampleData,
    required this.sourceUrl,
  });

  factory NutritionPriceModel.fromJson(Map<String, dynamic> json) =>
      NutritionPriceModel(
        foodId: json['foodId'] as int,
        foodName: json['foodName'] as String,
        priceVnd: json['priceVnd'] == null ? null : _number(json['priceVnd']),
        packageWeightGram: json['packageWeightGram'] == null
            ? null
            : _number(json['packageWeightGram']),
        recordedAt: json['recordedAt'] == null
            ? null
            : _dateOnly(json['recordedAt'] as String),
        seller: json['seller'] as String?,
        memberOverride: json['memberOverride'] as bool,
        sampleData: json['sampleData'] as bool,
        sourceUrl: json['sourceUrl'] as String?,
      );

  final int foodId;
  final String foodName;
  final double? priceVnd;
  final double? packageWeightGram;
  final DateTime? recordedAt;
  final String? seller;
  final bool memberOverride;
  final bool sampleData;
  final String? sourceUrl;
}

class NutritionPriceUpdateModel {
  const NutritionPriceUpdateModel({
    required this.foodId,
    required this.priceVnd,
    required this.packageWeightGram,
  });

  final int foodId;
  final double priceVnd;
  final double packageWeightGram;

  Map<String, dynamic> toJson() => {
    'foodId': foodId,
    'priceVnd': priceVnd,
    'packageWeightGram': packageWeightGram,
  };
}

class NutritionSafetyAlertModel {
  const NutritionSafetyAlertModel({
    required this.date,
    required this.code,
    required this.level,
    required this.message,
    required this.source,
  });

  factory NutritionSafetyAlertModel.fromJson(Map<String, dynamic> json) {
    final alert = json['alert'] as Map<String, dynamic>;
    return NutritionSafetyAlertModel(
      date: json['date'] == null ? null : _dateOnly(json['date'] as String),
      code: alert['code'] as String,
      level: alert['level'] as String,
      message: alert['message'] as String,
      source: alert['source'] as String,
    );
  }

  final DateTime? date;
  final String code;
  final String level;
  final String message;
  final String source;
}

String nutritionDayQuery(DateTime? value) =>
    value == null ? '' : '?start=${_day(value)}';
