using FitGym.Application.Security;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

using FitGym.Web.Features.Shared;

namespace FitGym.Web.Features.Accounts;

[Authorize(Roles = FitGymRoles.QuanLy)]
public sealed class AccountsController(AccountAdministrationService service, FitGym.Infrastructure.Persistence.FitGymDbContext auditDb) : Controller
{
    [HttpGet]
    public async Task<IActionResult> Index(string? search)
    {
        var accounts = await service.ListAsync(search);
        return View(new AccountIndexViewModel { Search = search, Accounts = accounts });
    }

    [HttpGet]
    public IActionResult Create() => View(new CreateAccountViewModel
    {
        Role = FitGymRoles.NhanVien,
        NgayVaoLam = DateTime.Today
    });

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Create(CreateAccountViewModel model)
    {
        if (!ModelState.IsValid) return View(model);

        var result = await service.CreateAsync(model);
        if (!result.Succeeded)
        {
            ModelState.AddModelError(string.Empty, result.Error!);
            return View(model);
        }

        await AuditTrail.WriteAsync(auditDb, User, "Tạo tài khoản", "Tài khoản", null, $"{model.UserName}, vai trò {model.Role}");
        TempData["Success"] = "Đã tạo tài khoản nhân viên.";
        return RedirectToAction(nameof(Index));
    }

    [HttpGet]
    public async Task<IActionResult> Edit(int id)
    {
        var model = await service.GetEditAsync(id);
        return model is null ? NotFound() : View(model);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Edit(EditAccountViewModel model)
    {
        if (!ModelState.IsValid) return View(model);

        var currentUserName = User.Identity?.Name ?? string.Empty;
        var result = await service.UpdateAsync(model, currentUserName);
        if (!result.Succeeded)
        {
            ModelState.AddModelError(string.Empty, result.Error!);
            return View(model);
        }

        await AuditTrail.WriteAsync(auditDb, User, "Sửa tài khoản", "Tài khoản", model.UserId, $"Vai trò {model.Role}, trạng thái {model.TrangThai}");
        TempData["Success"] = "Đã cập nhật tài khoản.";
        return RedirectToAction(nameof(Index));
    }

    [HttpGet]
    public async Task<IActionResult> ResetPassword(int id)
    {
        var account = await service.GetEditAsync(id);
        if (account is null) return NotFound();
        return View(new ResetPasswordViewModel { UserId = id, UserName = account.UserName });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> ResetPassword(ResetPasswordViewModel model)
    {
        if (!ModelState.IsValid) return View(model);

        var self = User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value == model.UserId.ToString();
        var result = await service.ResetPasswordAsync(model.UserId, model.NewPassword, forceChange: !self);
        if (!result.Succeeded)
        {
            ModelState.AddModelError(string.Empty, result.Error!);
            return View(model);
        }

        await AuditTrail.WriteAsync(auditDb, User, "Đặt lại mật khẩu", "Tài khoản", model.UserId, model.UserName);
        TempData["Success"] = $"Đã đặt lại mật khẩu cho {model.UserName}.";
        return RedirectToAction(nameof(Index));
    }
}

