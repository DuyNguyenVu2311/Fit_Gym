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

    public async Task<IActionResult> Index(DateTime? date, CancellationToken cancellationToken)
    {
        // Desk staff start their shift at the check-in desk; the dashboard is a manager view.
        if (!User.IsInRole(FitGym.Application.Security.FitGymRoles.QuanLy)) return RedirectToAction("Index", "CheckIns");
        if (!ValidDate(date)) return BadRequest("Ngày thống kê không hợp lệ.");
        return View(await LoadAsync(date, cancellationToken));
    }

    [HttpGet]
    [Authorize(Roles = FitGym.Application.Security.FitGymRoles.QuanLy)]
    [ResponseCache(NoStore = true, Location = ResponseCacheLocation.None)]
    public async Task<IActionResult> Snapshot(DateTime? date, CancellationToken cancellationToken)
    {
        if (!ValidDate(date)) return BadRequest("Ngày thống kê không hợp lệ.");
        return PartialView("_OperationsSnapshot", await LoadAsync(date, cancellationToken));
    }

    private bool ValidDate(DateTime? date) => ModelState.IsValid && (!date.HasValue || (date.Value.Date <= DateTime.MaxValue.Date.AddDays(-4) && date.Value.Date >= DateTime.MinValue.AddDays(TrendDays)));
    private static DateTime VietnamToday => DateTimeOffset.UtcNow.ToOffset(TimeSpan.FromHours(7)).Date;

    private const int TrendDays = 30;

    private async Task<OperationsDashboardViewModel> LoadAsync(DateTime? date, CancellationToken cancellationToken)
    {
        var today = VietnamToday;
        var selected = (date ?? today).Date;
        var history = await _checkIns.GetHistoryAsync(selected, null, cancellationToken);
        var entries = history.Where(x => x.TrangThai == CheckInStatuses.Succeeded).ToList();
        int.TryParse(User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value, out var accountId);

        // Payments are stored in UTC; the dashboard day is a Vietnam calendar day.
        var trendStart = selected.AddDays(1 - TrendDays);
        var dayStartUtc = selected.AddHours(-7);
        var payments = await _db.ThanhToan.AsNoTracking()
            .Where(p => p.NgayThanhToan >= trendStart.AddHours(-7) && p.NgayThanhToan < dayStartUtc.AddDays(1))
            .Select(p => new { p.MaDangKy, p.SoTien, p.TrangThai, Day = p.NgayThanhToan.AddHours(7).Date })
            .ToListAsync(cancellationToken);
        // Package charges carry MaDangKy, counter sales carry MaPhieuKho; the dashboard shows both, split.
        var paidOnDate = payments.Where(p => p.Day == selected && p.TrangThai == PaymentStatuses.Succeeded && p.MaDangKy != null).ToList();
        var goodsOnDate = payments.Where(p => p.Day == selected && p.TrangThai == PaymentStatuses.Succeeded && p.MaDangKy == null).Sum(p => p.SoTien);

        // New = not a renewal (no MaDangKyGoc) and paid on this day. Confirming a QR stamps NgayThanhToan with the
        // confirmation time, so counting pending charges would move the figure to another day after the fact.
        var chargedToday = paidOnDate.Select(p => p.MaDangKy!.Value).Distinct().ToList();
        var newRegistrations = await _db.DangKyGoiTap.AsNoTracking()
            .CountAsync(r => chargedToday.Contains(r.MaDangKy) && r.MaDangKyGoc == null && r.TrangThai != RegistrationStatuses.Cancelled
                && !_db.HoiVien.Any(m => m.MaHoiVien == r.MaHoiVien && m.LaHeThong), cancellationToken);

        var visitsByDay = await _db.LichSuCheckIn.AsNoTracking()
            .Where(c => c.TrangThai == CheckInStatuses.Succeeded && c.ThoiGianVao >= trendStart && c.ThoiGianVao < selected.AddDays(1))
            .GroupBy(c => c.ThoiGianVao.Date).Select(g => new { Day = g.Key, Count = g.Count() })
            .ToDictionaryAsync(x => x.Day, x => x.Count, cancellationToken);
        var revenueByDay = payments.Where(p => p.TrangThai == PaymentStatuses.Succeeded)
            .GroupBy(p => p.Day).ToDictionary(g => g.Key, g => g.Sum(x => x.SoTien));
        var trend = Enumerable.Range(0, TrendDays).Select(i => trendStart.AddDays(i))
            .Select(d => new TrendDay(d, visitsByDay.GetValueOrDefault(d), revenueByDay.GetValueOrDefault(d)))
            .ToList();

        var pendingQuery =
            from p in _db.ThanhToan.AsNoTracking()
            join r in _db.DangKyGoiTap.AsNoTracking() on p.MaDangKy equals r.MaDangKy
            join m in _db.HoiVien.AsNoTracking() on r.MaHoiVien equals m.MaHoiVien
            join g in _db.GoiTap.AsNoTracking() on r.MaGoiTap equals g.MaGoiTap
            where p.TrangThai == PaymentStatuses.Pending && p.PhuongThuc == PaymentMethods.Qr
            select new { p.MaThanhToan, m.HoTen, g.TenGoi, p.SoTien, p.NgayThanhToan };
        // Count every QR charge waiting for money (packages, day passes and counter sales) — the ledger pins all of them.
        var pendingCount = await _db.ThanhToan.AsNoTracking().CountAsync(p => p.TrangThai == PaymentStatuses.Pending && p.PhuongThuc == PaymentMethods.Qr, cancellationToken);
        var pending = (await pendingQuery.OrderByDescending(x => x.NgayThanhToan).Take(5).ToListAsync(cancellationToken))
            .Select(x => new PendingQrPayment(x.MaThanhToan, x.HoTen, x.TenGoi, x.SoTien, x.NgayThanhToan.AddHours(7))).ToList();

        // Usable memberships: active, paid, and covering the selected day.
        var activeMembers = await (
            from r in _db.DangKyGoiTap.AsNoTracking()
            join m in _db.HoiVien.AsNoTracking() on r.MaHoiVien equals m.MaHoiVien
            where r.TrangThai == RegistrationStatuses.Active && r.NgayBatDau <= selected && r.NgayKetThuc >= selected
                  && m.TrangThai == FitGym.Application.Features.Members.MemberStatuses.Active && !m.LaHeThong
                  && _db.ThanhToan.Any(p => p.MaDangKy == r.MaDangKy && p.TrangThai == PaymentStatuses.Succeeded)
            select r.MaHoiVien).Distinct().CountAsync(cancellationToken);

        return new OperationsDashboardViewModel
        {
            RevenueOnDate = paidOnDate.Sum(x => x.SoTien),
            GoodsRevenueOnDate = goodsOnDate,
            PaidOnDate = paidOnDate.Count,
            NewRegistrations = newRegistrations,
            PendingQrCount = pendingCount,
            PendingQr = pending,
            ActiveMemberships = activeMembers,
            Trend = trend,
            Date = selected,
            TrackToday = selected == today,
            CurrentAccountId = accountId,
            EmployeeProfileMissing = !await _db.NhanVien.AsNoTracking().AnyAsync(x => x.MaTaiKhoan == accountId, cancellationToken),
            Total = entries.Count,
            Recent = entries.OrderByDescending(x => x.ThoiGianVao).Take(8).ToList()
        };
    }

    [ResponseCache(Duration = 0, Location = ResponseCacheLocation.None, NoStore = true)]
    public IActionResult Error()
    {
        return View(new ErrorViewModel { RequestId = Activity.Current?.Id ?? HttpContext.TraceIdentifier });
    }
}
