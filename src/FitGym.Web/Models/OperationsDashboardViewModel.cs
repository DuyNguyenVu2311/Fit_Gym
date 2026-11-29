using FitGym.Application.Features.CheckIns;

namespace FitGym.Web.Models;

// Manager dashboard: one period (week or month) compared day by day with the period before it.
public sealed class OperationsDashboardViewModel
{
    public const string Week = "tuan";
    public const string Month = "thang";

    public string Period { get; init; } = Week;
    /// <summary>Anchor day the page was opened for (any day inside the period).</summary>
    public DateTime Date { get; init; }
    public DateTime From { get; init; }
    public DateTime To { get; init; }
    public DateTime PreviousFrom { get; init; }
    /// <summary>True while the period contains today: figures keep refreshing and only elapsed days are compared.</summary>
    public bool TrackToday { get; init; }
    public bool HasNext { get; init; }
    public bool EmployeeProfileMissing { get; init; }
    public int CurrentAccountId { get; init; }
    public IReadOnlyList<CheckInHistoryItem> Recent { get; init; } = [];

    public PeriodTotals Current { get; init; } = new(0, 0, 0);
    public PeriodTotals Previous { get; init; } = new(0, 0, 0);
    public int PendingQrCount { get; init; }
    public IReadOnlyList<PendingQrPayment> PendingQr { get; init; } = [];
    public IReadOnlyList<CompareDay> Days { get; init; } = [];
}

/// <summary>Entries and revenue (packages, day passes and counter sales) of one period, plus paid new registrations.</summary>
public sealed record PeriodTotals(int Entries, decimal Revenue, int NewRegistrations);

/// <summary>Day i of this period next to day i of the previous one; Previous is null when the previous month is shorter.</summary>
public sealed record CompareDay(DateTime Day, int Entries, decimal Revenue, DateTime? PreviousDay, int PreviousEntries, decimal PreviousRevenue, bool Future);

public sealed record PendingQrPayment(int RegistrationId, string MemberName, string PackageName, decimal Amount, DateTime CreatedAtVietnam);
