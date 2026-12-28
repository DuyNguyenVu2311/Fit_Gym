using FitGym.Application.Common;
using FitGym.Application.Features.Equipment;
using FitGym.Application.Security;
using FitGym.Infrastructure.Persistence;
using FitGym.Web.Features.Shared;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace FitGym.Web.Features.Equipment;

[Authorize(Roles = FitGymRoles.AllCsv)]
public sealed class EquipmentController(
    IEquipmentService equipmentService,
    CurrentEmployeeService currentEmployeeService,
    FitGymDbContext auditDb) : Controller
{
    [HttpGet]
    public async Task<IActionResult> Index(string? search, string? status, CancellationToken cancellationToken)
    {
        var equipment = await equipmentService.SearchAsync(search, status, cancellationToken);
        return View(new EquipmentIndexViewModel { Search = search, Status = status, Equipment = equipment });
    }

    [HttpGet]
    public async Task<IActionResult> Details(int id, CancellationToken cancellationToken)
    {
        var equipment = await equipmentService.GetAsync(id, cancellationToken);
        return equipment is null ? NotFound() : View(equipment);
    }

    [Authorize(Roles = FitGymRoles.QuanLy)]
    [HttpGet]
    public IActionResult Create() => View(new EquipmentFormViewModel());

    [Authorize(Roles = FitGymRoles.QuanLy)]
    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> Create(EquipmentFormViewModel model, CancellationToken cancellationToken)
    {
        if (!ModelState.IsValid) return View(model);
        var result = await equipmentService.CreateAsync(
            new EquipmentCreateRequest(model.TenThietBi, model.PhanLoai, model.NgayMua), cancellationToken);
        if (!result.Succeeded)
        {
            ModelState.AddModelError(string.Empty, result.Error!);
            return View(model);
        }
        await AuditTrail.WriteAsync(auditDb, User, "Thêm thiết bị", "Thiết bị", result.Value, model.TenThietBi, cancellationToken);
        TempData["Success"] = "Đã tạo thiết bị.";
        return RedirectToAction(nameof(Details), new { id = result.Value });
    }

    [Authorize(Roles = FitGymRoles.QuanLy)]
    [HttpGet]
    public async Task<IActionResult> Edit(int id, CancellationToken cancellationToken)
    {
        var equipment = await equipmentService.GetAsync(id, cancellationToken);
        if (equipment is null) return NotFound();
        return View(new EquipmentFormViewModel
        {
            MaThietBi = equipment.MaThietBi,
            TenThietBi = equipment.TenThietBi,
            PhanLoai = equipment.PhanLoai,
            NgayMua = equipment.NgayMua,
            TrangThai = equipment.TrangThai
        });
    }

    [Authorize(Roles = FitGymRoles.QuanLy)]
    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> Edit(EquipmentFormViewModel model, CancellationToken cancellationToken)
    {
        if (!ModelState.IsValid) return View(model);
        var result = await equipmentService.UpdateAsync(new EquipmentUpdateRequest(
            model.MaThietBi, model.TenThietBi, model.PhanLoai, model.NgayMua, model.TrangThai), cancellationToken);
        if (!result.Succeeded)
        {
            ModelState.AddModelError(string.Empty, result.Error!);
            return View(model);
        }
        await AuditTrail.WriteAsync(auditDb, User, "Sửa thiết bị", "Thiết bị", model.MaThietBi, model.TenThietBi, cancellationToken);
        TempData["Success"] = "Đã cập nhật thiết bị.";
        return RedirectToAction(nameof(Details), new { id = model.MaThietBi });
    }

    [HttpGet]
    public async Task<IActionResult> AddMaintenance(int id, CancellationToken cancellationToken)
    {
        var equipment = await equipmentService.GetAsync(id, cancellationToken);
        if (equipment is null) return NotFound();
        return View(new MaintenanceFormViewModel
        {
            MaThietBi = id,
            TenThietBi = equipment.TenThietBi,
            NgayBaoTri = DateTime.Today
        });
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> AddMaintenance(MaintenanceFormViewModel model, CancellationToken cancellationToken)
    {
        if (!ModelState.IsValid) return View(model);
        var employeeId = await currentEmployeeService.GetEmployeeIdAsync(User, cancellationToken);
        if (!employeeId.HasValue)
        {
            ModelState.AddModelError(string.Empty, "Tài khoản chưa liên kết hồ sơ nhân viên đang hoạt động.");
            return View(model);
        }
        var result = await equipmentService.AddMaintenanceAsync(new MaintenanceCreateRequest(
            model.MaThietBi, employeeId.Value, model.NgayBaoTri, model.MoTa, model.ChiPhi), cancellationToken);
        if (!result.Succeeded)
        {
            ModelState.AddModelError(string.Empty, result.Error!);
            return View(model);
        }
        await AuditTrail.WriteAsync(auditDb, User, "Ghi bảo trì", "Thiết bị", model.MaThietBi, $"{model.NgayBaoTri:dd/MM/yyyy}, chi phí {VndMoney.Format(model.ChiPhi)}", cancellationToken);
        TempData["Success"] = "Đã ghi nhận lịch sử bảo trì.";
        return RedirectToAction(nameof(Details), new { id = model.MaThietBi });
    }

    // Desk staff flag a broken machine in one step; the manager follows up with a costed maintenance entry.
    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> ReportBroken(int id, string? moTa, CancellationToken cancellationToken)
    {
        var employeeId = await currentEmployeeService.GetEmployeeIdAsync(User, cancellationToken);
        var result = employeeId.HasValue
            ? await equipmentService.ReportBrokenAsync(id, employeeId.Value, moTa ?? "", cancellationToken)
            : OperationResult<int>.Failure("Tài khoản chưa liên kết hồ sơ nhân viên đang hoạt động.");
        if (result.Succeeded) await AuditTrail.WriteAsync(auditDb, User, "Báo hỏng thiết bị", "Thiết bị", id, moTa?.Trim(), cancellationToken);
        TempData[result.Succeeded ? "Success" : "Error"] = result.Succeeded ? "Đã báo hỏng, thiết bị chuyển sang bảo trì." : result.Error;
        return RedirectToAction(nameof(Details), new { id });
    }
}
