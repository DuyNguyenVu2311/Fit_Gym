using FitGym.Application.Common;
using FitGym.Application.Features.Packages;
using FitGym.Application.Models;
using FitGym.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;

namespace FitGym.Infrastructure.Features.Packages;

public sealed class PackageService(FitGymDbContext dbContext) : IPackageService
{
    public async Task<IReadOnlyList<PackageSummary>> SearchAsync(
        string? search,
        string? status,
        CancellationToken cancellationToken = default)
    {
        var query = dbContext.GoiTap.AsNoTracking();
        if (!string.IsNullOrWhiteSpace(search))
        {
            var term = search.Trim();
            query = query.Where(x => x.TenGoi.Contains(term));
        }

        if (PackageStatuses.All.Contains(status, StringComparer.Ordinal))
            query = query.Where(x => x.TrangThai == status);

        return await query
            .OrderBy(x => x.TenGoi)
            .Select(x => new PackageSummary(x.MaGoiTap, x.TenGoi, x.ThoiHanThang, x.GiaTien, x.TrangThai))
            .ToListAsync(cancellationToken);
    }

    public async Task<PackageDetail?> GetAsync(int id, CancellationToken cancellationToken = default)
    {
        var package = await dbContext.GoiTap.AsNoTracking()
            .Where(x => x.MaGoiTap == id)
            .Select(x => new PackageDetail(
                x.MaGoiTap, x.TenGoi, x.ThoiHanThang, x.GiaTien,
                x.MoTa, x.TrangThai, false))
            .SingleOrDefaultAsync(cancellationToken);
        if (package is null) return null;

        var isUsed = await dbContext.DangKyGoiTap.AnyAsync(x => x.MaGoiTap == id, cancellationToken);
        return package with { DaDuocSuDung = isUsed };
    }

    public async Task<OperationResult<int>> CreateAsync(
        PackageCreateRequest request,
        CancellationToken cancellationToken = default)
    {
        var validationError = Validate(request.TenGoi, request.ThoiHanThang, request.GiaTien);
        if (validationError is not null) return OperationResult<int>.Failure(validationError);

        var name = request.TenGoi.Trim();
        if (await dbContext.GoiTap.AnyAsync(x => x.TenGoi == name, cancellationToken))
            return OperationResult<int>.Failure("Tên gói tập đã tồn tại.");

        var package = new GoiTap
        {
            TenGoi = name,
            ThoiHanThang = request.ThoiHanThang,
            GiaTien = request.GiaTien,
            MoTa = NormalizeOptional(request.MoTa),
            TrangThai = PackageStatuses.Active
        };
        dbContext.GoiTap.Add(package);
        await dbContext.SaveChangesAsync(cancellationToken);
        return OperationResult<int>.Success(package.MaGoiTap);
    }

    public async Task<OperationResult> UpdateAsync(
        PackageUpdateRequest request,
        CancellationToken cancellationToken = default)
    {
        if (!PackageStatuses.All.Contains(request.TrangThai, StringComparer.Ordinal))
            return OperationResult.Failure("Trạng thái gói tập không hợp lệ.");
        var package = await dbContext.GoiTap.SingleOrDefaultAsync(x => x.MaGoiTap == request.MaGoiTap, cancellationToken);
        if (package is null) return OperationResult.Failure("Không tìm thấy gói tập.");
        // The day pass keeps its 0 months / 1 day duration; only name, price, note and status are editable.
        var dayPass = package.ThoiHanThang == 0 && package.ThoiHanNgay > 0;
        // A package someone already bought keeps its duration; changing it would rewrite what was sold.
        var sold = !dayPass && await dbContext.DangKyGoiTap.AnyAsync(x => x.MaGoiTap == package.MaGoiTap, cancellationToken);
        // Older packages outside 1/3/12 months (e.g. 6) also keep theirs: no silent rewrite, price still editable.
        var keepDuration = dayPass || sold || !AllowedMonths.Contains(package.ThoiHanThang);
        var validationError = Validate(request.TenGoi, keepDuration ? null : request.ThoiHanThang, request.GiaTien);
        if (validationError is not null) return OperationResult.Failure(validationError);

        var name = request.TenGoi.Trim();
        if (await dbContext.GoiTap.AnyAsync(
                x => x.TenGoi == name && x.MaGoiTap != request.MaGoiTap,
                cancellationToken))
            return OperationResult.Failure("Tên gói tập đã tồn tại.");

        package.TenGoi = name;
        if (!keepDuration) package.ThoiHanThang = request.ThoiHanThang;
        package.GiaTien = request.GiaTien;
        package.MoTa = NormalizeOptional(request.MoTa);
        package.TrangThai = request.TrangThai;
        await dbContext.SaveChangesAsync(cancellationToken);
        return OperationResult.Success();
    }

    public async Task<OperationResult> SetStatusAsync(
        int id,
        string status,
        CancellationToken cancellationToken = default)
    {
        if (!PackageStatuses.All.Contains(status, StringComparer.Ordinal))
            return OperationResult.Failure("Trạng thái gói tập không hợp lệ.");
        var package = await dbContext.GoiTap.SingleOrDefaultAsync(x => x.MaGoiTap == id, cancellationToken);
        if (package is null) return OperationResult.Failure("Không tìm thấy gói tập.");

        package.TrangThai = status;
        await dbContext.SaveChangesAsync(cancellationToken);
        return OperationResult.Success();
    }

    /// <summary>The fixed package kinds (plus the walk-in day pass, which is edited separately).</summary>
    public static readonly int[] AllowedMonths = [1, 3, 12];

    private static string? Validate(string name, int? ThoiHanThang, decimal GiaTien)
    {
        if (string.IsNullOrWhiteSpace(name)) return "Vui lòng nhập tên gói tập.";
        if (ThoiHanThang is int months && !AllowedMonths.Contains(months)) return "Gói tập chỉ có thời hạn 1, 3 hoặc 12 tháng.";
        if (GiaTien < 0) return "Giá tiền không thể âm.";
        return null;
    }

    private static string? NormalizeOptional(string? value) =>
        string.IsNullOrWhiteSpace(value) ? null : value.Trim();
}

