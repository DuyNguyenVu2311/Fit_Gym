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

// Sources: ACSM position stand "Progression models in resistance training for healthy adults" (2009) and
// Garber et al., ACSM position stand on exercise quantity and quality (2011). Not yet confirmed by a coach; change them here only.
public static class PlanRuleSettings
{
    public const int MaxPerGroup = 2;
    /// More than six days leaves no full rest day, so a 7-day profile gets the 6-day split.
    public const int MaxDays = 6;
    public static int ExercisesFor(int minutes) => minutes <= 30 ? 3 : minutes <= 45 ? 4 : minutes <= 60 ? 5 : 6;
    /// Multi-joint main lifts: heavier, fewer reps, longer rest; single-joint accessories: more reps, shorter rest.
    public static (int Sets, int Reps, int RestSeconds) ForGoal(string goal, bool mainLift) => (goal, mainLift) switch
    {
        ("Tăng cơ", true) => (3, 8, 120),
        ("Tăng cơ", false) => (3, 12, 75),
        ("Giảm mỡ", true) => (3, 10, 60),
        ("Giảm mỡ", false) => (3, 12, 45),
        ("Tăng sức bền", _) => (2, 15, 30),
        (_, true) => (2, 10, 90),
        _ => (2, 12, 60)
    };
    public static int TimedSeconds(bool beginner) => beginner ? 30 : 45;
}

public static class PlanSuggestionRules
{
    // Day templates: muscle-group slots, most important first. A group repeated in a template gets a second exercise.
    static readonly string[] FullBody = ["Đùi trước", "Ngực", "Lưng", "Đùi sau", "Vai", "Bụng", "Mông", "Tay sau", "Tay trước", "Bắp chân"];
    static readonly string[] Upper = ["Ngực", "Lưng", "Vai", "Lưng", "Tay trước", "Tay sau"];
    static readonly string[] Lower = ["Đùi trước", "Đùi sau", "Mông", "Bắp chân", "Bụng", "Đùi trước"];
    static readonly string[] Push = ["Ngực", "Vai", "Ngực", "Tay sau", "Vai", "Tay sau"];
    // No core or shoulder slot: either would land the day before or after another day that trains it (48 h rule).
    static readonly string[] Pull = ["Lưng", "Lưng", "Tay trước", "Tay trước"];

    /// Split by training days: total body for 1-3 days, upper/lower for 4, upper/lower + push/pull for 5,
    /// push/pull/legs twice for 6. Each muscle group gets 2 days a week where days allow, never on back-to-back days.
    public static (string Name, string[][] Days) Split(int days) => Math.Min(days, PlanRuleSettings.MaxDays) switch
    {
        <= 3 => ("Toàn thân", Enumerable.Repeat(FullBody, days).ToArray()),
        4 => ("Thân trên/Thân dưới", [Upper, Lower, Upper, Lower]),
        5 => ("Trên/Dưới + Đẩy/Kéo", [Upper, Lower, Push, Pull, Lower]),
        _ => ("Đẩy/Kéo/Chân", [Push, Pull, Lower, Push, Pull, Lower])
    };

    // Within a group: main lifts first, then free weights before cables and machines, so the first pick is the classic lift.
    static int EquipmentRank(string? code) => code switch
    {
        "Barbell" => 0, "Dumbbell" => 1, "Cable" => 2, "Machine" => 3, "PullUpBar" => 4, _ => 5
    };

    // Monday=1 ... Sunday=7. Pure and stable for a given profile and exercise list.
    // Profile DungCu: comma-separated equipment codes, "" = bodyweight only, null = no filter.
    public static IReadOnlyList<PlanExerciseEdit> Build(HoSoTapLuyen profile, IReadOnlyList<BaiTap> library)
    {
        if (profile.SoNgayTuan is < 1 or > 7 || profile.SoPhutBuoi < 15) return [];
        const StringSplitOptions split = StringSplitOptions.TrimEntries | StringSplitOptions.RemoveEmptyEntries;
        var owned = profile.DungCu?.Split(',', split).ToHashSet(StringComparer.OrdinalIgnoreCase);
        var preferred = (profile.NhomCoUuTien ?? string.Empty).Split(',', split).ToHashSet(StringComparer.Ordinal);
        var byGroup = library.Where(x => owned is null || x.DungCu is null || owned.Contains(x.DungCu))
            .OrderByDescending(x => x.LaBaiChinh).ThenBy(x => EquipmentRank(x.DungCu))
            .ThenBy(x => x.TenBaiTap, StringComparer.Ordinal).ThenBy(x => x.MaBaiTap)
            .GroupBy(x => x.NhomCoChinh).ToDictionary(g => g.Key, g => g.ToList());
        if (byGroup.Count == 0) return [];
        var templates = Split(profile.SoNgayTuan).Days;
        var days = Enumerable.Range(0, templates.Length).Select(i => 1 + i * 7 / templates.Length).ToArray();
        var beginner = profile.TrinhDo.Contains("mới", StringComparison.OrdinalIgnoreCase);
        var advanced = profile.TrinhDo.Contains("nâng cao", StringComparison.OrdinalIgnoreCase);
        var perDay = PlanRuleSettings.ExercisesFor(profile.SoPhutBuoi);
        var seen = new Dictionary<string[], int>(ReferenceEqualityComparer.Instance);
        var result = new List<PlanExerciseEdit>();
        for (var dayIndex = 0; dayIndex < templates.Length; dayIndex++)
        {
            var template = templates[dayIndex];
            // The same day type later in the week rotates to the next exercise of each group, for variety.
            var occurrence = seen[template] = seen.GetValueOrDefault(template, -1) + 1;
            var picked = new List<(BaiTap Exercise, int Slot)>();
            // Preferred groups of this day are filled first; groups the day does not train are not added.
            foreach (var (group, slot) in template.Select((g, i) => (g, i)).OrderBy(t => preferred.Contains(t.g) ? 0 : 1).ThenBy(t => t.i))
            {
                if (picked.Count == perDay) break;
                if (!byGroup.TryGetValue(group, out var all) || picked.Count(p => p.Exercise.NhomCoChinh == group) >= PlanRuleSettings.MaxPerGroup) continue;
                var left = all.Where(x => picked.All(p => p.Exercise != x)).ToList();
                var mains = left.Where(x => x.LaBaiChinh).ToList();
                // A group's first exercise of the day is a main lift when one exists.
                var from = mains.Count > 0 && picked.All(p => p.Exercise.NhomCoChinh != group) ? mains : left;
                if (from.Count > 0) picked.Add((from[occurrence % from.Count], slot));
            }
            var order = 0;
            // Multi-joint main lifts before single-joint accessories, then in template order (large groups first).
            foreach (var (x, _) in picked.OrderByDescending(p => p.Exercise.LaBaiChinh).ThenBy(p => p.Slot))
            {
                var timed = x.LoaiDoLuong == "ThoiGian";
                var (sets, reps, rest) = PlanRuleSettings.ForGoal(profile.MucTieu, x.LaBaiChinh);
                // Beginners: one set fewer and at least 10 reps; advanced: one more set on main lifts.
                if (beginner) (sets, reps) = (Math.Max(1, sets - 1), Math.Max(reps, 10));
                else if (advanced && x.LaBaiChinh) sets++;
                // Timed rows keep SoLan = 1 so the existing CHI_TIET_KE_HOACH check still holds.
                result.Add(new PlanExerciseEdit(0, x.MaBaiTap, days[dayIndex], ++order, sets, timed ? 1 : reps, rest,
                    timed ? PlanRuleSettings.TimedSeconds(beginner) : null));
            }
        }
        return result;
    }
}
