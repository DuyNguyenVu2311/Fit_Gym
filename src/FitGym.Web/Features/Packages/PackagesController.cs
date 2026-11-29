using FitGym.Application.Features.Packages;
using FitGym.Application.Security;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

using FitGym.Web.Features.Shared;

namespace FitGym.Web.Features.Packages;

// Catalog, stock and exercise library are manager work; desk staff only sell and check members in.
[Authorize(Roles = FitGymRoles.QuanLy)]
public sealed class PackagesController(IPackageService packageService, FitGym.Infrastructure.Persistence.FitGymDbContext auditDb) : Controller
{
    [HttpGet]
    public async Task<IActionResult> Index(string? search, string? status, CancellationToken cancellationToken)
    {
        var packages = await packageService.SearchAsync(search, status, cancellationToken);
        return View(new PackageIndexViewModel { Search = search, Status = status, Packages = packages });
    }

    [HttpGet]
    public async Task<IActionResult> Details(int id, CancellationToken cancellationToken)
    {
        var package = await packageService.GetAsync(id, cancellationToken);
        return package is null ? NotFound() : View(package);
    }

    [Authorize(Roles = FitGymRoles.QuanLy)]
    [HttpGet]
    public IActionResult Create() => View(new PackageFormViewModel());

    [Authorize(Roles = FitGymRoles.QuanLy)]
    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Create(PackageFormViewModel model, CancellationToken cancellationToken)
    {
        if (!ModelState.IsValid) return View(model);
        var result = await packageService.CreateAsync(
            new PackageCreateRequest(model.TenGoi, model.ThoiHanThang, model.GiaTien, model.MoTa),
            cancellationToken);
        if (!result.Succeeded)
        {
            ModelState.AddModelError(string.Empty, result.Error!);
            return View(model);
        }

        await AuditTrail.WriteAsync(auditDb, User, "Tạo gói tập", "Gói tập", null, $"{model.TenGoi}, {model.ThoiHanThang} tháng, {VndMoney.Format(model.GiaTien)}", cancellationToken);
        TempData["Success"] = "Đã tạo gói tập.";
        return RedirectToAction(nameof(Details), new { id = result.Value });
    }

    [Authorize(Roles = FitGymRoles.QuanLy)]
    [HttpGet]
    public async Task<IActionResult> Edit(int id, CancellationToken cancellationToken)
    {
        var package = await packageService.GetAsync(id, cancellationToken);
        if (package is null) return NotFound();
        return View(new PackageFormViewModel
        {
            MaGoiTap = package.MaGoiTap,
            TenGoi = package.TenGoi,
            // The day pass (0 months) posts a placeholder 1 that PackageService ignores for it.
            ThoiHanThang = package.ThoiHanThang == 0 ? 1 : package.ThoiHanThang,
            IsDayPass = package.ThoiHanThang == 0,
            DurationLocked = package.ThoiHanThang == 0 || package.DaDuocSuDung
                || !FitGym.Infrastructure.Features.Packages.PackageService.AllowedMonths.Contains(package.ThoiHanThang),
            GiaTien = package.GiaTien,
            MoTa = package.MoTa,
            TrangThai = package.TrangThai
        });
    }

    [Authorize(Roles = FitGymRoles.QuanLy)]
    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Edit(PackageFormViewModel model, CancellationToken cancellationToken)
    {
        if (!ModelState.IsValid) return View(model);
        var result = await packageService.UpdateAsync(new PackageUpdateRequest(
            model.MaGoiTap, model.TenGoi, model.ThoiHanThang,
            model.GiaTien, model.MoTa, model.TrangThai), cancellationToken);
        if (!result.Succeeded)
        {
            ModelState.AddModelError(string.Empty, result.Error!);
            return View(model);
        }

        await AuditTrail.WriteAsync(auditDb, User, "Sửa gói tập", "Gói tập", model.MaGoiTap, $"Giá {VndMoney.Format(model.GiaTien)}, trạng thái {model.TrangThai}", cancellationToken);
        TempData["Success"] = "Đã cập nhật gói tập.";
        return RedirectToAction(nameof(Details), new { id = model.MaGoiTap });
    }

    [Authorize(Roles = FitGymRoles.QuanLy)]
    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> SetStatus(int id, string status, CancellationToken cancellationToken)
    {
        var result = await packageService.SetStatusAsync(id, status, cancellationToken);
        if (result.Succeeded) await AuditTrail.WriteAsync(auditDb, User, "Đổi trạng thái gói tập", "Gói tập", id, status, cancellationToken);
        TempData[result.Succeeded ? "Success" : "Error"] = result.Succeeded
            ? "Đã cập nhật trạng thái gói tập."
            : result.Error;
        return RedirectToAction(nameof(Details), new { id });
    }
}
