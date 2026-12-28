using FitGym.Application.Features.CheckIns;
using FitGym.Application.Features.Members;
using FitGym.Application.Features.Registrations;
using FitGym.Application.Models;
using FitGym.Infrastructure.Features.CheckIns;
using FitGym.Infrastructure.Features.Equipment;
using FitGym.Infrastructure.Features.Members;
using FitGym.Infrastructure.Features.Payments;
using FitGym.Infrastructure.Features.Registrations;
using FitGym.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;

// Counter rules agreed on 23/12/2026: no overlapping memberships, no repeat entry within 5 minutes,
// and one winner when two desks act on the same payment or code at the same moment.
var connection = Environment.GetEnvironmentVariable("FITGYM_TEST_CONNECTION")
    ?? throw new InvalidOperationException("FITGYM_TEST_CONNECTION is required: point it at a restored copy, never at FitGymDev.");
var options = new DbContextOptionsBuilder<FitGymDbContext>().UseSqlServer(connection).Options;
var marker = "__FITGYM_COUNTER_RULES__" + Guid.NewGuid().ToString("N")[..8];
var failures = 0;
var phone = 910000000 + Random.Shared.Next(10000000);
await using var db = new FitGymDbContext(options);
try
{
    var account = new AppUser { UserName = marker, NormalizedUserName = marker.ToUpperInvariant(), SecurityStamp = marker, TrangThai = "HoatDong" };
    db.Users.Add(account); await db.SaveChangesAsync();
    var employee = new NhanVien { MaTaiKhoan = account.Id, HoTen = marker, ChucVu = "Test", NgayVaoLam = DateTime.Today, TrangThai = "HoatDong" };
    var month = new GoiTap { TenGoi = marker, ThoiHanThang = 1, GiaTien = 500000m, TrangThai = "HoatDong" };
    db.AddRange(employee, month); await db.SaveChangesAsync();

    // ---- Registration periods ----
    var today = DateTime.Today;
    var m1 = await MemberAsync();
    var first = await CreateAsync(m1, today, PaymentMethods.Cash);
    Check(first.Succeeded, "The first registration at the desk is accepted.");
    var overlap = await CreateAsync(m1, today.AddDays(3), PaymentMethods.Cash);
    Check(!overlap.Succeeded && overlap.Error!.Contains("Gia hạn"), "A period overlapping a valid package is refused and points to renewal.");
    var end = await db.DangKyGoiTap.AsNoTracking().Where(x => x.MaDangKy == first.Value).Select(x => x.NgayKetThuc).SingleAsync();
    Check(!(await CreateAsync(m1, end, PaymentMethods.Cash)).Succeeded, "The last day of the current package still counts as overlapping.");
    Check((await CreateAsync(m1, end.AddDays(1), PaymentMethods.Cash)).Succeeded, "A period starting the day after the current package is accepted.");

    // m1 already paid once, so cancelling keeps the profile (a never-paid profile is a draft and is deleted).
    var later70 = today.AddDays(70);
    var pending = await CreateAsync(m1, later70, PaymentMethods.Qr);
    Check(pending.Succeeded && !(await CreateAsync(m1, later70, PaymentMethods.Cash)).Succeeded, "An unpaid QR registration also blocks a second one for the same days.");
    Check((await UseAsync(c => new RegistrationService(c).CancelPendingAsync(pending.Value))).Succeeded
        && (await CreateAsync(m1, later70, PaymentMethods.Cash)).Succeeded, "Cancelling the unpaid registration frees the days.");

    var m3 = await MemberAsync();
    var race = await Task.WhenAll(CreateAsync(m3, today, PaymentMethods.Cash), CreateAsync(m3, today, PaymentMethods.Cash));
    Check(race.Count(x => x.Succeeded) == 1 && await db.DangKyGoiTap.CountAsync(x => x.MaHoiVien == m3) == 1,
        "Two desks registering the same member at once create one registration.");

    var walkInBefore = await db.DangKyGoiTap.CountAsync(x => x.MaNhanVien == employee.MaNhanVien && db.HoiVien.Any(h => h.MaHoiVien == x.MaHoiVien && h.LaHeThong));
    var pass1 = await UseAsync(c => new RegistrationService(c).SellDayPassAsync(employee.MaNhanVien, PaymentMethods.Cash, Guid.NewGuid().ToString("N")));
    var pass2 = await UseAsync(c => new RegistrationService(c).SellDayPassAsync(employee.MaNhanVien, PaymentMethods.Cash, Guid.NewGuid().ToString("N")));
    Check(pass1.Succeeded && pass2.Succeeded && walkInBefore == 0, "Two walk-in guests can buy a day pass on the same day.");

    // ---- Repeat entry ----
    var checkIns = new CheckInService(db);
    Check((await checkIns.RecordManualAsync(first.Value, "Test")).Succeeded, "The first desk entry is recorded.");
    var repeat = await checkIns.RecordManualAsync(first.Value, "Test");
    Check(!repeat.Succeeded && repeat.Error!.Contains("vừa vào"), "A second desk entry within 5 minutes needs a reason.");
    var newCode = await checkIns.RecordQrAsync(first.Value, Guid.NewGuid().ToString("N"));
    Check(!newCode.Succeeded && newCode.Error!.Contains("vừa vào"), "A fresh app code does not get around the 5-minute rule.");
    var withReason = await checkIns.RecordManualAsync(first.Value, "Test", "Quên đồ ngoài xe");
    Check(withReason.Succeeded && await db.LichSuCheckIn.AnyAsync(x => x.MaCheckIn == withReason.Value && x.LyDoVaoLai == "Quên đồ ngoài xe"),
        "Staff can let the member back in with a reason, and the reason is stored.");
    await db.LichSuCheckIn.Where(x => x.MaDangKy == first.Value).ExecuteUpdateAsync(s => s.SetProperty(x => x.ThoiGianVao, x => x.ThoiGianVao.AddMinutes(-6)));
    var later = await checkIns.RecordManualAsync(first.Value, "Test");
    Check(later.Succeeded && await db.LichSuCheckIn.AnyAsync(x => x.MaCheckIn == later.Value && x.LyDoVaoLai == null), "After 5 minutes a normal entry works again.");

    var raceReg = await db.DangKyGoiTap.Where(x => x.MaHoiVien == m3).Select(x => x.MaDangKy).SingleAsync();
    var code = Guid.NewGuid().ToString("N");
    var sameCode = await Task.WhenAll(ScanAsync(raceReg, code), ScanAsync(raceReg, code));
    Check(sameCode.Count(x => x.Succeeded) == 1, "One app code scanned at two desks at once opens once.");
    await db.LichSuCheckIn.Where(x => x.MaDangKy == raceReg).ExecuteDeleteAsync();
    var twoCodes = await Task.WhenAll(ScanAsync(raceReg, Guid.NewGuid().ToString("N")), ScanAsync(raceReg, Guid.NewGuid().ToString("N")));
    Check(twoCodes.Count(x => x.Succeeded) == 1 && await db.LichSuCheckIn.CountAsync(x => x.MaDangKy == raceReg) == 1,
        "Two different codes of one member scanned at once record one entry.");

    // ---- One QR payment, two desks ----
    var m4 = await MemberAsync();
    var qr = await CreateAsync(m4, today, PaymentMethods.Qr);
    var paymentId = await db.ThanhToan.Where(x => x.MaDangKy == qr.Value).Select(x => x.MaThanhToan).SingleAsync();
    var confirms = await Task.WhenAll(
        UseAsync(c => new MembershipPaymentConfirmation(c).ConfirmAsync(paymentId, employee.MaNhanVien)),
        UseAsync(c => new MembershipPaymentConfirmation(c).ConfirmAsync(paymentId, employee.MaNhanVien)));
    Check(confirms.Count(x => x.Succeeded) == 1 && await db.ThanhToan.CountAsync(x => x.MaDangKy == qr.Value && x.TrangThai == PaymentStatuses.Succeeded) == 1,
        "Two desks confirming the same QR payment: exactly one succeeds.");

    // ---- Money confirmed after the start day (rule agreed on 27/12/2026) ----
    var m5 = await MemberAsync();
    var lateQr = await CreateAsync(m5, today, PaymentMethods.Qr);
    await ShiftAsync(lateQr.Value, -5);
    var lateConfirm = await ConfirmAsync(lateQr.Value);
    var lateReg = await db.DangKyGoiTap.AsNoTracking().SingleAsync(x => x.MaDangKy == lateQr.Value);
    var full = RegistrationTerms.Calculate(today, 1, 0m);
    Check(lateConfirm.Succeeded && lateReg.NgayBatDau == today && lateReg.NgayKetThuc == full.EndDate && lateReg.TongTien == 500000m,
        "A payment confirmed 5 days late starts today and keeps the full month and the agreed price.");

    var m6 = await MemberAsync();
    var current = await CreateAsync(m6, today, PaymentMethods.Cash);
    var currentEnd = await db.DangKyGoiTap.AsNoTracking().Where(x => x.MaDangKy == current.Value).Select(x => x.NgayKetThuc).SingleAsync();
    var chained = await CreateAsync(m6, currentEnd.AddDays(1), PaymentMethods.Qr);
    await ShiftAsync(chained.Value, -40);
    var chainedConfirm = await ConfirmAsync(chained.Value);
    var chainedReg = await db.DangKyGoiTap.AsNoTracking().SingleAsync(x => x.MaDangKy == chained.Value);
    Check(chainedConfirm.Succeeded && chainedReg.NgayBatDau == currentEnd.AddDays(1) && chainedReg.NgayKetThuc == RegistrationTerms.Calculate(currentEnd.AddDays(1), 1, 0m).EndDate,
        "A late payment for a member who still has a package starts the day after that package.");

    // A stale request and a new one for the same days: both get paid, the second one moves behind the first.
    var mTwo = await MemberAsync();
    var stale = await CreateAsync(mTwo, today, PaymentMethods.Qr);
    await ShiftAsync(stale.Value, -56);
    var fresh = await CreateAsync(mTwo, today, PaymentMethods.Qr);
    Check(fresh.Succeeded && (await ConfirmAsync(stale.Value)).Succeeded && (await ConfirmAsync(fresh.Value)).Succeeded, "Both payments of one member can be confirmed.");
    var both = await db.DangKyGoiTap.AsNoTracking().Where(x => x.MaHoiVien == mTwo).OrderBy(x => x.NgayBatDau).ToListAsync();
    Check(both.Count == 2 && both[0].NgayBatDau == today && both[1].NgayBatDau == both[0].NgayKetThuc.AddDays(1), "Two confirmed packages never cover the same day.");

    // A short gap before a later package is not enough, a long one is used.
    var mGap = await MemberAsync();
    var gap = await CreateAsync(mGap, today, PaymentMethods.Qr);
    await ShiftAsync(gap.Value, -7);
    var farAhead = await CreateAsync(mGap, today.AddDays(60), PaymentMethods.Cash);
    Check(farAhead.Succeeded && (await ConfirmAsync(gap.Value)).Succeeded
        && await db.DangKyGoiTap.AnyAsync(x => x.MaDangKy == gap.Value && x.NgayBatDau == today), "A package that starts much later does not push a late payment behind it.");

    var m7 = await MemberAsync();
    var onTime = await CreateAsync(m7, today.AddDays(4), PaymentMethods.Qr);
    Check((await ConfirmAsync(onTime.Value)).Succeeded && (await db.DangKyGoiTap.AsNoTracking().SingleAsync(x => x.MaDangKy == onTime.Value)).NgayBatDau == today.AddDays(4),
        "A payment confirmed before the start day keeps the chosen dates.");

    var stalePass = await UseAsync(c => new RegistrationService(c).SellDayPassAsync(employee.MaNhanVien, PaymentMethods.Qr, Guid.NewGuid().ToString("N")));
    await ShiftAsync(stalePass.Value, -1);
    var staleConfirm = await ConfirmAsync(stalePass.Value);
    Check(!staleConfirm.Succeeded && staleConfirm.Error!.Contains("Vé ngày")
        && await db.ThanhToan.AsNoTracking().AnyAsync(x => x.MaDangKy == stalePass.Value && x.TrangThai == PaymentStatuses.Pending),
        "A day pass whose day is over can no longer be confirmed and stays pending.");

    // ---- The app user name is the phone number, so both change together ----
    var members = new MemberService(db);
    var m8 = await MemberAsync(); var m9 = await MemberAsync();
    var phone8 = await db.HoiVien.Where(x => x.MaHoiVien == m8).Select(x => x.SoDienThoai).SingleAsync();
    var app8 = new AppUser { UserName = phone8, NormalizedUserName = phone8, SecurityStamp = marker, TrangThai = "HoatDong" };
    var taken = new AppUser { UserName = "0" + phone++, SecurityStamp = marker, TrangThai = "HoatDong" }; taken.NormalizedUserName = taken.UserName;
    db.Users.AddRange(app8, taken); await db.SaveChangesAsync();
    await db.HoiVien.Where(x => x.MaHoiVien == m8).ExecuteUpdateAsync(s => s.SetProperty(x => x.MaTaiKhoan, app8.Id));
    db.ChangeTracker.Clear();
    MemberUpdateRequest Edit(int id, string newPhone, DateTime? birth = null, DateTime? joined = null) =>
        new(id, marker, birth, null, null, newPhone, joined ?? DateTime.Today, "HoatDong");
    var newPhone = "0" + phone++;
    Check((await members.UpdateAsync(Edit(m8, newPhone))).Succeeded
        && await db.Users.AsNoTracking().AnyAsync(x => x.Id == app8.Id && x.UserName == newPhone && x.NormalizedUserName == newPhone),
        "Changing a member's phone also changes the app user name.");
    db.ChangeTracker.Clear();
    var refused = await members.UpdateAsync(Edit(m8, taken.UserName!));
    db.ChangeTracker.Clear();
    Check(!refused.Succeeded && await db.HoiVien.AsNoTracking().AnyAsync(x => x.MaHoiVien == m8 && x.SoDienThoai == newPhone),
        "A phone that is already another account's user name is refused and nothing changes.");
    Check((await members.UpdateAsync(Edit(m9, "0" + phone++))).Succeeded, "A member without an app account can change phone.");
    db.ChangeTracker.Clear();

    // ---- Dates typed by hand ----
    var m9Phone = await db.HoiVien.Where(x => x.MaHoiVien == m9).Select(x => x.SoDienThoai).SingleAsync();
    foreach (var bad in new[] { Edit(m9, m9Phone, birth: new DateTime(1700, 1, 1)), Edit(m9, m9Phone, joined: new DateTime(2099, 1, 1)), Edit(m9, m9Phone, joined: new DateTime(1900, 1, 1)) })
    {
        var result = await members.UpdateAsync(bad); db.ChangeTracker.Clear();
        Check(!result.Succeeded && result.Error!.StartsWith("Ngày"), $"Impossible member dates are refused ({bad.NgaySinh:yyyy} / {bad.NgayThamGia:yyyy}).");
    }
    var farStart = await CreateAsync(m9, new DateTime(2999, 1, 1), PaymentMethods.Cash);
    Check(!farStart.Succeeded && farStart.Error!.Contains("Ngày bắt đầu"), "A package cannot start centuries from now.");
    var noDate = await CreateAsync(m9, DateTime.MaxValue.Date, PaymentMethods.Cash);
    Check(!noDate.Succeeded && !noDate.Error!.Contains("Parameter"), "Refusals never show programming terms.");
    var machines = new EquipmentService(db);
    Check(!(await machines.CreateAsync(new(marker, "Test", new DateTime(1700, 1, 1)))).Succeeded, "A purchase date in 1700 is refused.");
    var machine = await machines.CreateAsync(new(marker, "Test", today.AddDays(-10)));
    Check(!(await machines.AddMaintenanceAsync(new(machine.Value, employee.MaNhanVien, today.AddDays(-11), "Test", 0))).Succeeded
        && (await machines.AddMaintenanceAsync(new(machine.Value, employee.MaNhanVien, today.AddDays(-10), "Test", 0))).Succeeded,
        "Maintenance cannot be dated before the purchase.");

    Console.WriteLine(failures == 0 ? "counter rules scenarios: PASS" : $"counter rules scenarios: FAIL ({failures})");

    async Task<int> MemberAsync()
    {
        var member = new HoiVien { HoTen = marker, SoDienThoai = "0" + phone++, NgayThamGia = DateTime.Today, TrangThai = "HoatDong" };
        db.HoiVien.Add(member); await db.SaveChangesAsync();
        return member.MaHoiVien;
    }
    Task<FitGym.Application.Common.OperationResult<int>> CreateAsync(int memberId, DateTime start, string method) =>
        UseAsync(c => new RegistrationService(c).CreateAsync(new RegistrationCreateRequest(memberId, month.MaGoiTap, employee.MaNhanVien, start, method)));
    Task ShiftAsync(int registrationId, int days) => db.DangKyGoiTap.Where(x => x.MaDangKy == registrationId)
        .ExecuteUpdateAsync(s => s.SetProperty(x => x.NgayBatDau, x => x.NgayBatDau.AddDays(days)).SetProperty(x => x.NgayKetThuc, x => x.NgayKetThuc.AddDays(days)));
    async Task<FitGym.Application.Common.OperationResult> ConfirmAsync(int registrationId)
    {
        var id = await db.ThanhToan.Where(x => x.MaDangKy == registrationId).Select(x => x.MaThanhToan).SingleAsync();
        return await UseAsync(c => new MembershipPaymentConfirmation(c).ConfirmAsync(id, employee.MaNhanVien));
    }
    Task<FitGym.Application.Common.OperationResult<int>> ScanAsync(int registrationId, string codeId) =>
        UseAsync(c => new CheckInService(c).RecordQrAsync(registrationId, codeId));
}
finally
{
    db.ChangeTracker.Clear();
    await db.LichSuBaoTri.Where(x => db.ThietBi.Any(t => t.MaThietBi == x.MaThietBi && t.TenThietBi == marker)).ExecuteDeleteAsync();
    await db.ThietBi.Where(x => x.TenThietBi == marker).ExecuteDeleteAsync();
    var regs = db.DangKyGoiTap.Where(x => db.HoiVien.Any(m => m.MaHoiVien == x.MaHoiVien && m.HoTen == marker) || db.NhanVien.Any(n => n.MaNhanVien == x.MaNhanVien && n.HoTen == marker)).Select(x => x.MaDangKy).ToList();
    await db.LichSuCheckIn.Where(x => regs.Contains(x.MaDangKy)).ExecuteDeleteAsync();
    await db.ThanhToan.Where(x => x.MaDangKy != null && regs.Contains(x.MaDangKy.Value)).ExecuteDeleteAsync();
    await db.DangKyGoiTap.Where(x => regs.Contains(x.MaDangKy)).ExecuteDeleteAsync();
    await db.HoiVien.Where(x => x.HoTen == marker).ExecuteDeleteAsync();
    await db.GoiTap.Where(x => x.TenGoi == marker).ExecuteDeleteAsync();
    await db.NhanVien.Where(x => x.HoTen == marker).ExecuteDeleteAsync();
    await db.Users.Where(x => x.SecurityStamp == marker).ExecuteDeleteAsync();
}
return failures == 0 ? 0 : 1;

// Each simulated desk gets its own connection, as two web requests would.
async Task<T> UseAsync<T>(Func<FitGymDbContext, Task<T>> action)
{
    await using var context = new FitGymDbContext(options);
    return await action(context);
}

void Check(bool condition, string message)
{
    Console.WriteLine($"{(condition ? "PASS" : "FAIL")} {message}");
    if (!condition) failures++;
}
