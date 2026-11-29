using FitGym.Application.Features.CheckIns;

namespace FitGym.Web.Models;

// Manager dashboard: today's figures plus a 30-day trend. Follow-up lists (expiring, absent) live in the member filters.
public sealed class OperationsDashboardViewModel
{
    public DateTime Date { get; init; }
    public bool TrackToday { get; init; }
    public bool EmployeeProfileMissing { get; init; }
    public int CurrentAccountId { get; init; }
    public int Total { get; init; }
    public IReadOnlyList<CheckInHistoryItem> Recent { get; init; } = [];

    /// <summary>Package revenue of the day; counter sales are in GoodsRevenueOnDate.</summary>
    public decimal RevenueOnDate { get; init; }
    public decimal GoodsRevenueOnDate { get; init; }
    public int PaidOnDate { get; init; }
    public int NewRegistrations { get; init; }
    public int PendingQrCount { get; init; }
    public int ActiveMemberships { get; init; }
    public IReadOnlyList<PendingQrPayment> PendingQr { get; init; } = [];
    public IReadOnlyList<TrendDay> Trend { get; init; } = [];
}

public sealed record TrendDay(DateTime Day, int Entries, decimal Revenue);

public sealed record PendingQrPayment(int PaymentId, string MemberName, string PackageName, decimal Amount, DateTime CreatedAtVietnam);
