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
public sealed record TrainingSession(int Id, int PlanId, DateTime Date, int DurationMinutes, string Status, string? Note);
public sealed record PlanExerciseEdit(int Id, int ExerciseId, int Weekday, int Order, int Sets, int Reps, int RestSeconds);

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

public static class PlanSuggestionRules
{
    // Monday=1 ... Sunday=7. Pure and stable for a given profile and exercise list.
    public static IReadOnlyList<PlanExerciseEdit> Build(HoSoTapLuyen profile, IReadOnlyList<BaiTap> library)
    {
        if (profile.SoNgayTuan is < 1 or > 7 || profile.SoPhutBuoi < 15 || library.Count == 0) return [];
        var days = Enumerable.Range(0, profile.SoNgayTuan)
            .Select(i => 1 + i * 7 / profile.SoNgayTuan).Distinct().ToArray();
        var groups = library.OrderBy(x => x.NhomCoChinh, StringComparer.Ordinal)
            .ThenBy(x => x.TenBaiTap, StringComparer.Ordinal).ThenBy(x => x.MaBaiTap).ToList();
        var selectedGroups = groups.Select(x => x.NhomCoChinh).Distinct(StringComparer.Ordinal).ToArray();
        var sets = profile.TrinhDo.Contains("mới", StringComparison.OrdinalIgnoreCase) ? 2 : 3;
        var reps = profile.MucTieu.Contains("sức mạnh", StringComparison.OrdinalIgnoreCase) ? 8 : 12;
        var rest = reps == 8 ? 90 : 60;
        var exercisesPerDay = Math.Max(1, Math.Min(groups.Count, profile.SoPhutBuoi / 12));
        var result = new List<PlanExerciseEdit>();
        for (var dayIndex = 0; dayIndex < days.Length; dayIndex++)
        {
            var group = selectedGroups[dayIndex % selectedGroups.Length];
            var pool = groups.Where(x => x.NhomCoChinh == group).Concat(groups.Where(x => x.NhomCoChinh != group)).ToList();
            for (var order = 0; order < exercisesPerDay; order++)
                result.Add(new PlanExerciseEdit(0, pool[(dayIndex + order) % pool.Count].MaBaiTap, days[dayIndex], order + 1, sets, reps, rest));
        }
        return result;
    }
}
