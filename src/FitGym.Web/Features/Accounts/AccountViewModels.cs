using System.ComponentModel.DataAnnotations;

namespace FitGym.Web.Features.Accounts;

public sealed class AccountListItemViewModel
{
    public int UserId { get; init; }
    public string UserName { get; init; } = string.Empty;
    public string HoTen { get; init; } = string.Empty;
    public string ChucVu { get; init; } = string.Empty;
    public string? CaPhuTrach { get; init; }
    public string Role { get; init; } = string.Empty;
    public string TrangThai { get; init; } = string.Empty;
    public bool HasPin { get; init; }
}

public sealed class AccountIndexViewModel
{
    public string? Search { get; init; }
    public int LockedStaffDeskCount { get; init; }
    public IReadOnlyList<AccountListItemViewModel> Accounts { get; init; } = [];
}

public sealed class CreateAccountViewModel
{
    [Required(ErrorMessage = "Vui lòng nhập tên đăng nhập.")]
    [StringLength(100, MinimumLength = 3, ErrorMessage = "Tên đăng nhập phải từ 3 đến 100 ký tự.")]
    [Display(Name = "Tên đăng nhập")]
    public string UserName { get; set; } = string.Empty;

    [Required(ErrorMessage = "Vui lòng nhập mã 6 số.")]
    [RegularExpression("^[0-9]{6}$", ErrorMessage = "Mã đăng nhập phải gồm đúng 6 chữ số.")]
    [DataType(DataType.Password)]
    [Display(Name = "Mã 6 số")]
    public string Pin { get; set; } = string.Empty;

    [Required(ErrorMessage = "Vui lòng nhập họ tên nhân viên.")]
    [StringLength(256)]
    [Display(Name = "Họ và tên")]
    public string HoTen { get; set; } = string.Empty;

    [Required(ErrorMessage = "Vui lòng nhập chức vụ.")]
    [StringLength(256)]
    [Display(Name = "Chức vụ")]
    public string ChucVu { get; set; } = string.Empty;

    [Required]
    [DataType(DataType.Date)]
    [Display(Name = "Ngày vào làm")]
    public DateTime NgayVaoLam { get; set; } = DateTime.Today;

    [Required]
    [Display(Name = "Vai trò")]
    public string Role { get; set; } = string.Empty;

    [Display(Name = "Ca phụ trách")]
    public string? CaPhuTrach { get; set; }
}

public sealed class EditAccountViewModel
{
    public int UserId { get; set; }
    public string UserName { get; set; } = string.Empty;

    [Required(ErrorMessage = "Vui lòng nhập họ tên nhân viên.")]
    [StringLength(256)]
    [Display(Name = "Họ và tên")]
    public string HoTen { get; set; } = string.Empty;

    [Required(ErrorMessage = "Vui lòng nhập chức vụ.")]
    [StringLength(256)]
    [Display(Name = "Chức vụ")]
    public string ChucVu { get; set; } = string.Empty;

    [Required]
    [DataType(DataType.Date)]
    [Display(Name = "Ngày vào làm")]
    public DateTime? NgayVaoLam { get; set; }

    [Required]
    [Display(Name = "Vai trò")]
    public string Role { get; set; } = string.Empty;

    [Display(Name = "Ca phụ trách")]
    public string? CaPhuTrach { get; set; }

    [Required]
    [Display(Name = "Trạng thái")]
    public string TrangThai { get; set; } = string.Empty;
}

public sealed class SetPinViewModel
{
    public int UserId { get; set; }
    public string UserName { get; set; } = string.Empty;

    [Required(ErrorMessage = "Vui lòng nhập mã 6 số mới.")]
    [RegularExpression("^[0-9]{6}$", ErrorMessage = "Mã đăng nhập phải gồm đúng 6 chữ số.")]
    [DataType(DataType.Password)]
    [Display(Name = "Mã 6 số mới")]
    public string NewPin { get; set; } = string.Empty;

    [Required(ErrorMessage = "Vui lòng xác nhận mã 6 số.")]
    [DataType(DataType.Password)]
    [Compare(nameof(NewPin), ErrorMessage = "Mã xác nhận không khớp.")]
    [Display(Name = "Xác nhận mã 6 số")]
    public string ConfirmPin { get; set; } = string.Empty;
}
