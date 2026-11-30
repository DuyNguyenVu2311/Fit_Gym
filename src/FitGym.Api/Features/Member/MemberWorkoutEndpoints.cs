using System.Security.Claims;
using FitGym.Application.Features.Training;
using FitGym.Infrastructure.Persistence;

namespace FitGym.Api.Features.Member;

public sealed record MemberLoggedSetDto(int ExerciseId, int SetNumber, int? Reps, int? Seconds, decimal? WeightKg);
public sealed record MemberExerciseLogDto(int ExerciseId, string Name, string MuscleGroup, string Measure, bool UsesWeight, int PlannedSets,
    int? PlannedReps, int? PlannedSeconds, int RestSeconds, IReadOnlyList<MemberLoggedSetDto> Sets, IReadOnlyList<MemberLoggedSetDto> Previous);
public sealed record MemberSessionLogDto(int SessionId, DateTime Date, string Status, IReadOnlyList<MemberExerciseLogDto> Exercises);
public sealed record MemberSessionSummaryDto(int SessionId, int Sets, decimal VolumeKg, int Minutes, IReadOnlyList<string> NewRecords);
public sealed record MemberFinishSessionRequest(DateTime StartedAtUtc);

public static class MemberWorkoutEndpoints
{
    private const string NotFound = "Không tìm thấy buổi tập.";

    public static RouteGroupBuilder MapMemberWorkoutEndpoints(this RouteGroupBuilder group)
    {
        group.MapGet("/api/member/training-sessions/{id:int}/log", LogAsync);
        group.MapPut("/api/member/training-sessions/{id:int}/sets", SaveSetAsync);
        group.MapDelete("/api/member/training-sessions/{id:int}/sets/{exerciseId:int}/{setNumber:int}", DeleteSetAsync);
        group.MapPost("/api/member/training-sessions/{id:int}/finish", FinishAsync);
        return group;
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
        var result = await log.SaveSetAsync(member.MaHoiVien, id, new LoggedSet(set.ExerciseId, set.SetNumber, set.Reps, set.Seconds, set.WeightKg), ct);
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

    private static MemberSessionLogDto ToDto(SessionLog x) => new(x.SessionId, x.Date, x.Status, x.Exercises.Select(e => new MemberExerciseLogDto(
        e.ExerciseId, e.Name, e.MuscleGroup, e.Measure, e.UsesWeight, e.PlannedSets, e.PlannedReps, e.PlannedSeconds, e.RestSeconds,
        e.Sets.Select(ToDto).ToList(), e.Previous.Select(ToDto).ToList())).ToList());

    private static MemberLoggedSetDto ToDto(LoggedSet x) => new(x.ExerciseId, x.SetNumber, x.Reps, x.Seconds, x.WeightKg);

    private static IResult MissingMember() => Results.NotFound(new { message = "Tài khoản chưa liên kết hồ sơ hội viên." });
}
