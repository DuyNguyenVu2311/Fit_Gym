using System.ComponentModel.DataAnnotations;
using FitGym.Application.Features.Warehouse;

namespace FitGym.Web.Features.Warehouse;

public sealed class GoodsIndexViewModel
{
    public string? Search { get; init; }
    public string? Status { get; init; }
    public IReadOnlyList<GoodsSummary> Goods { get; init; } = [];
}

public sealed class GoodsFormViewModel
{
    public int MaHangHoa { get; set; }
    [Required, StringLength(200), Display(Name = "Tên hàng hóa")]
    public string TenHang { get; set; } = string.Empty;
    [Required, StringLength(100), Display(Name = "Đơn vị tính")]
    public string DonViTinh { get; set; } = string.Empty;
    [Range(typeof(decimal), "0", "9999999999999999"), Display(Name = "Giá bán")]
    public decimal GiaBan { get; set; }
    [Display(Name = "Trạng thái")]
    public string TrangThai { get; set; } = GoodsStatuses.Active;
}

public sealed class WarehouseDocumentIndexViewModel
{
    public string? Type { get; init; }
    public string? Status { get; init; }
    public IReadOnlyList<WarehouseDocumentSummary> Documents { get; init; } = [];
}

public sealed class StockMoveViewModel
{
    public string LoaiPhieu { get; init; } = DocumentTypes.Inbound;
    public IReadOnlyList<GoodsSummary> Goods { get; init; } = [];
}

/// <summary>Posted receipt/issue. Lines reuse the sales cart input; issues pick a reason from IssueReasons.</summary>
public sealed class StockMoveForm
{
    public string? LoaiPhieu { get; set; }
    public string? LyDo { get; set; }
    public string? GhiChu { get; set; }
    public List<FitGym.Web.Features.Sales.CartLineInput>? Lines { get; set; }
}
