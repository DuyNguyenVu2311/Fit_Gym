using FitGym.Application.Features.Registrations;
using FitGym.Application.Models;
using FitGym.Application.Security;
using FitGym.Infrastructure.Persistence;
using FitGym.Web.Features.Shared;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace FitGym.Web.Features.Shifts;

// Shift close: what this employee took since the last close (or since 00:00 Vietnam time today),
// the cash actually counted in the drawer, and the difference. No "open shift" step.
[Authorize(Roles = FitGymRoles.AllCsv)]
public sealed class ShiftsController(FitGymDbContext db, CurrentEmployeeService currentEmployee) : Controller
{
    [HttpGet]
    public async Task<IActionResult> Index(CancellationToken cancellationToken)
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
        return View(new ShiftViewModel { Open = open, History = history, IsManager = manager });
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> Close(decimal tienMatThucDem, string? ghiChu, long periodStart, CancellationToken cancellationToken)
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
        var shift = new CaLam
        {
            MaNhanVien = employeeId.Value, TuLuc = open.FromUtc, DenLuc = open.ToUtc,
            TienMatHeThong = open.Cash, TienMatThucDem = tienMatThucDem, ChenhLech = tienMatThucDem - open.Cash,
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
        TempData["Success"] = shift.ChenhLech == 0 ? "Đã chốt ca, tiền mặt khớp." : $"Đã chốt ca, chênh lệch {VndMoney.Format(shift.ChenhLech)}.";
        return RedirectToAction(nameof(Index));
    }

    // Payments are stored in UTC; the period starts at the employee's last close or at 00:00 Vietnam time today.
    private async Task<OpenShift> OpenShiftAsync(int employeeId, DateTime nowUtc, CancellationToken cancellationToken)
    {
        var vnMidnightUtc = DateTimeOffset.UtcNow.ToOffset(TimeSpan.FromHours(7)).Date.AddHours(-7);
        var lastClose = await db.CaLam.AsNoTracking().Where(x => x.MaNhanVien == employeeId).MaxAsync(x => (DateTime?)x.DenLuc, cancellationToken);
        var from = lastClose.HasValue && lastClose.Value > vnMidnightUtc ? lastClose.Value : vnMidnightUtc;
        var paid = await db.ThanhToan.AsNoTracking()
            .Where(x => x.MaNhanVien == employeeId && x.TrangThai == PaymentStatuses.Succeeded && x.NgayThanhToan >= from && x.NgayThanhToan < nowUtc)
            .GroupBy(x => x.PhuongThuc).Select(g => new { Method = g.Key, Total = g.Sum(x => x.SoTien), Count = g.Count() })
            .ToListAsync(cancellationToken);
        return new OpenShift(from, nowUtc,
            paid.Where(x => x.Method == PaymentMethods.Cash).Sum(x => x.Total),
            paid.Where(x => x.Method == PaymentMethods.Qr).Sum(x => x.Total),
            paid.Sum(x => x.Count));
    }
}

public sealed record OpenShift(DateTime FromUtc, DateTime ToUtc, decimal Cash, decimal Qr, int Count);
public sealed record ShiftRow(int Id, string Employee, DateTime From, DateTime To, decimal SystemCash, decimal CountedCash, decimal Difference, decimal Qr, string? Note);

public sealed class ShiftViewModel
{
    public bool NoEmployee { get; init; }
    public bool IsManager { get; init; }
    public OpenShift? Open { get; init; }
    public IReadOnlyList<ShiftRow> History { get; init; } = [];
}
