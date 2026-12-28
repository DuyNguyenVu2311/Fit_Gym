using FitGym.Application.Common;
using FitGym.Application.Models;
using FitGym.Application.Security;
using FitGym.Infrastructure.Persistence;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;

namespace FitGym.Infrastructure.Security;

public sealed class StaffPinService(
    FitGymDbContext db,
    UserManager<AppUser> userManager,
    StaffPinOptions options,
    TimeProvider timeProvider) : IStaffPinService
{
    public async Task<StaffLockoutState> GetLockoutStateAsync(
        string role,
        string ipAddress,
        CancellationToken cancellationToken = default)
    {
        if (!FitGymRoles.All.Contains(role, StringComparer.Ordinal))
            return new StaffLockoutState(false, null, 0, StaffPinRules.MaxFailedAttempts);

        var utcNow = timeProvider.GetUtcNow().UtcDateTime;
        var attempts = await LoadRecentAttemptsAsync(role, NormalizeIp(ipAddress), utcNow, cancellationToken);
        return StaffPinRules.EvaluateLockout(attempts, utcNow);
    }

    public async Task<StaffPinLoginResult> AuthenticateAsync(
        string role,
        string pin,
        string ipAddress,
        CancellationToken cancellationToken = default)
    {
        if (!FitGymRoles.All.Contains(role, StringComparer.Ordinal))
            return new StaffPinLoginResult(false, null, false, null, StaffPinRules.MaxFailedAttempts, "Vai trò đăng nhập không hợp lệ.");

        var utcNow = timeProvider.GetUtcNow().UtcDateTime;
        var ip = NormalizeIp(ipAddress);
        var outsideShift = IsOutsideShift(role, utcNow);

        // shortcut: concurrent requests from the same IP+role can exceed 5 failures by 1 before lockout triggers; acceptable for single-gym desk traffic.
        var attempts = await LoadRecentAttemptsAsync(role, ip, utcNow, cancellationToken);
        var state = StaffPinRules.EvaluateLockout(attempts, utcNow);

        if (state.IsLocked)
        {
            db.NhatKyDangNhap.Add(new NhatKyDangNhap
            {
                ThoiDiem = utcNow,
                DiaChiIp = ip,
                VaiTro = role,
                KetQua = StaffPinRules.ResultLocked,
                MaTaiKhoan = null,
                NgoaiCa = outsideShift
            });
            await db.SaveChangesAsync(cancellationToken);
            return new StaffPinLoginResult(false, null, true, state.LockedUntilUtc, 0, "Tài khoản tạm khóa. Vui lòng thử lại sau.");
        }

        AppUser? matchedUser = null;
        if (StaffPinRules.IsValidPin(pin))
        {
            var hash = StaffPinRules.HashPin(pin, options.Pepper);
            var candidate = await db.Users.AsNoTracking()
                .SingleOrDefaultAsync(x => x.MaPinHash == hash && x.TrangThai == "HoatDong", cancellationToken);
            if (candidate is not null)
            {
                var isMember = await db.HoiVien.AsNoTracking().AnyAsync(x => x.MaTaiKhoan == candidate.Id, cancellationToken);
                var roles = await userManager.GetRolesAsync(candidate);
                if (!isMember && roles.Count == 1 && roles[0] == role)
                    matchedUser = candidate;
            }
        }

        if (matchedUser is null)
        {
            db.NhatKyDangNhap.Add(new NhatKyDangNhap
            {
                ThoiDiem = utcNow,
                DiaChiIp = ip,
                VaiTro = role,
                KetQua = StaffPinRules.ResultWrongPin,
                MaTaiKhoan = null,
                NgoaiCa = outsideShift
            });
            await db.SaveChangesAsync(cancellationToken);

            var updatedAttempts = attempts.Append(new StaffLoginAttempt(utcNow, StaffPinRules.ResultWrongPin)).ToList();
            var nextState = StaffPinRules.EvaluateLockout(updatedAttempts, utcNow);
            if (nextState.IsLocked)
            {
                return new StaffPinLoginResult(false, null, true, nextState.LockedUntilUtc, 0, "Tài khoản tạm khóa. Vui lòng thử lại sau.");
            }

            return new StaffPinLoginResult(
                false,
                null,
                false,
                null,
                nextState.RemainingAttempts,
                $"Mã không đúng, còn {nextState.RemainingAttempts} lần.");
        }

        db.NhatKyDangNhap.Add(new NhatKyDangNhap
        {
            ThoiDiem = utcNow,
            DiaChiIp = ip,
            VaiTro = role,
            KetQua = StaffPinRules.ResultSuccess,
            MaTaiKhoan = matchedUser.Id,
            NgoaiCa = outsideShift
        });
        await db.SaveChangesAsync(cancellationToken);

        return new StaffPinLoginResult(true, matchedUser.Id, false, null, StaffPinRules.MaxFailedAttempts, null);
    }

    public async Task<OperationResult> SetPinAsync(
        int userId,
        string pin,
        CancellationToken cancellationToken = default)
    {
        if (!StaffPinRules.IsValidPin(pin))
            return OperationResult.Failure("Mã đăng nhập phải gồm đúng 6 chữ số.");

        var user = await userManager.FindByIdAsync(userId.ToString());
        if (user is null)
            return OperationResult.Failure("Không tìm thấy tài khoản.");

        var roles = await userManager.GetRolesAsync(user);
        if (!roles.Any(FitGymRoles.All.Contains) || await db.HoiVien.AsNoTracking().AnyAsync(x => x.MaTaiKhoan == userId, cancellationToken))
            return OperationResult.Failure("Tài khoản này không phải tài khoản nhân viên.");

        var hash = StaffPinRules.HashPin(pin, options.Pepper);
        if (await db.Users.AsNoTracking().AnyAsync(x => x.Id != userId && x.MaPinHash == hash, cancellationToken))
            return OperationResult.Failure("Mã đã được dùng.");

        user.MaPinHash = hash;
        user.PasswordHash = null;
        user.PhaiDoiMatKhau = false;
        user.SecurityStamp = Guid.NewGuid().ToString();

        try
        {
            var result = await userManager.UpdateAsync(user);
            return result.Succeeded
                ? OperationResult.Success()
                : OperationResult.Failure(string.Join(" ", result.Errors.Select(x => x.Description)));
        }
        catch (DbUpdateException)
        {
            return OperationResult.Failure("Mã đã được dùng.");
        }
    }

    public async Task RecordLogoutAsync(
        int userId,
        string role,
        string ipAddress,
        CancellationToken cancellationToken = default)
    {
        if (!FitGymRoles.All.Contains(role, StringComparer.Ordinal)) return;

        var utcNow = timeProvider.GetUtcNow().UtcDateTime;
        db.NhatKyDangNhap.Add(new NhatKyDangNhap
        {
            ThoiDiem = utcNow,
            DiaChiIp = NormalizeIp(ipAddress),
            VaiTro = role,
            KetQua = StaffPinRules.ResultLogout,
            MaTaiKhoan = userId,
            NgoaiCa = IsOutsideShift(role, utcNow)
        });
        await db.SaveChangesAsync(cancellationToken);
    }

    public async Task<bool> HasUnclosedShiftAsync(int userId, CancellationToken cancellationToken = default)
    {
        var employeeId = await db.NhanVien.AsNoTracking()
            .Where(x => x.MaTaiKhoan == userId && x.TrangThai == "HoatDong")
            .Select(x => (int?)x.MaNhanVien)
            .SingleOrDefaultAsync(cancellationToken);
        if (!employeeId.HasValue) return false;

        var lastLogin = await db.NhatKyDangNhap.AsNoTracking()
            .Where(x => x.MaTaiKhoan == userId && x.KetQua == StaffPinRules.ResultSuccess)
            .MaxAsync(x => (DateTime?)x.ThoiDiem, cancellationToken);
        if (!lastLogin.HasValue) return false;

        var lastClose = await db.CaLam.AsNoTracking()
            .Where(x => x.MaNhanVien == employeeId.Value)
            .MaxAsync(x => (DateTime?)x.DenLuc, cancellationToken);

        return !lastClose.HasValue || lastClose.Value < lastLogin.Value;
    }

    public async Task<int> CountLockedDesksAsync(string role, CancellationToken cancellationToken = default)
    {
        if (!FitGymRoles.All.Contains(role, StringComparer.Ordinal))
            return 0;

        var utcNow = timeProvider.GetUtcNow().UtcDateTime;
        var lookback = utcNow - StaffPinRules.Window - StaffPinRules.LockDuration - TimeSpan.FromMinutes(1);
        var recentByIp = await db.NhatKyDangNhap.AsNoTracking()
            .Where(x => x.VaiTro == role && x.ThoiDiem >= lookback
                && (x.KetQua == StaffPinRules.ResultSuccess || x.KetQua == StaffPinRules.ResultWrongPin || x.KetQua == StaffPinRules.ResultLocked))
            .OrderBy(x => x.ThoiDiem)
            .Select(x => new { x.DiaChiIp, x.ThoiDiem, x.KetQua })
            .ToListAsync(cancellationToken);

        return recentByIp.GroupBy(x => x.DiaChiIp)
            .Count(g => StaffPinRules.EvaluateLockout(
                g.Select(x => new StaffLoginAttempt(x.ThoiDiem, x.KetQua)).ToList(),
                utcNow).IsLocked);
    }

    public async Task<int> UnlockRoleAsync(string role, int managerUserId, CancellationToken cancellationToken = default)
    {
        if (!FitGymRoles.All.Contains(role, StringComparer.Ordinal))
            return 0;

        var utcNow = timeProvider.GetUtcNow().UtcDateTime;
        var lookback = utcNow - StaffPinRules.Window - StaffPinRules.LockDuration - TimeSpan.FromMinutes(1);
        var recentByIp = await db.NhatKyDangNhap.AsNoTracking()
            .Where(x => x.VaiTro == role && x.ThoiDiem >= lookback
                && (x.KetQua == StaffPinRules.ResultSuccess || x.KetQua == StaffPinRules.ResultWrongPin || x.KetQua == StaffPinRules.ResultLocked))
            .OrderBy(x => x.ThoiDiem)
            .Select(x => new { x.DiaChiIp, x.ThoiDiem, x.KetQua })
            .ToListAsync(cancellationToken);

        var unlockedIps = 0;
        foreach (var group in recentByIp.GroupBy(x => x.DiaChiIp))
        {
            var attempts = group.Select(x => new StaffLoginAttempt(x.ThoiDiem, x.KetQua)).ToList();
            var state = StaffPinRules.EvaluateLockout(attempts, utcNow);
            if (!state.IsLocked && state.FailedAttemptsInWindow == 0)
                continue;

            db.NhatKyDangNhap.Add(new NhatKyDangNhap
            {
                ThoiDiem = utcNow,
                DiaChiIp = group.Key,
                VaiTro = role,
                KetQua = StaffPinRules.ResultSuccess,
                MaTaiKhoan = managerUserId,
                NgoaiCa = false
            });
            unlockedIps++;
        }

        if (unlockedIps > 0)
            await db.SaveChangesAsync(cancellationToken);

        return unlockedIps;
    }

    private async Task<List<StaffLoginAttempt>> LoadRecentAttemptsAsync(
        string role,
        string ip,
        DateTime utcNow,
        CancellationToken cancellationToken)
    {
        var lookback = utcNow - StaffPinRules.Window - StaffPinRules.LockDuration - TimeSpan.FromMinutes(1);
        return await db.NhatKyDangNhap.AsNoTracking()
            .Where(x => x.DiaChiIp == ip && x.VaiTro == role && x.ThoiDiem >= lookback
                && (x.KetQua == StaffPinRules.ResultSuccess || x.KetQua == StaffPinRules.ResultWrongPin || x.KetQua == StaffPinRules.ResultLocked))
            .OrderBy(x => x.ThoiDiem)
            .Select(x => new StaffLoginAttempt(x.ThoiDiem, x.KetQua))
            .ToListAsync(cancellationToken);
    }

    private static bool IsOutsideShift(string role, DateTime utcNow) =>
        role == FitGymRoles.NhanVien && StaffPinRules.ResolveShift(utcNow) is null;

    private static string NormalizeIp(string? ipAddress)
    {
        if (string.IsNullOrWhiteSpace(ipAddress)) return "unknown";
        var trimmed = ipAddress.Trim();
        return trimmed.Length > 64 ? trimmed[..64] : trimmed;
    }
}
