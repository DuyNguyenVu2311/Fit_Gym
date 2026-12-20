using System.ComponentModel.DataAnnotations;

namespace FitGym.Web.Models.Account;

public sealed class LoginViewModel
{
    [Required(ErrorMessage = "Vui lòng chọn vai trò đăng nhập.")]
    [Display(Name = "Vai trò đăng nhập")]
    public string? Role { get; set; }

    [Required(ErrorMessage = "Vui lòng nhập mã 6 số.")]
    [RegularExpression("^[0-9]{6}$", ErrorMessage = "Mã đăng nhập phải gồm đúng 6 chữ số.")]
    [DataType(DataType.Password)]
    [Display(Name = "Mã 6 số")]
    public string Pin { get; set; } = string.Empty;

    public string? ReturnUrl { get; set; }
    public DateTime? LockedUntilUtc { get; set; }
    public int? RemainingAttempts { get; set; }
}
