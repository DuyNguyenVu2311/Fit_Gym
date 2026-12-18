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

public static class MenuPlanner
{
    private static readonly string[] Meals = ["Sang", "Trua", "Toi"];
    private const decimal PortionStep = 0.5m;
    private const decimal MaxPortion = 3m;

    public static WeeklyMenu PlanWeek(IReadOnlyList<DishOption> dishes, decimal budgetPerDayVnd, decimal kcalTarget, decimal proteinTarget)
    {
        var groups = Meals.ToDictionary(m => m, m => dishes.Where(d => d.Bua == m).OrderBy(d => d.Id, StringComparer.Ordinal).ToArray());
        if (groups.Values.Any(g => g.Length == 0)) throw new ArgumentException("Cần ít nhất một món cho mỗi bữa", nameof(dishes));
        var days = new List<PlannedDay>();
        var used = new Dictionary<string, int>(StringComparer.Ordinal);
        var portionReducedForBudget = false;
        var minimumPortionExceedsBudget = false;
        for (var day = 0; day < 7; day++)
        {
            DishOption[]? best = null;
            decimal bestPortion = PortionStep;
            var bestOnTarget = false;
            var bestReuse = int.MaxValue;
            var bestRepeatsPrevious = true;
            decimal bestScore = decimal.MaxValue;
            DishOption[]? cheapest = null;
            decimal cheapestCost = decimal.MaxValue;
            foreach (var breakfast in Rotate(groups["Sang"], day))
            foreach (var lunch in Rotate(groups["Trua"], day))
            foreach (var dinner in Rotate(groups["Toi"], day))
            {
                var candidate = new[] { breakfast, lunch, dinner };
                var baseCost = candidate.Sum(x => x.CostVnd);
                if (baseCost < cheapestCost)
                {
                    cheapest = candidate;
                    cheapestCost = baseCost;
                }
                var reuse = candidate.Sum(x => used.GetValueOrDefault(x.Id));
                var repeatsPrevious = days.Count > 0 && candidate.Select(x => x.Id)
                    .SequenceEqual(days[^1].Meals.Select(x => x.Id));
                var baseKcal = candidate.Sum(x => x.Kcal);
                var baseProtein = candidate.Sum(x => x.ProteinG);
                for (var portion = PortionStep; portion <= MaxPortion; portion += PortionStep)
                {
                    var cost = baseCost * portion;
                    if (cost > budgetPerDayVnd) continue;
                    var kcal = baseKcal * portion;
                    var protein = baseProtein * portion;
                    var score = Math.Abs(kcal - kcalTarget) + Math.Max(0, proteinTarget - protein) * 20m - protein / Math.Max(1m, cost);
                    var onTarget = Math.Abs(kcal - kcalTarget) <= kcalTarget * 0.1m;
                    var isBetter = onTarget != bestOnTarget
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
                        bestOnTarget = onTarget;
                        bestReuse = reuse;
                        bestRepeatsPrevious = repeatsPrevious;
                        bestScore = score;
                    }
                }
            }
            if (best is null)
            {
                best = cheapest!;
                bestPortion = PortionStep;
                minimumPortionExceedsBudget = true;
            }
            var desiredPortion = ClosestPortion(best.Sum(x => x.Kcal), kcalTarget);
            if (bestPortion < desiredPortion && best.Sum(x => x.CostVnd) * desiredPortion > budgetPerDayVnd)
                portionReducedForBudget = true;
            best = best.Select(x => x with { Portion = bestPortion }).ToArray();
            days.Add(new(best));
            foreach (var dish in best) used[dish.Id] = used.GetValueOrDefault(dish.Id) + 1;
        }
        var minBudget = MinimumBudget(groups, proteinTarget);
        var notes = new List<string>();
        if (budgetPerDayVnd < minBudget) notes.Add($"Ngân sách tối thiểu để đạt đạm mục tiêu: {minBudget:0} đ/ngày");
        if (portionReducedForBudget) notes.Add("Đã giảm khẩu phần để tổng chi mỗi ngày không vượt ngân sách.");
        if (minimumPortionExceedsBudget) notes.Add("Ngân sách thấp hơn chi phí của khẩu phần tối thiểu 0,5 phần.");
        return new(days, minBudget, notes);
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

    private static IEnumerable<DishOption> Rotate(DishOption[] dishes, int day) => dishes.Length >= 7
        ? new[] { dishes[day % dishes.Length] } : dishes.OrderBy(x => (Array.IndexOf(dishes, x) - day % dishes.Length + dishes.Length) % dishes.Length);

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
            alerts.Add(new(t.Code, t.Level, $"Vượt ngưỡng {t.Value} {t.Unit}", t.Source));
        }
        return alerts;
    }
}

public sealed record WeeklyPriceItem(decimal DailyUnitPriceVnd, decimal WeeklyPackPriceVnd);
public static class BudgetMath
{
    public static decimal WeeklySavings(IEnumerable<WeeklyPriceItem> items) => items.Sum(i => Math.Max(0, i.DailyUnitPriceVnd * 7m - i.WeeklyPackPriceVnd));
}
