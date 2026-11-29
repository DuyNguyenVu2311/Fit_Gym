using FitGym.Application.Features.Freezes;
using FitGym.Application.Security;
using FitGym.Infrastructure.Persistence;
using FitGym.Web.Features.Shared;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace FitGym.Web.Features.Freezes;

// Package freeze: the desk asks (from the registration page), a manager approves or rejects.
[Authorize(Roles = FitGymRoles.AllCsv)]
public sealed class FreezesController(IFreezeService freezes, CurrentEmployeeService currentEmployee, FitGymDbContext auditDb) : Controller
{
    [HttpGet]
    [Authorize(Roles = FitGymRoles.QuanLy)]
    public async Task<IActionResult> Index(string? status, CancellationToken cancellationToken)
    {
        ViewData["Status"] = status;
        return View(await freezes.ListAsync(string.IsNullOrWhiteSpace(status) ? null : status, cancellationToken));
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> Request(int registrationId, DateTime start, int days, string? reason, CancellationToken cancellationToken)
    {
        var employeeId = await currentEmployee.GetEmployeeIdAsync(User, cancellationToken);
        var result = employeeId.HasValue
            ? await freezes.RequestAsync(registrationId, start, days, reason, employeeId.Value, cancellationToken)
            : FitGym.Application.Common.OperationResult<int>.Failure("Tài khoản chưa liên kết hồ sơ nhân viên đang hoạt động.");
        if (result.Succeeded) await AuditTrail.WriteAsync(auditDb, User, "Yêu cầu bảo lưu", "Đăng ký", registrationId, $"{days} ngày từ {start:dd/MM/yyyy}", cancellationToken);
        TempData[result.Succeeded ? "Success" : "Error"] = result.Succeeded ? "Đã gửi yêu cầu bảo lưu, chờ quản lý duyệt." : result.Error;
        return RedirectToAction("Details", "Registrations", new { id = registrationId });
    }

    [HttpPost, ValidateAntiForgeryToken]
    [Authorize(Roles = FitGymRoles.QuanLy)]
    public Task<IActionResult> Approve(int id, CancellationToken cancellationToken) => DecideAsync(id, approve: true, cancellationToken);

    [HttpPost, ValidateAntiForgeryToken]
    [Authorize(Roles = FitGymRoles.QuanLy)]
    public Task<IActionResult> Reject(int id, CancellationToken cancellationToken) => DecideAsync(id, approve: false, cancellationToken);

    private async Task<IActionResult> DecideAsync(int id, bool approve, CancellationToken cancellationToken)
    {
        var employeeId = await currentEmployee.GetEmployeeIdAsync(User, cancellationToken);
        if (!employeeId.HasValue) { TempData["Error"] = "Tài khoản chưa liên kết hồ sơ nhân viên đang hoạt động."; return RedirectToAction(nameof(Index)); }
        var result = approve ? await freezes.ApproveAsync(id, employeeId.Value, cancellationToken) : await freezes.RejectAsync(id, employeeId.Value, cancellationToken);
        if (result.Succeeded) await AuditTrail.WriteAsync(auditDb, User, approve ? "Duyệt bảo lưu" : "Từ chối bảo lưu", "Bảo lưu", id, null, cancellationToken);
        TempData[result.Succeeded ? "Success" : "Error"] = result.Succeeded ? (approve ? "Đã duyệt bảo lưu, ngày hết hạn đã được lùi." : "Đã từ chối bảo lưu.") : result.Error;
        return RedirectToAction(nameof(Index));
    }
}
