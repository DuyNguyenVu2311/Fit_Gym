using FitGym.Application.Common;

namespace FitGym.Application.Features.Promotions;

public static class PromotionStatuses
{
    public const string Active = "HoatDong";
    public const string Stopped = "DaDung";
}

/// <summary>% off one month-based package between two days (inclusive).</summary>
public sealed record PromotionRequest(string TenKhuyenMai, int MaGoiTap, int PhanTramGiam, DateTime NgayBatDau, DateTime NgayKetThuc);

public sealed record PromotionSummary(int MaKhuyenMai, string TenKhuyenMai, int MaGoiTap, string TenGoi, int PhanTramGiam, DateTime NgayBatDau, DateTime NgayKetThuc, string TrangThai);

/// <summary>Price after the best promotion active on a day; PromotionId/Name are null when none applies.</summary>
public sealed record PromotionPrice(decimal Original, decimal Price, int? PromotionId, string? PromotionName, int Percent);

public interface IPromotionService
{
    Task<IReadOnlyList<PromotionSummary>> ListAsync(CancellationToken cancellationToken = default);
    Task<OperationResult<int>> CreateAsync(PromotionRequest request, CancellationToken cancellationToken = default);
    Task<OperationResult> StopAsync(int id, CancellationToken cancellationToken = default);
}
