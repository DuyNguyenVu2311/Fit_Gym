using System.Security.Claims;
using FitGym.Application.Features.Training;
using FitGym.Application.Features.CheckIns;
using FitGym.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;

namespace FitGym.Api.Features.Member;

public sealed record MemberLoggedSetDto(int ExerciseId, int SetNumber, int? Reps, decimal? WeightKg, bool Warmup = false);
public sealed record MemberExerciseLogDto(int ExerciseId, string Name, string MuscleGroup, bool UsesWeight, int PlannedSets,
    int PlannedReps, int RestSeconds, IReadOnlyList<MemberLoggedSetDto> Sets, IReadOnlyList<MemberLoggedSetDto> Previous, bool SupportsAi);
public sealed record MemberSessionLogDto(int SessionId, DateTime Date, string Status, IReadOnlyList<MemberExerciseLogDto> Exercises);
public sealed record MemberSessionSummaryDto(int SessionId, int Sets, decimal VolumeKg, int Minutes, IReadOnlyList<string> NewRecords);
public sealed record MemberFinishSessionRequest(DateTime StartedAtUtc);
public sealed record MemberWeekProgressDto(DateTime WeekStart, int Sessions, decimal VolumeKg, int Reps);
public sealed record MemberExerciseRecordDto(int ExerciseId, string Name, decimal? BestWeightKg, int BestReps, DateTime Date, decimal? Estimated1RmKg,
    decimal? HeaviestKg, decimal? BestSetVolumeKg, int MostReps);
public sealed record MemberRecoveryRequest(
    decimal SleepHours,
    int Energy,
    int Soreness,
    string? Health = null,
    int? Mood = null,
    decimal? WeightKg = null,
    IReadOnlyList<MuscleSorenessItem>? MuscleSoreness = null);
public sealed record MemberSettingsDto(string ReminderTime, bool ReminderOn, bool NutritionOn, string? DeferredCheckInDate = null);
public sealed record MemberProgressSummaryDto(IReadOnlyList<MemberWeekProgressDto> Weeks, IReadOnlyList<MemberExerciseRecordDto> Records);
public sealed record MemberPlanWeekProgressDto(int Planned, int Completed, int Missed);
public sealed record MemberPlanRecentProgressDto(int CheckInDays, int TrainedDays, int CheckInWithoutTraining);
public sealed record MemberPlanProgressDto(string PlanName, int WeekIndex, int TotalWeeks, DateTime EndDate,
    MemberPlanWeekProgressDto ThisWeek, int SessionsLeft, MemberPlanRecentProgressDto Last4Weeks);
public sealed record MemberAnalysisRecordDto(int Id, int? SessionId, DateTime? SessionDate, DateTime AnalyzedUtc, int ExerciseId, string ExerciseName, int Reps, decimal Confidence, string? Note,
    int? PassedReps, string? PainArea, string? TiredArea, string ModelVersion);
public sealed record MemberExerciseHistoryDto(int SessionId, DateTime Date, int Sets, decimal? BestWeightKg, int BestReps, decimal VolumeKg);
public sealed record MemberMuscleActivityDto(string Group, int Sets, DateTime? LastTrainedUtc, string State, bool SecondaryOnly);
public sealed record MemberAiFaultDto(string Code, int Count);
public sealed record MemberAnalysisRequest(int ExerciseId, int Reps, decimal Confidence, string? Note, string? ModelVersion,
    int? ManualReps = null, decimal? Fps = null, string? Device = null, IReadOnlyList<MemberAiFaultDto>? Faults = null,
    IReadOnlyList<AiRepMeasure>? RepDetails = null, string? PainArea = null, string? TiredArea = null)
{
    public AnalysisInput ToInput() => new(ExerciseId, Reps, Confidence, Note, ModelVersion ?? string.Empty, ManualReps, Fps, Device,
        Faults?.Select(x => new AiFaultCount(x.Code ?? string.Empty, x.Count)).ToList(), RepDetails, PainArea, TiredArea);
}

public static class MemberWorkoutEndpoints
{
    private const string NotFound = "Không tìm thấy buổi tập.";

    public static RouteGroupBuilder MapMemberWorkoutEndpoints(this RouteGroupBuilder group)
    {
        group.MapGet("/api/member/training-sessions/{id:int}/log", LogAsync);
        group.MapPut("/api/member/training-sessions/{id:int}/sets", SaveSetAsync);
        group.MapDelete("/api/member/training-sessions/{id:int}/sets/{exerciseId:int}/{setNumber:int}", DeleteSetAsync);
        group.MapPost("/api/member/training-sessions/{id:int}/finish", FinishAsync);
        group.MapPost("/api/member/training-sessions/{id:int}/analyses", SaveAnalysisAsync);
        group.MapPost("/api/member/analyses", SavePracticeAnalysisAsync);
        group.MapGet("/api/member/progress/summary", SummaryAsync);
        group.MapGet("/api/member/progress/plan", PlanProgressAsync);
        group.MapGet("/api/member/exercises/{id:int}/history", HistoryAsync);
        group.MapGet("/api/member/muscle-activity", MuscleActivityAsync);
        group.MapGet("/api/member/analyses", AnalysesAsync);
        group.MapGet("/api/member/exercises/{id:int}/ai-rules", AiRulesAsync);
        group.MapPost("/api/member/correctives", AddCorrectiveAsync);
        group.MapGet("/api/member/progress/insights", InsightsAsync);
        group.MapGet("/api/member/daily-checkin/today", DailyCheckInTodayAsync);
        group.MapPost("/api/member/daily-checkin/defer", DeferDailyCheckInAsync);
        group.MapPost("/api/member/recovery-checkins", SaveRecoveryAsync);
        group.MapGet("/api/member/settings", SettingsAsync);
        group.MapPut("/api/member/settings", SaveSettingsAsync);
        return group;
    }

    // Same JSON shape as the old assets/ai/*_rules.json, so the app's SquatConfig.fromJson reads it unchanged.
    private static async Task<IResult> AiRulesAsync(IWorkoutLogService log, int id, CancellationToken ct)
    {
        var r = await log.AiRulesAsync(id, ct);
        if (r is null) return Results.NotFound(new { message = "Bài này chưa hỗ trợ phân tích AI." });
        return Results.Ok(new
        {
            r.Version, r.SetupHint, r.RetryHint, r.MinVisibility, r.SmoothWindow, r.MissingSeconds, r.StandAboveDeg, r.DownBelowDeg, r.MinFaultReps,
            Rules = r.Rules.Select(x => new
            {
                x.Code, x.Name, x.Metric, x.Unit, Pass = new { x.Max, x.Min }, x.Severity, x.Advice, x.Good, x.Of, x.Window, x.MinReps, x.Source, x.Hint, x.WithCode,
                Fixes = x.Fixes.Select(f => new { f.ExerciseId, f.Name, f.Sets, f.Reps, f.Source })
            })
        });
    }

    public sealed record MemberCorrectiveRequest(string? FaultCode, int ExerciseId);

    private static async Task<IResult> AddCorrectiveAsync(ClaimsPrincipal principal, FitGymDbContext db, IWorkoutLogService log, MemberCorrectiveRequest request, CancellationToken ct)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, ct);
        if (member is null) return MissingMember();
        var result = await log.AddCorrectiveAsync(member.MaHoiVien, request.FaultCode ?? string.Empty, request.ExerciseId, SessionWindow.Today, ct);
        return result.Succeeded ? Results.Ok(new { sessionId = result.Value }) : Results.BadRequest(new { message = result.Error });
    }

    private static async Task<IResult> LogAsync(ClaimsPrincipal principal, FitGymDbContext db, IWorkoutLogService log, int id, CancellationToken ct)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, ct);
        if (member is null) return MissingMember();
        var row = await log.GetLogAsync(member.MaHoiVien, id, ct);
        return row is null ? Results.NotFound(new { message = NotFound }) : Results.Ok(ToDto(row));
    }

    private static async Task<IResult> SaveSetAsync(ClaimsPrincipal principal, FitGymDbContext db, IWorkoutLogService log, int id, MemberLoggedSetDto set, CancellationToken ct)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, ct);
        if (member is null) return MissingMember();
        var result = await log.SaveSetAsync(member.MaHoiVien, id, new LoggedSet(set.ExerciseId, set.SetNumber, set.Reps ?? 0, set.WeightKg, set.Warmup), ct);
        if (result.Succeeded) return Results.NoContent();
        return result.Error == NotFound ? Results.NotFound(new { message = NotFound }) : Results.BadRequest(new { message = result.Error });
    }

    private static async Task<IResult> DeleteSetAsync(ClaimsPrincipal principal, FitGymDbContext db, IWorkoutLogService log, int id, int exerciseId, int setNumber, CancellationToken ct)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, ct);
        if (member is null) return MissingMember();
        var result = await log.DeleteSetAsync(member.MaHoiVien, id, exerciseId, setNumber, ct);
        return result.Succeeded ? Results.NoContent() : Results.NotFound(new { message = result.Error });
    }

    private static async Task<IResult> FinishAsync(ClaimsPrincipal principal, FitGymDbContext db, IWorkoutLogService log, int id, MemberFinishSessionRequest request, CancellationToken ct)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, ct);
        if (member is null) return MissingMember();
        var result = await log.FinishAsync(member.MaHoiVien, id, request.StartedAtUtc.ToUniversalTime(), ct);
        if (!result.Succeeded)
            return result.Error == NotFound ? Results.NotFound(new { message = NotFound }) : Results.BadRequest(new { message = result.Error });
        var s = result.Value!;
        return Results.Ok(new MemberSessionSummaryDto(s.SessionId, s.Sets, s.VolumeKg, s.Minutes, s.NewRecords));
    }

    private static async Task<IResult> SaveAnalysisAsync(ClaimsPrincipal principal, FitGymDbContext db, IWorkoutLogService log, int id, MemberAnalysisRequest request, CancellationToken ct)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, ct);
        if (member is null) return MissingMember();
        var result = await log.SaveAnalysisAsync(member.MaHoiVien, id, request.ToInput(), ct);
        if (!result.Succeeded)
            return result.Error == NotFound ? Results.NotFound(new { message = NotFound }) : Results.BadRequest(new { message = result.Error });
        return Results.Created($"/api/member/training-sessions/{id}/analyses", new { maPhanTich = result.Value });
    }

    // Practice run opened from the exercise library: no session, stored for the signed-in member.
    private static async Task<IResult> SavePracticeAnalysisAsync(ClaimsPrincipal principal, FitGymDbContext db, IWorkoutLogService log, MemberAnalysisRequest request, CancellationToken ct)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, ct);
        if (member is null) return MissingMember();
        var result = await log.SavePracticeAnalysisAsync(member.MaHoiVien, request.ToInput(), ct);
        return result.Succeeded
            ? Results.Created("/api/member/analyses", new { maPhanTich = result.Value })
            : Results.BadRequest(new { message = result.Error });
    }

    private static async Task<IResult> AnalysesAsync(ClaimsPrincipal principal, FitGymDbContext db, IWorkoutLogService log, CancellationToken ct)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, ct);
        if (member is null) return MissingMember();
        var rows = await log.AnalysesAsync(member.MaHoiVien, 50, ct);
        return Results.Ok(rows.Select(x => new MemberAnalysisRecordDto(x.Id, x.SessionId, x.SessionDate, x.AnalyzedUtc, x.ExerciseId, x.ExerciseName, x.Reps, x.Confidence, x.Note,
            x.PassedReps, x.PainArea, x.TiredArea, x.ModelVersion)));
    }

    private static async Task<IResult> PlanProgressAsync(ClaimsPrincipal principal, FitGymDbContext db, CancellationToken ct)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, ct);
        if (member is null) return MissingMember();
        var today = DateTime.UtcNow.AddHours(7).Date;
        var weekStart = today.AddDays(-(((int)today.DayOfWeek + 6) % 7));
        var plan = await db.KeHoachTapLuyen.AsNoTracking()
            .Where(x => x.MaHoiVien == member.MaHoiVien && x.TrangThai == PlanStatuses.Active)
            .OrderByDescending(x => x.NgayBatDau).ThenByDescending(x => x.MaKeHoach)
            .Select(x => new { x.MaKeHoach, x.TenKeHoach, x.NgayBatDau, x.NgayKetThuc })
            .FirstOrDefaultAsync(ct);
        if (plan is null) return Results.NoContent();

        var sessions = await db.BuoiTap.AsNoTracking().Where(x => x.MaKeHoach == plan.MaKeHoach)
            .Select(x => new { x.NgayTap, x.TrangThai }).ToListAsync(ct);
        var thisWeek = sessions.Where(x => x.NgayTap.Date >= weekStart && x.NgayTap.Date < weekStart.AddDays(7)).ToList();
        var completed = thisWeek.Count(x => x.TrangThai == SessionStatuses.Completed);
        var missed = thisWeek.Count(x => x.NgayTap.Date < today && x.TrangThai != SessionStatuses.Completed);
        var sessionsLeft = sessions.Count(x => x.NgayTap.Date >= today && x.TrangThai != SessionStatuses.Completed);
        var planDays = Math.Max(1, (plan.NgayKetThuc.Date - plan.NgayBatDau.Date).Days + 1);
        var totalWeeks = Math.Max(1, (planDays + 6) / 7);
        var weekIndex = Math.Clamp((today - plan.NgayBatDau.Date).Days / 7 + 1, 1, totalWeeks);

        var rangeStart = today.AddDays(-27);
        // ThoiGianVao is stored in Vietnam local time, so no UTC shift here.
        var checkInTimes = await (from checkIn in db.LichSuCheckIn.AsNoTracking()
                                  join registration in db.DangKyGoiTap.AsNoTracking() on checkIn.MaDangKy equals registration.MaDangKy
                                  where registration.MaHoiVien == member.MaHoiVien && checkIn.TrangThai == CheckInStatuses.Succeeded
                                      && checkIn.PhuongThuc != CheckInMethods.Manual
                                      && checkIn.ThoiGianVao >= rangeStart && checkIn.ThoiGianVao < today.AddDays(1)
                                  select checkIn.ThoiGianVao).ToListAsync(ct);
        var checkInDays = checkInTimes.Select(x => x.Date).ToHashSet();
        var trainingDates = await (from detail in db.ChiTietBuoiTap.AsNoTracking()
                                   join session in db.BuoiTap.AsNoTracking() on detail.MaBuoiTap equals session.MaBuoiTap
                                   join trainingPlan in db.KeHoachTapLuyen.AsNoTracking() on session.MaKeHoach equals trainingPlan.MaKeHoach
                                   where trainingPlan.MaHoiVien == member.MaHoiVien
                                       && session.NgayTap >= rangeStart && session.NgayTap < today.AddDays(1)
                                   select session.NgayTap.Date).Distinct().ToListAsync(ct);
        var trainedDays = trainingDates.ToHashSet();
        var recent = new MemberPlanRecentProgressDto(checkInDays.Count, trainedDays.Count,
            checkInDays.Count(day => !trainedDays.Contains(day)));
        return Results.Ok(new MemberPlanProgressDto(plan.TenKeHoach, weekIndex, totalWeeks, plan.NgayKetThuc.Date,
            new MemberPlanWeekProgressDto(thisWeek.Count, completed, missed), sessionsLeft, recent));
    }
    private static async Task<IResult> SummaryAsync(ClaimsPrincipal principal, FitGymDbContext db, IWorkoutLogService log, int? weeks, CancellationToken ct)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, ct);
        if (member is null) return MissingMember();
        if (weeks is < 1 or > 52) return Results.BadRequest(new { message = "Số tuần phải từ 1 đến 52." });
        var s = await log.SummaryAsync(member.MaHoiVien, DateTime.UtcNow.AddHours(7), weeks ?? 8, ct);
        return Results.Ok(new MemberProgressSummaryDto(
            s.Weeks.Select(x => new MemberWeekProgressDto(x.WeekStart, x.Sessions, x.VolumeKg, x.Reps)).ToList(),
            s.Records.Select(x => new MemberExerciseRecordDto(x.ExerciseId, x.Name, x.BestWeightKg, x.BestReps, x.Date, x.Estimated1RmKg,
                x.HeaviestKg, x.BestSetVolumeKg, x.MostReps)).ToList()));
    }

    private static async Task<IResult> HistoryAsync(ClaimsPrincipal principal, FitGymDbContext db, IWorkoutLogService log, int id, CancellationToken ct)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, ct);
        if (member is null) return MissingMember();
        if (!await db.BaiTap.AnyAsync(x => x.MaBaiTap == id, ct)) return Results.NotFound(new { message = "Không tìm thấy bài tập." });
        var rows = await log.HistoryAsync(member.MaHoiVien, id, ct);
        return Results.Ok(rows.Select(x => new MemberExerciseHistoryDto(x.SessionId, x.Date, x.Sets, x.BestWeightKg, x.BestReps, x.VolumeKg)));
    }

    private static async Task<IResult> MuscleActivityAsync(ClaimsPrincipal principal, FitGymDbContext db, IWorkoutLogService log, int? days, CancellationToken ct)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, ct);
        if (member is null) return MissingMember();
        if (days is < 1 or > 90) return Results.BadRequest(new { message = "Số ngày phải từ 1 đến 90." });
        var rows = await log.MuscleActivityAsync(member.MaHoiVien, DateTime.UtcNow, days ?? 7, ct);
        return Results.Ok(rows.Select(x => new MemberMuscleActivityDto(x.Group, x.Sets, x.LastTrainedUtc, x.State, x.SecondaryOnly)));
    }

    private static MemberSessionLogDto ToDto(SessionLog x) => new(x.SessionId, x.Date, x.Status, x.Exercises.Select(e => new MemberExerciseLogDto(
        e.ExerciseId, e.Name, e.MuscleGroup, e.UsesWeight, e.PlannedSets, e.PlannedReps, e.RestSeconds,
        e.Sets.Select(ToDto).ToList(), e.Previous.Select(ToDto).ToList(), e.SupportsAi)).ToList());

    private static MemberLoggedSetDto ToDto(LoggedSet x) => new(x.ExerciseId, x.SetNumber, x.Reps, x.WeightKg, x.Warmup);

    /// Weekly sets per group, AI faults of the last 8 weeks, weight trend, daily check-in, 7-day comparison, plan adherence and muscle recovery.
    private static async Task<IResult> InsightsAsync(
        ClaimsPrincipal principal,
        FitGymDbContext db,
        IProgressService progress,
        IWorkoutLogService workoutLog,
        CancellationToken ct)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, ct);
        if (member is null) return MissingMember();
        var today = SessionWindow.Today;
        var daily = await progress.DailyCheckInTodayAsync(member.MaHoiVien, today, ct);
        var comparison = await progress.SevenDayComparisonAsync(member.MaHoiVien, today, ct);
        var adherence = await progress.PlanAdherenceAsync(member.MaHoiVien, today, ct);
        var muscleRecovery = await progress.MuscleRecoveryAsync(member.MaHoiVien, today, DateTime.UtcNow, workoutLog, ct);
        return Results.Ok(new
        {
            muscleSets = await progress.MuscleSetsAsync(member.MaHoiVien, today, ct),
            aiFaults = await progress.AiFaultWeeksAsync(member.MaHoiVien, today, 8, ct),
            weight = await progress.WeightTrendAsync(member.MaHoiVien, ct),
            recovery = daily.CheckIn,
            dailyCheckIn = new { daily.CheckedIn, daily.DeferredToday, daily.ShouldPrompt },
            comparison = new
            {
                currentFrom = comparison.CurrentFrom.ToString("yyyy-MM-dd"),
                currentTo = comparison.CurrentTo.ToString("yyyy-MM-dd"),
                previousFrom = comparison.PreviousFrom.ToString("yyyy-MM-dd"),
                previousTo = comparison.PreviousTo.ToString("yyyy-MM-dd"),
                sessions = comparison.Sessions,
                volumeKg = comparison.VolumeKg,
                weightKg = comparison.WeightKg
            },
            adherence = new
            {
                adherence.HasActivePlan,
                adherence.PlanName,
                adherence.OverallPercent,
                adherence.CompletedSessions,
                adherence.PlannedSessions,
                adherence.CanLapKeHoachMoi,
                weeks = adherence.Weeks.Select(w => new
                {
                    weekStart = w.WeekStart.ToString("yyyy-MM-dd"),
                    w.Planned,
                    w.Completed,
                    w.Percent,
                    w.SkippedDueToFreeze
                })
            },
            advice = daily.Advice,
            muscleRecovery
        });
    }

    private static async Task<IResult> DailyCheckInTodayAsync(ClaimsPrincipal principal, FitGymDbContext db, IProgressService progress, CancellationToken ct)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, ct);
        if (member is null) return MissingMember();
        var state = await progress.DailyCheckInTodayAsync(member.MaHoiVien, SessionWindow.Today, ct);
        return Results.Ok(new
        {
            date = state.Date.ToString("yyyy-MM-dd"),
            state.CheckedIn,
            state.DeferredToday,
            state.ShouldPrompt,
            state.CheckIn,
            state.Advice
        });
    }

    private static async Task<IResult> DeferDailyCheckInAsync(ClaimsPrincipal principal, FitGymDbContext db, IProgressService progress, CancellationToken ct)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, ct);
        if (member is null) return MissingMember();
        await progress.DeferDailyCheckInAsync(member.MaHoiVien, SessionWindow.Today, ct);
        return Results.NoContent();
    }

    private static async Task<IResult> SaveRecoveryAsync(ClaimsPrincipal principal, FitGymDbContext db, IProgressService progress, MemberRecoveryRequest request, CancellationToken ct)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, ct);
        if (member is null) return MissingMember();
        var input = new DailyCheckInInput(
            request.SleepHours,
            request.Energy,
            request.Soreness,
            request.Health ?? ProgressRules.HealthHealthy,
            request.Mood ?? 3,
            request.WeightKg,
            request.MuscleSoreness);
        var result = await progress.SaveDailyCheckInAsync(member.MaHoiVien, SessionWindow.Today, input, ct);
        return result.Succeeded ? Results.Ok(result.Value) : Results.BadRequest(new { message = result.Error });
    }

    private static async Task<IResult> SettingsAsync(ClaimsPrincipal principal, FitGymDbContext db, IProgressService progress, CancellationToken ct)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, ct);
        if (member is null) return MissingMember();
        var s = await progress.SettingsAsync(member.MaHoiVien, ct);
        return Results.Ok(new MemberSettingsDto(s.ReminderTime.ToString("HH:mm"), s.ReminderOn, s.NutritionOn, s.DeferredCheckInDate?.ToString("yyyy-MM-dd")));
    }

    private static async Task<IResult> SaveSettingsAsync(ClaimsPrincipal principal, FitGymDbContext db, IProgressService progress, MemberSettingsDto request, CancellationToken ct)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, ct);
        if (member is null) return MissingMember();
        if (!TimeOnly.TryParseExact(request.ReminderTime, "HH:mm", out var time)) return Results.BadRequest(new { message = "Giờ nhắc phải có dạng HH:mm." });
        await progress.SaveSettingsAsync(member.MaHoiVien, new MemberSettings(time, request.ReminderOn, request.NutritionOn), ct);
        return Results.NoContent();
    }

    private static IResult MissingMember() => Results.NotFound(new { message = "Tài khoản chưa liên kết hồ sơ hội viên." });
}
