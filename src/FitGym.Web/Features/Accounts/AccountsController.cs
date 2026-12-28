using FitGym.Application.Security;
using FitGym.Infrastructure.Persistence;
using FitGym.Web.Features.Shared;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;

namespace FitGym.Web.Features.Accounts;

[Authorize(Roles = FitGymRoles.QuanLy)]
public sealed class AccountsController(
    AccountAdministrationService service,
    FitGymDbContext auditDb,
    UserManager<AppUser> userManager,
    SignInManager<AppUser> signInManager,
    IStaffPinService staffPinService) : Controller
{
    [HttpGet]
    public async Task<IActionResult> Index(string? search, CancellationToken cancellationToken)
    {
        var accounts = await service.ListAsync(search);
        var lockedDesks = await staffPinService.CountLockedDesksAsync(FitGymRoles.NhanVien, cancellationToken);
        return View(new AccountIndexViewModel
        {
            Search = search,
            LockedStaffDeskCount = lockedDesks,
            Accounts = accounts
        });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> UnlockStaffDesk(CancellationToken cancellationToken)
    {
        var manager = await userManager.GetUserAsync(User);
        if (manager is null) return Forbid();

        var count = await staffPinService.UnlockRoleAsync(FitGymRoles.NhanVien, manager.Id, cancellationToken);
        await AuditTrail.WriteAsync(
            auditDb,
            User,
            "Mở khóa quầy",
            "Tài khoản",
            manager.Id,
            count > 0 ? $"Đã mở khóa đăng nhập Nhân viên cho {count} thiết bị." : "Không có thiết bị Nhân viên nào đang bị khóa.");

        TempData["Success"] = count > 0
            ? $"Đã mở khóa đăng nhập quầy Nhân viên ({count} thiết bị)."
            : "Quầy Nhân viên hiện không bị khóa.";
        return RedirectToAction(nameof(Index));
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
        if (!ModelState.IsValid)
        {
            model.Pin = string.Empty;
            return View(model);
        }

        var result = await service.CreateAsync(model);
        model.Pin = string.Empty;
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
    public async Task<IActionResult> SetPin(int id)
    {
        var account = await service.GetEditAsync(id);
        if (account is null) return NotFound();
        return View(new SetPinViewModel { UserId = id, UserName = account.UserName });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> SetPin(SetPinViewModel model)
    {
        if (!ModelState.IsValid)
        {
            model.NewPin = string.Empty;
            model.ConfirmPin = string.Empty;
            return View(model);
        }

        var result = await service.SetPinAsync(model.UserId, model.NewPin);
        model.NewPin = string.Empty;
        model.ConfirmPin = string.Empty;
        if (!result.Succeeded)
        {
            ModelState.AddModelError(string.Empty, result.Error!);
            return View(model);
        }

        if (User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value == model.UserId.ToString())
        {
            var currentUser = await userManager.FindByIdAsync(model.UserId.ToString());
            if (currentUser is not null)
                await signInManager.RefreshSignInAsync(currentUser);
        }

        await AuditTrail.WriteAsync(auditDb, User, "Cấp/đổi mã đăng nhập", "Tài khoản", model.UserId, model.UserName);
        TempData["Success"] = $"Đã cập nhật mã 6 số cho {model.UserName}.";
        return RedirectToAction(nameof(Index));
    }
}
