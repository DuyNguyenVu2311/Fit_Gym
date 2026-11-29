using FitGym.Application.Features.Warehouse;
using FitGym.Application.Security;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

using FitGym.Web.Features.Shared;

namespace FitGym.Web.Features.Warehouse;

// Catalog, stock and exercise library are manager work; desk staff only sell and check members in.
[Authorize(Roles = FitGymRoles.QuanLy)]
public sealed class GoodsController(IWarehouseService warehouseService, FitGym.Infrastructure.Persistence.FitGymDbContext auditDb) : Controller
{
    [HttpGet]
    public async Task<IActionResult> Index(string? search, string? status, CancellationToken cancellationToken)
    {
        var goods = await warehouseService.SearchGoodsAsync(search, status, cancellationToken);
        return View(new GoodsIndexViewModel { Search = search, Status = status, Goods = goods });
    }

    [Authorize(Roles = FitGymRoles.QuanLy)]
    [HttpGet]
    public IActionResult Create() => View(new GoodsFormViewModel());

    [Authorize(Roles = FitGymRoles.QuanLy)]
    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> Create(GoodsFormViewModel model, CancellationToken cancellationToken)
    {
        if (!ModelState.IsValid) return View(model);
        var result = await warehouseService.CreateGoodsAsync(
            new GoodsCreateRequest(model.TenHang, model.DonViTinh, model.GiaBan), cancellationToken);
        if (!result.Succeeded)
        {
            ModelState.AddModelError(string.Empty, result.Error!);
            return View(model);
        }
        await AuditTrail.WriteAsync(auditDb, User, "Tạo hàng hóa", "Hàng hóa", null, $"{model.TenHang}, {VndMoney.Format(model.GiaBan)}");
        TempData["Success"] = "Đã tạo hàng hóa.";
        return RedirectToAction(nameof(Index));
    }

    [Authorize(Roles = FitGymRoles.QuanLy)]
    [HttpGet]
    public async Task<IActionResult> Edit(int id, CancellationToken cancellationToken)
    {
        var goods = await warehouseService.GetGoodsAsync(id, cancellationToken);
        if (goods is null) return NotFound();
        return View(new GoodsFormViewModel
        {
            MaHangHoa = goods.MaHangHoa,
            TenHang = goods.TenHang,
            DonViTinh = goods.DonViTinh,
            GiaBan = goods.GiaBan,
            TrangThai = goods.TrangThai
        });
    }

    [Authorize(Roles = FitGymRoles.QuanLy)]
    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> Edit(GoodsFormViewModel model, CancellationToken cancellationToken)
    {
        if (!ModelState.IsValid) return View(model);
        var result = await warehouseService.UpdateGoodsAsync(new GoodsUpdateRequest(
            model.MaHangHoa, model.TenHang, model.DonViTinh, model.GiaBan, model.TrangThai), cancellationToken);
        if (!result.Succeeded)
        {
            ModelState.AddModelError(string.Empty, result.Error!);
            return View(model);
        }
        await AuditTrail.WriteAsync(auditDb, User, "Sửa hàng hóa", "Hàng hóa", model.MaHangHoa, $"Giá {VndMoney.Format(model.GiaBan)}, trạng thái {model.TrangThai}");
        TempData["Success"] = "Đã cập nhật hàng hóa.";
        return RedirectToAction(nameof(Index));
    }
}

