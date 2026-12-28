using FitGym.Application.Features.Registrations;
using FitGym.Application.Models;
using FitGym.Application.Security;
using FitGym.Infrastructure.Persistence;
using FitGym.Web.Features.Shared;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace FitGym.Web.Features.Shifts;

// Shift close: what this employee took since the last close (or since their first payment, if they never closed),
// the cash actually counted in the drawer, and the difference. No "open shift" step.
[Authorize(Roles = FitGymRoles.AllCsv)]
public sealed class ShiftsController(
    FitGymDbContext db,
    CurrentEmployeeService currentEmployee,
    SignInManager<AppUser> signInManager,
    UserManager<AppUser> userManager,
    IStaffPinService staffPinService) : Controller
{
    [HttpGet]
    public async Task<IActionResult> Index(bool logoutAfterClose = false, CancellationToken cancellationToken = default)
    {
        var employeeId = await currentEmployee.GetEmployeeIdAsync(User, cancellationToken);
        if (!employeeId.HasValue) return View(new ShiftViewModel { NoEmployee = true });
        var open = await OpenShiftAsync(employeeId.Value, DateTime.UtcNow, cancellationToken);
        var manager = User.IsInRole(FitGymRoles.QuanLy);
        var history = await (from c in db.CaLam.AsNoTracking()
                             join e in db.NhanVien.AsNoTracking() on c.MaNhanVien equals e.MaNhanVien
                             where manager || c.MaNhanVien == employeeId.Value
                             orderby c.DenLuc descending
                             select new ShiftRow(c.MaCa, e.HoTen, c.TuLuc.AddHours(7), c.DenLuc.AddHours(7), c.TienMatHeThong, c.TienMatThucDem, c.ChenhLech, c.QrHeThong, c.GhiChu))
            .Take(30).ToListAsync(cancellationToken);
        return View(new ShiftViewModel { Open = open, History = history, IsManager = manager, LogoutAfterClose = logoutAfterClose });
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> Close(decimal tienMatThucDem, string? ghiChu, long periodStart, bool logoutAfterClose = false, CancellationToken cancellationToken = default)
    {
        var employeeId = await currentEmployee.GetEmployeeIdAsync(User, cancellationToken);
        if (!employeeId.HasValue) { TempData["Error"] = "Tài khoản chưa liên kết hồ sơ nhân viên đang hoạt động."; return RedirectToAction(nameof(Index)); }
        if (tienMatThucDem < 0) { TempData["Error"] = "Tiền mặt đếm được không thể âm."; return RedirectToAction(nameof(Index)); }
        var open = await OpenShiftAsync(employeeId.Value, DateTime.UtcNow, cancellationToken);
        // The form carries the period start it showed; if that period was closed meanwhile (Back, second tab), record nothing.
        if (periodStart != open.FromUtc.Ticks)
        {
            TempData["Error"] = "Ca này đã được chốt. Đây là ca mới, hãy kiểm tra lại số tiền trước khi chốt.";
            return RedirectToAction(nameof(Index));
        }
        var note = string.IsNullOrWhiteSpace(ghiChu) ? null : ghiChu.Trim();
        if (note is null && tienMatThucDem != open.Cash)
        {
            TempData["Error"] = $"Tiền đếm được lệch {VndMoney.Format(tienMatThucDem - open.Cash)} so với hệ thống. Nhập lý do chênh lệch vào ô Ghi chú rồi chốt lại.";
            return RedirectToAction(nameof(Index), new { logoutAfterClose });
        }
        var shift = new CaLam
        {
            MaNhanVien = employeeId.Value, TuLuc = open.FromUtc, DenLuc = open.ToUtc,
            TienMatHeThong = open.Cash, TienMatThucDem = tienMatThucDem,
            QrHeThong = open.Qr, GhiChu = note is { Length: > 500 } ? note[..500] : note
        };
        db.CaLam.Add(shift);
        try { await db.SaveChangesAsync(cancellationToken); }
        catch (DbUpdateException)
        {
            // Unique (MaNhanVien, TuLuc): a simultaneous close of the same period already won.
            TempData["Error"] = "Ca này vừa được chốt ở nơi khác.";
            return RedirectToAction(nameof(Index));
        }
        await AuditTrail.WriteAsync(db, User, "Chốt ca", "Ca làm", shift.MaCa,
            $"Tiền mặt hệ thống {VndMoney.Format(shift.TienMatHeThong)}, đếm được {VndMoney.Format(shift.TienMatThucDem)}, chênh lệch {VndMoney.Format(shift.ChenhLech)}", cancellationToken);
        if (logoutAfterClose)
        {
            var user = await userManager.GetUserAsync(User);
            if (user is not null)
            {
                var role = User.IsInRole(FitGymRoles.QuanLy) ? FitGymRoles.QuanLy : FitGymRoles.NhanVien;
                var ip = HttpContext.Connection.RemoteIpAddress?.ToString() ?? "unknown";
                await staffPinService.RecordLogoutAsync(user.Id, role, ip, cancellationToken);
            }
            await signInManager.SignOutAsync();
            return RedirectToAction("Login", "Account");
        }
        TempData["Success"] = shift.ChenhLech == 0 ? "Đã chốt ca, tiền mặt khớp." : $"Đã chốt ca, chênh lệch {VndMoney.Format(shift.ChenhLech)}.";
        return RedirectToAction(nameof(Index));
    }

    // Payments are stored in UTC. The period starts at the last close, however long ago, so a forgotten close never hides money.
    private async Task<OpenShift> OpenShiftAsync(int employeeId, DateTime nowUtc, CancellationToken cancellationToken)
    {
        var vnMidnightUtc = DateTimeOffset.UtcNow.ToOffset(TimeSpan.FromHours(7)).Date.AddHours(-7);
        var lastClose = await db.CaLam.AsNoTracking().Where(x => x.MaNhanVien == employeeId).MaxAsync(x => (DateTime?)x.DenLuc, cancellationToken);
        var from = vnMidnightUtc;
        if (lastClose.HasValue) from = lastClose.Value;
        else
        {
            var firstPaid = await db.ThanhToan.AsNoTracking().Where(x => x.MaNhanVien == employeeId && x.TrangThai == PaymentStatuses.Succeeded)
                .MinAsync(x => (DateTime?)x.NgayThanhToan, cancellationToken);
            if (firstPaid < from) from = firstPaid.Value;
        }
        var paid = await db.ThanhToan.AsNoTracking()
            .Where(x => x.MaNhanVien == employeeId && x.TrangThai == PaymentStatuses.Succeeded && x.NgayThanhToan >= from && x.NgayThanhToan < nowUtc)
            .Select(x => new
            {
                x.PhuongThuc, x.SoTien, x.NgayThanhToan, Goods = x.MaPhieuKho != null,
                DayPass = db.DangKyGoiTap.Any(r => r.MaDangKy == x.MaDangKy && db.GoiTap.Any(g => g.MaGoiTap == r.MaGoiTap && g.ThoiHanThang == 0 && g.ThoiHanNgay > 0)),
                Renewal = db.DangKyGoiTap.Any(r => r.MaDangKy == x.MaDangKy && r.MaDangKyGoc != null)
            })
            .ToListAsync(cancellationToken);
        var sources = ShiftSource.All.Select(source =>
        {
            var rows = paid.Where(x => (x.Goods ? "banhang" : x.DayPass ? "vengay" : x.Renewal ? "giahan" : "dangky") == source.Key).ToList();
            return source with
            {
                Count = rows.Count,
                Cash = rows.Where(x => x.PhuongThuc == PaymentMethods.Cash).Sum(x => x.SoTien),
                Qr = rows.Where(x => x.PhuongThuc == PaymentMethods.Qr).Sum(x => x.SoTien)
            };
        }).ToList();
        return new OpenShift(from, nowUtc, sources.Sum(x => x.Cash), sources.Sum(x => x.Qr), paid.Count, sources,
            paid.Where(x => x.NgayThanhToan < vnMidnightUtc).Min(x => (DateTime?)x.NgayThanhToan));
    }
}

public sealed record OpenShift(DateTime FromUtc, DateTime ToUtc, decimal Cash, decimal Qr, int Count, IReadOnlyList<ShiftSource> Sources, DateTime? CarriedFromUtc);

// Where the shift's money came from: a goods sale, a walk-in day pass, a renewal, otherwise a new registration.
public sealed record ShiftSource(string Key, string Name, int Count = 0, decimal Cash = 0, decimal Qr = 0)
{
    public static readonly IReadOnlyList<ShiftSource> All =
        [new("dangky", "Đăng ký mới"), new("giahan", "Gia hạn"), new("banhang", "Bán hàng tại quầy"), new("vengay", "Vé ngày")];
}
public sealed record ShiftRow(int Id, string Employee, DateTime From, DateTime To, decimal SystemCash, decimal CountedCash, decimal Difference, decimal Qr, string? Note);

public sealed class ShiftViewModel
{
    public bool NoEmployee { get; init; }
    public bool IsManager { get; init; }
    public bool LogoutAfterClose { get; init; }
    public OpenShift? Open { get; init; }
    public IReadOnlyList<ShiftRow> History { get; init; } = [];
}
