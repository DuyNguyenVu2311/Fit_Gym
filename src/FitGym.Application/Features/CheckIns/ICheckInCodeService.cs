using FitGym.Application.Common;

namespace FitGym.Application.Features.CheckIns;

/// <summary>A short-lived code the member app shows as a QR; the desk scanner or a gate reads it.</summary>
public sealed record CheckInCodeTicket(string Code, DateTime ExpiresUtc);

/// <summary>What a valid code proves: which registration, plus a one-time id stored as LICH_SU_CHECKIN.MaSuKien.</summary>
public sealed record CheckInCodeClaim(int RegistrationId, string CodeId);

public interface ICheckInCodeService
{
    CheckInCodeTicket Issue(int registrationId);
    OperationResult<CheckInCodeClaim> Read(string? code);
}

public static class CheckInCodes
{
    public const string Prefix = "FG1.";
    public static readonly TimeSpan Lifetime = TimeSpan.FromSeconds(60);
}
