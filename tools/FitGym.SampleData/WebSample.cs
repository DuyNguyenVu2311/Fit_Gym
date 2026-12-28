// DỮ LIỆU MẪU cho trang web quản lý (database dev): khoảng 2 tháng hội viên, đăng ký, gia hạn, thanh toán, check-in,
// vé ngày, bán hàng, ca làm, bảo lưu, thiết bị; 120 hội viên, 8 người có kế hoạch tập. Mọi giá trị là giả định, không phải số liệu thật.
// Chạy lại được: xoá các dòng mang dấu mẫu (SĐT 0988..., mã yêu cầu MAUWEB-, ghi chú "Dữ liệu mẫu", tên thiết bị/khuyến mãi mẫu).
using FitGym.Application.Features.CheckIns;
using FitGym.Application.Features.Equipment;
using FitGym.Application.Features.Freezes;
using FitGym.Application.Features.Members;
using FitGym.Application.Features.Promotions;
using FitGym.Application.Features.Registrations;
using FitGym.Application.Features.Training;
using FitGym.Application.Features.Warehouse;
using FitGym.Application.Models;
using FitGym.Infrastructure.Features.Training;
using FitGym.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;

static class WebSample
{
    const string Phone = "0988";
    const string Note = "Dữ liệu mẫu";
    const string Key = "MAUWEB-";
    const string Promo = "Ưu đãi tháng 12 (dữ liệu mẫu)";
    static readonly (string Name, string Kind, string Status)[] Machines =
    [
        ("Máy chạy bộ 01 (mẫu)", "Cardio", EquipmentStatuses.Active), ("Máy chạy bộ 02 (mẫu)", "Cardio", EquipmentStatuses.UnderMaintenance),
        ("Xe đạp tập 01 (mẫu)", "Cardio", EquipmentStatuses.Active), ("Máy chèo thuyền (mẫu)", "Cardio", EquipmentStatuses.Retired),
        ("Khung squat 01 (mẫu)", "Chân", EquipmentStatuses.Active), ("Máy đạp đùi (mẫu)", "Chân", EquipmentStatuses.Active),
        ("Máy kéo xô (mẫu)", "Lưng", EquipmentStatuses.Active), ("Ghế đẩy ngực 01 (mẫu)", "Ngực và vai", EquipmentStatuses.Active),
        ("Bộ tạ đơn 2-30 kg (mẫu)", "Tạ tự do", EquipmentStatuses.Active), ("Máy kéo cáp đôi (mẫu)", "Lưng", EquipmentStatuses.UnderMaintenance)
    ];

    public static async Task RunAsync(FitGymDbContext db)
    {
        await RemoveAsync(db);
        var rng = new Random(2026);
        var now = DateTime.Now;
        var today = now.Date;
        var first = today.AddDays(-62);

        async Task<int> Employee(string user) => await (from e in db.NhanVien join u in db.Users on e.MaTaiKhoan equals u.Id
                                                        where u.UserName == user select e.MaNhanVien).FirstAsync();
        var morning = await Employee("Fit_Gym1");
        var evening = await Employee("Fit_Gym2");
        var manager = await Employee("admin");
        int Desk(int hour) => hour < 14 ? morning : evening;
        var month1 = await db.GoiTap.FirstAsync(x => x.ThoiHanThang == 1 && x.TrangThai == "HoatDong");
        var month3 = await db.GoiTap.FirstAsync(x => x.ThoiHanThang == 3 && x.TrangThai == "HoatDong");
        var dayPass = await db.GoiTap.FirstAsync(x => x.ThoiHanThang == 0 && x.ThoiHanNgay > 0 && x.TrangThai == "HoatDong");
        var walkIn = await db.HoiVien.Where(x => x.LaHeThong).Select(x => x.MaHoiVien).FirstAsync();

        DateTime At(DateTime day, double from, double to) => day.AddMinutes(rng.Next((int)(from * 60), (int)(to * 60)));
        // Peaks before work and after work, a small lunch crowd.
        DateTime Visit(DateTime day) => rng.NextDouble() switch { < .3 => At(day, 5.5, 8.5), < .42 => At(day, 11, 13.5), _ => At(day, 16.5, 21.5) };
        string Method(double cash) => rng.NextDouble() < cash ? PaymentMethods.Cash : PaymentMethods.Qr;
        // Payments are stored in UTC; local times in this file are Vietnam time.
        ThanhToan Pay(int? registration, int? document, decimal amount, DateTime local, string method, string status = PaymentStatuses.Succeeded) => new()
        {
            MaDangKy = registration, MaPhieuKho = document, MaNhanVien = Desk(local.Hour), SoTien = amount, NgayThanhToan = local.AddHours(-7),
            PhuongThuc = method, TrangThai = status, MaYeuCau = Key + Guid.NewGuid().ToString("N")
        };
        DateTime Past(DateTime t) => t <= now ? t : now.AddMinutes(-rng.Next(5, 90));

        var monthStart = new DateTime(today.Year, today.Month, 1);
        var promo = new KhuyenMai
        {
            TenKhuyenMai = Promo, MaGoiTap = month3.MaGoiTap, PhanTramGiam = 10, NgayBatDau = monthStart,
            NgayKetThuc = monthStart.AddMonths(1).AddDays(-1), TrangThai = PromotionStatuses.Active
        };
        db.KhuyenMai.Add(promo);

        // Members: 120 people who joined over the last 3 months; the first two registered today and still owe a QR payment.
        string[] family = ["Nguyễn", "Trần", "Lê", "Phạm", "Hoàng", "Huỳnh", "Phan", "Vũ", "Võ", "Đặng", "Bùi", "Đỗ", "Hồ", "Ngô", "Dương"];
        string[] maleMid = ["Văn", "Minh", "Quốc", "Đức", "Gia", "Hoàng", "Thanh", "Tuấn"];
        string[] male = ["An", "Bình", "Cường", "Dũng", "Hải", "Hiếu", "Khang", "Long", "Nam", "Phong", "Quân", "Sơn", "Tài", "Thắng", "Trí", "Vinh"];
        string[] femaleMid = ["Thị", "Ngọc", "Thu", "Bảo", "Minh", "Khánh", "Phương", "Mỹ"];
        string[] female = ["Anh", "Châu", "Hà", "Hân", "Hương", "Lan", "Linh", "My", "Ngân", "Nhi", "Quyên", "Trang", "Uyên", "Vy", "Yến"];
        var members = Enumerable.Range(0, 120).Select(i =>
        {
            var man = rng.Next(2) == 0;
            return new HoiVien
            {
                HoTen = $"{family[rng.Next(family.Length)]} {(man ? maleMid[rng.Next(maleMid.Length)] : femaleMid[rng.Next(femaleMid.Length)])} {(man ? male[rng.Next(male.Length)] : female[rng.Next(female.Length)])}",
                GioiTinh = man ? "Nam" : "Nữ", NgaySinh = new DateTime(rng.Next(1975, 2006), rng.Next(1, 13), rng.Next(1, 29)),
                SoDienThoai = $"{Phone}{i:D6}", NgayThamGia = i < 2 ? today : today.AddDays(-rng.Next(1, 92)), TrangThai = MemberStatuses.Active
            };
        }).ToList();
        db.HoiVien.AddRange(members);
        await db.SaveChangesAsync();

        // Registrations: first package on the join day, renewals paid a few days before the old one ends.
        var registrations = new List<DangKyGoiTap>();
        foreach (var (member, i) in members.Select((m, i) => (m, i)))
        {
            if (i < 2)
            {
                var terms = RegistrationTerms.Calculate(today, month1.ThoiHanThang, month1.GiaTien);
                var pending = new DangKyGoiTap
                {
                    MaHoiVien = member.MaHoiVien, MaGoiTap = month1.MaGoiTap, MaNhanVien = Desk(now.Hour), NgayBatDau = terms.StartDate,
                    NgayKetThuc = terms.EndDate, TongTien = terms.Total, TrangThai = RegistrationStatuses.PendingPayment
                };
                db.DangKyGoiTap.Add(pending);
                await db.SaveChangesAsync();
                db.ThanhToan.Add(Pay(pending.MaDangKy, null, terms.Total, now.AddMinutes(-rng.Next(5, 60)), PaymentMethods.Qr, PaymentStatuses.Pending));
                continue;
            }
            DangKyGoiTap? previous = null;
            var package = rng.NextDouble() < .55 ? month1 : month3;
            while (true)
            {
                if (previous is not null && rng.NextDouble() < .2) package = month3;
                var start = previous is null ? member.NgayThamGia : previous.NgayKetThuc.AddDays(1);
                var paidDay = previous is null ? member.NgayThamGia : previous.NgayKetThuc.AddDays(-rng.Next(0, 4));
                if (paidDay > today) break;
                var terms = RegistrationTerms.Calculate(start, package.ThoiHanThang, package.GiaTien);
                var promoted = package == month3 && paidDay >= promo.NgayBatDau;
                var paidAt = Past(At(paidDay, 7, 20.5));
                var registration = new DangKyGoiTap
                {
                    MaDangKyGoc = previous?.MaDangKy, MaHoiVien = member.MaHoiVien, MaGoiTap = package.MaGoiTap, MaNhanVien = Desk(paidAt.Hour),
                    NgayBatDau = terms.StartDate, NgayKetThuc = terms.EndDate, TrangThai = RegistrationStatuses.Active,
                    TongTien = promoted ? terms.Total * 0.9m : terms.Total, GiaGoc = promoted ? terms.Total : null, MaKhuyenMai = promoted ? promo.MaKhuyenMai : null
                };
                db.DangKyGoiTap.Add(registration);
                await db.SaveChangesAsync();
                db.ThanhToan.Add(Pay(registration.MaDangKy, null, registration.TongTien, paidAt, Method(.6)));
                registrations.Add(registration);
                // About a third let the package lapse instead of renewing.
                if (registration.NgayKetThuc >= today || rng.NextDouble() < .35) break;
                previous = registration;
            }
        }
        await db.SaveChangesAsync();

        // Freezes on 3-month packages: two approved (end date moved), two waiting, one rejected.
        var freezable = registrations.Where(x => x.MaGoiTap == month3.MaGoiTap && x.NgayBatDau <= today.AddDays(-35) && x.NgayKetThuc >= today.AddDays(20)).Take(5).ToList();
        (int Start, int Days, string Status, string Reason)[] plan =
            [(-12, 10, FreezeStatuses.Approved, "Đi công tác Hà Nội"), (-30, 7, FreezeStatuses.Approved, "Chấn thương cổ chân"),
             (2, 14, FreezeStatuses.Pending, "Về quê dịp cuối năm"), (5, 7, FreezeStatuses.Pending, "Ôn thi học kỳ"),
             (-5, 30, FreezeStatuses.Rejected, "Nghỉ phép dài ngày")];
        var frozen = new List<(int Registration, DateTime From, DateTime To)>();
        foreach (var (registration, f) in freezable.Zip(plan))
        {
            var start = today.AddDays(f.Start);
            var asked = start.AddDays(-rng.Next(1, 4)).AddHours(9).AddHours(-7);
            db.BaoLuu.Add(new BaoLuu
            {
                MaDangKy = registration.MaDangKy, NgayBatDau = start, SoNgay = f.Days, LyDo = f.Reason, TrangThai = f.Status,
                MaNguoiTao = morning, NgayTao = asked,
                MaNguoiDuyet = f.Status == FreezeStatuses.Pending ? null : manager, NgayDuyet = f.Status == FreezeStatuses.Pending ? null : asked.AddHours(5)
            });
            if (f.Status != FreezeStatuses.Approved) continue;
            registration.NgayKetThuc = registration.NgayKetThuc.AddDays(f.Days);
            frozen.Add((registration.MaDangKy, start, start.AddDays(f.Days - 1)));
        }
        await db.SaveChangesAsync();

        // Eight members follow a 4-week plan that started 3 weeks ago; their gym visits are their logged sessions.
        var thisMonday = today.AddDays(-(((int)today.DayOfWeek + 6) % 7));
        var planStart = thisMonday.AddDays(-21);
        var trainees = registrations.Where(x => x.NgayBatDau <= planStart && x.NgayKetThuc >= today && !frozen.Any(f => f.Registration == x.MaDangKy))
            .GroupBy(x => x.MaHoiVien).Select(g => g.First()).Take(8).ToList();
        int[] daysPerWeek = [3, 4, 3, 5, 2, 4, 3, 4];
        int[] minutes = [45, 60, 60, 75, 45, 60, 30, 60];
        var plans = new PlanSuggestionService(db);
        var exercises = await db.BaiTap.AsNoTracking().ToDictionaryAsync(x => x.MaBaiTap);
        var sessionsLogged = 0;
        for (var k = 0; k < trainees.Count; k++)
        {
            var registration = trainees[k];
            db.HoSoTapLuyen.Add(new HoSoTapLuyen
            {
                MaHoiVien = registration.MaHoiVien, MucTieu = OnboardingOptions.Goals[k % OnboardingOptions.Goals.Length], TrinhDo = OnboardingOptions.Levels[k % 3],
                SoNgayTuan = daysPerWeek[k], SoPhutBuoi = minutes[k], NoiTap = "PhongGym", DaKhaiBaoDungCu = true,
        DungCu = EquipmentCodes.All.Select(x => new HoSoDungCu { MaDungCu = x }).ToList()
            });
            await db.SaveChangesAsync();
            var planId = (await plans.SuggestAsync(registration.MaHoiVien, planStart, planStart.AddDays(27))).Value;
            var applied = await plans.ApplyAsync(registration.MaHoiVien, planId);
            if (!applied.Succeeded) throw new InvalidOperationException(applied.Error);
            var details = await db.ChiTietKeHoach.AsNoTracking().Where(x => x.MaKeHoach == planId).OrderBy(x => x.ThuTu).ToListAsync();
            var lifts = new Dictionary<int, Lift>();
            foreach (var session in await db.BuoiTap.Where(x => x.MaKeHoach == planId && x.NgayTap < today).OrderBy(x => x.NgayTap).ToListAsync())
            {
                if (rng.NextDouble() < .15) continue; // missed session
                var began = Visit(session.NgayTap);
                db.LichSuCheckIn.Add(new LichSuCheckIn { MaDangKy = registration.MaDangKy, ThoiGianVao = began, PhuongThuc = CheckInMethods.QrCode, TrangThai = CheckInStatuses.Succeeded });
                var clock = began.AddMinutes(5).AddHours(-7); // set times are stored in UTC like the app does
                foreach (var d in details.Where(x => x.ThuTrongTuan == ((int)session.NgayTap.DayOfWeek + 6) % 7 + 1))
                {
                    var lift = lifts.TryGetValue(d.MaBaiTap, out var s) ? s : lifts[d.MaBaiTap] = Lift.Start(exercises[d.MaBaiTap], d);
                    var kg = lift.Kg;
                    var results = lift.Session(d, rng);
                    for (var i = 0; i < results.Count; i++)
                    {
                        clock = clock.AddSeconds(40 + (i == 0 ? 60 : d.NghiGiay) + rng.Next(0, 30));
                        db.ChiTietBuoiTap.Add(new ChiTietBuoiTap
                        {
                            MaBuoiTap = session.MaBuoiTap, MaBaiTap = d.MaBaiTap, HiepSo = i + 1, ThoiDiem = clock,
                            SoLan = results[i], KhoiLuongKg = kg
                        });
                    }
                }
                session.TrangThai = SessionStatuses.Completed;
                session.ThoiLuongPhut = (int)Math.Round((clock - began.AddHours(-7)).TotalMinutes) + 3;
                sessionsLogged++;
            }
            await db.SaveChangesAsync();
        }

        // Other visits: each member comes 2-5 days a week while the package is usable; face scans sometimes fail first.
        var traineeIds = trainees.Select(x => x.MaHoiVien).ToHashSet();
        var visitsPerWeek = members.ToDictionary(x => x.MaHoiVien, _ => rng.Next(2, 6));
        var checkIns = 0;
        foreach (var registration in registrations)
            for (var day = registration.NgayBatDau < first ? first : registration.NgayBatDau; day <= registration.NgayKetThuc && day <= today; day = day.AddDays(1))
            {
                if (traineeIds.Contains(registration.MaHoiVien) && day >= planStart) continue;
                if (frozen.Any(f => f.Registration == registration.MaDangKy && day >= f.From && day <= f.To)) continue;
                if (rng.NextDouble() >= visitsPerWeek[registration.MaHoiVien] / 7.0) continue;
                var at = Visit(day);
                if (at > now) continue;
                var method = rng.NextDouble() switch { < .55 => CheckInMethods.QrCode, < .85 => CheckInMethods.Face, _ => CheckInMethods.Manual };
                if (method == CheckInMethods.Face && rng.NextDouble() < .08)
                    db.LichSuCheckIn.Add(new LichSuCheckIn { MaDangKy = registration.MaDangKy, ThoiGianVao = at.AddMinutes(-1), PhuongThuc = method, TrangThai = CheckInStatuses.FaceFailed });
                db.LichSuCheckIn.Add(new LichSuCheckIn { MaDangKy = registration.MaDangKy, ThoiGianVao = at, PhuongThuc = method, TrangThai = CheckInStatuses.Succeeded });
                checkIns++;
            }
        await db.SaveChangesAsync();

        // Walk-in day passes: 0-2 on weekdays, 0-3 at weekends, each entered by hand at the desk.
        var passes = new List<(DangKyGoiTap Registration, DateTime At)>();
        for (var day = first; day <= today; day = day.AddDays(1))
        {
            var count = rng.Next(0, day.DayOfWeek is DayOfWeek.Saturday or DayOfWeek.Sunday ? 4 : 3);
            for (var i = 0; i < count; i++)
            {
                var at = Visit(day);
                if (at > now) continue;
                var terms = RegistrationTerms.CalculateDays(day, dayPass.ThoiHanNgay!.Value, dayPass.GiaTien);
                var registration = new DangKyGoiTap
                {
                    MaHoiVien = walkIn, MaGoiTap = dayPass.MaGoiTap, MaNhanVien = Desk(at.Hour), NgayBatDau = terms.StartDate,
                    NgayKetThuc = terms.EndDate, TongTien = terms.Total, TrangThai = RegistrationStatuses.Active
                };
                db.DangKyGoiTap.Add(registration);
                passes.Add((registration, at));
            }
        }
        await db.SaveChangesAsync();
        foreach (var (registration, at) in passes)
        {
            db.ThanhToan.Add(Pay(registration.MaDangKy, null, registration.TongTien, at.AddMinutes(-2), Method(.7)));
            db.LichSuCheckIn.Add(new LichSuCheckIn { MaDangKy = registration.MaDangKy, ThoiGianVao = at, PhuongThuc = CheckInMethods.Manual, TrangThai = CheckInStatuses.Succeeded });
        }

        // Counter sales: stock arrives twice, 2-7 sales a day, water and protein sell most.
        var goods = await db.HangHoa.AsNoTracking().Where(x => x.TrangThai == GoodsStatuses.Active).ToListAsync();
        var weights = goods.Select(x => x.GiaBan <= 30000 ? 4 : 1).ToList();
        HangHoa PickGood()
        {
            var r = rng.Next(weights.Sum());
            for (var i = 0; ; i++) if ((r -= weights[i]) < 0) return goods[i];
        }
        var sales = new List<(PhieuNhapXuatKho Document, List<ChiTietPhieuKho> Lines, string Method)>();
        foreach (var arrival in new[] { first, first.AddDays(30) })
        {
            var at = arrival.AddHours(9);
            sales.Add((new PhieuNhapXuatKho { MaNhanVien = manager, LoaiPhieu = DocumentTypes.Inbound, NgayLap = at, TrangThai = DocumentStatuses.Confirmed, NgayXacNhan = at, MaNguoiXacNhan = manager, GhiChu = Note },
                goods.Select(g => new ChiTietPhieuKho { MaHangHoa = g.MaHangHoa, SoLuong = 120, DonGia = Math.Round(g.GiaBan * 0.6m / 1000) * 1000 }).ToList(), ""));
        }
        for (var day = first; day <= today; day = day.AddDays(1))
            for (var i = rng.Next(2, 8); i > 0; i--)
            {
                var at = At(day, 6, 21.5);
                if (at > now) continue;
                var lines = Enumerable.Range(0, rng.Next(1, 4)).Select(_ => PickGood()).DistinctBy(x => x.MaHangHoa)
                    .Select(g => new ChiTietPhieuKho { MaHangHoa = g.MaHangHoa, SoLuong = rng.Next(1, 3), DonGia = g.GiaBan }).ToList();
                sales.Add((new PhieuNhapXuatKho { MaNhanVien = Desk(at.Hour), LoaiPhieu = DocumentTypes.Sale, NgayLap = at, TrangThai = DocumentStatuses.Confirmed, NgayXacNhan = at, MaNguoiXacNhan = Desk(at.Hour), GhiChu = Note },
                    lines, Method(.7)));
            }
        db.PhieuNhapXuatKho.AddRange(sales.Select(x => x.Document));
        await db.SaveChangesAsync();
        foreach (var (document, lines, method) in sales)
        {
            lines.ForEach(x => x.MaPhieu = document.MaPhieu);
            db.ChiTietPhieuKho.AddRange(lines);
            if (document.LoaiPhieu == DocumentTypes.Sale) db.ThanhToan.Add(Pay(null, document.MaPhieu, lines.Sum(x => x.SoLuong * x.DonGia), document.NgayLap, method));
        }
        await db.SaveChangesAsync();

        // Closed shifts for past days: 06:00-14:00 and 14:00-22:00; system totals are summed from that desk's payments.
        var shiftPayments = await db.ThanhToan.AsNoTracking()
            .Where(p => p.TrangThai == PaymentStatuses.Succeeded && (p.MaNhanVien == morning || p.MaNhanVien == evening)
                && p.NgayThanhToan >= first.AddHours(-7) && p.NgayThanhToan < today.AddHours(-7)).ToListAsync();
        for (var day = first; day < today; day = day.AddDays(1))
            foreach (var (employee, from, to) in new[] { (morning, 6, 14), (evening, 14, 22) })
            {
                var fromUtc = day.AddHours(from - 7);
                var toUtc = day.AddHours(to - 7);
                var inShift = shiftPayments.Where(p => p.MaNhanVien == employee && p.NgayThanhToan >= fromUtc && p.NgayThanhToan < toUtc).ToList();
                var cash = inShift.Where(p => p.PhuongThuc == PaymentMethods.Cash).Sum(p => p.SoTien);
                var off = rng.NextDouble() switch { < .85 => 0m, < .95 => -Math.Min(cash, 10000m), _ => 5000m };
                db.CaLam.Add(new CaLam
                {
                    MaNhanVien = employee, TuLuc = fromUtc, DenLuc = toUtc, TienMatHeThong = cash, TienMatThucDem = cash + off,
                    QrHeThong = inShift.Where(p => p.PhuongThuc == PaymentMethods.Qr).Sum(p => p.SoTien),
                    GhiChu = off == 0 ? Note : off < 0 ? $"{Note}. Thiếu tiền thối lẻ" : $"{Note}. Khách gửi dư chưa lấy"
                });
            }

        // Equipment with maintenance history; costs and dates are assumed.
        var machines = Machines.Select(x => new ThietBi { TenThietBi = x.Name, PhanLoai = x.Kind, NgayMua = first.AddDays(-rng.Next(200, 900)), TrangThai = x.Status }).ToList();
        db.ThietBi.AddRange(machines);
        await db.SaveChangesAsync();
        (int Machine, int Day, string Work, decimal Cost)[] repairs =
            [(0, 50, "Thay dây curoa băng chạy", 850000), (1, 3, "Động cơ kêu to, chờ thay bạc đạn", 1200000), (2, 40, "Tra dầu xích, siết bàn đạp", 150000),
             (4, 35, "Kiểm tra chốt an toàn", 0), (5, 20, "Thay đệm ngồi rách", 450000), (6, 15, "Thay cáp kéo bị sờn", 600000),
             (9, 2, "Ròng rọc kẹt, chờ linh kiện", 350000), (7, 8, "Siết lại khung ghế", 100000)];
        foreach (var r in repairs)
            db.LichSuBaoTri.Add(new LichSuBaoTri { MaThietBi = machines[r.Machine].MaThietBi, MaNhanVien = manager, NgayBaoTri = today.AddDays(-r.Day), MoTa = r.Work, ChiPhi = r.Cost });
        await db.SaveChangesAsync();

        Console.WriteLine($"Dữ liệu mẫu web: {members.Count} hội viên, {registrations.Count} đăng ký gói, {passes.Count} vé ngày, {checkIns} lượt check-in thường, "
            + $"{sessionsLogged} buổi tập của {trainees.Count} hội viên có kế hoạch, {sales.Count - 2} đơn bán, {(today - first).Days * 2} ca, {freezable.Count} bảo lưu, {machines.Count} thiết bị.");
    }

    static async Task RemoveAsync(FitGymDbContext db)
    {
        var memberIds = await db.HoiVien.Where(x => !x.LaHeThong && x.SoDienThoai.StartsWith(Phone)).Select(x => x.MaHoiVien).ToListAsync();
        var paymentRegs = db.ThanhToan.Where(x => x.MaYeuCau.StartsWith(Key) && x.MaDangKy != null).Select(x => x.MaDangKy!.Value);
        var registrationIds = await db.DangKyGoiTap.Where(x => memberIds.Contains(x.MaHoiVien) || paymentRegs.Contains(x.MaDangKy)).Select(x => x.MaDangKy).ToListAsync();
        var planIds = db.KeHoachTapLuyen.Where(x => memberIds.Contains(x.MaHoiVien)).Select(x => x.MaKeHoach);
        var sessionIds = db.BuoiTap.Where(x => planIds.Contains(x.MaKeHoach)).Select(x => x.MaBuoiTap);
        await db.ChiTietBuoiTap.Where(x => sessionIds.Contains(x.MaBuoiTap)).ExecuteDeleteAsync();
        // Session runs and practice runs (no session) of these members; CHI_TIET_LOI_AI goes with them (cascade).
        await db.KetQuaPhanTichAI.Where(x => (x.MaBuoiTap != null && sessionIds.Contains(x.MaBuoiTap.Value))
            || (x.MaHoiVien != null && memberIds.Contains(x.MaHoiVien.Value))).ExecuteDeleteAsync();
        await db.ThongBaoDaDoc.Where(x => memberIds.Contains(x.MaHoiVien)).ExecuteDeleteAsync();
        await db.BuoiTap.Where(x => planIds.Contains(x.MaKeHoach)).ExecuteDeleteAsync();
        await db.ChiTietKeHoach.Where(x => planIds.Contains(x.MaKeHoach)).ExecuteDeleteAsync();
        await db.KeHoachTapLuyen.Where(x => memberIds.Contains(x.MaHoiVien)).ExecuteDeleteAsync();
        await db.HoSoTapLuyen.Where(x => memberIds.Contains(x.MaHoiVien)).ExecuteDeleteAsync();
        await db.ChiSoCoThe.Where(x => memberIds.Contains(x.MaHoiVien)).ExecuteDeleteAsync();
        await db.BaoLuu.Where(x => registrationIds.Contains(x.MaDangKy)).ExecuteDeleteAsync();
        await db.LichSuCheckIn.Where(x => registrationIds.Contains(x.MaDangKy)).ExecuteDeleteAsync();
        await db.ThanhToan.Where(x => x.MaYeuCau.StartsWith(Key) || (x.MaDangKy != null && registrationIds.Contains(x.MaDangKy.Value))).ExecuteDeleteAsync();
        await db.DangKyGoiTap.Where(x => registrationIds.Contains(x.MaDangKy)).ExecuteDeleteAsync();
        await db.HoiVien.Where(x => memberIds.Contains(x.MaHoiVien)).ExecuteDeleteAsync();
        var documentIds = db.PhieuNhapXuatKho.Where(x => x.GhiChu == Note).Select(x => x.MaPhieu);
        await db.ChiTietPhieuKho.Where(x => documentIds.Contains(x.MaPhieu)).ExecuteDeleteAsync();
        await db.PhieuNhapXuatKho.Where(x => x.GhiChu == Note).ExecuteDeleteAsync();
        await db.CaLam.Where(x => x.GhiChu != null && x.GhiChu.StartsWith(Note)).ExecuteDeleteAsync();
        var names = Machines.Select(x => x.Name).ToList();
        var machineIds = db.ThietBi.Where(x => names.Contains(x.TenThietBi)).Select(x => x.MaThietBi);
        await db.LichSuBaoTri.Where(x => machineIds.Contains(x.MaThietBi)).ExecuteDeleteAsync();
        await db.ThietBi.Where(x => names.Contains(x.TenThietBi)).ExecuteDeleteAsync();
        await db.KhuyenMai.Where(x => x.TenKhuyenMai == Promo).ExecuteDeleteAsync();
    }
}
