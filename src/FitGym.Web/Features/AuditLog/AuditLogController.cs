using FitGym.Application.Models;
using FitGym.Application.Security;
using FitGym.Infrastructure.Persistence;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace FitGym.Web.Features.AuditLog;

// Money and account actions, newest first. Managers only.
[Authorize(Roles = FitGymRoles.QuanLy)]
public sealed class AuditLogController(FitGymDbContext db) : Controller
{
    private const int PageSize = 100;

    [HttpGet]
    // "kind", not "action": action is MVC's own route value and would always bind to "Index".
    public async Task<IActionResult> Index(DateTime? date, string? user, string? kind, CancellationToken cancellationToken)
    {
        if (!DateLimits.IsUsable(date)) date = null;
        var day = (date ?? DateTimeOffset.UtcNow.ToOffset(TimeSpan.FromHours(7)).Date).Date;
        var fromUtc = day.AddHours(-7);
        var query = db.NhatKyThaoTac.AsNoTracking().Where(x => x.ThoiGian >= fromUtc && x.ThoiGian < fromUtc.AddDays(1));
        if (!string.IsNullOrWhiteSpace(user)) query = query.Where(x => x.TenDangNhap.Contains(user.Trim()));
        if (!string.IsNullOrWhiteSpace(kind)) query = query.Where(x => x.HanhDong == kind);
        var rows = await query.OrderByDescending(x => x.ThoiGian).Take(PageSize + 1).ToListAsync(cancellationToken);
        var actions = await db.NhatKyThaoTac.AsNoTracking().Select(x => x.HanhDong).Distinct().OrderBy(x => x).ToListAsync(cancellationToken);
        ViewData["Date"] = day; ViewData["User"] = user; ViewData["Kind"] = kind; ViewData["Actions"] = actions;
        ViewData["Cut"] = rows.Count > PageSize;
        return View(rows.Take(PageSize).ToList());
    }
}
