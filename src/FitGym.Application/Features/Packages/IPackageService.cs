using FitGym.Application.Common;

namespace FitGym.Application.Features.Packages;

public static class PackageStatuses
{
    public const string Active = "HoatDong";
    public const string Inactive = "NgungHoatDong";
    public static readonly string[] All = [Active, Inactive];
}

public sealed record PackageSummary(
    int MaGoiTap,
    string TenGoi,
    int ThoiHanThang,
    decimal GiaTien,
    string TrangThai);

public sealed record PackageDetail(
    int MaGoiTap,
    string TenGoi,
    int ThoiHanThang,
    decimal GiaTien,
    string? MoTa,
    string TrangThai,
    bool DaDuocSuDung);

public sealed record PackageCreateRequest(
    string TenGoi,
    int ThoiHanThang,
    decimal GiaTien,
    string? MoTa);

public sealed record PackageUpdateRequest(
    int MaGoiTap,
    string TenGoi,
    int ThoiHanThang,
    decimal GiaTien,
    string? MoTa,
    string TrangThai);

public interface IPackageService
{
    Task<IReadOnlyList<PackageSummary>> SearchAsync(string? search, string? status, CancellationToken cancellationToken = default);
    Task<PackageDetail?> GetAsync(int id, CancellationToken cancellationToken = default);
    Task<OperationResult<int>> CreateAsync(PackageCreateRequest request, CancellationToken cancellationToken = default);
    Task<OperationResult> UpdateAsync(PackageUpdateRequest request, CancellationToken cancellationToken = default);
    Task<OperationResult> SetStatusAsync(int id, string status, CancellationToken cancellationToken = default);
}
