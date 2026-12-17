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
    bool CoTa,
    string? DungCu);

public sealed record MemberExerciseDetailDto(
    int MaBaiTap,
    string TenBaiTap,
    string NhomCoChinh,
    string? MoTa,
    string? LinkVideo,
    bool HoTroAI,
    bool CoTa,
    string? DungCu,
    System.Text.Json.JsonElement? Guide,
    IReadOnlyList<MemberGoalRuleDto> GoiYMucTieu);

/// Sets, reps and rest a goal gives this exercise (MUC_TIEU_TAP), the same numbers plan suggestion uses.
public sealed record MemberGoalRuleDto(string TenMucTieu, int SoHiep, int SoLanToiThieu, int SoLanToiDa, int NghiGiay);

public sealed record MemberChangePasswordRequest(
    string? CurrentPassword,
    string? NewPassword,
    string? ConfirmPassword);

public sealed record MemberOnboardingDto(bool HasProfile, string? Gender, int? BirthYear, decimal? HeightCm, decimal? WeightKg,
    string? Level, string? Place, IReadOnlyList<string>? Equipment, string? Goal, IReadOnlyList<string> FocusGroups, int? DaysPerWeek,
    int? MinutesPerSession, string? Conditions, decimal? TargetWeightKg, int? Tdee, IReadOnlyList<string> Missing);

public sealed record MemberOnboardingRequest(string? Gender, int? BirthYear, decimal? HeightCm, decimal? WeightKg, string? Level,
    string? Place, IReadOnlyList<string>? Equipment, string? Goal, IReadOnlyList<string>? FocusGroups, int? DaysPerWeek,
    int? MinutesPerSession, string? Conditions, decimal? TargetWeightKg);

public sealed record MemberBodyMetricDto(DateTime Date, decimal HeightCm, decimal WeightKg);

public sealed record MemberBodyMetricRequest(decimal HeightCm, decimal WeightKg);
