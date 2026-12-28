using System.Security.Cryptography;
using System.Text;

namespace FitGym.Application.Security;

public sealed record StaffLoginAttempt(DateTime ThoiDiemUtc, string KetQua);

public sealed record StaffLockoutState(
    bool IsLocked,
    DateTime? LockedUntilUtc,
    int FailedAttemptsInWindow,
    int RemainingAttempts);

/// <summary>Pure rules for 6-digit staff PIN validation, HMAC-SHA256 hashing, Vietnam shift hours, and lockout.</summary>
public static class StaffPinRules
{
    public const int MaxFailedAttempts = 5;
    public static readonly TimeSpan Window = TimeSpan.FromMinutes(5);
    public static readonly TimeSpan LockDuration = TimeSpan.FromMinutes(5);

    public const string ShiftMorning = "Sang";
    public const string ShiftAfternoon = "Chieu";

    public const string ResultSuccess = "ThanhCong";
    public const string ResultWrongPin = "SaiMa";
    public const string ResultLocked = "BiKhoa";
    public const string ResultLogout = "DangXuat";

    public static readonly TimeZoneInfo VietnamTimeZone = ResolveVietnamTimeZone();

    public static bool IsValidPin(string? pin) =>
        pin is { Length: 6 } && pin.All(c => c is >= '0' and <= '9');

    public static string HashPin(string pin, string pepper)
    {
        if (!IsValidPin(pin))
            throw new ArgumentException("Mã đăng nhập phải gồm đúng 6 chữ số.", nameof(pin));
        if (string.IsNullOrWhiteSpace(pepper))
            throw new ArgumentException("Thiếu StaffPin:Pepper.", nameof(pepper));

        var keyBytes = Encoding.UTF8.GetBytes(pepper);
        var dataBytes = Encoding.UTF8.GetBytes(pin);
        var hash = HMACSHA256.HashData(keyBytes, dataBytes);
        return Convert.ToHexStringLower(hash);
    }

    public static DateTime ToVietnamTime(DateTime utc)
    {
        var normalized = utc.Kind == DateTimeKind.Utc ? utc : DateTime.SpecifyKind(utc, DateTimeKind.Utc);
        return TimeZoneInfo.ConvertTimeFromUtc(normalized, VietnamTimeZone);
    }

    /// <summary>Vietnam shift from UTC timestamp: [06:00, 14:00) -> Sang, [14:00, 22:00) -> Chieu, otherwise null.</summary>
    public static string? ResolveShift(DateTime utc)
    {
        var hour = ToVietnamTime(utc).Hour;
        return hour switch
        {
            >= 6 and < 14 => ShiftMorning,
            >= 14 and < 22 => ShiftAfternoon,
            _ => null
        };
    }

    /// <summary>
    /// Evaluates lockout for (IP, Role) from login attempts.
    /// Only SaiMa attempts after the latest ThanhCong count; BiKhoa attempts never extend the lock.
    /// </summary>
    public static StaffLockoutState EvaluateLockout(IReadOnlyList<StaffLoginAttempt> attempts, DateTime utcNow)
    {
        if (attempts.Count == 0)
            return new StaffLockoutState(false, null, 0, MaxFailedAttempts);

        var ordered = attempts.OrderBy(x => x.ThoiDiemUtc).ToList();
        var lastSuccess = ordered
            .Where(x => x.KetQua == ResultSuccess)
            .Select(x => (DateTime?)x.ThoiDiemUtc)
            .LastOrDefault();

        var failures = ordered
            .Where(x => x.KetQua == ResultWrongPin && (!lastSuccess.HasValue || x.ThoiDiemUtc > lastSuccess.Value))
            .ToList();

        DateTime? activeLockUntil = null;
        for (var i = MaxFailedAttempts - 1; i < failures.Count; i++)
        {
            var fifthTime = failures[i].ThoiDiemUtc;
            var firstOfFiveTime = failures[i - (MaxFailedAttempts - 1)].ThoiDiemUtc;
            if (fifthTime - firstOfFiveTime <= Window)
            {
                var candidateUntil = fifthTime + LockDuration;
                if (candidateUntil > utcNow && (!activeLockUntil.HasValue || candidateUntil > activeLockUntil.Value))
                    activeLockUntil = candidateUntil;
            }
        }

        if (activeLockUntil.HasValue)
            return new StaffLockoutState(true, DateTime.SpecifyKind(activeLockUntil.Value, DateTimeKind.Utc), MaxFailedAttempts, 0);

        var windowStart = utcNow - Window;
        var recentFailures = failures.Count(x => x.ThoiDiemUtc > windowStart);
        var remaining = Math.Max(0, MaxFailedAttempts - recentFailures);
        return new StaffLockoutState(false, null, recentFailures, remaining);
    }

    private static TimeZoneInfo ResolveVietnamTimeZone()
    {
        try { return TimeZoneInfo.FindSystemTimeZoneById("SE Asia Standard Time"); }
        catch (TimeZoneNotFoundException) { return TimeZoneInfo.FindSystemTimeZoneById("Asia/Ho_Chi_Minh"); }
    }
}
