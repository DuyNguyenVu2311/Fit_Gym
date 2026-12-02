using System.Security.Claims;
using FitGym.Application.Features.CheckIns;
using FitGym.Infrastructure.Persistence;

namespace FitGym.Api.Features.Member;

public sealed record MemberFaceStatusDto(bool Enrolled, bool ConsentActive, DateTime? EnrolledAt);
public sealed record MemberFaceEnrollRequest(IReadOnlyList<string>? Images, string? ConsentVersion);

/// Members enrol or delete their own face; photos are processed in memory and never stored.
public static class MemberFaceEndpoints
{
    public const int MaxImageBytes = 2 * 1024 * 1024;

    public static RouteGroupBuilder MapMemberFaceEndpoints(this RouteGroupBuilder group)
    {
        group.MapGet("/api/member/face", GetAsync);
        group.MapPost("/api/member/face", EnrollAsync);
        group.MapDelete("/api/member/face", WithdrawAsync);
        return group;
    }

    /// Decodes base64 photos; null when any is malformed or too large.
    public static List<byte[]>? Decode(IEnumerable<string>? images)
    {
        var result = new List<byte[]>();
        foreach (var image in images ?? [])
        {
            try
            {
                var bytes = Convert.FromBase64String(image);
                if (bytes.Length == 0 || bytes.Length > MaxImageBytes) return null;
                result.Add(bytes);
            }
            catch (FormatException)
            {
                return null;
            }
        }
        return result;
    }

    public static IResult ModelMissing() =>
        Results.Json(new { message = "Máy chủ chưa cài mô hình nhận dạng khuôn mặt." }, statusCode: StatusCodes.Status503ServiceUnavailable);

    private static IResult MissingMember() => Results.NotFound(new { message = "Tài khoản chưa liên kết hồ sơ hội viên." });

    private static async Task<IResult> GetAsync(ClaimsPrincipal principal, FitGymDbContext db, IFaceService faces, CancellationToken ct)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, ct);
        if (member is null) return MissingMember();
        var s = await faces.GetStatusAsync(member.MaHoiVien, ct);
        return Results.Ok(new MemberFaceStatusDto(s.Enrolled, s.ConsentActive, s.EnrolledAt));
    }

    private static async Task<IResult> EnrollAsync(ClaimsPrincipal principal, FitGymDbContext db, IFaceService faces,
        MemberFaceEnrollRequest request, CancellationToken ct)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, ct);
        if (member is null) return MissingMember();
        if (request.ConsentVersion != FaceSettings.ConsentVersion)
            return Results.BadRequest(new { message = "Cần đồng ý đúng nội dung dùng khuôn mặt hiện hành." });
        var images = Decode(request.Images);
        if (images is null) return Results.BadRequest(new { message = "Ảnh không hợp lệ." });
        try
        {
            var result = await faces.EnrollAsync(member.MaHoiVien, images, request.ConsentVersion, ct);
            if (!result.Succeeded) return Results.BadRequest(new { message = result.Error });
        }
        catch (FileNotFoundException)
        {
            return ModelMissing();
        }
        var s = await faces.GetStatusAsync(member.MaHoiVien, ct);
        return Results.Ok(new MemberFaceStatusDto(s.Enrolled, s.ConsentActive, s.EnrolledAt));
    }

    private static async Task<IResult> WithdrawAsync(ClaimsPrincipal principal, FitGymDbContext db, IFaceService faces, CancellationToken ct)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, ct);
        if (member is null) return MissingMember();
        await faces.WithdrawAsync(member.MaHoiVien, ct);
        return Results.NoContent();
    }
}
