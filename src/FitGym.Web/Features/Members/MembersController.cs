using FitGym.Application.Features.CheckIns;
using FitGym.Application.Features.Members;
using FitGym.Application.Features.Registrations;
using FitGym.Application.Security;
using FitGym.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace FitGym.Web.Features.Members;

[Authorize(Roles = FitGymRoles.AllCsv)]
public sealed class MembersController(IMemberService memberService, MemberAccountService memberAccounts, FitGymDbContext db) : Controller
{
    [HttpGet]
    public async Task<IActionResult> Index(string? search, string? status, string? plan, int? packageId, CancellationToken cancellationToken)
    {
        var members = await memberService.SearchAsync(search, status, cancellationToken);
        var memberships = await LoadMembershipsAsync(members.Select(x => x.MaHoiVien).ToList(), cancellationToken);
        // shortcut: package-state filters run in memory over the searched members; fine for one gym's few thousand members, move to SQL if lists get slow.
        if (!string.IsNullOrEmpty(plan) || packageId.HasValue)
            members = members.Where(m =>
            {
                var rows = memberships.GetValueOrDefault(m.MaHoiVien) ?? [];
                var current = rows.Count == 0 ? null : PickCurrent(rows);
                // An inactive profile cannot check in, so it is never "training" whatever its package says.
                var state = PlanState(rows);
                if (m.TrangThai != MemberStatuses.Active && state is MemberPlanStates.Training or MemberPlanStates.Expiring) state = MemberPlanStates.Pending;
                return (string.IsNullOrEmpty(plan) || state == plan || (plan == MemberPlanStates.Training && state == MemberPlanStates.Expiring))
                    && (!packageId.HasValue || current?.PackageId == packageId);
            }).ToList();
        var ids = members.Select(x => x.MaHoiVien).ToList();
        var lastVisits = await LoadLastVisitsAsync(ids, cancellationToken);
        return View(new MemberIndexViewModel
        {
            Search = search,
            Status = status,
            Plan = plan,
            PackageId = packageId,
            Packages = await db.GoiTap.AsNoTracking().Where(g => g.ThoiHanThang > 0).OrderBy(g => g.ThoiHanThang).Select(g => new MemberPackageOption(g.MaGoiTap, g.TenGoi)).ToListAsync(cancellationToken),
            Members = members,
            Current = memberships.Where(x => ids.Contains(x.Key) && x.Value.Count > 0).ToDictionary(x => x.Key, x => PickCurrent(x.Value)),
            LastVisits = lastVisits
        });
    }

    // Same rule the desk uses (RegistrationValidity). Expiring = usable with <= 7 days left and no paid renewal waiting.
    internal static string PlanState(IReadOnlyList<MemberMembershipRow> rows)
    {
        var today = FitGym.Web.Models.PlanBarModel.VietnamToday;
        var live = rows.Where(x => x.Status != RegistrationStatuses.Cancelled).ToList();
        if (live.Count == 0) return MemberPlanStates.None;
        var usable = live.Where(x => RegistrationValidity.Evaluate(x.Status, x.Start, x.End, x.Paid, today) == RegistrationValidity.Usable)
            .OrderByDescending(x => x.End).FirstOrDefault();
        var renewed = live.Any(x => x.Paid && x.Start.Date > today);
        if (usable is not null)
            return (usable.End.Date - today).Days + 1 <= 7 && !renewed ? MemberPlanStates.Expiring : MemberPlanStates.Training;
        if (renewed) return MemberPlanStates.Upcoming;
        return live.Any(x => x.Paid && x.End.Date < today) ? MemberPlanStates.Expired : MemberPlanStates.Pending;
    }

    [HttpGet]
    public async Task<IActionResult> Details(int id, CancellationToken cancellationToken)
    {
        var member = await memberService.GetAsync(id, cancellationToken);
        if (member is null) return NotFound();
        ViewData["MemberUserName"] = await memberAccounts.GetUserNameAsync(id, cancellationToken);

        var history = (await LoadMembershipsAsync([id], cancellationToken)).GetValueOrDefault(id) ?? [];
        var visits = await (
            from c in db.LichSuCheckIn.AsNoTracking()
            join r in db.DangKyGoiTap.AsNoTracking() on c.MaDangKy equals r.MaDangKy
            join g in db.GoiTap.AsNoTracking() on r.MaGoiTap equals g.MaGoiTap
            where r.MaHoiVien == id
            orderby c.ThoiGianVao descending
            select new MemberVisitRow(c.ThoiGianVao, c.PhuongThuc, c.TrangThai, g.TenGoi, r.MaDangKy))
            .Take(12).ToListAsync(cancellationToken);
        var since = DateTime.Today.AddDays(-30);
        var visits30 = await (
            from c in db.LichSuCheckIn.AsNoTracking()
            join r in db.DangKyGoiTap.AsNoTracking() on c.MaDangKy equals r.MaDangKy
            where r.MaHoiVien == id && c.TrangThai == CheckInStatuses.Succeeded && c.ThoiGianVao >= since
            select c.MaCheckIn).CountAsync(cancellationToken);
        ViewData["Profile"] = new MemberProfileExtras
        {
            Current = history.Count == 0 ? null : PickCurrent(history),
            History = history,
            Visits = visits,
            VisitsLast30Days = visits30,
            TotalPaid = history.Where(x => x.Paid).Sum(x => x.Total)
        };
        return View(member);
    }

    // Newest first; payment status is the latest payment row of each registration.
    private async Task<Dictionary<int, List<MemberMembershipRow>>> LoadMembershipsAsync(IReadOnlyCollection<int> memberIds, CancellationToken cancellationToken)
    {
        if (memberIds.Count == 0) return [];
        var rows = await (
            from r in db.DangKyGoiTap.AsNoTracking()
            join g in db.GoiTap.AsNoTracking() on r.MaGoiTap equals g.MaGoiTap
            where memberIds.Contains(r.MaHoiVien)
            select new
            {
                r.MaHoiVien, r.MaDangKy, r.MaGoiTap, g.TenGoi, r.NgayBatDau, r.NgayKetThuc, r.TongTien, r.TrangThai,
                Payment = db.ThanhToan.Where(p => p.MaDangKy == r.MaDangKy).OrderByDescending(p => p.MaThanhToan).Select(p => p.TrangThai).FirstOrDefault()
            }).ToListAsync(cancellationToken);
        return rows
            .GroupBy(x => x.MaHoiVien)
            .ToDictionary(g => g.Key, g => g
                .OrderByDescending(x => x.NgayBatDau).ThenByDescending(x => x.MaDangKy)
                .Select(x => new MemberMembershipRow(x.MaDangKy, x.TenGoi, x.NgayBatDau, x.NgayKetThuc, x.TongTien, x.TrangThai,
                    x.Payment == PaymentStatuses.Succeeded, x.Payment, x.MaGoiTap))
                .ToList());
    }

    private async Task<Dictionary<int, DateTime>> LoadLastVisitsAsync(IReadOnlyCollection<int> memberIds, CancellationToken cancellationToken)
    {
        if (memberIds.Count == 0) return [];
        return await (
            from c in db.LichSuCheckIn.AsNoTracking()
            join r in db.DangKyGoiTap.AsNoTracking() on c.MaDangKy equals r.MaDangKy
            where c.TrangThai == CheckInStatuses.Succeeded && memberIds.Contains(r.MaHoiVien)
            group c by r.MaHoiVien into g
            select new { g.Key, Last = g.Max(x => x.ThoiGianVao) })
            .ToDictionaryAsync(x => x.Key, x => x.Last, cancellationToken);
    }

    // The period that matters today: running and paid, else the next paid one, else the newest non-cancelled.
    private static MemberMembershipRow PickCurrent(IReadOnlyList<MemberMembershipRow> rows)
    {
        var today = FitGym.Web.Models.PlanBarModel.VietnamToday;
        var live = rows.Where(x => x.Status != RegistrationStatuses.Cancelled).ToList();
        return live.FirstOrDefault(x => x.Paid && x.Start.Date <= today && x.End.Date >= today)
            ?? live.Where(x => x.Paid && x.Start.Date > today).OrderBy(x => x.Start).FirstOrDefault()
            ?? live.FirstOrDefault()
            ?? rows[0];
    }

    [HttpGet]
    public IActionResult Create(bool returnToRegistration = false) => View(new MemberFormViewModel
    {
        NgayThamGia = DateTime.Today,
        ReturnToRegistration = returnToRegistration
    });

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Create(MemberFormViewModel model, CancellationToken cancellationToken)
    {
        if (!ModelState.IsValid) return View(model);
        var result = await memberService.CreateAsync(new MemberCreateRequest(
            model.HoTen, model.NgaySinh, model.GioiTinh, model.DiaChi,
            model.SoDienThoai, model.NgayThamGia), cancellationToken);
        if (!result.Succeeded)
        {
            ModelState.AddModelError(string.Empty, result.Error!);
            return View(model);
        }

        TempData["Success"] = "Đã tạo hồ sơ hội viên.";
        if (model.ReturnToRegistration)
            return RedirectToAction("Create", "Registrations", new { memberId = result.Value });
        return RedirectToAction(nameof(Details), new { id = result.Value });
    }

    [HttpGet]
    public async Task<IActionResult> Edit(int id, CancellationToken cancellationToken)
    {
        var member = await memberService.GetAsync(id, cancellationToken);
        if (member is null) return NotFound();
        return View(new MemberFormViewModel
        {
            MaHoiVien = member.MaHoiVien,
            HoTen = member.HoTen,
            NgaySinh = member.NgaySinh,
            GioiTinh = member.GioiTinh,
            DiaChi = member.DiaChi,
            SoDienThoai = member.SoDienThoai,
            NgayThamGia = member.NgayThamGia,
            TrangThai = member.TrangThai
        });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Edit(MemberFormViewModel model, CancellationToken cancellationToken)
    {
        if (!ModelState.IsValid) return View(model);
        var result = await memberService.UpdateAsync(new MemberUpdateRequest(
            model.MaHoiVien, model.HoTen, model.NgaySinh, model.GioiTinh,
            model.DiaChi, model.SoDienThoai, model.NgayThamGia, model.TrangThai), cancellationToken);
        if (!result.Succeeded)
        {
            ModelState.AddModelError(string.Empty, result.Error!);
            return View(model);
        }

        TempData["Success"] = "Đã cập nhật hội viên.";
        return RedirectToAction(nameof(Details), new { id = model.MaHoiVien });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> SetStatus(int id, string status, CancellationToken cancellationToken)
    {
        var result = await memberService.SetStatusAsync(id, status, cancellationToken);
        TempData[result.Succeeded ? "Success" : "Error"] = result.Succeeded
            ? "Đã cập nhật trạng thái hội viên."
            : result.Error;
        return RedirectToAction(nameof(Details), new { id });
    }
}

