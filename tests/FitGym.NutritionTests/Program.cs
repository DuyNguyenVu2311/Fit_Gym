using FitGym.Application.Features.Nutrition;

var targets = NutritionTargets.Calculate(new NutritionInput("Nam", 30, 180m, 80m, 1.55m, NutritionGoals.DuyTri));
Ensure(targets.Kcal > 0 && targets.ProteinG == 128m && targets.FatG > 0 && targets.CarbG >= 0, "Maintenance targets must be calculated.");
Ensure(NutritionTargets.Calculate(new NutritionInput("Nam", 30, 180m, 80m, 1.55m, NutritionGoals.GiamCan)).Kcal < targets.Kcal, "Weight loss must use a deficit.");
Ensure(NutritionTargets.Calculate(new NutritionInput("Nữ", 30, 160m, 60m, 1.2m, NutritionGoals.GiamCan, BenhThan: true)).ProteinG == 78m, "Kidney disease caps protein at 1.3 g/kg.");
Reject(() => NutritionTargets.Calculate(new NutritionInput("Nam", 30, 180m, 80m, 2m, NutritionGoals.DuyTri)), "Invalid activity factor");
Ensure(NutritionTargets.Calculate(new NutritionInput("Nữ", 17, 160m, 55m, 1.2m, NutritionGoals.GiamCan)).Status == NutritionStatuses.KhongTuTaoThucDon, "Minors must be blocked from weight loss menus.");
Ensure(BudgetTiers.Suggest().Count == 3 && BudgetTiers.Suggest()[0].WeeklyMinVnd == 350000m, "Budget tiers include daily and weekly amounts.");
var dishes = new[] {
 new DishOption("s1", "Sang", 400, 25, 10, 3, 2, 1, 0, 0, false, false, 10000),
 new DishOption("s2", "Sang", 450, 30, 12, 3, 2, 1, 0, 0, false, false, 12000),
 new DishOption("l1", "Trua", 650, 45, 18, 5, 3, 1.5m, 0, 100, false, false, 25000),
 new DishOption("d1", "Toi", 600, 40, 18, 5, 3, 1.5m, 0, 100, false, false, 25000),
};
var menu = MenuPlanner.PlanWeek(dishes, 70000, 1800, 100);
Ensure(menu.Days.Count == 7 && menu.Days.All(d => d.Meals.Count == 3), "A week contains 7 days and 3 meals per day.");
Ensure(MenuPlanner.PlanWeek(dishes, 1, 1800, 100).MinBudgetPerDayVnd > 1, "Insufficient budgets report a minimum instead of throwing.");
var rotationDishes = new[]
{
    new DishOption("s1", "Sang", 600, 20, 10, 2, 1, 0.5m, 0, 0, false, false, 5000),
    new DishOption("s2", "Sang", 200, 20, 10, 2, 1, 0.5m, 0, 0, false, false, 5000),
    new DishOption("l1", "Trua", 600, 20, 10, 2, 1, 0.5m, 0, 0, false, false, 5000),
    new DishOption("l2", "Trua", 200, 20, 10, 2, 1, 0.5m, 0, 0, false, false, 5000),
    new DishOption("d1", "Toi", 600, 20, 10, 2, 1, 0.5m, 0, 0, false, false, 5000),
    new DishOption("d2", "Toi", 200, 20, 10, 2, 1, 0.5m, 0, 0, false, false, 5000),
};
var rotatedMenu = MenuPlanner.PlanWeek(rotationDishes, 100_000, 1500, 60);
Ensure(rotatedMenu.Days.Zip(rotatedMenu.Days.Skip(1), (a, b) =>
    a.Meals.Select(x => x.Id).OrderBy(x => x).SequenceEqual(b.Meals.Select(x => x.Id).OrderBy(x => x))).All(same => !same),
    "Adjacent days must not repeat all three dishes when alternatives fit the budget.");
foreach (var mealType in new[] { "Sang", "Trua", "Toi" })
    Ensure(rotatedMenu.Days.SelectMany(x => x.Meals).Where(x => x.Bua == mealType).Select(x => x.Id).Distinct().Count() == 2,
        $"The week must use both affordable {mealType} dishes.");
var portionDishes = new[]
{
    new DishOption("ps", "Sang", 400, 20, 10, 2, 1, 0.5m, 0, 0, false, false, 20_000),
    new DishOption("pl", "Trua", 400, 20, 10, 2, 1, 0.5m, 0, 0, false, false, 20_000),
    new DishOption("pd", "Toi", 400, 20, 10, 2, 1, 0.5m, 0, 0, false, false, 20_000),
};
var sufficientPortions = MenuPlanner.PlanWeek(portionDishes, 100_000, 1800, 60);
Ensure(sufficientPortions.Days.All(day => day.Meals.All(meal => meal.Portion == 1.5m)),
    "A sufficient budget must scale every meal to 1.5 portions for 1800 kcal.");
Ensure(sufficientPortions.Days.All(day => day.Meals.Sum(meal => meal.Kcal * meal.Portion) is >= 1620m and <= 1980m),
    "A sufficient budget must keep daily calories within 10 percent of the target.");
Ensure(sufficientPortions.Days.All(day => day.Meals.Sum(meal => meal.CostVnd * meal.Portion) <= 100_000m),
    "Daily costs must include portions and stay within budget.");
var limitedPortions = MenuPlanner.PlanWeek(portionDishes, 70_000, 1800, 60);
Ensure(limitedPortions.Days.All(day => day.Meals.All(meal => meal.Portion == 1m)) &&
       limitedPortions.Days.All(day => day.Meals.Sum(meal => meal.CostVnd * meal.Portion) <= 70_000m),
    "An insufficient calorie budget must reduce portions until the daily cost fits.");
Ensure(limitedPortions.Notes.Count > 0, "Reduced portions must include a budget note.");
Ensure(limitedPortions.Days.SelectMany(day => day.Meals).All(meal => meal.Portion is >= 0.5m and <= 3m && meal.Portion * 2m % 1m == 0),
    "Portions must be in the 0.5 to 3 range in half-portion steps.");
var kcalPriorityDishes = new[]
{
    new DishOption("a_sang", "Sang", 200, 20, 10, 2, 1, 0.5m, 0, 0, false, false, 60_000),
    new DishOption("b_sang", "Sang", 650, 20, 10, 2, 1, 0.5m, 0, 0, false, false, 20_000),
    new DishOption("a_trua", "Trua", 200, 20, 10, 2, 1, 0.5m, 0, 0, false, false, 60_000),
    new DishOption("b_trua", "Trua", 650, 20, 10, 2, 1, 0.5m, 0, 0, false, false, 20_000),
    new DishOption("a_toi", "Toi", 200, 20, 10, 2, 1, 0.5m, 0, 0, false, false, 60_000),
    new DishOption("b_toi", "Toi", 650, 20, 10, 2, 1, 0.5m, 0, 0, false, false, 20_000),
};
var kcalPriorityMenu = MenuPlanner.PlanWeek(kcalPriorityDishes, 200_000, 1800, 60);
Ensure(kcalPriorityMenu.Days.Count == 7 &&
       kcalPriorityMenu.Days.All(day => day.Meals.Sum(meal => meal.Kcal * meal.Portion) is >= 1620m and <= 1980m),
    "Calorie target within 10 percent must take priority over dish rotation when budget allows.");
Ensure(SafetyCheck.Evaluate(new NutritionTotals(3, 0, 0, 0, 0, 1000, 0, 0, 0), 70m, new SafetyFlags(), SafetyThreshold.Defaults).Any(x => x.Code == "EGGS_RED"), "Safety thresholds produce coded alerts.");
Ensure(BudgetMath.WeeklySavings(new[] { new WeeklyPriceItem(100m, 600m), new WeeklyPriceItem(100m, 800m) }) == 100m, "A weekly pack dearer than 7 daily buys adds 0, not a negative saving (100 + 0).");
Ensure(BudgetMath.WeeklySavings(new[] { new WeeklyPriceItem(100m, 600m) }) == 100m, "Weekly savings compare seven daily purchases with the weekly price.");
Console.WriteLine("nutrition rules: PASS");

// Print and exit 1 instead of an unhandled exception, which pops a Windows "Application Error" dialog.
static void Ensure(bool value, string message) { if (!value) { Console.Error.WriteLine("nutrition rules: FAIL - " + message); Environment.Exit(1); } }
static void Reject(Action action, string scenario) { try { action(); } catch (ArgumentOutOfRangeException) { return; } Ensure(false, scenario + " must be rejected."); }


