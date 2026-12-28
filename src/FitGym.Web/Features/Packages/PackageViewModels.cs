using System.ComponentModel.DataAnnotations;
using FitGym.Application.Features.Packages;

namespace FitGym.Web.Features.Packages;

public sealed class PackageIndexViewModel
{
    public string? Search { get; init; }
    public string? Status { get; init; }
    public IReadOnlyList<PackageSummary> Packages { get; init; } = [];
}

public sealed class PackageFormViewModel
{
    public int MaGoiTap { get; set; }

    [Required(ErrorMessage = "Vui lòng nhập tên gói tập.")]
    [StringLength(256)]
    [Display(Name = "Tên gói")]
    public string TenGoi { get; set; } = string.Empty;

    /// <summary>Walk-in day pass: duration is fixed (1 day), only name/price/note/status are edited.</summary>
    public bool IsDayPass { get; set; }
    /// <summary>Sold packages (and the day pass) keep their duration; the form shows it read-only.</summary>
    public bool DurationLocked { get; set; }

    [Range(1, 3, ErrorMessage = "Gói tập chỉ có thời hạn 1 hoặc 3 tháng.")]
    [Display(Name = "Thời hạn (tháng)")]
    public int ThoiHanThang { get; set; } = 1;

    [Range(typeof(decimal), "0", "9999999999999999", ErrorMessage = "Giá tiền không thể âm.")]
    [Display(Name = "Giá tiền")]
    public decimal GiaTien { get; set; }

    [StringLength(2000)]
    [Display(Name = "Mô tả")]
    public string? MoTa { get; set; }

    [Display(Name = "Trạng thái")]
    public string TrangThai { get; set; } = PackageStatuses.Active;
}

