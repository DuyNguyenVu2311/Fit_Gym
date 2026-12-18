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
Ensure(SafetyCheck.Evaluate(new NutritionTotals(3, 0, 0, 0, 0, 1000, 0, 0, 0), 70m, new SafetyFlags(), SafetyThreshold.Defaults).Any(x => x.Code == "EGGS_RED"), "Safety thresholds produce coded alerts.");
Ensure(BudgetMath.WeeklySavings(new[] { new WeeklyPriceItem(100m, 600m), new WeeklyPriceItem(100m, 800m) }) == 100m, "A weekly pack dearer than 7 daily buys adds 0, not a negative saving (100 + 0).");
Ensure(BudgetMath.WeeklySavings(new[] { new WeeklyPriceItem(100m, 600m) }) == 100m, "Weekly savings compare seven daily purchases with the weekly price.");
Console.WriteLine("nutrition rules: PASS");

// Print and exit 1 instead of an unhandled exception, which pops a Windows "Application Error" dialog.
static void Ensure(bool value, string message) { if (!value) { Console.Error.WriteLine("nutrition rules: FAIL - " + message); Environment.Exit(1); } }
static void Reject(Action action, string scenario) { try { action(); } catch (ArgumentOutOfRangeException) { return; } Ensure(false, scenario + " must be rejected."); }


