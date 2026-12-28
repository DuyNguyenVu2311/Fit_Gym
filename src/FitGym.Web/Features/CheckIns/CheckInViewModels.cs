using FitGym.Application.Features.CheckIns;

namespace FitGym.Web.Features.CheckIns;

public sealed class CheckInIndexViewModel
{
    public DateTime Date { get; init; }
    public string? Search { get; init; }
    public IReadOnlyList<CheckInHistoryItem> History { get; init; } = [];

    /// <summary>Counter search term (name or phone) and the members it matched.</summary>
    public string? Query { get; init; }
    public IReadOnlyList<CounterCandidate> Candidates { get; init; } = [];
    public bool MoreCandidates { get; init; }
    /// <summary>Desk sales and registrations need an employee profile; staff no longer see the dashboard warning.</summary>
    public bool EmployeeProfileMissing { get; init; }
    public FitGym.Web.Features.Sales.DayPassOffer? DayPass { get; init; }
}

/// <summary>
/// One member found at the counter. RegistrationId is the period that would be used;
/// BlockReason is set when the member cannot enter today.
/// </summary>
public sealed record CounterCandidate(
    int MemberId,
    int? RegistrationId,
    string Name,
    string Phone,
    string? PackageName,
    DateTime? Start,
    DateTime? End,
    bool Paid,
    string? BlockReason,
    DateTime? CheckedInToday,
    bool Renewed)
{
    public bool Eligible => BlockReason is null && RegistrationId is not null;
    public bool NeedsRepeatReason => CheckedInToday >= DateTime.Now.AddMinutes(-FitGym.Application.Features.CheckIns.CheckInRules.RepeatMinutes);
}

public static class CounterReasons
{
    public const string Default = "Check-in tại quầy";
    public const string InactiveProfile = "Hồ sơ đang ngừng hoạt động";
}


