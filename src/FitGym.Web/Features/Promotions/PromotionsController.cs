using FitGym.Application.Features.Packages;
using FitGym.Application.Features.Promotions;
using FitGym.Application.Security;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace FitGym.Web.Features.Promotions;

// Promotions: % off one month-based package for a date range, applied automatically at the desk and in the app.
[Authorize(Roles = FitGymRoles.QuanLy)]
public sealed class PromotionsController(IPromotionService promotions, IPackageService packages) : Controller
{
    [HttpGet]
    public async Task<IActionResult> Index(CancellationToken cancellationToken) => View(new PromotionIndexViewModel
    {
        Promotions = await promotions.ListAsync(cancellationToken),
        Packages = (await packages.SearchAsync(null, PackageStatuses.Active, cancellationToken)).Where(x => x.ThoiHanThang > 0).ToList()
    });

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> Create(string? tenKhuyenMai, int maGoiTap, int phanTramGiam, DateTime ngayBatDau, DateTime ngayKetThuc, CancellationToken cancellationToken)
    {
        var result = await promotions.CreateAsync(new PromotionRequest(tenKhuyenMai ?? "", maGoiTap, phanTramGiam, ngayBatDau, ngayKetThuc), cancellationToken);
        TempData[result.Succeeded ? "Success" : "Error"] = result.Succeeded ? "Đã tạo khuyến mãi." : result.Error;
        return RedirectToAction(nameof(Index));
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> Stop(int id, CancellationToken cancellationToken)
    {
        var result = await promotions.StopAsync(id, cancellationToken);
        TempData[result.Succeeded ? "Success" : "Error"] = result.Succeeded ? "Đã dừng khuyến mãi." : result.Error;
        return RedirectToAction(nameof(Index));
    }
}

public sealed class PromotionIndexViewModel
{
    public IReadOnlyList<PromotionSummary> Promotions { get; init; } = [];
    public IReadOnlyList<PackageSummary> Packages { get; init; } = [];
}
