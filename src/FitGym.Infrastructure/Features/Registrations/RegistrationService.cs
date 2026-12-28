using System.Data.Common;
using FitGym.Infrastructure.Features.Members;
using FitGym.Application.Common;
using FitGym.Application.Features.Members;
using FitGym.Application.Features.Packages;
using FitGym.Application.Features.Promotions;
using FitGym.Application.Features.Registrations;
using FitGym.Application.Models;
using FitGym.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;
using System.Data;

namespace FitGym.Infrastructure.Features.Registrations;

public sealed class RegistrationService(FitGymDbContext dbContext) : IRegistrationService
{
    public async Task<IReadOnlyList<RegistrationSummary>> SearchAsync(
        string? search,
        string? status,
        CancellationToken cancellationToken = default)
    {
        var query =
            from registration in dbContext.DangKyGoiTap.AsNoTracking()
            join member in dbContext.HoiVien.AsNoTracking() on registration.MaHoiVien equals member.MaHoiVien
            join package in dbContext.GoiTap.AsNoTracking() on registration.MaGoiTap equals package.MaGoiTap
            join payment in dbContext.ThanhToan.AsNoTracking() on registration.MaDangKy equals payment.MaDangKy into payments
            from payment in payments.OrderByDescending(x => x.MaThanhToan).Take(1).DefaultIfEmpty()
            select new { Registration = registration, Member = member, Package = package, Payment = payment };

        if (!string.IsNullOrWhiteSpace(search))
        {
            var term = search.Trim();
            query = query.Where(x => x.Member.HoTen.Contains(term) || x.Member.SoDienThoai.Contains(term));
        }
        if (!string.IsNullOrWhiteSpace(status))
            query = query.Where(x => x.Registration.TrangThai == status);

        return await query
            .OrderByDescending(x => x.Registration.MaDangKy)
            .Select(x => new RegistrationSummary(
                x.Registration.MaDangKy,
                x.Member.HoTen,
                x.Package.TenGoi,
                x.Registration.NgayBatDau,
                x.Registration.NgayKetThuc,
                x.Registration.TongTien,
                x.Registration.TrangThai,
                x.Payment == null ? string.Empty : x.Payment.TrangThai))
            .ToListAsync(cancellationToken);
    }

    public async Task<RegistrationDetail?> GetAsync(int id, CancellationToken cancellationToken = default)
    {
        var detail = await (
            from registration in dbContext.DangKyGoiTap.AsNoTracking()
            join member in dbContext.HoiVien.AsNoTracking() on registration.MaHoiVien equals member.MaHoiVien
            join package in dbContext.GoiTap.AsNoTracking() on registration.MaGoiTap equals package.MaGoiTap
            join payment in dbContext.ThanhToan.AsNoTracking() on registration.MaDangKy equals payment.MaDangKy into payments
            from payment in payments.OrderByDescending(x => x.MaThanhToan).Take(1).DefaultIfEmpty()
            where registration.MaDangKy == id
            select new RegistrationDetail(
                registration.MaDangKy,
                registration.MaDangKyGoc,
                member.MaHoiVien,
                package.MaGoiTap,
                member.HoTen,
                member.SoDienThoai,
                package.TenGoi,
                registration.NgayBatDau,
                registration.NgayKetThuc,
                registration.TongTien,
                registration.TrangThai,
                payment == null ? null : payment.PhuongThuc,
                payment == null ? null : payment.TrangThai,
                payment == null ? null : payment.MaYeuCau,
                payment == null ? null : payment.MaThanhToan,
                false,
                false))
            .SingleOrDefaultAsync(cancellationToken);
        if (detail is null) return null;

        var hasConsent = await dbContext.DongYSinhTracHoc.AsNoTracking()
            .AnyAsync(x => x.MaHoiVien == detail.MaHoiVien && x.NgayRutLai == null, cancellationToken);
        var hasFaceData = await dbContext.DuLieuKhuonMat.AsNoTracking()
            .AnyAsync(x => x.MaHoiVien == detail.MaHoiVien && x.DangHoatDong, cancellationToken);
        return detail with { DaDongYSinhTracHoc = hasConsent, CoDuLieuKhuonMat = hasFaceData };
    }

    public async Task<OperationResult<int>> CreateAsync(
        RegistrationCreateRequest request,
        CancellationToken cancellationToken = default)
    {
        if (request.SubmissionKey is not null && (request.SubmissionKey.Length != 64 || !request.SubmissionKey.All(Uri.IsHexDigit) || request.ConfirmedTerms is null))
            return OperationResult<int>.Failure("Mã xác nhận giao dịch không hợp lệ. Vui lòng xem lại thông tin đăng ký.");
        await using var transaction = await dbContext.Database.BeginTransactionAsync(cancellationToken);
        if (request.SubmissionKey is not null)
        {
            // The existing unique request index + range lock serialize the first insert and all retries.
            var existingPayment = await dbContext.ThanhToan.FromSqlInterpolated($"SELECT * FROM THANH_TOAN WITH (UPDLOCK, HOLDLOCK) WHERE MaYeuCau = {request.SubmissionKey}")
                .SingleOrDefaultAsync(cancellationToken);
            if (existingPayment is not null)
            {
                var confirmed = request.ConfirmedTerms!;
                var existing = existingPayment.MaDangKy.HasValue
                    ? await dbContext.DangKyGoiTap.AsNoTracking().SingleOrDefaultAsync(x => x.MaDangKy == existingPayment.MaDangKy.Value, cancellationToken) : null;
                if (existing is null || existing.MaHoiVien != request.MaHoiVien || existing.MaGoiTap != request.MaGoiTap || existing.MaNhanVien != request.MaNhanVien ||
                    existing.NgayBatDau != request.NgayBatDau.Date || existing.NgayBatDau != confirmed.StartDate || existing.NgayKetThuc != confirmed.EndDate ||
                    existing.TongTien != confirmed.Total || existingPayment.PhuongThuc != request.PhuongThucThanhToan)
                    return OperationResult<int>.Failure("Yêu cầu này đã được ghi nhận với thông tin khác. Vui lòng kiểm tra giao dịch trước khi tiếp tục.");
                return OperationResult<int>.Success(existing.MaDangKy);
            }
        }
        // A committed retry returns its saved receipt above, even after catalog/member changes.
        // Current references and prices apply only when writing a new registration.
        if (request.NgayBatDau.Date < DateTime.Today)
            return OperationResult<int>.Failure("Ngày bắt đầu không thể ở quá khứ.");
        if (request.NgayBatDau.Date > DateTime.Today.AddYears(1))
            return OperationResult<int>.Failure("Ngày bắt đầu không quá một năm kể từ hôm nay.");
        var validation = await ValidateReferencesAsync(
            request.MaHoiVien, request.MaGoiTap, request.MaNhanVien,
            request.PhuongThucThanhToan, cancellationToken);
        if (!validation.Succeeded) return OperationResult<int>.Failure(validation.Error!);
        var package = validation.Package!;
        RegistrationTerms terms;
        var priced = await Promotions.PromotionService.PriceAsync(dbContext, package, DateTime.Today, cancellationToken);
        try { terms = RegistrationTerms.Calculate(request.NgayBatDau, package.ThoiHanThang, priced.Price); }
        catch (ArgumentException error) { return OperationResult<int>.Failure(error.Message); }
        if (request.ConfirmedTerms is not null && request.ConfirmedTerms != terms)
            return OperationResult<int>.Failure("Giá hoặc thời hạn đã thay đổi. Vui lòng xem lại và xác nhận thanh toán lại.");
        // One member never holds two packages for the same day. The member row lock makes two desks take turns.
        await dbContext.Database.SqlQuery<int>($"SELECT MaHoiVien AS Value FROM HOI_VIEN WITH (UPDLOCK, ROWLOCK) WHERE MaHoiVien = {request.MaHoiVien}").ToListAsync(cancellationToken);
        var clash = await dbContext.DangKyGoiTap.AsNoTracking()
            .Where(x => x.MaHoiVien == request.MaHoiVien && x.TrangThai != RegistrationStatuses.Cancelled
                && x.NgayBatDau <= terms.EndDate && x.NgayKetThuc >= terms.StartDate)
            .OrderByDescending(x => x.NgayKetThuc).FirstOrDefaultAsync(cancellationToken);
        if (clash is not null)
            return OperationResult<int>.Failure(clash.TrangThai == RegistrationStatuses.PendingPayment
                ? $"Hội viên đang có đăng ký chờ thanh toán từ {clash.NgayBatDau:dd/MM/yyyy} đến {clash.NgayKetThuc:dd/MM/yyyy}. Hãy xác nhận hoặc hủy đăng ký đó trước."
                : $"Hội viên đã có gói từ {clash.NgayBatDau:dd/MM/yyyy} đến {clash.NgayKetThuc:dd/MM/yyyy}. Hãy dùng Gia hạn, hoặc chọn ngày bắt đầu sau ngày kết thúc.");
        var registration = new DangKyGoiTap
        {
            MaHoiVien = request.MaHoiVien,
            MaGoiTap = request.MaGoiTap,
            MaNhanVien = request.MaNhanVien,
            NgayBatDau = terms.StartDate,
            NgayKetThuc = terms.EndDate,
            TongTien = terms.Total,
            GiaGoc = priced.PromotionId.HasValue ? priced.Original : null,
            MaKhuyenMai = priced.PromotionId,
            TrangThai = request.PhuongThucThanhToan == PaymentMethods.Cash
                ? RegistrationStatuses.Active
                : RegistrationStatuses.PendingPayment
        };
        dbContext.DangKyGoiTap.Add(registration);

        await dbContext.SaveChangesAsync(cancellationToken);
        var payment = await CreatePaymentAsync(
            registration,
            request.MaNhanVien,
            request.PhuongThucThanhToan,
            cancellationToken);
        if (request.SubmissionKey is not null) payment.MaYeuCau = request.SubmissionKey;
        dbContext.ThanhToan.Add(payment);
        await dbContext.SaveChangesAsync(cancellationToken);
        await transaction.CommitAsync(cancellationToken);
        return OperationResult<int>.Success(registration.MaDangKy);
    }

    public async Task<OperationResult<int>> RenewAsync(
        RenewalCreateRequest request,
        CancellationToken cancellationToken = default)
    {
        var source = await dbContext.DangKyGoiTap.AsNoTracking()
            .SingleOrDefaultAsync(x => x.MaDangKy == request.MaDangKyGoc, cancellationToken);
        if (source is null) return OperationResult<int>.Failure("Không tìm thấy đăng ký cần gia hạn.");
        if (await IsDayPassAsync(source, cancellationToken)) return OperationResult<int>.Failure(DayPassNotRenewable);
        if (source.TrangThai != RegistrationStatuses.Active || !await dbContext.ThanhToan.AsNoTracking()
                .AnyAsync(x => x.MaDangKy == source.MaDangKy && x.TrangThai == PaymentStatuses.Succeeded, cancellationToken))
            return OperationResult<int>.Failure("Chỉ có thể gia hạn từ đăng ký đã thanh toán.");

        await using var transaction = await dbContext.Database.BeginTransactionAsync(IsolationLevel.Serializable, cancellationToken);
        if (request.SubmissionKey is not null)
        {
            if (request.SubmissionKey.Length != 64 || !request.SubmissionKey.All(Uri.IsHexDigit) || request.ConfirmedTerms is null)
                return OperationResult<int>.Failure("Mã xác nhận giao dịch không hợp lệ.");
            var existingPayment = await dbContext.ThanhToan.FromSqlInterpolated($"SELECT * FROM THANH_TOAN WITH (UPDLOCK, HOLDLOCK) WHERE MaYeuCau = {request.SubmissionKey}")
                .SingleOrDefaultAsync(cancellationToken);
            if (existingPayment is not null)
            {
                var existing = existingPayment.MaDangKy.HasValue
                    ? await dbContext.DangKyGoiTap.AsNoTracking().SingleOrDefaultAsync(x => x.MaDangKy == existingPayment.MaDangKy.Value, cancellationToken)
                    : null;
                if (existing is null || existing.MaDangKyGoc != request.MaDangKyGoc || existing.MaHoiVien != source.MaHoiVien ||
                    existing.MaGoiTap != request.MaGoiTap || existing.MaNhanVien != request.MaNhanVien ||
                    existing.NgayBatDau != request.ConfirmedTerms.StartDate || existing.NgayKetThuc != request.ConfirmedTerms.EndDate ||
                    existing.TongTien != request.ConfirmedTerms.Total || existingPayment.PhuongThuc != request.PhuongThucThanhToan)
                    return OperationResult<int>.Failure("Yêu cầu gia hạn đã được sử dụng với thông tin khác.");
                return OperationResult<int>.Success(existing.MaDangKy);
            }
        }

        if (await dbContext.DangKyGoiTap.AsNoTracking().AnyAsync(
                x => x.MaHoiVien == source.MaHoiVien && x.TrangThai == RegistrationStatuses.PendingPayment,
                cancellationToken))
            return OperationResult<int>.Failure("Hội viên đang có một giao dịch chờ thanh toán.");

        var validation = await ValidateReferencesAsync(
            source.MaHoiVien, request.MaGoiTap, request.MaNhanVien,
            request.PhuongThucThanhToan, cancellationToken);
        if (!validation.Succeeded) return OperationResult<int>.Failure(validation.Error!);

        var package = validation.Package!;
        RegistrationTerms terms;
        var priced = await Promotions.PromotionService.PriceAsync(dbContext, package, DateTime.Today, cancellationToken);
        try { terms = RegistrationTerms.Calculate(await RenewalStartAsync(source.MaHoiVien, cancellationToken), package.ThoiHanThang, priced.Price); }
        catch (ArgumentException error) { return OperationResult<int>.Failure(error.Message); }
        if (request.ConfirmedTerms is not null && request.ConfirmedTerms != terms)
            return OperationResult<int>.Failure("Giá hoặc thời hạn gia hạn đã thay đổi. Vui lòng xem lại và xác nhận thanh toán lại.");

        var renewal = new DangKyGoiTap
        {
            MaDangKyGoc = source.MaDangKy,
            MaHoiVien = source.MaHoiVien,
            MaGoiTap = package.MaGoiTap,
            MaNhanVien = request.MaNhanVien,
            NgayBatDau = terms.StartDate,
            NgayKetThuc = terms.EndDate,
            TongTien = terms.Total,
            GiaGoc = priced.PromotionId.HasValue ? priced.Original : null,
            MaKhuyenMai = priced.PromotionId,
            TrangThai = request.PhuongThucThanhToan == PaymentMethods.Cash
                ? RegistrationStatuses.Active
                : RegistrationStatuses.PendingPayment
        };
        dbContext.DangKyGoiTap.Add(renewal);
        await dbContext.SaveChangesAsync(cancellationToken);
        var payment = await CreatePaymentAsync(renewal, request.MaNhanVien, request.PhuongThucThanhToan, cancellationToken);
        if (request.SubmissionKey is not null) payment.MaYeuCau = request.SubmissionKey;
        dbContext.ThanhToan.Add(payment);
        await dbContext.SaveChangesAsync(cancellationToken);
        await transaction.CommitAsync(cancellationToken);
        return OperationResult<int>.Success(renewal.MaDangKy);
    }

    public async Task<OperationResult<OnlineRenewalResult>> RenewOnlineAsync(
        OnlineRenewalCreateRequest request,
        CancellationToken cancellationToken = default)
    {
        if (string.IsNullOrWhiteSpace(request.RequestKey) || request.RequestKey.Length != 32 || !request.RequestKey.All(Uri.IsHexDigit))
            return OperationResult<OnlineRenewalResult>.Failure("Mã yêu cầu gia hạn không hợp lệ.");
        var key = request.RequestKey.ToUpperInvariant();
        await using var transaction = await dbContext.Database.BeginTransactionAsync(IsolationLevel.Serializable, cancellationToken);
        var existingPayment = await dbContext.ThanhToan.FromSqlInterpolated($"SELECT * FROM THANH_TOAN WITH (UPDLOCK, HOLDLOCK) WHERE MaYeuCau = {key}")
            .SingleOrDefaultAsync(cancellationToken);
        if (existingPayment is not null)
        {
            var existing = existingPayment.MaDangKy.HasValue
                ? await dbContext.DangKyGoiTap.AsNoTracking().SingleOrDefaultAsync(x => x.MaDangKy == existingPayment.MaDangKy.Value, cancellationToken)
                : null;
            if (existing is null || existing.MaDangKyGoc != request.SourceRegistrationId || existing.MaHoiVien != request.MemberId ||
                existing.MaGoiTap != request.PackageId || existing.MaNhanVien is not null ||
                existing.NgayBatDau != request.ExpectedTerms.StartDate.Date || existing.NgayKetThuc != request.ExpectedTerms.EndDate.Date ||
                existing.TongTien != request.ExpectedTerms.Total || existingPayment.PhuongThuc != PaymentMethods.Qr)
                return OperationResult<OnlineRenewalResult>.Failure("Mã yêu cầu đã được sử dụng cho giao dịch khác.");
            return OperationResult<OnlineRenewalResult>.Success(new(existing.MaDangKy, existingPayment.MaThanhToan, key));
        }

        var source = await dbContext.DangKyGoiTap.AsNoTracking()
            .SingleOrDefaultAsync(x => x.MaDangKy == request.SourceRegistrationId && x.MaHoiVien == request.MemberId, cancellationToken);
        if (source is null || source.TrangThai != RegistrationStatuses.Active || !await dbContext.ThanhToan.AsNoTracking()
                .AnyAsync(x => x.MaDangKy == source.MaDangKy && x.TrangThai == PaymentStatuses.Succeeded, cancellationToken))
            return OperationResult<OnlineRenewalResult>.Failure("Không tìm thấy đăng ký đã thanh toán để gia hạn.");
        if (await IsDayPassAsync(source, cancellationToken)) return OperationResult<OnlineRenewalResult>.Failure(DayPassNotRenewable);
        if (!await dbContext.HoiVien.AsNoTracking().AnyAsync(x => x.MaHoiVien == request.MemberId && x.TrangThai == MemberStatuses.Active, cancellationToken))
            return OperationResult<OnlineRenewalResult>.Failure("Hội viên không còn hoạt động.");
        if (await dbContext.DangKyGoiTap.AsNoTracking().AnyAsync(x => x.MaHoiVien == request.MemberId && x.TrangThai == RegistrationStatuses.PendingPayment, cancellationToken))
            return OperationResult<OnlineRenewalResult>.Failure("Hội viên đang có một giao dịch chờ thanh toán.");
        var package = await dbContext.GoiTap.AsNoTracking()
            .SingleOrDefaultAsync(x => x.MaGoiTap == request.PackageId && x.TrangThai == PackageStatuses.Active, cancellationToken);
        if (package is null) return OperationResult<OnlineRenewalResult>.Failure("Gói tập không còn được cung cấp.");
        RegistrationTerms terms;
        var priced = await Promotions.PromotionService.PriceAsync(dbContext, package, DateTime.Today, cancellationToken);
        try { terms = RegistrationTerms.Calculate(await RenewalStartAsync(request.MemberId, cancellationToken), package.ThoiHanThang, priced.Price); }
        catch (ArgumentException error) { return OperationResult<OnlineRenewalResult>.Failure(error.Message); }
        if (request.ExpectedTerms.StartDate.Date != terms.StartDate || request.ExpectedTerms.EndDate.Date != terms.EndDate || request.ExpectedTerms.Total != terms.Total)
            return OperationResult<OnlineRenewalResult>.Failure("Giá hoặc thời hạn đã thay đổi. Vui lòng xem lại trước khi gia hạn.");

        var renewal = new DangKyGoiTap
        {
            MaDangKyGoc = source.MaDangKy,
            MaHoiVien = request.MemberId,
            MaGoiTap = request.PackageId,
            MaNhanVien = null,
            NgayBatDau = terms.StartDate,
            NgayKetThuc = terms.EndDate,
            TongTien = terms.Total,
            GiaGoc = priced.PromotionId.HasValue ? priced.Original : null,
            MaKhuyenMai = priced.PromotionId,
            TrangThai = RegistrationStatuses.PendingPayment
        };
        dbContext.DangKyGoiTap.Add(renewal);
        await dbContext.SaveChangesAsync(cancellationToken);
        var payment = new ThanhToan
        {
            MaDangKy = renewal.MaDangKy,
            MaNhanVien = null,
            SoTien = terms.Total,
            NgayThanhToan = DateTime.UtcNow,
            PhuongThuc = PaymentMethods.Qr,
            TrangThai = PaymentStatuses.Pending,
            MaYeuCau = key
        };
        dbContext.ThanhToan.Add(payment);
        await dbContext.SaveChangesAsync(cancellationToken);
        await transaction.CommitAsync(cancellationToken);
        return OperationResult<OnlineRenewalResult>.Success(new(renewal.MaDangKy, payment.MaThanhToan, key));
    }

    public async Task<OperationResult<bool>> CancelPendingAsync(int registrationId, CancellationToken cancellationToken = default)
    {
        await using var transaction = await dbContext.Database.BeginTransactionAsync(IsolationLevel.Serializable, cancellationToken);
        var registration = await dbContext.DangKyGoiTap.SingleOrDefaultAsync(x => x.MaDangKy == registrationId, cancellationToken);
        if (registration is null) return OperationResult<bool>.Failure("Không tìm thấy đăng ký gói tập.");
        if (registration.TrangThai != RegistrationStatuses.PendingPayment)
            return OperationResult<bool>.Failure("Chỉ hủy được đăng ký đang chờ thanh toán.");
        var payments = await dbContext.ThanhToan.Where(x => x.MaDangKy == registrationId).ToListAsync(cancellationToken);
        if (payments.Any(x => x.TrangThai == PaymentStatuses.Succeeded))
            return OperationResult<bool>.Failure("Đăng ký đã thu tiền nên không thể hủy.");

        // A new customer who never paid has no profile to keep: the next visit starts from scratch.
        var draft = await dbContext.HoiVien.Where(x => x.MaHoiVien == registration.MaHoiVien).Drafts(dbContext).AnyAsync(cancellationToken);
        if (draft)
        {
            await MemberDrafts.DeleteAsync(dbContext, [registration.MaHoiVien], cancellationToken);
            await transaction.CommitAsync(cancellationToken);
            return OperationResult<bool>.Success(true);
        }
        registration.TrangThai = RegistrationStatuses.Cancelled;
        foreach (var payment in payments.Where(x => x.TrangThai == PaymentStatuses.Pending))
            payment.TrangThai = PaymentStatuses.Failed;
        await dbContext.SaveChangesAsync(cancellationToken);
        await transaction.CommitAsync(cancellationToken);
        return OperationResult<bool>.Success(false);
    }

    public Task<bool> IsDraftMemberAsync(int memberId, CancellationToken cancellationToken = default) =>
        dbContext.HoiVien.AsNoTracking().Where(x => x.MaHoiVien == memberId).Drafts(dbContext).AnyAsync(cancellationToken);

    // shortcut: runs when the desk opens the member, registration or check-in pages, not on a timer; fine for one site that opens them daily.
    public async Task<int> PurgeStaleDraftsAsync(CancellationToken cancellationToken = default)
    {
        var todayStartUtc = DateTimeOffset.UtcNow.ToOffset(TimeSpan.FromHours(7)).Date.AddHours(-7);
        // Only drafts that asked for a package and let the whole day pass; anything requested today stays.
        IQueryable<HoiVien> Stale() => dbContext.HoiVien.Drafts(dbContext)
            .Where(m => dbContext.DangKyGoiTap.Any(r => r.MaHoiVien == m.MaHoiVien)
                && !dbContext.ThanhToan.Any(p => p.NgayThanhToan >= todayStartUtc && dbContext.DangKyGoiTap.Any(r => r.MaDangKy == p.MaDangKy && r.MaHoiVien == m.MaHoiVien)));
        // Cheap unlocked look first: nearly every page load finds nothing and takes no locks.
        if (!await Stale().AnyAsync(cancellationToken)) return 0;
        try
        {
            await using var transaction = await dbContext.Database.BeginTransactionAsync(IsolationLevel.Serializable, cancellationToken);
            // Re-read under the lock, so a QR confirmed meanwhile is never deleted.
            var stale = await Stale().Select(m => m.MaHoiVien).ToListAsync(cancellationToken);
            var removed = await MemberDrafts.DeleteAsync(dbContext, stale, cancellationToken);
            await transaction.CommitAsync(cancellationToken);
            return removed;
        }
        catch (DbException)
        {
            // Two pages purging at once (or a confirm racing it) may deadlock; the next page load retries, the page itself must not fail.
            dbContext.ChangeTracker.Clear();
            return 0;
        }
    }

    public async Task<OperationResult<RegistrationTerms>> QuoteRenewalAsync(int registrationId, int packageId, CancellationToken cancellationToken = default)
    {
        var source = await dbContext.DangKyGoiTap.AsNoTracking().SingleOrDefaultAsync(x => x.MaDangKy == registrationId, cancellationToken);
        if (source is null || source.TrangThai != RegistrationStatuses.Active || !await dbContext.ThanhToan.AsNoTracking()
                .AnyAsync(x => x.MaDangKy == registrationId && x.TrangThai == PaymentStatuses.Succeeded, cancellationToken))
            return OperationResult<RegistrationTerms>.Failure("Không tìm thấy đăng ký đã thanh toán để gia hạn.");
        if (await IsDayPassAsync(source, cancellationToken)) return OperationResult<RegistrationTerms>.Failure(DayPassNotRenewable);
        var package = await dbContext.GoiTap.AsNoTracking().SingleOrDefaultAsync(x => x.MaGoiTap == packageId && x.TrangThai == PackageStatuses.Active, cancellationToken);
        if (package is null) return OperationResult<RegistrationTerms>.Failure("Gói tập không còn được cung cấp.");
        if (await dbContext.DangKyGoiTap.AnyAsync(x => x.MaHoiVien == source.MaHoiVien && x.TrangThai == RegistrationStatuses.PendingPayment, cancellationToken))
            return OperationResult<RegistrationTerms>.Failure("Hội viên đang có một giao dịch chờ thanh toán.");
        try
        {
            var priced = await Promotions.PromotionService.PriceAsync(dbContext, package, DateTime.Today, cancellationToken);
            return OperationResult<RegistrationTerms>.Success(RegistrationTerms.Calculate(await RenewalStartAsync(source.MaHoiVien, cancellationToken), package.ThoiHanThang, priced.Price));
        }
        catch (ArgumentException error) { return OperationResult<RegistrationTerms>.Failure(error.Message); }
    }

    /// Today, or the day after the member's last paid package when one is still running.
    private async Task<DateTime> RenewalStartAsync(int memberId, CancellationToken cancellationToken)
    {
        var latestEnd = await dbContext.DangKyGoiTap.AsNoTracking()
            .Where(x => x.MaHoiVien == memberId && x.TrangThai == RegistrationStatuses.Active &&
                        dbContext.ThanhToan.Any(p => p.MaDangKy == x.MaDangKy && p.TrangThai == PaymentStatuses.Succeeded))
            .MaxAsync(x => (DateTime?)x.NgayKetThuc, cancellationToken);
        return latestEnd.HasValue && latestEnd.Value.Date >= DateTime.Today ? latestEnd.Value.Date.AddDays(1) : DateTime.Today;
    }

    public async Task<OperationResult<PromotionPrice>> QuotePriceAsync(int packageId, CancellationToken cancellationToken = default)
    {
        var package = await dbContext.GoiTap.AsNoTracking().SingleOrDefaultAsync(x => x.MaGoiTap == packageId, cancellationToken);
        return package is null
            ? OperationResult<PromotionPrice>.Failure("Không tìm thấy gói tập.")
            : OperationResult<PromotionPrice>.Success(await Promotions.PromotionService.PriceAsync(dbContext, package, DateTime.Today, cancellationToken));
    }

    public async Task<OperationResult<int>> SellDayPassAsync(int employeeId, string method, string requestKey, CancellationToken cancellationToken = default)
    {
        if (!PaymentMethods.All.Contains(method, StringComparer.Ordinal))
            return OperationResult<int>.Failure("Phương thức thanh toán không hợp lệ.");
        if (string.IsNullOrWhiteSpace(requestKey) || requestKey.Length > 60 || !requestKey.All(c => char.IsAsciiLetterOrDigit(c) || c == '-'))
            return OperationResult<int>.Failure("Mã yêu cầu không hợp lệ. Vui lòng tải lại trang.");
        if (!await dbContext.NhanVien.AsNoTracking().AnyAsync(x => x.MaNhanVien == employeeId && x.TrangThai == MemberStatuses.Active, cancellationToken))
            return OperationResult<int>.Failure("Tài khoản chưa liên kết nhân viên đang hoạt động.");
        var requestCode = "VN-" + requestKey;

        // Read the two fixed rows before the serializable transaction so it does not range-lock HOI_VIEN / GOI_TAP.
        var walkIn = await dbContext.HoiVien.AsNoTracking().Where(x => x.LaHeThong).Select(x => (int?)x.MaHoiVien).FirstOrDefaultAsync(cancellationToken);
        var package = await dbContext.GoiTap.AsNoTracking()
            .Where(x => x.ThoiHanThang == 0 && x.ThoiHanNgay > 0 && x.TrangThai == PackageStatuses.Active)
            .OrderBy(x => x.MaGoiTap).FirstOrDefaultAsync(cancellationToken);

        await using var transaction = await dbContext.Database.BeginTransactionAsync(IsolationLevel.Serializable, cancellationToken);
        // Same pattern as CreateAsync: the unique MaYeuCau index + range lock serialize the first insert and retries.
        var existing = await dbContext.ThanhToan.FromSqlInterpolated($"SELECT * FROM THANH_TOAN WITH (UPDLOCK, HOLDLOCK) WHERE MaYeuCau = {requestCode}")
            .SingleOrDefaultAsync(cancellationToken);
        if (existing is not null)
            return existing.MaDangKy.HasValue && existing.PhuongThuc == method
                ? OperationResult<int>.Success(existing.MaDangKy.Value)
                : OperationResult<int>.Failure("Vé này đã được gửi trước đó. Vui lòng tải lại trang.");

        if (walkIn is null || package is null)
            return OperationResult<int>.Failure("Chưa cấu hình vé ngày. Vui lòng liên hệ quản lý.");

        var terms = RegistrationTerms.CalculateDays(DateTime.Today, package.ThoiHanNgay!.Value, package.GiaTien);
        var cash = method == PaymentMethods.Cash;
        var registration = new DangKyGoiTap
        {
            MaHoiVien = walkIn.Value, MaGoiTap = package.MaGoiTap, MaNhanVien = employeeId,
            NgayBatDau = terms.StartDate, NgayKetThuc = terms.EndDate, TongTien = terms.Total,
            TrangThai = cash ? RegistrationStatuses.Active : RegistrationStatuses.PendingPayment
        };
        dbContext.DangKyGoiTap.Add(registration);
        await dbContext.SaveChangesAsync(cancellationToken);
        var payment = await CreatePaymentAsync(registration, employeeId, method, cancellationToken);
        payment.MaYeuCau = requestCode;
        dbContext.ThanhToan.Add(payment);
        // A walk-in buys the pass to go in now: cash records the entry in the same transaction.
        if (cash) dbContext.LichSuCheckIn.Add(DayPassEntry(registration.MaDangKy));
        await dbContext.SaveChangesAsync(cancellationToken);
        await transaction.CommitAsync(cancellationToken);
        return OperationResult<int>.Success(registration.MaDangKy);
    }

    internal static LichSuCheckIn DayPassEntry(int registrationId) => new()
    {
        MaDangKy = registrationId,
        ThoiGianVao = DateTime.Now,
        PhuongThuc = FitGym.Application.Features.CheckIns.CheckInMethods.Manual,
        TrangThai = FitGym.Application.Features.CheckIns.CheckInStatuses.Succeeded
    };

    private async Task<ThanhToan> CreatePaymentAsync(
        DangKyGoiTap registration,
        int employeeId,
        string method,
        CancellationToken cancellationToken)
    {
        string requestCode;
        do
        {
            requestCode = Guid.NewGuid().ToString("N");
        }
        while (await dbContext.ThanhToan.AnyAsync(x => x.MaYeuCau == requestCode, cancellationToken));

        return new ThanhToan
        {
            MaDangKy = registration.MaDangKy,
            MaNhanVien = employeeId,
            SoTien = registration.TongTien,
            NgayThanhToan = DateTime.UtcNow,
            PhuongThuc = method,
            TrangThai = method == PaymentMethods.Cash ? PaymentStatuses.Succeeded : PaymentStatuses.Pending,
            MaYeuCau = requestCode
        };
    }

    private const string DayPassNotRenewable = "Vé ngày không gia hạn được. Hãy đăng ký gói cho khách bằng hồ sơ hội viên riêng.";

    // A day pass belongs to the walk-in system record; renewing it would create a membership for nobody.
    private Task<bool> IsDayPassAsync(DangKyGoiTap source, CancellationToken cancellationToken) =>
        dbContext.HoiVien.AsNoTracking().AnyAsync(x => x.MaHoiVien == source.MaHoiVien && x.LaHeThong, cancellationToken);

    private async Task<ReferenceValidation> ValidateReferencesAsync(
        int memberId,
        int packageId,
        int employeeId,
        string paymentMethod,
        CancellationToken cancellationToken)
    {
        if (!PaymentMethods.All.Contains(paymentMethod, StringComparer.Ordinal))
            return ReferenceValidation.Fail("Phương thức thanh toán không hợp lệ.");
        var member = await dbContext.HoiVien.AsNoTracking()
            .SingleOrDefaultAsync(x => x.MaHoiVien == memberId, cancellationToken);
        if (member is null || member.TrangThai != MemberStatuses.Active || member.LaHeThong)
            return ReferenceValidation.Fail("Hội viên không tồn tại hoặc đã ngừng hoạt động.");
        var package = await dbContext.GoiTap.AsNoTracking()
            .SingleOrDefaultAsync(x => x.MaGoiTap == packageId, cancellationToken);
        if (package is null || package.TrangThai != PackageStatuses.Active)
            return ReferenceValidation.Fail("Gói tập không tồn tại hoặc đã ngừng cung cấp.");
        var employeeExists = await dbContext.NhanVien.AsNoTracking()
            .AnyAsync(x => x.MaNhanVien == employeeId && x.TrangThai == MemberStatuses.Active, cancellationToken);
        return employeeExists
            ? ReferenceValidation.Ok(package)
            : ReferenceValidation.Fail("Tài khoản chưa liên kết nhân viên đang hoạt động.");
    }

    private sealed record ReferenceValidation(bool Succeeded, GoiTap? Package, string? Error)
    {
        public static ReferenceValidation Ok(GoiTap package) => new(true, package, null);
        public static ReferenceValidation Fail(string error) => new(false, null, error);
    }
}
