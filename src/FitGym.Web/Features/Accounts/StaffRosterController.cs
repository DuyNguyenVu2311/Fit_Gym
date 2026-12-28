using System.Text.RegularExpressions;
using FitGym.Application.Models;
using FitGym.Application.Security;
using FitGym.Infrastructure.Persistence;
using FitGym.Web.Features.Shared;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace FitGym.Web.Features.Accounts;

[Authorize(Roles = FitGymRoles.QuanLy)]
public sealed class StaffRosterController(FitGymDbContext db) : Controller
{
    private static readonly Regex PhonePattern = new("^0[0-9]{9}$", RegexOptions.Compiled);

    [HttpGet]
    public async Task<IActionResult> Index(DateTime? weekStart, CancellationToken cancellationToken = default)
    {
        if (!DateLimits.IsUsable(weekStart)) weekStart = null;
        var vnToday = StaffPinRules.ToVietnamTime(DateTime.UtcNow).Date;
        var start = (weekStart?.Date ?? vnToday.AddDays(-(((int)vnToday.DayOfWeek + 6) % 7)));
        var end = start.AddDays(13);

        var staff = await db.NhanSu.AsNoTracking()
            .OrderByDescending(x => x.DangLam)
            .ThenBy(x => x.HoTen)
            .ToListAsync(cancellationToken);

        var schedules = await (from l in db.LichPhanCa.AsNoTracking()
                               join s in db.NhanSu.AsNoTracking() on l.MaNhanSu equals s.MaNhanSu
                               where l.Ngay >= start && l.Ngay <= end
                               orderby l.Ngay, l.Ca
                               select new ShiftScheduleRow(l.MaLich, l.Ngay, l.Ca, l.MaNhanSu, s.HoTen))
            .ToListAsync(cancellationToken);

        return View(new StaffRosterViewModel
        {
            WeekStart = start,
            Staff = staff,
            Schedules = schedules
        });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> SaveStaff(int? maNhanSu, string hoTen, string soDienThoai, bool dangLam = true, DateTime? weekStart = null, CancellationToken cancellationToken = default)
    {
        var name = hoTen?.Trim() ?? string.Empty;
        var phone = soDienThoai?.Trim() ?? string.Empty;
        if (string.IsNullOrWhiteSpace(name) || name.Length > 200)
        {
            TempData["Error"] = "Họ tên nhân sự không hợp lệ.";
            return RedirectToAction(nameof(Index), new { weekStart = weekStart?.ToString("yyyy-MM-dd") });
        }
        if (!PhonePattern.IsMatch(phone))
        {
            TempData["Error"] = "Số điện thoại phải gồm đúng 10 chữ số, bắt đầu bằng số 0.";
            return RedirectToAction(nameof(Index), new { weekStart = weekStart?.ToString("yyyy-MM-dd") });
        }
        if (await db.NhanSu.AsNoTracking().AnyAsync(x => x.SoDienThoai == phone && (!maNhanSu.HasValue || x.MaNhanSu != maNhanSu.Value), cancellationToken))
        {
            TempData["Error"] = "Số điện thoại nhân sự đã tồn tại.";
            return RedirectToAction(nameof(Index), new { weekStart = weekStart?.ToString("yyyy-MM-dd") });
        }

        NhanSu? entity;
        if (maNhanSu.HasValue)
        {
            entity = await db.NhanSu.SingleOrDefaultAsync(x => x.MaNhanSu == maNhanSu.Value, cancellationToken);
            if (entity is null)
            {
                TempData["Error"] = "Không tìm thấy nhân sự.";
                return RedirectToAction(nameof(Index), new { weekStart = weekStart?.ToString("yyyy-MM-dd") });
            }
            entity.HoTen = name;
            entity.SoDienThoai = phone;
            entity.DangLam = dangLam;
        }
        else
        {
            entity = new NhanSu { HoTen = name, SoDienThoai = phone, DangLam = dangLam };
            db.NhanSu.Add(entity);
        }

        try
        {
            await db.SaveChangesAsync(cancellationToken);
        }
        catch (DbUpdateException)
        {
            TempData["Error"] = "Số điện thoại nhân sự đã tồn tại.";
            return RedirectToAction(nameof(Index), new { weekStart = weekStart?.ToString("yyyy-MM-dd") });
        }

        await AuditTrail.WriteAsync(db, User, maNhanSu.HasValue ? "Sửa nhân sự" : "Thêm nhân sự", "Nhân sự", entity.MaNhanSu, name, cancellationToken);
        TempData["Success"] = "Đã lưu thông tin nhân sự.";
        return RedirectToAction(nameof(Index), new { weekStart = weekStart?.ToString("yyyy-MM-dd") });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> AssignShift(DateTime ngay, string ca, int maNhanSu, DateTime? weekStart = null, CancellationToken cancellationToken = default)
    {
        var day = ngay.Date;
        if (ca is not (StaffPinRules.ShiftMorning or StaffPinRules.ShiftAfternoon))
        {
            TempData["Error"] = "Ca trực không hợp lệ.";
            return RedirectToAction(nameof(Index), new { weekStart = (weekStart ?? day).ToString("yyyy-MM-dd") });
        }
        if (!DateLimits.IsUsable(day))
        {
            TempData["Error"] = "Ngày trực không hợp lệ.";
            return RedirectToAction(nameof(Index));
        }
        if (!await db.NhanSu.AsNoTracking().AnyAsync(x => x.MaNhanSu == maNhanSu && x.DangLam, cancellationToken))
        {
            TempData["Error"] = "Nhân sự không tồn tại hoặc đã nghỉ việc.";
            return RedirectToAction(nameof(Index), new { weekStart = (weekStart ?? day).ToString("yyyy-MM-dd") });
        }

        db.LichPhanCa.Add(new LichPhanCa { Ngay = day, Ca = ca, MaNhanSu = maNhanSu });
        try
        {
            await db.SaveChangesAsync(cancellationToken);
        }
        catch (DbUpdateException)
        {
            TempData["Error"] = "Ca này đã có người trực.";
            return RedirectToAction(nameof(Index), new { weekStart = (weekStart ?? day).ToString("yyyy-MM-dd") });
        }

        await AuditTrail.WriteAsync(db, User, "Phân ca trực", "Lịch phân ca", null, $"{day:yyyy-MM-dd} {ca} · Nhân sự #{maNhanSu}", cancellationToken);
        TempData["Success"] = "Đã phân ca trực.";
        return RedirectToAction(nameof(Index), new { weekStart = (weekStart ?? day).ToString("yyyy-MM-dd") });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> DeleteShift(int maLich, DateTime? weekStart = null, CancellationToken cancellationToken = default)
    {
        var item = await db.LichPhanCa.SingleOrDefaultAsync(x => x.MaLich == maLich, cancellationToken);
        if (item is not null)
        {
            db.LichPhanCa.Remove(item);
            await db.SaveChangesAsync(cancellationToken);
            await AuditTrail.WriteAsync(db, User, "Xóa phân ca", "Lịch phân ca", maLich, $"{item.Ngay:yyyy-MM-dd} {item.Ca}", cancellationToken);
            TempData["Success"] = "Đã xóa phân ca.";
        }
        return RedirectToAction(nameof(Index), new { weekStart = weekStart?.ToString("yyyy-MM-dd") });
    }
}

public sealed record ShiftScheduleRow(int MaLich, DateTime Ngay, string Ca, int MaNhanSu, string HoTen);

public sealed class StaffRosterViewModel
{
    public DateTime WeekStart { get; init; }
    public IReadOnlyList<NhanSu> Staff { get; init; } = [];
    public IReadOnlyList<ShiftScheduleRow> Schedules { get; init; } = [];
}
