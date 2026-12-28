using System.Security.Claims;
using FitGym.Application.Features.Registrations;
using FitGym.Application.Features.Training;
using FitGym.Application.Models;
using FitGym.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;

namespace FitGym.Api.Features.Member;

public sealed record MemberPlanExerciseDto(int MaBaiTap, string TenBaiTap, string NhomCoChinh, int ThuTrongTuan, int ThuTu, int SoHiep, int SoLan, int SoLanToiDa, int NghiGiay, string? TenBuoi);
public sealed record MemberTrainingPlanDto(int MaKeHoach, string TenKeHoach, DateTime NgayBatDau, DateTime NgayKetThuc, IReadOnlyList<MemberPlanExerciseDto> BaiTap, string TrangThai, string? DieuKienTap,
    int PhutCardioMoiBuoi, MemberSafeLossDto? GiamCanAnToan);
/// Safe weight loss pace (CDC, NHS, NICE CG189: 0.5-1 kg a week) and the weeks it takes to reach the target weight; fat loss goal only.
public sealed record MemberSafeLossDto(decimal KgMoiTuanToiThieu, decimal KgMoiTuanToiDa, int? TuanToiThieu, int? TuanToiDa);
public sealed record MemberTrainingSessionDto(int MaBuoiTap, int MaKeHoach, DateTime NgayTap, int ThoiLuongPhut, string TrangThai, string? GhiChu, int LoggedSets);
public sealed record MemberAnalysisDto(int MaPhanTich, int MaBaiTap, int SoLanDemDuoc, string? NhanXet, decimal DoTinCay, DateTime NgayPhanTich, string PhienBanMoHinh);
public sealed record MemberNotificationDto(string Id, string Title, string Message, string Type, DateTime Date);
public sealed record MemberNoticeReadRequest(IReadOnlyList<string>? Ids);
public sealed record MemberProgressDto(string Period, int Completed, int Target, IReadOnlyList<MemberProgressWeekDto> Weeks);
public sealed record MemberProgressWeekDto(DateTime WeekStart, int Completed);

public static class MemberPlanEndpoints
{
    public static RouteGroupBuilder MapMemberPlanEndpoints(this RouteGroupBuilder group)
    {
        group.MapGet("/api/member/training-plans/current", CurrentAsync);
        group.MapPost("/api/member/training-plans/suggest", SuggestAsync);
        group.MapPost("/api/member/training-plans/{id:int}/apply", ApplyAsync);
        group.MapGet("/api/member/training-sessions", SessionsAsync);
        group.MapPost("/api/member/training-sessions/{id:int}/complete", CompleteAsync);
        group.MapGet("/api/member/training-sessions/{id:int}/analyses", AnalysesAsync);
        group.MapGet("/api/member/progress", ProgressAsync);
        group.MapGet("/api/member/notifications", NotificationsAsync);
        group.MapGet("/api/member/notifications/read", ReadNoticesAsync);
        group.MapPost("/api/member/notifications/read", MarkNoticesReadAsync);
        return group;
    }

    private static async Task<IResult> CurrentAsync(ClaimsPrincipal principal, FitGymDbContext db, IPlanSuggestionService plans, CancellationToken ct)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, ct);
        if (member is null) return MissingMember();
        var plan = await plans.GetCurrentAsync(member.MaHoiVien, DateTime.UtcNow.AddHours(7), ct);
        return plan is null ? Results.NoContent() : Results.Ok(ToDto(plan, await SafeLossAsync(member.MaHoiVien, db, ct)));
    }

    // Four weeks from today (UTC+7); the member previews the suggestion, then applies it.
    private static async Task<IResult> SuggestAsync(ClaimsPrincipal principal, FitGymDbContext db, IPlanSuggestionService plans, CancellationToken ct)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, ct);
        if (member is null) return MissingMember();
        var today = DateTime.UtcNow.AddHours(7).Date;
        var result = await plans.SuggestAsync(member.MaHoiVien, today, today.AddDays(27), ct);
        if (!result.Succeeded) return Results.BadRequest(new { message = result.Error });
        return Results.Ok(ToDto((await plans.GetAsync(result.Value!, ct))!, await SafeLossAsync(member.MaHoiVien, db, ct)));
    }

    private static async Task<IResult> ApplyAsync(ClaimsPrincipal principal, FitGymDbContext db, IPlanSuggestionService plans, int id, CancellationToken ct)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, ct);
        if (member is null) return MissingMember();
        var plan = await plans.GetAsync(id, ct);
        if (plan is null || plan.MemberId != member.MaHoiVien) return Results.NotFound(new { message = "Không tìm thấy kế hoạch." });
        var result = await plans.ApplyAsync(member.MaHoiVien, id, ct);
        if (!result.Succeeded) return Results.BadRequest(new { message = result.Error });
        return Results.Ok(ToDto((await plans.GetAsync(id, ct))!, await SafeLossAsync(member.MaHoiVien, db, ct)));
    }

    private static async Task<IResult> SessionsAsync(ClaimsPrincipal principal, FitGymDbContext db, IPlanSuggestionService plans, DateTime? from, DateTime? to, CancellationToken ct)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, ct);
        if (member is null) return MissingMember();
        if (!DateLimits.IsUsable(from) || !DateLimits.IsUsable(to))
            return Results.BadRequest(new { message = "Khoảng lịch tập không hợp lệ (tối đa 62 ngày)." });
        var start = from?.Date ?? DateTime.UtcNow.AddHours(7).Date;
        var end = to?.Date ?? start.AddDays(30);
        if (start > end || (end - start).TotalDays > 61)
            return Results.BadRequest(new { message = "Khoảng lịch tập không hợp lệ (tối đa 62 ngày)." });
        var rows = await plans.SessionsAsync(member.MaHoiVien, start, end, ct);
        return Results.Ok(rows.Select(ToDto));
    }

    private static async Task<IResult> CompleteAsync(ClaimsPrincipal principal, FitGymDbContext db, IPlanSuggestionService plans, int id, CancellationToken ct)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, ct);
        if (member is null) return MissingMember();
        var result = await plans.CompleteAsync(member.MaHoiVien, id, ct);
        if (!result.Succeeded)
            return result.Error == SessionWindow.ClosedMessage ? Results.BadRequest(new { message = result.Error }) : Results.NotFound(new { message = result.Error });
        var session = await plans.GetSessionAsync(member.MaHoiVien, id, ct);
        return Results.Ok(ToDto(session!));
    }

    private static async Task<IResult> AnalysesAsync(ClaimsPrincipal principal, FitGymDbContext db, IPlanSuggestionService plans, int id, CancellationToken ct)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, ct);
        if (member is null) return MissingMember();
        if (await plans.GetSessionAsync(member.MaHoiVien, id, ct) is null) return Results.NotFound(new { message = "Không tìm thấy buổi tập." });
        var rows = await db.KetQuaPhanTichAI.AsNoTracking().Where(x => x.MaBuoiTap == id).OrderByDescending(x => x.NgayPhanTich)
            .Select(x => new MemberAnalysisDto(x.MaPhanTich, x.MaBaiTap, x.SoLanDemDuoc, x.NhanXet, x.DoTinCay, x.NgayPhanTich, x.PhienBanMoHinh)).ToListAsync(ct);
        return Results.Ok(rows);
    }

    private static async Task<IResult> ProgressAsync(ClaimsPrincipal principal, FitGymDbContext db, IPlanSuggestionService plans, string? period, CancellationToken ct)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, ct);
        if (member is null) return MissingMember();
        if (period is not (null or "week" or "month")) return Results.BadRequest(new { message = "Kỳ thống kê phải là week hoặc month." });
        var today = DateTime.UtcNow.AddHours(7).Date;
        var start = period == "month" ? new DateTime(today.Year, today.Month, 1) : today.AddDays(-(((int)today.DayOfWeek + 6) % 7));
        var end = period == "month" ? start.AddMonths(1).AddDays(-1) : start.AddDays(6);
        var sessions = await plans.SessionsAsync(member.MaHoiVien, start, end, ct);
        var targetDays = await db.HoSoTapLuyen.AsNoTracking().Where(x => x.MaHoiVien == member.MaHoiVien).Select(x => (int?)x.SoNgayTuan).FirstOrDefaultAsync(ct) ?? 0;
        targetDays = Math.Min(targetDays, PlanRuleSettings.MaxDays); // 7 days/week is scheduled as 6.
        var weeks = new List<MemberProgressWeekDto>();
        var history = await plans.SessionsAsync(member.MaHoiVien, today.AddDays(-41), today, ct);
        for (var i = 5; i >= 0; i--)
        {
            var week = today.AddDays(-(((int)today.DayOfWeek + 6) % 7) - i * 7);
            weeks.Add(new MemberProgressWeekDto(week, history.Count(x => x.Status == SessionStatuses.Completed && x.Date.Date >= week && x.Date.Date < week.AddDays(7))));
        }
        return Results.Ok(new MemberProgressDto(period ?? "week", sessions.Count(x => x.Status == SessionStatuses.Completed),
            // A month holds days/7 weeks (4.0–4.4), not a flat 4.
            period == "month" ? (int)Math.Round(targetDays * DateTime.DaysInMonth(today.Year, today.Month) / 7.0) : targetDays, weeks));
    }

    private static async Task<IResult> NotificationsAsync(ClaimsPrincipal principal, FitGymDbContext db, CancellationToken ct)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, ct);
        if (member is null) return MissingMember();
        return Results.Ok(await BuildNoticesAsync(member, db, ct));
    }

    private static async Task<IResult> ReadNoticesAsync(ClaimsPrincipal principal, FitGymDbContext db, CancellationToken ct)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, ct);
        if (member is null) return MissingMember();
        return Results.Ok(await db.ThongBaoDaDoc.AsNoTracking().Where(x => x.MaHoiVien == member.MaHoiVien)
            .OrderBy(x => x.MaThongBao).Select(x => x.MaThongBao).ToListAsync(ct));
    }

    // Read state lives in THONG_BAO_DA_DOC so it follows the member to any phone. Only ids the member is shown now are
    // accepted, and rows for notices that dropped off the list are removed in the same SaveChanges (one transaction).
    private static async Task<IResult> MarkNoticesReadAsync(ClaimsPrincipal principal, FitGymDbContext db, MemberNoticeReadRequest request, CancellationToken ct)
    {
        var member = await MemberEndpoints.ResolveMemberAsync(principal, db, ct);
        if (member is null) return MissingMember();
        var ids = (request.Ids ?? []).Where(x => !string.IsNullOrWhiteSpace(x)).Select(x => x.Trim()).Distinct().ToList();
        if (ids.Count is 0 or > 100) return Results.BadRequest(new { message = "Cần từ 1 đến 100 mã thông báo." });
        var current = (await BuildNoticesAsync(member, db, ct)).Select(x => x.Id).ToHashSet();
        if (ids.Any(x => !current.Contains(x))) return Results.BadRequest(new { message = "Thông báo không thuộc danh sách của hội viên." });
        var stored = await db.ThongBaoDaDoc.Where(x => x.MaHoiVien == member.MaHoiVien).ToListAsync(ct);
        db.ThongBaoDaDoc.RemoveRange(stored.Where(x => !current.Contains(x.MaThongBao)));
        var now = DateTime.UtcNow;
        db.ThongBaoDaDoc.AddRange(ids.Where(x => stored.All(s => s.MaThongBao != x))
            .Select(x => new ThongBaoDaDoc { MaHoiVien = member.MaHoiVien, MaThongBao = x, NgayDoc = now }));
        try { await db.SaveChangesAsync(ct); }
        catch (DbUpdateException)
        {
            // A second phone marked the same notice at the same moment: PK_THONG_BAO_DA_DOC kept one row, which is the wanted state.
            var saved = await db.ThongBaoDaDoc.AsNoTracking().CountAsync(x => x.MaHoiVien == member.MaHoiVien && ids.Contains(x.MaThongBao), ct);
            if (saved != ids.Count) throw;
        }
        return Results.NoContent();
    }

    private static async Task<List<MemberNotificationDto>> BuildNoticesAsync(HoiVien member, FitGymDbContext db, CancellationToken ct)
    {
        var today = DateTime.UtcNow.AddHours(7).Date;
        var rows = new List<MemberNotificationDto>();
        var registrationIds = await db.DangKyGoiTap.AsNoTracking().Where(x => x.MaHoiVien == member.MaHoiVien).Select(x => x.MaDangKy).ToListAsync(ct);
        var payments = await db.ThanhToan.AsNoTracking().Where(x => x.MaDangKy != null && registrationIds.Contains(x.MaDangKy.Value) && x.NgayThanhToan >= DateTime.UtcNow.AddDays(-30)).ToListAsync(ct);
        foreach (var payment in payments.Where(x => x.TrangThai is PaymentStatuses.Pending or PaymentStatuses.Succeeded))
            rows.Add(new MemberNotificationDto("payment-" + payment.MaThanhToan, "Thanh toán", payment.TrangThai == PaymentStatuses.Succeeded ? "Thanh toán đã được xác nhận." : "Thanh toán đang chờ xác nhận.", "payment", payment.NgayThanhToan.AddHours(7)));
        var registrations = await db.DangKyGoiTap.AsNoTracking().Where(x => x.MaHoiVien == member.MaHoiVien).ToListAsync(ct);
        var paidIds = (await db.ThanhToan.AsNoTracking().Where(x => x.MaDangKy != null && registrationIds.Contains(x.MaDangKy.Value) && x.TrangThai == PaymentStatuses.Succeeded)
            .Select(x => x.MaDangKy!.Value).Distinct().ToListAsync(ct)).ToHashSet();
        // Only the last paid package can run out on the member: after a renewal the earlier one ending is not news.
        var last = registrations.Where(x => RegistrationValidity.Evaluate(x.TrangThai, x.NgayBatDau, x.NgayKetThuc, paidIds.Contains(x.MaDangKy), today)
            is RegistrationValidity.Usable or RegistrationValidity.NotStarted or RegistrationValidity.Expired).MaxBy(x => x.NgayKetThuc);
        if (last is { } registration && registration.NgayBatDau.Date <= today && registration.NgayKetThuc.Date <= today.AddDays(7))
            rows.Add(new MemberNotificationDto("registration-" + registration.MaDangKy, "Gói tập", registration.NgayKetThuc.Date < today ? "Gói tập đã hết hạn." : "Gói tập sắp hết hạn.", "subscription", registration.NgayKetThuc));
        var approvedPlans = await db.KeHoachTapLuyen.AsNoTracking().Where(x => x.MaHoiVien == member.MaHoiVien && x.NgayDuyet >= DateTime.UtcNow.AddDays(-30))
            .Select(x => new { x.MaKeHoach, x.NgayDuyet }).ToListAsync(ct);
        foreach (var plan in approvedPlans)
            rows.Add(new MemberNotificationDto("plan-" + plan.MaKeHoach, "Kế hoạch tập", "Kế hoạch tập mới đã được áp dụng.", "plan", plan.NgayDuyet!.Value.AddHours(7)));
        return rows.OrderByDescending(x => x.Date).ToList();
    }

    private static MemberTrainingPlanDto ToDto(TrainingPlan plan, MemberSafeLossDto? safeLoss) => new(plan.Id, plan.Title, plan.Start, plan.End,
        plan.Exercises.Select(x => new MemberPlanExerciseDto(x.ExerciseId, x.Name, x.MuscleGroup, x.Weekday, x.Order, x.Sets, x.Reps, x.RepsMax, x.RestSeconds, x.DayName)).ToList(),
        plan.Status, plan.Conditions, plan.CardioMinutes, safeLoss);

    private static async Task<MemberSafeLossDto?> SafeLossAsync(int memberId, FitGymDbContext db, CancellationToken ct)
    {
        var target = await db.HoSoTapLuyen.AsNoTracking().Where(x => x.MaHoiVien == memberId && x.MucTieu == "Giảm mỡ")
            .Select(x => new { x.CanNangMucTieuKg }).FirstOrDefaultAsync(ct);
        if (target is null) return null;
        var weight = await db.ChiSoCoThe.AsNoTracking().Where(x => x.MaHoiVien == memberId).OrderByDescending(x => x.NgayDo).ThenByDescending(x => x.MaChiSo)
            .Select(x => (decimal?)x.CanNangKg).FirstOrDefaultAsync(ct);
        var toLose = weight - target.CanNangMucTieuKg;
        return toLose > 0 ? new(0.5m, 1m, (int)Math.Ceiling(toLose.Value), (int)Math.Ceiling(toLose.Value / 0.5m)) : new(0.5m, 1m, null, null);
    }
    private static MemberTrainingSessionDto ToDto(TrainingSession session) => new(session.Id, session.PlanId, session.Date, session.DurationMinutes, session.Status, session.Note, session.LoggedSets);
    private static IResult MissingMember() => Results.NotFound(new { message = "Tài khoản chưa liên kết hồ sơ hội viên." });
}
