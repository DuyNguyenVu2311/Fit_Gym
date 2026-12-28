using FitGym.Application.Common;
using FitGym.Infrastructure.Features.Members;
using Microsoft.EntityFrameworkCore;
using FitGym.Application.Features.Members;
using FitGym.Application.Features.Packages;
using FitGym.Application.Features.Registrations;
using FitGym.Application.Security;
using FitGym.Web.Features.Shared;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.DataProtection;
using System.Text.Json;
using System.Security.Cryptography;
using System.Security.Claims;
using Microsoft.AspNetCore.WebUtilities;

namespace FitGym.Web.Features.Registrations;

[Authorize(Roles = FitGymRoles.AllCsv)]
public sealed class RegistrationsController(
    FitGym.Infrastructure.Persistence.FitGymDbContext auditDb,
    IRegistrationService registrationService,
    IMemberService memberService,
    IPackageService packageService,
    CurrentEmployeeService currentEmployeeService,
    IDataProtectionProvider dataProtectionProvider,
    FitGym.Application.Features.Payments.IMembershipPaymentConfirmation paymentConfirmation) : Controller
{
    private readonly IDataProtector _quoteProtector = dataProtectionProvider.CreateProtector("FitGym.RegistrationQuote.v1");

    [HttpGet]
    [ResponseCache(NoStore = true, Location = ResponseCacheLocation.None)]
    public async Task<IActionResult> Quote(int memberId, int packageId, DateTime startDate, CancellationToken cancellationToken)
    {
        // NewCustomer: the profile is created only when the form is submitted, together with the payment.
        var member = memberId == RegistrationCreateViewModel.NewCustomer ? null : await memberService.GetAsync(memberId, cancellationToken);
        if (memberId != RegistrationCreateViewModel.NewCustomer && (member is null || member.TrangThai != MemberStatuses.Active))
            return BadRequest(new { message = "Vui lòng chọn hội viên đang hoạt động." });
        if (startDate == default || startDate.Date < DateTime.Today)
            return BadRequest(new { message = "Vui lòng chọn ngày bắt đầu từ hôm nay trở đi." });
        var package = await packageService.GetAsync(packageId, cancellationToken);
        if (package is null || package.TrangThai != PackageStatuses.Active)
            return BadRequest(new { message = "Gói tập không còn được cung cấp. Vui lòng chọn lại." });
        // Same pricing rule as RegistrationService (best active promotion), so the signed quote matches the saved total.
        var price = await registrationService.QuotePriceAsync(package.MaGoiTap, cancellationToken);
        if (!price.Succeeded) return BadRequest(new { message = price.Error });
        try
        {
            var terms = RegistrationTerms.Calculate(startDate, package.ThoiHanThang, price.Value!.Price);
            return QuoteResult(memberId, package.MaGoiTap, package.TenGoi, terms, 0, price.Value);
        }
        catch (ArgumentException error) { return BadRequest(new { message = error.Message }); }
    }

    [HttpGet]
    [ResponseCache(NoStore = true, Location = ResponseCacheLocation.None)]
    public async Task<IActionResult> RenewalQuote(int registrationId, int packageId, CancellationToken cancellationToken)
    {
        var source = await registrationService.GetAsync(registrationId, cancellationToken);
        if (source is null) return NotFound(new { message = "Không tìm thấy đăng ký cần gia hạn." });
        var quote = await registrationService.QuoteRenewalAsync(registrationId, packageId, cancellationToken);
        if (!quote.Succeeded) return BadRequest(new { message = quote.Error });
        var package = await packageService.GetAsync(packageId, cancellationToken);
        var price = await registrationService.QuotePriceAsync(packageId, cancellationToken);
        return QuoteResult(source.MaHoiVien, packageId, package!.TenGoi, quote.Value!, registrationId, price.Value);
    }

    private IActionResult QuoteResult(int memberId, int packageId, string name, RegistrationTerms terms, int sourceId, FitGym.Application.Features.Promotions.PromotionPrice? price = null)
    {
        var token = _quoteProtector.Protect(JsonSerializer.Serialize(new RegistrationQuoteSnapshot(memberId, packageId, sourceId, terms, DateTime.UtcNow.AddMinutes(15), User.FindFirstValue(ClaimTypes.NameIdentifier)!)));
        return Json(new { memberId, packageId, packageName = name, startDate = terms.StartDate.ToString("yyyy-MM-dd"), endDate = terms.EndDate.ToString("yyyy-MM-dd"), total = terms.Total,
            originalTotal = price?.Original ?? terms.Total, promotionName = price?.PromotionName, promotionPercent = price?.Percent ?? 0, quoteToken = token });
    }

    private RegistrationTerms? ReadQuote(string? token, int memberId, int packageId, int sourceId, DateTime? startDate = null)
    {
        if (string.IsNullOrWhiteSpace(token)) return null;
        try
        {
            var snapshot = JsonSerializer.Deserialize<RegistrationQuoteSnapshot>(_quoteProtector.Unprotect(token));
            if (snapshot is null || snapshot.AccountId != User.FindFirstValue(ClaimTypes.NameIdentifier) || snapshot.ExpiresUtc <= DateTime.UtcNow || snapshot.MemberId != memberId || snapshot.PackageId != packageId || snapshot.SourceRegistrationId != sourceId ||
                (startDate.HasValue && snapshot.Terms.StartDate != startDate.Value.Date)) return null;
            return snapshot.Terms;
        }
        catch (Exception error) when (error is CryptographicException or JsonException or FormatException) { return null; }
    }

    [HttpGet]
    public async Task<IActionResult> Index(string? search, string? status, CancellationToken cancellationToken)
    {
        await registrationService.PurgeStaleDraftsAsync(cancellationToken);
        var registrations = await registrationService.SearchAsync(search, status, cancellationToken);
        return View(new RegistrationIndexViewModel
        {
            Search = search,
            Status = status,
            Registrations = registrations
        });
    }

    [HttpGet]
    public async Task<IActionResult> Details(int id, CancellationToken cancellationToken)
    {
        var registration = await registrationService.GetAsync(id, cancellationToken);
        if (registration is null) return NotFound();
        // The page offers only what this package allows: a day pass is not renewed, frozen or tied to a member profile.
        var months = (await packageService.GetAsync(registration.MaGoiTap, cancellationToken))?.ThoiHanThang ?? 0;
        ViewData["DayPass"] = months == 0;
        ViewData["FreezeMaxDays"] = FitGym.Application.Features.Freezes.IFreezeService.MaxDays(months);
        ViewData["DraftMember"] = await registrationService.IsDraftMemberAsync(registration.MaHoiVien, cancellationToken);
        return View(registration);
    }

    [HttpGet]
    public async Task<IActionResult> Create(int? memberId, CancellationToken cancellationToken)
    {
        await registrationService.PurgeStaleDraftsAsync(cancellationToken);
        var model = new RegistrationCreateViewModel
        {
            MaHoiVien = memberId ?? 0,
            NgayBatDau = DateTime.Today
        };
        await PopulateCreateOptionsAsync(model, cancellationToken);
        return View(model);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Create(RegistrationCreateViewModel model, CancellationToken cancellationToken)
    {
        var confirmedTerms = ReadQuote(model.QuoteToken, model.MaHoiVien, model.MaGoiTap, 0, model.NgayBatDau);
        if (confirmedTerms is null) ModelState.AddModelError(nameof(model.QuoteToken), "Thông tin giá/thời hạn chưa được xác nhận hoặc đã hết hạn. Vui lòng xem lại gói tập.");
        if (model.PhuongThucThanhToan == PaymentMethods.Cash && !model.CashReceived)
            ModelState.AddModelError(nameof(model.CashReceived), "Nhân viên phải xác nhận đã nhận đủ tiền mặt trước khi hoàn tất.");
        var newCustomer = model.MaHoiVien == RegistrationCreateViewModel.NewCustomer;
        if (model.MaHoiVien == 0) ModelState.AddModelError(nameof(model.MaHoiVien), "Vui lòng chọn hội viên hoặc khách mới.");
        if (newCustomer && string.IsNullOrWhiteSpace(model.HoTenMoi)) ModelState.AddModelError(nameof(model.HoTenMoi), "Vui lòng nhập họ tên khách.");
        if (newCustomer && string.IsNullOrWhiteSpace(model.SoDienThoaiMoi)) ModelState.AddModelError(nameof(model.SoDienThoaiMoi), "Vui lòng nhập số điện thoại khách.");
        if (!ModelState.IsValid)
        {
            await PopulateCreateOptionsAsync(model, cancellationToken);
            return View(model);
        }

        var employeeId = await currentEmployeeService.GetEmployeeIdAsync(User, cancellationToken);
        if (!employeeId.HasValue)
        {
            ModelState.AddModelError(string.Empty, "Tài khoản đăng nhập chưa liên kết hồ sơ nhân viên đang hoạt động.");
            await PopulateCreateOptionsAsync(model, cancellationToken);
            return View(model);
        }

        var submissionKey = Convert.ToHexString(SHA256.HashData(WebEncoders.Base64UrlDecode(model.QuoteToken!)));
        // A new customer gets a profile only together with the registration; if the registration fails the profile goes too.
        var memberId = model.MaHoiVien;
        var createdMember = false;
        if (newCustomer)
        {
            // The same form posted again (lost response, Back + resubmit): show what was saved instead of failing on the phone.
            var replayed = await auditDb.ThanhToan.AsNoTracking().Where(p => p.MaYeuCau == submissionKey && p.MaDangKy != null).Select(p => p.MaDangKy).FirstOrDefaultAsync(cancellationToken);
            if (replayed is int savedId) return RedirectToAction(nameof(Details), new { id = savedId });
            // A hidden draft with this phone: send the desk to its open QR request, or reuse a draft left without one.
            var phone = model.SoDienThoaiMoi!.Trim();
            var draftId = await auditDb.HoiVien.AsNoTracking().Where(m => m.SoDienThoai == phone).Drafts(auditDb).Select(m => (int?)m.MaHoiVien).FirstOrDefaultAsync(cancellationToken);
            var openRequest = draftId is null ? null : await auditDb.DangKyGoiTap.AsNoTracking()
                .Where(r => r.MaHoiVien == draftId && r.TrangThai == RegistrationStatuses.PendingPayment).Select(r => (int?)r.MaDangKy).FirstOrDefaultAsync(cancellationToken);
            if (openRequest is int pendingId)
            {
                TempData["Error"] = "Số điện thoại này đang có yêu cầu QR chờ thanh toán. Xác nhận đã nhận tiền, hoặc hủy yêu cầu rồi đăng ký lại.";
                return RedirectToAction(nameof(Details), new { id = pendingId });
            }
            if (draftId is int reuse) memberId = reuse;
            else
            {
                var created = await memberService.CreateAsync(new MemberCreateRequest(model.HoTenMoi!.Trim(), model.NgaySinhMoi, model.GioiTinhMoi, null, phone, DateTime.Today), cancellationToken);
                if (!created.Succeeded)
                {
                    ModelState.AddModelError(string.Empty, created.Error!);
                    await PopulateCreateOptionsAsync(model, cancellationToken);
                    return View(model);
                }
                memberId = created.Value;
                createdMember = true;
            }
        }
        OperationResult<int> result;
        try
        {
            result = await registrationService.CreateAsync(new RegistrationCreateRequest(
                memberId,
                model.MaGoiTap,
                employeeId.Value,
                model.NgayBatDau,
                model.PhuongThucThanhToan,
                confirmedTerms,
                submissionKey), cancellationToken);
        }
        catch when (createdMember)
        {
            // Deadlock, timeout or a dropped request: never leave a hidden profile with no registration behind.
            await auditDb.HoiVien.Where(x => x.MaHoiVien == memberId && !auditDb.DangKyGoiTap.Any(r => r.MaHoiVien == x.MaHoiVien)).ExecuteDeleteAsync(CancellationToken.None);
            throw;
        }
        if (!result.Succeeded)
        {
            if (createdMember) await auditDb.HoiVien.Where(x => x.MaHoiVien == memberId && !auditDb.DangKyGoiTap.Any(r => r.MaHoiVien == x.MaHoiVien)).ExecuteDeleteAsync(CancellationToken.None);
            ModelState.AddModelError(string.Empty, result.Error!);
            await PopulateCreateOptionsAsync(model, cancellationToken);
            return View(model);
        }

        await AuditTrail.WriteAsync(auditDb, User, "Đăng ký gói", "Đăng ký", result.Value, $"{model.PhuongThucThanhToan}, hội viên {memberId}{(newCustomer ? " (khách mới)" : "")}, gói {model.MaGoiTap}");
        TempData["Success"] = model.PhuongThucThanhToan == PaymentMethods.Cash
            ? "Đăng ký và thanh toán tiền mặt đã được ghi nhận."
            : "Đã tạo yêu cầu QR. Đăng ký đang chờ thanh toán và chưa có hiệu lực.";
        return RedirectToAction(nameof(Details), new { id = result.Value });
    }

    // Frees a member stuck on an unpaid QR request; paid registrations can never be cancelled here.
    // Desk staff may drop a new customer's unpaid QR request (no profile is kept); anything else stays with the manager.
    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Cancel(int id, CancellationToken cancellationToken)
    {
        var registration = await registrationService.GetAsync(id, cancellationToken);
        if (registration is null) return NotFound();
        if (!User.IsInRole(FitGymRoles.QuanLy) && !await registrationService.IsDraftMemberAsync(registration.MaHoiVien, cancellationToken)) return Forbid();
        var result = await registrationService.CancelPendingAsync(id, cancellationToken);
        if (result.Succeeded) await AuditTrail.WriteAsync(auditDb, User, "Hủy đăng ký", "Đăng ký", id, result.Value ? $"Khách mới {registration.HoTenHoiVien}, xóa hồ sơ tạm" : null, cancellationToken);
        if (!result.Succeeded) { TempData["Error"] = result.Error; return RedirectToAction(nameof(Details), new { id }); }
        TempData["Success"] = result.Value ? "Đã hủy yêu cầu QR và xóa hồ sơ tạm của khách mới." : "Đã hủy yêu cầu đăng ký chưa thanh toán.";
        return result.Value ? RedirectToAction(nameof(Index)) : RedirectToAction(nameof(Details), new { id });
    }

    // The desk confirms a QR transfer on the registration itself, after checking the bank app.
    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> Confirm(int id, bool receiptVerified, CancellationToken cancellationToken)
    {
        var registration = await registrationService.GetAsync(id, cancellationToken);
        if (registration is null) return NotFound();
        var employeeId = await currentEmployeeService.GetEmployeeIdAsync(User, cancellationToken);
        var error = !receiptVerified ? "Vui lòng kiểm tra giao dịch và xác nhận đã nhận đủ tiền."
            : registration.MaThanhToan is null || registration.TrangThaiThanhToan != PaymentStatuses.Pending ? "Đăng ký này không có khoản QR đang chờ."
            : !employeeId.HasValue ? "Tài khoản chưa có hồ sơ nhân viên đang hoạt động." : null;
        if (error is null)
        {
            var result = await paymentConfirmation.ConfirmAsync(registration.MaThanhToan!.Value, employeeId!.Value, cancellationToken);
            error = result.Succeeded ? null : result.Error;
            if (result.Succeeded) await AuditTrail.WriteAsync(auditDb, User, "Xác nhận thanh toán QR", "Thanh toán", registration.MaThanhToan, $"DK-{id:D6}", cancellationToken);
        }
        // Re-read: a late confirmation moves the period.
        var saved = error is null ? await registrationService.GetAsync(id, cancellationToken) : null;
        TempData[error is null ? "Success" : "Error"] = error ?? $"Đã xác nhận thanh toán, gói tập có hiệu lực từ {saved!.NgayBatDau:dd/MM/yyyy} đến {saved.NgayKetThuc:dd/MM/yyyy}.";
        return RedirectToAction(nameof(Details), new { id });
    }

    [HttpGet]
    public async Task<IActionResult> QrCode(int id, CancellationToken cancellationToken)
    {
        var r = await registrationService.GetAsync(id, cancellationToken);
        if (r is null || r.MaThanhToan is null || r.PhuongThucThanhToan != PaymentMethods.Qr || r.TrangThaiThanhToan != PaymentStatuses.Pending) return NotFound();
        using var data = QRCoder.QRCodeGenerator.GenerateQrCode(
            FitGym.Application.Features.Payments.PaymentQrPayload.Format(r.MaThanhToan.Value, r.TongTien, r.MaYeuCauThanhToan ?? ""), QRCoder.QRCodeGenerator.ECCLevel.Q);
        using var renderer = new QRCoder.SvgQRCode(data);
        Response.Headers.CacheControl = "no-store";
        Response.Headers.XContentTypeOptions = "nosniff";
        return File(System.Text.Encoding.UTF8.GetBytes(renderer.GetGraphic()), "image/svg+xml");
    }

    [HttpGet]
    public async Task<IActionResult> Renew(int id, CancellationToken cancellationToken)
    {
        var source = await registrationService.GetAsync(id, cancellationToken);
        if (source is null) return NotFound();
        var model = new RenewalViewModel
        {
            MaDangKyGoc = source.MaDangKy,
            MaGoiTap = source.MaGoiTap,
            HoTenHoiVien = source.HoTenHoiVien
        };
        await PopulateRenewalOptionsAsync(model, cancellationToken);
        return View(model);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Renew(RenewalViewModel model, CancellationToken cancellationToken)
    {
        var source = await registrationService.GetAsync(model.MaDangKyGoc, cancellationToken);
        var confirmedTerms = source is null ? null : ReadQuote(model.QuoteToken, source.MaHoiVien, model.MaGoiTap, model.MaDangKyGoc);
        if (confirmedTerms is null) ModelState.AddModelError(nameof(model.QuoteToken), "Vui lòng xem lại thời hạn và giá gia hạn trước khi thanh toán.");
        if (model.PhuongThucThanhToan == PaymentMethods.Cash && !model.CashReceived)
            ModelState.AddModelError(nameof(model.CashReceived), "Nhân viên phải xác nhận đã nhận đủ tiền mặt trước khi hoàn tất gia hạn.");
        if (!ModelState.IsValid)
        {
            await PopulateRenewalOptionsAsync(model, cancellationToken);
            return View(model);
        }

        var employeeId = await currentEmployeeService.GetEmployeeIdAsync(User, cancellationToken);
        if (!employeeId.HasValue)
        {
            ModelState.AddModelError(string.Empty, "Tài khoản đăng nhập chưa liên kết hồ sơ nhân viên đang hoạt động.");
            await PopulateRenewalOptionsAsync(model, cancellationToken);
            return View(model);
        }

        var result = await registrationService.RenewAsync(new RenewalCreateRequest(
            model.MaDangKyGoc, model.MaGoiTap, employeeId.Value, model.PhuongThucThanhToan, confirmedTerms,
            Convert.ToHexString(SHA256.HashData(WebEncoders.Base64UrlDecode(model.QuoteToken!)))),
            cancellationToken);
        if (!result.Succeeded)
        {
            ModelState.AddModelError(string.Empty, result.Error!);
            await PopulateRenewalOptionsAsync(model, cancellationToken);
            return View(model);
        }

        await AuditTrail.WriteAsync(auditDb, User, "Gia hạn gói", "Đăng ký", result.Value, $"{model.PhuongThucThanhToan}, gói {model.MaGoiTap}");
        TempData["Success"] = model.PhuongThucThanhToan == PaymentMethods.Cash
            ? "Gia hạn và thanh toán tiền mặt đã được ghi nhận."
            : "Đã tạo yêu cầu QR. Kỳ gia hạn đang chờ thanh toán và chưa có hiệu lực.";
        return RedirectToAction(nameof(Details), new { id = result.Value });
    }

    private async Task PopulateCreateOptionsAsync(RegistrationCreateViewModel model, CancellationToken cancellationToken)
    {
        model.Members = await memberService.SearchAsync(null, MemberStatuses.Active, cancellationToken);
        model.Packages = (await packageService.SearchAsync(null, PackageStatuses.Active, cancellationToken)).Where(p => p.ThoiHanThang > 0).ToList(); // day pass: desk only
    }

    private async Task PopulateRenewalOptionsAsync(RenewalViewModel model, CancellationToken cancellationToken) =>
        model.Packages = (await packageService.SearchAsync(null, PackageStatuses.Active, cancellationToken)).Where(p => p.ThoiHanThang > 0).ToList(); // day pass: desk only
}

