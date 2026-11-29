using FitGym.Application.Features.Warehouse;
using FitGym.Application.Security;
using FitGym.Web.Features.Shared;
using FitGym.Web.Features.Sales;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace FitGym.Web.Features.Warehouse;

// Catalog, stock and exercise library are manager work; desk staff only sell and check members in.
[Authorize(Roles = FitGymRoles.QuanLy)]
public sealed class WarehouseDocumentsController(
    FitGym.Infrastructure.Persistence.FitGymDbContext auditDb,
    IWarehouseService warehouseService,
    CurrentEmployeeService currentEmployeeService) : Controller
{
    [HttpGet]
    public async Task<IActionResult> Index(string? type, string? status, CancellationToken cancellationToken)
    {
        var documents = await warehouseService.ListDocumentsAsync(type, status, cancellationToken);
        return View(new WarehouseDocumentIndexViewModel { Type = type, Status = status, Documents = documents });
    }

    [HttpGet]
    public async Task<IActionResult> Create(string? type, CancellationToken cancellationToken) => View(new StockMoveViewModel
    {
        LoaiPhieu = type == DocumentTypes.Outbound ? DocumentTypes.Outbound : DocumentTypes.Inbound,
        Goods = await warehouseService.SearchGoodsAsync(null, GoodsStatuses.Active, cancellationToken)
    });

    // Receipts and manual issues are recorded at once; there is no draft or confirm step any more.
    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> Create(StockMoveForm form, CancellationToken cancellationToken)
    {
        var employeeId = await currentEmployeeService.GetEmployeeIdAsync(User, cancellationToken);
        if (!employeeId.HasValue)
        {
            TempData["Error"] = "Tài khoản chưa liên kết hồ sơ nhân viên đang hoạt động.";
            return RedirectToAction(nameof(Create), new { type = form.LoaiPhieu });
        }
        // An issue's reason is the picked category plus an optional note.
        var note = form.LoaiPhieu == DocumentTypes.Outbound
            ? string.Join(" · ", new[] { form.LyDo, form.GhiChu }.Where(x => !string.IsNullOrWhiteSpace(x)))
            : form.GhiChu;
        var lines = (form.Lines ?? []).Select(x => new SaleLine(x.MaHangHoa, x.SoLuong)).ToList();
        var result = await warehouseService.RecordStockMoveAsync(new StockMoveRequest(employeeId.Value, form.LoaiPhieu ?? "", note, lines), cancellationToken);
        if (!result.Succeeded)
        {
            TempData["Error"] = result.Error;
            return RedirectToAction(nameof(Create), new { type = form.LoaiPhieu });
        }
        await AuditTrail.WriteAsync(auditDb, User, form.LoaiPhieu == DocumentTypes.Inbound ? "Nhập kho" : "Xuất kho", "Phiếu kho", result.Value, form.LoaiPhieu == DocumentTypes.Inbound ? form.GhiChu : form.LyDo + " " + form.GhiChu, cancellationToken);
        TempData["Success"] = form.LoaiPhieu == DocumentTypes.Inbound ? "Đã nhập kho." : "Đã xuất kho.";
        return RedirectToAction(nameof(Details), new { id = result.Value });
    }

    [HttpGet]
    public async Task<IActionResult> Details(int id, CancellationToken cancellationToken)
    {
        var document = await warehouseService.GetDocumentAsync(id, cancellationToken);
        if (document is null) return NotFound();
        // Sales have their own page with payment and QR.
        if (document.LoaiPhieu == DocumentTypes.Sale) return RedirectToAction("Details", "Sales", new { id });
        return View(document);
    }
}
