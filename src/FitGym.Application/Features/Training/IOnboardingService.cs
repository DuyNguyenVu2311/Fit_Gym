using FitGym.Application.Common;

namespace FitGym.Application.Features.Training;

public static class EquipmentCodes
{
    public static readonly string[] All = ["Dumbbell", "Barbell", "Machine", "Cable", "PullUpBar"];
}

public static class OnboardingOptions
{
    public static readonly string[] Genders = ["Nam", "Nữ", "Khác"];
    public static readonly string[] Levels = ["Mới bắt đầu", "Trung bình", "Nâng cao"];
    public static readonly string[] Goals = ["Giảm mỡ", "Tăng cơ", "Tăng sức bền", "Duy trì thể lực"];
    public static readonly string[] Places = ["PhongGym", "TaiNha"];
}

/// Estimated daily energy use (kcal): Mifflin-St Jeor BMR × activity factor from training days.
/// Reference estimate only, not dietary advice.
public static class Tdee
{
    public static int? Estimate(string? gender, int? age, decimal? heightCm, decimal? weightKg, int? daysPerWeek)
    {
        decimal? sexTerm = gender switch { "Nam" => 5m, "Nữ" => -161m, _ => null };
        if (sexTerm is null || age is null || heightCm is null || weightKg is null || daysPerWeek is null) return null;
        var bmr = 10m * weightKg.Value + 6.25m * heightCm.Value - 5m * age.Value + sexTerm.Value;
        var factor = daysPerWeek <= 2 ? 1.375m : daysPerWeek <= 5 ? 1.55m : 1.725m;
        return (int)Math.Round(bmr * factor, MidpointRounding.AwayFromZero);
    }
}

/// Missing holds keys of unanswered required questions:
/// gender, birthYear, height, weight, level, place, equipment, goal, schedule.
public sealed record OnboardingProfile(
    bool HasProfile,
    string? Gender,
    int? BirthYear,
    decimal? HeightCm,
    decimal? WeightKg,
    string? Level,
    string? Place,
    IReadOnlyList<string>? Equipment,
    string? Goal,
    IReadOnlyList<string> FocusGroups,
    int? DaysPerWeek,
    int? MinutesPerSession,
    string? Conditions,
    decimal? TargetWeightKg,
    int? Tdee,
    IReadOnlyList<string> Missing);

/// Partial update: null keeps the stored answer. An empty Equipment list means bodyweight only;
/// an empty Conditions string clears it.
public sealed record OnboardingUpdate(
    string? Gender = null,
    int? BirthYear = null,
    decimal? HeightCm = null,
    decimal? WeightKg = null,
    string? Level = null,
    string? Place = null,
    IReadOnlyList<string>? Equipment = null,
    string? Goal = null,
    IReadOnlyList<string>? FocusGroups = null,
    int? DaysPerWeek = null,
    int? MinutesPerSession = null,
    string? Conditions = null,
    decimal? TargetWeightKg = null);

public sealed record BodyMetric(DateTime Date, decimal HeightCm, decimal WeightKg);

public interface IOnboardingService
{
    Task<OnboardingProfile> GetAsync(int memberId, DateTime today, CancellationToken cancellationToken = default);
    Task<OperationResult> SaveAsync(int memberId, OnboardingUpdate update, DateTime today, CancellationToken cancellationToken = default);
    Task<IReadOnlyList<BodyMetric>> ListMetricsAsync(int memberId, CancellationToken cancellationToken = default);
    Task<OperationResult> AddMetricAsync(int memberId, decimal heightCm, decimal weightKg, DateTime date, CancellationToken cancellationToken = default);
}
