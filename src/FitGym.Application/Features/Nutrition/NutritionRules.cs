using System.Globalization;
using FitGym.Application.Models;

namespace FitGym.Application.Features.Nutrition;

public static class NutritionGoals
{
    public const string GiamCan = "Giảm cân";
    public const string TangCan = "Tăng cân";
    public const string DuyTri = "Duy trì";
    public const string TangCoGiamMo = "Tăng cơ giảm mỡ";
}

public static class NutritionStatuses
{
    public const string BinhThuong = "BinhThuong";
    public const string KhongTuTaoThucDon = "KhongTuTaoThucDon";
    public const string DuoiNguongToiThieu = "DuoiNguongToiThieu";
}

public sealed record NutritionInput(string Gender, int Age, decimal HeightCm, decimal WeightKg, decimal ActivityFactor, string Goal,
    bool BenhThan = false, bool MangThai = false, bool ChoConBu = false, bool BenhNenKhac = false);
public sealed record NutritionResult(int Kcal, decimal ProteinG, decimal FatG, decimal CarbG, string Status, IReadOnlyList<string> Notes);

public static class NutritionTargets
{
    // These factors are project conventions, not clinical prescriptions.
    private const decimal WeeklyFatLossRate = 0.005m;
    private const decimal KcalPerKgFat = 7700m;
    private const decimal GainFactor = 1.15m;
    private const decimal RecompositionFactor = 0.9m;
    private const decimal FatEnergyShare = 0.25m;

    public static NutritionResult Calculate(NutritionInput input)
    {
        if (input.ActivityFactor is < 1.2m or > 1.9m) throw new ArgumentOutOfRangeException(nameof(input.ActivityFactor));
        if (input.Gender is not ("Nam" or "Nữ")) throw new ArgumentOutOfRangeException(nameof(input.Gender));
        if (input.WeightKg <= 0 || input.HeightCm <= 0 || input.Age <= 0) throw new ArgumentOutOfRangeException(nameof(input));
        var bmr = 10m * input.WeightKg + 6.25m * input.HeightCm - 5m * input.Age + (input.Gender == "Nam" ? 5m : -161m);
        var tdee = bmr * input.ActivityFactor;
        var kcal = input.Goal switch
        {
            NutritionGoals.GiamCan => tdee - input.WeightKg * WeeklyFatLossRate * KcalPerKgFat / 7m,
            NutritionGoals.TangCan => tdee * GainFactor,
            NutritionGoals.DuyTri => tdee,
            NutritionGoals.TangCoGiamMo => tdee * RecompositionFactor,
            _ => throw new ArgumentOutOfRangeException(nameof(input.Goal))
        };
        var proteinPerKg = input.Goal switch { NutritionGoals.GiamCan => 1.8m, NutritionGoals.TangCan or NutritionGoals.DuyTri => 1.6m, _ => 2.2m };
        if (input.BenhThan) proteinPerKg = Math.Min(proteinPerKg, 1.3m);
        var protein = decimal.Round(input.WeightKg * proteinPerKg, 1);
        var fat = decimal.Round(Math.Max(0, kcal * FatEnergyShare / 9m), 1);
        var carb = decimal.Round(Math.Max(0, (kcal - protein * 4m - fat * 9m) / 4m), 1);
        var blocked = input.Age < 18 || input.MangThai || input.ChoConBu || input.BenhThan || input.BenhNenKhac;
        var status = blocked && input.Goal is NutritionGoals.GiamCan or NutritionGoals.TangCoGiamMo
            ? NutritionStatuses.KhongTuTaoThucDon : kcal <= 800m ? NutritionStatuses.DuoiNguongToiThieu : NutritionStatuses.BinhThuong;
        var notes = new List<string>();
        if (status == NutritionStatuses.KhongTuTaoThucDon) notes.Add("Cần ý kiến bác sĩ hoặc chuyên gia dinh dưỡng");
        if (status == NutritionStatuses.DuoiNguongToiThieu) notes.Add("Mức năng lượng dưới ngưỡng tối thiểu 800 kcal/ngày");
        return new((int)decimal.Round(kcal, MidpointRounding.AwayFromZero), protein, fat, carb, status, notes);
    }
}

public sealed record BudgetTier(string Name, decimal DailyMinVnd, decimal DailyMaxVnd, decimal WeeklyMinVnd, decimal WeeklyMaxVnd);
public static class BudgetTiers
{
    public static IReadOnlyList<BudgetTier> Suggest() => new[] {
        new BudgetTier("Tiết kiệm", 50000, 70000, 350000, 490000),
        new BudgetTier("Vừa", 80000, 130000, 560000, 910000),
        new BudgetTier("Thoải mái", 150000, 0, 1050000, 0)
    };
}

public sealed record DishOption(string Id, string Bua, decimal Kcal, decimal ProteinG, decimal FatG, decimal SatFatG,
    decimal FreeSugarG, decimal SaltG, int Eggs, decimal RedMeatG, bool ProcessedMeat, bool HighMercuryFish, decimal CostVnd,
    decimal Portion = 1m);
public sealed record PlannedDay(IReadOnlyList<DishOption> Meals);
public sealed record WeeklyMenu(IReadOnlyList<PlannedDay> Days, decimal MinBudgetPerDayVnd, IReadOnlyList<string> Notes);

public static class MarketPrices
{
    // GIA_THUC_PHAM keeps history; only the newest price of a food at each store is current.
    public static List<GiaThucPham> Current(IEnumerable<GiaThucPham> history) =>
        history.GroupBy(x => (x.MaThucPham, x.MaNoiBan, x.LaDuLieuMau)).Select(g => g.MaxBy(x => x.NgayGhiNhan)!).ToList();
}

public static class MenuPlanner
{
    private static readonly string[] Meals = ["Sang", "Trua", "Toi"];
    private const decimal PortionStep = 0.5m;
    private const decimal MaxPortion = 3m;
    public const decimal MaxBudgetBufferRatio = 1.20m;
    private static readonly CultureInfo Vietnamese = CultureInfo.GetCultureInfo("vi-VN");

    public static string? DescribeBudgetOverrun(
        decimal dailyCostVnd,
        decimal budgetPerDayVnd,
        decimal targetKcal,
        decimal targetProteinG)
    {
        if (budgetPerDayVnd <= 0 || dailyCostVnd <= budgetPerDayVnd) return null;
        var overrunVnd = decimal.Round(dailyCostVnd - budgetPerDayVnd, 0, MidpointRounding.AwayFromZero);
        var overrunPct = decimal.Round((dailyCostVnd - budgetPerDayVnd) * 100m / budgetPerDayVnd, 1, MidpointRounding.AwayFromZero);
        // A swapped dish or a raised price can push a saved day past the planner's 20% buffer.
        return dailyCostVnd > budgetPerDayVnd * MaxBudgetBufferRatio
            ? string.Create(Vietnamese, $"Vượt ngân sách {overrunPct:0.#}% (+{overrunVnd:N0} đ), quá mức đệm 20%. Đổi sang món rẻ hơn hoặc tạo lại thực đơn.")
            : string.Create(Vietnamese, $"Vượt ngân sách {overrunPct:0.#}% (+{overrunVnd:N0} đ) trong mức đệm tối đa 20% để đảm bảo đủ khoảng {targetKcal:0} kcal và {targetProteinG:0.#} g đạm theo giá thực phẩm hiện có.");
    }

    public static decimal MinimumBudgetPerDay(IReadOnlyList<DishOption> dishes, decimal proteinTarget)
    {
        var groups = Meals.ToDictionary(m => m, m => dishes.Where(d => d.Bua == m).OrderBy(d => d.Id, StringComparer.Ordinal).ToArray());
        if (groups.Values.Any(g => g.Length == 0)) return 0m;
        return MinimumBudget(groups, proteinTarget);
    }

    public static WeeklyMenu PlanWeek(
        IReadOnlyList<DishOption> dishes,
        decimal budgetPerDayVnd,
        decimal kcalTarget,
        decimal proteinTarget,
        int rotationOffset = 0,
        IReadOnlyDictionary<(int Day, string Meal), DishOption>? lockedMeals = null)
    {
        var groups = Meals.ToDictionary(m => m, m => dishes.Where(d => d.Bua == m).OrderBy(d => d.Id, StringComparer.Ordinal).ToArray());
        if (groups.Values.Any(g => g.Length == 0)) throw new ArgumentException("Cần ít nhất một món cho mỗi bữa", nameof(dishes));
        var days = new List<PlannedDay>();
        var used = new Dictionary<string, int>(StringComparer.Ordinal);
        var weeklyRedMeatG = 0m;
        var portionReducedForBudget = false;
        var minimumPortionExceedsBudget = false;
        var usedBudgetBuffer = false;
        var bufferedBudgetCap = budgetPerDayVnd * MaxBudgetBufferRatio;
        for (var day = 0; day < 7; day++)
        {
            var dayLocked = new Dictionary<string, DishOption>(StringComparer.Ordinal);
            if (lockedMeals is not null)
            {
                foreach (var mealType in Meals)
                {
                    if (lockedMeals.TryGetValue((day, mealType), out var locked))
                        dayLocked[mealType] = locked;
                }
            }

            if (dayLocked.Count == Meals.Length)
            {
                var kept = Meals.Select(m => dayLocked[m]).ToArray();
                days.Add(new(kept));
                weeklyRedMeatG += kept.Sum(x => x.RedMeatG * x.Portion);
                foreach (var dish in kept) used[dish.Id] = used.GetValueOrDefault(dish.Id) + 1;
                continue;
            }

            var pick = PickDay(groups, day, rotationOffset, budgetPerDayVnd, kcalTarget, proteinTarget, weeklyRedMeatG, used, days, dayLocked);
            var best = pick.Best;
            var bestPortion = pick.Portion;
            var meetsCore = best is not null && pick.IsSafe && pick.OnTarget && pick.Protein >= proteinTarget;
            if (!meetsCore)
            {
                var bufferedPick = PickDay(groups, day, rotationOffset, bufferedBudgetCap, kcalTarget, proteinTarget, weeklyRedMeatG, used, days, dayLocked);
                if (bufferedPick.Best is not null && bufferedPick.OnTarget && bufferedPick.Protein >= proteinTarget
                    && (bufferedPick.IsSafe || !pick.IsSafe))
                {
                    best = bufferedPick.Best;
                    bestPortion = bufferedPick.Portion;
                    var bufferedCost = TotalDayCost(best, bestPortion, dayLocked);
                    if (bufferedCost > budgetPerDayVnd)
                        usedBudgetBuffer = true;
                }
            }
            if (best is null)
            {
                best = pick.Cheapest!;
                bestPortion = PortionStep;
                minimumPortionExceedsBudget = true;
            }
            var unlockedKcal = best.Where(x => !dayLocked.ContainsKey(x.Bua)).Sum(x => x.Kcal);
            var lockedKcal = dayLocked.Values.Sum(x => x.Kcal * x.Portion);
            var desiredPortion = unlockedKcal > 0 ? ClosestPortion(unlockedKcal, Math.Max(0, kcalTarget - lockedKcal)) : PortionStep;
            if (bestPortion < desiredPortion && TotalDayCost(best, desiredPortion, dayLocked) > budgetPerDayVnd)
                portionReducedForBudget = true;
            var finalized = best.Select(x => dayLocked.TryGetValue(x.Bua, out var locked) ? locked : x with { Portion = bestPortion }).ToArray();
            days.Add(new(finalized));
            weeklyRedMeatG += finalized.Sum(x => x.RedMeatG * x.Portion);
            foreach (var dish in finalized) used[dish.Id] = used.GetValueOrDefault(dish.Id) + 1;
        }
        var minBudget = MinimumBudget(groups, proteinTarget);
        var notes = new List<string>();
        if (budgetPerDayVnd < minBudget) notes.Add($"Ngân sách tối thiểu để đạt đạm mục tiêu: {minBudget:0} đ/ngày");
        if (usedBudgetBuffer) notes.Add("Một số ngày vượt ngân sách trong mức đệm tối đa 20% để đảm bảo đủ đạm và năng lượng mục tiêu.");
        if (portionReducedForBudget) notes.Add("Đã giảm khẩu phần để tổng chi mỗi ngày không vượt ngân sách.");
        if (minimumPortionExceedsBudget) notes.Add("Ngân sách thấp hơn chi phí của khẩu phần tối thiểu 0,5 phần.");
        return new(days, minBudget, notes);
    }

    private sealed record DayPick(DishOption[]? Best, decimal Portion, bool IsSafe, bool OnTarget, decimal Protein, DishOption[]? Cheapest);

    private static decimal TotalDayCost(DishOption[] candidate, decimal portion, IReadOnlyDictionary<string, DishOption> dayLocked) =>
        candidate.Sum(x => dayLocked.TryGetValue(x.Bua, out var locked) ? locked.CostVnd * locked.Portion : x.CostVnd * portion);

    private static bool IsSafeDay(DishOption[] candidate, decimal portion, decimal weeklyRedMeatSoFar, IReadOnlyDictionary<string, DishOption> dayLocked)
    {
        decimal P(DishOption x) => dayLocked.TryGetValue(x.Bua, out var locked) ? locked.Portion : portion;
        var kcal = candidate.Sum(x => x.Kcal * P(x));
        if (kcal <= 0) return false;
        var eggs = candidate.Sum(x => x.Eggs * P(x));
        var salt = candidate.Sum(x => x.SaltG * P(x));
        var sugarPct = candidate.Sum(x => x.FreeSugarG * P(x)) * 4m / kcal * 100m;
        var satFatPct = candidate.Sum(x => x.SatFatG * P(x)) * 9m / kcal * 100m;
        var redMeat = candidate.Sum(x => x.RedMeatG * P(x));
        var hasProcessed = candidate.Any(x => x.ProcessedMeat);
        var hasHighMercury = candidate.Any(x => x.HighMercuryFish);
        return eggs < 3m
            && salt <= 5m
            && sugarPct < 10m
            && satFatPct < 10m
            && weeklyRedMeatSoFar + redMeat <= 500m
            && !hasProcessed
            && !hasHighMercury;
    }

    private static DayPick PickDay(
        Dictionary<string, DishOption[]> groups,
        int day,
        int rotationOffset,
        decimal budgetCapVnd,
        decimal kcalTarget,
        decimal proteinTarget,
        decimal weeklyRedMeatSoFar,
        Dictionary<string, int> used,
        List<PlannedDay> days,
        IReadOnlyDictionary<string, DishOption> dayLocked)
    {
        DishOption[]? best = null;
        decimal bestPortion = PortionStep;
        var bestIsSafe = false;
        var bestOnTarget = false;
        var bestReuse = int.MaxValue;
        var bestRepeatsPrevious = true;
        decimal bestScore = decimal.MaxValue;
        decimal bestProtein = 0;
        DishOption[]? cheapest = null;
        decimal cheapestCost = decimal.MaxValue;
        var breakfasts = dayLocked.TryGetValue("Sang", out var lockedB) ? new[] { lockedB } : Rotate(groups["Sang"], day + rotationOffset);
        var lunches = dayLocked.TryGetValue("Trua", out var lockedL) ? new[] { lockedL } : Rotate(groups["Trua"], day + rotationOffset * 2);
        var dinners = dayLocked.TryGetValue("Toi", out var lockedD) ? new[] { lockedD } : Rotate(groups["Toi"], day + rotationOffset * 3);
        foreach (var breakfast in breakfasts)
        foreach (var lunch in lunches)
        foreach (var dinner in dinners)
        {
            var candidate = new[] { breakfast, lunch, dinner };
            var minCost = TotalDayCost(candidate, PortionStep, dayLocked);
            if (minCost < cheapestCost)
            {
                cheapest = candidate;
                cheapestCost = minCost;
            }
            var reuse = candidate.Sum(x => used.GetValueOrDefault(x.Id));
            var repeatsPrevious = days.Count > 0 && candidate.Select(x => x.Id)
                .SequenceEqual(days[^1].Meals.Select(x => x.Id));
            for (var portion = PortionStep; portion <= MaxPortion; portion += PortionStep)
            {
                var cost = TotalDayCost(candidate, portion, dayLocked);
                if (cost > budgetCapVnd) continue;
                var kcal = candidate.Sum(x => dayLocked.TryGetValue(x.Bua, out var l) ? l.Kcal * l.Portion : x.Kcal * portion);
                var protein = candidate.Sum(x => dayLocked.TryGetValue(x.Bua, out var l) ? l.ProteinG * l.Portion : x.ProteinG * portion);
                var isSafe = IsSafeDay(candidate, portion, weeklyRedMeatSoFar, dayLocked);
                var score = Math.Abs(kcal - kcalTarget) + Math.Max(0, proteinTarget - protein) * 20m - protein / Math.Max(1m, cost);
                var onTarget = Math.Abs(kcal - kcalTarget) <= kcalTarget * 0.1m;
                var isBetter = isSafe != bestIsSafe
                    ? isSafe
                    : onTarget != bestOnTarget
                        ? onTarget
                        : onTarget
                            ? reuse < bestReuse
                                || reuse == bestReuse && bestRepeatsPrevious && !repeatsPrevious
                                || reuse == bestReuse && repeatsPrevious == bestRepeatsPrevious && score < bestScore
                            : score < bestScore;
                if (isBetter)
                {
                    best = candidate;
                    bestPortion = portion;
                    bestIsSafe = isSafe;
                    bestOnTarget = onTarget;
                    bestReuse = reuse;
                    bestRepeatsPrevious = repeatsPrevious;
                    bestScore = score;
                    bestProtein = protein;
                }
            }
        }
        return new(best, bestPortion, bestIsSafe, bestOnTarget, bestProtein, cheapest);
    }

    private static decimal ClosestPortion(decimal baseKcal, decimal kcalTarget)
    {
        decimal bestPortion = PortionStep;
        var bestDifference = decimal.MaxValue;
        for (var portion = PortionStep; portion <= MaxPortion; portion += PortionStep)
        {
            var difference = Math.Abs(baseKcal * portion - kcalTarget);
            if (difference < bestDifference)
            {
                bestPortion = portion;
                bestDifference = difference;
            }
        }
        return bestPortion;
    }

    private static IEnumerable<DishOption> Rotate(DishOption[] dishes, int day) =>
        dishes.OrderBy(x => (Array.IndexOf(dishes, x) - day % dishes.Length + dishes.Length) % dishes.Length);

    private static decimal MinimumBudget(Dictionary<string, DishOption[]> groups, decimal proteinTarget)
    {
        decimal best = decimal.MaxValue;
        foreach (var a in groups["Sang"]) foreach (var b in groups["Trua"]) foreach (var c in groups["Toi"])
        {
            var protein = a.ProteinG + b.ProteinG + c.ProteinG;
            var cost = a.CostVnd + b.CostVnd + c.CostVnd;
            var portion = ClosestProteinPortion(protein, proteinTarget);
            if (protein * portion >= proteinTarget) best = Math.Min(best, cost * portion);
        }
        return best == decimal.MaxValue
            ? groups.Values.Sum(g => g.Min(x => x.CostVnd)) * PortionStep
            : best;
    }

    private static decimal ClosestProteinPortion(decimal baseProtein, decimal proteinTarget)
    {
        for (var portion = PortionStep; portion <= MaxPortion; portion += PortionStep)
            if (baseProtein * portion >= proteinTarget) return portion;
        return MaxPortion;
    }
}

public sealed record SafetyFlags(bool BenhNen = false, bool BenhThan = false);
public sealed record NutritionTotals(decimal Eggs, decimal ProteinG, decimal SaltG, decimal FreeSugarG, decimal SaturatedFatG,
    decimal Kcal, decimal RedMeatG, decimal ProcessedMeatG, decimal HighMercuryFishServings);
public sealed record SafetyThreshold(string Code, decimal Value, string Unit, string Level, string AppliesTo, string Source)
{
    public static IReadOnlyList<SafetyThreshold> Defaults => SafetyThresholdDefaults.Values;
}
public sealed record SafetyAlert(string Code, string Level, string Message, string Source);
public static class SafetyThresholdDefaults
{
    public static IReadOnlyList<SafetyThreshold> Values => [
        new("EGGS_REMINDER", 1, "egg/day", "Reminder", "Daily", "AHA 2019"),
        new("EGGS_RED", 3, "egg/day", "Red", "Daily", "Project convention"),
        new("EGGS_CONDITION_RED", 2, "egg/day", "Red", "DailyCondition", "Project convention"),
        new("PROTEIN_RED", 3m, "g/kg", "Red", "ProteinPerKg", "Project convention"),
        new("KIDNEY_PROTEIN_RED", 1.3m, "g/kg", "Red", "KidneyProteinPerKg", "KDIGO 2024"),
        new("SALT_RED", 5, "g/day", "Red", "Daily", "WHO"),
        new("SUGAR_RED", 10, "% energy", "Red", "SugarPercentEnergy", "WHO"),
        new("SAT_FAT_RED", 10, "% energy", "Red", "SatFatPercentEnergy", "WHO"),
        new("RED_MEAT_RED", 500, "g/week", "Reminder", "WeeklyRedMeat", "WCRF"),
        new("PROCESSED_MEAT", 0, "g", "Reminder", "ProcessedMeat", "WCRF, IARC"),
        new("MERCURY_FISH", 0, "servings", "Reminder", "MercuryFish", "FDA/EPA")
    ];
}
public static class SafetyCheck
{
    public static IReadOnlyList<SafetyAlert> Evaluate(NutritionTotals totals, decimal weightKg, SafetyFlags flags, IReadOnlyList<SafetyThreshold> thresholds)
    {
        var alerts = new List<SafetyAlert>();
        foreach (var t in thresholds)
        {
            var value = t.AppliesTo switch
            {
                "Daily" when t.Code.StartsWith("EGGS") => totals.Eggs,
                "Daily" when t.Code == "SALT_RED" => totals.SaltG,
                "ProteinPerKg" => totals.ProteinG / weightKg,
                "KidneyProteinPerKg" => totals.ProteinG / weightKg,
                "DailyCondition" => totals.Eggs,
                "SugarPercentEnergy" => totals.FreeSugarG * 4m / totals.Kcal * 100m,
                "SatFatPercentEnergy" => totals.SaturatedFatG * 9m / totals.Kcal * 100m,
                "WeeklyRedMeat" => totals.RedMeatG,
                "ProcessedMeat" => totals.ProcessedMeatG,
                "MercuryFish" => totals.HighMercuryFishServings,
                _ => decimal.MinValue
            };
            if (value == decimal.MinValue) continue;
            if (t.Code == "EGGS_REMINDER" && totals.Eggs <= t.Value) continue;
            if (t.Code == "EGGS_CONDITION_RED" && !flags.BenhNen) continue;
            if (t.Code == "KIDNEY_PROTEIN_RED" && !flags.BenhThan) continue;
            if (t.Code is "SUGAR_RED" or "SAT_FAT_RED" && value < t.Value) continue;
            if (t.Code is "PROCESSED_MEAT" or "MERCURY_FISH" && value <= t.Value) continue;
            if (t.Code == "RED_MEAT_RED" && value <= t.Value) continue;
            if (t.Code is "EGGS_RED" or "EGGS_CONDITION_RED") { if (value < t.Value) continue; }
            else if (t.Code is "PROTEIN_RED" or "KIDNEY_PROTEIN_RED" or "SALT_RED" && value <= t.Value) continue;
            var displayUnit = t.Unit switch
            {
                "servings" => "phần",
                "egg/day" => "quả/ngày",
                "g/day" => "g/ngày",
                "% energy" => "% năng lượng",
                "g/week" => "g/tuần",
                _ => t.Unit
            };
            var subject = t.Code switch
            {
                "RED_MEAT_RED" => "Thịt đỏ (heo, bò)",
                "PROCESSED_MEAT" => "Thịt chế biến sẵn",
                "MERCURY_FISH" => "Cá nhiều thủy ngân",
                "EGGS_REMINDER" or "EGGS_RED" or "EGGS_CONDITION_RED" => "Trứng",
                "PROTEIN_RED" or "KIDNEY_PROTEIN_RED" => "Lượng đạm",
                "SALT_RED" => "Muối",
                "SUGAR_RED" => "Đường tự do",
                "SAT_FAT_RED" => "Chất béo bão hòa",
                _ => t.Code
            };
            var message = string.Create(CultureInfo.GetCultureInfo("vi-VN"), $"{subject}: {value:0.#} {displayUnit} (vượt ngưỡng {t.Value:0.#} {displayUnit})");
            alerts.Add(new(t.Code, t.Level, message, t.Source));
        }
        return alerts;
    }
}

public sealed record WeeklyPriceItem(decimal DailyUnitPriceVnd, decimal WeeklyPackPriceVnd);
public static class BudgetMath
{
    public static decimal WeeklySavings(IEnumerable<WeeklyPriceItem> items) => items.Sum(i => Math.Max(0, i.DailyUnitPriceVnd * 7m - i.WeeklyPackPriceVnd));
}
