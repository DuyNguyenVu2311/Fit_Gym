using FitGym.Application.Common;
using FitGym.Application.Models;

namespace FitGym.Application.Features.Training;

public static class PlanStatuses
{
    public const string Suggested = "DeXuat";
    public const string Active = "DangApDung";
    public const string Ended = "DaKetThuc";
}

public static class SessionStatuses
{
    public const string Scheduled = "DaLenLich";
    public const string Completed = "HoanThanh";
}

public sealed record PlanExercise(int Id, int ExerciseId, string Name, string MuscleGroup, int Weekday, int Order, int Sets, int Reps, int RestSeconds, int? Seconds);
public sealed record TrainingPlan(int Id, int MemberId, string MemberName, string Title, DateTime Start, DateTime End, string Status, string? Conditions, IReadOnlyList<PlanExercise> Exercises);
/// LoggedSets counts the sets already saved, so a started but unfinished session can be shown as in progress.
public sealed record TrainingSession(int Id, int PlanId, DateTime Date, int DurationMinutes, string Status, string? Note, int LoggedSets = 0);
public sealed record PlanExerciseEdit(int Id, int ExerciseId, int Weekday, int Order, int Sets, int Reps, int RestSeconds, int? Seconds = null);

public interface IPlanSuggestionService
{
    Task<OperationResult<int>> SuggestAsync(int memberId, DateTime start, DateTime end, CancellationToken cancellationToken = default);
    Task<TrainingPlan?> GetAsync(int id, CancellationToken cancellationToken = default);
    Task<TrainingPlan?> GetCurrentAsync(int memberId, DateTime today, CancellationToken cancellationToken = default);
    Task<IReadOnlyList<TrainingPlan>> ListAsync(int memberId, CancellationToken cancellationToken = default);
    Task<OperationResult> EditAsync(int id, IReadOnlyList<PlanExerciseEdit> exercises, CancellationToken cancellationToken = default);
    // Member applies their own suggestion; no staff approval (decision 29/11/2026).
    Task<OperationResult> ApplyAsync(int memberId, int id, CancellationToken cancellationToken = default);
    Task<IReadOnlyList<TrainingSession>> SessionsAsync(int memberId, DateTime from, DateTime to, CancellationToken cancellationToken = default);
    Task<TrainingSession?> GetSessionAsync(int memberId, int sessionId, CancellationToken cancellationToken = default);
    Task<OperationResult> CompleteAsync(int memberId, int sessionId, CancellationToken cancellationToken = default);
}

// Starting values, not yet confirmed by a coach; change them here only.
public static class PlanRuleSettings
{
    public const int MaxPerGroup = 2;
    public static int ExercisesFor(int minutes) => minutes <= 30 ? 3 : minutes <= 45 ? 4 : minutes <= 60 ? 5 : 6;
    public static (int Sets, int Reps, int RestSeconds) ForGoal(string goal) => goal switch
    {
        "Tăng cơ" => (3, 10, 90),
        "Giảm mỡ" => (3, 12, 45),
        "Tăng sức bền" => (2, 15, 30),
        _ => (3, 10, 60)
    };
    public static int TimedSeconds(bool beginner) => beginner ? 30 : 45;
}

public static class PlanSuggestionRules
{
    // Monday=1 ... Sunday=7. Pure and stable for a given profile and exercise list.
    // Profile DungCu: comma-separated equipment codes, "" = bodyweight only, null = no filter.
    public static IReadOnlyList<PlanExerciseEdit> Build(HoSoTapLuyen profile, IReadOnlyList<BaiTap> library)
    {
        if (profile.SoNgayTuan is < 1 or > 7 || profile.SoPhutBuoi < 15) return [];
        const StringSplitOptions split = StringSplitOptions.TrimEntries | StringSplitOptions.RemoveEmptyEntries;
        var owned = profile.DungCu?.Split(',', split).ToHashSet(StringComparer.OrdinalIgnoreCase);
        var preferred = (profile.NhomCoUuTien ?? string.Empty).Split(',', split).ToHashSet(StringComparer.Ordinal);
        var pool = library.Where(x => owned is null || x.DungCu is null || owned.Contains(x.DungCu))
            .OrderBy(x => x.TenBaiTap, StringComparer.Ordinal).ThenBy(x => x.MaBaiTap).ToList();
        if (pool.Count == 0) return [];
        var days = Enumerable.Range(0, profile.SoNgayTuan).Select(i => 1 + i * 7 / profile.SoNgayTuan).Distinct().ToArray();
        var beginner = profile.TrinhDo.Contains("mới", StringComparison.OrdinalIgnoreCase);
        var (sets, reps, rest) = PlanRuleSettings.ForGoal(profile.MucTieu);
        if (beginner) sets = Math.Max(1, sets - 1);
        var perDay = Math.Min(pool.Count, PlanRuleSettings.ExercisesFor(profile.SoPhutBuoi));
        var result = new List<PlanExerciseEdit>();
        for (var dayIndex = 0; dayIndex < days.Length; dayIndex++)
        {
            // Rotate the pool per day for variety; preferred groups are picked first, then main lifts.
            var shift = dayIndex * perDay % pool.Count;
            var ranked = pool.Select((x, i) => (Exercise: x, Rank: (i - shift + pool.Count) % pool.Count))
                .OrderByDescending(t => preferred.Contains(t.Exercise.NhomCoChinh))
                .ThenByDescending(t => t.Exercise.LaBaiChinh).ThenBy(t => t.Rank).Select(t => t.Exercise);
            var picked = new List<BaiTap>();
            foreach (var x in ranked)
            {
                if (picked.Count == perDay) break;
                if (picked.Count(p => p.NhomCoChinh == x.NhomCoChinh) < PlanRuleSettings.MaxPerGroup) picked.Add(x);
            }
            var order = 0;
            foreach (var x in picked.OrderByDescending(x => x.LaBaiChinh))
            {
                var timed = x.LoaiDoLuong == "ThoiGian";
                // Timed rows keep SoLan = 1 so the existing CHI_TIET_KE_HOACH check still holds.
                result.Add(new PlanExerciseEdit(0, x.MaBaiTap, days[dayIndex], ++order, sets, timed ? 1 : reps, rest,
                    timed ? PlanRuleSettings.TimedSeconds(beginner) : null));
            }
        }
        return result;
    }
}
