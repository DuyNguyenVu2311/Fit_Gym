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

class NutritionIngredientModel {
  const NutritionIngredientModel({
    required this.foodId,
    required this.foodName,
    required this.grams,
    required this.kcal,
    required this.proteinG,
    required this.carbG,
    required this.fatG,
    required this.fiberG,
    required this.potassiumMg,
    required this.costVnd,
  });

  factory NutritionIngredientModel.fromJson(Map<String, dynamic> json) =>
      NutritionIngredientModel(
        foodId: json['foodId'] as int,
        foodName: json['foodName'] as String,
        grams: _number(json['grams']),
        kcal: _number(json['kcal']),
        proteinG: _number(json['proteinG']),
        carbG: _number(json['carbG']),
        fatG: _number(json['fatG']),
        fiberG: _number(json['fiberG']),
        potassiumMg: _number(json['potassiumMg']),
        costVnd: _number(json['costVnd']),
      );

  final int foodId;
  final String foodName;
  final double grams;
  final double kcal;
  final double proteinG;
  final double carbG;
  final double fatG;
  final double fiberG;
  final double potassiumMg;
  final double costVnd;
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
    this.carbG = 0,
    this.fatG = 0,
    this.fiberG = 0,
    this.potassiumMg = 0,
    this.ingredients = const [],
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
        carbG: json['carbG'] == null ? 0 : _number(json['carbG']),
        fatG: json['fatG'] == null ? 0 : _number(json['fatG']),
        fiberG: json['fiberG'] == null ? 0 : _number(json['fiberG']),
        potassiumMg: json['potassiumMg'] == null
            ? 0
            : _number(json['potassiumMg']),
        ingredients: [
          for (final item in (json['ingredients'] as List? ?? const []))
            NutritionIngredientModel.fromJson(item as Map<String, dynamic>),
        ],
      );

  NutritionMealModel withStatus(String status) => NutritionMealModel(
    id: id,
    date: date,
    meal: meal,
    dish: dish,
    kcal: kcal,
    proteinG: proteinG,
    costVnd: costVnd,
    portion: portion,
    status: status,
    carbG: carbG,
    fatG: fatG,
    fiberG: fiberG,
    potassiumMg: potassiumMg,
    ingredients: ingredients,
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
  final double carbG;
  final double fatG;
  final double fiberG;
  final double potassiumMg;
  final List<NutritionIngredientModel> ingredients;
}

class NutritionDaySummaryModel {
  const NutritionDaySummaryModel({
    required this.date,
    required this.totalKcal,
    required this.totalProteinG,
    required this.totalCarbG,
    required this.totalFatG,
    required this.totalFiberG,
    required this.totalPotassiumMg,
    required this.totalCostVnd,
    required this.dailyBudgetVnd,
    required this.budgetOverrunVnd,
    required this.budgetOverrunPercent,
    required this.budgetOverrunReason,
    required this.ingredients,
  });

  factory NutritionDaySummaryModel.fromJson(Map<String, dynamic> json) =>
      NutritionDaySummaryModel(
        date: _dateOnly(json['date'] as String),
        totalKcal: _number(json['totalKcal']),
        totalProteinG: _number(json['totalProteinG']),
        totalCarbG: _number(json['totalCarbG']),
        totalFatG: _number(json['totalFatG']),
        totalFiberG: _number(json['totalFiberG']),
        totalPotassiumMg: _number(json['totalPotassiumMg']),
        totalCostVnd: _number(json['totalCostVnd']),
        dailyBudgetVnd: _number(json['dailyBudgetVnd']),
        budgetOverrunVnd: _number(json['budgetOverrunVnd']),
        budgetOverrunPercent: _number(json['budgetOverrunPercent']),
        budgetOverrunReason: json['budgetOverrunReason'] as String?,
        ingredients: [
          for (final item in (json['ingredients'] as List? ?? const []))
            NutritionIngredientModel.fromJson(item as Map<String, dynamic>),
        ],
      );

  final DateTime date;
  final double totalKcal;
  final double totalProteinG;
  final double totalCarbG;
  final double totalFatG;
  final double totalFiberG;
  final double totalPotassiumMg;
  final double totalCostVnd;
  final double dailyBudgetVnd;
  final double budgetOverrunVnd;
  final double budgetOverrunPercent;
  final String? budgetOverrunReason;
  final List<NutritionIngredientModel> ingredients;
}

class NutritionWeekModel {
  const NutritionWeekModel({
    required this.start,
    required this.meals,
    required this.minBudgetPerDayVnd,
    required this.notes,
    this.dailySummaries = const [],
    this.boughtFoodIds = const {},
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
        dailySummaries: [
          for (final summary in (json['dailySummaries'] as List? ?? const []))
            NutritionDaySummaryModel.fromJson(summary as Map<String, dynamic>),
        ],
        boughtFoodIds: {
          ...(json['boughtFoodIds'] as List? ?? const []).cast<int>(),
        },
      );

  NutritionWeekModel copyWith({
    List<NutritionMealModel>? meals,
    Set<int>? boughtFoodIds,
  }) => NutritionWeekModel(
    start: start,
    meals: meals ?? this.meals,
    minBudgetPerDayVnd: minBudgetPerDayVnd,
    notes: notes,
    dailySummaries: dailySummaries,
    boughtFoodIds: boughtFoodIds ?? this.boughtFoodIds,
  );

  final DateTime start;
  final List<NutritionMealModel> meals;
  final double minBudgetPerDayVnd;
  final List<String> notes;
  final List<NutritionDaySummaryModel> dailySummaries;

  /// Foods ticked in this week's shopping list (NGUYEN_LIEU_DA_MUA).
  final Set<int> boughtFoodIds;
}

class NutritionMealStatusUpdateModel {
  const NutritionMealStatusUpdateModel(this.status);

  final String status;

  Map<String, dynamic> toJson() => {'status': status};
}

class NutritionDishOptionModel {
  const NutritionDishOptionModel({
    required this.dishId,
    required this.name,
    required this.meal,
    required this.kcal,
    required this.proteinG,
    required this.carbG,
    required this.fatG,
    required this.costVnd,
  });

  factory NutritionDishOptionModel.fromJson(Map<String, dynamic> json) =>
      NutritionDishOptionModel(
        dishId: json['dishId'] as int,
        name: json['name'] as String,
        meal: json['meal'] as String,
        kcal: _number(json['kcal']),
        proteinG: _number(json['proteinG']),
        carbG: _number(json['carbG']),
        fatG: _number(json['fatG']),
        costVnd: _number(json['costVnd']),
      );

  final int dishId;
  final String name;
  final String meal;
  final double kcal;
  final double proteinG;
  final double carbG;
  final double fatG;
  final double costVnd;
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
    this.category = 'ThitCa',
    this.kcalPer100g = 0,
    this.proteinPer100g = 0,
    this.carbPer100g = 0,
    this.fatPer100g = 0,
    this.fiberPer100g = 0,
    this.potassiumPer100g = 0,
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
        category: (json['category'] as String?) ?? 'ThitCa',
        kcalPer100g: json['kcalPer100G'] == null
            ? (json['kcalPer100g'] == null ? 0 : _number(json['kcalPer100g']))
            : _number(json['kcalPer100G']),
        proteinPer100g: json['proteinPer100G'] == null
            ? (json['proteinPer100g'] == null
                  ? 0
                  : _number(json['proteinPer100g']))
            : _number(json['proteinPer100G']),
        carbPer100g: json['carbPer100G'] == null
            ? (json['carbPer100g'] == null ? 0 : _number(json['carbPer100g']))
            : _number(json['carbPer100G']),
        fatPer100g: json['fatPer100G'] == null
            ? (json['fatPer100g'] == null ? 0 : _number(json['fatPer100g']))
            : _number(json['fatPer100G']),
        fiberPer100g: json['fiberPer100G'] == null
            ? (json['fiberPer100g'] == null ? 0 : _number(json['fiberPer100g']))
            : _number(json['fiberPer100G']),
        potassiumPer100g: json['potassiumPer100G'] == null
            ? (json['potassiumPer100g'] == null
                  ? 0
                  : _number(json['potassiumPer100g']))
            : _number(json['potassiumPer100G']),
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
  final String category;
  final double kcalPer100g;
  final double proteinPer100g;
  final double carbPer100g;
  final double fatPer100g;
  final double fiberPer100g;
  final double potassiumPer100g;

  double? get pricePer100g {
    if (priceVnd == null ||
        packageWeightGram == null ||
        packageWeightGram! <= 0) {
      return null;
    }
    return priceVnd! * 100 / packageWeightGram!;
  }
}

/// Normalizes Vietnamese text to lowercase ASCII for fast diacritic-insensitive search.
String normalizeVietnameseSearch(String input) {
  const map = <String, String>{
    'à': 'a', 'á': 'a', 'ả': 'a', 'ã': 'a', 'ạ': 'a',
    'ă': 'a', 'ằ': 'a', 'ắ': 'a', 'ẳ': 'a', 'ẵ': 'a', 'ặ': 'a',
    'â': 'a', 'ầ': 'a', 'ấ': 'a', 'ẩ': 'a', 'ẫ': 'a', 'ậ': 'a',
    'è': 'e', 'é': 'e', 'ẻ': 'e', 'ẽ': 'e', 'ẹ': 'e',
    'ê': 'e', 'ề': 'e', 'ế': 'e', 'ể': 'e', 'ễ': 'e', 'ệ': 'e',
    'ì': 'i', 'í': 'i', 'ỉ': 'i', 'ĩ': 'i', 'ị': 'i',
    'ò': 'o', 'ó': 'o', 'ỏ': 'o', 'õ': 'o', 'ọ': 'o',
    'ô': 'o', 'ồ': 'o', 'ố': 'o', 'ổ': 'o', 'ỗ': 'o', 'ộ': 'o',
    'ơ': 'o', 'ờ': 'o', 'ớ': 'o', 'ở': 'o', 'ỡ': 'o', 'ợ': 'o',
    'ù': 'u', 'ú': 'u', 'ủ': 'u', 'ũ': 'u', 'ụ': 'u',
    'ư': 'u', 'ừ': 'u', 'ứ': 'u', 'ử': 'u', 'ữ': 'u', 'ự': 'u',
    'ỳ': 'y', 'ý': 'y', 'ỷ': 'y', 'ỹ': 'y', 'ỵ': 'y',
    'đ': 'd',
  };
  final lower = input.trim().toLowerCase();
  final buffer = StringBuffer();
  for (var i = 0; i < lower.length; i++) {
    final ch = lower[i];
    buffer.write(map[ch] ?? ch);
  }
  return buffer.toString();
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
