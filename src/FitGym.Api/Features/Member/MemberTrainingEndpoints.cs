using System.Security.Claims;
using FitGym.Application.Features.Training;
using FitGym.Infrastructure.Persistence;
using Microsoft.AspNetCore.Identity;

namespace FitGym.Api.Features.Member;

public static class MemberTrainingEndpoints
{
    public static RouteGroupBuilder MapMemberTrainingEndpoints(this RouteGroupBuilder group)
    {
        group.MapGet("/api/member/training-profile", GetTrainingProfileAsync);
        group.MapPut("/api/member/training-profile", PutTrainingProfileAsync);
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
            x.MaBaiTap, x.TenBaiTap, x.NhomCoChinh, x.HoTroAI, x.LoaiDoLuong, x.CoTa)));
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
        return exercise is null
            ? Results.NotFound(new { message = "Không tìm thấy bài tập." })
            : Results.Ok(new MemberExerciseDetailDto(exercise.MaBaiTap, exercise.TenBaiTap,
                exercise.NhomCoChinh, exercise.MoTa, exercise.LinkVideo, exercise.HoTroAI, exercise.LoaiDoLuong, exercise.CoTa));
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
        return Results.NoContent();
    }
}
