using FitGym.Application.Common;
using FitGym.Application.Features.Promotions;
using FitGym.Application.Models;
using FitGym.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;

namespace FitGym.Infrastructure.Features.Promotions;

public sealed class PromotionService(FitGymDbContext dbContext) : IPromotionService
{
    public async Task<IReadOnlyList<PromotionSummary>> ListAsync(CancellationToken cancellationToken = default) =>
        await (from k in dbContext.KhuyenMai.AsNoTracking()
               join g in dbContext.GoiTap.AsNoTracking() on k.MaGoiTap equals g.MaGoiTap
               orderby k.NgayKetThuc descending, k.MaKhuyenMai descending
               select new PromotionSummary(k.MaKhuyenMai, k.TenKhuyenMai, k.MaGoiTap, g.TenGoi, k.PhanTramGiam, k.NgayBatDau, k.NgayKetThuc, k.TrangThai))
            .ToListAsync(cancellationToken);

    public async Task<OperationResult<int>> CreateAsync(PromotionRequest request, CancellationToken cancellationToken = default)
    {
        if (string.IsNullOrWhiteSpace(request.TenKhuyenMai)) return OperationResult<int>.Failure("Vui lòng nhập tên khuyến mãi.");
        if (request.TenKhuyenMai.Trim().Length > 200) return OperationResult<int>.Failure("Tên khuyến mãi tối đa 200 ký tự.");
        if (request.PhanTramGiam is < 1 or > 100) return OperationResult<int>.Failure("Mức giảm phải từ 1 đến 100%.");
        if (request.NgayBatDau == default || request.NgayKetThuc.Date < request.NgayBatDau.Date)
            return OperationResult<int>.Failure("Ngày kết thúc không được trước ngày bắt đầu.");
        // Promotions apply to month-based packages only; the walk-in day pass keeps its fixed price.
        var package = await dbContext.GoiTap.AsNoTracking().SingleOrDefaultAsync(x => x.MaGoiTap == request.MaGoiTap, cancellationToken);
        if (package is null || package.ThoiHanThang <= 0) return OperationResult<int>.Failure("Chỉ áp khuyến mãi cho gói tháng (không áp cho vé ngày).");
        var promotion = new KhuyenMai
        {
            TenKhuyenMai = request.TenKhuyenMai.Trim(), MaGoiTap = request.MaGoiTap, PhanTramGiam = request.PhanTramGiam,
            NgayBatDau = request.NgayBatDau.Date, NgayKetThuc = request.NgayKetThuc.Date, TrangThai = PromotionStatuses.Active
        };
        dbContext.KhuyenMai.Add(promotion);
        await dbContext.SaveChangesAsync(cancellationToken);
        return OperationResult<int>.Success(promotion.MaKhuyenMai);
    }

    public async Task<OperationResult> StopAsync(int id, CancellationToken cancellationToken = default)
    {
        var updated = await dbContext.KhuyenMai.Where(x => x.MaKhuyenMai == id && x.TrangThai == PromotionStatuses.Active)
            .ExecuteUpdateAsync(set => set.SetProperty(x => x.TrangThai, PromotionStatuses.Stopped), cancellationToken);
        return updated == 1 ? OperationResult.Success() : OperationResult.Failure("Khuyến mãi không tồn tại hoặc đã dừng.");
    }

    /// <summary>
    /// The one place a package price is discounted (web register, renew, desk quote, app quote and online renew all call it).
    /// Best active promotion on <paramref name="day"/> wins; rounded to whole đồng.
    /// </summary>
    public static async Task<PromotionPrice> PriceAsync(FitGymDbContext db, GoiTap package, DateTime day, CancellationToken cancellationToken)
    {
        var date = day.Date;
        var best = package.ThoiHanThang <= 0 ? null : await db.KhuyenMai.AsNoTracking()
            .Where(x => x.MaGoiTap == package.MaGoiTap && x.TrangThai == PromotionStatuses.Active && x.NgayBatDau <= date && x.NgayKetThuc >= date)
            .OrderByDescending(x => x.PhanTramGiam).ThenBy(x => x.MaKhuyenMai)
            .FirstOrDefaultAsync(cancellationToken);
        if (best is null) return new PromotionPrice(package.GiaTien, package.GiaTien, null, null, 0);
        var price = Math.Round(package.GiaTien * (100 - best.PhanTramGiam) / 100m, 0, MidpointRounding.AwayFromZero);
        return new PromotionPrice(package.GiaTien, price, best.MaKhuyenMai, best.TenKhuyenMai, best.PhanTramGiam);
    }
}
