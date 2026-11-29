using System.Diagnostics;
using Microsoft.AspNetCore.Mvc;
using FitGym.Web.Models;
using Microsoft.AspNetCore.Authorization;
using FitGym.Application.Features.CheckIns;
using FitGym.Application.Features.Registrations;
using FitGym.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;

namespace FitGym.Web.Controllers;

[Authorize(Roles = FitGym.Application.Security.FitGymRoles.AllCsv)]
public class HomeController : Controller
{
    private readonly ILogger<HomeController> _logger;
    private readonly ICheckInService _checkIns;
    private readonly FitGymDbContext _db;

    public HomeController(ILogger<HomeController> logger, ICheckInService checkIns, FitGymDbContext db)
    {
        _logger = logger;
        _checkIns = checkIns;
        _db = db;
    }

    public async Task<IActionResult> Index(string? period, DateTime? date, CancellationToken cancellationToken)
    {
        // Desk staff start their shift at the check-in desk; the dashboard is a manager view.
        if (!User.IsInRole(FitGym.Application.Security.FitGymRoles.QuanLy)) return RedirectToAction("Index", "CheckIns");
        if (!ValidDate(date)) return BadRequest("Ngày thống kê không hợp lệ.");
        return View(await LoadAsync(period, date, cancellationToken));
    }

    [HttpGet]
    [Authorize(Roles = FitGym.Application.Security.FitGymRoles.QuanLy)]
    [ResponseCache(NoStore = true, Location = ResponseCacheLocation.None)]
    public async Task<IActionResult> Snapshot(string? period, DateTime? date, CancellationToken cancellationToken)
    {
        if (!ValidDate(date)) return BadRequest("Ngày thống kê không hợp lệ.");
        return PartialView("_OperationsSnapshot", await LoadAsync(period, date, cancellationToken));
    }

    private bool ValidDate(DateTime? date) => ModelState.IsValid && (!date.HasValue || date.Value.Year is >= 2000 and <= 2100);
    private static DateTime VietnamToday => DateTimeOffset.UtcNow.ToOffset(TimeSpan.FromHours(7)).Date;

    private async Task<OperationsDashboardViewModel> LoadAsync(string? period, DateTime? date, CancellationToken cancellationToken)
    {
        var today = VietnamToday;
        var anchor = (date ?? today).Date;
        var month = period == OperationsDashboardViewModel.Month;
        // Weeks run Monday to Sunday; months are calendar months. Day i of this period sits next to day i of the previous one.
        var from = month ? new DateTime(anchor.Year, anchor.Month, 1) : anchor.AddDays(-(((int)anchor.DayOfWeek + 6) % 7));
        var previousFrom = month ? from.AddMonths(-1) : from.AddDays(-7);
        var length = month ? DateTime.DaysInMonth(from.Year, from.Month) : 7;
        var previousLength = month ? DateTime.DaysInMonth(previousFrom.Year, previousFrom.Month) : 7;
        var to = from.AddDays(length - 1);
        // Only days that already happened are compared, so a half-finished week is not set against a full one.
        var elapsed = today < from ? 0 : today > to ? length : (today - from).Days + 1;
        var previousElapsed = elapsed == length ? previousLength : Math.Min(elapsed, previousLength);
        int.TryParse(User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value, out var accountId);

        // Payments are stored in UTC; dashboard days are Vietnam calendar days. Check-ins are stored in local time.
        var payments = await _db.ThanhToan.AsNoTracking()
            .Where(p => p.TrangThai == PaymentStatuses.Succeeded && p.NgayThanhToan >= previousFrom.AddHours(-7) && p.NgayThanhToan < to.AddDays(1).AddHours(-7))
            .Select(p => new { p.MaDangKy, p.SoTien, Day = p.NgayThanhToan.AddHours(7).Date })
            .ToListAsync(cancellationToken);
        var revenueByDay = payments.GroupBy(p => p.Day).ToDictionary(g => g.Key, g => g.Sum(x => x.SoTien));
        var visitsByDay = await _db.LichSuCheckIn.AsNoTracking()
            .Where(c => c.TrangThai == CheckInStatuses.Succeeded && c.ThoiGianVao >= previousFrom && c.ThoiGianVao < to.AddDays(1))
            .GroupBy(c => c.ThoiGianVao.Date).Select(g => new { Day = g.Key, Count = g.Count() })
            .ToDictionaryAsync(x => x.Day, x => x.Count, cancellationToken);
        // New = not a renewal and not a walk-in day pass, counted on the day it was paid.
        var paidIds = payments.Where(p => p.MaDangKy != null).Select(p => p.MaDangKy!.Value).Distinct().ToList();
        var newIds = (await _db.DangKyGoiTap.AsNoTracking()
            .Where(r => paidIds.Contains(r.MaDangKy) && r.MaDangKyGoc == null && r.TrangThai != RegistrationStatuses.Cancelled
                && !_db.HoiVien.Any(m => m.MaHoiVien == r.MaHoiVien && m.LaHeThong))
            .Select(r => r.MaDangKy).ToListAsync(cancellationToken)).ToHashSet();
        var newPaidDays = payments.Where(p => p.MaDangKy != null && newIds.Contains(p.MaDangKy.Value))
            .GroupBy(p => p.MaDangKy!.Value).Select(g => g.Min(x => x.Day)).ToList();

        PeriodTotals Totals(DateTime start, int days) => new(
            Enumerable.Range(0, days).Sum(i => visitsByDay.GetValueOrDefault(start.AddDays(i))),
            Enumerable.Range(0, days).Sum(i => revenueByDay.GetValueOrDefault(start.AddDays(i))),
            newPaidDays.Count(d => d >= start && d < start.AddDays(days)));
        var days = Enumerable.Range(0, length).Select(i =>
        {
            var day = from.AddDays(i);
            DateTime? previousDay = i < previousLength ? previousFrom.AddDays(i) : null;
            return new CompareDay(day, visitsByDay.GetValueOrDefault(day), revenueByDay.GetValueOrDefault(day), previousDay,
                previousDay is DateTime p ? visitsByDay.GetValueOrDefault(p) : 0, previousDay is DateTime q ? revenueByDay.GetValueOrDefault(q) : 0, day > today);
        }).ToList();

        var pendingQuery =
            from p in _db.ThanhToan.AsNoTracking()
            join r in _db.DangKyGoiTap.AsNoTracking() on p.MaDangKy equals r.MaDangKy
            join m in _db.HoiVien.AsNoTracking() on r.MaHoiVien equals m.MaHoiVien
            join g in _db.GoiTap.AsNoTracking() on r.MaGoiTap equals g.MaGoiTap
            where p.TrangThai == PaymentStatuses.Pending && p.PhuongThuc == PaymentMethods.Qr
            select new { r.MaDangKy, m.HoTen, g.TenGoi, p.SoTien, p.NgayThanhToan };
        // Package and day-pass QR waiting for money; counter-sale QR is handled on the Sales page.
        var pendingCount = await pendingQuery.CountAsync(cancellationToken);
        var pending = (await pendingQuery.OrderByDescending(x => x.NgayThanhToan).Take(5).ToListAsync(cancellationToken))
            .Select(x => new PendingQrPayment(x.MaDangKy, x.HoTen, x.TenGoi, x.SoTien, x.NgayThanhToan.AddHours(7))).ToList();

        // Latest check-ins of the last elapsed day of the period (today while the period is running).
        var recentDay = today < to ? today : to;
        var history = await _checkIns.GetHistoryAsync(recentDay, null, cancellationToken);
        return new OperationsDashboardViewModel
        {
            Period = month ? OperationsDashboardViewModel.Month : OperationsDashboardViewModel.Week,
            Date = anchor,
            From = from,
            To = to,
            PreviousFrom = previousFrom,
            TrackToday = today >= from && today <= to,
            HasNext = to < today,
            Current = Totals(from, elapsed),
            Previous = Totals(previousFrom, previousElapsed),
            Days = days,
            PendingQrCount = pendingCount,
            PendingQr = pending,
            CurrentAccountId = accountId,
            EmployeeProfileMissing = !await _db.NhanVien.AsNoTracking().AnyAsync(x => x.MaTaiKhoan == accountId, cancellationToken),
            Recent = history.Where(x => x.TrangThai == CheckInStatuses.Succeeded).OrderByDescending(x => x.ThoiGianVao).Take(8).ToList()
        };
    }

    [ResponseCache(Duration = 0, Location = ResponseCacheLocation.None, NoStore = true)]
    public IActionResult Error()
    {
        return View(new ErrorViewModel { RequestId = Activity.Current?.Id ?? HttpContext.TraceIdentifier });
    }
}
