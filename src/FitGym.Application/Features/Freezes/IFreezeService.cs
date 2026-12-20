using FitGym.Application.Common;

namespace FitGym.Application.Features.Freezes;

public static class FreezeStatuses
{
    public const string Pending = "ChoDuyet";
    public const string Approved = "DaDuyet";
    public const string Rejected = "TuChoi";
}

public sealed record FreezeSummary(int MaBaoLuu, int MaDangKy, int MaHoiVien, string HoTen, string TenGoi, DateTime NgayBatDau, int SoNgay,
    string? LyDo, string TrangThai, string NguoiTao, DateTime NgayTao);

public interface IFreezeService
{
    /// <summary>Most days a package of this length may be frozen: 1 year 30, 3 months 7, shorter 0.</summary>
    static int MaxDays(int months) => months >= 12 ? 30 : months >= 3 ? 7 : 0;

    Task<OperationResult<int>> RequestAsync(int registrationId, DateTime start, int days, string? reason, int employeeId, CancellationToken cancellationToken = default);
    Task<OperationResult<int>> RequestMemberAsync(int registrationId, int memberId, DateTime start, int days, string? reason, CancellationToken cancellationToken = default);
    Task<OperationResult> ApproveAsync(int freezeId, int employeeId, CancellationToken cancellationToken = default);
    Task<OperationResult> RejectAsync(int freezeId, int employeeId, CancellationToken cancellationToken = default);
    Task<IReadOnlyList<FreezeSummary>> ListAsync(string? status, CancellationToken cancellationToken = default);
}
