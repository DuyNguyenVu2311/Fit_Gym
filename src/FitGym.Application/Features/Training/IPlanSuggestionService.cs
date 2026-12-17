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

public sealed record PlanExercise(int Id, int ExerciseId, string Name, string MuscleGroup, int Weekday, int Order, int Sets, int Reps, int RepsMax, int RestSeconds, string? DayName = null);
public sealed record TrainingPlan(int Id, int MemberId, string MemberName, string Title, DateTime Start, DateTime End, string Status, string? Conditions, IReadOnlyList<PlanExercise> Exercises, int CardioMinutes = 0);
/// LoggedSets counts the sets already saved, so a started but unfinished session can be shown as in progress.
public sealed record TrainingSession(int Id, int PlanId, DateTime Date, int DurationMinutes, string Status, string? Note, int LoggedSets = 0);
public sealed record PlanExerciseEdit(int Id, int ExerciseId, int Weekday, int Order, int Sets, int Reps, int RepsMax, int RestSeconds);
/// A suggested week: cardio minutes at the end of every session plus the lifts.
public sealed record PlanDraft(int CardioMinutes, IReadOnlyList<PlanExerciseEdit> Exercises);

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

// Goal rules (reps, sets, rest, cardio share) live in SQL table MUC_TIEU_TAP; weekly schedules in MAU_LICH_TAP / MAU_BAI_TAP.
// Assumptions not set by WHO or ACSM (stated in the report): 5 min warm-up, 45 s of work per set.
public static class PlanRuleSettings
{
    /// More than six days leaves no full rest day, so a 7-day profile gets the 6-day schedule.
    public const int MaxDays = 6;
    public const int WarmUpMinutes = 5;
    public const int SecondsPerSet = 45;
    public static double SessionMinutes(int cardioMinutes, IEnumerable<PlanExerciseEdit> day) =>
        WarmUpMinutes + cardioMinutes + day.Sum(x => x.Sets * (SecondsPerSet + x.RestSeconds)) / 60.0;
}

public static class PlanSuggestionRules
{
    // Within a group: free weights before cables and machines, so the first alternative is the classic lift.
    static int EquipmentRank(string? code) => code switch
    {
        "Barbell" => 0, "Dumbbell" => 1, "Cable" => 2, "Machine" => 3, "PullUpBar" => 4, _ => 5
    };

    /// Monday=1 ... Sunday=7. Pure and stable for the same inputs.
    /// block = plans the member already applied; every 4-week plan moves each slot to the next lift of the same group and kind.
    /// Profile DungCu: comma-separated equipment codes, "" = bodyweight only, null = no filter.
    public static PlanDraft Build(HoSoTapLuyen profile, MucTieuTap rule, IReadOnlyList<MauBaiTap> template, IReadOnlyList<BaiTap> library, int block)
    {
        if (profile.SoNgayTuan is < 1 or > 7 || profile.SoPhutBuoi < 15 || template.Count == 0) return new(0, []);
        var minutes = profile.SoPhutBuoi;
        // Cardio share of the session, at least the goal's minimum, never more than half of the time after warm-up nor 120 (CK_KE_HOACH_PhutCardio).
        var cardio = rule.TyLeCardio == 0 ? 0 : Math.Min(Math.Min(Math.Max(rule.PhutCardioToiThieu, (int)Math.Round(minutes * rule.TyLeCardio / 100.0)),
            (minutes - PlanRuleSettings.WarmUpMinutes) / 2), 120);
        const StringSplitOptions split = StringSplitOptions.TrimEntries | StringSplitOptions.RemoveEmptyEntries;
        var owned = profile.DungCu?.Split(',', split).ToHashSet(StringComparer.OrdinalIgnoreCase);
        bool Allowed(BaiTap x) => owned is null || x.DungCu is null || owned.Contains(x.DungCu);
        var preferred = (profile.NhomCoUuTien ?? string.Empty).Split(',', split).ToHashSet(StringComparer.Ordinal);
        var byId = library.ToDictionary(x => x.MaBaiTap);
        var days = new List<(int Weekday, List<BaiTap> Lifts)>();
        foreach (var day in template.GroupBy(x => x.ThuTrongTuan).OrderBy(x => x.Key))
        {
            var picked = new List<BaiTap>();
            foreach (var slot in day.OrderBy(x => x.ThuTu))
            {
                if (!byId.TryGetValue(slot.MaBaiTap, out var planned)) continue;
                IEnumerable<BaiTap> Candidates(bool sameKind) => library.Where(x => x.NhomCoChinh == planned.NhomCoChinh && (!sameKind || x.LaBaiChinh == planned.LaBaiChinh)
                    && Allowed(x) && !picked.Contains(x)).OrderBy(x => x.MaBaiTap == planned.MaBaiTap ? 0 : 1).ThenBy(x => EquipmentRank(x.DungCu))
                    .ThenBy(x => x.TenBaiTap, StringComparer.Ordinal).ThenBy(x => x.MaBaiTap);
                // Missing equipment falls back to any lift of the same group; none left skips the slot.
                var options = Candidates(true).ToList() is { Count: > 0 } same ? same : Candidates(false).ToList();
                if (options.Count > 0) picked.Add(options[block % options.Count]);
            }
            // Compound before Isolation, the member's preferred groups first; the goal caps the number of lifts (fat loss keeps fewer).
            var lifts = picked.Select((x, i) => (x, i)).OrderByDescending(p => p.x.LaBaiChinh).ThenBy(p => preferred.Contains(p.x.NhomCoChinh) ? 0 : 1)
                .ThenBy(p => p.i).Select(p => p.x).Take(rule.SoBaiToiDa).ToList();
            if (lifts.Count > 0) days.Add((day.Key, lifts));
        }
        List<PlanExerciseEdit> Rows(int weekday, List<BaiTap> lifts, int sets) => lifts.Select((x, i) => new PlanExerciseEdit(0, x.MaBaiTap, weekday, i + 1, sets,
            x.LaBaiChinh ? rule.SoLanChinhToiThieu : rule.SoLanPhuToiThieu, x.LaBaiChinh ? rule.SoLanChinhToiDa : rule.SoLanPhuToiDa,
            x.LaBaiChinh ? rule.NghiChinhGiay : rule.NghiPhuGiay)).ToList();
        bool Over(int weekday, List<BaiTap> lifts, int sets) => PlanRuleSettings.SessionMinutes(cardio, Rows(weekday, lifts, sets)) > minutes;
        // One set count for the whole week: if any day overruns, every day drops to 2 sets (user rule 17/12/2026).
        var weekSets = days.Any(d => Over(d.Weekday, d.Lifts, rule.SoHiepToiDa)) ? Math.Min(rule.SoHiepToiDa, 2) : rule.SoHiepToiDa;
        var result = new List<PlanExerciseEdit>();
        foreach (var (weekday, lifts) in days)
        {
            // Still too long: drop the last Isolation lift outside the preferred groups, then any Isolation, then the last lift; one set as a last resort.
            while (Over(weekday, lifts, weekSets) && lifts.Count > 1)
            {
                var last = lifts.FindLastIndex(x => !x.LaBaiChinh && !preferred.Contains(x.NhomCoChinh));
                if (last < 0) last = lifts.FindLastIndex(x => !x.LaBaiChinh);
                lifts.RemoveAt(last >= 0 ? last : lifts.Count - 1);
            }
            result.AddRange(Rows(weekday, lifts, Over(weekday, lifts, weekSets) ? 1 : weekSets));
        }
        return new(cardio, result);
    }
}
