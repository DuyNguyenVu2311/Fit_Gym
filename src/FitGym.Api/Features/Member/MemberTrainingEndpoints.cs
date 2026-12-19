using System.Security.Claims;
using FitGym.Application.Features.Training;
using FitGym.Infrastructure.Persistence;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;

namespace FitGym.Api.Features.Member;

public static class MemberTrainingEndpoints
{
    public static RouteGroupBuilder MapMemberTrainingEndpoints(this RouteGroupBuilder group)
    {
        group.MapGet("/api/member/training-profile", GetTrainingProfileAsync);
        group.MapPut("/api/member/training-profile", PutTrainingProfileAsync);
        group.MapGet("/api/member/onboarding", GetOnboardingAsync);
        group.MapPut("/api/member/onboarding", PutOnboardingAsync);
        group.MapGet("/api/member/body-metrics", GetBodyMetricsAsync);
        group.MapPost("/api/member/body-metrics", PostBodyMetricAsync);
        group.MapGet("/api/member/exercises", GetExercisesAsync);
        group.MapGet("/api/member/exercises/{id:int}", GetExerciseAsync);
        group.MapPost("/api/auth/change-password", ChangePasswordAsync);
        return group;
    }

    private static async Task<IResult> GetTrainingProfileAsync(
        ClaimsPrincipal principal,
        FitGymDbContext db,
        ITrainingFoundationService training,
        CancellationToken cancellationToken)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, cancellationToken);
        if (member is null) return Results.NotFound(new { message = "Tài khoản chưa liên kết hồ sơ hội viên." });
        var profile = await training.GetProfileAsync(member.MaHoiVien, cancellationToken);
        return profile?.MaHoSo is not int id
            ? Results.NoContent()
            : Results.Ok(new MemberTrainingProfileDto(id, profile.MucTieu!, profile.TrinhDo!,
                profile.SoNgayTuan!.Value, profile.SoPhutBuoi!.Value, profile.DieuKienTap));
    }

    private static async Task<IResult> PutTrainingProfileAsync(
        ClaimsPrincipal principal,
        FitGymDbContext db,
        ITrainingFoundationService training,
        MemberTrainingProfileRequest request,
        CancellationToken cancellationToken)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, cancellationToken);
        if (member is null) return Results.NotFound(new { message = "Tài khoản chưa liên kết hồ sơ hội viên." });
        var result = await training.UpsertProfileAsync(new TrainingProfileRequest(
            member.MaHoiVien, request.MucTieu ?? string.Empty, request.TrinhDo ?? string.Empty,
            request.SoNgayTuan, request.SoPhutBuoi, request.DieuKienTap), cancellationToken);
        if (!result.Succeeded) return Results.BadRequest(new { message = result.Error });
        var profile = await training.GetProfileAsync(member.MaHoiVien, cancellationToken);
        return Results.Ok(new MemberTrainingProfileDto(profile!.MaHoSo!.Value, profile.MucTieu!, profile.TrinhDo!,
            profile.SoNgayTuan!.Value, profile.SoPhutBuoi!.Value, profile.DieuKienTap));
    }

    private static DateTime LocalToday() => DateTime.UtcNow.AddHours(7).Date;
    private static IResult MissingMember() => Results.NotFound(new { message = "Tài khoản chưa liên kết hồ sơ hội viên." });

    private static MemberOnboardingDto ToDto(OnboardingProfile x) => new(x.HasProfile, x.Gender, x.BirthYear, x.HeightCm, x.WeightKg,
        x.Level, x.Place, x.Equipment, x.Goal, x.FocusGroups, x.DaysPerWeek, x.MinutesPerSession, x.Conditions, x.TargetWeightKg, x.Tdee, x.Missing);

    private static async Task<IResult> GetOnboardingAsync(ClaimsPrincipal principal, FitGymDbContext db, IOnboardingService onboarding, CancellationToken ct)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, ct);
        if (member is null) return MissingMember();
        return Results.Ok(ToDto(await onboarding.GetAsync(member.MaHoiVien, LocalToday(), ct)));
    }

    private static async Task<IResult> PutOnboardingAsync(ClaimsPrincipal principal, FitGymDbContext db, IOnboardingService onboarding,
        MemberOnboardingRequest r, CancellationToken ct)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, ct);
        if (member is null) return MissingMember();
        var result = await onboarding.SaveAsync(member.MaHoiVien, new OnboardingUpdate(r.Gender, r.BirthYear, r.HeightCm, r.WeightKg, r.Level,
            r.Place, r.Equipment, r.Goal, r.FocusGroups, r.DaysPerWeek, r.MinutesPerSession, r.Conditions, r.TargetWeightKg), LocalToday(), ct);
        if (!result.Succeeded) return Results.BadRequest(new { message = result.Error });
        return Results.Ok(ToDto(await onboarding.GetAsync(member.MaHoiVien, LocalToday(), ct)));
    }

    private static async Task<IResult> GetBodyMetricsAsync(ClaimsPrincipal principal, FitGymDbContext db, IOnboardingService onboarding, CancellationToken ct)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, ct);
        if (member is null) return MissingMember();
        var rows = await onboarding.ListMetricsAsync(member.MaHoiVien, ct);
        return Results.Ok(rows.Select(x => new MemberBodyMetricDto(x.Date, x.HeightCm, x.WeightKg)));
    }

    private static async Task<IResult> PostBodyMetricAsync(ClaimsPrincipal principal, FitGymDbContext db, IOnboardingService onboarding,
        MemberBodyMetricRequest r, CancellationToken ct)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, ct);
        if (member is null) return MissingMember();
        var result = await onboarding.AddMetricAsync(member.MaHoiVien, r.HeightCm, r.WeightKg, LocalToday(), ct);
        return result.Succeeded ? Results.Created("/api/member/body-metrics", null) : Results.BadRequest(new { message = result.Error });
    }

    private static async Task<IResult> GetExercisesAsync(
        ClaimsPrincipal principal,
        FitGymDbContext db,
        ITrainingFoundationService training,
        string? search,
        CancellationToken cancellationToken)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, cancellationToken);
        if (member is null) return Results.NotFound(new { message = "Tài khoản chưa liên kết hồ sơ hội viên." });
        var exercises = await training.ListExercisesAsync(search, cancellationToken);
        return Results.Ok(exercises.Select(x => new MemberExerciseDto(
            x.MaBaiTap, x.TenBaiTap, x.NhomCoChinh, x.HoTroAI, x.CoTa, x.DungCu)));
    }

    private static async Task<IResult> GetExerciseAsync(
        ClaimsPrincipal principal,
        FitGymDbContext db,
        ITrainingFoundationService training,
        int id,
        CancellationToken cancellationToken)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, cancellationToken);
        if (member is null) return Results.NotFound(new { message = "Tài khoản chưa liên kết hồ sơ hội viên." });
        var exercise = await training.GetExerciseAsync(id, cancellationToken);
        if (exercise is null) return Results.NotFound(new { message = "Không tìm thấy bài tập." });
        // Compound lifts take the main rep range and rest, Isolation lifts the accessory ones, as in PlanSuggestionRules.
        var rules = (await db.MucTieuTap.AsNoTracking().ToListAsync(cancellationToken))
            .OrderBy(x => Array.IndexOf(OnboardingOptions.Goals, x.TenMucTieu))
            .Select(x => exercise.LaBaiChinh
                ? new MemberGoalRuleDto(x.TenMucTieu, x.SoHiepToiDa, x.SoLanChinhToiThieu, x.SoLanChinhToiDa, x.NghiChinhGiay)
                : new MemberGoalRuleDto(x.TenMucTieu, x.SoHiepToiDa, x.SoLanPhuToiThieu, x.SoLanPhuToiDa, x.NghiPhuGiay))
            .ToList();
        return Results.Ok(new MemberExerciseDetailDto(exercise.MaBaiTap, exercise.TenBaiTap,
            exercise.NhomCoChinh, exercise.MoTa, exercise.LinkVideo, exercise.HoTroAI, exercise.CoTa, exercise.DungCu,
            exercise.HuongDan is null ? null : System.Text.Json.JsonDocument.Parse(exercise.HuongDan).RootElement.Clone(), rules));
    }

    private static async Task<IResult> ChangePasswordAsync(
        ClaimsPrincipal principal,
        FitGymDbContext db,
        UserManager<AppUser> users,
        MemberChangePasswordRequest request,
        CancellationToken cancellationToken)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, cancellationToken);
        if (member is null) return Results.NotFound(new { message = "Tài khoản chưa liên kết hồ sơ hội viên." });
        if (string.IsNullOrWhiteSpace(request.CurrentPassword) || string.IsNullOrWhiteSpace(request.NewPassword) ||
            string.IsNullOrWhiteSpace(request.ConfirmPassword))
            return Results.BadRequest(new { message = "Vui lòng nhập đầy đủ mật khẩu hiện tại, mật khẩu mới và xác nhận." });
        if (request.NewPassword != request.ConfirmPassword)
            return Results.BadRequest(new { message = "Mật khẩu xác nhận không khớp." });
        if (request.NewPassword == "1")
            return Results.BadRequest(new { message = "Mật khẩu mới không được trùng mật khẩu mặc định." });

        var user = await users.GetUserAsync(principal);
        if (user is null) return Results.Unauthorized();
        var result = await users.ChangePasswordAsync(user, request.CurrentPassword, request.NewPassword);
        if (!result.Succeeded)
        {
            var message = result.Errors.Any(x => x.Code == "PasswordMismatch")
                ? "Mật khẩu hiện tại không đúng."
                : "Mật khẩu mới phải có ít nhất 8 ký tự, gồm chữ hoa, chữ thường, số và ký tự đặc biệt.";
            return Results.BadRequest(new { message });
        }
        if (user.PhaiDoiMatKhau)
        {
            user.PhaiDoiMatKhau = false;
            await users.UpdateAsync(user);
        }
        return Results.NoContent();
    }
}
