namespace FitGym.Api.Features.Member;

public sealed record MemberTrainingProfileRequest(
    string? MucTieu,
    string? TrinhDo,
    int SoNgayTuan,
    int SoPhutBuoi,
    string? DieuKienTap);

public sealed record MemberTrainingProfileDto(
    int MaHoSo,
    string MucTieu,
    string TrinhDo,
    int SoNgayTuan,
    int SoPhutBuoi,
    string? DieuKienTap);

public sealed record MemberExerciseDto(
    int MaBaiTap,
    string TenBaiTap,
    string NhomCoChinh,
    bool HoTroAI,
    string LoaiDoLuong,
    bool CoTa);

public sealed record MemberExerciseDetailDto(
    int MaBaiTap,
    string TenBaiTap,
    string NhomCoChinh,
    string? MoTa,
    string? LinkVideo,
    bool HoTroAI,
    string LoaiDoLuong,
    bool CoTa);

public sealed record MemberChangePasswordRequest(
    string? CurrentPassword,
    string? NewPassword,
    string? ConfirmPassword);
