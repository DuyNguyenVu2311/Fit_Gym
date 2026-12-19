using FitGym.Application.Common;

namespace FitGym.Application.Features.Training;

/// Hard sets per muscle group (warm-ups excluded): a primary muscle counts 1 per set, a secondary one THAM_SO_HE_THONG.HE_SO_HIEP_GIAN_TIEP.
public sealed record MuscleWeekSets(string Group, decimal ThisWeek, decimal LastWeek);
/// Reps one AI rule flagged in a week (KET_QUA_PHAN_TICH_AI.NgayPhanTich, UTC+7 week starting Monday).
public sealed record AiFaultWeek(DateTime WeekStart, string Code, string Name, int Reps);
/// A body-weight entry and its smoothed trend.
public sealed record WeightPoint(DateTime Date, decimal Kg, decimal TrendKg);
/// Member's own answers (hội viên tự khai).
public sealed record RecoveryCheckIn(
    DateTime Date,
    decimal SleepHours,
    int Energy,
    int Soreness,
    string Health = ProgressRules.HealthHealthy,
    int Mood = 3,
    decimal? WeightKg = null,
    IReadOnlyList<MuscleSorenessItem>? MuscleSoreness = null);
public sealed record RecoveryAdvice(bool ReduceLoad, string Message, bool ShouldRest, IReadOnlyList<string> AffectedGroups)
{
    public RecoveryAdvice(bool reduceLoad, string message) : this(reduceLoad, message, false, []) { }
}
public sealed record MemberSettings(TimeOnly ReminderTime, bool ReminderOn, bool NutritionOn, DateTime? DeferredCheckInDate = null);

public interface IProgressService
{
    Task<IReadOnlyList<MuscleWeekSets>> MuscleSetsAsync(int memberId, DateTime today, CancellationToken cancellationToken = default);
    Task<IReadOnlyList<AiFaultWeek>> AiFaultWeeksAsync(int memberId, DateTime today, int weeks, CancellationToken cancellationToken = default);
    Task<IReadOnlyList<WeightPoint>> WeightTrendAsync(int memberId, CancellationToken cancellationToken = default);
    Task<RecoveryCheckIn?> RecoveryAsync(int memberId, DateTime date, CancellationToken cancellationToken = default);
    Task<OperationResult<RecoveryAdvice>> SaveRecoveryAsync(int memberId, DateTime date, decimal sleepHours, int energy, int soreness, CancellationToken cancellationToken = default);
    Task<DailyCheckInState> DailyCheckInTodayAsync(int memberId, DateTime today, CancellationToken cancellationToken = default);
    Task<OperationResult> DeferDailyCheckInAsync(int memberId, DateTime today, CancellationToken cancellationToken = default);
    Task<OperationResult<RecoveryAdvice>> SaveDailyCheckInAsync(int memberId, DateTime date, DailyCheckInInput input, CancellationToken cancellationToken = default);
    Task<SevenDayComparison> SevenDayComparisonAsync(int memberId, DateTime today, CancellationToken cancellationToken = default);
    Task<PlanAdherenceSummary> PlanAdherenceAsync(int memberId, DateTime today, CancellationToken cancellationToken = default);
    Task<IReadOnlyList<MuscleRecoveryItem>> MuscleRecoveryAsync(int memberId, DateTime today, DateTime nowUtc, IWorkoutLogService workoutLog, CancellationToken cancellationToken = default);
    Task<MemberSettings> SettingsAsync(int memberId, CancellationToken cancellationToken = default);
    Task<OperationResult> SaveSettingsAsync(int memberId, MemberSettings settings, CancellationToken cancellationToken = default);
}
