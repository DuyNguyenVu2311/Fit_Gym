// DỮ LIỆU MẪU, chỉ dùng cho database dev: một hội viên đã tập khoảng 1 tháng (2 kế hoạch 4 tuần) để demo app.
// Kế hoạch tạo bằng đúng PlanSuggestionService (thuật toán thật); các hiệp tập được mô phỏng, không phải số liệu đo thật.
// Chạy lại được: xoá hội viên mẫu cũ (theo tên đăng nhập) rồi tạo lại.
// Usage: dotnet run --project tools/FitGym.SampleData "<connection string>" (bắt buộc: lệnh này xoá và tạo lại dữ liệu mẫu)
using FitGym.Application.Features.CheckIns;
using FitGym.Application.Features.Registrations;
using FitGym.Application.Features.Training;
using FitGym.Application.Models;
using FitGym.Application.Security;
using FitGym.Infrastructure.Features.Training;
using FitGym.Infrastructure.Persistence;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using System.Text.Json;

const string defaultConnection = "Server=.\\SQLEXPRESS;Database=FitGymDev;Trusted_Connection=True;TrustServerCertificate=True;MultipleActiveResultSets=true";

Console.OutputEncoding = System.Text.Encoding.UTF8;
if (args.Length > 0 && args[0] is "set-staff-pins" or "reset-pin")
{
    var exitCode = await HandlePinCommandAsync(args);
    Environment.Exit(exitCode);
    return;
}

const string phoneNumber = "0909000369";
const string userName = phoneNumber;
const string legacyUserName = "hoivien_mau";
var password = ResolveSecret("SampleData:MemberPassword");
if (string.IsNullOrWhiteSpace(password))
{
    Console.Error.WriteLine("Thiếu SampleData:MemberPassword (biến môi trường SampleData__MemberPassword hoặc dotnet user-secrets cho FitGym.Web).");
    Environment.Exit(1);
    return;
}
if (args.FirstOrDefault() is not { Length: > 0 } connection)
{
    Console.Error.WriteLine("Hãy ghi rõ chuỗi kết nối của database cần tạo dữ liệu mẫu: lệnh này xoá và tạo lại hội viên mẫu.");
    Environment.Exit(1);
    return;
}
await using var db = new FitGymDbContext(new DbContextOptionsBuilder<FitGymDbContext>().UseSqlServer(connection).Options);

var today = DateTime.Today;
var thisMonday = today.AddDays(-(((int)today.DayOfWeek + 6) % 7));
var firstMonday = thisMonday.AddDays(-28);

await RemoveOldAsync();

var user = new AppUser
{
    UserName = userName, NormalizedUserName = userName.ToUpperInvariant(),
    Email = "hoivien.mau@fitgym.local", NormalizedEmail = "HOIVIEN.MAU@FITGYM.LOCAL", EmailConfirmed = true,
    SecurityStamp = Guid.NewGuid().ToString(), ConcurrencyStamp = Guid.NewGuid().ToString(), LockoutEnabled = true
};
user.PasswordHash = new PasswordHasher<AppUser>().HashPassword(user, password);
db.Users.Add(user);
await db.SaveChangesAsync();

var member = new HoiVien
{
    MaTaiKhoan = user.Id, HoTen = "Lê Hoàng Phúc", GioiTinh = "Nam", NgaySinh = new DateTime(2001, 5, 12),
    SoDienThoai = phoneNumber, NgayThamGia = firstMonday.AddDays(-3), TrangThai = "HoatDong"
};
db.HoiVien.Add(member);
await db.SaveChangesAsync();

// 3-month package bought 3 days before the first session, paid in cash.
var package = await db.GoiTap.FirstAsync(x => x.ThoiHanThang == 3 && x.TrangThai == "HoatDong");
var terms = RegistrationTerms.Calculate(member.NgayThamGia, package.ThoiHanThang, package.GiaTien);
var registration = new DangKyGoiTap
{
    MaHoiVien = member.MaHoiVien, MaGoiTap = package.MaGoiTap, NgayBatDau = terms.StartDate, NgayKetThuc = terms.EndDate,
    TongTien = terms.Total, TrangThai = RegistrationStatuses.Active
};
db.DangKyGoiTap.Add(registration);
await db.SaveChangesAsync();
db.ThanhToan.Add(new ThanhToan
{
    MaDangKy = registration.MaDangKy, SoTien = terms.Total, NgayThanhToan = member.NgayThamGia.AddHours(10 - 7),
    PhuongThuc = PaymentMethods.Cash, TrangThai = PaymentStatuses.Succeeded, MaYeuCau = "MAU-" + Guid.NewGuid().ToString("N")
});
db.HoSoTapLuyen.Add(new HoSoTapLuyen
{
    MaHoiVien = member.MaHoiVien, MucTieu = "Tăng cơ", TrinhDo = "Trung bình", SoNgayTuan = 4, SoPhutBuoi = 60,
    NoiTap = "PhongGym", DaKhaiBaoDungCu = true,
        DungCu = EquipmentCodes.All.Select(x => new HoSoDungCu { MaDungCu = x }).ToList()
});
await db.SaveChangesAsync();

var plans = new PlanSuggestionService(db);
var names = await db.BaiTap.AsNoTracking().ToDictionaryAsync(x => x.MaBaiTap);
var rng = new Random(369);
var state = new Dictionary<int, Lift>();
var sessionNo = 0;
var logged = 0;
// Two missed sessions in the month (a busy evening, a cold), as real members skip some.
int[] missed = [5, 12];

foreach (var start in new[] { firstMonday, thisMonday })
{
    var planId = (await plans.SuggestAsync(member.MaHoiVien, start, start.AddDays(27))).Value;
    var applied = await plans.ApplyAsync(member.MaHoiVien, planId);
    if (!applied.Succeeded) throw new InvalidOperationException(applied.Error);
    var details = await db.ChiTietKeHoach.AsNoTracking().Where(x => x.MaKeHoach == planId).OrderBy(x => x.ThuTu).ToListAsync();
    var sessions = await db.BuoiTap.Where(x => x.MaKeHoach == planId && x.NgayTap < today).OrderBy(x => x.NgayTap).ToListAsync();
    foreach (var session in sessions)
    {
        if (missed.Contains(sessionNo++)) continue;
        // Evening session, local time 18:00-18:40; set times are stored in UTC like the app does.
        var clock = session.NgayTap.AddHours(18 - 7).AddMinutes(rng.Next(0, 40));
        var began = clock;
        db.LichSuCheckIn.Add(new LichSuCheckIn
        {
            MaDangKy = registration.MaDangKy, ThoiGianVao = clock.AddHours(7).AddMinutes(-5),
            PhuongThuc = CheckInMethods.QrCode, TrangThai = CheckInStatuses.Succeeded
        });
        foreach (var d in details.Where(x => x.ThuTrongTuan == ((int)session.NgayTap.DayOfWeek + 6) % 7 + 1))
        {
            var exercise = names[d.MaBaiTap];
            var lift = state.TryGetValue(d.MaBaiTap, out var s) ? s : state[d.MaBaiTap] = Lift.Start(exercise, d);
            var kg = lift.Kg; // load lifted today; Session may raise it for next time
            var results = lift.Session(d, rng);
            for (var i = 0; i < results.Count; i++)
            {
                clock = clock.AddSeconds(40 + (i == 0 ? 60 : d.NghiGiay) + rng.Next(0, 30));
                db.ChiTietBuoiTap.Add(new ChiTietBuoiTap
                {
                    MaBuoiTap = session.MaBuoiTap, MaBaiTap = d.MaBaiTap, HiepSo = i + 1, ThoiDiem = clock,
                    SoLan = results[i], KhoiLuongKg = kg
                });
                logged++;
            }
        }
        session.TrangThai = SessionStatuses.Completed;
        session.ThoiLuongPhut = (int)Math.Round((clock - began).TotalMinutes) + 3;
    }
    await db.SaveChangesAsync();
}

// Weekly weigh-in on Monday morning: lean gain of about 0.2-0.3 kg a week (ACSM: muscle gain is slow).
var weight = 66.4m;
for (var day = firstMonday; day <= today; day = day.AddDays(7))
{
    db.ChiSoCoThe.Add(new ChiSoCoThe { MaHoiVien = member.MaHoiVien, NgayDo = day.AddHours(7), ChieuCaoCm = 171m, CanNangKg = weight });
    weight += 0.1m * rng.Next(1, 5);
}
await db.SaveChangesAsync();
Console.WriteLine($"Dữ liệu mẫu: hội viên {member.MaHoiVien}, đăng nhập {userName} (mật khẩu trong user-secrets), {sessionNo - missed.Length} buổi, {logged} hiệp.");
foreach (var (id, lift) in state) Console.WriteLine($"  {names[id].TenBaiTap}: {lift.Summary}");
await WebSample.RunAsync(db);

async Task RemoveOldAsync()
{
    var oldUsers = await db.Users
        .Where(x => x.UserName == userName || x.UserName == legacyUserName)
        .Select(x => x.Id)
        .ToListAsync();
    var memberIds = await db.HoiVien
        .Where(x => x.SoDienThoai == phoneNumber || (x.MaTaiKhoan != null && oldUsers.Contains(x.MaTaiKhoan.Value)))
        .Select(x => x.MaHoiVien)
        .ToListAsync();
    if (oldUsers.Count == 0 && memberIds.Count == 0) return;
    var planIds = db.KeHoachTapLuyen.Where(x => memberIds.Contains(x.MaHoiVien)).Select(x => x.MaKeHoach);
    var sessionIds = db.BuoiTap.Where(x => planIds.Contains(x.MaKeHoach)).Select(x => x.MaBuoiTap);
    var registrationIds = db.DangKyGoiTap.Where(x => memberIds.Contains(x.MaHoiVien)).Select(x => x.MaDangKy);
    await db.ChiTietBuoiTap.Where(x => sessionIds.Contains(x.MaBuoiTap)).ExecuteDeleteAsync();
    // Session runs and practice runs (no session) of these members; CHI_TIET_LOI_AI goes with them (cascade).
    await db.KetQuaPhanTichAI.Where(x => (x.MaBuoiTap != null && sessionIds.Contains(x.MaBuoiTap.Value))
        || (x.MaHoiVien != null && memberIds.Contains(x.MaHoiVien.Value))).ExecuteDeleteAsync();
    await db.ThongBaoDaDoc.Where(x => memberIds.Contains(x.MaHoiVien)).ExecuteDeleteAsync();
    await db.BuoiTap.Where(x => planIds.Contains(x.MaKeHoach)).ExecuteDeleteAsync();
    await db.ChiTietKeHoach.Where(x => planIds.Contains(x.MaKeHoach)).ExecuteDeleteAsync();
    await db.KeHoachTapLuyen.Where(x => memberIds.Contains(x.MaHoiVien)).ExecuteDeleteAsync();
    await db.LichSuCheckIn.Where(x => registrationIds.Contains(x.MaDangKy)).ExecuteDeleteAsync();
    await db.ThanhToan.Where(x => x.MaDangKy != null && registrationIds.Contains(x.MaDangKy.Value)).ExecuteDeleteAsync();
    await db.BaoLuu.Where(x => registrationIds.Contains(x.MaDangKy)).ExecuteDeleteAsync();
    await db.DangKyGoiTap.Where(x => memberIds.Contains(x.MaHoiVien)).ExecuteDeleteAsync();
    await db.HoSoTapLuyen.Where(x => memberIds.Contains(x.MaHoiVien)).ExecuteDeleteAsync();
    await db.ChiSoCoThe.Where(x => memberIds.Contains(x.MaHoiVien)).ExecuteDeleteAsync();
    await db.YeuCauDatLaiMatKhau.Where(x => memberIds.Contains(x.MaHoiVien)).ExecuteDeleteAsync();
    await db.CheckInNghiNgoi.Where(x => memberIds.Contains(x.MaHoiVien)).ExecuteDeleteAsync();
    await db.CaiDatHoiVien.Where(x => memberIds.Contains(x.MaHoiVien)).ExecuteDeleteAsync();
    await db.HoiVien.Where(x => memberIds.Contains(x.MaHoiVien)).ExecuteDeleteAsync();
    await db.Users.Where(x => oldUsers.Contains(x.Id)).ExecuteDeleteAsync();
}

static async Task<int> HandlePinCommandAsync(string[] args)
{
    var pepper = ResolveSecret("StaffPin:Pepper");
    if (string.IsNullOrWhiteSpace(pepper))
    {
        Console.Error.WriteLine("Thiếu StaffPin:Pepper (đặt qua biến môi trường StaffPin__Pepper hoặc dotnet user-secrets cho FitGym.Web).");
        return 1;
    }

    if (args[0] == "set-staff-pins")
    {
        var conn = args.Length > 1 ? args[1] : defaultConnection;
        await using var pinDb = new FitGymDbContext(new DbContextOptionsBuilder<FitGymDbContext>().UseSqlServer(conn).Options);
        // Mã thật không nằm trong mã nguồn: đọc StaffPin:Seed:<tài khoản> từ user-secrets hoặc biến môi trường.
        var targets = new[] { "admin", "Fit_Gym1", "Fit_Gym2" }.Select(u => (UserName: u, Pin: ResolveSecret($"StaffPin:Seed:{u}") ?? "")).ToArray();
        // Máy mới chỉ có tài khoản quản lý; bỏ qua tài khoản quầy chưa tạo.
        var existing = await pinDb.Users.Where(x => x.UserName != null).Select(x => x.UserName!).ToListAsync();
        foreach (var absent in targets.Where(t => !existing.Contains(t.UserName))) Console.WriteLine($"Bỏ qua {absent.UserName}: chưa có tài khoản này.");
        targets = targets.Where(t => existing.Contains(t.UserName)).ToArray();
        if (targets.Length == 0)
        {
            Console.Error.WriteLine("Chưa có tài khoản nhân viên nào. Tạo tài khoản quản lý trước (README mục 7.4).");
            return 1;
        }
        if (targets.FirstOrDefault(t => !StaffPinRules.IsValidPin(t.Pin)) is { UserName: not null } missing)
        {
            Console.Error.WriteLine($"Thiếu hoặc sai StaffPin:Seed:{missing.UserName} (6 chữ số) trong user-secrets của FitGym.Web.");
            return 1;
        }

        foreach (var (uName, pin) in targets)
        {
            var user = await pinDb.Users.SingleAsync(x => x.UserName == uName);
            var hash = StaffPinRules.HashPin(pin, pepper);
            if (await pinDb.Users.AsNoTracking().AnyAsync(x => x.Id != user.Id && x.MaPinHash == hash))
            {
                Console.Error.WriteLine($"Mã cho {uName} bị trùng với tài khoản khác.");
                return 1;
            }
            user.MaPinHash = hash;
            user.PasswordHash = null;
            user.PhaiDoiMatKhau = false;
            user.SecurityStamp = Guid.NewGuid().ToString();
            await pinDb.SaveChangesAsync();
            Console.WriteLine($"Đã đặt mã 6 số cho {uName}.");
        }
        return 0;
    }

    if (args[0] == "reset-pin")
    {
        if (args.Length < 3 || !StaffPinRules.IsValidPin(args[2]))
        {
            Console.Error.WriteLine("Cú pháp: reset-pin <UserName> <6-so> [connection]");
            return 1;
        }
        var uName = args[1].Trim();
        var pin = args[2].Trim();
        var conn = args.Length > 3 ? args[3] : defaultConnection;
        await using var pinDb = new FitGymDbContext(new DbContextOptionsBuilder<FitGymDbContext>().UseSqlServer(conn).Options);
        var user = await pinDb.Users.SingleOrDefaultAsync(x => x.UserName == uName);
        if (user is null)
        {
            Console.Error.WriteLine($"Không tìm thấy tài khoản {uName}.");
            return 1;
        }
        var hash = StaffPinRules.HashPin(pin, pepper);
        if (await pinDb.Users.AsNoTracking().AnyAsync(x => x.Id != user.Id && x.MaPinHash == hash))
        {
            Console.Error.WriteLine("Mã đã được dùng bởi tài khoản khác.");
            return 1;
        }
        user.MaPinHash = hash;
        user.PasswordHash = null;
        user.PhaiDoiMatKhau = false;
        user.SecurityStamp = Guid.NewGuid().ToString();
        await pinDb.SaveChangesAsync();
        Console.WriteLine($"Đã khôi phục mã 6 số cho {uName}.");
        return 0;
    }

    return 1;
}

static string? ResolveSecret(string key)
{
    var env = Environment.GetEnvironmentVariable(key.Replace(":", "__"));
    if (!string.IsNullOrWhiteSpace(env)) return env;

    var secretsPath = Path.Combine(
        Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData),
        "Microsoft",
        "UserSecrets",
        "fitgym-web-dev-secrets",
        "secrets.json");
    if (!File.Exists(secretsPath)) return null;

    using var doc = JsonDocument.Parse(File.ReadAllText(secretsPath));
    return doc.RootElement.TryGetProperty(key, out var val) ? val.GetString() : null;
}

/// Double progression with the NSCA "2-for-2" rule: when the last set beats the target by 2 reps in two sessions
/// in a row, add load (ACSM 2009: +2-10 %); the heavier load costs a few reps, which are won back session by session.
sealed class Lift
{
    public decimal? Kg { get; private set; }
    int _best;          // reps (or seconds) the member can do on the first set today
    int _streak;
    readonly decimal? _startKg;
    readonly decimal _step;

    Lift(decimal? kg, decimal step, int best) { Kg = _startKg = kg; _step = step; _best = best; }

    // Starting loads for a 66 kg intermediate man, about 2 reps short of failure at the target reps.
    static readonly Dictionary<string, decimal> Loads = new()
    {
        ["Squat"] = 50, ["Romanian Deadlift"] = 50, ["Barbell Bench Press"] = 45, ["Barbell Hip Thrust"] = 60,
        ["Dumbbell Bench Press"] = 16, ["Incline Dumbbell Press"] = 14, ["One-arm Dumbbell Row"] = 18,
        ["Dumbbell Shoulder Press"] = 12, ["Lunge"] = 10, ["Dumbbell Lateral Raise"] = 6,
        ["Dumbbell Biceps Curl"] = 10, ["Hammer Curl"] = 10, ["Lat Pulldown"] = 40, ["Seated Cable Row"] = 40,
        ["Cable Triceps Pushdown"] = 20, ["Leg Press"] = 90, ["Leg Extension"] = 30, ["Lying Leg Curl"] = 25,
        ["Standing Calf Raise"] = 40, ["Conventional Deadlift"] = 60, ["Barbell Row"] = 40,
        ["Cable Chest Fly"] = 15, ["Face Pull"] = 15, ["Cable Overhead Triceps Extension"] = 15
    };

    public static Lift Start(BaiTap x, ChiTietKeHoach d)
    {
        var kg = x.CoTa && Loads.TryGetValue(x.TenBaiTap, out var v) ? v : (decimal?)null;
        // Smallest real jumps: 2.5 kg on a barbell, 1-2 kg dumbbells, one 5 kg plate on a stack machine.
        var step = x.DungCu switch { "Barbell" => 2.5m, "Dumbbell" => kg < 10 ? 1m : 2m, _ => 5m };
        return new(kg, step, kg is null ? d.SoLan - 2 : d.SoLan + 1);
    }

    public List<int> Session(ChiTietKeHoach d, Random rng)
    {
        var target = d.SoLan;
        // Members stop at target + 2 (a couple of reps in reserve) instead of going to failure.
        var cap = target + 2;
        var sets = new List<int>();
        var fatigue = 0;
        for (var i = 0; i < d.SoHiep; i++)
        {
            sets.Add(Math.Max(1, Math.Min(cap, _best - fatigue)));
            fatigue += rng.Next(0, 2);
        }
        _streak = sets[^1] >= target + 2 ? _streak + 1 : 0;
        if (Kg is not null && _streak >= 2)
        {
            Kg += _step;
            _best -= 3;
            _streak = 0;
        }
        // Most sessions add a rep; about one in five is a flat day.
        else if (rng.Next(0, 5) > 0) _best++;
        if (Kg is null) _best = Math.Min(_best, target + 4);
        return sets;
    }

    public string Summary => Kg is null ? $"đến {_best} lần" : $"{_startKg} kg → {Kg} kg";
}
