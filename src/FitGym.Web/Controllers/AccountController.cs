using FitGym.Application.Security;
using FitGym.Infrastructure.Persistence;
using FitGym.Web.Models.Account;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;

namespace FitGym.Web.Controllers;

public sealed class AccountController(
    UserManager<AppUser> userManager,
    SignInManager<AppUser> signInManager,
    IStaffPinService staffPinService) : Controller
{
    [AllowAnonymous]
    [HttpGet]
    public async Task<IActionResult> Login(string? returnUrl = null, string? role = null, CancellationToken cancellationToken = default)
    {
        if (User.Identity?.IsAuthenticated == true)
            return RedirectToAction("Index", "Home");

        var selectedRole = FitGymRoles.All.Contains(role ?? string.Empty, StringComparer.Ordinal)
            ? role!
            : FitGymRoles.NhanVien;
        var lockout = await staffPinService.GetLockoutStateAsync(selectedRole, GetClientIp(), cancellationToken);

        return View(new LoginViewModel
        {
            Role = selectedRole,
            ReturnUrl = returnUrl,
            LockedUntilUtc = lockout.LockedUntilUtc,
            RemainingAttempts = lockout.RemainingAttempts
        });
    }

    [AllowAnonymous]
    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Login(LoginViewModel model, CancellationToken cancellationToken = default)
    {
        if (!FitGymRoles.All.Contains(model.Role ?? string.Empty, StringComparer.Ordinal))
        {
            ModelState.AddModelError(nameof(model.Role), "Vai trò đăng nhập không hợp lệ.");
            model.Pin = string.Empty;
            return View(model);
        }

        if (!ModelState.IsValid)
        {
            model.Pin = string.Empty;
            return View(model);
        }

        var result = await staffPinService.AuthenticateAsync(model.Role!, model.Pin, GetClientIp(), cancellationToken);
        model.Pin = string.Empty;

        if (!result.Succeeded)
        {
            model.LockedUntilUtc = result.LockedUntilUtc;
            model.RemainingAttempts = result.RemainingAttempts;
            ModelState.AddModelError(string.Empty, result.ErrorMessage ?? "Mã không đúng.");
            return View(model);
        }

        var user = await userManager.FindByIdAsync(result.UserId!.Value.ToString());
        if (user is null || user.TrangThai != "HoatDong")
        {
            ModelState.AddModelError(string.Empty, "Tài khoản hiện không hoạt động. Vui lòng liên hệ quản lý.");
            return View(model);
        }

        // D15: staff web uses session-only cookie (shared counter terminals).
        await signInManager.SignInAsync(user, isPersistent: false);

        if (!string.IsNullOrWhiteSpace(model.ReturnUrl) && Url.IsLocalUrl(model.ReturnUrl))
            return LocalRedirect(model.ReturnUrl);

        return RedirectToAction("Index", "Home");
    }

    [Authorize]
    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Logout(CancellationToken cancellationToken = default)
    {
        var user = await userManager.GetUserAsync(User);
        if (user is not null)
        {
            var isManager = User.IsInRole(FitGymRoles.QuanLy);
            if (!isManager && await staffPinService.HasUnclosedShiftAsync(user.Id, cancellationToken))
            {
                TempData["Error"] = "Bạn cần chốt ca trước khi đăng xuất.";
                return RedirectToAction("Index", "Shifts", new { logoutAfterClose = true });
            }

            var role = isManager ? FitGymRoles.QuanLy : FitGymRoles.NhanVien;
            await staffPinService.RecordLogoutAsync(user.Id, role, GetClientIp(), cancellationToken);
        }

        await signInManager.SignOutAsync();
        return RedirectToAction(nameof(Login));
    }

    [AllowAnonymous]
    [HttpGet]
    public IActionResult AccessDenied() => View();

    // D3: strictly use TCP remote IP, never trust X-Forwarded-For.
    private string GetClientIp() =>
        HttpContext.Connection.RemoteIpAddress?.ToString() ?? "unknown";
}
