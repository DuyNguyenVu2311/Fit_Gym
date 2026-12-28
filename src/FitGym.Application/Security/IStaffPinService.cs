using FitGym.Application.Common;

namespace FitGym.Application.Security;

public sealed record StaffPinOptions(string Pepper);

public sealed record StaffPinLoginResult(
    bool Succeeded,
    int? UserId,
    bool IsLocked,
    DateTime? LockedUntilUtc,
    int RemainingAttempts,
    string? ErrorMessage);

public interface IStaffPinService
{
    Task<StaffPinLoginResult> AuthenticateAsync(string role, string pin, string ipAddress, CancellationToken cancellationToken = default);
    Task<StaffLockoutState> GetLockoutStateAsync(string role, string ipAddress, CancellationToken cancellationToken = default);
    Task<OperationResult> SetPinAsync(int userId, string pin, CancellationToken cancellationToken = default);
    Task RecordLogoutAsync(int userId, string role, string ipAddress, CancellationToken cancellationToken = default);
    Task<bool> HasUnclosedShiftAsync(int userId, CancellationToken cancellationToken = default);
    Task<int> CountLockedDesksAsync(string role, CancellationToken cancellationToken = default);
    Task<int> UnlockRoleAsync(string role, int managerUserId, CancellationToken cancellationToken = default);
}
