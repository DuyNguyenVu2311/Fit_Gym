using System.Data;
using FitGym.Application.Common;
using FitGym.Application.Features.Registrations;
using FitGym.Application.Features.Warehouse;
using FitGym.Application.Models;
using FitGym.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;

namespace FitGym.Infrastructure.Features.Warehouse;

public sealed class WarehouseService(FitGymDbContext dbContext) : IWarehouseService
{
    public async Task<IReadOnlyList<GoodsSummary>> SearchGoodsAsync(
        string? search,
        string? status,
        CancellationToken cancellationToken = default)
    {
        var query = dbContext.HangHoa.AsNoTracking();
        if (!string.IsNullOrWhiteSpace(search))
        {
            var term = search.Trim();
            query = query.Where(x => x.TenHang.Contains(term));
        }
        if (GoodsStatuses.All.Contains(status, StringComparer.Ordinal))
            query = query.Where(x => x.TrangThai == status);

        var goods = await query.OrderBy(x => x.TenHang).ToListAsync(cancellationToken);
        var stock = await StockAsync(goods.Select(x => x.MaHangHoa).ToList(), cancellationToken);
        return goods.Select(item => new GoodsSummary(
            item.MaHangHoa, item.TenHang, item.DonViTinh, item.GiaBan, item.TrangThai,
            stock.GetValueOrDefault(item.MaHangHoa))).ToList();
    }

    public async Task<GoodsDetail?> GetGoodsAsync(int id, CancellationToken cancellationToken = default)
    {
        var goods = await dbContext.HangHoa.AsNoTracking()
            .SingleOrDefaultAsync(x => x.MaHangHoa == id, cancellationToken);
        if (goods is null) return null;
        var isUsed = await dbContext.ChiTietPhieuKho.AsNoTracking()
            .AnyAsync(x => x.MaHangHoa == id, cancellationToken);
        return new GoodsDetail(
            goods.MaHangHoa, goods.TenHang, goods.DonViTinh, goods.GiaBan,
            goods.TrangThai, (await StockAsync([id], cancellationToken)).GetValueOrDefault(id), isUsed);
    }

    public async Task<OperationResult<int>> CreateGoodsAsync(
        GoodsCreateRequest request,
        CancellationToken cancellationToken = default)
    {
        var error = ValidateGoods(request.TenHang, request.DonViTinh, request.GiaBan);
        if (error is not null) return OperationResult<int>.Failure(error);
        var name = request.TenHang.Trim();
        if (await dbContext.HangHoa.AnyAsync(x => x.TenHang == name, cancellationToken))
            return OperationResult<int>.Failure("Tên hàng hóa đã tồn tại.");
        var goods = new HangHoa
        {
            TenHang = name,
            DonViTinh = request.DonViTinh.Trim(),
            GiaBan = request.GiaBan,
            TrangThai = GoodsStatuses.Active
        };
        dbContext.HangHoa.Add(goods);
        await dbContext.SaveChangesAsync(cancellationToken);
        return OperationResult<int>.Success(goods.MaHangHoa);
    }

    public async Task<OperationResult> UpdateGoodsAsync(
        GoodsUpdateRequest request,
        CancellationToken cancellationToken = default)
    {
        var error = ValidateGoods(request.TenHang, request.DonViTinh, request.GiaBan);
        if (error is not null) return OperationResult.Failure(error);
        if (!GoodsStatuses.All.Contains(request.TrangThai, StringComparer.Ordinal))
            return OperationResult.Failure("Trạng thái hàng hóa không hợp lệ.");
        var goods = await dbContext.HangHoa.SingleOrDefaultAsync(x => x.MaHangHoa == request.MaHangHoa, cancellationToken);
        if (goods is null) return OperationResult.Failure("Không tìm thấy hàng hóa.");
        var name = request.TenHang.Trim();
        if (await dbContext.HangHoa.AnyAsync(
                x => x.TenHang == name && x.MaHangHoa != request.MaHangHoa,
                cancellationToken))
            return OperationResult.Failure("Tên hàng hóa đã tồn tại.");
        goods.TenHang = name;
        goods.DonViTinh = request.DonViTinh.Trim();
        goods.GiaBan = request.GiaBan;
        goods.TrangThai = request.TrangThai;
        await dbContext.SaveChangesAsync(cancellationToken);
        return OperationResult.Success();
    }

    public async Task<IReadOnlyList<WarehouseStockItem>> GetStockAsync(CancellationToken cancellationToken = default)
    {
        var goods = await SearchGoodsAsync(null, null, cancellationToken);
        return goods.Select(x => new WarehouseStockItem(x.MaHangHoa, x.TenHang, x.DonViTinh, x.TonKho)).ToList();
    }

    public async Task<IReadOnlyList<WarehouseDocumentSummary>> ListDocumentsAsync(
        string? type,
        string? status,
        CancellationToken cancellationToken = default)
    {
        // Sales are listed on the sales page; this list is receipts and manual issues.
        var query = dbContext.PhieuNhapXuatKho.AsNoTracking().Where(x => x.LoaiPhieu != DocumentTypes.Sale);
        if (DocumentTypes.All.Contains(type, StringComparer.Ordinal))
            query = query.Where(x => x.LoaiPhieu == type);
        if (status is DocumentStatuses.Draft or DocumentStatuses.Confirmed)
            query = query.Where(x => x.TrangThai == status);

        return await query.OrderByDescending(x => x.MaPhieu)
            .Select(x => new WarehouseDocumentSummary(
                x.MaPhieu,
                x.LoaiPhieu,
                x.NgayLap,
                x.TrangThai,
                x.GhiChu,
                dbContext.ChiTietPhieuKho.Count(line => line.MaPhieu == x.MaPhieu),
                dbContext.ChiTietPhieuKho
                    .Where(line => line.MaPhieu == x.MaPhieu)
                    .Sum(line => (decimal?)(line.SoLuong * line.DonGia)) ?? 0))
            .ToListAsync(cancellationToken);
    }

    public async Task<WarehouseDocumentDetail?> GetDocumentAsync(int id, CancellationToken cancellationToken = default)
    {
        var document = await dbContext.PhieuNhapXuatKho.AsNoTracking()
            .SingleOrDefaultAsync(x => x.MaPhieu == id, cancellationToken);
        if (document is null) return null;
        var lines = await (
            from line in dbContext.ChiTietPhieuKho.AsNoTracking()
            join goods in dbContext.HangHoa.AsNoTracking() on line.MaHangHoa equals goods.MaHangHoa
            where line.MaPhieu == id
            orderby goods.TenHang
            select new WarehouseDocumentLine(
                line.MaChiTiet, line.MaHangHoa, goods.TenHang, goods.DonViTinh,
                line.SoLuong, line.DonGia, line.SoLuong * line.DonGia))
            .ToListAsync(cancellationToken);
        return new WarehouseDocumentDetail(
            document.MaPhieu, document.MaNhanVien, document.LoaiPhieu,
            document.NgayLap, document.TrangThai, document.NgayXacNhan,
            document.MaNguoiXacNhan, document.GhiChu, lines,
            lines.Sum(x => x.ThanhTien));
    }

    private const int MaxQuantity = 999;
    private const string SaleKeyPrefix = "BH-";

    public async Task<OperationResult<int>> RecordStockMoveAsync(StockMoveRequest request, CancellationToken cancellationToken = default)
    {
        if (!DocumentTypes.All.Contains(request.LoaiPhieu, StringComparer.Ordinal))
            return OperationResult<int>.Failure("Loại phiếu không hợp lệ.");
        var note = NormalizeOptional(request.GhiChu);
        if (request.LoaiPhieu == DocumentTypes.Outbound && note is null)
            return OperationResult<int>.Failure("Phiếu xuất cần ghi lý do (hàng hỏng, hết hạn, dùng nội bộ…).");
        if (note?.Length > 500) return OperationResult<int>.Failure("Ghi chú tối đa 500 ký tự.");
        var lines = Merge(request.Lines, out var lineError);
        if (lineError is not null) return OperationResult<int>.Failure(lineError);
        if (!await IsActiveEmployeeAsync(request.MaNhanVien, cancellationToken))
            return OperationResult<int>.Failure("Nhân viên lập phiếu không hợp lệ.");

        await using var transaction = await BeginStockWriteAsync(cancellationToken);
        var goods = await ActiveGoodsAsync(lines.Keys, cancellationToken);
        if (goods.Count != lines.Count) return OperationResult<int>.Failure("Hàng hóa không tồn tại hoặc đã ngừng kinh doanh.");
        if (request.LoaiPhieu == DocumentTypes.Outbound)
        {
            var shortage = await ShortageAsync(lines, goods, cancellationToken);
            if (shortage is not null) return OperationResult<int>.Failure(shortage);
        }
        var now = DateTime.Now;
        var document = new PhieuNhapXuatKho
        {
            MaNhanVien = request.MaNhanVien, LoaiPhieu = request.LoaiPhieu, NgayLap = now, GhiChu = note,
            TrangThai = DocumentStatuses.Confirmed, NgayXacNhan = now, MaNguoiXacNhan = request.MaNhanVien
        };
        dbContext.PhieuNhapXuatKho.Add(document);
        await dbContext.SaveChangesAsync(cancellationToken);
        AddLines(document.MaPhieu, lines, goods);
        await dbContext.SaveChangesAsync(cancellationToken);
        await transaction.CommitAsync(cancellationToken);
        return OperationResult<int>.Success(document.MaPhieu);
    }

    public async Task<OperationResult<int>> CreateSaleAsync(SaleRequest request, CancellationToken cancellationToken = default)
    {
        if (!PaymentMethods.All.Contains(request.PhuongThuc, StringComparer.Ordinal))
            return OperationResult<int>.Failure("Phương thức thanh toán không hợp lệ.");
        if (string.IsNullOrWhiteSpace(request.RequestKey) || request.RequestKey.Length > 60 || !request.RequestKey.All(c => char.IsAsciiLetterOrDigit(c) || c == '-'))
            return OperationResult<int>.Failure("Mã yêu cầu không hợp lệ. Vui lòng tải lại trang.");
        var lines = Merge(request.Lines, out var lineError);
        if (lineError is not null) return OperationResult<int>.Failure(lineError);
        if (!await IsActiveEmployeeAsync(request.MaNhanVien, cancellationToken))
            return OperationResult<int>.Failure("Tài khoản chưa liên kết nhân viên đang hoạt động.");
        var requestCode = SaleKeyPrefix + request.RequestKey;

        await using var transaction = await BeginStockWriteAsync(cancellationToken);
        // A double click or a resent form reuses the key: return the sale already made, but only if it is
        // the same order. A stale form (Back button) with another cart must not be mapped to the old sale.
        var existing = await dbContext.ThanhToan.AsNoTracking()
            .Where(x => x.MaYeuCau == requestCode).Select(x => new { x.MaPhieuKho, x.PhuongThuc }).SingleOrDefaultAsync(cancellationToken);
        if (existing is not null)
        {
            var saleId = existing.MaPhieuKho ?? 0;
            var sold = await dbContext.ChiTietPhieuKho.AsNoTracking().Where(x => x.MaPhieu == saleId)
                .ToDictionaryAsync(x => x.MaHangHoa, x => x.SoLuong, cancellationToken);
            var same = existing.MaPhieuKho.HasValue && existing.PhuongThuc == request.PhuongThuc
                && sold.Count == lines.Count && lines.All(x => sold.GetValueOrDefault(x.Key) == x.Value);
            return same
                ? OperationResult<int>.Success(saleId)
                : OperationResult<int>.Failure("Đơn này đã được gửi trước đó. Vui lòng tải lại trang Bán hàng rồi lập đơn mới.");
        }

        var goods = await ActiveGoodsAsync(lines.Keys, cancellationToken);
        if (goods.Count != lines.Count) return OperationResult<int>.Failure("Có mặt hàng đã ngừng bán. Vui lòng tải lại trang.");
        var shortage = await ShortageAsync(lines, goods, cancellationToken);
        if (shortage is not null) return OperationResult<int>.Failure(shortage);

        var cash = request.PhuongThuc == PaymentMethods.Cash;
        var now = DateTime.Now;
        var document = new PhieuNhapXuatKho
        {
            MaNhanVien = request.MaNhanVien, LoaiPhieu = DocumentTypes.Sale, NgayLap = now,
            TrangThai = cash ? DocumentStatuses.Confirmed : DocumentStatuses.PendingPayment,
            NgayXacNhan = cash ? now : null, MaNguoiXacNhan = cash ? request.MaNhanVien : null
        };
        dbContext.PhieuNhapXuatKho.Add(document);
        await dbContext.SaveChangesAsync(cancellationToken);
        AddLines(document.MaPhieu, lines, goods);
        dbContext.ThanhToan.Add(new ThanhToan
        {
            MaPhieuKho = document.MaPhieu, MaNhanVien = request.MaNhanVien,
            SoTien = lines.Sum(x => x.Value * goods[x.Key].GiaBan),
            NgayThanhToan = DateTime.UtcNow, PhuongThuc = request.PhuongThuc,
            TrangThai = cash ? PaymentStatuses.Succeeded : PaymentStatuses.Pending, MaYeuCau = requestCode
        });
        await dbContext.SaveChangesAsync(cancellationToken);
        await transaction.CommitAsync(cancellationToken);
        return OperationResult<int>.Success(document.MaPhieu);
    }

    public async Task<OperationResult> ConfirmSalePaymentAsync(int saleId, int employeeId, CancellationToken cancellationToken = default)
    {
        if (!await IsActiveEmployeeAsync(employeeId, cancellationToken))
            return OperationResult.Failure("Tài khoản chưa liên kết nhân viên đang hoạt động.");
        await using var transaction = await BeginStockWriteAsync(cancellationToken);
        var document = await dbContext.PhieuNhapXuatKho.SingleOrDefaultAsync(x => x.MaPhieu == saleId && x.LoaiPhieu == DocumentTypes.Sale, cancellationToken);
        if (document is null) return OperationResult.Failure("Không tìm thấy đơn bán.");
        if (document.TrangThai != DocumentStatuses.PendingPayment) return OperationResult.Failure("Đơn bán này không còn chờ xác nhận.");
        var payment = await dbContext.ThanhToan.SingleAsync(x => x.MaPhieuKho == saleId, cancellationToken);
        if (payment.PhuongThuc != PaymentMethods.Qr || payment.TrangThai != PaymentStatuses.Pending)
            return OperationResult.Failure("Đơn bán này không còn chờ xác nhận.");

        // Goods may have sold out between showing the QR and the customer paying.
        var lines = await dbContext.ChiTietPhieuKho.AsNoTracking().Where(x => x.MaPhieu == saleId)
            .ToDictionaryAsync(x => x.MaHangHoa, x => x.SoLuong, cancellationToken);
        var goods = await dbContext.HangHoa.AsNoTracking().Where(x => lines.Keys.Contains(x.MaHangHoa)).ToDictionaryAsync(x => x.MaHangHoa, cancellationToken);
        var shortage = await ShortageAsync(lines, goods, cancellationToken);
        if (shortage is not null) return OperationResult.Failure(shortage + " Hãy hủy đơn hoặc nhập thêm hàng trước khi xác nhận.");

        var now = DateTime.Now;
        document.TrangThai = DocumentStatuses.Confirmed;
        document.NgayXacNhan = now;
        document.MaNguoiXacNhan = employeeId;
        payment.TrangThai = PaymentStatuses.Succeeded;
        payment.NgayThanhToan = DateTime.UtcNow;
        payment.MaNhanVien = employeeId; // the money is in the till of whoever confirmed it; the slip keeps the seller
        await dbContext.SaveChangesAsync(cancellationToken);
        await transaction.CommitAsync(cancellationToken);
        return OperationResult.Success();
    }

    public async Task<OperationResult> CancelSaleAsync(int saleId, CancellationToken cancellationToken = default)
    {
        await using var transaction = await BeginStockWriteAsync(cancellationToken);
        var document = await dbContext.PhieuNhapXuatKho.SingleOrDefaultAsync(x => x.MaPhieu == saleId && x.LoaiPhieu == DocumentTypes.Sale, cancellationToken);
        if (document is null) return OperationResult.Failure("Không tìm thấy đơn bán.");
        if (document.TrangThai != DocumentStatuses.PendingPayment) return OperationResult.Failure("Chỉ hủy được đơn QR chưa thu tiền.");
        document.TrangThai = DocumentStatuses.Cancelled;
        await dbContext.ThanhToan.Where(x => x.MaPhieuKho == saleId && x.TrangThai == PaymentStatuses.Pending)
            .ExecuteUpdateAsync(set => set.SetProperty(x => x.TrangThai, PaymentStatuses.Failed), cancellationToken);
        await dbContext.SaveChangesAsync(cancellationToken);
        await transaction.CommitAsync(cancellationToken);
        return OperationResult.Success();
    }

    public async Task<IReadOnlyList<SaleSummary>> ListSalesAsync(DateTime from, DateTime to, CancellationToken cancellationToken = default)
    {
        // NgayLap is server local time (the gym's time zone), like check-ins.
        var start = from.Date;
        var end = to.Date.AddDays(1);
        // Ordered in memory: EF cannot order after projecting into the record; a day's sales are few.
        return (await Sales(d => d.NgayLap >= start && d.NgayLap < end).ToListAsync(cancellationToken))
            .OrderByDescending(x => x.NgayLap).ThenByDescending(x => x.MaPhieu).ToList();
    }

    public async Task<IReadOnlyList<SaleSummary>> ListPendingSalesAsync(CancellationToken cancellationToken = default) =>
        (await Sales(d => d.TrangThai == DocumentStatuses.PendingPayment).ToListAsync(cancellationToken))
            .OrderBy(x => x.NgayLap).ToList();

    private IQueryable<SaleSummary> Sales(System.Linq.Expressions.Expression<Func<PhieuNhapXuatKho, bool>> filter) =>
        from d in dbContext.PhieuNhapXuatKho.AsNoTracking().Where(x => x.LoaiPhieu == DocumentTypes.Sale).Where(filter)
        join p in dbContext.ThanhToan.AsNoTracking() on (int?)d.MaPhieu equals p.MaPhieuKho
        join e in dbContext.NhanVien.AsNoTracking() on d.MaNhanVien equals e.MaNhanVien
        select new SaleSummary(d.MaPhieu, d.NgayLap,
            dbContext.ChiTietPhieuKho.Where(l => l.MaPhieu == d.MaPhieu).Sum(l => (int?)l.SoLuong) ?? 0,
            p.SoTien, p.PhuongThuc, d.TrangThai, e.HoTen);

    public async Task<SaleDetail?> GetSaleAsync(int id, CancellationToken cancellationToken = default)
    {
        var head = await (
            from d in dbContext.PhieuNhapXuatKho.AsNoTracking()
            join p in dbContext.ThanhToan.AsNoTracking() on (int?)d.MaPhieu equals p.MaPhieuKho
            join e in dbContext.NhanVien.AsNoTracking() on d.MaNhanVien equals e.MaNhanVien
            where d.MaPhieu == id && d.LoaiPhieu == DocumentTypes.Sale
            select new { d.MaPhieu, d.NgayLap, d.TrangThai, e.HoTen, p.MaThanhToan, p.SoTien, p.PhuongThuc, PaymentStatus = p.TrangThai, p.MaYeuCau })
            .SingleOrDefaultAsync(cancellationToken);
        if (head is null) return null;
        var detail = await GetDocumentAsync(id, cancellationToken);
        return new SaleDetail(head.MaPhieu, head.NgayLap, head.TrangThai, head.HoTen, detail!.Lines, head.SoTien,
            head.MaThanhToan, head.PhuongThuc, head.PaymentStatus, head.MaYeuCau);
    }

    // Every stock write takes one app lock inside a serializable transaction: two desks selling the
    // last units queue up instead of both passing the stock check (or deadlocking on range locks).
    private async Task<Microsoft.EntityFrameworkCore.Storage.IDbContextTransaction> BeginStockWriteAsync(CancellationToken cancellationToken)
    {
        var transaction = await dbContext.Database.BeginTransactionAsync(IsolationLevel.Serializable, cancellationToken);
        await dbContext.Database.ExecuteSqlRawAsync(
            "EXEC sp_getapplock @Resource = 'FitGym.Stock', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 15000",
            cancellationToken);
        return transaction;
    }

    private static Dictionary<int, int> Merge(IReadOnlyList<SaleLine>? lines, out string? error)
    {
        error = null;
        if (lines is null || lines.Count == 0) { error = "Chưa có mặt hàng nào."; return []; }
        if (lines.Any(x => x.SoLuong <= 0)) { error = "Số lượng phải lớn hơn 0."; return []; }
        var merged = lines.GroupBy(x => x.MaHangHoa).ToDictionary(g => g.Key, g => g.Sum(x => x.SoLuong));
        if (merged.Values.Any(x => x > MaxQuantity)) { error = $"Mỗi mặt hàng tối đa {MaxQuantity}."; return []; }
        return merged;
    }

    private Task<Dictionary<int, HangHoa>> ActiveGoodsAsync(IEnumerable<int> ids, CancellationToken cancellationToken)
    {
        var list = ids.ToList();
        return dbContext.HangHoa.AsNoTracking()
            .Where(x => list.Contains(x.MaHangHoa) && x.TrangThai == GoodsStatuses.Active)
            .ToDictionaryAsync(x => x.MaHangHoa, cancellationToken);
    }

    private async Task<string?> ShortageAsync(IReadOnlyDictionary<int, int> lines, IReadOnlyDictionary<int, HangHoa> goods, CancellationToken cancellationToken)
    {
        var stock = await StockAsync(lines.Keys.ToList(), cancellationToken);
        foreach (var (goodsId, quantity) in lines)
        {
            var available = stock.GetValueOrDefault(goodsId);
            if (available < quantity)
                return $"Tồn kho không đủ: {goods[goodsId].TenHang} còn {available} {goods[goodsId].DonViTinh}.";
        }
        return null;
    }

    private void AddLines(int documentId, IReadOnlyDictionary<int, int> lines, IReadOnlyDictionary<int, HangHoa> goods)
    {
        foreach (var (goodsId, quantity) in lines)
            dbContext.ChiTietPhieuKho.Add(new ChiTietPhieuKho { MaPhieu = documentId, MaHangHoa = goodsId, SoLuong = quantity, DonGia = goods[goodsId].GiaBan });
    }

    // Stock = receipts - (issues + sales), counting confirmed documents only (pending QR sales,
    // cancelled sales and legacy drafts never move stock).
    private async Task<Dictionary<int, int>> StockAsync(IReadOnlyCollection<int> goodsIds, CancellationToken cancellationToken)
    {
        if (goodsIds.Count == 0) return [];
        return await (
            from line in dbContext.ChiTietPhieuKho.AsNoTracking()
            join document in dbContext.PhieuNhapXuatKho.AsNoTracking() on line.MaPhieu equals document.MaPhieu
            where goodsIds.Contains(line.MaHangHoa) && document.TrangThai == DocumentStatuses.Confirmed
            group new { line.SoLuong, document.LoaiPhieu } by line.MaHangHoa into g
            select new { g.Key, Stock = g.Sum(x => x.LoaiPhieu == DocumentTypes.Inbound ? x.SoLuong : -x.SoLuong) })
            .ToDictionaryAsync(x => x.Key, x => x.Stock, cancellationToken);
    }

    private Task<bool> IsActiveEmployeeAsync(int id, CancellationToken cancellationToken) =>
        dbContext.NhanVien.AsNoTracking().AnyAsync(
            x => x.MaNhanVien == id && x.TrangThai == GoodsStatuses.Active,
            cancellationToken);

    private static string? ValidateGoods(string name, string unit, decimal price)
    {
        if (string.IsNullOrWhiteSpace(name)) return "Vui lòng nhập tên hàng hóa.";
        if (string.IsNullOrWhiteSpace(unit)) return "Vui lòng nhập đơn vị tính.";
        if (char.IsAsciiDigit(unit.Trim()[0])) return "Đơn vị tính không bắt đầu bằng số. Ví dụ: ghi \"chai\", không ghi \"1 chai\".";
        if (price < 0) return "Giá bán không thể âm.";
        return null;
    }

    private static string? NormalizeOptional(string? value) =>
        string.IsNullOrWhiteSpace(value) ? null : value.Trim();
}

