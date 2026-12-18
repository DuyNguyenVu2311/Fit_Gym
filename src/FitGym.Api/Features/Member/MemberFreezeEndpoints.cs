using System.Globalization;
using System.Security.Claims;
using FitGym.Application.Features.Freezes;
using FitGym.Application.Features.Payments;
using FitGym.Application.Features.Registrations;
using FitGym.Infrastructure.Identity;
using FitGym.Infrastructure.Persistence;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;

namespace FitGym.Api.Features.Member;

public sealed record MemberFreezeRequest(string? Start, int Days, string? Reason);
public sealed record MemberFreezeDto(int Id, int RegistrationId, string PackageName, DateTime Start, int Days, string? Reason, string Status, DateTime CreatedAt);

public static class MemberFreezeEndpoints
{
    public static IEndpointRouteBuilder MapMemberFreezeEndpoints(this IEndpointRouteBuilder endpoints)
    {
        var group = endpoints.MapGroup(string.Empty).RequireAuthorization();
        group.AddEndpointFilter(async (context, next) =>
        {
            var users = context.HttpContext.RequestServices.GetRequiredService<UserManager<AppUser>>();
            return await AccountSession.IsCurrentAsync(context.HttpContext.User, users) ? await next(context) : Results.Unauthorized();
        });
        group.MapGet("/api/member/freezes", GetAsync);
        group.MapPost("/api/member/freezes", RequestAsync);
        return endpoints;
    }

    private static async Task<IResult> GetAsync(ClaimsPrincipal principal, FitGymDbContext db, CancellationToken cancellationToken)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, cancellationToken);
        if (member is null) return Results.NotFound(new { message = "Tài khoản chưa liên kết hồ sơ hội viên." });
        var rows = await (from freeze in db.BaoLuu.AsNoTracking()
                          join registration in db.DangKyGoiTap.AsNoTracking() on freeze.MaDangKy equals registration.MaDangKy
                          join package in db.GoiTap.AsNoTracking() on registration.MaGoiTap equals package.MaGoiTap
                          where registration.MaHoiVien == member.MaHoiVien
                          orderby freeze.NgayTao descending
                          select new MemberFreezeDto(freeze.MaBaoLuu, registration.MaDangKy, package.TenGoi,
                              freeze.NgayBatDau, freeze.SoNgay, freeze.LyDo, freeze.TrangThai, freeze.NgayTao.AddHours(7)))
            .Take(100).ToListAsync(cancellationToken);
        return Results.Ok(rows);
    }

    private static async Task<IResult> RequestAsync(ClaimsPrincipal principal, FitGymDbContext db, IFreezeService freezes,
        MemberFreezeRequest request, CancellationToken cancellationToken)
    {
        if (request.Start is null || !DateTime.TryParseExact(request.Start, "yyyy-MM-dd", CultureInfo.InvariantCulture,
                DateTimeStyles.None, out var start))
            return Results.BadRequest(new { message = "Ngày bắt đầu cần theo định dạng yyyy-MM-dd." });
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, cancellationToken);
        if (member is null) return Results.NotFound(new { message = "Tài khoản chưa liên kết hồ sơ hội viên." });
        var today = DateTime.UtcNow.AddHours(7).Date;
        var registrationId = await (from registration in db.DangKyGoiTap.AsNoTracking()
                                    join payment in db.ThanhToan.AsNoTracking() on registration.MaDangKy equals payment.MaDangKy
                                    where registration.MaHoiVien == member.MaHoiVien && registration.TrangThai == RegistrationStatuses.Active
                                        && registration.NgayBatDau <= today && registration.NgayKetThuc >= today
                                        && payment.TrangThai == PaymentStatuses.Succeeded
                                    orderby registration.NgayKetThuc descending, registration.MaDangKy descending
                                    select (int?)registration.MaDangKy).FirstOrDefaultAsync(cancellationToken);
        if (registrationId is null)
            return Results.BadRequest(new { message = "Chưa có gói tập đã thanh toán và đang hiệu lực để yêu cầu bảo lưu." });
        var result = await freezes.RequestMemberAsync(registrationId.Value, member.MaHoiVien, start, request.Days, request.Reason, cancellationToken);
        return result.Succeeded
            ? Results.Created($"/api/member/freezes/{result.Value}", new { id = result.Value })
            : Results.BadRequest(new { message = result.Error });
    }
}