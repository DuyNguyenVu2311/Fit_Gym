using System.ComponentModel.DataAnnotations;
using FitGym.Application.Features.Members;

namespace FitGym.Web.Features.Members;

public sealed class MemberIndexViewModel
{
    public string? Search { get; init; }
    public string? Status { get; init; }
    public string? Plan { get; init; }
    public int? PackageId { get; init; }
    public IReadOnlyList<MemberPackageOption> Packages { get; init; } = [];
    public IReadOnlyList<MemberSummary> Members { get; init; } = [];
    public IReadOnlyDictionary<int, MemberMembershipRow> Current { get; init; } = new Dictionary<int, MemberMembershipRow>();
    public IReadOnlyDictionary<int, DateTime> LastVisits { get; init; } = new Dictionary<int, DateTime>();
}

/// <summary>One registration period of a member, with its payment outcome.</summary>
public sealed record MemberMembershipRow(int RegistrationId, string PackageName, DateTime Start, DateTime End, decimal Total, string Status, bool Paid, string? PaymentStatus, int PackageId);

public sealed record MemberPackageOption(int Id, string Name);

/// <summary>Package state of a member's current period, as shown by the member list filter.</summary>
public static class MemberPlanStates
{
    public const string Training = "DangTap";
    public const string Expiring = "SapHetHan";
    public const string Expired = "HetHan";
    public const string None = "ChuaDangKy";
    public const string Upcoming = "SapBatDau";
    public const string Pending = "ChoThanhToan";
}

public sealed record MemberVisitRow(DateTime Time, string Method, string Status, string PackageName, int RegistrationId);

public sealed class MemberProfileExtras
{
    public MemberMembershipRow? Current { get; init; }
    public IReadOnlyList<MemberMembershipRow> History { get; init; } = [];
    public IReadOnlyList<MemberVisitRow> Visits { get; init; } = [];
    public int VisitsLast30Days { get; init; }
    public decimal TotalPaid { get; init; }
}

public sealed class MemberFormViewModel
{
    public bool ReturnToRegistration { get; set; }
    public int MaHoiVien { get; set; }

    [Required(ErrorMessage = "Vui lòng nhập họ tên.")]
    [StringLength(256)]
    [Display(Name = "Họ và tên")]
    public string HoTen { get; set; } = string.Empty;

    [DataType(DataType.Date)]
    [Display(Name = "Ngày sinh")]
    public DateTime? NgaySinh { get; set; }

    [StringLength(50)]
    [Display(Name = "Giới tính")]
    public string? GioiTinh { get; set; }

    [StringLength(256)]
    [Display(Name = "Địa chỉ")]
    public string? DiaChi { get; set; }

    [Required(ErrorMessage = "Vui lòng nhập số điện thoại.")]
    [Phone(ErrorMessage = "Số điện thoại không đúng định dạng.")]
    [StringLength(30)]
    [Display(Name = "Số điện thoại")]
    public string SoDienThoai { get; set; } = string.Empty;

    [Required]
    [DataType(DataType.Date)]
    [Display(Name = "Ngày tham gia")]
    public DateTime NgayThamGia { get; set; } = DateTime.Today;

    [Display(Name = "Trạng thái")]
    public string TrangThai { get; set; } = MemberStatuses.Active;
}

