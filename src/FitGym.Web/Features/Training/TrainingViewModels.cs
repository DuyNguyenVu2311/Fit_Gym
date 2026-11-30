using System.ComponentModel.DataAnnotations;
using FitGym.Application.Features.Training;

namespace FitGym.Web.Features.Training;

public sealed class ExerciseIndexViewModel
{
    public string? Search { get; init; }
    public IReadOnlyList<ExerciseSummary> Exercises { get; init; } = [];
}

public sealed class ExerciseFormViewModel
{
    public int MaBaiTap { get; set; }

    [Required(ErrorMessage = "Vui lòng nhập tên bài tập.")]
    [StringLength(256)]
    [Display(Name = "Tên bài tập")]
    public string TenBaiTap { get; set; } = string.Empty;

    [Required(ErrorMessage = "Vui lòng nhập nhóm cơ chính.")]
    [StringLength(256)]
    [Display(Name = "Nhóm cơ chính")]
    public string NhomCoChinh { get; set; } = string.Empty;

    [StringLength(2000)]
    [Display(Name = "Mô tả kỹ thuật")]
    public string? MoTa { get; set; }

    [Url(ErrorMessage = "Liên kết video không hợp lệ.")]
    [StringLength(1000)]
    [Display(Name = "Liên kết video hướng dẫn")]
    public string? LinkVideo { get; set; }

    [Display(Name = "App phân tích động tác được bài này")]
    public bool HoTroAI { get; set; }

    [Display(Name = "Cách đo")]
    public string LoaiDoLuong { get; set; } = "SoLan";

    [Display(Name = "Có dùng tạ (ghi số kg)")]
    public bool CoTa { get; set; } = true;

    [StringLength(30)]
    [Display(Name = "Dụng cụ")]
    public string? DungCu { get; set; }

    [Display(Name = "Bài chính (nhiều khớp, xếp trước trong buổi)")]
    public bool LaBaiChinh { get; set; }
}
