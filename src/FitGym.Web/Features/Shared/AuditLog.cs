using System.Security.Claims;
using FitGym.Application.Models;
using FitGym.Infrastructure.Persistence;

namespace FitGym.Web.Features.Shared;

/// <summary>Writes one audit line after a money or account action succeeded.</summary>
public static class AuditTrail
{
    // shortcut: written after the action's own transaction commits, not inside it; a crash between the two
    // loses one log line (never money). Move into the services' transactions if the log must be complete.
    public static async Task WriteAsync(FitGymDbContext db, ClaimsPrincipal user, string action, string target, int? targetId, string? detail = null, CancellationToken cancellationToken = default)
    {
        db.NhatKyThaoTac.Add(new NhatKyThaoTac
        {
            MaTaiKhoan = int.TryParse(user.FindFirstValue(ClaimTypes.NameIdentifier), out var id) ? id : null,
            TenDangNhap = user.Identity?.Name ?? "",
            ThoiGian = DateTime.UtcNow,
            HanhDong = action,
            DoiTuong = target,
            MaDoiTuong = targetId,
            ChiTiet = detail is { Length: > 1000 } ? detail[..1000] : detail
        });
        // The action already committed; finish the log line even if the client has gone away.
        await db.SaveChangesAsync(CancellationToken.None);
    }
}
