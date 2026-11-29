namespace FitGym.Application.Features.Reports;

public sealed record ReportBucket(string Label, int Count, decimal Amount);
public sealed record ReportTransaction(int Id, DateTime LocalDate, string Method, string Package, decimal Amount);
public sealed record OperationsReport(
    DateTime From, DateTime To, string GroupBy, int PaidTransactions, decimal Revenue,
    int PendingQrRequests, int SuccessfulCheckIns, IReadOnlyList<ReportBucket> Packages,
    IReadOnlyList<ReportBucket> RevenueBuckets, IReadOnlyList<ReportBucket> Methods,
    IReadOnlyList<ReportBucket> CheckInDays, IReadOnlyList<ReportBucket> CheckInMethods,
    int FailedCheckIns, int NewRegistrations, int Renewals, int ExpiringRegistrations,
    int ExpiredRegistrations, int LowStockItems, int MaintenanceEquipment,
    int RetiredEquipment, decimal MaintenanceCost, IReadOnlyList<ReportTransaction> Transactions,
    // Counter sales, kept apart from package revenue. TopGoods: Count = quantity sold.
    decimal GoodsRevenue, int GoodsTransactions, IReadOnlyList<ReportBucket> TopGoods);

public interface IReportService
{
    Task<OperationsReport> GetAsync(DateTime from, DateTime to, string groupBy, int lowStockThreshold, CancellationToken cancellationToken = default);
}
