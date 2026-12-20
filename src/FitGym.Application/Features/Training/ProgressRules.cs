// Progress and daily check-in rules (swarm 19, W2).
using System.Globalization;

namespace FitGym.Application.Features.Training;

public sealed record MetricComparison(
    decimal? Current,
    decimal? Previous,
    decimal? Delta,
    decimal? PercentChange,
    bool HasEnoughData,
    string Label);

public sealed record SevenDayComparison(
    DateTime CurrentFrom,
    DateTime CurrentTo,
    DateTime PreviousFrom,
    DateTime PreviousTo,
    MetricComparison Sessions,
    MetricComparison VolumeKg,
    MetricComparison WeightKg);

public sealed record PlanAdherenceWeek(
    DateTime WeekStart,
    int Planned,
    int Completed,
    decimal? Percent,
    bool SkippedDueToFreeze);

public sealed record PlanAdherenceSummary(
    bool HasActivePlan,
    string? PlanName,
    decimal? OverallPercent,
    int CompletedSessions,
    int PlannedSessions,
    bool CanLapKeHoachMoi,
    IReadOnlyList<PlanAdherenceWeek> Weeks);

public sealed record MuscleSorenessItem(string Group, int Level);

public sealed record DailyCheckInInput(
    decimal SleepHours,
    int Energy,
    int Soreness,
    string Health = ProgressRules.HealthHealthy,
    int Mood = 3,
    decimal? WeightKg = null,
    IReadOnlyList<MuscleSorenessItem>? MuscleSoreness = null);

public sealed record DailyCheckInState(
    DateTime Date,
    bool CheckedIn,
    bool DeferredToday,
    bool ShouldPrompt,
    RecoveryCheckIn? CheckIn,
    RecoveryAdvice? Advice);

public sealed record MuscleRecoveryItem(
    string Group,
    int Sets,
    DateTime? LastTrainedUtc,
    string State,
    bool SecondaryOnly,
    int? SorenessLevel,
    bool ShouldRest);

/// <summary>
/// Pure business rules for 7-day rolling comparison, plan adherence and daily recovery advice.
/// Thresholds below are project conventions (quy ước dự án), centralized as named constants.
/// </summary>
public static class ProgressRules
{
    /// <summary>Project convention: sleep under 6 hours triggers a lighter-session recommendation.</summary>
    public const decimal ShortSleepHoursThreshold = 6m;

    /// <summary>Project convention: soreness >= 4/5 triggers rest or load reduction for affected groups.</summary>
    public const int HighSorenessThreshold = 4;

    /// <summary>Project convention: completed sessions under 50% of planned sessions marks a low-adherence week.</summary>
    public const decimal LowAdherencePercentThreshold = 50m;

    /// <summary>Project convention: two consecutive ended non-frozen weeks below 50% set CanLapKeHoachMoi.</summary>
    public const int ConsecutiveLowWeeksForReplan = 2;

    public const string HealthHealthy = "Khoe";
    public const string HealthTired = "Met";
    public const string HealthSick = "Om";
    public static readonly string[] ValidHealthStates = [HealthHealthy, HealthTired, HealthSick];

    public const string InsufficientDataLabel = "Chưa đủ dữ liệu";

    public static DateTime WeekStart(DateTime day) => day.Date.AddDays(-(((int)day.DayOfWeek + 6) % 7));

    public static MetricComparison CompareMetric(decimal? current, decimal? previous, bool requirePositiveSides = true)
    {
        if (current is null || previous is null)
            return new MetricComparison(current, previous, null, null, false, InsufficientDataLabel);
        if (requirePositiveSides && (current <= 0m || previous <= 0m))
            return new MetricComparison(current, previous, current - previous, null, false, InsufficientDataLabel);
        if (previous == 0m)
            return new MetricComparison(current, previous, current - previous, null, false, InsufficientDataLabel);

        var delta = Math.Round(current.Value - previous.Value, 2, MidpointRounding.AwayFromZero);
        var pct = Math.Round((current.Value - previous.Value) * 100m / previous.Value, 1, MidpointRounding.AwayFromZero);
        var sign = pct > 0m ? "+" : "";
        return new MetricComparison(current, previous, delta, pct, true,
            $"{sign}{pct.ToString("0.0", CultureInfo.GetCultureInfo("vi-VN"))}%");
    }

    /// <summary>
    /// Compares rolling 7 days [today-6 .. today] against the previous 7 days [today-13 .. today-7].
    /// Missing data on either side returns "Chưa đủ dữ liệu" instead of 0%.
    /// </summary>
    public static SevenDayComparison CompareSevenDays(
        DateTime today,
        IEnumerable<DateTime> completedSessionDates,
        IEnumerable<(DateTime Date, decimal VolumeKg)> setVolumes,
        IEnumerable<(DateTime Date, decimal WeightKg)> weights)
    {
        var curTo = today.Date;
        var curFrom = curTo.AddDays(-6);
        var prevTo = curFrom.AddDays(-1);
        var prevFrom = prevTo.AddDays(-6);

        var sessionsList = completedSessionDates.Select(x => x.Date).ToList();
        var curSessions = sessionsList.Count(d => d >= curFrom && d <= curTo);
        var prevSessions = sessionsList.Count(d => d >= prevFrom && d <= prevTo);

        var volumesList = setVolumes.Select(x => (Date: x.Date.Date, x.VolumeKg)).ToList();
        var curVolume = volumesList.Where(x => x.Date >= curFrom && x.Date <= curTo).Sum(x => x.VolumeKg);
        var prevVolume = volumesList.Where(x => x.Date >= prevFrom && x.Date <= prevTo).Sum(x => x.VolumeKg);

        var weightsList = weights.Select(x => (Date: x.Date.Date, x.WeightKg)).OrderBy(x => x.Date).ToList();
        decimal? curWeight = weightsList.Where(x => x.Date >= curFrom && x.Date <= curTo).Select(x => (decimal?)x.WeightKg).LastOrDefault();
        decimal? prevWeight = weightsList.Where(x => x.Date >= prevFrom && x.Date <= prevTo).Select(x => (decimal?)x.WeightKg).LastOrDefault();

        return new SevenDayComparison(
            curFrom, curTo, prevFrom, prevTo,
            CompareMetric(curSessions, prevSessions, requirePositiveSides: true),
            CompareMetric(curVolume, prevVolume, requirePositiveSides: true),
            CompareMetric(curWeight, prevWeight, requirePositiveSides: true));
    }

    /// <summary>
    /// Evaluates plan adherence across completed Monday–Sunday weeks only.
    /// Weeks overlapping any approved freeze are excluded from totals and from the consecutive low-week check.
    /// </summary>
    public static PlanAdherenceSummary EvaluateAdherence(
        string? planName,
        DateTime today,
        IEnumerable<(DateTime Date, bool Completed)> planSessions,
        IEnumerable<(DateTime Start, DateTime End)> approvedFreezes)
    {
        if (string.IsNullOrWhiteSpace(planName))
            return new PlanAdherenceSummary(false, null, null, 0, 0, false, []);

        var currentWeekStart = WeekStart(today);
        var freezes = approvedFreezes.Select(x => (Start: x.Start.Date, End: x.End.Date)).ToList();

        var endedWeeks = planSessions
            .GroupBy(x => WeekStart(x.Date))
            .Where(g => g.Key < currentWeekStart)
            .OrderBy(g => g.Key)
            .Select(g =>
            {
                var start = g.Key;
                var end = start.AddDays(6);
                var skipped = freezes.Any(f => f.Start <= end && f.End >= start);
                var planned = g.Count();
                var completed = g.Count(x => x.Completed);
                decimal? pct = planned > 0 ? Math.Round(completed * 100m / planned, 1, MidpointRounding.AwayFromZero) : null;
                return new PlanAdherenceWeek(start, planned, completed, pct, skipped);
            })
            .ToList();

        var counted = endedWeeks.Where(w => !w.SkippedDueToFreeze && w.Planned > 0).ToList();
        var totalPlanned = counted.Sum(w => w.Planned);
        var totalCompleted = counted.Sum(w => w.Completed);
        decimal? overall = totalPlanned > 0
            ? Math.Round(totalCompleted * 100m / totalPlanned, 1, MidpointRounding.AwayFromZero)
            : null;

        var needsReplan = counted.Count >= ConsecutiveLowWeeksForReplan &&
            counted.TakeLast(ConsecutiveLowWeeksForReplan)
                .All(w => w.Completed * 100m < w.Planned * LowAdherencePercentThreshold);

        return new PlanAdherenceSummary(true, planName, overall, totalCompleted, totalPlanned, needsReplan, endedWeeks);
    }

    public static RecoveryAdvice EvaluateAdvice(
        decimal sleepHours,
        string health,
        int soreness,
        IReadOnlyList<MuscleSorenessItem>? muscleSoreness,
        decimal shortSleepThreshold = ShortSleepHoursThreshold,
        int highSorenessThreshold = HighSorenessThreshold)
    {
        var affected = (muscleSoreness ?? [])
            .Where(x => x.Level >= highSorenessThreshold)
            .Select(x => x.Group)
            .Distinct(StringComparer.Ordinal)
            .ToList();
        var isSick = string.Equals(health, HealthSick, StringComparison.Ordinal);
        var shortSleep = sleepHours < shortSleepThreshold;
        var highSoreness = soreness >= highSorenessThreshold || affected.Count > 0;

        if (isSick)
            return new RecoveryAdvice(true, "Đang ốm, hôm nay nên nghỉ ngơi để hồi phục.", true, affected);
        if (shortSleep && affected.Count > 0)
            return new RecoveryAdvice(true, $"Ngủ ít và đau cơ cao ở {string.Join(", ", affected)}: nên nghỉ hoặc giảm tải các nhóm này.", false, affected);
        if (affected.Count > 0)
            return new RecoveryAdvice(true, $"Đau cơ cao ở {string.Join(", ", affected)}: nên nghỉ hoặc giảm tải các nhóm này.", false, affected);
        if (shortSleep || highSoreness)
            return new RecoveryAdvice(true, "Hôm nay nên tập nhẹ hơn: bớt một hiệp mỗi bài hoặc giảm mức tạ.", false, affected);
        return new RecoveryAdvice(false, "Hồi phục ổn, tập theo kế hoạch.", false, []);
    }

    public static IReadOnlyList<MuscleRecoveryItem> CombineMuscleRecovery(
        IReadOnlyList<MuscleActivity> activities,
        IReadOnlyList<MuscleSorenessItem>? todaySoreness,
        int highSorenessThreshold = HighSorenessThreshold)
    {
        var byGroup = activities.ToDictionary(x => x.Group, StringComparer.Ordinal);
        var soreByGroup = (todaySoreness ?? []).ToDictionary(x => x.Group, x => x.Level, StringComparer.Ordinal);

        return MuscleGroups.All.Select(group =>
        {
            var act = byGroup.TryGetValue(group, out var found)
                ? found
                : new MuscleActivity(group, 0, null, "ChuaTap", false);
            int? level = soreByGroup.TryGetValue(group, out var lvl) ? lvl : null;
            var shouldRest = level >= highSorenessThreshold;
            var state = shouldRest
                ? "VuaTap"
                : level == 3 && act.State is "SanSang" or "ChuaTap"
                    ? "DangHoiPhuc"
                    : act.State;
            return new MuscleRecoveryItem(group, act.Sets, act.LastTrainedUtc, state, act.SecondaryOnly, level, shouldRest);
        }).ToList();
    }
}

