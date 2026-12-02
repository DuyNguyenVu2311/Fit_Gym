using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using FitGym.Application.Features.CheckIns;
using Microsoft.AspNetCore.DataProtection;

namespace FitGym.Api.Features.Gate;

public static class GateEndpoints
{
    private sealed record AccessRequest(int RegistrationId, bool Matched, string? EventId);
    private sealed record EntryRequest(int RegistrationId, string EntryPermit, string EventId);
    private sealed record EntryPermit(int RegistrationId, DateTime ExpiresUtc);
    private sealed record FaceRequest(string? Image, string? EventId);

    public static IEndpointRouteBuilder MapGateEndpoints(this IEndpointRouteBuilder endpoints)
    {
        var gate = endpoints.MapGroup("/api/gate");
        gate.AddEndpointFilter((context, next) =>
        {
            var configuration = context.HttpContext.RequestServices.GetRequiredService<IConfiguration>();
            var configured = configuration["Gate:ApiKey"];
            if (string.IsNullOrWhiteSpace(configured) || configured.Length < 32)
                return ValueTask.FromResult<object?>(Results.StatusCode(StatusCodes.Status503ServiceUnavailable));
            var provided = context.HttpContext.Request.Headers["X-FitGym-Gate-Key"].ToString();
            var expectedHash = SHA256.HashData(Encoding.UTF8.GetBytes(configured));
            var providedHash = SHA256.HashData(Encoding.UTF8.GetBytes(provided));
            if (!CryptographicOperations.FixedTimeEquals(expectedHash, providedHash))
                return ValueTask.FromResult<object?>(Results.Unauthorized());
            return next(context);
        });
        gate.MapPost("/access", AccessAsync);
        gate.MapPost("/entry", EntryAsync);
        gate.MapPost("/face", FaceAsync);
        return endpoints;
    }

    private static async Task<IResult> AccessAsync(
        AccessRequest request,
        ICheckInService checkIns,
        IDataProtectionProvider protection,
        CancellationToken cancellationToken)
    {
        if (request.RegistrationId <= 0) return Results.BadRequest(new { message = "Mã đăng ký không hợp lệ." });
        var result = request.Matched
            ? await checkIns.EvaluateGateAccessAsync(request.RegistrationId, true, cancellationToken)
            : await checkIns.RecordGateFailureAsync(request.RegistrationId, request.EventId ?? string.Empty, cancellationToken);
        if (!result.Succeeded)
            return Results.Ok(new { allowOpen = false, result.RequiresStaffAssistance, result.FailedAttempts, result.Message });
        var protector = protection.CreateProtector("FitGym.GateEntry.v1");
        var permit = protector.Protect(JsonSerializer.Serialize(
            new EntryPermit(request.RegistrationId, DateTime.UtcNow.AddMinutes(2))));
        return Results.Ok(new { allowOpen = true, entryPermit = permit });
    }

    /// Door device without its own recogniser: sends one photo, the server identifies the member,
    /// checks the package and records the entry in one step (no physical door is driven).
    private static async Task<IResult> FaceAsync(
        FaceRequest request,
        IFaceService faces,
        ICheckInService checkIns,
        FitGym.Infrastructure.Persistence.FitGymDbContext db,
        CancellationToken cancellationToken)
    {
        var image = FitGym.Api.Features.Member.MemberFaceEndpoints.Decode(request.Image is null ? [] : [request.Image]);
        if (image is not { Count: 1 } || string.IsNullOrWhiteSpace(request.EventId))
            return Results.BadRequest(new { message = "Ảnh hoặc mã sự kiện không hợp lệ." });
        FitGym.Application.Common.OperationResult<FaceMatch> match;
        try
        {
            match = await faces.IdentifyAsync(image[0], cancellationToken);
        }
        catch (FileNotFoundException)
        {
            return FitGym.Api.Features.Member.MemberFaceEndpoints.ModelMissing();
        }
        if (!match.Succeeded) return Results.Ok(new { allowOpen = false, message = match.Error });
        var member = await db.HoiVien.FindAsync([match.Value!.MemberId], cancellationToken);
        var (registrationId, error) = await FitGym.Api.Features.Member.MemberEndpoints.FindUsableRegistrationAsync(db, member!, cancellationToken);
        if (registrationId is null)
            return Results.Ok(new { allowOpen = false, memberName = match.Value.MemberName, message = error });
        var access = await checkIns.EvaluateGateAccessAsync(registrationId.Value, true, cancellationToken);
        if (!access.Succeeded)
            return Results.Ok(new { allowOpen = false, memberName = match.Value.MemberName, message = access.Message });
        var entry = await checkIns.RecordGateEntryAsync(registrationId.Value, request.EventId, cancellationToken);
        return entry.Succeeded
            ? Results.Ok(new { allowOpen = true, memberName = match.Value.MemberName, checkInId = entry.Value })
            : Results.BadRequest(new { message = entry.Error });
    }

    private static async Task<IResult> EntryAsync(
        EntryRequest request,
        ICheckInService checkIns,
        IDataProtectionProvider protection,
        CancellationToken cancellationToken)
    {
        if (request.RegistrationId <= 0 || string.IsNullOrWhiteSpace(request.EntryPermit))
            return Results.BadRequest(new { message = "Thông tin mở cửa không hợp lệ." });
        EntryPermit? permit;
        try
        {
            var protector = protection.CreateProtector("FitGym.GateEntry.v1");
            permit = JsonSerializer.Deserialize<EntryPermit>(protector.Unprotect(request.EntryPermit));
        }
        catch (Exception error) when (error is CryptographicException or JsonException or FormatException)
        {
            return Results.BadRequest(new { message = "Phiên mở cửa không hợp lệ." });
        }
        if (permit is null || permit.RegistrationId != request.RegistrationId || permit.ExpiresUtc < DateTime.UtcNow)
            return Results.BadRequest(new { message = "Phiên mở cửa đã hết hạn hoặc không khớp." });
        var result = await checkIns.RecordGateEntryAsync(request.RegistrationId, request.EventId, cancellationToken);
        return result.Succeeded
            ? Results.Ok(new { checkInId = result.Value })
            : Results.BadRequest(new { message = result.Error });
    }
}
