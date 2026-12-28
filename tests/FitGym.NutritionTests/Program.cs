using FitGym.Application.Features.Nutrition;
using FitGym.Application.Models;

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
var largeCatalog = Enumerable.Range(0, 8).SelectMany(i => new[]
{
    new DishOption($"s{i}", "Sang", 500, 25, 10, 2, 1, 0.5m, 0, 0, false, false, i == 1 ? 60_000 : 15_000),
    new DishOption($"l{i}", "Trua", 700, 35, 15, 3, 1, 0.5m, 0, 0, false, false, i == 1 ? 60_000 : 25_000),
    new DishOption($"d{i}", "Toi", 700, 35, 15, 3, 1, 0.5m, 0, 0, false, false, i == 1 ? 60_000 : 25_000),
}).ToArray();
var largeMenu = MenuPlanner.PlanWeek(largeCatalog, 80_000, 1900, 90);
Ensure(largeMenu.Days.All(day => day.Meals.Sum(meal => meal.CostVnd * meal.Portion) <= 80_000m),
    "With 7+ dishes per meal type, every day must still stay within daily budget when affordable options exist.");
Ensure(largeMenu.Days.All(day => day.Meals.Sum(meal => meal.Kcal * meal.Portion) is >= 1710m and <= 2090m),
    "With 7+ dishes per meal type, every day must still hit calorie target within 10 percent when budget allows.");
Ensure(SafetyCheck.Evaluate(new NutritionTotals(3, 0, 0, 0, 0, 1000, 0, 0, 0), 70m, new SafetyFlags(), SafetyThreshold.Defaults).Any(x => x.Code == "EGGS_RED"), "Safety thresholds produce coded alerts.");
var mercuryAlert = SafetyCheck.Evaluate(new NutritionTotals(0, 0, 0, 0, 0, 1000, 0, 0, 1m), 70m, new SafetyFlags(), SafetyThreshold.Defaults).Single(x => x.Code == "MERCURY_FISH");
Ensure(mercuryAlert.Message.Contains("Cá nhiều thủy ngân") && mercuryAlert.Message.Contains("phần") && !mercuryAlert.Message.Contains("servings"),
    "Safety alert messages must name the item and display Vietnamese units instead of English 'servings'.");
var redMeatAlert = SafetyCheck.Evaluate(new NutritionTotals(0, 0, 0, 0, 0, 1000, 620m, 0, 0), 70m, new SafetyFlags(), SafetyThreshold.Defaults).Single(x => x.Code == "RED_MEAT_RED");
Ensure(redMeatAlert.Message.Contains("Thịt đỏ") && redMeatAlert.Message.Contains("620") && redMeatAlert.Message.Contains("500 g/tuần"),
    "Red meat alert must clearly state 'Thịt đỏ', actual grams, and 500 g/tuần limit.");
var bufferDishes = new[]
{
    new DishOption("bs", "Sang", 700, 38, 12, 3, 0, 0, 0, 0, false, false, 26_000),
    new DishOption("bl", "Trua", 750, 42, 15, 3, 0, 0, 0, 0, false, false, 27_000),
    new DishOption("bd", "Toi", 750, 40, 15, 3, 0, 0, 0, 0, false, false, 27_000),
};
// Total at 1.0 portion = 2200 kcal, 120g protein, 80,000 VND (+14.3% over 70,000 VND budget, within +20% buffer).
// At 0.5 portion = 1100 kcal, 60g protein, 40,000 VND (far below kcal/protein target).
var bufferedMenu = MenuPlanner.PlanWeek(bufferDishes, 70_000, 2200, 110);
Ensure(bufferedMenu.Days.All(d => d.Meals.Sum(m => m.CostVnd * m.Portion) == 80_000m),
    "When <=100% budget cannot meet kcal and protein targets, MenuPlanner must allow up to +20% budget buffer.");
Ensure(bufferedMenu.Notes.Any(n => n.Contains("20%") || n.Contains("vượt")),
    "Using the +20% budget buffer must include an explanation note.");
var safetyAwareDishes = new[]
{
    new DishOption("s_safe", "Sang", 600, 35, 10, 2, 0, 1m, 0, 0, false, false, 20_000),
    new DishOption("l_red", "Trua", 700, 40, 12, 3, 0, 1m, 0, 200, false, false, 25_000),
    new DishOption("l_chicken", "Trua", 700, 40, 12, 3, 0, 1m, 0, 0, false, false, 25_000),
    new DishOption("d_red", "Toi", 700, 40, 12, 3, 0, 1m, 0, 200, false, false, 25_000),
    new DishOption("d_fish", "Toi", 700, 40, 12, 3, 0, 1m, 0, 0, false, false, 25_000),
};
var safeWeek = MenuPlanner.PlanWeek(safetyAwareDishes, 80_000, 2000, 110);
var totalRedMeat = safeWeek.Days.SelectMany(d => d.Meals).Sum(m => m.RedMeatG * m.Portion);
Ensure(totalRedMeat <= 500m, $"MenuPlanner must cap weekly red meat at 500g when safe alternatives exist (got {totalRedMeat}g).");
var minBudgetFast = MenuPlanner.MinimumBudgetPerDay(safetyAwareDishes, 110);
Ensure(minBudgetFast == safeWeek.MinBudgetPerDayVnd && minBudgetFast > 0,
    "MinimumBudgetPerDay must match PlanWeek.MinBudgetPerDayVnd without running 7-day planning.");
var lockedBreakfast = new DishOption("s_locked", "Sang", 500, 30, 10, 2, 0, 1m, 0, 0, false, false, 18_000, 1.5m);
var lockedMap = new Dictionary<(int Day, string Meal), DishOption> { [(0, "Sang")] = lockedBreakfast };
var weekWithLocked = MenuPlanner.PlanWeek(safetyAwareDishes, 100_000, 2000, 110, rotationOffset: 2, lockedMeals: lockedMap);
Ensure(weekWithLocked.Days[0].Meals.Single(m => m.Bua == "Sang").Id == "s_locked" &&
       weekWithLocked.Days[0].Meals.Single(m => m.Bua == "Sang").Portion == 1.5m,
    "PlanWeek must preserve locked (already eaten) meals and their portion when regenerating.");
Ensure(BudgetMath.WeeklySavings(new[] { new WeeklyPriceItem(100m, 600m), new WeeklyPriceItem(100m, 800m) }) == 100m, "A weekly pack dearer than 7 daily buys adds 0, not a negative saving (100 + 0).");
Ensure(BudgetMath.WeeklySavings(new[] { new WeeklyPriceItem(100m, 600m) }) == 100m, "Weekly savings compare seven daily purchases with the weekly price.");
var priceSample = new NutritionPriceDto(46, "Ức gà phi lê không da, sống", 42000m, 500m, DateTime.Today,
    "Bách Hóa Xanh", false, false, null, "ThitCa", 120m, 22.5m, 0m, 2.62m, 0m, 256m);
Ensure(priceSample.Category == "ThitCa" && priceSample.ProteinPer100G == 22.5m && priceSample.PotassiumPer100G == 256m,
    "NutritionPriceDto must expose food category and per-100g macro/micronutrient values.");
var currentPrices = MarketPrices.Current(
[
    new GiaThucPham { MaGia = 1, MaThucPham = 1, MaNoiBan = 1, GiaVnd = 13100, KhoiLuongGram = 400, NgayGhiNhan = new(2026, 12, 18) },
    new GiaThucPham { MaGia = 2, MaThucPham = 1, MaNoiBan = 1, GiaVnd = 60000, KhoiLuongGram = 400, NgayGhiNhan = new(2026, 12, 23) },
    new GiaThucPham { MaGia = 3, MaThucPham = 1, MaNoiBan = 2, GiaVnd = 15000, KhoiLuongGram = 400, NgayGhiNhan = new(2026, 12, 18) },
]);
Ensure(currentPrices.Select(x => x.MaGia).Order().SequenceEqual([2, 3]), "A raised price must replace the older, cheaper one of the same store and keep other stores.");
Ensure(MenuPlanner.DescribeBudgetOverrun(92_000m, 80_000m, 2500, 110)!.StartsWith("Vượt ngân sách 15% (+12.000 đ) trong mức đệm"), "A day inside the buffer says so, with Vietnamese number format.");
Ensure(MenuPlanner.DescribeBudgetOverrun(113_443m, 80_000m, 2531, 108.5m)!.StartsWith("Vượt ngân sách 41,8% (+33.443 đ), quá mức đệm 20%"), "A day beyond the 20% buffer must not claim to be inside it.");
Console.WriteLine("nutrition rules: PASS");

// Print and exit 1 instead of an unhandled exception, which pops a Windows "Application Error" dialog.
static void Ensure(bool value, string message) { if (!value) { Console.Error.WriteLine("nutrition rules: FAIL - " + message); Environment.Exit(1); } }
static void Reject(Action action, string scenario) { try { action(); } catch (ArgumentOutOfRangeException) { return; } Ensure(false, scenario + " must be rejected."); }


