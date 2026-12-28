using System.ComponentModel.DataAnnotations;
using System.Security.Claims;
using FitGym.Application.Features.Members;
using FitGym.Application.Security;
using FitGym.Web.Features.Shared;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace FitGym.Web.Features.Members;

public sealed class MemberAccountViewModel
{
    [Range(1, int.MaxValue)] public int MemberId { get; set; }
    public string MemberName { get; set; } = string.Empty;
    [Display(Name = "Số điện thoại đăng nhập")]
    public string UserName { get; set; } = string.Empty;
    public bool UseDefaultPassword { get; set; } = true;
    [DataType(DataType.Password), Display(Name = "Mật khẩu mới")]
    public string? Password { get; set; }
    [DataType(DataType.Password), Compare(nameof(Password), ErrorMessage = "Mật khẩu xác nhận không khớp."), Display(Name = "Xác nhận mật khẩu")]
    public string? ConfirmPassword { get; set; }
    public bool IsReset { get; set; }
}

public sealed class PasswordResetRequestsViewModel
{
    public string? Status { get; set; }
    public IReadOnlyList<PasswordResetRequestRow> Requests { get; set; } = [];
}

[Authorize(Roles = FitGymRoles.AllCsv)]
public sealed class MemberAccountsController(IMemberService members, MemberAccountService accounts, FitGym.Infrastructure.Persistence.FitGymDbContext auditDb) : Controller
{
    [HttpGet]
    public async Task<IActionResult> Create(int memberId, CancellationToken cancellationToken)
    {
        var member = await members.GetAsync(memberId, cancellationToken);
        if (member is null) return NotFound();
        if (member.MaTaiKhoan.HasValue) return RedirectToAction("Details", "Members", new { id = memberId });
        return View("Form", new MemberAccountViewModel
        {
            MemberId = memberId,
            MemberName = member.HoTen,
            UserName = member.SoDienThoai,
            UseDefaultPassword = true
        });
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> Create(MemberAccountViewModel model, CancellationToken cancellationToken)
    {
        model.IsReset = false;
        return await Save(model, false, cancellationToken);
    }

    [Authorize(Roles = FitGymRoles.AllCsv), HttpGet]
    public async Task<IActionResult> ResetPassword(int memberId, CancellationToken cancellationToken)
    {
        var member = await members.GetAsync(memberId, cancellationToken);
        if (member is null || !member.MaTaiKhoan.HasValue) return NotFound();
        return View("Form", new MemberAccountViewModel
        {
            MemberId = memberId,
            MemberName = member.HoTen,
            UserName = member.SoDienThoai,
            UseDefaultPassword = true,
            IsReset = true
        });
    }

    [Authorize(Roles = FitGymRoles.AllCsv), HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> ResetPassword(MemberAccountViewModel model, CancellationToken cancellationToken)
    {
        model.IsReset = true;
        ModelState.Remove(nameof(model.UserName));
        return await Save(model, true, cancellationToken);
    }

    [HttpGet]
    public async Task<IActionResult> ResetRequests(string? status, CancellationToken cancellationToken)
    {
        var list = await accounts.ListResetRequestsAsync(status, cancellationToken);
        return View(new PasswordResetRequestsViewModel { Status = status, Requests = list });
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> ApproveReset(int id, string? status, CancellationToken cancellationToken)
    {
        var staffId = await CurrentStaffIdAsync(cancellationToken);
        if (staffId is null) return Forbid();
        var result = await accounts.ApproveResetRequestAsync(id, staffId.Value, cancellationToken);
        if (!result.Succeeded)
        {
            TempData["Error"] = result.Error;
        }
        else
        {
            var (memberId, memberName, phone) = result.Value;
            await AuditTrail.WriteAsync(auditDb, User, "Đặt lại mật khẩu hội viên", "Hội viên", memberId, $"{memberName} ({phone}), yêu cầu #{id}");
            TempData["Success"] = $"Đã đặt lại mật khẩu về mặc định cho {memberName} ({phone}). Hội viên cần đổi mật khẩu ở lần đăng nhập tới.";
        }
        return RedirectToAction(nameof(ResetRequests), new { status });
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> RejectReset(int id, string? status, CancellationToken cancellationToken)
    {
        var staffId = await CurrentStaffIdAsync(cancellationToken);
        if (staffId is null) return Forbid();
        var result = await accounts.RejectResetRequestAsync(id, staffId.Value, cancellationToken);
        if (!result.Succeeded)
        {
            TempData["Error"] = result.Error;
        }
        else
        {
            var (memberId, memberName, phone) = result.Value;
            await AuditTrail.WriteAsync(auditDb, User, "Từ chối đặt lại mật khẩu hội viên", "Hội viên", memberId, $"{memberName} ({phone}), yêu cầu #{id}");
            TempData["Success"] = $"Đã từ chối yêu cầu đặt lại mật khẩu của {memberName} ({phone}).";
        }
        return RedirectToAction(nameof(ResetRequests), new { status });
    }

    private async Task<int?> CurrentStaffIdAsync(CancellationToken cancellationToken)
    {
        var rawId = User.FindFirstValue(ClaimTypes.NameIdentifier);
        if (!int.TryParse(rawId, out var userId)) return null;
        return await auditDb.NhanVien.AsNoTracking()
            .Where(x => x.MaTaiKhoan == userId)
            .Select(x => (int?)x.MaNhanVien)
            .SingleOrDefaultAsync(cancellationToken);
    }

    private async Task<IActionResult> Save(MemberAccountViewModel model, bool reset, CancellationToken cancellationToken)
    {
        var member = await members.GetAsync(model.MemberId, cancellationToken);
        if (member is null) return NotFound();
        model.MemberName = member.HoTen;
        model.UserName = member.SoDienThoai.Trim(); // the form shows it read-only, but a posted value must not win

        var useDefault = model.UseDefaultPassword || string.IsNullOrWhiteSpace(model.Password);
        if (!useDefault)
        {
            if (string.IsNullOrWhiteSpace(model.Password))
                ModelState.AddModelError(nameof(model.Password), "Vui lòng nhập mật khẩu mới.");
        }
        else
        {
            ModelState.Remove(nameof(model.Password));
            ModelState.Remove(nameof(model.ConfirmPassword));
        }

        if (!ModelState.IsValid) return View("Form", model);

        var result = reset
            ? (useDefault
                ? await accounts.ResetToDefaultAsync(model.MemberId, cancellationToken)
                : await accounts.ResetPasswordAsync(model.MemberId, model.Password!, cancellationToken))
            : (useDefault
                ? await accounts.CreateDefaultAsync(model.MemberId, cancellationToken)
                : await accounts.CreateAsync(model.MemberId, model.UserName, model.Password!, cancellationToken));

        if (!result.Succeeded) { ModelState.AddModelError(string.Empty, result.Error!); return View("Form", model); }
        await AuditTrail.WriteAsync(auditDb, User, reset ? "Đặt lại mật khẩu hội viên" : "Tạo tài khoản hội viên", "Hội viên", model.MemberId, $"{model.MemberName} ({member.SoDienThoai})");
        TempData["Success"] = reset
            ? "Đã đặt lại mật khẩu tài khoản hội viên. Hội viên phải đổi mật khẩu ở lần đăng nhập tới."
            : "Đã tạo tài khoản ứng dụng theo số điện thoại. Hội viên phải đổi mật khẩu ở lần đăng nhập đầu.";
        return RedirectToAction("Details", "Members", new { id = model.MemberId });
    }
}
