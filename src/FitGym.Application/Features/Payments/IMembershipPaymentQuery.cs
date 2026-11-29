using FitGym.Application.Common;

namespace FitGym.Application.Features.Payments;

/// <summary>Where a charge comes from: a membership package, a walk-in day pass, or a counter sale.</summary>
public static class PaymentSources
{
    public const string Package = "Goi";
    public const string DayPass = "VeNgay";
    public const string Sale = "BanHang";
    public static readonly string[] All = [Package, DayPass, Sale];
}

public sealed record MembershipPaymentFilter(DateTime? From, DateTime? To, string? Search, string? Method, string? Status, int Page = 1, string? Source = null);
public sealed record MembershipPaymentItem(int PaymentId, int RegistrationId, int MemberId, string MemberName, string PackageName, string EmployeeName,
    DateTime RecordedAtVietnam, decimal Amount, string Method, string Status, string RequestCode, string Source = PaymentSources.Package, int? SaleId = null);
public sealed record MembershipPaymentPage(IReadOnlyList<MembershipPaymentItem> Items, int Page, int PageSize, int TotalCount);

public interface IMembershipPaymentQuery
{
    Task<OperationResult<MembershipPaymentPage>> SearchAsync(MembershipPaymentFilter filter, CancellationToken cancellationToken = default);
    Task<MembershipPaymentItem?> GetAsync(int paymentId, CancellationToken cancellationToken = default);
}
