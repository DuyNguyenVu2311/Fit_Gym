using System.Text;
using System.Globalization;
using FitGym.Application.Features.Reports;
using FitGym.Application.Security;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace FitGym.Web.Features.Reports;

[Authorize(Roles = FitGymRoles.QuanLy)]
[ResponseCache(NoStore = true, Location = ResponseCacheLocation.None)]
public sealed class ReportsController(IReportService reports, IConfiguration configuration) : Controller
{
    [HttpGet]
    public async Task<IActionResult> Index(DateTime? from, DateTime? to, string? groupBy, CancellationToken cancellationToken)
    {
        var result = await LoadAsync(from, to, groupBy, cancellationToken);
        return result is null ? BadRequest("Khoảng ngày báo cáo không hợp lệ (tối đa 366 ngày).") : View(result);
    }

    [HttpGet]
    public async Task<IActionResult> Export(DateTime? from, DateTime? to, string? groupBy, string? table, CancellationToken cancellationToken)
    {
        var result = await LoadAsync(from, to, groupBy, cancellationToken);
        if (result is null || table is not ("revenue" or "transactions"))
            return BadRequest("Yêu cầu xuất báo cáo không hợp lệ.");
        var csv = new StringBuilder();
        if (table == "revenue")
        {
            csv.AppendLine("Kỳ,Số giao dịch,Doanh thu");
            foreach (var row in result.RevenueBuckets)
                csv.AppendLine($"{Quote(row.Label)},{row.Count},{row.Amount.ToString(CultureInfo.InvariantCulture)}");
        }
        else
        {
            csv.AppendLine("Mã giao dịch,Ngày giờ Việt Nam,Phương thức,Gói tập,Số tiền");
            foreach (var row in result.Transactions)
                csv.AppendLine($"{row.Id},{row.LocalDate:yyyy-MM-dd HH:mm:ss},{Quote(row.Method)},{Quote(row.Package)},{row.Amount.ToString(CultureInfo.InvariantCulture)}");
        }
        return File(new UTF8Encoding(true).GetPreamble().Concat(Encoding.UTF8.GetBytes(csv.ToString())).ToArray(), "text/csv; charset=utf-8", table + ".csv");
    }

    private async Task<OperationsReport?> LoadAsync(DateTime? from, DateTime? to, string? groupBy, CancellationToken cancellationToken)
    {
        var today = DateTime.UtcNow.AddHours(7).Date;
        var start = from?.Date ?? new DateTime(today.Year, today.Month, 1);
        var end = to?.Date ?? today;
        if (!ModelState.IsValid || start > end || start < DateTime.MinValue.AddDays(1) || end >= DateTime.MaxValue.Date || (end - start).TotalDays > 365 || groupBy is not (null or "day" or "month"))
            return null;
        var threshold = Math.Max(0, configuration.GetValue("Reports:LowStockThreshold", 5));
        return await reports.GetAsync(start, end, groupBy ?? "day", threshold, cancellationToken);
    }

    // A cell starting with = + - @ (or tab/CR) is run as a formula by Excel; prefix ' so it stays text.
    private static string Quote(string value) =>
        "\"" + (value.Length > 0 && "=+-@\t\r".Contains(value[0]) ? "'" + value : value).Replace("\"", "\"\"") + "\"";
}
