using System.Security.Cryptography;
using System.Text.Json;
using FitGym.Application.Common;
using FitGym.Application.Features.CheckIns;
using Microsoft.AspNetCore.DataProtection;

namespace FitGym.Infrastructure.Features.CheckIns;

// Signs a short-lived check-in code with the installation's Data Protection keys,
// the same mechanism GateEndpoints uses for EntryPermit. Web and API must share the key ring
// (same machine + ApplicationName in development; PersistKeysToFileSystem when deployed apart).
public sealed class CheckInCodeService(IDataProtectionProvider protection, TimeProvider clock) : ICheckInCodeService
{
    private const string Purpose = "FitGym.CheckInCode.v1";
    private sealed record Payload(int R, string N, long E);

    public CheckInCodeTicket Issue(int registrationId)
    {
        var expires = clock.GetUtcNow().UtcDateTime.Add(CheckInCodes.Lifetime);
        var nonce = Convert.ToHexString(RandomNumberGenerator.GetBytes(16));
        var json = JsonSerializer.Serialize(new Payload(registrationId, nonce, new DateTimeOffset(expires).ToUnixTimeSeconds()));
        return new CheckInCodeTicket(CheckInCodes.Prefix + protection.CreateProtector(Purpose).Protect(json), expires);
    }

    public OperationResult<CheckInCodeClaim> Read(string? code)
    {
        var value = code?.Trim();
        if (string.IsNullOrEmpty(value) || !value.StartsWith(CheckInCodes.Prefix, StringComparison.Ordinal) || value.Length > 1024)
            return OperationResult<CheckInCodeClaim>.Failure("Mã không đúng định dạng của ứng dụng hội viên.");
        Payload? payload;
        try
        {
            payload = JsonSerializer.Deserialize<Payload>(protection.CreateProtector(Purpose).Unprotect(value[CheckInCodes.Prefix.Length..]));
        }
        catch (Exception ex) when (ex is CryptographicException or JsonException or FormatException)
        {
            return OperationResult<CheckInCodeClaim>.Failure("Mã không hợp lệ hoặc không thuộc phòng tập này.");
        }
        if (payload is null || payload.R <= 0 || payload.N.Length != 32)
            return OperationResult<CheckInCodeClaim>.Failure("Mã không hợp lệ hoặc không thuộc phòng tập này.");
        if (DateTimeOffset.FromUnixTimeSeconds(payload.E) < clock.GetUtcNow())
            return OperationResult<CheckInCodeClaim>.Failure("Mã đã hết hạn. Hội viên cần mở mã mới trong ứng dụng.");
        return OperationResult<CheckInCodeClaim>.Success(new CheckInCodeClaim(payload.R, payload.N));
    }
}
