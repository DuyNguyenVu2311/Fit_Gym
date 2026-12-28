using FitGym.Application.Features.Registrations;
using FitGym.Application.Features.Warehouse;
using FitGym.Infrastructure.Features.Warehouse;
using FitGym.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;

// Counter sales and the simplified warehouse: receipts/issues count at once, sales deduct stock
// when paid, QR sales wait for manual confirmation, and every write re-checks stock.
var connectionString = Environment.GetEnvironmentVariable("FITGYM_TEST_CONNECTION")
    ?? throw new InvalidOperationException("FITGYM_TEST_CONNECTION is required: point it at a restored copy, never at FitGymDev.");
const string marker = "__FITGYM_SALES_TEST__";

FitGymDbContext CreateDb() => new(new DbContextOptionsBuilder<FitGymDbContext>().UseSqlServer(connectionString).Options);

await using var db = CreateDb();
await CleanupAsync();
try
{
    var employeeId = await db.NhanVien.Where(x => x.TrangThai == GoodsStatuses.Active).Select(x => x.MaNhanVien).FirstAsync();
    var service = new WarehouseService(db);
    async Task<int> Stock(int id) { await using var fresh = CreateDb(); return (await new WarehouseService(fresh).GetGoodsAsync(id))!.TonKho; }

    var water = (await service.CreateGoodsAsync(new GoodsCreateRequest(marker + " nước", "chai", 10000))).Value;
    var towel = (await service.CreateGoodsAsync(new GoodsCreateRequest(marker + " khăn", "cái", 25000))).Value;

    var numberedUnit = await service.CreateGoodsAsync(new GoodsCreateRequest(marker + " sai đơn vị", " 1 chai", 10000));
    Ensure(!numberedUnit.Succeeded && numberedUnit.Error!.Contains("bằng số"), "A unit starting with a number must be rejected on create.");
    Ensure(!(await service.UpdateGoodsAsync(new GoodsUpdateRequest(water, marker + " nước", "1 chai", 10000, GoodsStatuses.Active))).Succeeded, "A unit starting with a number must be rejected on update.");

    // Receipts count immediately; issues need a reason and cannot go below zero.
    Ensure((await service.RecordStockMoveAsync(new StockMoveRequest(employeeId, DocumentTypes.Inbound, marker, [new(water, 10), new(towel, 2)]))).Succeeded, "Receipt must be recorded.");
    Ensure(await Stock(water) == 10 && await Stock(towel) == 2, "A receipt adds stock at once, no draft step.");
    Ensure(!(await service.RecordStockMoveAsync(new StockMoveRequest(employeeId, DocumentTypes.Outbound, null, [new(water, 1)]))).Succeeded, "An issue without a reason must be rejected.");
    var tooMany = await service.RecordStockMoveAsync(new StockMoveRequest(employeeId, DocumentTypes.Outbound, "Hàng hỏng", [new(water, 11)]));
    Ensure(!tooMany.Succeeded && tooMany.Error!.Contains("không đủ", StringComparison.OrdinalIgnoreCase), "An issue above stock must be rejected.");
    Ensure((await service.RecordStockMoveAsync(new StockMoveRequest(employeeId, DocumentTypes.Outbound, "Hàng hỏng", [new(water, 1)]))).Succeeded, "A valid issue must be recorded.");
    Ensure(await Stock(water) == 9, "Issue deducts stock.");
    Ensure(!(await service.RecordStockMoveAsync(new StockMoveRequest(employeeId, DocumentTypes.Sale, "x", [new(water, 1)]))).Succeeded, "Sales cannot be recorded as manual stock moves.");

    // Cash sale: deducts stock, one successful payment tied to the document, price from the catalog.
    var cashKey = Guid.NewGuid().ToString("N");
    var cash = await service.CreateSaleAsync(new SaleRequest(employeeId, [new(water, 2), new(water, 1), new(towel, 1)], PaymentMethods.Cash, cashKey));
    Ensure(cash.Succeeded, cash.Error ?? "Cash sale failed.");
    Ensure(await Stock(water) == 6 && await Stock(towel) == 1, "Cash sale deducts every line, duplicate lines merged.");
    var cashPayment = await db.ThanhToan.AsNoTracking().SingleAsync(x => x.MaPhieuKho == cash.Value);
    Ensure(cashPayment.TrangThai == PaymentStatuses.Succeeded && cashPayment.SoTien == 55000 && cashPayment.MaDangKy == null, "Cash sale records one paid charge at catalog prices.");
    Ensure(await db.ChiTietPhieuKho.CountAsync(x => x.MaPhieu == cash.Value) == 2, "Duplicate goods lines must merge into one.");
    var again = await service.CreateSaleAsync(new SaleRequest(employeeId, [new(water, 2), new(water, 1), new(towel, 1)], PaymentMethods.Cash, cashKey));
    Ensure(again.Succeeded && again.Value == cash.Value && await Stock(water) == 6, "Resubmitting the same request must not sell twice.");
    // A key reused with a different cart (Back button, stale form) must not silently return the old sale.
    var reused = await service.CreateSaleAsync(new SaleRequest(employeeId, [new(towel, 1)], PaymentMethods.Qr, cashKey));
    Ensure(!reused.Succeeded && await Stock(towel) == 1, "Reusing a request key with a different cart must be rejected, not mapped to the earlier sale.");
    Ensure(!(await service.CreateSaleAsync(new SaleRequest(employeeId, [new(water, 0)], PaymentMethods.Cash, Guid.NewGuid().ToString("N")))).Succeeded, "Quantity must be positive.");
    Ensure(!(await service.CreateSaleAsync(new SaleRequest(employeeId, [], PaymentMethods.Cash, Guid.NewGuid().ToString("N")))).Succeeded, "An empty cart cannot be sold.");
    var oversell = await service.CreateSaleAsync(new SaleRequest(employeeId, [new(towel, 2)], PaymentMethods.Cash, Guid.NewGuid().ToString("N")));
    Ensure(!oversell.Succeeded && oversell.Error!.Contains("không đủ", StringComparison.OrdinalIgnoreCase), "A sale above stock must be rejected.");

    // QR sale: nothing leaves stock until the money is confirmed.
    var qr = await service.CreateSaleAsync(new SaleRequest(employeeId, [new(water, 2)], PaymentMethods.Qr, Guid.NewGuid().ToString("N")));
    Ensure(qr.Succeeded && await Stock(water) == 6, "A pending QR sale must not deduct stock.");
    var otherEmployeeId = await db.NhanVien.Where(x => x.MaNhanVien != employeeId && x.TrangThai == "HoatDong").Select(x => x.MaNhanVien).FirstAsync();
    Ensure((await service.ConfirmSalePaymentAsync(qr.Value, otherEmployeeId)).Succeeded && await Stock(water) == 4, "Confirming the QR sale deducts stock.");
    Ensure((await db.ThanhToan.AsNoTracking().SingleAsync(x => x.MaPhieuKho == qr.Value)).MaNhanVien == otherEmployeeId
        && (await db.PhieuNhapXuatKho.AsNoTracking().SingleAsync(x => x.MaPhieu == qr.Value)).MaNhanVien == employeeId,
        "The money belongs to the shift of whoever confirmed it; the slip keeps the seller.");
    Ensure((await db.ThanhToan.AsNoTracking().SingleAsync(x => x.MaPhieuKho == qr.Value)).TrangThai == PaymentStatuses.Succeeded, "Confirmed QR sale is paid.");
    Ensure(!(await service.ConfirmSalePaymentAsync(qr.Value, employeeId)).Succeeded && await Stock(water) == 4, "A sale cannot be confirmed twice.");

    // Stock may run out between showing the QR and the customer paying.
    var lateQr = await service.CreateSaleAsync(new SaleRequest(employeeId, [new(water, 3)], PaymentMethods.Qr, Guid.NewGuid().ToString("N")));
    Ensure((await service.CreateSaleAsync(new SaleRequest(employeeId, [new(water, 2)], PaymentMethods.Cash, Guid.NewGuid().ToString("N")))).Succeeded && await Stock(water) == 2, "Cash sale meanwhile.");
    var lateConfirm = await service.ConfirmSalePaymentAsync(lateQr.Value, employeeId);
    Ensure(!lateConfirm.Succeeded && lateConfirm.Error!.Contains("không đủ", StringComparison.OrdinalIgnoreCase) && await Stock(water) == 2, "Confirmation re-checks stock.");
    Ensure((await service.CancelSaleAsync(lateQr.Value)).Succeeded, "A pending QR sale can be cancelled.");
    Ensure((await db.ThanhToan.AsNoTracking().SingleAsync(x => x.MaPhieuKho == lateQr.Value)).TrangThai == PaymentStatuses.Failed
        && (await db.PhieuNhapXuatKho.AsNoTracking().SingleAsync(x => x.MaPhieu == lateQr.Value)).TrangThai == DocumentStatuses.Cancelled, "Cancel marks the charge failed and the sale cancelled.");
    Ensure(!(await service.CancelSaleAsync(cash.Value)).Succeeded, "A paid sale cannot be cancelled.");

    // Two desks selling the last units at the same moment: exactly one wins.
    await using (var db1 = CreateDb())
    await using (var db2 = CreateDb())
    {
        var race = await Task.WhenAll(
            new WarehouseService(db1).CreateSaleAsync(new SaleRequest(employeeId, [new(water, 2)], PaymentMethods.Cash, Guid.NewGuid().ToString("N"))),
            new WarehouseService(db2).CreateSaleAsync(new SaleRequest(employeeId, [new(water, 2)], PaymentMethods.Cash, Guid.NewGuid().ToString("N"))));
        Ensure(race.Count(x => x.Succeeded) == 1 && await Stock(water) == 0, "Concurrent sales must never oversell.");
    }

    // Unpaid QR sales stay visible until someone confirms or cancels them, whatever day they were made.
    var waiting = await service.CreateSaleAsync(new SaleRequest(employeeId, [new(towel, 1)], PaymentMethods.Qr, Guid.NewGuid().ToString("N")));
    await db.PhieuNhapXuatKho.Where(x => x.MaPhieu == waiting.Value).ExecuteUpdateAsync(set => set.SetProperty(x => x.NgayLap, DateTime.Now.AddDays(-3)));
    Ensure((await service.ListPendingSalesAsync()).Any(x => x.MaPhieu == waiting.Value), "An unpaid QR sale from an earlier day must still be listed as pending.");
    var today = DateTimeOffset.UtcNow.ToOffset(TimeSpan.FromHours(7)).Date;
    var sales = await service.ListSalesAsync(today, today);
    Ensure(sales.Any(x => x.MaPhieu == cash.Value && x.TongTien == 55000 && x.SoMon == 4), "Today's sales list the cash sale with its total and item count.");
    var detail = await service.GetSaleAsync(qr.Value);
    Ensure(detail is not null && detail.Lines.Single().SoLuong == 2 && detail.PhuongThuc == PaymentMethods.Qr && detail.TrangThaiThanhToan == PaymentStatuses.Succeeded, "Sale detail shows lines and payment.");
    Ensure((await service.ListDocumentsAsync(null, null)).All(x => x.LoaiPhieu != DocumentTypes.Sale), "The stock document list shows receipts and issues; sales live on the sales page.");

    Console.WriteLine("warehouse and counter sales scenarios: PASS");
}
finally
{
    await CleanupAsync();
}

async Task CleanupAsync()
{
    await using var clean = CreateDb();
    var goods = await clean.HangHoa.Where(x => x.TenHang.StartsWith(marker)).Select(x => x.MaHangHoa).ToListAsync();
    var docs = await clean.ChiTietPhieuKho.Where(x => goods.Contains(x.MaHangHoa)).Select(x => x.MaPhieu).Distinct().ToListAsync();
    await clean.ThanhToan.Where(x => x.MaPhieuKho != null && docs.Contains(x.MaPhieuKho.Value)).ExecuteDeleteAsync();
    await clean.ChiTietPhieuKho.Where(x => docs.Contains(x.MaPhieu)).ExecuteDeleteAsync();
    await clean.PhieuNhapXuatKho.Where(x => docs.Contains(x.MaPhieu)).ExecuteDeleteAsync();
    await clean.HangHoa.Where(x => goods.Contains(x.MaHangHoa)).ExecuteDeleteAsync();
}

static void Ensure(bool condition, string message)
{
    if (!condition) throw new InvalidOperationException(message);
}
