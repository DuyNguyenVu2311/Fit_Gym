using FitGym.Infrastructure.Features.Members;
using System.Data;
using System.Text.RegularExpressions;
using FitGym.Application.Common;
using FitGym.Infrastructure.Persistence;
using Microsoft.AspNetCore.Identity;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;

namespace FitGym.Web.Features.Members;

public sealed record PasswordResetRequestRow(
    int Id,
    int MemberId,
    string MemberName,
    string PhoneNumber,
    string Status,
    string? Note,
    DateTime CreatedAtLocal,
    string? ProcessedByName,
    DateTime? ProcessedAtLocal);

public sealed class MemberAccountService(FitGymDbContext db, UserManager<AppUser> users)
{
    private const string DefaultMemberPassword = "1";

    public Task<string?> GetUserNameAsync(int memberId, CancellationToken cancellationToken) =>
        (from member in db.HoiVien.AsNoTracking()
         join user in db.Users.AsNoTracking() on member.MaTaiKhoan equals user.Id
         where member.MaHoiVien == memberId
         select user.UserName).SingleOrDefaultAsync(cancellationToken);

    /// <summary>Creates a member app account whose username is the member's phone number with the desk default password and PhaiDoiMatKhau = true.</summary>
    public async Task<OperationResult> CreateDefaultAsync(int memberId, CancellationToken cancellationToken)
    {
        await using var transaction = await db.Database.BeginTransactionAsync(IsolationLevel.Serializable, cancellationToken);
        try
        {
            var member = await db.HoiVien.FromSqlInterpolated($"SELECT * FROM HOI_VIEN WITH (UPDLOCK, HOLDLOCK) WHERE MaHoiVien = {memberId} AND LaHeThong = 0").SingleOrDefaultAsync(cancellationToken);
            if (member is null || member.TrangThai != "HoatDong") return OperationResult.Failure("Hội viên không tồn tại hoặc đã ngừng hoạt động.");
            if (member.MaTaiKhoan.HasValue) return OperationResult.Failure("Hội viên đã có tài khoản ứng dụng.");
            if (!Regex.IsMatch(member.SoDienThoai.Trim(), "^0[0-9]{9}$"))
                return OperationResult.Failure("Hội viên chưa có số điện thoại hợp lệ (10 chữ số, bắt đầu bằng 0).");
            if (!await db.HoiVien.Where(x => x.MaHoiVien == memberId).Paid(db).AnyAsync(cancellationToken))
                return OperationResult.Failure("Hội viên chưa hoàn tất thanh toán gói nên chưa cấp được tài khoản ứng dụng.");
            var phone = member.SoDienThoai.Trim();
            if (await users.FindByNameAsync(phone) is not null) return OperationResult.Failure("Số điện thoại đã có tài khoản.");

            var user = new AppUser { UserName = phone, TrangThai = "HoatDong", PhaiDoiMatKhau = true };
            // Dedicated path: bypasses the 8-char Identity password validator for desk default password only.
            var created = await users.CreateAsync(user);
            if (!created.Succeeded) return OperationResult.Failure(string.Join(" ", created.Errors.Select(x => x.Description)));
            user.PasswordHash = users.PasswordHasher.HashPassword(user, DefaultMemberPassword);
            var updated = await users.UpdateAsync(user);
            if (!updated.Succeeded) return OperationResult.Failure(string.Join(" ", updated.Errors.Select(x => x.Description)));

            member.MaTaiKhoan = user.Id;
            await db.SaveChangesAsync(cancellationToken);
            await transaction.CommitAsync(cancellationToken);
            return OperationResult.Success();
        }
        catch (Exception error) when (error is SqlException { Number: 1205 or 2601 or 2627 } || error is DbUpdateException { InnerException: SqlException { Number: 1205 or 2601 or 2627 } })
        {
            await transaction.RollbackAsync(cancellationToken);
            db.ChangeTracker.Clear();
            return OperationResult.Failure("Thông tin tài khoản vừa thay đổi. Vui lòng tải lại hồ sơ và thử lại.");
        }
    }

    public async Task<OperationResult> CreateAsync(int memberId, string userName, string password, CancellationToken cancellationToken)
    {
        userName = userName.Trim();
        if (!Regex.IsMatch(userName, "^[a-zA-Z0-9._-]{3,100}$"))
            return OperationResult.Failure("Tên đăng nhập cần 3–100 ký tự chữ không dấu, số, dấu chấm, gạch dưới hoặc gạch ngang.");
        await using var transaction = await db.Database.BeginTransactionAsync(IsolationLevel.Serializable, cancellationToken);
        try
        {
            // Serialize provisioning for this member; concurrent submissions cannot create orphan accounts.
            var member = await db.HoiVien.FromSqlInterpolated($"SELECT * FROM HOI_VIEN WITH (UPDLOCK, HOLDLOCK) WHERE MaHoiVien = {memberId} AND LaHeThong = 0").SingleOrDefaultAsync(cancellationToken);
            if (member is null || member.TrangThai != "HoatDong") return OperationResult.Failure("Hội viên không tồn tại hoặc đã ngừng hoạt động.");
            if (member.MaTaiKhoan.HasValue) return OperationResult.Failure("Hội viên đã có tài khoản ứng dụng.");
            if (!await db.HoiVien.Where(x => x.MaHoiVien == memberId).Paid(db).AnyAsync(cancellationToken))
                return OperationResult.Failure("Hội viên chưa hoàn tất thanh toán gói nên chưa cấp được tài khoản ứng dụng.");
            if (await users.FindByNameAsync(userName) is not null) return OperationResult.Failure("Số điện thoại đã có tài khoản.");
            var user = new AppUser { UserName = userName, TrangThai = "HoatDong", PhaiDoiMatKhau = true };
            var created = await users.CreateAsync(user, password);
            if (!created.Succeeded) return OperationResult.Failure(string.Join(" ", created.Errors.Select(x => x.Description)));
            member.MaTaiKhoan = user.Id;
            await db.SaveChangesAsync(cancellationToken);
            await transaction.CommitAsync(cancellationToken);
            return OperationResult.Success();
        }
        catch (Exception error) when (error is SqlException { Number: 1205 or 2601 or 2627 } || error is DbUpdateException { InnerException: SqlException { Number: 1205 or 2601 or 2627 } })
        {
            await transaction.RollbackAsync(cancellationToken);
            db.ChangeTracker.Clear();
            return OperationResult.Failure("Thông tin tài khoản vừa thay đổi. Vui lòng tải lại hồ sơ và thử lại.");
        }
    }

    /// <summary>Resets a member account to the desk default password, forces password change on next sign-in and revokes active tokens.</summary>
    public async Task<OperationResult> ResetToDefaultAsync(int memberId, CancellationToken cancellationToken)
    {
        var user = await FindMemberUserAsync(memberId, cancellationToken);
        if (user is null) return OperationResult.Failure("Không tìm thấy tài khoản hội viên phù hợp.");
        user.PasswordHash = users.PasswordHasher.HashPassword(user, DefaultMemberPassword);
        user.PhaiDoiMatKhau = true;
        ClearLockout(user);
        var stamp = await users.UpdateSecurityStampAsync(user);
        if (!stamp.Succeeded) return OperationResult.Failure(string.Join(" ", stamp.Errors.Select(x => x.Description)));
        var updated = await users.UpdateAsync(user);
        return updated.Succeeded ? OperationResult.Success() : OperationResult.Failure(string.Join(" ", updated.Errors.Select(x => x.Description)));
    }

    public async Task<OperationResult> ResetPasswordAsync(int memberId, string password, CancellationToken cancellationToken)
    {
        var user = await FindMemberUserAsync(memberId, cancellationToken);
        if (user is null) return OperationResult.Failure("Không tìm thấy tài khoản hội viên phù hợp.");
        var result = await users.ResetPasswordAsync(user, await users.GeneratePasswordResetTokenAsync(user), password);
        if (!result.Succeeded) return OperationResult.Failure(string.Join(" ", result.Errors.Select(x => x.Description)));
        user.PhaiDoiMatKhau = true;
        ClearLockout(user);
        await users.UpdateAsync(user);
        return OperationResult.Success();
    }

    // The member is at the desk with a new password: the 15-minute wrong-password lockout must not outlive it.
    private static void ClearLockout(AppUser user)
    {
        user.AccessFailedCount = 0;
        user.LockoutEnd = null;
    }

    public async Task<IReadOnlyList<PasswordResetRequestRow>> ListResetRequestsAsync(string? status, CancellationToken cancellationToken)
    {
        var query = from req in db.YeuCauDatLaiMatKhau.AsNoTracking()
                    join member in db.HoiVien.AsNoTracking() on req.MaHoiVien equals member.MaHoiVien
                    join staff in db.NhanVien.AsNoTracking() on req.MaNhanVienXuLy equals staff.MaNhanVien into staffJoin
                    from staff in staffJoin.DefaultIfEmpty()
                    select new { req, member.HoTen, StaffName = staff == null ? null : staff.HoTen };
        if (!string.IsNullOrWhiteSpace(status) && status is "ChoXuLy" or "DaXuLy" or "TuChoi")
            query = query.Where(x => x.req.TrangThai == status);

        var rows = await query
            .OrderBy(x => x.req.TrangThai == "ChoXuLy" ? 0 : 1)
            .ThenByDescending(x => x.req.NgayTao)
            .Take(200)
            .ToListAsync(cancellationToken);

        return rows.Select(x => new PasswordResetRequestRow(
            x.req.MaYeuCau,
            x.req.MaHoiVien,
            x.HoTen,
            x.req.SoDienThoai,
            x.req.TrangThai,
            x.req.GhiChu,
            x.req.NgayTao.AddHours(7),
            x.StaffName,
            x.req.NgayXuLy?.AddHours(7))).ToList();
    }

    public async Task<OperationResult<(int MemberId, string MemberName, string Phone)>> ApproveResetRequestAsync(
        int requestId, int staffId, CancellationToken cancellationToken)
    {
        var req = await db.YeuCauDatLaiMatKhau.SingleOrDefaultAsync(x => x.MaYeuCau == requestId, cancellationToken);
        if (req is null) return OperationResult<(int, string, string)>.Failure("Không tìm thấy yêu cầu đặt lại mật khẩu.");
        if (req.TrangThai != "ChoXuLy") return OperationResult<(int, string, string)>.Failure("Yêu cầu này đã được xử lý trước đó.");

        var reset = await ResetToDefaultAsync(req.MaHoiVien, cancellationToken);
        if (!reset.Succeeded) return OperationResult<(int, string, string)>.Failure(reset.Error!);

        req.TrangThai = "DaXuLy";
        req.MaNhanVienXuLy = staffId;
        req.NgayXuLy = DateTime.UtcNow;
        await db.SaveChangesAsync(cancellationToken);

        var name = await db.HoiVien.AsNoTracking().Where(x => x.MaHoiVien == req.MaHoiVien).Select(x => x.HoTen).SingleAsync(cancellationToken);
        return OperationResult<(int, string, string)>.Success((req.MaHoiVien, name, req.SoDienThoai));
    }

    public async Task<OperationResult<(int MemberId, string MemberName, string Phone)>> RejectResetRequestAsync(
        int requestId, int staffId, CancellationToken cancellationToken)
    {
        var req = await db.YeuCauDatLaiMatKhau.SingleOrDefaultAsync(x => x.MaYeuCau == requestId, cancellationToken);
        if (req is null) return OperationResult<(int, string, string)>.Failure("Không tìm thấy yêu cầu đặt lại mật khẩu.");
        if (req.TrangThai != "ChoXuLy") return OperationResult<(int, string, string)>.Failure("Yêu cầu này đã được xử lý trước đó.");

        req.TrangThai = "TuChoi";
        req.MaNhanVienXuLy = staffId;
        req.NgayXuLy = DateTime.UtcNow;
        await db.SaveChangesAsync(cancellationToken);

        var name = await db.HoiVien.AsNoTracking().Where(x => x.MaHoiVien == req.MaHoiVien).Select(x => x.HoTen).SingleAsync(cancellationToken);
        return OperationResult<(int, string, string)>.Success((req.MaHoiVien, name, req.SoDienThoai));
    }

    private async Task<AppUser?> FindMemberUserAsync(int memberId, CancellationToken cancellationToken)
    {
        var accountId = await db.HoiVien.AsNoTracking().Where(x => x.MaHoiVien == memberId).Select(x => x.MaTaiKhoan).SingleOrDefaultAsync(cancellationToken);
        var user = accountId.HasValue ? await users.FindByIdAsync(accountId.Value.ToString()) : null;
        if (user is null || (await users.GetRolesAsync(user)).Count != 0 || await db.NhanVien.AnyAsync(x => x.MaTaiKhoan == user.Id, cancellationToken))
            return null;
        return user;
    }
}
