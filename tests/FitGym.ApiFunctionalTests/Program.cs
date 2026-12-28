using System.Diagnostics;
using System.Net.Http.Json;
using System.Text.Json;
using FitGym.Application.Features.Training;
using FitGym.Application.Models;
using FitGym.Infrastructure.Persistence;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using FitGym.Infrastructure;
using FitGym.Infrastructure.Features.Payments;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.AspNetCore.DataProtection;

const string testMarker = "__FITGYM_API_TEST__";
const string memberUserName = "fitgym_api_member_test";
const string memberPassword = "FitGym@Test2026!";
const string gateKey = "FITGYM-TEST-GATE-KEY-2026-SECURE-ONLY";
const string apiUrl = "http://127.0.0.1:5212";

var connectionString = Environment.GetEnvironmentVariable("FITGYM_TEST_CONNECTION")
    ?? throw new InvalidOperationException("FITGYM_TEST_CONNECTION is required: point it at a restored copy, never at FitGymDev.");
var options = new DbContextOptionsBuilder<FitGymDbContext>()
    .UseSqlServer(connectionString)
    .Options;

await using var db = new FitGymDbContext(options);
Console.WriteLine("API test: cleaning previous fixture...");
await CleanupAsync(db);

Process? apiProcess = null;
try
{
    Console.WriteLine("API test: creating fixture...");
    var passwordHasher = new PasswordHasher<AppUser>();
    var employeeUser = CreateUser("fitgym_api_employee_test", "fitgym-api-employee@test.local");
    employeeUser.PasswordHash = passwordHasher.HashPassword(employeeUser, memberPassword);
    var memberUser = CreateUser(memberUserName, "fitgym-api-member@test.local");
    memberUser.PasswordHash = passwordHasher.HashPassword(memberUser, memberPassword);
    var otherUser = CreateUser("fitgym_api_other_member_test", "fitgym-api-other@test.local");
    otherUser.PasswordHash = passwordHasher.HashPassword(otherUser, memberPassword);
    db.Users.AddRange(employeeUser, memberUser, otherUser);
    await db.SaveChangesAsync();

    var employee = new NhanVien
    {
        MaTaiKhoan = employeeUser.Id,
        HoTen = testMarker + " EMPLOYEE",
        ChucVu = "NhanVien",
        NgayVaoLam = DateTime.Today,
        TrangThai = "HoatDong"
    };
    var member = new HoiVien
    {
        MaTaiKhoan = memberUser.Id,
        HoTen = testMarker + " MEMBER",
        SoDienThoai = "0900000000",
        NgayThamGia = DateTime.Today.AddMonths(-2),
        TrangThai = "HoatDong"
    };
    var otherMember = new HoiVien
    {
        MaTaiKhoan = otherUser.Id,
        HoTen = testMarker + " OTHER MEMBER",
        NgaySinh = DateTime.Today.AddYears(-30),
        GioiTinh = "Nam",
        SoDienThoai = "0900000002",
        NgayThamGia = DateTime.Today,
        TrangThai = "HoatDong"
    };
    var exercise = new BaiTap
    {
        TenBaiTap = testMarker + " SQUAT",
        NhomCoChinh = "Đùi trước",
        MoTa = "Hạ người và đứng lên",
        HuongDan = """{"steps":[{"text":"Đẩy hông ra sau","src":[2]}],"refs":[{"n":2,"text":"ACE"}]}""",
        LinkVideo = "https://example.test/squat",
        HoTroAI = true,
        DungCu = "Barbell"
    };
    var package = new GoiTap
    {
        TenGoi = testMarker + " PACKAGE",
        ThoiHanThang = 3,
        GiaTien = 900_000,
        TrangThai = "HoatDong"
    };
    db.AddRange(employee, member, otherMember, package, exercise);
    await db.SaveChangesAsync();
    db.HoSoTapLuyen.Add(new HoSoTapLuyen
    {
        MaHoiVien = otherMember.MaHoiVien,
        MucTieu = "Duy trì sức khỏe",
        TrinhDo = "Trung bình",
        SoNgayTuan = 2,
        SoPhutBuoi = 45
    });
    await db.SaveChangesAsync();

    var registration = new DangKyGoiTap
    {
        MaHoiVien = member.MaHoiVien,
        MaGoiTap = package.MaGoiTap,
        MaNhanVien = employee.MaNhanVien,
        NgayBatDau = DateTime.Today.AddMonths(-1),
        NgayKetThuc = DateTime.Today.AddMonths(2),
        TongTien = package.GiaTien,
        TrangThai = "HieuLuc"
    };
    db.Add(registration);
    await db.SaveChangesAsync();
    db.AddRange(
        new ThanhToan
        {
            MaDangKy = registration.MaDangKy,
            MaNhanVien = employee.MaNhanVien,
            SoTien = package.GiaTien,
            NgayThanhToan = DateTime.Now.AddDays(-20),
            PhuongThuc = "TienMat",
            TrangThai = "ThanhCong",
            MaYeuCau = "API-TEST-" + Guid.NewGuid().ToString("N")
        },
        new LichSuCheckIn
        {
            MaDangKy = registration.MaDangKy,
            ThoiGianVao = DateTime.Now.AddHours(-2),
            PhuongThuc = "KhuonMat",
            TrangThai = "ThanhCong"
        },
        new LichSuCheckIn
        {
            MaDangKy = registration.MaDangKy,
            ThoiGianVao = DateTime.Now.AddHours(-1),
            PhuongThuc = "KhuonMat",
            TrangThai = "NhanDienThatBai"
        },
        new DongYSinhTracHoc
        {
            MaHoiVien = member.MaHoiVien,
            NgayDongY = DateTime.Today.AddMonths(-2),
            PhienBanNoiDung = "api-functional-test"
        },
        new DuLieuKhuonMat
        {
            MaHoiVien = member.MaHoiVien,
            VectorKhuonMat = [1, 2, 3, 4],
            PhienBanMoHinh = "api-functional-test",
            NgayTao = DateTime.UtcNow,
            DangHoatDong = true
        });
    await db.SaveChangesAsync();

    Console.WriteLine("API test: starting API...");
    var pendingRenewal = new DangKyGoiTap { MaHoiVien = member.MaHoiVien, MaGoiTap = package.MaGoiTap, MaNhanVien = employee.MaNhanVien, NgayBatDau = registration.NgayKetThuc.AddDays(1), NgayKetThuc = registration.NgayKetThuc.AddMonths(3), TongTien = package.GiaTien, TrangThai = "ChoThanhToan" };
    db.DangKyGoiTap.Add(pendingRenewal); await db.SaveChangesAsync();
    db.ThanhToan.Add(new ThanhToan { MaDangKy = pendingRenewal.MaDangKy, MaNhanVien = employee.MaNhanVien, SoTien = package.GiaTien, NgayThanhToan = DateTime.Now, PhuongThuc = "QR", TrangThai = "ChoThanhToan", MaYeuCau = "API-TEST-" + Guid.NewGuid().ToString("N") });
    await db.SaveChangesAsync();
    var todayVn = DateTime.UtcNow.AddHours(7).Date;
    var otherRegistration = new DangKyGoiTap
    {
        MaHoiVien = otherMember.MaHoiVien, MaGoiTap = package.MaGoiTap,
        NgayBatDau = todayVn.AddDays(-30), NgayKetThuc = todayVn.AddDays(60), TongTien = package.GiaTien, TrangThai = "HieuLuc"
    };
    db.DangKyGoiTap.Add(otherRegistration);
    await db.SaveChangesAsync();
    db.AddRange(
        new ThanhToan { MaDangKy = otherRegistration.MaDangKy, SoTien = package.GiaTien, NgayThanhToan = DateTime.UtcNow, PhuongThuc = "TienMat", TrangThai = "ThanhCong", MaYeuCau = "API-TEST-OTHER-" + Guid.NewGuid().ToString("N") },
        // ThoiGianVao is Vietnam local time: an evening entry belongs to that evening, not to the next day.
        new LichSuCheckIn { MaDangKy = otherRegistration.MaDangKy, ThoiGianVao = todayVn.AddDays(-3).AddHours(10), PhuongThuc = "KhuonMat", TrangThai = "ThanhCong" },
        new LichSuCheckIn { MaDangKy = otherRegistration.MaDangKy, ThoiGianVao = todayVn.AddDays(-1).AddHours(19.5), PhuongThuc = "MaQR", TrangThai = "ThanhCong" },
        new LichSuCheckIn { MaDangKy = otherRegistration.MaDangKy, ThoiGianVao = todayVn.AddDays(-2).AddHours(10), PhuongThuc = "KhuonMat", TrangThai = "NhanDienThatBai" });
    var currentWeekStart = todayVn.AddDays(-(((int)todayVn.DayOfWeek + 6) % 7));
    var progressPlan = new KeHoachTapLuyen
    {
        MaHoiVien = otherMember.MaHoiVien, TenKeHoach = testMarker + " PROGRESS PLAN",
        NgayBatDau = todayVn.AddDays(-14), NgayKetThuc = todayVn.AddDays(14), TrangThai = "DangApDung", PhutCardioMoiBuoi = 0
    };
    db.KeHoachTapLuyen.Add(progressPlan);
    await db.SaveChangesAsync();
    var missedSession = new BuoiTap { MaKeHoach = progressPlan.MaKeHoach, NgayTap = currentWeekStart, ThoiLuongPhut = 45, TrangThai = "DaLenLich" };
    var completedSession = new BuoiTap { MaKeHoach = progressPlan.MaKeHoach, NgayTap = todayVn, ThoiLuongPhut = 45, TrangThai = "HoanThanh" };
    var futureSession = new BuoiTap { MaKeHoach = progressPlan.MaKeHoach, NgayTap = todayVn.AddDays(1), ThoiLuongPhut = 45, TrangThai = "DaLenLich" };
    db.BuoiTap.AddRange(missedSession, completedSession, futureSession);
    await db.SaveChangesAsync();
    db.ChiTietBuoiTap.Add(new ChiTietBuoiTap
    {
        // Another exercise, so the history isolation check on the test exercise stays empty for this member.
        MaBuoiTap = completedSession.MaBuoiTap,
        MaBaiTap = await db.BaiTap.Where(x => x.MaBaiTap != exercise.MaBaiTap).Select(x => x.MaBaiTap).FirstAsync(),
        HiepSo = 1, SoLan = 10, ThoiDiem = DateTime.UtcNow
    });
    await db.SaveChangesAsync();

    var realStore = new NoiBan { TenNoiBan = testMarker + " REAL STORE", LoaiNoiBan = "SieuThi" };
    var sampleStore = new NoiBan { TenNoiBan = testMarker + " SAMPLE STORE", LoaiNoiBan = "SieuThi" };
    var realOnlyFood = TestFood(testMarker + " FOOD REAL ONLY");
    var priorityFood = TestFood(testMarker + " FOOD REAL PRIORITY");
    var sampleOnlyFood = TestFood(testMarker + " FOOD SAMPLE ONLY");
    var overrideFood = TestFood(testMarker + " FOOD MEMBER OVERRIDE");
    var unpricedFood = TestFood(testMarker + " FOOD WITHOUT PRICE");
    db.NoiBan.AddRange(realStore, sampleStore);
    db.ThucPham.AddRange(realOnlyFood, priorityFood, sampleOnlyFood, overrideFood, unpricedFood);
    db.HoSoDinhDuong.Add(new HoSoDinhDuong
    {
        MaHoiVien = otherMember.MaHoiVien, MucTieu = "Duy trì", HeSoVanDong = 1.2m, NganSachNgayVnd = 80_000
    });
    db.ChiSoCoThe.Add(new ChiSoCoThe
    {
        MaHoiVien = otherMember.MaHoiVien, NgayDo = DateTime.Today, ChieuCaoCm = 180m, CanNangKg = 80m
    });
    await db.SaveChangesAsync();

    db.GiaThucPham.AddRange(
        TestMarketPrice(realOnlyFood, realStore, 10_000m, false),
        TestMarketPrice(priorityFood, realStore, 20_000m, false),
        TestMarketPrice(priorityFood, sampleStore, 1_000m, true),
        TestMarketPrice(sampleOnlyFood, sampleStore, 15_000m, true),
        TestMarketPrice(overrideFood, realStore, 25_000m, false),
        TestMarketPrice(overrideFood, sampleStore, 15_000m, true));
    db.GiaRiengHoiVien.Add(new GiaRiengHoiVien
    {
        MaHoiVien = otherMember.MaHoiVien, MaThucPham = overrideFood.MaThucPham,
        GiaVnd = 5_000m, KhoiLuongGram = 100m, NgayCapNhat = DateTime.Today
    });
    var breakfast = new MonAn { TenMon = testMarker + " BREAKFAST", LoaiBua = "Sang", CachCheBien = "Luoc" };
    var lunch = new MonAn { TenMon = testMarker + " LUNCH", LoaiBua = "Trua", CachCheBien = "Luoc" };
    var dinner = new MonAn { TenMon = testMarker + " DINNER", LoaiBua = "Toi", CachCheBien = "Luoc" };
    db.MonAn.AddRange(breakfast, lunch, dinner);
    await db.SaveChangesAsync();
    db.CongThucMon.AddRange(
        new CongThucMon { MaMonAn = breakfast.MaMonAn, MaThucPham = realOnlyFood.MaThucPham, SoGram = 100m },
        new CongThucMon { MaMonAn = breakfast.MaMonAn, MaThucPham = priorityFood.MaThucPham, SoGram = 100m },
        new CongThucMon { MaMonAn = lunch.MaMonAn, MaThucPham = sampleOnlyFood.MaThucPham, SoGram = 100m },
        new CongThucMon { MaMonAn = dinner.MaMonAn, MaThucPham = overrideFood.MaThucPham, SoGram = 100m });
    await db.SaveChangesAsync();

    apiProcess = StartApi(connectionString);
    using var http = new HttpClient
    {
        BaseAddress = new Uri(apiUrl),
        Timeout = TimeSpan.FromSeconds(5)
    };
    await WaitUntilReadyAsync(http, apiProcess);
    Console.WriteLine("API test: API is ready; verifying endpoints...");

    var brandResponse = await http.GetAsync("/api/organization");
    brandResponse.EnsureSuccessStatusCode();
    using var brand = JsonDocument.Parse(await brandResponse.Content.ReadAsStringAsync());
    var allowedBrandFields = new[] { "isConfigured", "displayName", "siteName", "hasLogo" };
    Ensure(brand.RootElement.EnumerateObject().All(x => allowedBrandFields.Contains(x.Name)), "Public branding exposes only the approved public fields.");
    Ensure(brandResponse.Headers.CacheControl?.NoStore == true, "Brand changes must not be retained by shared caches.");

    Ensure((int)(await http.GetAsync("/api/member/gym")).StatusCode == 401, "Gym contact must require a signed-in member.");
    var anonymous = await http.GetAsync("/api/member/me");
    Ensure((int)anonymous.StatusCode == 401, "Protected member endpoint must reject anonymous access.");
    Ensure((int)(await http.GetAsync("/api/member/training-profile")).StatusCode == 401, "Training profile must reject anonymous access.");
    Ensure((int)(await http.GetAsync("/api/member/freezes")).StatusCode == 401, "Member freezes must reject anonymous access.");
    Ensure((int)(await http.PostAsJsonAsync("/api/member/freezes", new { start = "2026-12-20", days = 1 })).StatusCode == 401, "Freeze requests must reject anonymous access.");
    Ensure((int)(await http.GetAsync("/api/member/progress/plan")).StatusCode == 401, "Plan progress must reject anonymous access.");
    Ensure((int)(await http.GetAsync("/api/member/nutrition/profile")).StatusCode == 401, "Nutrition profile must reject anonymous access.");
    Ensure((int)(await http.GetAsync("/api/member/exercises")).StatusCode == 401, "Exercises must reject anonymous access.");
    Ensure((int)(await http.GetAsync("/api/member/training-plans/current")).StatusCode == 401, "Plans must reject anonymous access.");
    Ensure((int)(await http.GetAsync("/api/member/training-sessions")).StatusCode == 401, "Sessions must reject anonymous access.");
    Ensure((int)(await http.PostAsJsonAsync("/api/member/training-plans/suggest", new { })).StatusCode == 401, "Plan suggestion must reject anonymous access.");
    Ensure((int)(await http.PostAsJsonAsync("/api/auth/change-password", new { currentPassword = memberPassword, newPassword = memberPassword + "New", confirmPassword = memberPassword + "New" })).StatusCode == 401,
        "Changing a password must reject anonymous access.");

    var loginResponse = await http.PostAsJsonAsync("/api/auth/login", new
    {
        userNameOrEmail = memberUserName,
        password = memberPassword
    });
    loginResponse.EnsureSuccessStatusCode();
    using var loginJson = JsonDocument.Parse(await loginResponse.Content.ReadAsStringAsync());
    var token = loginJson.RootElement.GetProperty("accessToken").GetString();
    Ensure(!string.IsNullOrWhiteSpace(token), "Login must return an access token.");
    var firstRefresh = loginJson.RootElement.GetProperty("refreshToken").GetString()!;
    var refreshed = await http.PostAsJsonAsync("/api/auth/refresh", new { refreshToken = firstRefresh });
    refreshed.EnsureSuccessStatusCode();
    using (var refreshedJson = JsonDocument.Parse(await refreshed.Content.ReadAsStringAsync()))
        token = refreshedJson.RootElement.GetProperty("accessToken").GetString();
    Ensure((int)(await http.PostAsJsonAsync("/api/auth/refresh", new { refreshToken = "not-a-token" })).StatusCode == 401,
        "A forged refresh token must be rejected.");
    http.DefaultRequestHeaders.Authorization = new("Bearer", token);
    Ensure((await http.GetAsync("/api/member/me")).IsSuccessStatusCode, "A refreshed access token must work on member endpoints.");
    var gymStatus = (int)(await http.GetAsync("/api/member/gym")).StatusCode;
    Ensure(gymStatus is 200 or 204, "A signed-in member must be able to read the gym contact.");
    using var otherHttp = new HttpClient { BaseAddress = new Uri(apiUrl), Timeout = TimeSpan.FromSeconds(5) };
    var otherLoginResponse = await otherHttp.PostAsJsonAsync("/api/auth/login", new
    {
        userNameOrEmail = "fitgym_api_other_member_test", password = memberPassword
    });
    otherLoginResponse.EnsureSuccessStatusCode();
    using (var otherLogin = JsonDocument.Parse(await otherLoginResponse.Content.ReadAsStringAsync()))
        otherHttp.DefaultRequestHeaders.Authorization = new("Bearer", otherLogin.RootElement.GetProperty("accessToken").GetString());

    using (var pricesResponse = await otherHttp.GetAsync("/api/member/nutrition/prices"))
    {
        Ensure((int)pricesResponse.StatusCode == 200, "Nutrition prices must load for a signed-in member.");
        using var pricesJson = JsonDocument.Parse(await pricesResponse.Content.ReadAsStringAsync());
        var prices = pricesJson.RootElement.EnumerateArray().ToArray();
        var realOnlyPrice = prices.FirstOrDefault(x => x.GetProperty("foodName").GetString() == testMarker + " FOOD REAL ONLY");
        Ensure(realOnlyPrice.ValueKind != JsonValueKind.Undefined && !realOnlyPrice.GetProperty("sampleData").GetBoolean() &&
               realOnlyPrice.GetProperty("priceVnd").GetDecimal() == 10_000m,
            "A real market price must be listed even when it is not sample data.");
        var priorityPrices = prices.Where(x => x.GetProperty("foodName").GetString() == testMarker + " FOOD REAL PRIORITY").ToArray();
        Ensure(priorityPrices.Length == 1 && !priorityPrices[0].GetProperty("sampleData").GetBoolean() &&
               priorityPrices[0].GetProperty("priceVnd").GetDecimal() == 20_000m,
            "Real market prices must take priority over sample prices.");
        var sampleOnlyPrice = prices.Single(x => x.GetProperty("foodName").GetString() == testMarker + " FOOD SAMPLE ONLY");
        Ensure(sampleOnlyPrice.GetProperty("sampleData").GetBoolean() &&
               sampleOnlyPrice.GetProperty("priceVnd").GetDecimal() == 15_000m,
            "Sample prices must remain available when a food has no real market price.");
        var ownPrice = prices.Single(x => x.GetProperty("foodName").GetString() == testMarker + " FOOD MEMBER OVERRIDE");
        Ensure(ownPrice.GetProperty("memberOverride").GetBoolean() && ownPrice.GetProperty("priceVnd").GetDecimal() == 5_000m,
            "A member's personal price must take priority over market prices.");
        var unpriced = prices.Single(x => x.GetProperty("foodName").GetString() == testMarker + " FOOD WITHOUT PRICE");
        Ensure(unpriced.GetProperty("priceVnd").ValueKind == JsonValueKind.Null &&
               unpriced.GetProperty("packageWeightGram").ValueKind == JsonValueKind.Null &&
               unpriced.GetProperty("recordedAt").ValueKind == JsonValueKind.Null,
            "Foods without market or member prices must still be listed with null price fields.");
    }
    using (var weekResponse = await otherHttp.PostAsJsonAsync("/api/member/nutrition/week", new { start = todayVn.ToString("yyyy-MM-dd") }))
    {
        Ensure((int)weekResponse.StatusCode == 200,
            "A weekly menu must be created from real-only, sample, and member-specific food prices.");
        using var weekJson = JsonDocument.Parse(await weekResponse.Content.ReadAsStringAsync());
        var meals = weekJson.RootElement.GetProperty("meals").EnumerateArray().ToArray();
        Ensure(meals.Length == 21, "A generated nutrition week contains 21 meals.");
        // Real dishes share the catalogue, so only the fixture dishes the planner picked have known costs.
        var fixtureCosts = new Dictionary<string, decimal>
        {
            [testMarker + " BREAKFAST"] = 30_000m, [testMarker + " LUNCH"] = 15_000m, [testMarker + " DINNER"] = 5_000m
        };
        var fixtureMeals = meals.Where(x => fixtureCosts.ContainsKey(x.GetProperty("dish").GetString()!)).ToArray();
        Ensure(fixtureMeals.All(x =>
            {
                var portion = x.GetProperty("portion").GetDecimal();
                return portion is >= 0.5m and <= 3m && portion * 2m % 1m == 0 &&
                       x.GetProperty("costVnd").GetDecimal() / portion == fixtureCosts[x.GetProperty("dish").GetString()!];
            }),
            "Menu costs must include the persisted portion and retain real, sample, and member price priority.");
    }
    var saveUnpricedResponse = await otherHttp.PutAsJsonAsync("/api/member/nutrition/prices", new
    {
        foodId = unpricedFood.MaThucPham,
        priceVnd = 12_000m,
        packageWeightGram = 250m
    });
    Ensure((int)saveUnpricedResponse.StatusCode == 204,
        "A member must be able to add a personal price for a food without a market price.");
    using (var updatedPrices = JsonDocument.Parse(await otherHttp.GetStringAsync("/api/member/nutrition/prices")))
    {
        var updatedUnpriced = updatedPrices.RootElement.EnumerateArray()
            .Single(x => x.GetProperty("foodId").GetInt32() == unpricedFood.MaThucPham);
        Ensure(updatedUnpriced.GetProperty("memberOverride").GetBoolean() &&
               updatedUnpriced.GetProperty("priceVnd").GetDecimal() == 12_000m &&
               updatedUnpriced.GetProperty("packageWeightGram").GetDecimal() == 250m,
            "A saved personal price must replace null market price fields for that member.");
    }

    // Absurd input is refused with a reason, never a crash.
    async Task ExpectRefusedAsync(string what, Task<HttpResponseMessage> call)
    {
        var response = await call; var text = await response.Content.ReadAsStringAsync();
        Ensure((int)response.StatusCode == 400 && JsonDocument.Parse(text).RootElement.TryGetProperty("message", out _), $"{what} must be refused with 400 and a message, got {(int)response.StatusCode}.");
    }
    foreach (var path in new[] { "check-ins?to=9999-12-31", "check-ins?from=0001-01-01&to=0001-01-02", "training-sessions?from=9999-12-31", "nutrition/week?start=9999-12-31", "nutrition/warnings?start=9999-12-31", "nutrition/week?start=0001-01-01" })
        await ExpectRefusedAsync(path, otherHttp.GetAsync("/api/member/" + path));
    await ExpectRefusedAsync("A menu for year 9999", otherHttp.PostAsJsonAsync("/api/member/nutrition/week", new { start = "9999-12-31" }));
    await ExpectRefusedAsync("A budget of 1e20", otherHttp.PutAsJsonAsync("/api/member/nutrition/profile", new { goal = "Duy trì", activityFactor = 1.55m, dailyBudgetVnd = 1e20m }));
    foreach (var (price, weight) in new[] { (1e20m, 100m), (0.0001m, 100m), (1000m, 0.001m), (1000m, 1e12m) })
        await ExpectRefusedAsync($"A price of {price} for {weight} g", otherHttp.PutAsJsonAsync("/api/member/nutrition/prices", new { foodId = unpricedFood.MaThucPham, priceVnd = price, packageWeightGram = weight }));
    await ExpectRefusedAsync("An empty sore-muscle entry", otherHttp.PostAsJsonAsync("/api/member/recovery-checkins", new { sleepHours = 7, energy = 3, soreness = 2, muscleSoreness = new object?[] { null } }));
    await ExpectRefusedAsync("Unreadable JSON", otherHttp.PutAsync("/api/member/nutrition/prices", new StringContent("{oops", System.Text.Encoding.UTF8, "application/json")));

    // Five renewals at once with different keys: one is created, the others are told to retry.
    var raceQuote = JsonDocument.Parse(await otherHttp.GetStringAsync($"/api/member/renewals/quote?registrationId={otherRegistration.MaDangKy}&packageId={package.MaGoiTap}")).RootElement;
    var renewals = await Task.WhenAll(Enumerable.Range(0, 5).Select(_ => otherHttp.PostAsJsonAsync("/api/member/renewals", new
    {
        sourceRegistrationId = otherRegistration.MaDangKy, packageId = package.MaGoiTap, expectedStartDate = raceQuote.GetProperty("startDate").GetDateTime(),
        expectedEndDate = raceQuote.GetProperty("endDate").GetDateTime(), expectedTotalAmount = raceQuote.GetProperty("totalAmount").GetDecimal(), requestKey = Guid.NewGuid().ToString("N")
    })));
    foreach (var lost in renewals.Where(x => !x.IsSuccessStatusCode))
        Ensure((int)lost.StatusCode is 400 or 409 && (await lost.Content.ReadAsStringAsync()).Contains("message"), $"A renewal that lost the race needs a readable answer, got {(int)lost.StatusCode}.");
    var racePending = await db.DangKyGoiTap.AsNoTracking().Where(x => x.MaHoiVien == otherMember.MaHoiVien && x.TrangThai == "ChoThanhToan").Select(x => x.MaDangKy).ToListAsync();
    Ensure(renewals.Count(x => x.IsSuccessStatusCode) == 1 && racePending.Count == 1, "Five parallel renewals create exactly one request.");
    await db.ThanhToan.Where(x => x.MaDangKy != null && racePending.Contains(x.MaDangKy.Value)).ExecuteDeleteAsync();
    await db.DangKyGoiTap.Where(x => racePending.Contains(x.MaDangKy)).ExecuteDeleteAsync();

    using (var currentSubscription = JsonDocument.Parse(await otherHttp.GetStringAsync("/api/member/subscriptions/current")))
    {
        var subscriptionJson = currentSubscription.RootElement;
        Ensure(subscriptionJson.GetProperty("effectiveEndDate").GetDateTime().Date == otherRegistration.NgayKetThuc.Date &&
               subscriptionJson.GetProperty("frozenUntil").ValueKind == JsonValueKind.Null &&
               subscriptionJson.GetProperty("maxFreezeDays").GetInt32() == 7 && !subscriptionJson.GetProperty("pendingFreeze").GetBoolean(),
            "Current subscription must expose the effective end, active freeze, allowed days and pending status.");
    }
    var freezeDate = todayVn.AddDays(1).ToString("yyyy-MM-dd");
    var freezeResponse = await otherHttp.PostAsJsonAsync("/api/member/freezes", new { start = freezeDate, days = 7, reason = "API functional test" });
    Ensure((int)freezeResponse.StatusCode == 201, "A paid current subscription must accept one member freeze request.");
    using var freezeResult = JsonDocument.Parse(await freezeResponse.Content.ReadAsStringAsync());
    var requestedFreezeId = freezeResult.RootElement.GetProperty("id").GetInt32();
    using (var freezeList = JsonDocument.Parse(await otherHttp.GetStringAsync("/api/member/freezes")))
    {
        var item = freezeList.RootElement.EnumerateArray().Single(x => x.GetProperty("id").GetInt32() == requestedFreezeId);
        Ensure(item.GetProperty("registrationId").GetInt32() == otherRegistration.MaDangKy &&
               item.GetProperty("packageName").GetString() == package.TenGoi && item.GetProperty("days").GetInt32() == 7 &&
               item.GetProperty("status").GetString() == "ChoDuyet",
            "Freeze history must return the current member's package and request fields.");
    }
    using (var pendingSubscription = JsonDocument.Parse(await otherHttp.GetStringAsync("/api/member/subscriptions/current")))
        Ensure(pendingSubscription.RootElement.GetProperty("pendingFreeze").GetBoolean(), "The current subscription must show its pending freeze request.");
    var duplicateFreeze = await otherHttp.PostAsJsonAsync("/api/member/freezes", new { start = freezeDate, days = 1 });
    Ensure((int)duplicateFreeze.StatusCode == 400, "A second pending freeze request must be rejected.");

    db.ChangeTracker.Clear();
    var approvedFreeze = await db.BaoLuu.SingleAsync(x => x.MaBaoLuu == requestedFreezeId);
    approvedFreeze.TrangThai = "DaDuyet";
    approvedFreeze.MaNguoiDuyet = employee.MaNhanVien;
    approvedFreeze.NgayDuyet = DateTime.UtcNow;
    var extendedRegistration = await db.DangKyGoiTap.SingleAsync(x => x.MaDangKy == otherRegistration.MaDangKy);
    extendedRegistration.NgayKetThuc = extendedRegistration.NgayKetThuc.AddDays(approvedFreeze.SoNgay);
    var effectiveEndDate = extendedRegistration.NgayKetThuc.Date;
    await db.SaveChangesAsync();
    using (var approvedSubscription = JsonDocument.Parse(await otherHttp.GetStringAsync("/api/member/subscriptions/current")))
    {
        var subscriptionJson = approvedSubscription.RootElement;
        Ensure(subscriptionJson.GetProperty("endDate").GetDateTime().Date == effectiveEndDate.AddDays(-approvedFreeze.SoNgay) &&
               subscriptionJson.GetProperty("effectiveEndDate").GetDateTime().Date == effectiveEndDate,
            "An approved freeze must restore the original end date and retain the extended effective end date.");
    }

    using (var planProgress = JsonDocument.Parse(await otherHttp.GetStringAsync("/api/member/progress/plan")))
    {
        var progress = planProgress.RootElement;
        var week = progress.GetProperty("thisWeek");
        var planned = new[] { missedSession, completedSession, futureSession }
            .Count(x => x.NgayTap.Date >= currentWeekStart && x.NgayTap.Date < currentWeekStart.AddDays(7));
        var completed = new[] { missedSession, completedSession, futureSession }
            .Count(x => x.NgayTap.Date >= currentWeekStart && x.NgayTap.Date < currentWeekStart.AddDays(7) && x.TrangThai == "HoanThanh");
        var missed = new[] { missedSession, completedSession, futureSession }
            .Count(x => x.NgayTap.Date >= currentWeekStart && x.NgayTap.Date < currentWeekStart.AddDays(7) && x.NgayTap.Date < todayVn && x.TrangThai != "HoanThanh");
        var sessionsLeft = new[] { missedSession, completedSession, futureSession }
            .Count(x => x.NgayTap.Date >= todayVn && x.TrangThai != "HoanThanh");
        var recent = progress.GetProperty("last4Weeks");
        Ensure(progress.GetProperty("planName").GetString() == progressPlan.TenKeHoach &&
               progress.GetProperty("endDate").GetDateTime().Date == progressPlan.NgayKetThuc.Date &&
               week.GetProperty("planned").GetInt32() == planned && week.GetProperty("completed").GetInt32() == completed &&
               week.GetProperty("missed").GetInt32() == missed && progress.GetProperty("sessionsLeft").GetInt32() == sessionsLeft &&
               recent.GetProperty("checkInDays").GetInt32() == 2 && recent.GetProperty("trainedDays").GetInt32() == 1 &&
               recent.GetProperty("checkInWithoutTraining").GetInt32() == 2,
            "Plan progress must count scheduled, completed and missed sessions and distinct door/training days.");
    }

    Ensure((int)(await http.GetAsync("/api/member/training-profile")).StatusCode == 204,
        "A member without a training profile must receive no content.");
    var invalidTraining = await http.PutAsJsonAsync("/api/member/training-profile", new
    {
        mucTieu = "Tăng cơ", trinhDo = "Mới bắt đầu", soNgayTuan = 8, soPhutBuoi = 60
    });
    Ensure((int)invalidTraining.StatusCode == 400, "Training days outside 1–7 must be rejected.");
    Ensure((int)(await http.PutAsJsonAsync("/api/member/training-profile", new
    { mucTieu = "Tăng cơ", trinhDo = "Mới bắt đầu", soNgayTuan = 3, soPhutBuoi = 0 })).StatusCode == 400,
        "A zero-minute training session must be rejected.");
    var savedTraining = await http.PutAsJsonAsync("/api/member/training-profile", new
    {
        maHoiVien = otherMember.MaHoiVien, mucTieu = "Tăng cơ", trinhDo = "Mới bắt đầu",
        soNgayTuan = 3, soPhutBuoi = 60, dieuKienTap = "Đau gối"
    });
    savedTraining.EnsureSuccessStatusCode();
    using (var training = JsonDocument.Parse(await http.GetStringAsync("/api/member/training-profile")))
        Ensure(training.RootElement.GetProperty("soNgayTuan").GetInt32() == 3 &&
               training.RootElement.GetProperty("mucTieu").GetString() == "Tăng cơ",
            "The member must read their saved training profile.");
    Ensure(await db.HoSoTapLuyen.AsNoTracking().AnyAsync(x => x.MaHoiVien == member.MaHoiVien && x.SoNgayTuan == 3) &&
           await db.HoSoTapLuyen.AsNoTracking().AnyAsync(x => x.MaHoiVien == otherMember.MaHoiVien && x.SoNgayTuan == 2),
        "A supplied member ID must not redirect a profile update to another member.");
    using (var onboardingBefore = JsonDocument.Parse(await http.GetStringAsync("/api/member/onboarding")))
        Ensure(onboardingBefore.RootElement.GetProperty("hasProfile").GetBoolean() &&
               onboardingBefore.RootElement.GetProperty("missing").EnumerateArray().Any(x => x.GetString() == "gender"),
            "An existing profile without the new answers must list them as missing.");
    var onboardingSaved = await http.PutAsJsonAsync("/api/member/onboarding", new
    {
        gender = "Nam", birthYear = DateTime.Today.Year - 30, heightCm = 170m, weightKg = 70m, place = "PhongGym", equipment = new[] { "Dumbbell" }
    });
    Ensure((int)onboardingSaved.StatusCode == 200, "The member must save onboarding answers.");
    using (var onboardingAfter = JsonDocument.Parse(await onboardingSaved.Content.ReadAsStringAsync()))
        Ensure(onboardingAfter.RootElement.GetProperty("tdee").ValueKind == JsonValueKind.Number &&
               onboardingAfter.RootElement.GetProperty("goal").GetString() == "Tăng cơ",
            "Saved onboarding must keep the old goal and return a TDEE estimate.");
    Ensure((int)(await http.PutAsJsonAsync("/api/member/nutrition/profile", new
        { goal = "Duy trì", activityFactor = 1m, dailyBudgetVnd = 80000m })).StatusCode == 400,
        "An activity factor outside the accepted range must be rejected.");
    var nutritionProfile = await http.PutAsJsonAsync("/api/member/nutrition/profile", new
    {
        goal = "Duy trì", activityFactor = 1.55m, dailyBudgetVnd = 80000m,
        kidneyDisease = false, pregnant = false, breastfeeding = false, otherCondition = false
    });
    nutritionProfile.EnsureSuccessStatusCode();
    using (var nutrition = JsonDocument.Parse(await nutritionProfile.Content.ReadAsStringAsync()))
        Ensure(nutrition.RootElement.GetProperty("enabled").GetBoolean() &&
               nutrition.RootElement.GetProperty("targets").ValueKind == JsonValueKind.Object &&
               nutrition.RootElement.GetProperty("targets").GetProperty("kcal").GetInt32() > 800,
            "A member with body metrics must get calculated nutrition targets.");
    var kidneyProfile = await http.PutAsJsonAsync("/api/member/nutrition/profile", new
    {
        goal = "Duy trì", activityFactor = 1.55m, dailyBudgetVnd = 80000m, kidneyDisease = true
    });
    kidneyProfile.EnsureSuccessStatusCode();
    using (var nutrition = JsonDocument.Parse(await http.GetStringAsync("/api/member/nutrition/profile")))
        Ensure(nutrition.RootElement.GetProperty("targets").ValueKind == JsonValueKind.Null &&
               nutrition.RootElement.GetProperty("recommendation").GetString()!.Contains("bác sĩ", StringComparison.Ordinal),
            "A reported kidney condition must hide calculated targets and advise a specialist.");
    var nutritionStart = DateTime.Today.ToString("yyyy-MM-dd");
    var blockedNutritionWeek = await http.PostAsJsonAsync("/api/member/nutrition/week", new { start = nutritionStart });
    Ensure((int)blockedNutritionWeek.StatusCode == 400 &&
           (await blockedNutritionWeek.Content.ReadAsStringAsync()).Contains("bác sĩ", StringComparison.Ordinal),
        "A kidney condition must block week generation with specialist advice.");
    using (var nutritionWarnings = JsonDocument.Parse(await http.GetStringAsync($"/api/member/nutrition/warnings?start={nutritionStart}")))
        Ensure(nutritionWarnings.RootElement.GetArrayLength() == 1 &&
               nutritionWarnings.RootElement[0].GetProperty("alert").GetProperty("code").GetString() == "GROUP",
            "A reported health condition must return the safety advice.");
    var healthyNutritionProfile = await http.PutAsJsonAsync("/api/member/nutrition/profile", new
    {
        goal = "Duy trì", activityFactor = 1.55m, dailyBudgetVnd = 80000m
    });
    healthyNutritionProfile.EnsureSuccessStatusCode();
    var healthyWeek = await http.PostAsJsonAsync("/api/member/nutrition/week", new { start = nutritionStart });
    Ensure((int)healthyWeek.StatusCode == 200,
        "A healthy member must get a week from the sourced foods, prices and recipes in the database.");
    using (var nutritionWeek = JsonDocument.Parse(await http.GetStringAsync($"/api/member/nutrition/week?start={nutritionStart}")))
        Ensure(nutritionWeek.RootElement.GetProperty("meals").GetArrayLength() == 21,
            "The created week must be read back with 21 meals.");
    using (var orderedWeek = JsonDocument.Parse(await http.GetStringAsync($"/api/member/nutrition/week?start={nutritionStart}")))
        Ensure(orderedWeek.RootElement.GetProperty("meals").EnumerateArray().Take(3).Select(x => x.GetProperty("meal").GetString())
                   .SequenceEqual(["Sang", "Trua", "Toi"]),
            "Meals of a day must be listed breakfast, lunch, dinner.");

    // The weekly shopping list keeps its ticks in NGUYEN_LIEU_DA_MUA, per member and week.
    var monday = DateTime.Today.AddDays(-(((int)DateTime.Today.DayOfWeek + 6) % 7));
    async Task<int[]> BoughtAsync(HttpClient client)
    {
        using var week = JsonDocument.Parse(await client.GetStringAsync($"/api/member/nutrition/week?start={monday:yyyy-MM-dd}"));
        return week.RootElement.GetProperty("boughtFoodIds").EnumerateArray().Select(x => x.GetInt32()).ToArray();
    }
    async Task<int> TickAsync(int foodId, DateTime start, bool bought) => (int)(await http.PutAsJsonAsync(
        $"/api/member/nutrition/shopping/{foodId}", new { start = start.ToString("yyyy-MM-dd"), bought })).StatusCode;
    int shoppingFood;
    using (var shoppingWeek = JsonDocument.Parse(await http.GetStringAsync($"/api/member/nutrition/week?start={monday:yyyy-MM-dd}")))
        shoppingFood = shoppingWeek.RootElement.GetProperty("dailySummaries")[0].GetProperty("ingredients")[0].GetProperty("foodId").GetInt32();
    Ensure((await BoughtAsync(http)).Length == 0, "A new week starts with nothing bought.");
    Ensure(await TickAsync(shoppingFood, monday, true) == 204 && await TickAsync(shoppingFood, monday, true) == 204
           && (await BoughtAsync(http)).SequenceEqual([shoppingFood]),
        "Ticking a food twice must keep one row and be read back with the week.");
    Ensure(await db.NguyenLieuDaMua.AsNoTracking().CountAsync(x => x.MaThucPham == shoppingFood && x.TuanBatDau == monday && x.NgayMua == DateTime.Today) >= 1
           && !(await BoughtAsync(otherHttp)).Contains(shoppingFood),
        "The tick must be stored in SQL for this member only.");
    Ensure(await TickAsync(shoppingFood, monday.AddDays(1), true) == 400, "A shopping week must start on a Monday.");
    Ensure(await TickAsync(shoppingFood, monday.AddDays(70), true) == 400 && await TickAsync(int.MaxValue, monday, true) == 400,
        "A food outside the menu of the week must be rejected.");
    var ticks = await Task.WhenAll(Enumerable.Range(0, 6).Select(_ => TickAsync(shoppingFood, monday, false)));
    Ensure(ticks.All(x => x == 204) && (await BoughtAsync(http)).Length == 0, "Clearing a tick must remove it, also when sent several times.");
    ticks = await Task.WhenAll(Enumerable.Range(0, 6).Select(_ => TickAsync(shoppingFood, monday, true)));
    Ensure(ticks.All(x => x == 204) && (await BoughtAsync(http)).SequenceEqual([shoppingFood]), "The same tick sent several times at once must succeed.");
    Ensure((int)(await http.PutAsJsonAsync("/api/member/nutrition/prices", new
        { foodId = 0, priceVnd = -1m, packageWeightGram = 0m })).StatusCode == 400,
        "An invalid personal food price must be rejected.");
    using (var nutritionPrices = JsonDocument.Parse(await http.GetStringAsync("/api/member/nutrition/prices")))
        Ensure(nutritionPrices.RootElement.ValueKind == JsonValueKind.Array,
            "Food prices must be returned as a member-scoped list.");
    Ensure((int)(await http.PutAsJsonAsync("/api/member/onboarding", new { gender = "X" })).StatusCode == 400, "An unknown gender must be rejected.");
    Ensure((int)(await http.PostAsJsonAsync("/api/member/body-metrics", new { heightCm = 170m, weightKg = 400m })).StatusCode == 400,
        "An impossible weight must be rejected.");
    using (var metrics = JsonDocument.Parse(await http.GetStringAsync("/api/member/body-metrics")))
        Ensure(metrics.RootElement.GetArrayLength() == 1 && metrics.RootElement[0].GetProperty("weightKg").GetDecimal() == 70m,
            "Body metrics must list today's measurement once.");
    using (var exercises = JsonDocument.Parse(await http.GetStringAsync("/api/member/exercises?search=SQUAT")))
        Ensure(exercises.RootElement.EnumerateArray().Any(x => x.GetProperty("maBaiTap").GetInt32() == exercise.MaBaiTap &&
               x.GetProperty("hoTroAI").GetBoolean()), "Exercise search must expose matching AI capability.");
    using (var detail = JsonDocument.Parse(await http.GetStringAsync($"/api/member/exercises/{exercise.MaBaiTap}")))
        Ensure(detail.RootElement.GetProperty("moTa").GetString() == "Hạ người và đứng lên" &&
               detail.RootElement.GetProperty("linkVideo").GetString() == "https://example.test/squat" &&
               detail.RootElement.GetProperty("dungCu").GetString() == "Barbell" &&
               detail.RootElement.GetProperty("guide").GetProperty("steps")[0].GetProperty("text").GetString() == "Đẩy hông ra sau",
            "Exercise detail must expose its description, video link, equipment code and guide.");
    using (var detail = JsonDocument.Parse(await http.GetStringAsync($"/api/member/exercises/{exercise.MaBaiTap}")))
    {
        var rules = detail.RootElement.GetProperty("goiYMucTieu").EnumerateArray().ToList();
        var gain = rules.Single(x => x.GetProperty("tenMucTieu").GetString() == "Tăng cơ");
        Ensure(rules.Count == 3 && gain.GetProperty("soHiep").GetInt32() == 3 && gain.GetProperty("soLanToiThieu").GetInt32() == 10 &&
               gain.GetProperty("soLanToiDa").GetInt32() == 12 && gain.GetProperty("nghiGiay").GetInt32() == 60,
            "Exercise detail must list the three goal rules from MUC_TIEU_TAP, Isolation ranges for an Isolation lift.");
    }
    Ensure((int)(await http.GetAsync("/api/member/exercises/2147483647")).StatusCode == 404,
        "An unknown exercise must return 404.");

    Ensure((int)(await http.GetAsync("/api/member/training-plans/current")).StatusCode == 204,
        "Member must not see an unapproved plan.");
    var planStart = DateTime.UtcNow.AddHours(7).Date;
    var suggestResponse = await http.PostAsJsonAsync("/api/member/training-plans/suggest", new { });
    suggestResponse.EnsureSuccessStatusCode();
    int planId;
    using (var preview = JsonDocument.Parse(await suggestResponse.Content.ReadAsStringAsync()))
    {
        planId = preview.RootElement.GetProperty("maKeHoach").GetInt32();
        Ensure(preview.RootElement.GetProperty("trangThai").GetString() == PlanStatuses.Suggested &&
               preview.RootElement.GetProperty("dieuKienTap").GetString() == "Đau gối" &&
               preview.RootElement.GetProperty("baiTap").GetArrayLength() > 0,
            "Suggestion preview must show exercises, status and the member's stated condition.");
        Ensure(preview.RootElement.GetProperty("baiTap").EnumerateArray().All(x => x.GetProperty("soLanToiDa").GetInt32() >= x.GetProperty("soLan").GetInt32()) &&
               preview.RootElement.GetProperty("phutCardioMoiBuoi").GetInt32() == 0 &&
               preview.RootElement.GetProperty("giamCanAnToan").ValueKind == JsonValueKind.Null,
            "A muscle gain plan must show rep ranges, no cardio and no weight loss reminder.");
        Ensure(preview.RootElement.GetProperty("baiTap").EnumerateArray().All(x => x.GetProperty("tenBuoi").GetString() is "Push" or "Pull" or "Legs"),
            "A 3-day plan must name each day Push, Pull or Legs.");
    }
    Ensure((int)(await http.GetAsync("/api/member/training-plans/current")).StatusCode == 204,
        "Suggested plan must remain hidden from the member.");
    Ensure((int)(await http.GetAsync($"/api/member/training-sessions?from={planStart:yyyy-MM-dd}&to={planStart.AddDays(62):yyyy-MM-dd}")).StatusCode == 400,
        "Session range longer than 62 days must be rejected.");
    Ensure((int)(await http.PostAsJsonAsync($"/api/member/training-plans/{planId}/apply", new { })).StatusCode == 200, "Member must apply own suggestion.");
    Ensure((int)(await http.PostAsJsonAsync($"/api/member/training-plans/{planId}/apply", new { })).StatusCode == 400, "An applied plan must not be applied twice.");
    using (var currentPlan = JsonDocument.Parse(await http.GetStringAsync("/api/member/training-plans/current")))
        Ensure(currentPlan.RootElement.GetProperty("baiTap").GetArrayLength() > 0, "Approved plan must contain exercises.");
    // Fat loss: cardio in every session and the safe pace (CDC, NHS: 0.5-1 kg a week) from 70 kg to 65 kg = 5 to 10 weeks.
    Ensure((int)(await http.PutAsJsonAsync("/api/member/onboarding", new { goal = "Giảm mỡ", targetWeightKg = 65m })).StatusCode == 200, "The member must switch to fat loss.");
    using (var lossPlan = JsonDocument.Parse(await (await http.PostAsJsonAsync("/api/member/training-plans/suggest", new { })).Content.ReadAsStringAsync()))
    {
        var safe = lossPlan.RootElement.GetProperty("giamCanAnToan");
        Ensure(lossPlan.RootElement.GetProperty("phutCardioMoiBuoi").GetInt32() > 0 && safe.GetProperty("tuanToiThieu").GetInt32() == 5 &&
               safe.GetProperty("tuanToiDa").GetInt32() == 10 && safe.GetProperty("kgMoiTuanToiDa").GetDecimal() == 1m,
            "A fat loss plan must hold cardio and the safe weekly pace.");
    }
    Ensure((int)(await http.PutAsJsonAsync("/api/member/onboarding", new { goal = "Tăng sức bền" })).StatusCode == 400, "A goal merged into health maintenance must be rejected.");
    using (var sessionRows = JsonDocument.Parse(await http.GetStringAsync($"/api/member/training-sessions?from={planStart:yyyy-MM-dd}&to={planStart.AddDays(27):yyyy-MM-dd}")))
    {
        Ensure(sessionRows.RootElement.GetArrayLength() > 0, "Approved plan must create sessions.");
        var sessionId = sessionRows.RootElement[0].GetProperty("maBuoiTap").GetInt32();
        // The plan's first session may fall on a later weekday; sessions can only be logged within 7 days up to today.
        // Same weekday (its planned exercises depend on it), moved back to the last such day up to today.
        var firstDate = sessionRows.RootElement[0].GetProperty("ngayTap").GetDateTime().Date;
        var loggedDate = firstDate.AddDays(-((firstDate - planStart).Days + 6) / 7 * 7);
        await db.BuoiTap.Where(x => x.MaBuoiTap == sessionId).ExecuteUpdateAsync(set => set.SetProperty(x => x.NgayTap, loggedDate));
        var futureId = sessionRows.RootElement[1].GetProperty("maBuoiTap").GetInt32();
        await db.BuoiTap.Where(x => x.MaBuoiTap == futureId).ExecuteUpdateAsync(set => set.SetProperty(x => x.NgayTap, planStart.AddDays(1)));
        Ensure((int)(await http.PutAsJsonAsync($"/api/member/training-sessions/{futureId}/sets", new { exerciseId = exercise.MaBaiTap, setNumber = 1, reps = 8, weightKg = 30m })).StatusCode == 400 &&
               (int)(await http.PostAsJsonAsync($"/api/member/training-sessions/{futureId}/complete", new { })).StatusCode == 400,
            "A future session must not be logged or marked done.");
        Ensure((int)(await http.GetAsync($"/api/member/training-sessions/{sessionId}/analyses")).StatusCode == 200,
            "Member must be able to read an empty analysis list for own session.");
        int loggedExercise;
        using (var sessionLog = JsonDocument.Parse(await http.GetStringAsync($"/api/member/training-sessions/{sessionId}/log")))
        {
            var first = sessionLog.RootElement.GetProperty("exercises")[0];
            loggedExercise = first.GetProperty("exerciseId").GetInt32();
            Ensure((int)(await http.PutAsJsonAsync($"/api/member/training-sessions/{sessionId}/sets", new
            {
                exerciseId = loggedExercise, setNumber = 1, reps = 10, weightKg = 20m
            })).StatusCode == 204, "Member must log a set in own session.");
        }
        Ensure((int)(await http.PutAsJsonAsync($"/api/member/training-sessions/{sessionId}/sets", new
        {
            exerciseId = exercise.MaBaiTap, setNumber = 1, reps = 8, weightKg = 30m
        })).StatusCode == 204, "Member must log the AI exercise.");
        var aiBody = new { exerciseId = exercise.MaBaiTap, reps = 8, confidence = 0.9m, note = "Độ sâu đạt ở mọi lần.", modelVersion = "mediapipe-pose-lite + luat-1.0" };
        Ensure((int)(await http.PostAsJsonAsync($"/api/member/training-sessions/{sessionId}/analyses", aiBody)).StatusCode == 201,
            "Member must store an AI analysis on own session.");
        Ensure((int)(await http.PostAsJsonAsync($"/api/member/training-sessions/{sessionId}/analyses", aiBody with { confidence = 1.5m })).StatusCode == 400,
            "Confidence above 1 must be rejected.");
        using (var analyses = JsonDocument.Parse(await http.GetStringAsync($"/api/member/training-sessions/{sessionId}/analyses")))
            Ensure(analyses.RootElement.GetArrayLength() == 1 && analyses.RootElement[0].GetProperty("soLanDemDuoc").GetInt32() == 8,
                "The stored analysis must be listed for the session.");
        using (var memberAnalyses = JsonDocument.Parse(await http.GetStringAsync("/api/member/analyses")))
            Ensure(memberAnalyses.RootElement.GetArrayLength() >= 1 &&
                   memberAnalyses.RootElement[0].GetProperty("reps").GetInt32() == 8 &&
                   memberAnalyses.RootElement[0].GetProperty("sessionId").GetInt32() == sessionId &&
                   memberAnalyses.RootElement[0].GetProperty("exerciseName").GetString() == exercise.TenBaiTap,
                "The member's AI history must list the newest analysis with its exercise name.");
        // Practice run from the library (no session) goes to SQL with its evaluation details.
        var practiceBody = new
        {
            exerciseId = exercise.MaBaiTap, reps = 5, confidence = 0.8m, note = (string?)null, modelVersion = "mediapipe-pose-lite + luat-1.0",
            manualReps = 6, fps = 25.0m, device = "web", faults = new[] { new { code = "SQ-DEPTH", count = 1 } }
        };
        Ensure((int)(await http.PostAsJsonAsync("/api/member/analyses", practiceBody)).StatusCode == 201,
            "Member must store a practice run without a session.");
        Ensure(await db.KetQuaPhanTichAI.AnyAsync(x => x.MaBuoiTap == null && x.SoLanDemTay == 6 && x.MaBaiTap == exercise.MaBaiTap
               && db.HoiVien.Any(m => m.MaHoiVien == x.MaHoiVien && m.HoTen.StartsWith(testMarker))),
            "The practice run must be stored for the signed-in member.");
        Ensure((int)(await http.PostAsJsonAsync("/api/member/analyses", practiceBody with { manualReps = -1 })).StatusCode == 400,
            "A negative hand count must be rejected.");
        using (var progress = JsonDocument.Parse(await http.GetStringAsync("/api/member/progress/summary?weeks=8")))
            Ensure(progress.RootElement.GetProperty("weeks").GetArrayLength() == 8 &&
                   progress.RootElement.GetProperty("records").EnumerateArray().Any(x => x.GetProperty("exerciseId").GetInt32() == exercise.MaBaiTap
                       && x.GetProperty("estimated1RmKg").GetDecimal() == 37.2m && x.GetProperty("heaviestKg").GetDecimal() == 30m
                       && x.GetProperty("bestSetVolumeKg").GetDecimal() == 240m && x.GetProperty("mostReps").GetInt32() == 8) &&
                   progress.RootElement.GetProperty("weeks").EnumerateArray().All(x => x.TryGetProperty("reps", out _) && !x.TryGetProperty("seconds", out _)),
                "Progress summary must return 8 weeks with reps and no seconds, and records by kind (Brzycki 30 kg x 8 = 37.2, heaviest 30, set volume 240, 8 reps).");
        using (var insights = JsonDocument.Parse(await http.GetStringAsync("/api/member/progress/insights")))
            Ensure(insights.RootElement.GetProperty("muscleSets").GetArrayLength() == 10 && insights.RootElement.TryGetProperty("aiFaults", out _)
                   && insights.RootElement.TryGetProperty("weight", out _) && insights.RootElement.GetProperty("recovery").ValueKind == JsonValueKind.Null,
                "Progress insights must list weekly sets for every group, AI faults, weight trend and no check-in yet.");
        Ensure((int)(await http.PostAsJsonAsync("/api/member/recovery-checkins", new { sleepHours = 20, energy = 3, soreness = 2 })).StatusCode == 400,
            "An impossible sleep time must be rejected.");
        using (var advice = JsonDocument.Parse(await (await http.PostAsJsonAsync("/api/member/recovery-checkins", new { sleepHours = 5, energy = 3, soreness = 2 })).Content.ReadAsStringAsync()))
            Ensure(advice.RootElement.GetProperty("reduceLoad").GetBoolean(), "Five hours of sleep must suggest a lighter session.");
        using (var settings = JsonDocument.Parse(await http.GetStringAsync("/api/member/settings")))
            Ensure(settings.RootElement.GetProperty("reminderTime").GetString() == "07:00" && settings.RootElement.GetProperty("reminderOn").GetBoolean(),
                "Rest reminder defaults to 07:00 and on.");
        Ensure((int)(await http.PutAsJsonAsync("/api/member/settings", new { reminderTime = "6h", reminderOn = true, nutritionOn = false })).StatusCode == 400
               && (int)(await http.PutAsJsonAsync("/api/member/settings", new { reminderTime = "06:30", reminderOn = true, nutritionOn = false })).StatusCode == 204
               && JsonDocument.Parse(await http.GetStringAsync("/api/member/settings")).RootElement.GetProperty("reminderTime").GetString() == "06:30",
            "A malformed reminder time must be rejected and a valid one stored.");
        Ensure((int)(await http.GetAsync("/api/member/progress/summary?weeks=0")).StatusCode == 400, "Zero weeks must be rejected.");
        using (var history = JsonDocument.Parse(await http.GetStringAsync($"/api/member/exercises/{exercise.MaBaiTap}/history")))
            Ensure(history.RootElement.GetArrayLength() == 1 && history.RootElement[0].GetProperty("bestWeightKg").GetDecimal() == 30m,
                "Exercise history must show the logged session.");
        Ensure((int)(await http.GetAsync("/api/member/exercises/2147483647/history")).StatusCode == 404, "Unknown exercise history must return 404.");
        using (var muscles = JsonDocument.Parse(await http.GetStringAsync("/api/member/muscle-activity?days=7")))
            Ensure(muscles.RootElement.GetArrayLength() == 10 && muscles.RootElement.EnumerateArray().All(x => x.TryGetProperty("secondaryOnly", out _)),
                "Muscle activity must list the 10 fixed groups with the secondaryOnly flag.");
        using (var summary = JsonDocument.Parse(await (await http.PostAsJsonAsync($"/api/member/training-sessions/{sessionId}/finish",
                   new { startedAtUtc = DateTime.UtcNow.AddMinutes(-20) })).Content.ReadAsStringAsync()))
            Ensure(summary.RootElement.GetProperty("sets").GetInt32() == (loggedExercise == exercise.MaBaiTap ? 1 : 2) && summary.RootElement.GetProperty("minutes").GetInt32() == 20,
                "Finishing must summarise the logged sets and duration.");
        Ensure((int)(await http.PostAsJsonAsync($"/api/member/training-sessions/{sessionId}/finish", new { startedAtUtc = DateTime.UtcNow })).StatusCode == 400,
            "A finished session must not be finished again.");
        (await http.PostAsJsonAsync($"/api/member/training-sessions/{sessionId}/complete", new { })).EnsureSuccessStatusCode();
        using (var today = JsonDocument.Parse(await http.GetStringAsync($"/api/member/training-sessions?from={loggedDate:yyyy-MM-dd}&to={loggedDate:yyyy-MM-dd}")))
            Ensure(today.RootElement.EnumerateArray().Single(x => x.GetProperty("maBuoiTap").GetInt32() == sessionId).GetProperty("loggedSets").GetInt32() >= 1,
                "The session list must carry the logged set count.");
        var otherLogin = await http.PostAsJsonAsync("/api/auth/login", new { userNameOrEmail = "fitgym_api_other_member_test", password = memberPassword });
        otherLogin.EnsureSuccessStatusCode();
        using (var otherLoginPayload = JsonDocument.Parse(await otherLogin.Content.ReadAsStringAsync()))
            http.DefaultRequestHeaders.Authorization = new("Bearer", otherLoginPayload.RootElement.GetProperty("accessToken").GetString());
        Ensure((int)(await http.PostAsJsonAsync($"/api/member/training-plans/{planId}/apply", new { })).StatusCode == 404,
            "Another member must not apply this plan.");
        Ensure((int)(await http.PostAsJsonAsync($"/api/member/training-sessions/{sessionId}/complete", new { })).StatusCode == 404 &&
               (int)(await http.GetAsync($"/api/member/training-sessions/{sessionId}/analyses")).StatusCode == 404,
            "Another member must not access or complete this session.");
        Ensure((int)(await http.GetAsync($"/api/member/training-sessions/{sessionId}/log")).StatusCode == 404 &&
               (int)(await http.PutAsJsonAsync($"/api/member/training-sessions/{sessionId}/sets", new { exerciseId = loggedExercise, setNumber = 2, reps = 5 })).StatusCode == 404 &&
               (int)(await http.DeleteAsync($"/api/member/training-sessions/{sessionId}/sets/{loggedExercise}/1")).StatusCode == 404 &&
               (int)(await http.PostAsJsonAsync($"/api/member/training-sessions/{sessionId}/finish", new { startedAtUtc = DateTime.UtcNow })).StatusCode == 404 &&
               (int)(await http.PostAsJsonAsync($"/api/member/training-sessions/{sessionId}/analyses", new { exerciseId = exercise.MaBaiTap, reps = 1, confidence = 0.5m, modelVersion = "x" })).StatusCode == 404,
            "Another member must not read or log this session.");
        using (var otherAnalyses = JsonDocument.Parse(await http.GetStringAsync("/api/member/analyses")))
            Ensure(otherAnalyses.RootElement.EnumerateArray().All(x => x.GetProperty("sessionId").GetInt32() != sessionId),
                "Another member must not see this member's AI history.");
        using (var otherHistory = JsonDocument.Parse(await http.GetStringAsync($"/api/member/exercises/{exercise.MaBaiTap}/history")))
            Ensure(otherHistory.RootElement.GetArrayLength() == 0, "Another member must not see this member's history.");
        http.DefaultRequestHeaders.Authorization = new("Bearer", token);
    }
    Ensure((int)(await http.PostAsJsonAsync("/api/member/training-sessions/2147483647/complete", new { })).StatusCode == 404,
        "Unknown session must return 404.");
    (await http.GetAsync("/api/member/progress?period=week")).EnsureSuccessStatusCode();
    using (var notices = JsonDocument.Parse(await http.GetStringAsync("/api/member/notifications")))
        Ensure(notices.RootElement.EnumerateArray().Any(x => x.GetProperty("id").GetString() == "plan-" + planId),
            "Recently applied plan must produce a member notification.");
    // A package about to end is worth a notice, unless a paid renewal already follows it.
    async Task<int> ExpiryNoticesAsync()
    {
        using var json = JsonDocument.Parse(await http.GetStringAsync("/api/member/notifications"));
        return json.RootElement.EnumerateArray().Count(x => x.GetProperty("id").GetString()!.StartsWith("registration-"));
    }
    var realEnd = registration.NgayKetThuc;
    await db.DangKyGoiTap.Where(x => x.MaDangKy == registration.MaDangKy).ExecuteUpdateAsync(s => s.SetProperty(x => x.NgayKetThuc, todayVn.AddDays(3)));
    Ensure(await ExpiryNoticesAsync() == 1, "A package that ends in 3 days must produce a notice.");
    var renewed = new DangKyGoiTap { MaHoiVien = member.MaHoiVien, MaGoiTap = package.MaGoiTap, MaNhanVien = employee.MaNhanVien, NgayBatDau = todayVn.AddDays(4), NgayKetThuc = todayVn.AddDays(34), TongTien = package.GiaTien, TrangThai = "HieuLuc" };
    db.DangKyGoiTap.Add(renewed); await db.SaveChangesAsync();
    var renewedPayment = new ThanhToan { MaDangKy = renewed.MaDangKy, MaNhanVien = employee.MaNhanVien, SoTien = package.GiaTien, NgayThanhToan = DateTime.UtcNow, PhuongThuc = "TienMat", TrangThai = "ThanhCong", MaYeuCau = "API-TEST-" + Guid.NewGuid().ToString("N") };
    db.ThanhToan.Add(renewedPayment); await db.SaveChangesAsync();
    Ensure(await ExpiryNoticesAsync() == 0, "After a paid renewal the old package ending is not news.");
    await db.ThanhToan.Where(x => x.MaThanhToan == renewedPayment.MaThanhToan).ExecuteDeleteAsync();
    await db.DangKyGoiTap.Where(x => x.MaDangKy == renewed.MaDangKy).ExecuteDeleteAsync();
    db.Entry(renewedPayment).State = EntityState.Detached; db.Entry(renewed).State = EntityState.Detached;
    await db.DangKyGoiTap.Where(x => x.MaDangKy == registration.MaDangKy).ExecuteUpdateAsync(s => s.SetProperty(x => x.NgayKetThuc, realEnd));
    // Read state lives in THONG_BAO_DA_DOC, so it follows the member to any phone.
    using (var readBefore = JsonDocument.Parse(await http.GetStringAsync("/api/member/notifications/read")))
        Ensure(readBefore.RootElement.GetArrayLength() == 0, "A new member must have no read notices.");
    Ensure((int)(await http.PostAsJsonAsync("/api/member/notifications/read", new { ids = new[] { "plan-" + planId } })).StatusCode == 204,
        "Member must mark a current notice as read.");
    Ensure((int)(await http.PostAsJsonAsync("/api/member/notifications/read", new { ids = new[] { "plan-" + planId } })).StatusCode == 204,
        "Marking the same notice again must be accepted without a duplicate row.");
    Ensure((int)(await http.PostAsJsonAsync("/api/member/notifications/read", new { ids = new[] { "payment-2147483647" } })).StatusCode == 400,
        "A notice that is not in the member's list must be rejected.");
    using (var readAfter = JsonDocument.Parse(await http.GetStringAsync("/api/member/notifications/read")))
        Ensure(readAfter.RootElement.GetArrayLength() == 1 && readAfter.RootElement[0].GetString() == "plan-" + planId,
            "The read notice must be returned once.");

    Ensure((int)(await http.PostAsJsonAsync("/api/auth/change-password", new
    { currentPassword = "wrong", newPassword = "FitGym@New2026!", confirmPassword = "FitGym@New2026!" })).StatusCode == 400,
        "An incorrect current password must be rejected.");
    Ensure((int)(await http.PostAsJsonAsync("/api/auth/change-password", new
    { currentPassword = memberPassword, newPassword = "weak", confirmPassword = "weak" })).StatusCode == 400,
        "A weak new password must be rejected by Identity policy.");
    Ensure((int)(await http.PostAsJsonAsync("/api/auth/change-password", new
    { currentPassword = memberPassword, newPassword = "FitGym@New2026!", confirmPassword = "different" })).StatusCode == 400,
        "A password confirmation mismatch must be rejected.");
    var changedPassword = "FitGym@New2026!";
    (await http.PostAsJsonAsync("/api/auth/change-password", new
    { currentPassword = memberPassword, newPassword = changedPassword, confirmPassword = changedPassword })).EnsureSuccessStatusCode();
    Ensure((int)(await http.GetAsync("/api/member/me")).StatusCode == 401,
        "Changing password must revoke the previous bearer token.");
    Ensure((int)(await http.PostAsJsonAsync("/api/auth/refresh", new { refreshToken = firstRefresh })).StatusCode == 401,
        "Changing password must also revoke refresh tokens issued before it.");
    var relogin = await http.PostAsJsonAsync("/api/auth/login", new { userNameOrEmail = memberUserName, password = changedPassword });
    relogin.EnsureSuccessStatusCode();
    using (var reloginPayload = JsonDocument.Parse(await relogin.Content.ReadAsStringAsync()))
        http.DefaultRequestHeaders.Authorization = new("Bearer", reloginPayload.RootElement.GetProperty("accessToken").GetString());
    Ensure((int)(await http.PostAsJsonAsync("/api/auth/login", new
    { userNameOrEmail = memberUserName, password = memberPassword })).StatusCode == 401,
        "The previous password must no longer sign in after a change.");
    var employeeLogin = await http.PostAsJsonAsync("/api/auth/login", new
    { userNameOrEmail = "fitgym_api_employee_test", password = memberPassword });
    Ensure((int)employeeLogin.StatusCode == 401,
        "An employee account must be rejected with 401 at /api/auth/login without leaking role.");
    await LoginMemberAsync(changedPassword);

    foreach (var endpoint in new[]
             {
                 "/api/member/me",
                 "/api/member/subscriptions/current",
                 "/api/member/payments",
                 "/api/member/check-ins"
             })
    {
        var response = await http.GetAsync(endpoint);
        response.EnsureSuccessStatusCode();
        var payload = await response.Content.ReadAsStringAsync();
        Ensure(!payload.Contains("vectorKhuonMat", StringComparison.OrdinalIgnoreCase),
            $"Endpoint {endpoint} must never expose biometric vectors.");
    }

    var profile = await http.GetStringAsync("/api/member/me");
    Ensure(profile.Contains(testMarker + " MEMBER", StringComparison.Ordinal),
        "Profile endpoint must resolve the member linked to the authenticated account.");
    Ensure(profile.Contains("hasActiveFaceData", StringComparison.Ordinal),
        "Profile may expose only the presence of active face data.");

    using var entryHistory = JsonDocument.Parse(await http.GetStringAsync("/api/member/check-ins"));
    Ensure(entryHistory.RootElement.GetArrayLength() == 1 &&
        entryHistory.RootElement[0].GetProperty("status").GetString() == "ThanhCong",
        "Member entry history must exclude failed face recognition attempts.");

    var noGateKey = await http.PostAsJsonAsync("/api/gate/access", new { registrationId = registration.MaDangKy, matched = true });
    Ensure((int)noGateKey.StatusCode == 401, "Gate requests without the configured device credential must be rejected.");
    async Task<HttpResponseMessage> SendGateAsync(string path, object payload)
    {
        using var message = new HttpRequestMessage(HttpMethod.Post, path)
        {
            Content = JsonContent.Create(payload)
        };
        message.Headers.Add("X-FitGym-Gate-Key", gateKey);
        return await http.SendAsync(message);
    }
    // Face check-in: validation always runs; real recognition runs when local sample photos are provided.
    const string tinyPng = "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8/x8AAwMCAO+ip1sAAAAASUVORK5CYII=";
    const string faceConsent = "FITGYM-FACE-CONSENT-001";
    using (var faceStatus = JsonDocument.Parse(await http.GetStringAsync("/api/member/face")))
        Ensure(faceStatus.RootElement.TryGetProperty("enrolled", out _) && !faceStatus.RootElement.ToString().Contains("vector", StringComparison.OrdinalIgnoreCase),
            "Face status must report enrolment without exposing the vector.");
    async Task<(int Status, string Message)> EnrollFaceAsync(object body)
    {
        var response = await http.PostAsJsonAsync("/api/member/face", body);
        var text = await response.Content.ReadAsStringAsync();
        return ((int)response.StatusCode, text.StartsWith('{') && JsonDocument.Parse(text).RootElement.TryGetProperty("message", out var m) ? m.GetString()! : "");
    }
    Ensure(await EnrollFaceAsync(new { images = new[] { tinyPng, tinyPng }, consentVersion = faceConsent }) == (400, "Cần đúng 3 ảnh khuôn mặt."),
        "Enrolment needs three photos.");
    Ensure(await EnrollFaceAsync(new { images = new[] { "not base64!", tinyPng, tinyPng }, consentVersion = faceConsent }) == (400, "Ảnh không hợp lệ."),
        "Malformed photos must be rejected.");
    Ensure(await EnrollFaceAsync(new { images = new[] { tinyPng, tinyPng, tinyPng }, consentVersion = "OLD" }) == (400, "Cần đồng ý đúng nội dung dùng khuôn mặt hiện hành."),
        "Enrolment needs the current consent text.");
    Ensure(await EnrollFaceAsync(new { images = new[] { tinyPng, tinyPng, tinyPng }, consentVersion = faceConsent }) == (400, "Ảnh 1: không thấy khuôn mặt."),
        "Photos without a face must be rejected by the real detector.");
    Ensure((int)(await http.PostAsJsonAsync("/api/gate/face", new { image = tinyPng, eventId = Guid.NewGuid().ToString("N") })).StatusCode == 401,
        "The face gate requires the device credential.");
    using (var noFaceGate = JsonDocument.Parse(await (await SendGateAsync("/api/gate/face", new { image = tinyPng, eventId = Guid.NewGuid().ToString("N") })).Content.ReadAsStringAsync()))
        Ensure(!noFaceGate.RootElement.GetProperty("allowOpen").GetBoolean() && noFaceGate.RootElement.GetProperty("message").GetString() == "Không thấy khuôn mặt.",
            "A frame without a face must not open the door.");
    var faceSamples = Environment.GetEnvironmentVariable("FITGYM_FACE_SAMPLES");
    string Sample(string name) => Convert.ToBase64String(File.ReadAllBytes(Directory.GetFiles(faceSamples!, name + ".*").Single()));
    if (Directory.Exists(faceSamples))
    {
        Ensure((await EnrollFaceAsync(new { images = new[] { Sample("same-1"), Sample("same-2"), Sample("same-1") }, consentVersion = faceConsent })).Status == 200,
            "Three photos of the member must enrol.");
        using var faceGate = JsonDocument.Parse(await (await SendGateAsync("/api/gate/face", new { image = Sample("same-2"), eventId = Guid.NewGuid().ToString("N") })).Content.ReadAsStringAsync());
        Ensure(faceGate.RootElement.GetProperty("allowOpen").GetBoolean() && faceGate.RootElement.GetProperty("memberName").GetString()!.Contains(testMarker) &&
               faceGate.RootElement.GetProperty("checkInId").GetInt32() > 0, "An enrolled member with a paid package must be let in by face.");
        using var strangerGate = JsonDocument.Parse(await (await SendGateAsync("/api/gate/face", new { image = Sample("other"), eventId = Guid.NewGuid().ToString("N") })).Content.ReadAsStringAsync());
        Ensure(!strangerGate.RootElement.GetProperty("allowOpen").GetBoolean(), "Someone else's face must not open the door.");
    }
    var successBefore = await db.LichSuCheckIn.AsNoTracking().CountAsync(x => x.MaDangKy == registration.MaDangKy && x.TrangThai == "ThanhCong");
    var gateAccess = await SendGateAsync("/api/gate/access", new { registrationId = registration.MaDangKy, matched = true });
    gateAccess.EnsureSuccessStatusCode();
    using var accessResult = JsonDocument.Parse(await gateAccess.Content.ReadAsStringAsync());
    Ensure(accessResult.RootElement.GetProperty("allowOpen").GetBoolean(), "Paid member with consent and face data must be eligible at the gate.");
    var permit = accessResult.RootElement.GetProperty("entryPermit").GetString();
    var eventId = Guid.NewGuid().ToString("N");
    var entryRequest = new { registrationId = registration.MaDangKy, entryPermit = permit, eventId };
    var entryResponse = await SendGateAsync("/api/gate/entry", entryRequest);
    entryResponse.EnsureSuccessStatusCode();
    using var entryResult = JsonDocument.Parse(await entryResponse.Content.ReadAsStringAsync());
    var newCheckInId = entryResult.RootElement.GetProperty("checkInId").GetInt32();
    var repeatedEntry = await SendGateAsync("/api/gate/entry", entryRequest);
    repeatedEntry.EnsureSuccessStatusCode();
    using var repeatedEntryResult = JsonDocument.Parse(await repeatedEntry.Content.ReadAsStringAsync());
    Ensure(repeatedEntryResult.RootElement.GetProperty("checkInId").GetInt32() == newCheckInId &&
        await db.LichSuCheckIn.AsNoTracking().CountAsync(x => x.MaDangKy == registration.MaDangKy && x.TrangThai == "ThanhCong") == successBefore + 1,
        "A retried door-open event must not create a duplicate entry.");
    var failureEvent = Guid.NewGuid().ToString("N");
    var firstFailure = await SendGateAsync("/api/gate/access", new { registrationId = registration.MaDangKy, matched = false, eventId = failureEvent });
    firstFailure.EnsureSuccessStatusCode();
    var retriedFailure = await SendGateAsync("/api/gate/access", new { registrationId = registration.MaDangKy, matched = false, eventId = failureEvent });
    retriedFailure.EnsureSuccessStatusCode();
    Ensure(await db.LichSuCheckIn.AsNoTracking().CountAsync(x => x.MaSuKien == failureEvent.ToUpperInvariant()) == 1,
        "A retried failed-recognition event must count as one attempt.");
    await SendGateAsync("/api/gate/access", new { registrationId = registration.MaDangKy, matched = false, eventId = Guid.NewGuid().ToString("N") });
    var thirdFailure = await SendGateAsync("/api/gate/access", new { registrationId = registration.MaDangKy, matched = false, eventId = Guid.NewGuid().ToString("N") });
    thirdFailure.EnsureSuccessStatusCode();
    using var thirdFailureResult = JsonDocument.Parse(await thirdFailure.Content.ReadAsStringAsync());
    Ensure(thirdFailureResult.RootElement.GetProperty("requiresStaffAssistance").GetBoolean() &&
        thirdFailureResult.RootElement.GetProperty("failedAttempts").GetInt32() == 3,
        "The third distinct failed recognition must direct the member to staff without blocking the next person.");
    Ensure((int)(await http.DeleteAsync("/api/member/face")).StatusCode == 204, "A member can delete their face data.");
    using (var afterDelete = JsonDocument.Parse(await http.GetStringAsync("/api/member/face")))
        Ensure(!afterDelete.RootElement.GetProperty("enrolled").GetBoolean() && !afterDelete.RootElement.GetProperty("consentActive").GetBoolean(),
            "Deleting face data also withdraws the consent.");
    if (Directory.Exists(faceSamples))
        using (var deletedGate = JsonDocument.Parse(await (await SendGateAsync("/api/gate/face", new { image = Sample("same-2"), eventId = Guid.NewGuid().ToString("N") })).Content.ReadAsStringAsync()))
            Ensure(!deletedGate.RootElement.GetProperty("allowOpen").GetBoolean(), "A member who deleted their face must not be recognised.");

    using var current = JsonDocument.Parse(await http.GetStringAsync("/api/member/subscriptions/current"));
    Ensure(current.RootElement.GetProperty("registrationId").GetInt32() == registration.MaDangKy, "A future pending renewal must not replace the currently usable paid subscription.");
    await db.DangKyGoiTap.Where(x => x.MaDangKy == registration.MaDangKy).ExecuteUpdateAsync(set => set.SetProperty(x => x.TrangThai, "DaHuy"));
    Ensure((int)(await http.GetAsync("/api/member/subscriptions/current")).StatusCode == 204, "Only a pending future renewal means there is no current subscription.");
    await db.Users.Where(x => x.Id == memberUser.Id).ExecuteUpdateAsync(set => set.SetProperty(x => x.TrangThai, "NgungHoatDong"));
    Ensure((int)(await http.GetAsync("/api/member/me")).StatusCode == 401, "Disabling an account must revoke an already issued member token.");
    await db.Users.Where(x => x.Id == memberUser.Id).ExecuteUpdateAsync(set => set.SetProperty(x => x.TrangThai, "HoatDong"));
    async Task LoginMemberAsync(string secret)
    {
        var elapsed = Stopwatch.StartNew();
        var response = await http.PostAsJsonAsync("/api/auth/login", new { userNameOrEmail = memberUserName, password = secret });
        response.EnsureSuccessStatusCode();
        Console.WriteLine($"API test: member re-login completed in {elapsed.ElapsedMilliseconds} ms.");
        using var payload = JsonDocument.Parse(await response.Content.ReadAsStringAsync());
        http.DefaultRequestHeaders.Authorization = new("Bearer", payload.RootElement.GetProperty("accessToken").GetString());
    }
    await LoginMemberAsync(changedPassword);
    var services = new ServiceCollection();
    services.AddLogging(); services.AddDataProtection(); services.AddFitGymInfrastructure(connectionString);
    await using (var provider = services.BuildServiceProvider())
    await using (var scope = provider.CreateAsyncScope())
    {
        var manager = scope.ServiceProvider.GetRequiredService<UserManager<AppUser>>();
        var account = (await manager.FindByIdAsync(memberUser.Id.ToString()))!;
        var reset = await manager.ResetPasswordAsync(account, await manager.GeneratePasswordResetTokenAsync(account), changedPassword + "Changed");
        Ensure(reset.Succeeded, "Member password reset must execute through actual Identity providers.");
    }
    Ensure((int)(await http.GetAsync("/api/member/me")).StatusCode == 401, "Password reset must invalidate the previous API token.");
    await LoginMemberAsync(changedPassword + "Changed");
    await db.ThanhToan.Where(x => x.MaDangKy == pendingRenewal.MaDangKy).ExecuteDeleteAsync();
    await db.DangKyGoiTap.Where(x => x.MaDangKy == pendingRenewal.MaDangKy).ExecuteDeleteAsync();
    await db.DangKyGoiTap.Where(x => x.MaDangKy == registration.MaDangKy)
        .ExecuteUpdateAsync(set => set.SetProperty(x => x.TrangThai, "HieuLuc"));
    var packagesResponse = await http.GetAsync("/api/member/packages");
    packagesResponse.EnsureSuccessStatusCode();
    using var packages = JsonDocument.Parse(await packagesResponse.Content.ReadAsStringAsync());
    Ensure(packages.RootElement.EnumerateArray().Any(x => x.GetProperty("packageId").GetInt32() == package.MaGoiTap),
        "Member API must list actual active packages for renewal.");
    var quoteUrl = $"/api/member/renewals/quote?registrationId={registration.MaDangKy}&packageId={package.MaGoiTap}";
    var quoteResponse = await http.GetAsync(quoteUrl);
    quoteResponse.EnsureSuccessStatusCode();
    using var renewalQuote = JsonDocument.Parse(await quoteResponse.Content.ReadAsStringAsync());
    var quoteStart = renewalQuote.RootElement.GetProperty("startDate").GetDateTime();
    var quoteEnd = renewalQuote.RootElement.GetProperty("endDate").GetDateTime();
    var quoteTotal = renewalQuote.RootElement.GetProperty("totalAmount").GetDecimal();
    Ensure(quoteStart.Date == registration.NgayKetThuc.Date.AddDays(1) && quoteTotal == package.GiaTien,
        "Online renewal quote must follow the existing paid period and use the database price.");
    var renewalRequest = new
    {
        sourceRegistrationId = registration.MaDangKy,
        packageId = package.MaGoiTap,
        expectedStartDate = quoteStart,
        expectedEndDate = quoteEnd,
        expectedTotalAmount = quoteTotal,
        requestKey = Guid.NewGuid().ToString("N")
    };
    var simultaneousRenewals = await Task.WhenAll(
        http.PostAsJsonAsync("/api/member/renewals", renewalRequest),
        http.PostAsJsonAsync("/api/member/renewals", renewalRequest));
    foreach (var response in simultaneousRenewals) response.EnsureSuccessStatusCode();
    using var renewalResult = JsonDocument.Parse(await simultaneousRenewals[0].Content.ReadAsStringAsync());
    var onlineId = renewalResult.RootElement.GetProperty("registrationId").GetInt32();
    using var simultaneousResult = JsonDocument.Parse(await simultaneousRenewals[1].Content.ReadAsStringAsync());
    Ensure(simultaneousResult.RootElement.GetProperty("registrationId").GetInt32() == onlineId,
        "Concurrent submissions of one renewal must resolve to the same registration.");
    var repeatedRenewal = await http.PostAsJsonAsync("/api/member/renewals", renewalRequest);
    repeatedRenewal.EnsureSuccessStatusCode();
    using var repeatedResult = JsonDocument.Parse(await repeatedRenewal.Content.ReadAsStringAsync());
    Ensure(repeatedResult.RootElement.GetProperty("registrationId").GetInt32() == onlineId &&
        await db.DangKyGoiTap.CountAsync(x => x.MaHoiVien == member.MaHoiVien && x.TrangThai == "ChoThanhToan") == 1,
        "Retrying an online renewal must return the original request without creating another charge.");
    var onlineRegistration = await db.DangKyGoiTap.AsNoTracking().SingleAsync(x => x.MaDangKy == onlineId);
    var onlinePayment = await db.ThanhToan.AsNoTracking().SingleAsync(x => x.MaDangKy == onlineId);
    Ensure(onlineRegistration.MaNhanVien == null && onlinePayment.MaNhanVien == null &&
        onlineRegistration.TrangThai == "ChoThanhToan" && onlinePayment.TrangThai == "ChoThanhToan" &&
        onlinePayment.SoTien == quoteTotal,
        "Online renewal must not invent an employee or activate access before payment confirmation.");
    var qrResponse = await http.GetAsync($"/api/member/payments/{onlinePayment.MaThanhToan}/qr");
    qrResponse.EnsureSuccessStatusCode();
    var qrBytes = await qrResponse.Content.ReadAsByteArrayAsync();
    Ensure(qrResponse.Content.Headers.ContentType?.MediaType == "image/png" && qrBytes.Length > 8 &&
        qrBytes[0] == 137 && qrBytes[1] == 80 && qrBytes[2] == 78 && qrBytes[3] == 71 &&
        await db.ThanhToan.AsNoTracking().AnyAsync(x => x.MaThanhToan == onlinePayment.MaThanhToan && x.TrangThai == "ChoThanhToan"),
        "The member QR endpoint must return an image without marking the payment successful.");
    using var onlinePayments = JsonDocument.Parse(await http.GetStringAsync("/api/member/payments"));
    Ensure(onlinePayments.RootElement.EnumerateArray().Any(x => x.GetProperty("registrationId").GetInt32() == onlineId),
        "A member must be able to see the pending renewal payment.");
    // NgayThanhToan is stored in UTC; the app shows the Vietnam day, so 00:00-06:59 must not fall back to yesterday.
    Ensure(onlinePayments.RootElement.EnumerateArray().Single(x => x.GetProperty("paymentId").GetInt32() == onlinePayment.MaThanhToan)
            .GetProperty("paymentDate").GetDateTime() == (await db.ThanhToan.AsNoTracking().SingleAsync(x => x.MaThanhToan == onlinePayment.MaThanhToan)).NgayThanhToan.AddHours(7),
        "Payment times must be returned in Vietnam time.");
    var confirmation = await new MembershipPaymentConfirmation(db).ConfirmAsync(onlinePayment.MaThanhToan, employee.MaNhanVien);
    Ensure(confirmation.Succeeded &&
        await db.DangKyGoiTap.AsNoTracking().AnyAsync(x => x.MaDangKy == onlineId && x.TrangThai == "HieuLuc") &&
        await db.ThanhToan.AsNoTracking().AnyAsync(x => x.MaThanhToan == onlinePayment.MaThanhToan && x.TrangThai == "ThanhCong" && x.MaNhanVien == employee.MaNhanVien),
        "Confirming payment must atomically activate the online renewal and record the confirming employee.");
    // A frozen package must not get an app check-in code (the desk would refuse it anyway).
    Ensure((await http.GetAsync("/api/member/check-in-code")).IsSuccessStatusCode, "An active member gets a check-in code.");
    var apiFreeze = new BaoLuu { MaDangKy = registration.MaDangKy, NgayBatDau = DateTime.Today, SoNgay = 3, TrangThai = "DaDuyet", MaNguoiTao = employee.MaNhanVien, NgayTao = DateTime.UtcNow };
    db.BaoLuu.Add(apiFreeze); await db.SaveChangesAsync();
    var frozenCode = await http.GetAsync("/api/member/check-in-code");
    Ensure(!frozenCode.IsSuccessStatusCode && (await frozenCode.Content.ReadAsStringAsync()).Contains("bảo lưu"), "The app must not issue a check-in code while the package is frozen.");
    db.BaoLuu.Remove(apiFreeze); await db.SaveChangesAsync();
    // Week 9 API checks: daily check-in + defer, progress insights v2, forgot-password, PhaiDoiMatKhau 403 gate & logout.
    using (var beforeDc = JsonDocument.Parse(await http.GetStringAsync("/api/member/daily-checkin/today")))
        Ensure(beforeDc.RootElement.TryGetProperty("checkedIn", out _)
               && beforeDc.RootElement.TryGetProperty("deferredToday", out _)
               && beforeDc.RootElement.TryGetProperty("shouldPrompt", out _),
            "GET /api/member/daily-checkin/today must return check-in prompt state.");
    Ensure((int)(await http.PostAsJsonAsync("/api/member/daily-checkin/defer", new { })).StatusCode == 204,
        "POST /api/member/daily-checkin/defer must persist today's defer in SQL.");
    using (var afterDeferDc = JsonDocument.Parse(await http.GetStringAsync("/api/member/daily-checkin/today")))
        Ensure(afterDeferDc.RootElement.GetProperty("deferredToday").GetBoolean()
               && !afterDeferDc.RootElement.GetProperty("shouldPrompt").GetBoolean(),
            "After deferring, deferredToday must be true and shouldPrompt must be false.");
    using (var dcSave = JsonDocument.Parse(await (await http.PostAsJsonAsync("/api/member/recovery-checkins", new
    {
        sleepHours = 7.5m, energy = 4, soreness = 2, health = "Khoe", mood = 4, weightKg = 71.5m,
        muscleSoreness = new[] { new { group = "Đùi trước", level = 4 } }
    })).Content.ReadAsStringAsync()))
        Ensure(dcSave.RootElement.GetProperty("reduceLoad").GetBoolean()
               && dcSave.RootElement.GetProperty("affectedGroups").EnumerateArray().Any(x => x.GetString() == "Đùi trước"),
            "Daily check-in with muscle soreness 4 must return affectedGroups.");
    using (var insightsV2 = JsonDocument.Parse(await http.GetStringAsync("/api/member/progress/insights")))
        Ensure(insightsV2.RootElement.TryGetProperty("comparison", out _)
               && insightsV2.RootElement.TryGetProperty("adherence", out _)
               && insightsV2.RootElement.TryGetProperty("advice", out _)
               && insightsV2.RootElement.GetProperty("muscleRecovery").GetArrayLength() == 10
               && insightsV2.RootElement.TryGetProperty("dailyCheckIn", out _),
            "GET /api/member/progress/insights must return comparison, adherence, advice, 10 muscleRecovery groups and dailyCheckIn.");

    // Forgot password: anonymous, neutral message for existing & non-existing phones, 1 pending max, 3/day max.
    using (var anonHttp = new HttpClient { BaseAddress = new Uri(apiUrl), Timeout = TimeSpan.FromSeconds(5) })
    {
        Ensure((int)(await anonHttp.PostAsJsonAsync("/api/auth/forgot-password", new { phoneNumber = "123" })).StatusCode == 400,
            "Forgot password with invalid phone format must return 400.");
        var ghostResp = await anonHttp.PostAsJsonAsync("/api/auth/forgot-password", new { phoneNumber = "0999999998" });
        ghostResp.EnsureSuccessStatusCode();
        var ghostMsg = JsonDocument.Parse(await ghostResp.Content.ReadAsStringAsync()).RootElement.GetProperty("message").GetString();
        var realResp = await anonHttp.PostAsJsonAsync("/api/auth/forgot-password", new { phoneNumber = member.SoDienThoai, note = "Quên" });
        realResp.EnsureSuccessStatusCode();
        var realMsg = JsonDocument.Parse(await realResp.Content.ReadAsStringAsync()).RootElement.GetProperty("message").GetString();
        Ensure(ghostMsg == realMsg && !string.IsNullOrWhiteSpace(realMsg),
            "Forgot password must return the exact same message whether the phone exists or not.");
        Ensure(await db.YeuCauDatLaiMatKhau.CountAsync(x => x.MaHoiVien == member.MaHoiVien && x.TrangThai == "ChoXuLy") == 1,
            "Forgot password must create one ChoXuLy row for an existing member.");
        var dupForgot = await anonHttp.PostAsJsonAsync("/api/auth/forgot-password", new { phoneNumber = member.SoDienThoai });
        dupForgot.EnsureSuccessStatusCode();
        Ensure(await db.YeuCauDatLaiMatKhau.CountAsync(x => x.MaHoiVien == member.MaHoiVien && x.TrangThai == "ChoXuLy") == 1,
            "A second pending forgot-password request for the same phone must not create a duplicate.");
    }

    // PhaiDoiMatKhau = 1: blocks member endpoints with 403 PASSWORD_CHANGE_REQUIRED, allows change-password & logout.
    await db.Users.Where(x => x.Id == memberUser.Id).ExecuteUpdateAsync(set => set.SetProperty(x => x.PhaiDoiMatKhau, true));
    var blockedMe = await http.GetAsync("/api/member/me");
    Ensure((int)blockedMe.StatusCode == 403 && (await blockedMe.Content.ReadAsStringAsync()).Contains("PASSWORD_CHANGE_REQUIRED"),
        "When PhaiDoiMatKhau = 1, /api/member/me must return 403 with code PASSWORD_CHANGE_REQUIRED.");
    Ensure((int)(await http.PostAsJsonAsync("/api/auth/change-password", new
    {
        currentPassword = changedPassword + "Changed", newPassword = "1", confirmPassword = "1"
    })).StatusCode == 400, "Changing password to default '1' must be rejected.");
    var firstChange = await http.PostAsJsonAsync("/api/auth/change-password", new
    {
        currentPassword = changedPassword + "Changed",
        newPassword = changedPassword + "Final1!",
        confirmPassword = changedPassword + "Final1!"
    });
    Ensure((int)firstChange.StatusCode == 204
           && await db.Users.AsNoTracking().AnyAsync(x => x.Id == memberUser.Id && !x.PhaiDoiMatKhau),
        "change-password must succeed while PhaiDoiMatKhau = 1 and clear the flag.");
    await LoginMemberAsync(changedPassword + "Final1!");
    Ensure((int)(await http.GetAsync("/api/member/me")).StatusCode == 200, "After changing password, /api/member/me must work again.");
    Ensure((int)(await http.PostAsJsonAsync("/api/auth/logout", new { })).StatusCode == 204, "POST /api/auth/logout must return 204.");
    Ensure((int)(await http.GetAsync("/api/member/me")).StatusCode == 401, "After logout, previous bearer token must be rejected.");
    await LoginMemberAsync(changedPassword + "Final1!");

    // A member locked at the desk loses the app at once, open session included, and is told why (rule agreed on 27/12/2026).
    async Task SetMemberStatusAsync(string status) =>
        await db.HoiVien.Where(x => x.MaHoiVien == member.MaHoiVien).ExecuteUpdateAsync(set => set.SetProperty(x => x.TrangThai, status));
    var lockLogin = await http.PostAsJsonAsync("/api/auth/login", new { userNameOrEmail = memberUserName, password = changedPassword + "Final1!" });
    using var lockLoginJson = JsonDocument.Parse(await lockLogin.Content.ReadAsStringAsync());
    var lockRefresh = lockLoginJson.RootElement.GetProperty("refreshToken").GetString();
    await SetMemberStatusAsync("NgungHoatDong");
    foreach (var path in new[] { "/api/member/me", "/api/member/check-in-code", "/api/member/freezes", "/api/member/nutrition/profile" })
    {
        var blocked = await http.GetAsync(path);
        var body = await blocked.Content.ReadAsStringAsync();
        Ensure((int)blocked.StatusCode == 403 && body.Contains("ACCOUNT_LOCKED") && JsonDocument.Parse(body).RootElement.GetProperty("message").GetString()!.Contains("liên hệ quầy"),
            $"A locked member must be refused at {path} with code ACCOUNT_LOCKED.");
    }
    var lockedRefresh = await http.PostAsJsonAsync("/api/auth/refresh", new { refreshToken = lockRefresh });
    Ensure((int)lockedRefresh.StatusCode == 403 && (await lockedRefresh.Content.ReadAsStringAsync()).Contains("ACCOUNT_LOCKED"), "A locked member cannot renew the session.");
    var lockedLogin = await http.PostAsJsonAsync("/api/auth/login", new { userNameOrEmail = memberUserName, password = changedPassword + "Final1!" });
    Ensure((int)lockedLogin.StatusCode == 403 && (await lockedLogin.Content.ReadAsStringAsync()).Contains("ACCOUNT_LOCKED"), "A locked member cannot sign in and is told why.");
    Ensure((int)(await http.PostAsJsonAsync("/api/auth/login", new { userNameOrEmail = memberUserName, password = "Sai@Mat2khau" })).StatusCode == 401,
        "A wrong password never reveals that the account is locked.");
    await SetMemberStatusAsync("HoatDong");
    Ensure((int)(await http.GetAsync("/api/member/me")).StatusCode == 200, "Unlocking gives the app back.");

    var staffRole = await db.Roles.SingleAsync(x => x.Name == "NhanVien");
    db.UserRoles.Add(new IdentityUserRole<int> { UserId = memberUser.Id, RoleId = staffRole.Id }); await db.SaveChangesAsync();
    Ensure((int)(await http.GetAsync("/api/member/me")).StatusCode == 401, "Role changes must invalidate previously issued claims.");
    Ensure((int)(await http.PostAsJsonAsync("/api/auth/login", new
    { userNameOrEmail = memberUserName, password = changedPassword + "Final1!" })).StatusCode == 401,
        "A member promoted to NhanVien must be rejected with 401 at /api/auth/login.");

    // Five wrong passwords lock the account; the app must be told it is locked, not that the password is wrong.
    // Fixture users skip UserManager.CreateAsync, so lockout is not on by default as it is for real accounts.
    await db.Users.Where(x => x.UserName == "fitgym_api_other_member_test").ExecuteUpdateAsync(set => set.SetProperty(x => x.LockoutEnabled, true));
    for (var i = 0; i < 5; i++)
        await http.PostAsJsonAsync("/api/auth/login", new { userNameOrEmail = "fitgym_api_other_member_test", password = "wrong-" + i });
    var locked = await http.PostAsJsonAsync("/api/auth/login", new { userNameOrEmail = "fitgym_api_other_member_test", password = memberPassword });
    Ensure((int)locked.StatusCode == 423 && (await locked.Content.ReadAsStringAsync()).Contains("tạm khóa"),
        "A locked-out account must get 423 with a lockout message.");

    // Per-address limit: lockout alone lets one device try the same password on every phone number.
    var burst = await Task.WhenAll(Enumerable.Range(0, 60).Select(i =>
        http.PostAsJsonAsync("/api/auth/login", new { userNameOrEmail = "09999" + i.ToString("D5"), password = "x" })));
    var limited = burst.FirstOrDefault(x => (int)x.StatusCode == 429);
    Ensure(limited is not null && (await limited.Content.ReadFromJsonAsync<JsonElement>()).GetProperty("message").GetString()!.Contains("đợi"),
        "Too many sign-in attempts from one address must get 429 with a message.");
    Ensure((await http.GetAsync("/api/organization")).IsSuccessStatusCode, "The sign-in limit must not touch other endpoints.");

    Console.WriteLine("member API functional scenarios: PASS");
}
finally
{
    if (apiProcess is { HasExited: false }) apiProcess.Kill(entireProcessTree: true);
    Console.WriteLine("API test: cleaning fixture...");
    await CleanupAsync(db);
}

static AppUser CreateUser(string userName, string email) => new()
{
    UserName = userName,
    NormalizedUserName = userName.ToUpperInvariant(),
    Email = email,
    NormalizedEmail = email.ToUpperInvariant(),
    EmailConfirmed = true,
    SecurityStamp = Guid.NewGuid().ToString(),
    ConcurrencyStamp = Guid.NewGuid().ToString(),
    TrangThai = "HoatDong"
};

static ThucPham TestFood(string name) => new()
{
    TenThucPham = name,
    NhomNOVA = 1,
    KcalMoi100G = 200m,
    ProteinGMoi100G = 20m,
    ChatBeoGMoi100G = 5m,
    ChatBeoBaoHoaGMoi100G = 1m,
    DuongTuDoGMoi100G = 0m,
    MuoiGMoi100G = 0m,
    Nguon = "API functional test"
};

static GiaThucPham TestMarketPrice(ThucPham food, NoiBan store, decimal priceVnd, bool sampleData) => new()
{
    MaThucPham = food.MaThucPham,
    MaNoiBan = store.MaNoiBan,
    GiaVnd = priceVnd,
    KhoiLuongGram = 100m,
    NgayGhiNhan = DateTime.Today,
    LaDuLieuMau = sampleData,
    NguonUrl = "https://example.test/nutrition-price"
};

static Process StartApi(string connectionString)
{
    var root = Path.GetFullPath(Path.Combine(AppContext.BaseDirectory, "..", "..", "..", "..", ".."));
    var apiProject = Path.Combine(root, "src", "FitGym.Api");
    var dll = Path.Combine(apiProject, "bin", "Debug", "net9.0", "FitGym.Api.dll");
    var startInfo = new ProcessStartInfo("dotnet", $"\"{dll}\" --urls {apiUrl}")
    {
        WorkingDirectory = apiProject,
        UseShellExecute = false,
        RedirectStandardOutput = true,
        RedirectStandardError = true,
        CreateNoWindow = true
    };
    startInfo.Environment["ASPNETCORE_ENVIRONMENT"] = "Development";
    startInfo.Environment["ConnectionStrings__FitGym"] = connectionString;
    startInfo.Environment["Gate__ApiKey"] = gateKey;
    return Process.Start(startInfo) ?? throw new InvalidOperationException("Could not start FitGym.Api.");
}

static async Task WaitUntilReadyAsync(HttpClient http, Process process)
{
    for (var attempt = 0; attempt < 40; attempt++)
    {
        if (process.HasExited)
        {
            var output = await process.StandardOutput.ReadToEndAsync();
            var error = await process.StandardError.ReadToEndAsync();
            throw new InvalidOperationException($"FitGym.Api exited during startup.\n{output}\n{error}");
        }
        try
        {
            var response = await http.GetAsync("/api/health");
            if (response.IsSuccessStatusCode) return;
        }
        catch (Exception exception) when (exception is HttpRequestException or TaskCanceledException)
        {
            // API is still starting.
        }
        await Task.Delay(250);
    }
    throw new InvalidOperationException("FitGym.Api did not become ready within 10 seconds.");
}

static async Task CleanupAsync(FitGymDbContext db)
{
    // Identity reset runs in another scope and changes ConcurrencyStamp.
    // Reload fixture identities before deleting, rather than using stale tracked stamps.
    db.ChangeTracker.Clear();
    var memberIds = await db.HoiVien.Where(x => x.HoTen.StartsWith(testMarker)).Select(x => x.MaHoiVien).ToListAsync();
    var employeeIds = await db.NhanVien.Where(x => x.HoTen.StartsWith(testMarker)).Select(x => x.MaNhanVien).ToListAsync();
    var packageIds = await db.GoiTap.Where(x => x.TenGoi.StartsWith(testMarker)).Select(x => x.MaGoiTap).ToListAsync();
    var nutritionFoodIds = await db.ThucPham.Where(x => x.TenThucPham.StartsWith(testMarker)).Select(x => x.MaThucPham).ToListAsync();
    var nutritionDishIds = await db.MonAn.Where(x => x.TenMon.StartsWith(testMarker)).Select(x => x.MaMonAn).ToListAsync();
    var registrationIds = await db.DangKyGoiTap
        .Where(x => memberIds.Contains(x.MaHoiVien) || packageIds.Contains(x.MaGoiTap))
        .Select(x => x.MaDangKy)
        .ToListAsync();

    var planIds = await db.KeHoachTapLuyen.Where(x => memberIds.Contains(x.MaHoiVien)).Select(x => x.MaKeHoach).ToListAsync();
    db.KetQuaPhanTichAI.RemoveRange(db.KetQuaPhanTichAI.Where(x => db.BuoiTap.Any(s => s.MaBuoiTap == x.MaBuoiTap && planIds.Contains(s.MaKeHoach))
        || (x.MaHoiVien != null && memberIds.Contains(x.MaHoiVien.Value))));
    db.ThongBaoDaDoc.RemoveRange(db.ThongBaoDaDoc.Where(x => memberIds.Contains(x.MaHoiVien)));
    db.ChiTietBuoiTap.RemoveRange(db.ChiTietBuoiTap.Where(x => db.BuoiTap.Any(s => s.MaBuoiTap == x.MaBuoiTap && planIds.Contains(s.MaKeHoach))));
    db.BuoiTap.RemoveRange(db.BuoiTap.Where(x => planIds.Contains(x.MaKeHoach)));
    db.ChiTietKeHoach.RemoveRange(db.ChiTietKeHoach.Where(x => planIds.Contains(x.MaKeHoach)));
    db.KeHoachTapLuyen.RemoveRange(db.KeHoachTapLuyen.Where(x => planIds.Contains(x.MaKeHoach)));
    await db.SaveChangesAsync();

    await db.BaoLuu.Where(x => registrationIds.Contains(x.MaDangKy)).ExecuteDeleteAsync();
    db.LichSuCheckIn.RemoveRange(db.LichSuCheckIn.Where(x => registrationIds.Contains(x.MaDangKy)));
    db.ThanhToan.RemoveRange(db.ThanhToan.Where(x => x.MaDangKy != null && registrationIds.Contains(x.MaDangKy.Value)));
    db.DuLieuKhuonMat.RemoveRange(db.DuLieuKhuonMat.Where(x => memberIds.Contains(x.MaHoiVien)));
    db.DongYSinhTracHoc.RemoveRange(db.DongYSinhTracHoc.Where(x => memberIds.Contains(x.MaHoiVien)));
    db.ChiSoCoThe.RemoveRange(db.ChiSoCoThe.Where(x => memberIds.Contains(x.MaHoiVien)));
    db.YeuCauDatLaiMatKhau.RemoveRange(db.YeuCauDatLaiMatKhau.Where(x => memberIds.Contains(x.MaHoiVien)));
    db.CheckInNghiNgoi.RemoveRange(db.CheckInNghiNgoi.Where(x => memberIds.Contains(x.MaHoiVien)));
    db.NguyenLieuDaMua.RemoveRange(db.NguyenLieuDaMua.Where(x => memberIds.Contains(x.MaHoiVien)));
    db.BuaAnGoiY.RemoveRange(db.BuaAnGoiY.Where(x => memberIds.Contains(x.MaHoiVien)));
    db.GiaRiengHoiVien.RemoveRange(db.GiaRiengHoiVien.Where(x => memberIds.Contains(x.MaHoiVien)));
    db.HoSoDinhDuong.RemoveRange(db.HoSoDinhDuong.Where(x => memberIds.Contains(x.MaHoiVien)));
    db.CongThucMon.RemoveRange(db.CongThucMon.Where(x => nutritionDishIds.Contains(x.MaMonAn)));
    db.GiaThucPham.RemoveRange(db.GiaThucPham.Where(x => nutritionFoodIds.Contains(x.MaThucPham)));
    db.MonAn.RemoveRange(db.MonAn.Where(x => nutritionDishIds.Contains(x.MaMonAn)));
    db.ThucPham.RemoveRange(db.ThucPham.Where(x => nutritionFoodIds.Contains(x.MaThucPham)));
    db.NoiBan.RemoveRange(db.NoiBan.Where(x => x.TenNoiBan.StartsWith(testMarker)));
    db.CaiDatHoiVien.RemoveRange(db.CaiDatHoiVien.Where(x => memberIds.Contains(x.MaHoiVien)));
    db.HoSoTapLuyen.RemoveRange(db.HoSoTapLuyen.Where(x => memberIds.Contains(x.MaHoiVien)));
    db.BaiTap.RemoveRange(db.BaiTap.Where(x => x.TenBaiTap.StartsWith(testMarker)));
    db.DangKyGoiTap.RemoveRange(db.DangKyGoiTap.Where(x => registrationIds.Contains(x.MaDangKy)));
    db.HoiVien.RemoveRange(db.HoiVien.Where(x => memberIds.Contains(x.MaHoiVien)));
    db.GoiTap.RemoveRange(db.GoiTap.Where(x => packageIds.Contains(x.MaGoiTap)));
    db.NhanVien.RemoveRange(db.NhanVien.Where(x => employeeIds.Contains(x.MaNhanVien)));
    await db.SaveChangesAsync();

    db.Users.RemoveRange(db.Users.Where(x => x.UserName == memberUserName || x.UserName == "fitgym_api_employee_test" || x.UserName == "fitgym_api_other_member_test"));
    await db.SaveChangesAsync();
}

static void Ensure(bool condition, string message)
{
    if (!condition) throw new InvalidOperationException(message);
}
