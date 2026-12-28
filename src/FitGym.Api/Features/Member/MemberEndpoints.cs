using System.Security.Claims;
using System.Text.RegularExpressions;
using FitGym.Application.Models;
using FitGym.Infrastructure.Persistence;
using FitGym.Infrastructure.Identity;
using FitGym.Infrastructure.Features.Freezes;
using FitGym.Application.Features.Registrations;
using FitGym.Application.Features.Freezes;
using FitGym.Application.Features.Members;
using FitGym.Application.Features.Packages;
using FitGym.Application.Features.Payments;
using FitGym.Application.Features.Organization;
using FitGym.Application.Security;
using QRCoder;
using Microsoft.AspNetCore.Authentication.BearerToken;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;

namespace FitGym.Api.Features.Member;

public sealed record CurrentMemberSubscriptionDto(
    int RegistrationId,
    string PackageName,
    DateTime StartDate,
    DateTime EndDate,
    decimal TotalAmount,
    string RegistrationStatus,
    string? PaymentMethod,
    string? PaymentStatus,
    string? PaymentRequestCode,
    DateTime EffectiveEndDate,
    DateTime? FrozenUntil,
    int MaxFreezeDays,
    bool PendingFreeze);
public sealed record ForgotPasswordRequest(string? PhoneNumber, string? Note = null);

public static class MemberEndpoints
{
    public const string PasswordChangeRequiredCode = "PASSWORD_CHANGE_REQUIRED";
    public const string AccountLockedCode = "ACCOUNT_LOCKED";
    public const string SignInLimitPolicy = "sign-in";
    private const string ForgotPasswordNeutralMessage =
        "Nếu số điện thoại đã đăng ký tài khoản hội viên, yêu cầu đặt lại mật khẩu đã được gửi tới nhân viên phòng tập.";

    public static IEndpointRouteBuilder MapMemberEndpoints(this IEndpointRouteBuilder endpoints)
    {
        endpoints.MapPost("/api/auth/login", LoginAsync).AllowAnonymous().RequireRateLimiting(SignInLimitPolicy);
        endpoints.MapPost("/api/auth/refresh", RefreshAsync).AllowAnonymous();
        endpoints.MapPost("/api/auth/forgot-password", ForgotPasswordAsync).AllowAnonymous().RequireRateLimiting(SignInLimitPolicy);

        var memberApi = endpoints.MapGroup(string.Empty).RequireAuthorization();
        AddSessionAndPasswordGate(memberApi);
        memberApi.MapPost("/api/auth/logout", LogoutAsync);
        memberApi.MapGet("/api/member/me", GetProfileAsync);
        memberApi.MapGet("/api/member/subscriptions/current", GetCurrentSubscriptionAsync);
        memberApi.MapGet("/api/member/subscriptions", GetSubscriptionsAsync);
        memberApi.MapGet("/api/member/packages", GetPackagesAsync);
        memberApi.MapGet("/api/member/renewals/quote", GetRenewalQuoteAsync);
        memberApi.MapPost("/api/member/renewals", CreateRenewalAsync);
        memberApi.MapGet("/api/member/payments", GetPaymentsAsync);
        memberApi.MapGet("/api/member/payments/{paymentId:int}/qr", GetPaymentQrAsync);
        memberApi.MapGet("/api/member/check-ins", GetCheckInsAsync);
        memberApi.MapGet("/api/member/gym", GetGymAsync);
        memberApi.MapGet("/api/member/check-in-code", GetCheckInCodeAsync);
        memberApi.MapMemberTrainingEndpoints();
        memberApi.MapMemberPlanEndpoints();
        memberApi.MapMemberWorkoutEndpoints();
        memberApi.MapMemberFaceEndpoints();
        return endpoints;
    }

    internal static void AddSessionAndPasswordGate(RouteGroupBuilder group)
    {
        group.AddEndpointFilter(async (context, next) =>
        {
            var users = context.HttpContext.RequestServices.GetRequiredService<UserManager<AppUser>>();
            if (!await AccountSession.IsCurrentAsync(context.HttpContext.User, users))
                return Results.Unauthorized();

            var path = context.HttpContext.Request.Path.Value ?? string.Empty;
            // Locking a member at the desk ends app access at once; only signing out still works.
            if (!path.Equals("/api/auth/logout", StringComparison.OrdinalIgnoreCase)
                && await IsLockedMemberAsync(users.GetUserId(context.HttpContext.User), context.HttpContext.RequestServices.GetRequiredService<FitGymDbContext>()))
                return AccountLocked();
            var allowedWhenMustChange = path.Equals("/api/auth/change-password", StringComparison.OrdinalIgnoreCase)
                || path.Equals("/api/auth/logout", StringComparison.OrdinalIgnoreCase);
            if (!allowedWhenMustChange)
            {
                var user = await users.GetUserAsync(context.HttpContext.User);
                if (user is { PhaiDoiMatKhau: true })
                {
                    return Results.Json(
                        new
                        {
                            code = PasswordChangeRequiredCode,
                            message = "Bạn cần đổi mật khẩu lần đầu trước khi tiếp tục sử dụng ứng dụng."
                        },
                        statusCode: StatusCodes.Status403Forbidden);
                }
            }
            return await next(context);
        });
    }

    private static async Task<IResult> LogoutAsync(ClaimsPrincipal principal, UserManager<AppUser> userManager)
    {
        var user = await userManager.GetUserAsync(principal);
        if (user is null) return Results.Unauthorized();
        await userManager.UpdateSecurityStampAsync(user);
        return Results.NoContent();
    }

    private static async Task<IResult> ForgotPasswordAsync(
        ForgotPasswordRequest request,
        FitGymDbContext db,
        CancellationToken cancellationToken)
    {
        var phone = request.PhoneNumber?.Trim() ?? string.Empty;
        if (!Regex.IsMatch(phone, "^0[0-9]{9}$"))
            return Results.BadRequest(new { message = "Số điện thoại phải gồm đúng 10 chữ số và bắt đầu bằng số 0." });

        var note = string.IsNullOrWhiteSpace(request.Note) ? null : request.Note.Trim();
        if (note is { Length: > 300 })
            return Results.BadRequest(new { message = "Ghi chú không vượt quá 300 ký tự." });

        var member = await db.HoiVien.AsNoTracking()
            .SingleOrDefaultAsync(x => !x.LaHeThong && x.SoDienThoai == phone && x.MaTaiKhoan != null, cancellationToken);
        if (member is not null)
        {
            var hasPending = await db.YeuCauDatLaiMatKhau.AsNoTracking()
                .AnyAsync(x => x.SoDienThoai == phone && x.TrangThai == "ChoXuLy", cancellationToken);
            if (!hasPending)
            {
                var vnToday = DateTime.UtcNow.AddHours(7).Date;
                var dayStartUtc = vnToday.AddHours(-7);
                var dayEndUtc = dayStartUtc.AddDays(1);
                var countToday = await db.YeuCauDatLaiMatKhau.AsNoTracking()
                    .CountAsync(x => x.SoDienThoai == phone && x.NgayTao >= dayStartUtc && x.NgayTao < dayEndUtc, cancellationToken);
                if (countToday < 3)
                {
                    db.YeuCauDatLaiMatKhau.Add(new YeuCauDatLaiMatKhau
                    {
                        MaHoiVien = member.MaHoiVien,
                        SoDienThoai = phone,
                        TrangThai = "ChoXuLy",
                        GhiChu = note,
                        NgayTao = DateTime.UtcNow
                    });
                    try
                    {
                        await db.SaveChangesAsync(cancellationToken);
                    }
                    catch (DbUpdateException)
                    {
                        // Concurrent duplicate ChoXuLy request hits the filtered unique index; stay neutral.
                        db.ChangeTracker.Clear();
                    }
                }
            }
        }

        return Results.Ok(new { message = ForgotPasswordNeutralMessage });
    }

    private static async Task<IResult> LoginAsync(
        ApiLoginRequest request,
        UserManager<AppUser> userManager,
        SignInManager<AppUser> signInManager,
        IUserClaimsPrincipalFactory<AppUser> principalFactory,
        FitGymDbContext db)
    {
        if (string.IsNullOrWhiteSpace(request.UserNameOrEmail) || string.IsNullOrWhiteSpace(request.Password))
            return Results.ValidationProblem(new Dictionary<string, string[]> { ["credentials"] = ["Vui lòng nhập tài khoản và mật khẩu."] });

        var value = request.UserNameOrEmail.Trim();
        var user = value.Contains('@')
            ? await userManager.FindByEmailAsync(value)
            : await userManager.FindByNameAsync(value);
        if (user is null || user.TrangThai != "HoatDong") return Results.Unauthorized();
        // D9: API login is strictly for HoiVien; reject QuanLy/NhanVien before password check without leaking role.
        if (!await IsMemberOnlyAsync(user, userManager, db)) return Results.Unauthorized();
        var passwordResult = await signInManager.CheckPasswordSignInAsync(user, request.Password, lockoutOnFailure: true);
        if (passwordResult.IsLockedOut)
        {
            var end = await userManager.GetLockoutEndDateAsync(user);
            var minutes = end is null ? 15 : Math.Max(1, (int)Math.Ceiling((end.Value - DateTimeOffset.UtcNow).TotalMinutes));
            return Results.Json(
                new { message = $"Tài khoản tạm khóa do nhập sai mật khẩu nhiều lần. Thử lại sau {minutes} phút." },
                statusCode: StatusCodes.Status423Locked);
        }
        if (!passwordResult.Succeeded) return Results.Unauthorized();
        if (await IsLockedMemberAsync(user.Id.ToString(), db)) return AccountLocked(); // only after the right password

        var principal = await principalFactory.CreateAsync(user);
        return Results.SignIn(principal, authenticationScheme: IdentityConstants.BearerScheme);
    }

    /// Trades a refresh token (issued with every sign-in) for a new access token, so members are not signed out every hour.
    private static async Task<IResult> RefreshAsync(
        ApiRefreshRequest request,
        IOptionsMonitor<BearerTokenOptions> bearerOptions,
        UserManager<AppUser> userManager,
        IUserClaimsPrincipalFactory<AppUser> principalFactory,
        FitGymDbContext db)
    {
        if (string.IsNullOrWhiteSpace(request.RefreshToken)) return Results.Unauthorized();
        var ticket = bearerOptions.Get(IdentityConstants.BearerScheme).RefreshTokenProtector.Unprotect(request.RefreshToken);
        // Same checks as every member request: active account, unchanged password stamp and roles.
        if (ticket?.Properties.ExpiresUtc is not { } expires || expires <= DateTimeOffset.UtcNow ||
            !await AccountSession.IsCurrentAsync(ticket.Principal, userManager))
            return Results.Unauthorized();
        var user = (await userManager.GetUserAsync(ticket.Principal))!;
        if (!await IsMemberOnlyAsync(user, userManager, db)) return Results.Unauthorized();
        if (await IsLockedMemberAsync(user.Id.ToString(), db)) return AccountLocked();
        return Results.SignIn(await principalFactory.CreateAsync(user), authenticationScheme: IdentityConstants.BearerScheme);
    }

    private static async Task<bool> IsLockedMemberAsync(string? userId, FitGymDbContext db) =>
        int.TryParse(userId, out var id) && await db.HoiVien.AsNoTracking()
            .AnyAsync(x => x.MaTaiKhoan == id && x.TrangThai != FitGym.Application.Features.Members.MemberStatuses.Active);

    private static IResult AccountLocked() => Results.Json(
        new { code = AccountLockedCode, message = "Tài khoản đã bị khóa, liên hệ quầy." }, statusCode: StatusCodes.Status403Forbidden);

    /// The app is for members only: staff and managers sign in on the web, and every app account needs a HOI_VIEN record.
    private static async Task<bool> IsMemberOnlyAsync(AppUser user, UserManager<AppUser> userManager, FitGymDbContext db)
    {
        var roles = await userManager.GetRolesAsync(user);
        if (roles.Contains(FitGymRoles.QuanLy) || roles.Contains(FitGymRoles.NhanVien)) return false;
        return await db.HoiVien.AsNoTracking().AnyAsync(x => x.MaTaiKhoan == user.Id);
    }

    private static async Task<IResult> GetProfileAsync(
        ClaimsPrincipal principal,
        FitGymDbContext db,
        CancellationToken cancellationToken)
    {
        var member = await ResolveMemberAsync(principal, db, cancellationToken);
        if (member is null) return Results.NotFound(new { message = "Tài khoản chưa liên kết hồ sơ hội viên." });
        var hasConsent = await db.DongYSinhTracHoc.AsNoTracking()
            .AnyAsync(x => x.MaHoiVien == member.MaHoiVien && x.NgayRutLai == null, cancellationToken);
        var hasFaceData = await db.DuLieuKhuonMat.AsNoTracking()
            .AnyAsync(x => x.MaHoiVien == member.MaHoiVien && x.DangHoatDong, cancellationToken);
        return Results.Ok(new MemberProfileDto(
            member.MaHoiVien, member.HoTen, member.NgaySinh, member.GioiTinh,
            member.DiaChi, member.SoDienThoai, member.NgayThamGia,
            member.TrangThai, hasConsent, hasFaceData));
    }

    private static async Task<IResult> GetCurrentSubscriptionAsync(
        ClaimsPrincipal principal,
        FitGymDbContext db,
        CancellationToken cancellationToken)
    {
        var member = await ResolveMemberAsync(principal, db, cancellationToken);
        if (member is null) return Results.NotFound(new { message = "Tài khoản chưa liên kết hồ sơ hội viên." });
        var today = DateTime.UtcNow.AddHours(7).Date;
        var subscription = await (
            from registration in db.DangKyGoiTap.AsNoTracking()
            join package in db.GoiTap.AsNoTracking() on registration.MaGoiTap equals package.MaGoiTap
            join payment in db.ThanhToan.AsNoTracking() on registration.MaDangKy equals payment.MaDangKy into payments
            from payment in payments.Where(x => x.TrangThai == PaymentStatuses.Succeeded).OrderByDescending(x => x.MaThanhToan).Take(1).DefaultIfEmpty()
            where registration.MaHoiVien == member.MaHoiVien && registration.TrangThai == RegistrationStatuses.Active
                && registration.NgayBatDau <= today && registration.NgayKetThuc >= today
                && payment != null && payment.TrangThai == PaymentStatuses.Succeeded
            orderby registration.NgayKetThuc descending, registration.MaDangKy descending
            select new
            {
                registration.MaDangKy, package.TenGoi, registration.NgayBatDau, registration.NgayKetThuc,
                registration.TongTien, registration.TrangThai, package.ThoiHanThang,
                PaymentMethod = payment.PhuongThuc, PaymentStatus = payment.TrangThai, PaymentRequestCode = payment.MaYeuCau
            })
            .FirstOrDefaultAsync(cancellationToken);
        if (subscription is null) return Results.NoContent();
        var frozenUntil = await FreezeService.FrozenUntilAsync(db, subscription.MaDangKy, today, cancellationToken);
        var approvedFreezeDays = await db.BaoLuu.AsNoTracking()
            .Where(x => x.MaDangKy == subscription.MaDangKy && x.TrangThai == FreezeStatuses.Approved)
            .SumAsync(x => (int?)x.SoNgay, cancellationToken) ?? 0;
        var pendingFreeze = await db.BaoLuu.AsNoTracking()
            .AnyAsync(x => x.MaDangKy == subscription.MaDangKy && x.TrangThai == FreezeStatuses.Pending, cancellationToken);
        var effectiveEndDate = subscription.NgayKetThuc;
        return Results.Ok(new CurrentMemberSubscriptionDto(
            subscription.MaDangKy, subscription.TenGoi, subscription.NgayBatDau,
            effectiveEndDate.AddDays(-approvedFreezeDays),
            subscription.TongTien, subscription.TrangThai, subscription.PaymentMethod, subscription.PaymentStatus,
            subscription.PaymentRequestCode, effectiveEndDate, frozenUntil,
            IFreezeService.MaxDays(subscription.ThoiHanThang), pendingFreeze));
    }
    private static async Task<IResult> GetSubscriptionsAsync(
        ClaimsPrincipal principal,
        FitGymDbContext db,
        CancellationToken cancellationToken)
    {
        var member = await ResolveMemberAsync(principal, db, cancellationToken);
        if (member is null) return Results.NotFound();
        var rows = await (
            from registration in db.DangKyGoiTap.AsNoTracking()
            join package in db.GoiTap.AsNoTracking() on registration.MaGoiTap equals package.MaGoiTap
            join payment in db.ThanhToan.AsNoTracking() on registration.MaDangKy equals payment.MaDangKy into payments
            from payment in payments.OrderByDescending(x => x.MaThanhToan).Take(1).DefaultIfEmpty()
            where registration.MaHoiVien == member.MaHoiVien
            orderby registration.MaDangKy descending
            select new
            {
                registration.MaDangKy, registration.MaDangKyGoc, registration.MaGoiTap, package.TenGoi,
                registration.NgayBatDau, registration.NgayKetThuc, registration.TongTien,
                registration.TrangThai, PaymentStatus = payment == null ? null : payment.TrangThai
            }).ToListAsync(cancellationToken);
        var today = DateTime.Today;
        return Results.Ok(rows.Select(x => new MemberRegistrationDto(
            x.MaDangKy, x.MaDangKyGoc, x.MaGoiTap, x.TenGoi, x.NgayBatDau, x.NgayKetThuc,
            x.TongTien, x.TrangThai, x.PaymentStatus,
            RegistrationValidity.Evaluate(x.TrangThai, x.NgayBatDau, x.NgayKetThuc,
                x.PaymentStatus == PaymentStatuses.Succeeded, today))));
    }

    private static async Task<IResult> GetPackagesAsync(FitGymDbContext db, CancellationToken cancellationToken)
    {
        var packages = await db.GoiTap.AsNoTracking()
            .Where(x => x.TrangThai == PackageStatuses.Active && x.ThoiHanThang > 0) // day passes are sold at the desk only
            .OrderBy(x => x.GiaTien).ThenBy(x => x.MaGoiTap)
            .Select(x => new MemberPackageDto(x.MaGoiTap, x.TenGoi, x.ThoiHanThang, x.GiaTien))
            .ToListAsync(cancellationToken);
        return Results.Ok(packages);
    }

    private static async Task<IResult> GetRenewalQuoteAsync(
        ClaimsPrincipal principal,
        FitGymDbContext db,
        IRegistrationService registrations,
        int registrationId,
        int packageId,
        CancellationToken cancellationToken)
    {
        var member = await ResolveMemberAsync(principal, db, cancellationToken);
        if (member is null) return Results.NotFound();
        if (!await db.DangKyGoiTap.AsNoTracking().AnyAsync(
                x => x.MaDangKy == registrationId && x.MaHoiVien == member.MaHoiVien, cancellationToken))
            return Results.NotFound();
        var quote = await registrations.QuoteRenewalAsync(registrationId, packageId, cancellationToken);
        return quote.Succeeded
            ? Results.Ok(new { startDate = quote.Value!.StartDate, endDate = quote.Value.EndDate, totalAmount = quote.Value.Total })
            : Results.BadRequest(new { message = quote.Error });
    }

    private static async Task<IResult> CreateRenewalAsync(
        ClaimsPrincipal principal,
        FitGymDbContext db,
        IRegistrationService registrations,
        OnlineRenewalRequest request,
        CancellationToken cancellationToken)
    {
        var member = await ResolveMemberAsync(principal, db, cancellationToken);
        if (member is null) return Results.NotFound();
        if (request.SourceRegistrationId <= 0 || request.PackageId <= 0 || request.ExpectedStartDate == default ||
            request.ExpectedEndDate == default || request.ExpectedTotalAmount < 0 || string.IsNullOrWhiteSpace(request.RequestKey))
            return Results.BadRequest(new { message = "Thông tin gia hạn không hợp lệ." });
        var result = await registrations.RenewOnlineAsync(new OnlineRenewalCreateRequest(
            member.MaHoiVien, request.SourceRegistrationId, request.PackageId,
            new RegistrationTerms(request.ExpectedStartDate.Date, request.ExpectedEndDate.Date, request.ExpectedTotalAmount),
            request.RequestKey), cancellationToken);
        return result.Succeeded
            ? Results.Ok(new { registrationId = result.Value!.RegistrationId, paymentId = result.Value.PaymentId, paymentRequestCode = result.Value.PaymentRequestCode })
            : Results.BadRequest(new { message = result.Error });
    }

    private static async Task<IResult> GetPaymentsAsync(
        ClaimsPrincipal principal,
        FitGymDbContext db,
        CancellationToken cancellationToken)
    {
        var member = await ResolveMemberAsync(principal, db, cancellationToken);
        if (member is null) return Results.NotFound(new { message = "Tài khoản chưa liên kết hồ sơ hội viên." });
        var payments = await (
            from payment in db.ThanhToan.AsNoTracking()
            join registration in db.DangKyGoiTap.AsNoTracking() on payment.MaDangKy equals registration.MaDangKy
            where registration.MaHoiVien == member.MaHoiVien
            orderby payment.NgayThanhToan descending, payment.MaThanhToan descending
            select new MemberPaymentDto(
                payment.MaThanhToan,
                registration.MaDangKy,
                payment.SoTien,
                payment.NgayThanhToan.AddHours(7),
                payment.PhuongThuc,
                payment.TrangThai,
                payment.MaYeuCau))
            .ToListAsync(cancellationToken);
        return Results.Ok(payments);
    }

    private static async Task<IResult> GetPaymentQrAsync(
        ClaimsPrincipal principal,
        FitGymDbContext db,
        HttpContext httpContext,
        int paymentId,
        CancellationToken cancellationToken)
    {
        var member = await ResolveMemberAsync(principal, db, cancellationToken);
        if (member is null) return Results.NotFound();
        var payment = await (
            from item in db.ThanhToan.AsNoTracking()
            join registration in db.DangKyGoiTap.AsNoTracking() on item.MaDangKy equals registration.MaDangKy
            where item.MaThanhToan == paymentId && registration.MaHoiVien == member.MaHoiVien &&
                  item.PhuongThuc == PaymentMethods.Qr && item.TrangThai == PaymentStatuses.Pending
            select new { item.MaThanhToan, item.SoTien, item.MaYeuCau }
        ).SingleOrDefaultAsync(cancellationToken);
        if (payment is null) return Results.NotFound();
        using var qr = QRCodeGenerator.GenerateQrCode(
            PaymentQrPayload.Format(payment.MaThanhToan, payment.SoTien, payment.MaYeuCau),
            QRCodeGenerator.ECCLevel.Q);
        using var png = new PngByteQRCode(qr);
        httpContext.Response.Headers.CacheControl = "no-store";
        httpContext.Response.Headers.XContentTypeOptions = "nosniff";
        return Results.File(png.GetGraphic(8), "image/png");
    }

    // One-minute signed code the app shows as a QR; the desk scanner (or a future gate) redeems it once.
    private static async Task<IResult> GetCheckInCodeAsync(
        ClaimsPrincipal principal,
        FitGymDbContext db,
        FitGym.Application.Features.CheckIns.ICheckInCodeService codes,
        HttpContext httpContext,
        CancellationToken cancellationToken)
    {
        var member = await ResolveMemberAsync(principal, db, cancellationToken);
        if (member is null) return Results.NotFound(new { message = "Tài khoản chưa liên kết hồ sơ hội viên." });
        var (registrationId, error) = await FindUsableRegistrationAsync(db, member, cancellationToken);
        if (registrationId is null) return Results.NotFound(new { message = error });
        var ticket = codes.Issue(registrationId.Value);
        httpContext.Response.Headers.CacheControl = "no-store";
        return Results.Ok(new { code = ticket.Code, expiresAtUtc = ticket.ExpiresUtc, registrationId });
    }

    /// The paid package a member can enter with today, skipping frozen ones; shared by the QR code and the face gate.
    public static async Task<(int? RegistrationId, string Error)> FindUsableRegistrationAsync(
        FitGymDbContext db, FitGym.Application.Models.HoiVien member, CancellationToken cancellationToken)
    {
        if (member.TrangThai != FitGym.Application.Features.Members.MemberStatuses.Active)
            return (null, "Hồ sơ hội viên đang ngừng hoạt động. Vui lòng liên hệ quầy lễ tân.");
        var today = DateTime.Today;
        var candidates = await db.DangKyGoiTap.AsNoTracking()
            .Where(x => x.MaHoiVien == member.MaHoiVien && x.TrangThai == RegistrationStatuses.Active && x.NgayBatDau <= today && x.NgayKetThuc >= today)
            .Select(x => new { x.MaDangKy, x.TrangThai, x.NgayBatDau, x.NgayKetThuc, Paid = db.ThanhToan.Any(p => p.MaDangKy == x.MaDangKy && p.TrangThai == PaymentStatuses.Succeeded) })
            .ToListAsync(cancellationToken);
        var usableList = candidates
            .Where(x => RegistrationValidity.Evaluate(x.TrangThai, x.NgayBatDau, x.NgayKetThuc, x.Paid, today) == RegistrationValidity.Usable)
            .OrderByDescending(x => x.NgayKetThuc).ToList();
        if (usableList.Count == 0) return (null, "Bạn chưa có gói tập dùng được hôm nay.");
        // Same rule as the desk: skip packages under an approved freeze; refuse only if every usable one is frozen.
        DateTime? frozenUntil = null;
        foreach (var candidate in usableList)
        {
            var until = await FitGym.Infrastructure.Features.Freezes.FreezeService.FrozenUntilAsync(db, candidate.MaDangKy, today, cancellationToken);
            if (until is null) return (candidate.MaDangKy, "");
            frozenUntil ??= until;
        }
        return (null, $"Gói đang bảo lưu đến {frozenUntil:dd/MM/yyyy}.");
    }

    // Desk contact for signed-in members only; the public brand endpoint stays limited to name and logo.
    private static async Task<IResult> GetGymAsync(IOrganizationService organization, CancellationToken cancellationToken)
    {
        var gym = await organization.GetAsync(cancellationToken);
        return gym is null
            ? Results.NoContent()
            : Results.Ok(new MemberGymDto(gym.OrganizationName, gym.SiteName, gym.SiteAddress, gym.Phone, gym.Email));
    }

    private static async Task<IResult> GetCheckInsAsync(
        ClaimsPrincipal principal,
        FitGymDbContext db,
        DateTime? from,
        DateTime? to,
        CancellationToken cancellationToken)
    {
        var member = await ResolveMemberAsync(principal, db, cancellationToken);
        if (member is null) return Results.NotFound(new { message = "Tài khoản chưa liên kết hồ sơ hội viên." });
        if (!DateLimits.IsUsable(from) || !DateLimits.IsUsable(to))
            return Results.BadRequest(new { message = "Khoảng thời gian tra cứu không hợp lệ." });
        var end = (to ?? DateTime.Today).Date.AddDays(1);
        var start = (from ?? end.AddDays(-30)).Date;
        if (end <= start || (end - start).TotalDays > 366)
            return Results.BadRequest(new { message = "Khoảng thời gian tra cứu không hợp lệ." });
        var history = await (
            from checkIn in db.LichSuCheckIn.AsNoTracking()
            join registration in db.DangKyGoiTap.AsNoTracking() on checkIn.MaDangKy equals registration.MaDangKy
            where registration.MaHoiVien == member.MaHoiVien &&
                  checkIn.TrangThai == "ThanhCong" &&
                  checkIn.ThoiGianVao >= start && checkIn.ThoiGianVao < end
            orderby checkIn.ThoiGianVao descending
            select new MemberCheckInDto(
                checkIn.MaCheckIn,
                registration.MaDangKy,
                checkIn.ThoiGianVao,
                checkIn.PhuongThuc,
                checkIn.TrangThai))
            .ToListAsync(cancellationToken);
        return Results.Ok(history);
    }

    internal static async Task<FitGym.Application.Models.HoiVien?> ResolveMemberAsync(
        ClaimsPrincipal principal,
        FitGymDbContext db,
        CancellationToken cancellationToken)
    {
        var rawUserId = principal.FindFirstValue(ClaimTypes.NameIdentifier);
        if (!int.TryParse(rawUserId, out var userId)) return null;
        return await db.HoiVien.AsNoTracking()
            .SingleOrDefaultAsync(x => x.MaTaiKhoan == userId, cancellationToken);
    }
}

public sealed record MemberGymDto(string Name, string SiteName, string SiteAddress, string? Phone, string? Email);
