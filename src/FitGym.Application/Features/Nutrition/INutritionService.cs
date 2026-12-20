using FitGym.Application.Common;
using FitGym.Application.Features.Nutrition;

namespace FitGym.Application.Features.Nutrition;

public sealed record NutritionProfileUpdate(string Goal, decimal ActivityFactor, decimal DailyBudgetVnd,
    bool KidneyDisease = false, bool Pregnant = false, bool Breastfeeding = false, bool OtherCondition = false);
public sealed record NutritionProfileDto(bool Enabled, string? Goal, decimal? ActivityFactor, decimal? DailyBudgetVnd,
    bool KidneyDisease, bool Pregnant, bool Breastfeeding, bool OtherCondition, NutritionResult? Targets,
    string? Recommendation, IReadOnlyList<BudgetTier> BudgetTiers);
public sealed record NutritionMealDto(int Id, DateTime Date, string Meal, string Dish, decimal Kcal,
    decimal ProteinG, decimal CostVnd, decimal Portion, string Status);
public sealed record NutritionWeekDto(DateTime Start, IReadOnlyList<NutritionMealDto> Meals,
    decimal MinBudgetPerDayVnd, IReadOnlyList<string> Notes);
public sealed record NutritionPriceDto(int FoodId, string FoodName, decimal? PriceVnd, decimal? PackageWeightGram,
    DateTime? RecordedAt, string? Seller, bool MemberOverride, bool SampleData, string? SourceUrl);
public sealed record NutritionPriceUpdate(int FoodId, decimal PriceVnd, decimal PackageWeightGram);
public sealed record NutritionWarningDto(DateTime? Date, SafetyAlert Alert);

public interface INutritionService
{
    Task<NutritionProfileDto> GetProfileAsync(int memberId, CancellationToken cancellationToken = default);
    Task<OperationResult<NutritionProfileDto>> SaveProfileAsync(int memberId, NutritionProfileUpdate request,
        CancellationToken cancellationToken = default);
    Task<NutritionWeekDto> GetWeekAsync(int memberId, DateTime start, CancellationToken cancellationToken = default);
    Task<OperationResult<NutritionWeekDto>> CreateWeekAsync(int memberId, DateTime start, CancellationToken cancellationToken = default);
    Task<OperationResult> UpdateMealAsync(int memberId, int mealId, string status, CancellationToken cancellationToken = default);
    Task<IReadOnlyList<NutritionPriceDto>> GetPricesAsync(int memberId, CancellationToken cancellationToken = default);
    Task<OperationResult> SavePriceAsync(int memberId, NutritionPriceUpdate request, CancellationToken cancellationToken = default);
    Task<IReadOnlyList<NutritionWarningDto>> WarningsAsync(int memberId, DateTime start, CancellationToken cancellationToken = default);
}
