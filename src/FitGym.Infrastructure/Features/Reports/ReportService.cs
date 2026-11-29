using FitGym.Application.Features.CheckIns;
using FitGym.Application.Features.Equipment;
using FitGym.Application.Features.Registrations;
using FitGym.Application.Features.Reports;
using FitGym.Application.Features.Warehouse;
using FitGym.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;

namespace FitGym.Infrastructure.Features.Reports;

public sealed class ReportService(FitGymDbContext db) : IReportService
{
    public async Task<OperationsReport> GetAsync(DateTime from, DateTime to, string groupBy, int lowStockThreshold, CancellationToken cancellationToken = default)
    {
        var startUtc = from.Date.AddHours(-7);
        var endUtc = to.Date.AddDays(1).AddHours(-7);
        var payments = await (from p in db.ThanhToan.AsNoTracking()
                              join r in db.DangKyGoiTap.AsNoTracking() on p.MaDangKy equals r.MaDangKy
                              join package in db.GoiTap.AsNoTracking() on r.MaGoiTap equals package.MaGoiTap
                              where p.NgayThanhToan >= startUtc && p.NgayThanhToan < endUtc
                              select new { p.MaThanhToan, p.NgayThanhToan, p.PhuongThuc, p.TrangThai, p.SoTien, package.TenGoi, package.ThoiHanThang }).ToListAsync(cancellationToken);
        var paid = payments.Where(x => x.TrangThai == PaymentStatuses.Succeeded).ToList();
        var transactions = paid.Select(x => new ReportTransaction(x.MaThanhToan, x.NgayThanhToan.AddHours(7), x.PhuongThuc, x.TenGoi, x.SoTien)).OrderBy(x => x.LocalDate).ThenBy(x => x.Id).ToList();
        var revenueBuckets = transactions.GroupBy(x => groupBy == "month" ? x.LocalDate.ToString("yyyy-MM") : x.LocalDate.ToString("yyyy-MM-dd"))
            .OrderBy(x => x.Key).Select(x => new ReportBucket(x.Key, x.Count(), x.Sum(y => y.Amount))).ToList();
        var packages = transactions.GroupBy(x => x.Package).OrderBy(x => x.Key)
            .Select(x => new ReportBucket(x.Key, x.Count(), x.Sum(y => y.Amount))).ToList();
        var methods = new[] { PaymentMethods.Cash, PaymentMethods.Qr }.Select(method => new ReportBucket(method,
            transactions.Count(x => x.Method == method), transactions.Where(x => x.Method == method).Sum(x => x.Amount))).ToList();

        var checkIns = await db.LichSuCheckIn.AsNoTracking().Where(x => x.ThoiGianVao >= from.Date && x.ThoiGianVao < to.Date.AddDays(1)).ToListAsync(cancellationToken);
        var successful = checkIns.Where(x => x.TrangThai == CheckInStatuses.Succeeded).ToList();
        var checkInDays = successful.GroupBy(x => x.ThoiGianVao.ToString("yyyy-MM-dd")).OrderBy(x => x.Key)
            .Select(x => new ReportBucket(x.Key, x.Count(), 0)).ToList();
        var checkInMethods = successful.GroupBy(x => x.PhuongThuc).OrderBy(x => x.Key)
            .Select(x => new ReportBucket(x.Key, x.Count(), 0)).ToList();

        // Membership figures (new, renewals, expiring, expired) leave out walk-in day passes.
        var registrations = await db.DangKyGoiTap.AsNoTracking()
            .Where(r => !db.HoiVien.Any(m => m.MaHoiVien == r.MaHoiVien && m.LaHeThong)).ToListAsync(cancellationToken);
        var paidRegistrationIds = await db.ThanhToan.AsNoTracking().Where(x => x.MaDangKy != null && x.TrangThai == PaymentStatuses.Succeeded)
            .Select(x => x.MaDangKy!.Value).Distinct().ToListAsync(cancellationToken);
        var paidSet = paidRegistrationIds.ToHashSet();
        var today = DateTime.UtcNow.AddHours(7).Date;
        var usable = registrations.Where(x => RegistrationValidity.Evaluate(x.TrangThai, x.NgayBatDau, x.NgayKetThuc, paidSet.Contains(x.MaDangKy), today) == RegistrationValidity.Usable).ToList();
        var expired = registrations.Count(x => RegistrationValidity.Evaluate(x.TrangThai, x.NgayBatDau, x.NgayKetThuc, paidSet.Contains(x.MaDangKy), today) == RegistrationValidity.Expired);
        // New/renewal counts are real sales only: not cancelled, and paid.
        var periodRegistrations = registrations.Where(x => x.NgayBatDau.Date >= from.Date && x.NgayBatDau.Date <= to.Date
            && x.TrangThai != RegistrationStatuses.Cancelled && paidSet.Contains(x.MaDangKy)).ToList();

        // Renewal rate over month-based periods that ended in the window.
        var monthPackages = (await db.GoiTap.AsNoTracking().Where(x => x.ThoiHanThang > 0).Select(x => x.MaGoiTap).ToListAsync(cancellationToken)).ToHashSet();
        var sold = registrations.Where(x => x.TrangThai != RegistrationStatuses.Cancelled && paidSet.Contains(x.MaDangKy) && monthPackages.Contains(x.MaGoiTap)).ToList();
        var endedInWindow = sold.Where(x => x.NgayKetThuc.Date >= from.Date && x.NgayKetThuc.Date <= to.Date).ToList();
        var renewedSet = endedInWindow.Where(r => sold.Any(n => n.MaHoiVien == r.MaHoiVien && n.MaDangKy != r.MaDangKy
            && n.NgayBatDau.Date > r.NgayBatDau.Date && n.NgayBatDau.Date <= r.NgayKetThuc.Date.AddDays(7))).ToHashSet();
        var renewedCount = renewedSet.Count;
        // A period still inside its 7-day grace has not been lost yet; count it only once it renewed.
        endedInWindow = endedInWindow.Where(r => renewedSet.Contains(r) || r.NgayKetThuc.Date.AddDays(7) < today).ToList();

        var checkInHours = Enumerable.Range(0, 24).Select(h => new ReportBucket(h.ToString("D2"), successful.Count(x => x.ThoiGianVao.Hour == h), 0)).ToList();

        var stockRows = await (from item in db.HangHoa.AsNoTracking().Where(x => x.TrangThai == GoodsStatuses.Active)
                               join line in db.ChiTietPhieuKho.AsNoTracking() on item.MaHangHoa equals line.MaHangHoa into lines
                               from line in lines.DefaultIfEmpty()
                               join document in db.PhieuNhapXuatKho.AsNoTracking() on line.MaPhieu equals document.MaPhieu into documents
                               from document in documents.DefaultIfEmpty()
                               select new { item.MaHangHoa, Quantity = line == null || document == null || document.TrangThai != DocumentStatuses.Confirmed ? 0 : document.LoaiPhieu == DocumentTypes.Inbound ? line.SoLuong : -line.SoLuong }).ToListAsync(cancellationToken);
        var lowStock = stockRows.GroupBy(x => x.MaHangHoa).Count(x => x.Sum(y => y.Quantity) < lowStockThreshold);
        // Counter sales: paid charges tied to a sale document, in the same Vietnam-day window as package revenue.
        var goodsPayments = await db.ThanhToan.AsNoTracking()
            .Where(p => p.MaPhieuKho != null && p.TrangThai == PaymentStatuses.Succeeded && p.NgayThanhToan >= startUtc && p.NgayThanhToan < endUtc)
            .Select(p => new { SaleId = p.MaPhieuKho!.Value, p.SoTien }).ToListAsync(cancellationToken);
        var saleIds = goodsPayments.Select(x => x.SaleId).ToList();
        var topGoods = (await (from line in db.ChiTietPhieuKho.AsNoTracking()
                               join item in db.HangHoa.AsNoTracking() on line.MaHangHoa equals item.MaHangHoa
                               where saleIds.Contains(line.MaPhieu)
                               select new { item.TenHang, line.SoLuong, Amount = line.SoLuong * line.DonGia }).ToListAsync(cancellationToken))
            .GroupBy(x => x.TenHang).Select(g => new ReportBucket(g.Key, g.Sum(x => x.SoLuong), g.Sum(x => x.Amount)))
            .OrderByDescending(x => x.Count).ThenByDescending(x => x.Amount).Take(5).ToList();
        var maintenanceEquipment = await db.ThietBi.AsNoTracking().CountAsync(x => x.TrangThai == EquipmentStatuses.UnderMaintenance, cancellationToken);
        var retiredEquipment = await db.ThietBi.AsNoTracking().CountAsync(x => x.TrangThai == EquipmentStatuses.Retired, cancellationToken);
        var maintenanceCost = await db.LichSuBaoTri.AsNoTracking().Where(x => x.NgayBaoTri >= from.Date && x.NgayBaoTri < to.Date.AddDays(1))
            .SumAsync(x => (decimal?)x.ChiPhi, cancellationToken) ?? 0m;
        return new OperationsReport(from.Date, to.Date, groupBy, transactions.Count, transactions.Sum(x => x.Amount),
            payments.Count(x => x.PhuongThuc == PaymentMethods.Qr && x.TrangThai == PaymentStatuses.Pending),
            successful.Count, packages, revenueBuckets, methods, checkInDays, checkInMethods,
            checkIns.Count(x => x.TrangThai != CheckInStatuses.Succeeded),
            periodRegistrations.Count(x => x.MaDangKyGoc == null), periodRegistrations.Count(x => x.MaDangKyGoc != null),
            usable.Count(x => x.NgayKetThuc.Date <= today.AddDays(7)), expired, lowStock,
            maintenanceEquipment, retiredEquipment, maintenanceCost, transactions,
            goodsPayments.Sum(x => x.SoTien), goodsPayments.Count, topGoods,
            [
                new ReportBucket("Gói tập", paid.Count(x => x.ThoiHanThang > 0), paid.Where(x => x.ThoiHanThang > 0).Sum(x => x.SoTien)),
                new ReportBucket("Vé ngày", paid.Count(x => x.ThoiHanThang == 0), paid.Where(x => x.ThoiHanThang == 0).Sum(x => x.SoTien)),
                new ReportBucket("Bán hàng", goodsPayments.Count, goodsPayments.Sum(x => x.SoTien))
            ],
            checkInHours, endedInWindow.Count, renewedCount,
            endedInWindow.Count == 0 ? null : Math.Round((decimal)renewedCount / endedInWindow.Count, 4));
    }
}
