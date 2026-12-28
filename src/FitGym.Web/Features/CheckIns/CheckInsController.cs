using FitGym.Application.Models;
using FitGym.Infrastructure.Features.Members;
using FitGym.Application.Features.CheckIns;
using FitGym.Application.Features.Members;
using FitGym.Application.Features.Registrations;
using FitGym.Application.Security;
using FitGym.Infrastructure.Persistence;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace FitGym.Web.Features.CheckIns;

// Without a gate device, the front desk is the main way members get in:
// search by name/phone and record the entry, or scan the member's app code.
[Authorize(Roles = FitGymRoles.AllCsv)]
public sealed class CheckInsController(ICheckInService checkInService, ICheckInCodeService codes, FitGymDbContext db,
    FitGym.Application.Features.Packages.IPackageService packages, FitGym.Application.Features.Registrations.IRegistrationService registrations) : Controller
{
    private const int MaxCandidates = 12;

    // no-store: Back must reload the desk with a fresh day-pass key, never replay an old one.
    [HttpGet]
    [ResponseCache(NoStore = true, Location = ResponseCacheLocation.None)]
    public async Task<IActionResult> Index(DateTime? date, string? search, string? q, CancellationToken cancellationToken)
    {
        await registrations.PurgeStaleDraftsAsync(cancellationToken);
        var selectedDate = (DateLimits.IsUsable(date) ? date?.Date : null) ?? DateTime.Today;
        var history = await checkInService.GetHistoryAsync(selectedDate, search, cancellationToken);
        var candidates = string.IsNullOrWhiteSpace(q) ? [] : await FindCandidatesAsync(q.Trim(), cancellationToken);
        int.TryParse(User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value, out var accountId);
        return View(new CheckInIndexViewModel
        {
            Date = selectedDate, Search = search, History = history, Query = q,
            Candidates = candidates.Take(MaxCandidates).ToList(),
            MoreCandidates = candidates.Count > MaxCandidates,
            DayPass = await FitGym.Web.Features.Sales.SalesController.DayPassOfferAsync(packages, cancellationToken),
            EmployeeProfileMissing = !await db.NhanVien.AsNoTracking().AnyAsync(x => x.MaTaiKhoan == accountId, cancellationToken)
        });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Counter(int registrationId, string? q, string? repeatReason, CancellationToken cancellationToken)
    {
        // The usual desk reason is not stored; the reason for letting someone back in within 5 minutes is.
        var result = await checkInService.RecordManualAsync(registrationId, CounterReasons.Default, repeatReason, cancellationToken);
        await ReportAsync(result, registrationId, cancellationToken);
        return RedirectToAction(nameof(Index), new { q });
    }

    // The single desk box: a USB scanner types an FG1. code and presses Enter; staff type a name or phone.
    [HttpPost]
    [ValidateAntiForgeryToken]
    public Task<IActionResult> Lookup(string? q, CancellationToken cancellationToken)
    {
        var term = q?.Trim();
        if (term is not null && term.StartsWith(CheckInCodes.Prefix, StringComparison.OrdinalIgnoreCase)) return Scan(term, cancellationToken);
        return Task.FromResult<IActionResult>(RedirectToAction(nameof(Index), new { q = string.IsNullOrEmpty(term) ? null : term }));
    }

    // The member app shows a signed one-minute code; a USB scanner types it here and presses Enter.
    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Scan(string? code, CancellationToken cancellationToken)
    {
        var claim = codes.Read(code);
        if (!claim.Succeeded)
        {
            TempData["Error"] = claim.Error;
            return RedirectToAction(nameof(Index));
        }
        var result = await checkInService.RecordQrAsync(claim.Value!.RegistrationId, claim.Value.CodeId, cancellationToken);
        await ReportAsync(result, claim.Value.RegistrationId, cancellationToken);
        return RedirectToAction(nameof(Index));
    }

    private async Task ReportAsync(FitGym.Application.Common.OperationResult<int> result, int registrationId, CancellationToken cancellationToken)
    {
        if (!result.Succeeded)
        {
            TempData["Error"] = result.Error;
            return;
        }
        var entry = await (from r in db.DangKyGoiTap.AsNoTracking()
                           join m in db.HoiVien.AsNoTracking() on r.MaHoiVien equals m.MaHoiVien
                           join g in db.GoiTap.AsNoTracking() on r.MaGoiTap equals g.MaGoiTap
                           where r.MaDangKy == registrationId
                           select new
                           {
                               m.HoTen, g.TenGoi, r.NgayKetThuc,
                               Renewed = db.DangKyGoiTap.Any(n => n.MaHoiVien == r.MaHoiVien && n.NgayBatDau > r.NgayKetThuc && n.TrangThai != RegistrationStatuses.Cancelled
                                   && db.ThanhToan.Any(p => p.MaDangKy == n.MaDangKy && p.TrangThai == PaymentStatuses.Succeeded))
                           }).SingleOrDefaultAsync(cancellationToken);
        if (entry is null) { TempData["Success"] = $"Đã check-in lúc {DateTime.Now:HH:mm}."; return; }
        var left = DaysLeft(entry.NgayKetThuc);
        TempData["Success"] = $"Đã check-in {entry.HoTen} lúc {DateTime.Now:HH:mm} · {entry.TenGoi} · Còn {left} ngày{(left <= ExpiringDays && !entry.Renewed ? " — sắp hết hạn, mời gia hạn" : entry.Renewed ? " · đã gia hạn trước" : "")}";
    }

    private const int ExpiringDays = 7;

    // The end date itself is still usable (RegistrationValidity), so it counts as a day left.
    internal static int DaysLeft(DateTime end) => (end.Date - FitGym.Web.Models.PlanBarModel.VietnamToday).Days + 1;

    // Members matching the term, with the period they would use today or why they are blocked.
    // Eligibility mirrors CheckInService via the shared RegistrationValidity rule.
    private async Task<IReadOnlyList<CounterCandidate>> FindCandidatesAsync(string term, CancellationToken cancellationToken)
    {
        // Package validity follows the Vietnam calendar day, like plan bars and the member list.
        var today = FitGym.Web.Models.PlanBarModel.VietnamToday;
        var members = await db.HoiVien.AsNoTracking()
            .Where(m => !m.LaHeThong && (m.HoTen.Contains(term) || m.SoDienThoai.Contains(term))).Paid(db)
            .OrderBy(m => m.HoTen).Take(MaxCandidates + 1) // one extra tells the view the list was cut
            .Select(m => new { m.MaHoiVien, m.HoTen, m.SoDienThoai, m.TrangThai })
            .ToListAsync(cancellationToken);
        if (members.Count == 0) return [];
        var ids = members.Select(m => m.MaHoiVien).ToList();

        var registrations = await (
            from r in db.DangKyGoiTap.AsNoTracking()
            join g in db.GoiTap.AsNoTracking() on r.MaGoiTap equals g.MaGoiTap
            where ids.Contains(r.MaHoiVien) && r.TrangThai != RegistrationStatuses.Cancelled
            select new
            {
                r.MaDangKy, r.MaHoiVien, r.NgayBatDau, r.NgayKetThuc, r.TrangThai, g.TenGoi,
                Paid = db.ThanhToan.Any(p => p.MaDangKy == r.MaDangKy && p.TrangThai == PaymentStatuses.Succeeded)
            }).ToListAsync(cancellationToken);

        var visitedToday = await (
            from c in db.LichSuCheckIn.AsNoTracking()
            join r in db.DangKyGoiTap.AsNoTracking() on c.MaDangKy equals r.MaDangKy
            where ids.Contains(r.MaHoiVien) && c.TrangThai == CheckInStatuses.Succeeded
                  && c.ThoiGianVao >= today && c.ThoiGianVao < today.AddDays(1)
            group c by r.MaHoiVien into g
            select new { g.Key, Last = g.Max(x => x.ThoiGianVao) })
            .ToDictionaryAsync(x => x.Key, x => x.Last, cancellationToken);

        var result = new List<CounterCandidate>(members.Count);
        foreach (var member in members)
        {
            var mine = registrations.Where(r => r.MaHoiVien == member.MaHoiVien).ToList();
            var usableList = mine
                .Where(r => RegistrationValidity.Evaluate(r.TrangThai, r.NgayBatDau, r.NgayKetThuc, r.Paid, today) == RegistrationValidity.Usable)
                .OrderByDescending(r => r.NgayKetThuc).ToList();
            // A frozen package must not hide another one valid today (approval pushes its end date to the front).
            var frozenEnds = new List<DateTime?>();
            foreach (var r in usableList) frozenEnds.Add(await FitGym.Infrastructure.Features.Freezes.FreezeService.FrozenUntilAsync(db, r.MaDangKy, today, cancellationToken));
            var open = frozenEnds.FindIndex(x => x is null);
            var usable = open >= 0 ? usableList[open] : usableList.FirstOrDefault();
            var frozenUntil = open >= 0 ? null : frozenEnds.FirstOrDefault();
            var shown = usable ?? mine.OrderByDescending(r => r.NgayBatDau).FirstOrDefault();

            string? block = null;
            if (member.TrangThai != MemberStatuses.Active) block = CounterReasons.InactiveProfile;
            else if (shown is null) block = "Chưa đăng ký gói tập";
            else if (usable is null)
                block = RegistrationValidity.Evaluate(shown.TrangThai, shown.NgayBatDau, shown.NgayKetThuc, shown.Paid, today) switch
                {
                    RegistrationValidity.PaymentUnconfirmed => "Gói đang chờ thanh toán",
                    RegistrationValidity.NotStarted => $"Gói bắt đầu từ {shown.NgayBatDau:dd/MM/yyyy}",
                    RegistrationValidity.Expired => $"Gói đã hết hạn {shown.NgayKetThuc:dd/MM/yyyy}",
                    _ => "Không có gói dùng được hôm nay"
                };
            else if (frozenUntil is DateTime frozenEnd)
                block = $"Gói đang bảo lưu đến {frozenEnd:dd/MM/yyyy}";

            result.Add(new CounterCandidate(
                member.MaHoiVien, shown?.MaDangKy, member.HoTen, member.SoDienThoai, shown?.TenGoi,
                shown?.NgayBatDau, shown?.NgayKetThuc, shown?.Paid ?? false, block,
                visitedToday.TryGetValue(member.MaHoiVien, out var last) ? last : null,
                shown is not null && mine.Any(r => r.Paid && r.NgayBatDau > shown.NgayKetThuc)));
        }
        return result.OrderByDescending(x => x.Eligible).ThenBy(x => x.Name).ToList();
    }
}
