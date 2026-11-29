using FitGym.Application.Common;

namespace FitGym.Application.Features.Warehouse;

public static class GoodsStatuses
{
    public const string Active = "HoatDong";
    public const string Inactive = "NgungHoatDong";
    public static readonly string[] All = [Active, Inactive];
}

public static class DocumentTypes
{
    public const string Inbound = "Nhap";
    public const string Outbound = "Xuat";
    /// <summary>A counter sale: same document table, its payment row carries MaPhieuKho.</summary>
    public const string Sale = "Ban";
    /// <summary>Stock moves a manager records by hand (sales are created by the POS only).</summary>
    public static readonly string[] All = [Inbound, Outbound];
}

public static class DocumentStatuses
{
    // Draft/Confirming are read-only legacy states from the old two-step flow; they never count toward stock.
    public const string Draft = "BanNhap";
    public const string Confirming = "DangXacNhan";
    public const string Confirmed = "DaXacNhan";
    public const string PendingPayment = "ChoThanhToan";
    public const string Cancelled = "DaHuy";
}

public static class IssueReasons
{
    public static readonly string[] All = ["Hàng hỏng", "Hết hạn", "Dùng nội bộ", "Khác"];
}

public sealed record GoodsSummary(
    int MaHangHoa,
    string TenHang,
    string DonViTinh,
    decimal GiaBan,
    string TrangThai,
    int TonKho);

public sealed record GoodsDetail(
    int MaHangHoa,
    string TenHang,
    string DonViTinh,
    decimal GiaBan,
    string TrangThai,
    int TonKho,
    bool DaPhatSinhChungTu);

public sealed record GoodsCreateRequest(string TenHang, string DonViTinh, decimal GiaBan);
public sealed record GoodsUpdateRequest(int MaHangHoa, string TenHang, string DonViTinh, decimal GiaBan, string TrangThai);
public sealed record WarehouseStockItem(int MaHangHoa, string TenHang, string DonViTinh, int TonKho);

public sealed record WarehouseDocumentSummary(
    int MaPhieu,
    string LoaiPhieu,
    DateTime NgayLap,
    string TrangThai,
    string? GhiChu,
    int SoDong,
    decimal TongGiaTri);

public sealed record WarehouseDocumentLine(
    int MaChiTiet,
    int MaHangHoa,
    string TenHang,
    string DonViTinh,
    int SoLuong,
    decimal DonGia,
    decimal ThanhTien);

public sealed record WarehouseDocumentDetail(
    int MaPhieu,
    int MaNhanVien,
    string LoaiPhieu,
    DateTime NgayLap,
    string TrangThai,
    DateTime? NgayXacNhan,
    int? MaNguoiXacNhan,
    string? GhiChu,
    IReadOnlyList<WarehouseDocumentLine> Lines,
    decimal TongGiaTri);

public sealed record SaleLine(int MaHangHoa, int SoLuong);

/// <summary>Receipt or manual issue, recorded at once. Issues need a reason from IssueReasons.</summary>
public sealed record StockMoveRequest(int MaNhanVien, string LoaiPhieu, string? GhiChu, IReadOnlyList<SaleLine> Lines);

/// <summary>Counter sale. Prices come from the catalog at sale time; RequestKey makes a resubmit idempotent.</summary>
public sealed record SaleRequest(int MaNhanVien, IReadOnlyList<SaleLine> Lines, string PhuongThuc, string RequestKey);

public sealed record SaleSummary(int MaPhieu, DateTime NgayLap, int SoMon, decimal TongTien, string PhuongThuc, string TrangThai, string NhanVien);

public sealed record SaleDetail(
    int MaPhieu,
    DateTime NgayLap,
    string TrangThai,
    string NhanVien,
    IReadOnlyList<WarehouseDocumentLine> Lines,
    decimal TongTien,
    int MaThanhToan,
    string PhuongThuc,
    string TrangThaiThanhToan,
    string MaYeuCau);

public sealed record TopGoods(string TenHang, int SoLuong, decimal DoanhThu);

public interface IWarehouseService
{
    Task<IReadOnlyList<GoodsSummary>> SearchGoodsAsync(string? search, string? status, CancellationToken cancellationToken = default);
    Task<GoodsDetail?> GetGoodsAsync(int id, CancellationToken cancellationToken = default);
    Task<OperationResult<int>> CreateGoodsAsync(GoodsCreateRequest request, CancellationToken cancellationToken = default);
    Task<OperationResult> UpdateGoodsAsync(GoodsUpdateRequest request, CancellationToken cancellationToken = default);
    Task<IReadOnlyList<WarehouseStockItem>> GetStockAsync(CancellationToken cancellationToken = default);
    Task<IReadOnlyList<WarehouseDocumentSummary>> ListDocumentsAsync(string? type, string? status, CancellationToken cancellationToken = default);
    Task<WarehouseDocumentDetail?> GetDocumentAsync(int id, CancellationToken cancellationToken = default);
    Task<OperationResult<int>> RecordStockMoveAsync(StockMoveRequest request, CancellationToken cancellationToken = default);
    Task<OperationResult<int>> CreateSaleAsync(SaleRequest request, CancellationToken cancellationToken = default);
    Task<OperationResult> ConfirmSalePaymentAsync(int saleId, int employeeId, CancellationToken cancellationToken = default);
    Task<OperationResult> CancelSaleAsync(int saleId, CancellationToken cancellationToken = default);
    /// <summary>Sales on the given Vietnam calendar days, newest first.</summary>
    Task<IReadOnlyList<SaleSummary>> ListSalesAsync(DateTime from, DateTime to, CancellationToken cancellationToken = default);
    Task<SaleDetail?> GetSaleAsync(int id, CancellationToken cancellationToken = default);
    /// <summary>Unpaid QR sales of any day, oldest first, so none is forgotten.</summary>
    Task<IReadOnlyList<SaleSummary>> ListPendingSalesAsync(CancellationToken cancellationToken = default);
}
