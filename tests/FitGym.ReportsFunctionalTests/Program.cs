using FitGym.Application.Features.Warehouse;
using FitGym.Application.Features.Registrations;
using FitGym.Application.Models;
using FitGym.Infrastructure.Features.Reports;
using FitGym.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;

const string marker = "__FITGYM_REPORT_TEST__";
var connectionString = Environment.GetEnvironmentVariable("FITGYM_TEST_CONNECTION")
    ?? "Server=.\\SQLEXPRESS;Database=FitGymDev;Trusted_Connection=True;TrustServerCertificate=True;MultipleActiveResultSets=true";
var options = new DbContextOptionsBuilder<FitGymDbContext>().UseSqlServer(connectionString).Options;
await using var db = new FitGymDbContext(options);
await CleanupAsync();
try
{
    var day = DateTime.UtcNow.AddHours(7).Date;
    var member = new HoiVien { HoTen = marker, SoDienThoai = "0900000022", NgayThamGia = day, TrangThai = "HoatDong" };
    var package = new GoiTap { TenGoi = marker, ThoiHanThang = 1, GiaTien = 100m, TrangThai = "HoatDong" };
    db.AddRange(member, package);
    await db.SaveChangesAsync();
    var registration = new DangKyGoiTap { MaHoiVien = member.MaHoiVien, MaGoiTap = package.MaGoiTap, NgayBatDau = day, NgayKetThuc = day.AddDays(30), TongTien = 100m, TrangThai = RegistrationStatuses.Active };
    db.DangKyGoiTap.Add(registration);
    await db.SaveChangesAsync();
    db.ThanhToan.AddRange(
        new ThanhToan { MaDangKy = registration.MaDangKy, MaYeuCau = marker + "1", SoTien = 100m, NgayThanhToan = day.AddMinutes(1).AddHours(-7), PhuongThuc = PaymentMethods.Cash, TrangThai = PaymentStatuses.Succeeded },
        new ThanhToan { MaDangKy = registration.MaDangKy, MaYeuCau = marker + "2", SoTien = 200m, NgayThanhToan = day.AddHours(-7), PhuongThuc = PaymentMethods.Qr, TrangThai = PaymentStatuses.Pending },
        new ThanhToan { MaDangKy = registration.MaDangKy, MaYeuCau = marker + "3", SoTien = 300m, NgayThanhToan = day.AddMinutes(-1).AddHours(-7), PhuongThuc = PaymentMethods.Qr, TrangThai = PaymentStatuses.Succeeded });
    await db.SaveChangesAsync();
    // A paid counter sale: goods revenue is reported on its own and never mixed into package revenue.
    var goods = new HangHoa { TenHang = marker, DonViTinh = "chai", GiaBan = 20m, TrangThai = "HoatDong" };
    db.HangHoa.Add(goods);
    var employee = await db.NhanVien.Select(x => x.MaNhanVien).FirstAsync();
    var sale = new PhieuNhapXuatKho { MaNhanVien = employee, LoaiPhieu = DocumentTypes.Sale, NgayLap = day.AddHours(9), TrangThai = DocumentStatuses.Confirmed };
    db.PhieuNhapXuatKho.Add(sale);
    await db.SaveChangesAsync();
    db.ChiTietPhieuKho.Add(new ChiTietPhieuKho { MaPhieu = sale.MaPhieu, MaHangHoa = goods.MaHangHoa, SoLuong = 2, DonGia = 20m });
    db.ThanhToan.Add(new ThanhToan { MaPhieuKho = sale.MaPhieu, MaYeuCau = marker + "4", SoTien = 40m, NgayThanhToan = day.AddMinutes(2).AddHours(-7), PhuongThuc = PaymentMethods.Cash, TrangThai = PaymentStatuses.Succeeded });
    await db.SaveChangesAsync();
    var service = new ReportService(db);
    var daily = await service.GetAsync(day, day, "day", 5);
    Ensure(daily.Transactions.Any(x => x.Amount == 100m), "VN midnight +1 minute must be included.");
    Ensure(daily.Transactions.All(x => x.Amount != 300m), "VN midnight -1 minute must be excluded.");
    Ensure(daily.PendingQrRequests >= 1, "Pending QR must be counted separately.");
    Ensure(daily.RevenueBuckets.Sum(x => x.Amount) == daily.Revenue, "Revenue buckets must sum to total.");
    Ensure(daily.Methods.Sum(x => x.Amount) == daily.Revenue, "Payment method totals must match revenue.");
    Ensure(daily.Packages.Single(x => x.Label == marker).Amount == 100m, "Pending QR must not enter package revenue.");
    Ensure(daily.GoodsRevenue >= 40m && daily.GoodsTransactions >= 1, "Paid counter sales must be reported as goods revenue.");
    Ensure(daily.TopGoods.Any(x => x.Label == marker && x.Count == 2 && x.Amount == 40m), "Best sellers must list the goods with quantity and amount.");
    Ensure(daily.Packages.Sum(x => x.Amount) == daily.Revenue, "Goods sales must never enter package revenue.");
    var monthly = await service.GetAsync(day.AddDays(-1), day, "month", 5);
    Ensure(monthly.RevenueBuckets.Sum(x => x.Amount) == monthly.Revenue, "Monthly buckets must sum to total.");
    Console.WriteLine("reports functional scenarios: PASS");
}
finally { await CleanupAsync(); }

async Task CleanupAsync()
{
    db.ThanhToan.RemoveRange(db.ThanhToan.Where(x => x.MaYeuCau.StartsWith(marker)));
    await db.SaveChangesAsync();
    var goodsIds = await db.HangHoa.Where(x => x.TenHang == marker).Select(x => x.MaHangHoa).ToListAsync();
    var saleIds = await db.ChiTietPhieuKho.Where(x => goodsIds.Contains(x.MaHangHoa)).Select(x => x.MaPhieu).ToListAsync();
    await db.ChiTietPhieuKho.Where(x => saleIds.Contains(x.MaPhieu)).ExecuteDeleteAsync();
    await db.PhieuNhapXuatKho.Where(x => saleIds.Contains(x.MaPhieu)).ExecuteDeleteAsync();
    await db.HangHoa.Where(x => goodsIds.Contains(x.MaHangHoa)).ExecuteDeleteAsync();
    var packageIds = await db.GoiTap.Where(x => x.TenGoi == marker).Select(x => x.MaGoiTap).ToListAsync();
    db.DangKyGoiTap.RemoveRange(db.DangKyGoiTap.Where(x => packageIds.Contains(x.MaGoiTap)));
    await db.SaveChangesAsync();
    db.GoiTap.RemoveRange(db.GoiTap.Where(x => x.TenGoi == marker));
    db.HoiVien.RemoveRange(db.HoiVien.Where(x => x.HoTen == marker));
    await db.SaveChangesAsync();
}

static void Ensure(bool condition, string message)
{
    if (!condition) throw new InvalidOperationException(message);
}
