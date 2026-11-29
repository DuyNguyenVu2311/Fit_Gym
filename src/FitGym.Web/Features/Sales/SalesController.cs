using FitGym.Application.Features.Payments;
using FitGym.Application.Features.Registrations;
using FitGym.Application.Features.Warehouse;
using FitGym.Application.Security;
using FitGym.Web.Features.Shared;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using QRCoder;

namespace FitGym.Web.Features.Sales;

// Counter sales of water, towels and snacks. Desk staff and managers both sell and confirm QR money.
[Authorize(Roles = FitGymRoles.AllCsv)]
public sealed class SalesController(IWarehouseService warehouse, CurrentEmployeeService currentEmployee, FitGym.Infrastructure.Persistence.FitGymDbContext auditDb,
    IRegistrationService registrations, FitGym.Application.Features.Packages.IPackageService packages) : Controller
{
    // no-store: Back must reload the page with a fresh request key instead of restoring an old cart.
    [HttpGet]
    [ResponseCache(NoStore = true, Location = ResponseCacheLocation.None)]
    public async Task<IActionResult> Index(CancellationToken cancellationToken)
    {
        var today = FitGym.Web.Models.PlanBarModel.VietnamToday;
        return View(new SalesIndexViewModel
        {
            // What can be sold comes first; sold-out goods sink to the end of the grid.
            Goods = (await warehouse.SearchGoodsAsync(null, GoodsStatuses.Active, cancellationToken))
                .OrderBy(x => x.TonKho <= 0).ThenBy(x => x.TenHang).ToList(),
            Today = await warehouse.ListSalesAsync(today, today, cancellationToken),
            Pending = await warehouse.ListPendingSalesAsync(cancellationToken),
            RequestKey = Guid.NewGuid().ToString("N"),
            DayPass = await DayPassOfferAsync(packages, cancellationToken)
        });
    }

    /// <summary>The active day-pass package and a fresh request key for its one-click form, or null if none is set up.</summary>
    internal static async Task<DayPassOffer?> DayPassOfferAsync(FitGym.Application.Features.Packages.IPackageService packages, CancellationToken cancellationToken)
    {
        var package = (await packages.SearchAsync(null, FitGym.Application.Features.Packages.PackageStatuses.Active, cancellationToken))
            .FirstOrDefault(x => x.ThoiHanThang == 0);
        return package is null ? null : new DayPassOffer(package.TenGoi, package.GiaTien, Guid.NewGuid().ToString("N"));
    }

    // Walk-in day pass, sold from the check-in desk or the sales page. Cash lets the guest in at once.
    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> DayPass(string? phuongThuc, string? requestKey, string? returnTo, CancellationToken cancellationToken)
    {
        var back = returnTo == "Sales" ? "Sales" : "CheckIns";
        var employeeId = await currentEmployee.GetEmployeeIdAsync(User, cancellationToken);
        var result = employeeId.HasValue
            ? await registrations.SellDayPassAsync(employeeId.Value, phuongThuc ?? "", requestKey ?? "", cancellationToken)
            : FitGym.Application.Common.OperationResult<int>.Failure("Tài khoản chưa liên kết hồ sơ nhân viên đang hoạt động.");
        if (!result.Succeeded)
        {
            TempData["Error"] = result.Error;
            return RedirectToAction("Index", back);
        }
        await AuditTrail.WriteAsync(auditDb, User, "Bán vé ngày", "Đăng ký", result.Value, phuongThuc, cancellationToken);
        var sold = await registrations.GetAsync(result.Value, cancellationToken);
        if (sold?.TrangThaiThanhToan == PaymentStatuses.Pending && sold.MaThanhToan.HasValue)
        {
            TempData["Success"] = "Đã tạo vé ngày. Cho khách quét QR, xác nhận khi tiền về thì lượt vào được ghi.";
            return RedirectToAction("Details", "Payments", new { id = sold.MaThanhToan.Value });
        }
        TempData["Success"] = $"Đã bán vé ngày {VndMoney.Format(sold?.TongTien ?? 0)} và ghi lượt vào lúc {DateTime.Now:HH:mm}.";
        return RedirectToAction("Index", back);
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> Create(SaleForm form, CancellationToken cancellationToken)
    {
        var employeeId = await currentEmployee.GetEmployeeIdAsync(User, cancellationToken);
        if (!employeeId.HasValue)
        {
            TempData["Error"] = "Tài khoản chưa liên kết hồ sơ nhân viên đang hoạt động.";
            return RedirectToAction(nameof(Index));
        }
        var lines = (form.Lines ?? []).Select(x => new SaleLine(x.MaHangHoa, x.SoLuong)).ToList();
        var result = await warehouse.CreateSaleAsync(new SaleRequest(employeeId.Value, lines, form.PhuongThuc ?? "", form.RequestKey ?? ""), cancellationToken);
        if (!result.Succeeded)
        {
            TempData["Error"] = result.Error;
            return RedirectToAction(nameof(Index));
        }
        await AuditTrail.WriteAsync(auditDb, User, "Bán hàng", "Đơn bán", result.Value, form.PhuongThuc, cancellationToken);
        // Message and next page follow the sale actually recorded, not what the form claims.
        var sale = await warehouse.GetSaleAsync(result.Value, cancellationToken);
        if (sale is null || sale.TrangThai != DocumentStatuses.Confirmed) return RedirectToAction(nameof(Details), new { id = result.Value });
        TempData["Success"] = $"Đã thu tiền mặt đơn BH-{result.Value:D6}.";
        return RedirectToAction(nameof(Index));
    }

    [HttpGet]
    public async Task<IActionResult> Details(int id, CancellationToken cancellationToken)
    {
        var sale = await warehouse.GetSaleAsync(id, cancellationToken);
        return sale is null ? NotFound() : View(sale);
    }

    [HttpGet]
    public async Task<IActionResult> QrCode(int id, CancellationToken cancellationToken)
    {
        var sale = await warehouse.GetSaleAsync(id, cancellationToken);
        if (sale is null || sale.PhuongThuc != PaymentMethods.Qr || sale.TrangThaiThanhToan != PaymentStatuses.Pending) return NotFound();
        using var data = QRCodeGenerator.GenerateQrCode(PaymentQrPayload.Format(sale.MaThanhToan, sale.TongTien, sale.MaYeuCau), QRCodeGenerator.ECCLevel.Q);
        using var renderer = new SvgQRCode(data);
        Response.Headers.XContentTypeOptions = "nosniff";
        Response.Headers.CacheControl = "no-store";
        return Content(renderer.GetGraphic(6), "image/svg+xml");
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> Confirm(int id, bool received, CancellationToken cancellationToken)
    {
        if (!received)
        {
            TempData["Error"] = "Hãy tick xác nhận đã thấy tiền về tài khoản.";
            return RedirectToAction(nameof(Details), new { id });
        }
        var employeeId = await currentEmployee.GetEmployeeIdAsync(User, cancellationToken);
        var result = employeeId.HasValue
            ? await warehouse.ConfirmSalePaymentAsync(id, employeeId.Value, cancellationToken)
            : FitGym.Application.Common.OperationResult.Failure("Tài khoản chưa liên kết hồ sơ nhân viên đang hoạt động.");
        if (result.Succeeded) await AuditTrail.WriteAsync(auditDb, User, "Xác nhận tiền đơn bán", "Đơn bán", id, null, cancellationToken);
        TempData[result.Succeeded ? "Success" : "Error"] = result.Succeeded ? $"Đã nhận tiền đơn BH-{id:D6}." : result.Error;
        return RedirectToAction(nameof(Details), new { id });
    }

    [Authorize(Roles = FitGymRoles.QuanLy)] // the customer may already have transferred: only a manager writes that off
    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> Cancel(int id, CancellationToken cancellationToken)
    {
        var result = await warehouse.CancelSaleAsync(id, cancellationToken);
        if (result.Succeeded) await AuditTrail.WriteAsync(auditDb, User, "Hủy đơn bán", "Đơn bán", id, null, cancellationToken);
        TempData[result.Succeeded ? "Success" : "Error"] = result.Succeeded ? $"Đã hủy đơn BH-{id:D6}." : result.Error;
        return RedirectToAction(nameof(Details), new { id });
    }
}

public sealed class SalesIndexViewModel
{
    public IReadOnlyList<GoodsSummary> Goods { get; init; } = [];
    public IReadOnlyList<SaleSummary> Today { get; init; } = [];
    public IReadOnlyList<SaleSummary> Pending { get; init; } = [];
    public DayPassOffer? DayPass { get; init; }
    public string RequestKey { get; init; } = "";
}

/// <summary>Posted cart. Only ids and quantities come from the browser; prices are re-read on the server.</summary>
public sealed record DayPassOffer(string Name, decimal Price, string RequestKey);

public sealed class SaleForm
{
    public List<CartLineInput>? Lines { get; set; }
    public string? PhuongThuc { get; set; }
    public string? RequestKey { get; set; }
}

public sealed class CartLineInput
{
    public int MaHangHoa { get; set; }
    public int SoLuong { get; set; }
}
