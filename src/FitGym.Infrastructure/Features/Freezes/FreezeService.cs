using System.Data;
using FitGym.Application.Common;
using FitGym.Application.Features.Freezes;
using FitGym.Application.Features.Members;
using FitGym.Application.Features.Registrations;
using FitGym.Application.Models;
using FitGym.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;

namespace FitGym.Infrastructure.Features.Freezes;

public sealed class FreezeService(FitGymDbContext db) : IFreezeService
{
    public Task<OperationResult<int>> RequestAsync(int registrationId, DateTime start, int days, string? reason, int employeeId, CancellationToken cancellationToken = default) =>
        RequestCoreAsync(registrationId, start, days, reason, employeeId, null, cancellationToken);

    public Task<OperationResult<int>> RequestMemberAsync(int registrationId, int memberId, DateTime start, int days, string? reason, CancellationToken cancellationToken = default) =>
        RequestCoreAsync(registrationId, start, days, reason, null, memberId, cancellationToken);

    private async Task<OperationResult<int>> RequestCoreAsync(int registrationId, DateTime start, int days, string? reason,
        int? employeeId, int? memberId, CancellationToken cancellationToken)
    {
        if (days < 1) return OperationResult<int>.Failure("Số ngày bảo lưu phải lớn hơn 0.");
        if (start.Date < VietnamToday) return OperationResult<int>.Failure("Ngày bắt đầu bảo lưu không được ở quá khứ.");
        if (reason?.Trim().Length > 500) return OperationResult<int>.Failure("Lý do bảo lưu tối đa 500 ký tự.");
        if (employeeId.HasValue && !await db.NhanVien.AsNoTracking().AnyAsync(
                x => x.MaNhanVien == employeeId && x.TrangThai == MemberStatuses.Active, cancellationToken))
            return OperationResult<int>.Failure("Tài khoản chưa liên kết nhân viên đang hoạt động.");
        if (memberId.HasValue && !await db.HoiVien.AsNoTracking().AnyAsync(
                x => x.MaHoiVien == memberId && x.TrangThai == MemberStatuses.Active, cancellationToken))
            return OperationResult<int>.Failure("Tài khoản chưa liên kết hồ sơ hội viên đang hoạt động.");

        await using var transaction = await db.Database.BeginTransactionAsync(IsolationLevel.Serializable, cancellationToken);
        var problem = await CheckAsync(registrationId, start.Date, days, cancellationToken, memberId: memberId);
        if (problem is not null) return OperationResult<int>.Failure(problem);
        if (await db.BaoLuu.AnyAsync(x => x.MaDangKy == registrationId && x.TrangThai != FreezeStatuses.Rejected, cancellationToken))
        {
            var pending = await db.BaoLuu.AnyAsync(x => x.MaDangKy == registrationId && x.TrangThai == FreezeStatuses.Pending, cancellationToken);
            return OperationResult<int>.Failure(pending
                ? "Gói này đã có yêu cầu bảo lưu đang chờ duyệt."
                : "Gói này đã được bảo lưu.");
        }

        var freeze = new BaoLuu
        {
            MaDangKy = registrationId, NgayBatDau = start.Date, SoNgay = days,
            LyDo = string.IsNullOrWhiteSpace(reason) ? null : reason.Trim(), TrangThai = FreezeStatuses.Pending,
            MaNguoiTao = employeeId, MaHoiVienYeuCau = memberId, NgayTao = DateTime.UtcNow
        };
        db.BaoLuu.Add(freeze);
        try
        {
            await db.SaveChangesAsync(cancellationToken);
            await transaction.CommitAsync(cancellationToken);
        }
        catch (Exception error) when (error is DbUpdateException or Microsoft.Data.SqlClient.SqlException)
        {
            return OperationResult<int>.Failure(Busy);
        }
        return OperationResult<int>.Success(freeze.MaBaoLuu);
    }
    private static DateTime VietnamToday => DateTime.UtcNow.AddHours(7).Date;
    private const string Busy = "Yêu cầu bảo lưu vừa được xử lý ở nơi khác. Vui lòng tải lại trang.";

    public async Task<OperationResult> ApproveAsync(int freezeId, int employeeId, CancellationToken cancellationToken = default)
    {
        try { return await ApproveCoreAsync(freezeId, employeeId, cancellationToken); }
        // Two managers deciding at once: SQL Server picks a deadlock victim; that one gets a message, data stays consistent.
        catch (Exception error) when (error is DbUpdateException or Microsoft.Data.SqlClient.SqlException) { return OperationResult.Failure(Busy); }
    }

    private async Task<OperationResult> ApproveCoreAsync(int freezeId, int employeeId, CancellationToken cancellationToken)
    {
        await using var transaction = await db.Database.BeginTransactionAsync(IsolationLevel.Serializable, cancellationToken);
        var freeze = await db.BaoLuu.SingleOrDefaultAsync(x => x.MaBaoLuu == freezeId, cancellationToken);
        if (freeze is null || freeze.TrangThai != FreezeStatuses.Pending) return OperationResult.Failure("Yêu cầu bảo lưu không còn chờ duyệt.");
        // Re-check at approval: the member may have renewed or the start day may have passed since the request.
        var problem = await CheckAsync(freeze.MaDangKy, freeze.NgayBatDau, freeze.SoNgay, cancellationToken, approving: true);
        if (problem is not null) return OperationResult.Failure(problem);
        var registration = await db.DangKyGoiTap.SingleAsync(x => x.MaDangKy == freeze.MaDangKy, cancellationToken);
        registration.NgayKetThuc = registration.NgayKetThuc.AddDays(freeze.SoNgay);
        freeze.TrangThai = FreezeStatuses.Approved;
        freeze.MaNguoiDuyet = employeeId;
        freeze.NgayDuyet = DateTime.UtcNow;
        await db.SaveChangesAsync(cancellationToken);
        await transaction.CommitAsync(cancellationToken);
        return OperationResult.Success();
    }

    public async Task<OperationResult> RejectAsync(int freezeId, int employeeId, CancellationToken cancellationToken = default)
    {
        var updated = await db.BaoLuu.Where(x => x.MaBaoLuu == freezeId && x.TrangThai == FreezeStatuses.Pending)
            .ExecuteUpdateAsync(set => set.SetProperty(x => x.TrangThai, FreezeStatuses.Rejected)
                .SetProperty(x => x.MaNguoiDuyet, employeeId).SetProperty(x => x.NgayDuyet, DateTime.UtcNow), cancellationToken);
        return updated == 1 ? OperationResult.Success() : OperationResult.Failure("Yêu cầu bảo lưu không còn chờ duyệt.");
    }

    public async Task<IReadOnlyList<FreezeSummary>> ListAsync(string? status, CancellationToken cancellationToken = default) =>
        await (from f in db.BaoLuu.AsNoTracking()
               join r in db.DangKyGoiTap.AsNoTracking() on f.MaDangKy equals r.MaDangKy
               join m in db.HoiVien.AsNoTracking() on r.MaHoiVien equals m.MaHoiVien
               join g in db.GoiTap.AsNoTracking() on r.MaGoiTap equals g.MaGoiTap
               join employee in db.NhanVien.AsNoTracking() on f.MaNguoiTao equals (int?)employee.MaNhanVien into employees
               from employee in employees.DefaultIfEmpty()
               where status == null || f.TrangThai == status
               orderby f.TrangThai == FreezeStatuses.Pending descending, f.NgayTao descending
               select new FreezeSummary(f.MaBaoLuu, f.MaDangKy, m.MaHoiVien, m.HoTen, g.TenGoi, f.NgayBatDau, f.SoNgay, f.LyDo, f.TrangThai, employee == null ? m.HoTen : employee.HoTen, f.NgayTao.AddHours(7)))
            .Take(200).ToListAsync(cancellationToken);
    /// <summary>Last frozen day if an approved freeze covers <paramref name="day"/>; check-in is refused through that day.</summary>
    public static Task<DateTime?> FrozenUntilAsync(FitGymDbContext db, int registrationId, DateTime day, CancellationToken cancellationToken)
    {
        var date = day.Date;
        return db.BaoLuu.AsNoTracking()
            .Where(x => x.MaDangKy == registrationId && x.TrangThai == FreezeStatuses.Approved && x.NgayBatDau <= date && x.NgayBatDau.AddDays(x.SoNgay) > date)
            .Select(x => (DateTime?)x.NgayBatDau.AddDays(x.SoNgay - 1)).FirstOrDefaultAsync(cancellationToken);
    }

    private async Task<string?> CheckAsync(int registrationId, DateTime start, int days, CancellationToken cancellationToken, bool approving = false, int? memberId = null)
    {
        var registration = await db.DangKyGoiTap.AsNoTracking().SingleOrDefaultAsync(x => x.MaDangKy == registrationId, cancellationToken);
        if (registration is null) return "Không tìm thấy đăng ký.";
        if (memberId.HasValue && registration.MaHoiVien != memberId) return "Đăng ký không thuộc hồ sơ hội viên này.";
        var paid = await db.ThanhToan.AsNoTracking().AnyAsync(x => x.MaDangKy == registrationId && x.TrangThai == PaymentStatuses.Succeeded, cancellationToken);
        if (registration.TrangThai != RegistrationStatuses.Active || !paid) return "Chỉ bảo lưu được gói đã thanh toán và đang hiệu lực.";
        var months = await db.GoiTap.AsNoTracking().Where(x => x.MaGoiTap == registration.MaGoiTap).Select(x => x.ThoiHanThang).SingleAsync(cancellationToken);
        var max = IFreezeService.MaxDays(months);
        if (months == 1) return "Gói 1 tháng không hỗ trợ bảo lưu.";
        if (max == 0) return "Gói này không được bảo lưu.";
        if (days > max) return $"Gói {months} tháng được bảo lưu tối đa {max} ngày.";
        if (approving && start < VietnamToday) return "Ngày bắt đầu bảo lưu đã qua. Hãy từ chối và tạo yêu cầu mới.";
        if (start < registration.NgayBatDau.Date || start > registration.NgayKetThuc.Date) return "Ngày bắt đầu bảo lưu phải nằm trong thời hạn gói.";
        // A renewal chained after this period would overlap once the end date moves.
        if (await db.DangKyGoiTap.AnyAsync(x => x.MaHoiVien == registration.MaHoiVien && x.MaDangKy != registrationId
                && x.TrangThai != RegistrationStatuses.Cancelled && x.NgayBatDau > registration.NgayKetThuc, cancellationToken))
            return "Hội viên đã gia hạn nối tiếp sau gói này nên không bảo lưu được. Cần bảo lưu trước khi gia hạn, hoặc hủy gói gia hạn chưa dùng.";
        return null;
    }
}
