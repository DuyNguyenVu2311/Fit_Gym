using FitGym.Application.Common;
using FitGym.Application.Features.Nutrition;

namespace FitGym.Application.Features.Nutrition;

public sealed record NutritionProfileUpdate(string Goal, decimal ActivityFactor, decimal DailyBudgetVnd,
    bool KidneyDisease = false, bool Pregnant = false, bool Breastfeeding = false, bool OtherCondition = false);
public sealed record NutritionProfileDto(bool Enabled, string? Goal, decimal? ActivityFactor, decimal? DailyBudgetVnd,
    bool KidneyDisease, bool Pregnant, bool Breastfeeding, bool OtherCondition, NutritionResult? Targets,
    string? Recommendation, IReadOnlyList<BudgetTier> BudgetTiers);
public sealed record NutritionIngredientDto(int FoodId, string FoodName, decimal Grams, decimal Kcal,
    decimal ProteinG, decimal CarbG, decimal FatG, decimal FiberG, decimal PotassiumMg, decimal CostVnd);
public sealed record NutritionMealDto(int Id, DateTime Date, string Meal, string Dish, decimal Kcal,
    decimal ProteinG, decimal CostVnd, decimal Portion, string Status,
    decimal CarbG = 0, decimal FatG = 0, decimal FiberG = 0, decimal PotassiumMg = 0,
    IReadOnlyList<NutritionIngredientDto>? Ingredients = null);
public sealed record NutritionDaySummaryDto(DateTime Date, decimal TotalKcal, decimal TotalProteinG,
    decimal TotalCarbG, decimal TotalFatG, decimal TotalFiberG, decimal TotalPotassiumMg,
    decimal TotalCostVnd, decimal DailyBudgetVnd, decimal BudgetOverrunVnd, decimal BudgetOverrunPercent,
    string? BudgetOverrunReason, IReadOnlyList<NutritionIngredientDto> Ingredients);
public sealed record NutritionWeekDto(DateTime Start, IReadOnlyList<NutritionMealDto> Meals,
    decimal MinBudgetPerDayVnd, IReadOnlyList<string> Notes,
    IReadOnlyList<NutritionDaySummaryDto>? DailySummaries = null, IReadOnlyList<int>? BoughtFoodIds = null);
public sealed record NutritionPriceDto(int FoodId, string FoodName, decimal? PriceVnd, decimal? PackageWeightGram,
    DateTime? RecordedAt, string? Seller, bool MemberOverride, bool SampleData, string? SourceUrl,
    string Category = "ThitCa", decimal KcalPer100G = 0, decimal ProteinPer100G = 0,
    decimal CarbPer100G = 0, decimal FatPer100G = 0, decimal FiberPer100G = 0, decimal PotassiumPer100G = 0);
public sealed record NutritionPriceUpdate(int FoodId, decimal PriceVnd, decimal PackageWeightGram);
public sealed record NutritionWarningDto(DateTime? Date, SafetyAlert Alert);
public sealed record NutritionDishOptionDto(int DishId, string Name, string Meal, decimal Kcal,
    decimal ProteinG, decimal CarbG, decimal FatG, decimal CostVnd);

public interface INutritionService
{
    Task<NutritionProfileDto> GetProfileAsync(int memberId, CancellationToken cancellationToken = default);
    Task<OperationResult<NutritionProfileDto>> SaveProfileAsync(int memberId, NutritionProfileUpdate request,
        CancellationToken cancellationToken = default);
    Task<NutritionWeekDto> GetWeekAsync(int memberId, DateTime start, CancellationToken cancellationToken = default);
    Task<OperationResult<NutritionWeekDto>> CreateWeekAsync(int memberId, DateTime start, CancellationToken cancellationToken = default);
    Task<OperationResult> UpdateMealAsync(int memberId, int mealId, string status, CancellationToken cancellationToken = default);
    Task<IReadOnlyList<NutritionDishOptionDto>> GetAlternativeDishesAsync(int memberId, string meal, CancellationToken cancellationToken = default);
    Task<OperationResult> SwapMealDishAsync(int memberId, int mealId, int dishId, CancellationToken cancellationToken = default);
    Task<OperationResult> SetFoodBoughtAsync(int memberId, DateTime weekStart, int foodId, bool bought, CancellationToken cancellationToken = default);
    Task<IReadOnlyList<NutritionPriceDto>> GetPricesAsync(int memberId, CancellationToken cancellationToken = default);
    Task<OperationResult> SavePriceAsync(int memberId, NutritionPriceUpdate request, CancellationToken cancellationToken = default);
    Task<IReadOnlyList<NutritionWarningDto>> WarningsAsync(int memberId, DateTime start, CancellationToken cancellationToken = default);
}
