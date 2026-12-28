using System.Diagnostics;
using System.Net;
using System.Globalization;
using System.Text.Json;
using System.Text.RegularExpressions;
using FitGym.Application.Models;
using FitGym.Application.Features.CheckIns;
using FitGym.Application.Features.Registrations;
using FitGym.Application.Security;
using FitGym.Infrastructure.Features.CheckIns;
using FitGym.Infrastructure.Persistence;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;

var runId = Guid.NewGuid().ToString("N")[..12];
var marker = "__FITGYM_APPROVED_WORKFLOW__" + runId + "__";
var username = "fitgym_workflow_" + runId;
var secretsPath = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData), "Microsoft", "UserSecrets", "fitgym-web-dev-secrets", "secrets.json");
var secrets = File.Exists(secretsPath)
    ? JsonSerializer.Deserialize<Dictionary<string, string>>(File.ReadAllText(secretsPath)) ?? new()
    : new Dictionary<string, string>();
string? Secret(string key) => Environment.GetEnvironmentVariable(key.Replace(":", "__")) ?? secrets.GetValueOrDefault(key);
var pepper = Secret("StaffPin:Pepper");
// Mã thật của 3 tài khoản mẫu chỉ nằm trong user-secrets (StaffPin:Seed:<tài khoản>), không nằm trong mã nguồn.
var seedPins = new[] { ("admin", "QuanLy"), ("Fit_Gym1", "NhanVien"), ("Fit_Gym2", "NhanVien") }
    .Select(x => (User: x.Item1, Role: x.Item2, Pin: Secret($"StaffPin:Seed:{x.Item1}")))
    .Where(x => !string.IsNullOrWhiteSpace(x.Pin)).Select(x => (x.User, x.Role, Pin: x.Pin!)).ToArray();
pepper = string.IsNullOrWhiteSpace(pepper) ? "test-pepper-vong20-only-for-workflow-tests" : pepper;
var rng = new Random();
var connection = Environment.GetEnvironmentVariable("FITGYM_TEST_CONNECTION")
    ?? throw new InvalidOperationException("FITGYM_TEST_CONNECTION is required: point it at a restored copy, never at FitGymDev.");
await using var db = new FitGymDbContext(new DbContextOptionsBuilder<FitGymDbContext>().UseSqlServer(connection).Options);
async Task<string> NextUniquePinAsync(params string[] reserved)
{
    while (true)
    {
        var candidate = rng.Next(100000, 999999).ToString(CultureInfo.InvariantCulture);
        if (reserved.Contains(candidate) || seedPins.Any(x => x.Pin == candidate)) continue;
        var hash = StaffPinRules.HashPin(candidate, pepper);
        if (!await db.Users.AsNoTracking().AnyAsync(x => x.MaPinHash == hash)) return candidate;
    }
}
Process? process = null;
try
{
    var managerPin = await NextUniquePinAsync();
    var user = new AppUser { UserName = username, NormalizedUserName = username.ToUpperInvariant(), SecurityStamp = Guid.NewGuid().ToString(), ConcurrencyStamp = Guid.NewGuid().ToString(), TrangThai = "HoatDong", MaPinHash = StaffPinRules.HashPin(managerPin, pepper) };
    db.Users.Add(user); await db.SaveChangesAsync();
    var role = await db.Roles.SingleAsync(x => x.Name == "QuanLy");
    db.UserRoles.Add(new IdentityUserRole<int> { UserId = user.Id, RoleId = role.Id });
    var employee = new NhanVien { MaTaiKhoan = user.Id, HoTen = marker, ChucVu = "Test", NgayVaoLam = DateTime.Today, TrangThai = "HoatDong" };
    var member = new HoiVien { HoTen = marker, SoDienThoai = "0900000098", NgayThamGia = DateTime.Today, TrangThai = "HoatDong" };
    var package = new GoiTap { TenGoi = marker, ThoiHanThang = 1, GiaTien = 765432.25m, TrangThai = "HoatDong" };
    var inactive = new GoiTap { TenGoi = marker + "INACTIVE", ThoiHanThang = 1, GiaTien = 1m, TrangThai = "NgungHoatDong" };
    db.AddRange(employee, member, package, inactive); await db.SaveChangesAsync();

    var root = Path.GetFullPath(Path.Combine(AppContext.BaseDirectory, "..", "..", "..", "..", ".."));
    var web = Path.Combine(root, "src", "FitGym.Web");
    var info = new ProcessStartInfo("dotnet", $"\"{Path.Combine(web, "bin", "Debug", "net9.0", "FitGym.Web.dll")}\" --urls http://127.0.0.1:5218")
    { WorkingDirectory = web, UseShellExecute = false, CreateNoWindow = true, RedirectStandardError = true, RedirectStandardOutput = true };
    info.Environment["ASPNETCORE_ENVIRONMENT"] = "Development";
    info.Environment["ConnectionStrings__FitGym"] = connection;
    info.Environment["Logging__LogLevel__Default"] = "Warning";
    info.Environment["StaffPin__Pepper"] = pepper;
    info.Environment["FITGYM_BOOTSTRAP_ADMIN_USER"] = "";
    info.Environment["FITGYM_BOOTSTRAP_ADMIN_PASSWORD"] = "";
    process = Process.Start(info)!;
    process.BeginOutputReadLine(); process.BeginErrorReadLine();
    using var handler = new HttpClientHandler { AllowAutoRedirect = false, CookieContainer = new CookieContainer() };
    using var http = new HttpClient(handler) { BaseAddress = new Uri("http://127.0.0.1:5218"), Timeout = TimeSpan.FromSeconds(3) };
    for (var attempt = 0; ; attempt++)
    {
        try { if ((await http.GetAsync("/Account/Login")).IsSuccessStatusCode) break; }
        catch (HttpRequestException) { }
        if (attempt >= 40 || process.HasExited) throw new Exception("Web failed to start.");
        await Task.Delay(200);
    }
    Ensure((await http.GetAsync("/Registrations/Quote?packageId=1")).StatusCode == HttpStatusCode.Redirect, "Quote requires authentication.");
    Ensure((await http.GetAsync("/Organization")).StatusCode == HttpStatusCode.Redirect, "Organization settings require authentication.");
    Ensure((await http.GetAsync("/Home/Snapshot")).StatusCode == HttpStatusCode.Redirect, "Dashboard refresh must require authentication.");
    Ensure((await http.GetAsync("/Reports")).StatusCode == HttpStatusCode.Redirect, "Manager report requires authentication.");
    var login = await http.GetStringAsync("/Account/Login");
    Ensure(login.Contains("name=\"Role\"") && login.Contains("name=\"Pin\"") && !login.Contains("ForgotPassword") && !login.Contains("RememberMe"),
        "Login must offer Role + 6-digit Pin without ForgotPassword or RememberMe.");
    var loginDecoded = WebUtility.HtmlDecode(login);
    Ensure(login.Contains("data-role-card=\"NhanVien\"")
        && login.Contains("data-role-card=\"QuanLy\"")
        && loginDecoded.Contains("Nhân viên")
        && loginDecoded.Contains("Quản lý"),
        "Login must render 2 role cards (Nhân viên, Quản lý).");
    Ensure(login.Contains("data-pin-input")
        && Regex.Matches(login, "data-pin-slot=\"").Count == 6
        && login.Contains("inputmode=\"numeric\"")
        && login.Contains("autocomplete=\"one-time-code\""),
        "Login must render a single numeric PIN input over 6 visual slots with one-time-code autocomplete.");
    Ensure(!login.Contains("name=\"UserName\"")
        && !login.Contains("name=\"Password\"")
        && !login.Contains("type=\"password\""),
        "Login must not contain username or password inputs.");
    Ensure(!login.Contains("QUẢN TRỊ VẬN HÀNH · FIT_GYM")
        && !login.Contains("Chọn vai trò và đăng nhập bằng tài khoản của bạn")
        && !login.Contains("Quyền truy cập được xác định")
        && !login.Contains("Sử dụng Fit_Gym"), "Login must not show redundant operational copy.");
    Ensure((await http.GetAsync("/Account/ForgotPassword")).StatusCode == HttpStatusCode.NotFound, "Staff ForgotPassword must be removed.");
    Ensure((await http.GetAsync("/Account/ChangePassword")).StatusCode == HttpStatusCode.NotFound, "Staff ChangePassword must be removed.");
    var missingRole = await PostAsync("/Account/Login", login, new() { ["Pin"] = managerPin });
    Ensure(missingRole.StatusCode == HttpStatusCode.OK && (await http.GetAsync("/Accounts")).StatusCode == HttpStatusCode.Redirect, "Login must require the assigned role selection.");
    var wrongRole = await PostAsync("/Account/Login", login, new() { ["Pin"] = managerPin, ["Role"] = "NhanVien" });
    Ensure(wrongRole.StatusCode == HttpStatusCode.OK && (await http.GetAsync("/Accounts")).StatusCode == HttpStatusCode.Redirect, "Manager PIN must not sign in through the staff selection.");
    var auth = await PostAsync("/Account/Login", login, new() { ["Pin"] = managerPin, ["Role"] = "QuanLy" });
    Ensure(auth.StatusCode == HttpStatusCode.Redirect, "Test manager must log in with PIN.");

    // Verify D1 sample accounts if their PINs are already seeded with the active pepper.
    foreach (var (d1User, d1Role, d1Pin) in seedPins)
    {
        var d1Hash = StaffPinRules.HashPin(d1Pin, pepper);
        if (await db.Users.AsNoTracking().AnyAsync(x => x.UserName == d1User && x.MaPinHash == d1Hash))
        {
            using var d1Handler = new HttpClientHandler { AllowAutoRedirect = false, CookieContainer = new CookieContainer() };
            using var d1Http = new HttpClient(d1Handler) { BaseAddress = http.BaseAddress };
            var d1LoginPage = await d1Http.GetStringAsync("/Account/Login");
            var d1Token = WebUtility.HtmlDecode(Regex.Match(Regex.Match(d1LoginPage, "<input[^>]*name=\"__RequestVerificationToken\"[^>]*>").Value, "value=\"([^\"]+)\"").Groups[1].Value);
            var d1Res = await d1Http.PostAsync("/Account/Login", new FormUrlEncodedContent(new Dictionary<string, string> { ["__RequestVerificationToken"] = d1Token, ["Role"] = d1Role, ["Pin"] = d1Pin }));
            Ensure(d1Res.StatusCode == HttpStatusCode.Redirect, $"D1 account {d1User} must sign in with its seeded PIN.");
            var d1Home = await d1Http.GetStringAsync(d1Role == "QuanLy" ? "/" : "/CheckIns");
            Ensure(d1Home.Contains(d1User), $"D1 seeded PIN must sign into {d1User}.");
        }
    }

    var reportPage = await http.GetAsync("/Reports");
    Ensure(reportPage.IsSuccessStatusCode && (await reportPage.Content.ReadAsStringAsync()).Contains("Báo cáo quản lý"), "Manager must see expanded report.");
    Ensure((await http.GetAsync("/Reports?from=2025-01-01&to=2026-11-27")).StatusCode == HttpStatusCode.BadRequest, "Report period longer than 366 days must be rejected.");
    var csv = await http.GetAsync("/Reports/Export?table=revenue");
    var csvBytes = await csv.Content.ReadAsByteArrayAsync();
    Ensure(csv.IsSuccessStatusCode && csvBytes.Length >= 3 && csvBytes[0] == 0xEF && csvBytes[1] == 0xBB && csvBytes[2] == 0xBF, "Revenue CSV must include UTF-8 BOM.");
    var accountPage = await http.GetStringAsync("/Accounts");
    Ensure(WebUtility.HtmlDecode(accountPage).Contains("Tài khoản & nhân viên") && accountPage.Contains("Cấp / đổi mã"), "Manager account page must expose staff PIN administration.");
    var createAccountForm = await http.GetStringAsync("/Accounts/Create");
    Ensure(!createAccountForm.Contains("name=\"Email\"") && createAccountForm.Contains("name=\"Pin\""), "Staff account creation must use 6-digit PIN and not require email.");
    var staffNoEmailName = username + "_staff_no_email";
    var staffPin = await NextUniquePinAsync(managerPin);
    var createdStaff = await PostAsync("/Accounts/Create", createAccountForm, new()
    {
        ["UserName"] = staffNoEmailName, ["Pin"] = staffPin, ["HoTen"] = marker,
        ["ChucVu"] = "Nhân viên", ["NgayVaoLam"] = DateTime.Today.ToString("yyyy-MM-dd"), ["Role"] = "NhanVien"
    });
    Ensure(createdStaff.StatusCode == HttpStatusCode.Redirect
        && await db.Users.AsNoTracking().AnyAsync(x => x.UserName == staffNoEmailName && x.Email == null && x.PasswordHash == null && x.MaPinHash != null),
        "Manager must be able to create a staff login with 6-digit PIN and without email or password.");
    using (var staffHandler = new HttpClientHandler { AllowAutoRedirect = false, CookieContainer = new CookieContainer() })
    using (var staffHttp = new HttpClient(staffHandler) { BaseAddress = http.BaseAddress })
    {
        string Token(string html) => WebUtility.HtmlDecode(Regex.Match(Regex.Match(html, "<input[^>]*name=\"__RequestVerificationToken\"[^>]*>").Value, "value=\"([^\"]+)\"").Groups[1].Value);
        var staffLogin = await staffHttp.GetStringAsync("/Account/Login");
        // Staff PIN at QuanLy tab must be rejected.
        var staffAtManagerTab = await staffHttp.PostAsync("/Account/Login", new FormUrlEncodedContent(new Dictionary<string, string> { ["__RequestVerificationToken"] = Token(staffLogin), ["Pin"] = staffPin, ["Role"] = "QuanLy" }));
        Ensure(staffAtManagerTab.StatusCode == HttpStatusCode.OK, "Staff PIN must be rejected on QuanLy role tab.");
        // 5 wrong attempts on NhanVien tab lock NhanVien tab only, without blocking QuanLy tab on same IP.
        for (var i = 0; i < 5; i++)
        {
            var r = await staffHttp.PostAsync("/Account/Login", new FormUrlEncodedContent(new Dictionary<string, string> { ["__RequestVerificationToken"] = Token(staffLogin), ["Pin"] = "000000", ["Role"] = "NhanVien" }));
            var rHtml = WebUtility.HtmlDecode(await r.Content.ReadAsStringAsync());
            if (i < 4) Ensure(rHtml.Contains($"còn {4 - i} lần"), $"Attempt {i + 1} must show remaining attempts.");
        }
        var lockedStaffTry = await staffHttp.PostAsync("/Account/Login", new FormUrlEncodedContent(new Dictionary<string, string> { ["__RequestVerificationToken"] = Token(staffLogin), ["Pin"] = staffPin, ["Role"] = "NhanVien" }));
        Ensure(lockedStaffTry.StatusCode == HttpStatusCode.OK && WebUtility.HtmlDecode(await lockedStaffTry.Content.ReadAsStringAsync()).Contains("tạm khóa"), "Locked NhanVien tab must reject even valid PIN.");
        var lockRow = await db.NhatKyDangNhap.AsNoTracking().Where(x => x.VaiTro == "NhanVien").OrderByDescending(x => x.Ma).FirstAsync();
        Ensure(lockRow.KetQua == StaffPinRules.ResultLocked, "Attempt during lockout must be logged as BiKhoa.");
        // QuanLy tab on the exact same IP must still work!
        using (var mgr2Handler = new HttpClientHandler { AllowAutoRedirect = false, CookieContainer = new CookieContainer() })
        using (var mgr2Http = new HttpClient(mgr2Handler) { BaseAddress = http.BaseAddress })
        {
            var mLogin = await mgr2Http.GetStringAsync("/Account/Login");
            var mAuth = await mgr2Http.PostAsync("/Account/Login", new FormUrlEncodedContent(new Dictionary<string, string> { ["__RequestVerificationToken"] = Token(mLogin), ["Pin"] = managerPin, ["Role"] = "QuanLy" }));
            Ensure(mAuth.StatusCode == HttpStatusCode.Redirect, "Locking NhanVien tab must not lock QuanLy tab on the same IP.");
        }
        // Clear test lockout rows so staff can sign in normally and verify unclosed shift logout flow (D16).
        await db.NhatKyDangNhap.Where(x => x.VaiTro == "NhanVien" && x.KetQua != StaffPinRules.ResultSuccess).ExecuteDeleteAsync();
        var staffAuth = await staffHttp.PostAsync("/Account/Login", new FormUrlEncodedContent(new Dictionary<string, string> { ["__RequestVerificationToken"] = Token(staffLogin), ["Pin"] = staffPin, ["Role"] = "NhanVien" }));
        Ensure(staffAuth.StatusCode == HttpStatusCode.Redirect, "Staff test account must log in with PIN.");
        var staffDesk = await staffHttp.GetAsync("/CheckIns");
        Ensure(staffDesk.StatusCode == HttpStatusCode.OK, "Staff can access desk immediately.");
        var staffReportResponse = await staffHttp.GetAsync("/Reports");
        Ensure(staffReportResponse.StatusCode is HttpStatusCode.Forbidden or HttpStatusCode.Redirect, "Staff must not access manager reports.");
        var staffFoodsResponse = await staffHttp.GetAsync("/NutritionFoods");
        Ensure(staffFoodsResponse.StatusCode is HttpStatusCode.Forbidden or HttpStatusCode.Redirect, "Staff must not access manager nutrition foods.");
        // D16: NhanVien with unclosed shift clicking Logout redirects to /Shifts?logoutAfterClose=true; closing shift signs out.
        var logoutBeforeClose = await staffHttp.PostAsync("/Account/Logout", new FormUrlEncodedContent(new Dictionary<string, string> { ["__RequestVerificationToken"] = Token(await staffDesk.Content.ReadAsStringAsync()) }));
        Ensure(logoutBeforeClose.StatusCode == HttpStatusCode.Redirect && logoutBeforeClose.Headers.Location!.ToString().Contains("/Shifts") && logoutBeforeClose.Headers.Location!.ToString().Contains("logoutAfterClose=True", StringComparison.OrdinalIgnoreCase),
            "Staff with unclosed shift clicking Logout must be redirected to Shifts/Close.");
        var closeShiftPage = await staffHttp.GetStringAsync("/Shifts?logoutAfterClose=true");
        var logoutPeriodStart = Regex.Match(closeShiftPage, "name=\"PeriodStart\" value=\"([^\"]+)\"").Groups[1].Value;
        var closeAndLogout = await staffHttp.PostAsync("/Shifts/Close", new FormUrlEncodedContent(new Dictionary<string, string>
        {
            ["__RequestVerificationToken"] = Token(closeShiftPage),
            ["TienMatThucDem"] = "0",
            ["PeriodStart"] = logoutPeriodStart,
            ["logoutAfterClose"] = "true"
        }));
        Ensure(closeAndLogout.StatusCode == HttpStatusCode.Redirect && closeAndLogout.Headers.Location!.ToString().Contains("/Account/Login"),
            "Closing shift with logoutAfterClose must sign out and redirect to Login.");
        Ensure((await staffHttp.GetAsync("/CheckIns")).StatusCode == HttpStatusCode.Redirect, "After shift close + logout, staff session must be revoked.");
    }
    // Manager sets/changes PIN & duplicate PIN is rejected.
    var staffNoEmailId = await db.Users.AsNoTracking().Where(x => x.UserName == staffNoEmailName).Select(x => x.Id).SingleAsync();
    var newStaffPin = await NextUniquePinAsync(managerPin, staffPin);
    var setPinForm = await http.GetStringAsync($"/Accounts/SetPin/{staffNoEmailId}");
    var dupPinRes = await PostAsync("/Accounts/SetPin", setPinForm, new() { ["UserId"] = staffNoEmailId.ToString(), ["UserName"] = staffNoEmailName, ["NewPin"] = managerPin, ["ConfirmPin"] = managerPin });
    Ensure(dupPinRes.StatusCode == HttpStatusCode.OK && WebUtility.HtmlDecode(await dupPinRes.Content.ReadAsStringAsync()).Contains("Mã đã được dùng"), "Duplicate PIN must be rejected.");
    Ensure((await PostAsync("/Accounts/SetPin", setPinForm, new() { ["UserId"] = staffNoEmailId.ToString(), ["UserName"] = staffNoEmailName, ["NewPin"] = newStaffPin, ["ConfirmPin"] = newStaffPin })).StatusCode == HttpStatusCode.Redirect, "Manager sets a new PIN for staff.");
    // Staff roster & shift schedule (D6)
    var rosterPage = await http.GetStringAsync("/StaffRoster");
    var rosterPhone = "09" + rng.Next(10000000, 99999999).ToString(CultureInfo.InvariantCulture);
    var saveStaffRes = await PostAsync("/StaffRoster/SaveStaff", rosterPage, new() { ["HoTen"] = marker + "NS", ["SoDienThoai"] = rosterPhone, ["DangLam"] = "true" });
    Ensure(saveStaffRes.StatusCode == HttpStatusCode.Redirect, "Manager can add staff roster person.");
    var nsId = await db.NhanSu.Where(x => x.SoDienThoai == rosterPhone).Select(x => x.MaNhanSu).SingleAsync();
    var schedDate = DateTime.Today.AddDays(30).ToString("yyyy-MM-dd");
    rosterPage = await http.GetStringAsync($"/StaffRoster?weekStart={schedDate}");
    Ensure((await PostAsync("/StaffRoster/AssignShift", rosterPage, new() { ["Ngay"] = schedDate, ["Ca"] = "Sang", ["MaNhanSu"] = nsId.ToString() })).StatusCode == HttpStatusCode.Redirect, "Manager can assign shift.");
    var dupShift = await PostAsync("/StaffRoster/AssignShift", rosterPage, new() { ["Ngay"] = schedDate, ["Ca"] = "Sang", ["MaNhanSu"] = nsId.ToString() });
    Ensure(dupShift.StatusCode == HttpStatusCode.Redirect && await db.LichPhanCa.CountAsync(x => x.Ngay == DateTime.Parse(schedDate) && x.Ca == "Sang") == 1, "Duplicate (Ngay, Ca) must be blocked.");
    // Audit page lists PIN change
    var auditPage = WebUtility.HtmlDecode(await http.GetStringAsync("/AuditLog"));
    Ensure(auditPage.Contains("Cấp/đổi mã đăng nhập") && auditPage.Contains(staffNoEmailName), "The audit log page shows today's PIN change.");
    var snapshot = await http.GetAsync("/Home/Snapshot?date=2026-11-18");
    var snapshotHtml = await snapshot.Content.ReadAsStringAsync();
    Ensure(snapshot.IsSuccessStatusCode && snapshotHtml.Contains("data-date=\"2026-11-18\"") && !snapshotHtml.Contains("<html"), "Snapshot must render filtered Razor content without duplicating the document layout.");
    Ensure(!snapshotHtml.Contains("Điều khiển cửa") && !snapshotHtml.Contains("Thiết bị nhận diện: Chưa kết nối"), "Operations dashboard must not advertise unused door control or device placeholder panels.");
    Ensure(snapshot.Headers.CacheControl?.NoStore == true, "Authenticated snapshots must not be cached.");
    var decodedSnapshot = WebUtility.HtmlDecode(snapshotHtml);
    // Week view: Monday-to-Sunday, each day next to the same weekday of the week before, switchable entries/revenue.
    var weekDays = Regex.Matches(snapshotHtml, "data-compare-day=\"([0-9-]+)\"").Select(m => m.Groups[1].Value).ToList();
    Ensure(weekDays.Count == 7 && weekDays[0] == "2026-11-16" && weekDays[6] == "2026-11-22" && snapshotHtml.Contains("data-trend-metric=\"entries\"") && snapshotHtml.Contains("data-trend-metric=\"revenue\""),
        "The dashboard compares a Monday-to-Sunday week day by day and switches between entries and revenue.");
    Ensure(Regex.IsMatch(snapshotHtml, "data-trend-metric=\"entries\"[^>]*aria-pressed=\"true\"") && snapshotHtml.Contains("data-period-next"), "Metric buttons announce their state; a past week can step forward.");
    var monthSnapshot = await http.GetStringAsync("/Home/Snapshot?period=thang&date=2026-11-18");
    Ensure(Regex.Matches(monthSnapshot, "data-compare-day=").Count == 30 && monthSnapshot.Contains("data-period=\"thang\""), "The month view shows every day of the calendar month.");
    var managerShell = WebUtility.HtmlDecode(await http.GetStringAsync("/"));
    var managerFoodsPage = WebUtility.HtmlDecode(await http.GetStringAsync("/NutritionFoods"));
    Ensure(managerFoodsPage.Contains("Thực phẩm & Giá") && managerFoodsPage.Contains("Thịt & Cá"), "Manager can view /NutritionFoods catalog.");
    Ensure(Regex.IsMatch(managerShell, "data-theme-toggle[^>]*aria-label=\"Chế độ tối\""), "The theme toggle keeps one label; aria-pressed carries the state.");
    Ensure(decodedSnapshot.Contains("Đăng ký mới") && !decodedSnapshot.Contains("Vắng lâu") && !decodedSnapshot.Contains("Sắp hết hạn"),
        "Dashboard keeps today's figures and the trend; follow-up lists moved to the member filters.");
    Ensure((await http.GetAsync("/Home/Snapshot?date=9999-12-31")).StatusCode == HttpStatusCode.BadRequest, "Out-of-range dashboard date cannot crash aggregation.");
    var resetForm = await http.GetStringAsync($"/Accounts/SetPin/{user.Id}");
    var resetResult = await PostAsync("/Accounts/SetPin", resetForm, new() { ["UserId"] = user.Id.ToString(), ["UserName"] = username, ["NewPin"] = managerPin, ["ConfirmPin"] = managerPin });
    Ensure(resetResult.StatusCode == HttpStatusCode.Redirect, "Manager PIN update must succeed.");
    await PostAsync("/Account/Logout", await http.GetStringAsync("/"), new());
    login = await http.GetStringAsync("/Account/Login");
    await PostAsync("/Account/Login", login, new() { ["Pin"] = managerPin, ["Role"] = "QuanLy" });

    var unlinkedPin = await NextUniquePinAsync(managerPin);
    var unlinked = new AppUser { UserName = username + "_unlinked", NormalizedUserName = (username + "_unlinked").ToUpperInvariant(), SecurityStamp = Guid.NewGuid().ToString(), ConcurrencyStamp = Guid.NewGuid().ToString(), TrangThai = "HoatDong", MaPinHash = StaffPinRules.HashPin(unlinkedPin, pepper) };
    db.Users.Add(unlinked); await db.SaveChangesAsync();
    db.UserRoles.Add(new IdentityUserRole<int> { UserId = unlinked.Id, RoleId = role.Id }); await db.SaveChangesAsync();
    var editUnlinked = await http.GetAsync($"/Accounts/Edit/{unlinked.Id}");
    Ensure(editUnlinked.IsSuccessStatusCode, "An unlinked manager must be able to complete actual employee details.");
    var unlinkedHtml = await editUnlinked.Content.ReadAsStringAsync();
    var employmentInput = Regex.Match(unlinkedHtml, "<input[^>]*name=\"NgayVaoLam\"[^>]*>").Value;
    Ensure(!employmentInput.Contains("value=\"" + DateTime.Today.ToString("yyyy-MM-dd")), "An unknown employment date must remain empty until staff enters the actual date.");
    var linkedEmployee = await PostAsync("/Accounts/Edit", await editUnlinked.Content.ReadAsStringAsync(), new() { ["UserId"] = unlinked.Id.ToString(), ["UserName"] = unlinked.UserName!, ["Email"] = "workflow-unlinked@example.test", ["HoTen"] = marker, ["ChucVu"] = "Test", ["NgayVaoLam"] = DateTime.Today.ToString("yyyy-MM-dd"), ["Role"] = "QuanLy", ["TrangThai"] = "HoatDong" });
    Ensure(linkedEmployee.StatusCode == HttpStatusCode.Redirect && await db.NhanVien.AnyAsync(x => x.MaTaiKhoan == unlinked.Id), "Submitted employee details must create the missing link without a fabricated automatic profile.");
    var organizationForm = await http.GetStringAsync("/Organization");
    Ensure(organizationForm.Contains("OrganizationName") && organizationForm.Contains("SiteAddress"), "Manager can render actual operator setup.");
    Ensure((await http.PostAsync("/Organization/Setup", new FormUrlEncodedContent(new Dictionary<string, string>()))).StatusCode == HttpStatusCode.BadRequest, "Operator writes require antiforgery protection.");

    // Every write by staff leaves one audit line.
    var ruleMember = new HoiVien { HoTen = marker + "AUDIT", SoDienThoai = "0900000177", NgayThamGia = DateTime.Today, TrangThai = "HoatDong" };
    db.HoiVien.Add(ruleMember); await db.SaveChangesAsync();
    async Task ExpectAuditAsync(string action, string route, string formRoute, Dictionary<string, string> values)
    {
        var before = await db.NhatKyThaoTac.CountAsync(x => x.HanhDong == action);
        var response = await PostAsync(route, await http.GetStringAsync(formRoute), values);
        Ensure(response.StatusCode == HttpStatusCode.Redirect, $"{route} must succeed.");
        Ensure(await db.NhatKyThaoTac.CountAsync(x => x.HanhDong == action) == before + 1, $"{route} must write the audit line \"{action}\".");
    }
    var memberEditRoute = $"/Members/Edit/{ruleMember.MaHoiVien}";
    await ExpectAuditAsync("Sửa hồ sơ hội viên", "/Members/Edit", memberEditRoute, new() { ["MaHoiVien"] = ruleMember.MaHoiVien.ToString(), ["HoTen"] = ruleMember.HoTen, ["SoDienThoai"] = "0900000177", ["NgayThamGia"] = DateTime.Today.ToString("yyyy-MM-dd"), ["TrangThai"] = "HoatDong" });
    var memberPage = $"/Members/Details/{ruleMember.MaHoiVien}";
    await ExpectAuditAsync("Khóa hội viên", "/Members/SetStatus", memberPage, new() { ["id"] = ruleMember.MaHoiVien.ToString(), ["status"] = "NgungHoatDong" });
    await ExpectAuditAsync("Mở khóa hội viên", "/Members/SetStatus", memberPage, new() { ["id"] = ruleMember.MaHoiVien.ToString(), ["status"] = "HoatDong" });
    var bought = DateTime.Today.AddDays(-5).ToString("yyyy-MM-dd");
    await ExpectAuditAsync("Thêm thiết bị", "/Equipment/Create", "/Equipment/Create", new() { ["TenThietBi"] = marker + " tạ", ["PhanLoai"] = "Tạ", ["NgayMua"] = bought });
    var toolId = await db.ThietBi.Where(x => x.TenThietBi == marker + " tạ").Select(x => x.MaThietBi).SingleAsync();
    await ExpectAuditAsync("Sửa thiết bị", "/Equipment/Edit", $"/Equipment/Edit/{toolId}", new() { ["MaThietBi"] = toolId.ToString(), ["TenThietBi"] = marker + " tạ", ["PhanLoai"] = "Tạ", ["NgayMua"] = bought, ["TrangThai"] = "HoatDong" });
    await ExpectAuditAsync("Ghi bảo trì", "/Equipment/AddMaintenance", $"/Equipment/AddMaintenance/{toolId}", new() { ["MaThietBi"] = toolId.ToString(), ["TenThietBi"] = "x", ["NgayBaoTri"] = bought, ["MoTa"] = "Tra dầu", ["ChiPhi"] = "0" });
    await ExpectAuditAsync("Báo hỏng thiết bị", $"/Equipment/ReportBroken/{toolId}", $"/Equipment/Details/{toolId}", new() { ["moTa"] = "Gãy tay cầm" });
    await ExpectAuditAsync("Thêm bài tập", "/Training/CreateExercise", "/Training/CreateExercise", new() { ["TenBaiTap"] = marker + " bài", ["NhomCoChinh"] = "Ngực", ["DungCu"] = "Barbell" });
    var ruleExercise = await db.BaiTap.Where(x => x.TenBaiTap == marker + " bài").Select(x => x.MaBaiTap).SingleAsync();
    await ExpectAuditAsync("Sửa bài tập", "/Training/EditExercise", $"/Training/EditExercise/{ruleExercise}", new() { ["MaBaiTap"] = ruleExercise.ToString(), ["TenBaiTap"] = marker + " bài", ["NhomCoChinh"] = "Ngực", ["DungCu"] = "Barbell" });
    var storeId = await db.NoiBan.Select(x => x.MaNoiBan).FirstAsync();
    await ExpectAuditAsync("Thêm thực phẩm", "/NutritionFoods/Create", "/NutritionFoods", new() { ["tenThucPham"] = marker + " món", ["nhomThucPham"] = "RauCu", ["nhomNOVA"] = "1", ["kcalMoi100G"] = "10", ["proteinGMoi100G"] = "1", ["carbGMoi100G"] = "1", ["chatBeoGMoi100G"] = "1", ["chatXoGMoi100G"] = "1", ["kaliMgMoi100G"] = "1" });
    var foodId = await db.ThucPham.Where(x => x.TenThucPham == marker + " món").Select(x => x.MaThucPham).SingleAsync();
    await ExpectAuditAsync("Sửa giá thực phẩm", "/NutritionFoods/UpdatePrice", "/NutritionFoods", new() { ["maThucPham"] = foodId.ToString(), ["maNoiBan"] = storeId.ToString(), ["giaVnd"] = "10000", ["khoiLuongGram"] = "500" });
    var unit = (await db.DonViSuDung.AsNoTracking().FirstAsync(), await db.CoSo.AsNoTracking().FirstAsync());
    await ExpectAuditAsync("Sửa thông tin đơn vị", "/Organization/Update", "/Organization", new() { ["OrganizationName"] = unit.Item1.TenDonVi, ["Phone"] = unit.Item1.SoDienThoai ?? "", ["Email"] = unit.Item1.Email ?? "", ["SiteName"] = unit.Item2.TenCoSo, ["SiteAddress"] = unit.Item2.DiaChi });
    // Absurd input gets a page or a message, never a crash.
    foreach (var route in new[] { "/CheckIns?date=9999-12-31", "/AuditLog?date=0001-01-01", "/AuditLog?date=9999-12-31", "/StaffRoster?weekStart=0001-01-01", "/StaffRoster?weekStart=9999-12-31" })
        Ensure((await http.GetAsync(route)).IsSuccessStatusCode, route + " must open on a usable date.");
    async Task ExpectErrorAsync(string route, string formRoute, Dictionary<string, string> values, string text)
    {
        var response = await PostAsync(route, await http.GetStringAsync(formRoute), values);
        Ensure((int)response.StatusCode is 200 or 302, $"{route} must not crash, got {(int)response.StatusCode}.");
        var page = WebUtility.HtmlDecode(response.StatusCode == HttpStatusCode.Redirect ? await http.GetStringAsync(response.Headers.Location) : await response.Content.ReadAsStringAsync());
        Ensure(page.Contains(text), $"{route} must explain: {text}");
    }
    await ExpectErrorAsync("/StaffRoster/SaveStaff", "/StaffRoster", new() { ["maNhanSu"] = "2147483647", ["hoTen"] = marker, ["soDienThoai"] = "0911222334", ["dangLam"] = "true" }, "Không tìm thấy nhân sự");
    await ExpectErrorAsync("/Promotions/Create", "/Promotions", new() { ["tenKhuyenMai"] = new string('a', 3000), ["maGoiTap"] = package.MaGoiTap.ToString(), ["phanTramGiam"] = "5", ["ngayBatDau"] = "2026-12-01", ["ngayKetThuc"] = "2026-12-02" }, "Tên khuyến mãi tối đa 200 ký tự");
    await ExpectErrorAsync("/WarehouseDocuments/Create", "/WarehouseDocuments/Create?type=NhapKho", new() { ["LoaiPhieu"] = FitGym.Application.Features.Warehouse.DocumentTypes.Inbound, ["GhiChu"] = new string('a', 5000), ["Lines[0].MaHangHoa"] = "1", ["Lines[0].SoLuong"] = "1" }, "Ghi chú tối đa 500 ký tự");
    await ExpectErrorAsync("/Equipment/Create", "/Equipment/Create", new() { ["TenThietBi"] = "", ["PhanLoai"] = "Tạ", ["NgayMua"] = "không phải ngày" }, "Vui lòng nhập Tên thiết bị");
    foreach (var route in new[] { "/Equipment/Create", "/Goods/Create", "/Packages/Create", "/Accounts/Create", $"/Members/Edit/{member.MaHoiVien}" })
    {
        var html = WebUtility.HtmlDecode(await http.GetStringAsync(route));
        Ensure(html.Contains("data-val=") && !System.Text.RegularExpressions.Regex.IsMatch(html, "data-val[^=]*=\"The |must be a number"), route + " must carry Vietnamese browser messages only.");
    }
    var headerCheck = await http.GetAsync("/Account/Login");
    Ensure(headerCheck.Headers.TryGetValues("X-Frame-Options", out var frame) && frame.Single() == "DENY" && headerCheck.Headers.TryGetValues("X-Content-Type-Options", out _)
        && headerCheck.Headers.TryGetValues("Content-Security-Policy", out var csp) && csp.Single().Contains("frame-ancestors 'none'"), "Staff pages cannot be framed by another site.");
    // The log shows the newest 100 lines of a day and says so when there are more.
    var busyDay = new DateTime(2001, 1, 2, 3, 0, 0, DateTimeKind.Utc);
    db.NhatKyThaoTac.AddRange(Enumerable.Range(0, 101).Select(i => new NhatKyThaoTac { TenDangNhap = username, ThoiGian = busyDay.AddSeconds(i), HanhDong = "Thử nhiều dòng", DoiTuong = "Thử" }));
    await db.SaveChangesAsync();
    Ensure(WebUtility.HtmlDecode(await http.GetStringAsync("/AuditLog?date=2001-01-02")).Contains("100 thao tác mới nhất"), "A day with more than 100 lines must say the list is cut.");
    Ensure(!WebUtility.HtmlDecode(await http.GetStringAsync("/AuditLog?date=2001-01-03")).Contains("100 thao tác mới nhất"), "A short day needs no such note.");
    foreach (var formRoute in new[] { "/Equipment/Create", $"/Equipment/Edit/{toolId}", $"/Equipment/AddMaintenance/{toolId}", "/Goods/Create", "/Accounts/Create", "/Packages/Create", "/Training/CreateExercise", "/NutritionFoods", "/StaffRoster" })
        Ensure(Regex.Matches(await http.GetStringAsync(formRoute), "<form[^>]*method=\"post\"[^>]*>").Any(x => x.Value.Contains("data-submit-once")), formRoute + " must not record twice on a double click.");

    var packageForm = await http.GetStringAsync("/Packages/Create");
    var packageValues = new Dictionary<string, string> { ["TenGoi"] = marker + "UI", ["ThoiHanThang"] = "1", ["GiaTien"] = "-1" };
    var invalidPackage = await PostAsync("/Packages/Create", packageForm, new(packageValues));
    Ensure(invalidPackage.StatusCode == HttpStatusCode.OK && !await db.GoiTap.AnyAsync(x => x.TenGoi == marker + "UI"), "Invalid negative package price must not persist.");
    packageValues["GiaTien"] = "450000";
    var createdPackage = await PostAsync("/Packages/Create", packageForm, new(packageValues));
    Ensure(createdPackage.StatusCode == HttpStatusCode.Redirect, "Manager can create an actual package through the Web form.");
    var uiPackageId = await db.GoiTap.Where(x => x.TenGoi == marker + "UI").Select(x => x.MaGoiTap).SingleAsync();
    packageValues["MaGoiTap"] = uiPackageId.ToString(); packageValues["GiaTien"] = "480000"; packageValues["TrangThai"] = "HoatDong";
    var editedPackage = await PostAsync("/Packages/Edit", await http.GetStringAsync($"/Packages/Edit/{uiPackageId}"), packageValues);
    Ensure(editedPackage.StatusCode == HttpStatusCode.Redirect && await db.GoiTap.AnyAsync(x => x.MaGoiTap == uiPackageId && x.GiaTien == 480000m), "Package update must persist actual submitted price.");
    // Packages are the fixed 1 / 3-month kinds; a sold package keeps its duration (only name, price, note, status change).
    var oddPackage = await PostAsync("/Packages/Create", packageForm, new() { ["TenGoi"] = marker + "ODD", ["ThoiHanThang"] = "2", ["GiaTien"] = "1" });
    var yearPackage = await PostAsync("/Packages/Create", packageForm, new() { ["TenGoi"] = marker + "ODD", ["ThoiHanThang"] = "12", ["GiaTien"] = "1" });
    Ensure(oddPackage.StatusCode == HttpStatusCode.OK && yearPackage.StatusCode == HttpStatusCode.OK && !packageForm.Contains("12 tháng")
        && !await db.GoiTap.AnyAsync(x => x.TenGoi == marker + "ODD"), "Only 1 or 3-month packages can be created.");
    async Task<bool> RefusedBySqlAsync(FormattableString sql) { try { await db.Database.ExecuteSqlAsync(sql); return false; } catch (Microsoft.Data.SqlClient.SqlException error) { return error.Number == 547; } }
    Ensure(await RefusedBySqlAsync($"INSERT GOI_TAP (TenGoi, ThoiHanThang, GiaTien, TrangThai) VALUES ({marker + "12"}, 12, 1, N'HoatDong')"), "SQL Server itself refuses a 12-month package.");
    Ensure(FitGym.Application.Features.Freezes.IFreezeService.MaxDays(3) == 7 && FitGym.Application.Features.Freezes.IFreezeService.MaxDays(1) == 0, "Only the 3-month package can be frozen, up to 7 days.");

    var form = await http.GetStringAsync("/Registrations/Create");
    Ensure(form.Contains("data-registration-wizard"), "Registration must expose the one-page desk registration.");
    var date = DateTime.Today.AddDays(1).ToString("yyyy-MM-dd");
    var quote = await http.GetAsync($"/Registrations/Quote?memberId={member.MaHoiVien}&packageId={package.MaGoiTap}&startDate={date}");
    quote.EnsureSuccessStatusCode();
    using var json = JsonDocument.Parse(await quote.Content.ReadAsStringAsync());
    Ensure(json.RootElement.GetProperty("total").GetDecimal() == package.GiaTien, "Quote reads actual package price.");
    Ensure(json.RootElement.GetProperty("endDate").GetString() == DateTime.Today.AddDays(1).AddMonths(1).AddDays(-1).ToString("yyyy-MM-dd"), "Quote uses server calendar-month terms (end date inclusive).");
    var tomorrowQuoteToken = json.RootElement.GetProperty("quoteToken").GetString();
    Ensure((await http.GetAsync($"/Registrations/Quote?memberId={member.MaHoiVien}&packageId={inactive.MaGoiTap}&startDate={date}")).StatusCode == HttpStatusCode.BadRequest, "Inactive package cannot be quoted.");
    Ensure((await http.GetAsync($"/Registrations/Quote?memberId={member.MaHoiVien}&packageId={package.MaGoiTap}&startDate=9999-12-31")).StatusCode == HttpStatusCode.BadRequest, "Overflow date must return a validation response.");

    var data = new Dictionary<string, string>
    {
        ["MaHoiVien"] = member.MaHoiVien.ToString(), ["MaGoiTap"] = package.MaGoiTap.ToString(),
        ["NgayBatDau"] = DateTime.Today.ToString("yyyy-MM-dd"), ["PhuongThucThanhToan"] = "TienMat",
        ["TongTien"] = "1", ["NgayKetThuc"] = "2099-01-01"
    };
    using var currentQuote = JsonDocument.Parse(await http.GetStringAsync($"/Registrations/Quote?memberId={member.MaHoiVien}&packageId={package.MaGoiTap}&startDate={DateTime.Today:yyyy-MM-dd}"));
    data["QuoteToken"] = currentQuote.RootElement.GetProperty("quoteToken").GetString()!;
    var unconfirmed = await PostAsync("/Registrations/Create", form, data);
    Ensure(unconfirmed.StatusCode == HttpStatusCode.OK && !await db.DangKyGoiTap.AnyAsync(x => x.MaHoiVien == member.MaHoiVien), "Unconfirmed cash must not create or activate registration.");
    data["CashReceived"] = "true";
    await db.GoiTap.Where(x => x.MaGoiTap == package.MaGoiTap).ExecuteUpdateAsync(set => set.SetProperty(x => x.GiaTien, package.GiaTien + 100000));
    var repriced = await PostAsync("/Registrations/Create", form, data);
    Ensure(repriced.StatusCode == HttpStatusCode.OK && !await db.DangKyGoiTap.AnyAsync(x => x.MaHoiVien == member.MaHoiVien), "Repricing after quote must require fresh cash acknowledgment, not collect a larger amount silently.");
    await db.GoiTap.Where(x => x.MaGoiTap == package.MaGoiTap).ExecuteUpdateAsync(set => set.SetProperty(x => x.GiaTien, package.GiaTien));
    var validToken = data["QuoteToken"];
    data["QuoteToken"] = tomorrowQuoteToken!;
    var wrongDateQuote = await PostAsync("/Registrations/Create", form, data);
    Ensure(wrongDateQuote.StatusCode == HttpStatusCode.OK && !await db.DangKyGoiTap.AnyAsync(x => x.MaHoiVien == member.MaHoiVien), "Quote for another start date must not authorize this registration.");
    data["QuoteToken"] = validToken;
    data["QuoteToken"] = "forged-quote-token";
    var forged = await PostAsync("/Registrations/Create", form, data);
    Ensure(forged.StatusCode == HttpStatusCode.OK && !await db.DangKyGoiTap.AnyAsync(x => x.MaHoiVien == member.MaHoiVien), "Forged quote token must not authorize a transaction.");
    data["QuoteToken"] = validToken;
    var confirmed = await PostAsync("/Registrations/Create", form, data);
    Ensure(confirmed.StatusCode == HttpStatusCode.Redirect, "Confirmed desk cash creates registration.");
    var saved = await db.DangKyGoiTap.AsNoTracking().SingleAsync(x => x.MaHoiVien == member.MaHoiVien);
    // A package with a registration keeps its duration.
    var soldDurationEdit = await PostAsync("/Packages/Edit", await http.GetStringAsync($"/Packages/Edit/{package.MaGoiTap}"), new()
        { ["MaGoiTap"] = package.MaGoiTap.ToString(), ["TenGoi"] = package.TenGoi, ["ThoiHanThang"] = "3", ["GiaTien"] = "765432.25", ["TrangThai"] = "HoatDong" });
    db.ChangeTracker.Clear();
    Ensure(await db.GoiTap.AnyAsync(x => x.MaGoiTap == package.MaGoiTap && x.ThoiHanThang == package.ThoiHanThang), "A package already sold keeps its duration.");
    // Promotions: % off one package for a date range, applied automatically; overlapping ones -> the highest wins.
    var promotions = new FitGym.Infrastructure.Features.Promotions.PromotionService(db);
    var promoToday = DateTime.Today;
    Ensure((await promotions.CreateAsync(new(marker + " KM10", package.MaGoiTap, 10, promoToday.AddDays(-1), promoToday.AddDays(5)))).Succeeded
        && (await promotions.CreateAsync(new(marker + " KM20", package.MaGoiTap, 20, promoToday, promoToday))).Succeeded
        && (await promotions.CreateAsync(new(marker + " KM50 cũ", package.MaGoiTap, 50, promoToday.AddDays(-10), promoToday.AddDays(-1)))).Succeeded, "Manager can create promotions.");
    Ensure(!(await promotions.CreateAsync(new(marker + " KM sai", package.MaGoiTap, 0, promoToday, promoToday))).Succeeded
        && !(await promotions.CreateAsync(new(marker + " KM ngược", package.MaGoiTap, 10, promoToday, promoToday.AddDays(-1)))).Succeeded, "Percent must be 1–100 and the end not before the start.");
    var dayPassForPromo = await db.GoiTap.AsNoTracking().SingleAsync(x => x.ThoiHanThang == 0 && x.ThoiHanNgay == 1);
    Ensure(!(await promotions.CreateAsync(new(marker + " KM vé ngày", dayPassForPromo.MaGoiTap, 10, promoToday, promoToday))).Succeeded, "The day pass never takes a promotion.");
    var discounted = Math.Round(package.GiaTien * 0.8m, 0, MidpointRounding.AwayFromZero);
    var promoRenewal = await new FitGym.Infrastructure.Features.Registrations.RegistrationService(db).QuoteRenewalAsync(saved.MaDangKy, package.MaGoiTap);
    Ensure(promoRenewal.Succeeded && promoRenewal.Value!.Total == discounted, $"Renewal applies the best active promotion (expected {discounted}, got {promoRenewal.Value?.Total}).");
    var promoQuote = JsonDocument.Parse(await http.GetStringAsync($"/Registrations/Quote?memberId={member.MaHoiVien}&packageId={package.MaGoiTap}&startDate={DateTime.Today:yyyy-MM-dd}")).RootElement;
    Ensure(promoQuote.GetProperty("total").GetDecimal() == discounted && promoQuote.GetProperty("originalTotal").GetDecimal() == package.GiaTien
        && promoQuote.GetProperty("promotionName").GetString() == marker + " KM20", "The desk quote shows the same discounted price and names the promotion.");
    await db.KhuyenMai.Where(x => x.TenKhuyenMai.StartsWith(marker)).ExecuteDeleteAsync();

    // Freeze (bảo lưu): 3-month package up to 7 days, 1-year up to 30, 1-month none; once per registration;
    // staff request, manager approves; approval extends the end date and blocks check-in during the freeze.
    var freezes = new FitGym.Infrastructure.Features.Freezes.FreezeService(db);
    var pkg3 = new GoiTap { TenGoi = marker + " 3T", ThoiHanThang = 3, GiaTien = 1m, TrangThai = "HoatDong" };
    var frozenMember = new HoiVien { HoTen = marker + " BL", SoDienThoai = "0900000077", NgayThamGia = DateTime.Today, TrangThai = "HoatDong" };
    var oneMonthMember = new HoiVien { HoTen = marker + " BL1", SoDienThoai = "0900000078", NgayThamGia = DateTime.Today, TrangThai = "HoatDong" };
    db.AddRange(pkg3, frozenMember, oneMonthMember); await db.SaveChangesAsync();
    var reg3 = new DangKyGoiTap { MaHoiVien = frozenMember.MaHoiVien, MaGoiTap = pkg3.MaGoiTap, NgayBatDau = DateTime.Today, NgayKetThuc = DateTime.Today.AddMonths(3).AddDays(-1), TongTien = 1m, TrangThai = RegistrationStatuses.Active };
    var reg1 = new DangKyGoiTap { MaHoiVien = oneMonthMember.MaHoiVien, MaGoiTap = package.MaGoiTap, NgayBatDau = DateTime.Today, NgayKetThuc = DateTime.Today.AddMonths(1).AddDays(-1), TongTien = 1m, TrangThai = RegistrationStatuses.Active };
    db.AddRange(reg3, reg1); await db.SaveChangesAsync();
    db.ThanhToan.AddRange(
        new ThanhToan { MaDangKy = reg3.MaDangKy, MaYeuCau = marker + "BL3", SoTien = 1m, NgayThanhToan = DateTime.UtcNow, PhuongThuc = PaymentMethods.Cash, TrangThai = PaymentStatuses.Succeeded },
        new ThanhToan { MaDangKy = reg1.MaDangKy, MaYeuCau = marker + "BL1", SoTien = 1m, NgayThanhToan = DateTime.UtcNow, PhuongThuc = PaymentMethods.Cash, TrangThai = PaymentStatuses.Succeeded });
    await db.SaveChangesAsync();
    Ensure(!(await freezes.RequestAsync(reg3.MaDangKy, DateTime.Today, 8, marker, employee.MaNhanVien)).Succeeded, "A 3-month package freezes at most 7 days.");
    Ensure(!(await freezes.RequestAsync(reg1.MaDangKy, DateTime.Today, 3, marker, employee.MaNhanVien)).Succeeded, "A 1-month package cannot be frozen.");
    Ensure(!(await freezes.RequestAsync(reg3.MaDangKy, DateTime.Today.AddDays(-1), 3, marker, employee.MaNhanVien)).Succeeded, "A freeze cannot start in the past.");
    Ensure(!(await freezes.RequestAsync(reg3.MaDangKy, DateTime.Today, 3, new string('x', 501), employee.MaNhanVien)).Succeeded, "An over-long reason is refused with a message, not a database error.");
    var freezeRequest = await freezes.RequestAsync(reg3.MaDangKy, DateTime.Today, 5, marker, employee.MaNhanVien);
    Ensure(freezeRequest.Succeeded, freezeRequest.Error ?? "A valid freeze request must be accepted.");
    Ensure(!(await freezes.RequestAsync(reg3.MaDangKy, DateTime.Today.AddDays(10), 2, marker, employee.MaNhanVien)).Succeeded, "Only one freeze per registration.");
    Ensure((await new CheckInService(db).RecordManualAsync(reg3.MaDangKy, "Test")).Succeeded, "A pending (unapproved) freeze does not block check-in.");
    var endBeforeFreeze = reg3.NgayKetThuc; // the service shares this DbContext and updates the tracked entity
    Ensure((await freezes.ApproveAsync(freezeRequest.Value, employee.MaNhanVien)).Succeeded, "Manager approves the freeze.");
    db.ChangeTracker.Clear();
    Ensure(await db.DangKyGoiTap.AnyAsync(x => x.MaDangKy == reg3.MaDangKy && x.NgayKetThuc == endBeforeFreeze.AddDays(5)), "Approval moves the end date by the frozen days.");
    var frozenEntry = await new CheckInService(db).RecordManualAsync(reg3.MaDangKy, "Test");
    Ensure(!frozenEntry.Succeeded && frozenEntry.Error!.Contains("bảo lưu", StringComparison.OrdinalIgnoreCase), "Check-in is blocked while the package is frozen: " + frozenEntry.Error);
    Ensure(WebUtility.HtmlDecode(await http.GetStringAsync("/CheckIns?q=0900000077")).Contains("đang bảo lưu"), "The desk shows why a frozen member cannot enter.");
    Ensure(!(await freezes.ApproveAsync(freezeRequest.Value, employee.MaNhanVien)).Succeeded, "A freeze is approved once.");
    var otherValid = new DangKyGoiTap { MaHoiVien = frozenMember.MaHoiVien, MaGoiTap = package.MaGoiTap, NgayBatDau = DateTime.Today, NgayKetThuc = DateTime.Today.AddDays(10), TongTien = 1m, TrangThai = RegistrationStatuses.Active };
    db.DangKyGoiTap.Add(otherValid); await db.SaveChangesAsync();
    db.ThanhToan.Add(new ThanhToan { MaDangKy = otherValid.MaDangKy, MaYeuCau = marker + "BL6", SoTien = 1m, NgayThanhToan = DateTime.UtcNow, PhuongThuc = PaymentMethods.Cash, TrangThai = PaymentStatuses.Succeeded });
    await db.SaveChangesAsync();
    Ensure((await http.GetStringAsync("/CheckIns?q=0900000077")).Contains($"name=\"registrationId\" value=\"{otherValid.MaDangKy}\""), "A frozen package must not hide another package that is valid today.");
    // A registration with a renewal chained after it cannot be frozen: extending it would overlap the renewal.
    var chainedMember = new HoiVien { HoTen = marker + " BL2", SoDienThoai = "0900000079", NgayThamGia = DateTime.Today, TrangThai = "HoatDong" };
    db.HoiVien.Add(chainedMember); await db.SaveChangesAsync();
    var chainedNow = new DangKyGoiTap { MaHoiVien = chainedMember.MaHoiVien, MaGoiTap = pkg3.MaGoiTap, NgayBatDau = DateTime.Today, NgayKetThuc = DateTime.Today.AddMonths(3).AddDays(-1), TongTien = 1m, TrangThai = RegistrationStatuses.Active };
    db.DangKyGoiTap.Add(chainedNow); await db.SaveChangesAsync();
    var chainedNext = new DangKyGoiTap { MaDangKyGoc = chainedNow.MaDangKy, MaHoiVien = chainedMember.MaHoiVien, MaGoiTap = pkg3.MaGoiTap, NgayBatDau = chainedNow.NgayKetThuc.AddDays(1), NgayKetThuc = chainedNow.NgayKetThuc.AddMonths(3), TongTien = 1m, TrangThai = RegistrationStatuses.Active };
    db.DangKyGoiTap.Add(chainedNext); await db.SaveChangesAsync();
    db.ThanhToan.AddRange(
        new ThanhToan { MaDangKy = chainedNow.MaDangKy, MaYeuCau = marker + "BL4", SoTien = 1m, NgayThanhToan = DateTime.UtcNow, PhuongThuc = PaymentMethods.Cash, TrangThai = PaymentStatuses.Succeeded },
        new ThanhToan { MaDangKy = chainedNext.MaDangKy, MaYeuCau = marker + "BL5", SoTien = 1m, NgayThanhToan = DateTime.UtcNow, PhuongThuc = PaymentMethods.Cash, TrangThai = PaymentStatuses.Succeeded });
    await db.SaveChangesAsync();
    Ensure(!(await freezes.RequestAsync(chainedNow.MaDangKy, DateTime.Today.AddDays(1), 3, marker, employee.MaNhanVien)).Succeeded, "A registration with a chained renewal cannot be frozen.");
    Ensure(saved.TongTien == package.GiaTien && saved.NgayKetThuc == DateTime.Today.AddMonths(1).AddDays(-1), "Posted total/end-date tampering must have no effect.");
    var replay = await PostAsync("/Registrations/Create", form, new(data));
    Ensure(replay.StatusCode == HttpStatusCode.Redirect && replay.Headers.Location == confirmed.Headers.Location && await db.DangKyGoiTap.CountAsync(x => x.MaHoiVien == member.MaHoiVien) == 1,
        "Replaying the same confirmed desk submission must return the original registration without a second charge.");
    var equivalentQuote = new Dictionary<string, string>(data) { ["QuoteToken"] = validToken + "    " };
    var equivalentReplay = await PostAsync("/Registrations/Create", form, equivalentQuote);
    Ensure(await db.DangKyGoiTap.CountAsync(x => x.MaHoiVien == member.MaHoiVien) == 1 &&
        equivalentReplay.StatusCode == HttpStatusCode.Redirect && equivalentReplay.Headers.Location == confirmed.Headers.Location,
        "An alternate accepted textual encoding of the same signed quote must never create a second charge.");
    await db.GoiTap.Where(x => x.MaGoiTap == package.MaGoiTap).ExecuteUpdateAsync(set => set.SetProperty(x => x.GiaTien, package.GiaTien + 100000));
    var paidReplayAfterReprice = await PostAsync("/Registrations/Create", form, new(data));
    Ensure(paidReplayAfterReprice.StatusCode == HttpStatusCode.Redirect && paidReplayAfterReprice.Headers.Location == confirmed.Headers.Location && await db.DangKyGoiTap.CountAsync(x => x.MaHoiVien == member.MaHoiVien) == 1,
        "A committed submission retried after catalog repricing must return its original receipt, not ask for another payment.");
    await db.GoiTap.Where(x => x.MaGoiTap == package.MaGoiTap).ExecuteUpdateAsync(set => set.SetProperty(x => x.GiaTien, package.GiaTien));
    var simultaneous = await Task.WhenAll(PostAsync("/Registrations/Create", form, new(data)), PostAsync("/Registrations/Create", form, new(data)));
    Ensure(simultaneous.All(x => x.StatusCode == HttpStatusCode.Redirect && x.Headers.Location == confirmed.Headers.Location) && await db.ThanhToan.CountAsync(x => x.MaDangKy == saved.MaDangKy) == 1,
        "Concurrent copies of one signed submission must keep exactly one registration and payment.");
    var raceMember = new HoiVien { HoTen = marker + "RACE", SoDienThoai = "0900000096", NgayThamGia = DateTime.Today, TrangThai = "HoatDong" };
    db.HoiVien.Add(raceMember); await db.SaveChangesAsync();
    using var raceQuote = JsonDocument.Parse(await http.GetStringAsync($"/Registrations/Quote?memberId={raceMember.MaHoiVien}&packageId={package.MaGoiTap}&startDate={DateTime.Today:yyyy-MM-dd}"));
    var raceValues = new Dictionary<string, string>(data) { ["MaHoiVien"] = raceMember.MaHoiVien.ToString(), ["QuoteToken"] = raceQuote.RootElement.GetProperty("quoteToken").GetString()! };
    var firstRace = await Task.WhenAll(PostAsync("/Registrations/Create", form, new(raceValues)), PostAsync("/Registrations/Create", form, new(raceValues)));
    Ensure(firstRace.All(x => x.StatusCode == HttpStatusCode.Redirect) && firstRace[0].Headers.Location == firstRace[1].Headers.Location && await db.DangKyGoiTap.CountAsync(x => x.MaHoiVien == raceMember.MaHoiVien) == 1,
        "Two simultaneous first submissions must commit one registration, not two charges or an orphan registration.");

    using (var otherHandler = new HttpClientHandler { AllowAutoRedirect = false, CookieContainer = new CookieContainer() })
    using (var otherHttp = new HttpClient(otherHandler) { BaseAddress = http.BaseAddress })
    {
        string Token(string html) => WebUtility.HtmlDecode(Regex.Match(Regex.Match(html, "<input[^>]*name=\"__RequestVerificationToken\"[^>]*>").Value, "value=\"([^\"]+)\"").Groups[1].Value);
        var otherLogin = await otherHttp.GetStringAsync("/Account/Login");
        await otherHttp.PostAsync("/Account/Login", new FormUrlEncodedContent(new Dictionary<string, string> { ["__RequestVerificationToken"] = Token(otherLogin), ["Pin"] = unlinkedPin, ["Role"] = "QuanLy" }));
        var otherForm = await otherHttp.GetStringAsync("/Registrations/Create");
        var ownerMember = new HoiVien { HoTen = marker + "OWNER", SoDienThoai = "0900000095", NgayThamGia = DateTime.Today, TrangThai = "HoatDong" };
        db.HoiVien.Add(ownerMember); await db.SaveChangesAsync();
        using var ownerQuote = JsonDocument.Parse(await http.GetStringAsync($"/Registrations/Quote?memberId={ownerMember.MaHoiVien}&packageId={package.MaGoiTap}&startDate={DateTime.Today:yyyy-MM-dd}"));
        var ownerValues = new Dictionary<string, string>(data) { ["MaHoiVien"] = ownerMember.MaHoiVien.ToString(), ["QuoteToken"] = ownerQuote.RootElement.GetProperty("quoteToken").GetString()! };
        var stolenQuote = new Dictionary<string, string>(ownerValues) { ["__RequestVerificationToken"] = Token(otherForm) };
        var deniedQuote = await otherHttp.PostAsync("/Registrations/Create", new FormUrlEncodedContent(stolenQuote));
        Ensure(deniedQuote.StatusCode == HttpStatusCode.OK && !await db.DangKyGoiTap.AnyAsync(x => x.MaHoiVien == ownerMember.MaHoiVien) &&
            WebUtility.HtmlDecode(await deniedQuote.Content.ReadAsStringAsync()).Contains("Thông tin giá/thời hạn chưa được xác nhận"), "An unused signed quote from another staff account must fail owner validation before any write.");
        var ownerSuccess = await PostAsync("/Registrations/Create", form, ownerValues);
        Ensure(ownerSuccess.StatusCode == HttpStatusCode.Redirect && await db.DangKyGoiTap.CountAsync(x => x.MaHoiVien == ownerMember.MaHoiVien) == 1, "The rightful quote owner must still be able to submit after an unauthorized attempt.");
    }
    Ensure(!await db.DuLieuKhuonMat.AnyAsync(x => x.MaHoiVien == member.MaHoiVien), "Consent must not fabricate face vectors.");
    Ensure(!await db.DongYSinhTracHoc.AnyAsync(x => x.MaHoiVien == member.MaHoiVien),
        "The counter must not record biometric consent; members give it when they enrol their face in the app.");

    var renewal = await http.GetStringAsync($"/Registrations/Renew/{saved.MaDangKy}");
    using var renewalQuote = JsonDocument.Parse(await http.GetStringAsync($"/Registrations/RenewalQuote?registrationId={saved.MaDangKy}&packageId={package.MaGoiTap}"));
    var renewalToken = renewalQuote.RootElement.GetProperty("quoteToken").GetString()!;
    Ensure(renewalQuote.RootElement.GetProperty("startDate").GetString() == saved.NgayKetThuc.AddDays(1).ToString("yyyy-MM-dd"), "Renewal preview must show the exact next term.");
    var cashRenewal = await PostAsync("/Registrations/Renew", renewal, new() { ["MaDangKyGoc"] = saved.MaDangKy.ToString(), ["MaGoiTap"] = package.MaGoiTap.ToString(), ["PhuongThucThanhToan"] = "TienMat" });
    Ensure(cashRenewal.StatusCode == HttpStatusCode.OK && await db.DangKyGoiTap.CountAsync(x => x.MaHoiVien == member.MaHoiVien) == 1, "Cash renewal must also require explicit received-cash acknowledgment.");
    await db.GoiTap.Where(x => x.MaGoiTap == package.MaGoiTap).ExecuteUpdateAsync(set => set.SetProperty(x => x.GiaTien, package.GiaTien + 100000));
    var changedRenewal = await PostAsync("/Registrations/Renew", renewal, new() { ["MaDangKyGoc"] = saved.MaDangKy.ToString(), ["MaGoiTap"] = package.MaGoiTap.ToString(), ["PhuongThucThanhToan"] = "TienMat", ["CashReceived"] = "true", ["QuoteToken"] = renewalToken });
    Ensure(changedRenewal.StatusCode == HttpStatusCode.OK && await db.DangKyGoiTap.CountAsync(x => x.MaHoiVien == member.MaHoiVien) == 1, "Renewal repricing must not silently mark the new amount paid.");
    await db.GoiTap.Where(x => x.MaGoiTap == package.MaGoiTap).ExecuteUpdateAsync(set => set.SetProperty(x => x.GiaTien, package.GiaTien));
    var renewed = await PostAsync("/Registrations/Renew", renewal, new() { ["MaDangKyGoc"] = saved.MaDangKy.ToString(), ["MaGoiTap"] = package.MaGoiTap.ToString(), ["PhuongThucThanhToan"] = "QR", ["QuoteToken"] = renewalToken });
    Ensure(renewed.StatusCode == HttpStatusCode.Redirect, "QR renewal creates a new pending record.");
    var renewedReplay = await PostAsync("/Registrations/Renew", renewal, new() { ["MaDangKyGoc"] = saved.MaDangKy.ToString(), ["MaGoiTap"] = package.MaGoiTap.ToString(), ["PhuongThucThanhToan"] = "QR", ["QuoteToken"] = renewalToken });
    Ensure(renewedReplay.StatusCode == HttpStatusCode.Redirect && renewedReplay.Headers.Location == renewed.Headers.Location &&
        await db.DangKyGoiTap.CountAsync(x => x.MaHoiVien == member.MaHoiVien) == 2,
        "Repeating a staff renewal submission must not create a second pending charge.");
    var pending = await db.DangKyGoiTap.AsNoTracking().SingleAsync(x => x.MaHoiVien == member.MaHoiVien && x.MaDangKy != saved.MaDangKy);
    Ensure(pending.TrangThai == RegistrationStatuses.PendingPayment, "QR must remain pending without provider confirmation.");
    var pendingPaymentId = await db.ThanhToan.Where(x => x.MaDangKy == pending.MaDangKy).Select(x => x.MaThanhToan).SingleAsync();
    // Pending QR is found and confirmed on the registration itself (no separate payments ledger).
    var pendingList = await http.GetStringAsync("/Registrations?status=ChoThanhToan&search=" + Uri.EscapeDataString(member.HoTen));
    Ensure(pendingList.Contains($"/Registrations/Details/{pending.MaDangKy}") && !pendingList.Contains($"/Registrations/Details/{saved.MaDangKy}\""), "The pending tab lists the QR renewal and not the paid cash registration.");
    var paidDetail = WebUtility.HtmlDecode(Regex.Replace(await http.GetStringAsync($"/Registrations/Details/{saved.MaDangKy}"), "<[^>]+>", " "));
    Ensure(paidDetail.Contains("765.432,25"), "Visible amounts keep persisted fractional digits in Vietnamese number format.");
    var pendingDetail = await http.GetStringAsync($"/Registrations/Details/{pending.MaDangKy}");
    Ensure(pendingDetail.Contains("data-pending-qr") && pendingDetail.Contains($"/Registrations/QrCode/{pending.MaDangKy}") && !pendingDetail.Contains("mô phỏng", StringComparison.OrdinalIgnoreCase), "A pending registration shows a scannable QR and the confirm form.");
    var demoQr = await http.GetAsync($"/Registrations/QrCode/{pending.MaDangKy}");
    Ensure(demoQr.IsSuccessStatusCode && demoQr.Content.Headers.ContentType?.MediaType == "image/svg+xml" && (await demoQr.Content.ReadAsStringAsync()).Contains("<svg"), "QR must be generated as an SVG image.");
    Ensure((await http.GetAsync($"/Registrations/QrCode/{saved.MaDangKy}")).StatusCode == HttpStatusCode.NotFound, "A paid registration has no QR to scan.");
    Ensure((await db.ThanhToan.AsNoTracking().SingleAsync(x => x.MaThanhToan == pendingPaymentId)).TrangThai == PaymentStatuses.Pending, "Viewing or scanning the QR must never mark payment successful.");
    Ensure((await http.GetAsync("/Payments")).StatusCode == HttpStatusCode.NotFound, "The separate payments ledger is gone.");
    var reportDate = DateTime.Today;
    var reportStartUtc = reportDate.AddHours(-7);
    var reportEndUtc = reportDate.AddDays(1).AddHours(-7);
    var expectedRevenue = await db.ThanhToan.AsNoTracking().Where(x => x.TrangThai == PaymentStatuses.Succeeded && x.MaDangKy != null && x.NgayThanhToan >= reportStartUtc && x.NgayThanhToan < reportEndUtc).SumAsync(x => (decimal?)x.SoTien) ?? 0m;
    var reportHtml = await http.GetStringAsync($"/Reports?from={reportDate:yyyy-MM-dd}&to={reportDate:yyyy-MM-dd}");
    Ensure(reportHtml.Contains($"data-revenue=\"{expectedRevenue.ToString("F2", CultureInfo.InvariantCulture)}\"") && reportHtml.Contains("Yêu cầu QR chờ") && !reportHtml.Contains("mô phỏng", StringComparison.OrdinalIgnoreCase), "Manager report must use persisted successful payments, show pending QR separately, and avoid prototype labels.");
    Ensure(!Regex.IsMatch(reportHtml, @">\d{4}-\d{2}(-\d{2})?<"), "The report shows dates as dd/MM/yyyy, not in the machine format of its labels.");
    Ensure(pending.NgayBatDau == saved.NgayKetThuc.AddDays(1), "Renewal must follow previous term without overwriting it.");
    var checkIns = new CheckInService(db);
    Ensure(!(await checkIns.RecordManualAsync(pending.MaDangKy, "Test")).Succeeded, "Pending QR cannot pass manual check-in.");
    var unverifiedConfirmation = await PostAsync($"/Registrations/Confirm/{pending.MaDangKy}", pendingDetail, new());
    Ensure(unverifiedConfirmation.StatusCode == HttpStatusCode.Redirect
        && (await db.ThanhToan.AsNoTracking().SingleAsync(x => x.MaThanhToan == pendingPaymentId)).TrangThai == PaymentStatuses.Pending,
        "A QR payment cannot be confirmed without explicit receipt verification.");
    var confirmedPayment = await PostAsync($"/Registrations/Confirm/{pending.MaDangKy}", pendingDetail, new() { ["receiptVerified"] = "true" });
    Ensure(confirmedPayment.StatusCode == HttpStatusCode.Redirect
        && (await db.ThanhToan.AsNoTracking().SingleAsync(x => x.MaThanhToan == pendingPaymentId)).TrangThai == PaymentStatuses.Succeeded
        && (await db.DangKyGoiTap.AsNoTracking().SingleAsync(x => x.MaDangKy == pending.MaDangKy)).TrangThai == RegistrationStatuses.Active,
        "Confirmed payment must activate the related registration in the same operation.");
    Ensure(await db.NhatKyThaoTac.AnyAsync(x => x.HanhDong == "Xác nhận thanh toán QR" && x.MaDoiTuong == pendingPaymentId), "Confirming a QR payment writes an audit line.");
    var repeatedConfirmation = await PostAsync($"/Registrations/Confirm/{pending.MaDangKy}", pendingDetail, new() { ["receiptVerified"] = "true" });
    Ensure(repeatedConfirmation.StatusCode == HttpStatusCode.Redirect && await db.NhatKyThaoTac.CountAsync(x => x.HanhDong == "Xác nhận thanh toán QR" && x.MaDoiTuong == pendingPaymentId) == 1, "A QR payment cannot be confirmed twice.");
    Ensure((await checkIns.RecordManualAsync(saved.MaDangKy, "Test")).Succeeded, "Paid current registration can check in.");
    // Simulates a face enrolment in the app: consent and vector are recorded together there, not at the counter.
    db.DongYSinhTracHoc.Add(new DongYSinhTracHoc { MaHoiVien = member.MaHoiVien, NgayDongY = DateTime.UtcNow, PhienBanNoiDung = "workflow-test-only" });
    db.DuLieuKhuonMat.Add(new DuLieuKhuonMat { MaHoiVien = member.MaHoiVien, VectorKhuonMat = [1, 2, 3], PhienBanMoHinh = "workflow-test-only", NgayTao = DateTime.UtcNow, DangHoatDong = true });
    await db.SaveChangesAsync();
    var firstFace = await checkIns.RecordFaceAttemptAsync(saved.MaDangKy, false);
    var secondFace = await checkIns.RecordFaceAttemptAsync(saved.MaDangKy, false);
    var thirdFace = await checkIns.RecordFaceAttemptAsync(saved.MaDangKy, false);
    var fourthFace = await checkIns.RecordFaceAttemptAsync(saved.MaDangKy, true);
    Ensure(firstFace.FailedAttempts == 1 && secondFace.FailedAttempts == 2 && thirdFace.FailedAttempts == 3 && thirdFace.RequiresStaffAssistance, "Third failed face attempt must ask for staff assistance.");
    Ensure(!fourthFace.Succeeded && fourthFace.RequiresStaffAssistance && await db.LichSuCheckIn.CountAsync(x => x.MaDangKy == saved.MaDangKy && x.TrangThai == CheckInStatuses.FaceFailed) == 3, "A fourth face attempt for the same member must not be accepted or logged in the active attempt window.");
    Ensure((await checkIns.RecordManualAsync(saved.MaDangKy, "Test", "Máy không nhận ra khuôn mặt")).Succeeded, "Staff can still assist a member after three failed face attempts.");
    await db.DangKyGoiTap.Where(x => x.MaDangKy == saved.MaDangKy).ExecuteUpdateAsync(set => set.SetProperty(x => x.NgayBatDau, DateTime.Today.AddMonths(-2)).SetProperty(x => x.NgayKetThuc, DateTime.Today.AddDays(-1)));
    Ensure(!(await checkIns.RecordManualAsync(saved.MaDangKy, "Test")).Succeeded, "Expired registration cannot be bypassed by staff.");
    await db.DangKyGoiTap.Where(x => x.MaDangKy == saved.MaDangKy).ExecuteUpdateAsync(set => set.SetProperty(x => x.NgayBatDau, saved.NgayBatDau).SetProperty(x => x.NgayKetThuc, saved.NgayKetThuc));
    await db.HoiVien.Where(x => x.MaHoiVien == member.MaHoiVien).ExecuteUpdateAsync(set => set.SetProperty(x => x.TrangThai, "NgungHoatDong"));
    Ensure(!(await checkIns.RecordManualAsync(saved.MaDangKy, "Test")).Succeeded, "Inactive member cannot pass manual check-in even with paid membership.");
    await db.HoiVien.Where(x => x.MaHoiVien == member.MaHoiVien).ExecuteUpdateAsync(set => set.SetProperty(x => x.TrangThai, "HoatDong"));

    // Desk check-in (no gate device yet): search, then record through the shared eligibility rules.
    var deskPage = await http.GetStringAsync("/CheckIns?q=" + Uri.EscapeDataString(member.SoDienThoai));
    Ensure(deskPage.Contains($"data-candidate=\"{member.MaHoiVien}\"") && deskPage.Contains("name=\"registrationId\""), "Desk search must list the member with a check-in action.");
    var deskEntriesBefore = await db.LichSuCheckIn.CountAsync(x => x.MaDangKy == saved.MaDangKy && x.PhuongThuc == CheckInMethods.Manual);
    Ensure(deskPage.Contains("data-repeat-reason"), "The desk asks for a reason when the member entered within the last 5 minutes.");
    await PostAsync("/CheckIns/Counter", deskPage, new() { ["registrationId"] = saved.MaDangKy.ToString(), ["q"] = member.SoDienThoai });
    Ensure(await db.LichSuCheckIn.CountAsync(x => x.MaDangKy == saved.MaDangKy && x.PhuongThuc == CheckInMethods.Manual) == deskEntriesBefore, "A repeat desk entry without a reason is not recorded.");
    var deskCheckIn = await PostAsync("/CheckIns/Counter", deskPage, new() { ["repeatReason"] = "Quên đồ ngoài xe", ["registrationId"] = saved.MaDangKy.ToString(), ["reason"] = "Check-in tại quầy", ["q"] = member.SoDienThoai });
    Ensure(deskCheckIn.StatusCode == HttpStatusCode.Redirect && await db.LichSuCheckIn.CountAsync(x => x.MaDangKy == saved.MaDangKy && x.PhuongThuc == CheckInMethods.Manual) == deskEntriesBefore + 1, "Desk check-in must record one manual entry.");
    var entriesBeforeScan = await db.LichSuCheckIn.CountAsync(x => x.MaDangKy == saved.MaDangKy);
    var badScan = await PostAsync("/CheckIns/Scan", deskPage, new() { ["code"] = "not-a-code" });
    var forgedScan = await PostAsync("/CheckIns/Scan", deskPage, new() { ["code"] = "FG1.forged" + saved.MaDangKy });
    Ensure(badScan.StatusCode == HttpStatusCode.Redirect && forgedScan.StatusCode == HttpStatusCode.Redirect
        && await db.LichSuCheckIn.CountAsync(x => x.MaDangKy == saved.MaDangKy) == entriesBeforeScan, "Malformed or forged app codes must never record an entry.");
    // One desk box: an FG1. code goes to the scanner path, anything else is a name/phone search.
    var savedEnd = await db.DangKyGoiTap.Where(x => x.MaDangKy == saved.MaDangKy).Select(x => x.NgayKetThuc).SingleAsync();
    var daysLeft = (savedEnd.Date - DateTime.Today).Days + 1;
    Ensure(Regex.Matches(deskPage, "data-desk-input").Count == 1 && !deskPage.Contains("id=\"scan-code\""), "Check-in must offer a single desk box for codes and searches.");
    Ensure(WebUtility.HtmlDecode(deskPage).Contains($"Còn {daysLeft} ngày"), "Desk candidates must show how many days the member has left.");
    var lookupSearch = await PostAsync("/CheckIns/Lookup", deskPage, new() { ["q"] = member.SoDienThoai });
    Ensure(lookupSearch.StatusCode == HttpStatusCode.Redirect && lookupSearch.Headers.Location!.ToString().Contains("q="), "A name or phone in the desk box must open the search results.");
    var lookupForged = await PostAsync("/CheckIns/Lookup", deskPage, new() { ["q"] = "FG1.forged" + saved.MaDangKy });
    Ensure(lookupForged.StatusCode == HttpStatusCode.Redirect && !lookupForged.Headers.Location!.ToString().Contains("q=")
        && await db.LichSuCheckIn.CountAsync(x => x.MaDangKy == saved.MaDangKy) == entriesBeforeScan, "A forged code in the desk box must be rejected as a scan, not searched or recorded.");
    var afterDesk = WebUtility.HtmlDecode(await http.GetStringAsync(deskCheckIn.Headers.Location!.ToString()));
    Ensure(afterDesk.Contains($"Còn {daysLeft} ngày"), "A recorded entry must confirm the days left on the package.");
    // After a search or a desk check-in the box must be empty: a USB scanner types straight into it.
    var deskInput = Regex.Match(deskPage, "<input[^>]*data-desk-input[^>]*>").Value;
    Ensure(!deskInput.Contains(member.SoDienThoai), "The desk box must not keep the last search term, or the next scanned code is appended to it.");
    // "Đăng ký mới" counts only new registrations paid that day, so the figure does not move when a QR is confirmed later.
    // This week's totals (Monday to today) match the stored check-ins, paid money and paid new registrations.
    var vnToday = DateTimeOffset.UtcNow.ToOffset(TimeSpan.FromHours(7)).Date;
    var weekStart = vnToday.AddDays(-(((int)vnToday.DayOfWeek + 6) % 7));
    var weekPaid = await db.ThanhToan.AsNoTracking().Where(p => p.TrangThai == PaymentStatuses.Succeeded && p.NgayThanhToan >= weekStart.AddHours(-7) && p.NgayThanhToan < vnToday.AddHours(17))
        .Select(p => new { p.MaDangKy, p.SoTien }).ToListAsync();
    var weekEntries = await db.LichSuCheckIn.CountAsync(c => c.TrangThai == CheckInStatuses.Succeeded && c.ThoiGianVao >= weekStart && c.ThoiGianVao < vnToday.AddDays(1));
    var paidBeforeWeek = await db.ThanhToan.Where(p => p.TrangThai == PaymentStatuses.Succeeded && p.MaDangKy != null && p.NgayThanhToan < weekStart.AddHours(-7)).Select(p => p.MaDangKy).Distinct().ToListAsync();
    var weekIds = weekPaid.Where(p => p.MaDangKy != null && !paidBeforeWeek.Contains(p.MaDangKy)).Select(p => p.MaDangKy!.Value).Distinct().ToList();
    var weekNew = await db.DangKyGoiTap.CountAsync(r => weekIds.Contains(r.MaDangKy) && r.MaDangKyGoc == null && r.TrangThai != RegistrationStatuses.Cancelled && !db.HoiVien.Any(m => m.MaHoiVien == r.MaHoiVien && m.LaHeThong));
    var weekSnapshot = await http.GetStringAsync("/Home/Snapshot");
    var shownEntries = Regex.Match(weekSnapshot, "data-period-entries=\"([0-9]+)\"").Groups[1].Value;
    var shownRevenue = Regex.Match(weekSnapshot, "data-period-revenue=\"([0-9.]+)\"").Groups[1].Value;
    var shownNew = Regex.Match(weekSnapshot, "data-period-new>([0-9]+)<").Groups[1].Value;
    Ensure(shownEntries == weekEntries.ToString() && shownRevenue == weekPaid.Sum(x => x.SoTien).ToString("F2", CultureInfo.InvariantCulture) && shownNew == weekNew.ToString(),
        $"Week totals must come from stored data (entries {shownEntries}/{weekEntries}, revenue {shownRevenue}/{weekPaid.Sum(x => x.SoTien)}, new {shownNew}/{weekNew}).");
    // Member list filters by package state and package, using the same validity rule as check-in.
    var memberLink = $"/Members/Details/{member.MaHoiVien}\"";
    var savedPackage = await db.DangKyGoiTap.Where(x => x.MaDangKy == saved.MaDangKy).Select(x => x.MaGoiTap).SingleAsync();
    var training = await http.GetStringAsync("/Members?plan=DangTap&search=" + Uri.EscapeDataString(member.SoDienThoai));
    var notRegistered = await http.GetStringAsync("/Members?plan=ChuaDangKy&search=" + Uri.EscapeDataString(member.SoDienThoai));
    var byPackage = await http.GetStringAsync($"/Members?packageId={savedPackage}&search=" + Uri.EscapeDataString(member.SoDienThoai));
    var otherPackage = await http.GetStringAsync($"/Members?packageId={savedPackage + 100000}&search=" + Uri.EscapeDataString(member.SoDienThoai));
    Ensure(training.Contains(memberLink) && !notRegistered.Contains(memberLink), "A member with a usable package must be listed as training, not as unregistered.");
    Ensure(byPackage.Contains(memberLink) && !otherPackage.Contains(memberLink) && training.Contains("name=\"plan\"") && training.Contains("name=\"packageId\""), "Members must filter by current package.");

    // App code rules, exercised in-process with a throwaway key ring.
    var keys = new Microsoft.AspNetCore.DataProtection.EphemeralDataProtectionProvider();
    var codeService = new CheckInCodeService(keys, TimeProvider.System);
    var ticket = codeService.Issue(saved.MaDangKy);
    var claim = codeService.Read(ticket.Code);
    Ensure(ticket.Code.StartsWith(CheckInCodes.Prefix) && claim.Succeeded && claim.Value!.RegistrationId == saved.MaDangKy, "A fresh app code must read back to its registration.");
    Ensure(!(await checkIns.RecordQrAsync(claim.Value.RegistrationId, claim.Value.CodeId)).Succeeded, "An app code is refused right after another entry.");
    await db.LichSuCheckIn.Where(x => x.MaDangKy == saved.MaDangKy && x.TrangThai == CheckInStatuses.Succeeded).ExecuteUpdateAsync(s => s.SetProperty(x => x.ThoiGianVao, x => x.ThoiGianVao.AddMinutes(-6)));
    var qrEntry = await checkIns.RecordQrAsync(claim.Value.RegistrationId, claim.Value.CodeId);
    var qrReplay = await checkIns.RecordQrAsync(claim.Value.RegistrationId, claim.Value.CodeId);
    Ensure(qrEntry.Succeeded && !qrReplay.Succeeded && await db.LichSuCheckIn.CountAsync(x => x.MaSuKien == claim.Value.CodeId.ToUpperInvariant() && x.PhuongThuc == CheckInMethods.QrCode) == 1, "An app code records one QR entry and cannot be reused.");
    var tampered = ticket.Code[..^2] + (ticket.Code[^2] == 'A' ? "B" : "A") + ticket.Code[^1];
    Ensure(!codeService.Read(tampered).Succeeded, "A tampered app code must be rejected.");
    var expiredCode = new CheckInCodeService(keys, new ShiftedTime(TimeSpan.FromMinutes(-5))).Issue(saved.MaDangKy).Code;
    Ensure(!codeService.Read(expiredCode).Succeeded, "An expired app code must be rejected.");

    // Cancelling an unpaid request frees the member; a paid registration can never be cancelled.
    var abandoned = new DangKyGoiTap { MaHoiVien = member.MaHoiVien, MaGoiTap = package.MaGoiTap, NgayBatDau = saved.NgayKetThuc.AddDays(40), NgayKetThuc = saved.NgayKetThuc.AddDays(70), TongTien = package.GiaTien, TrangThai = RegistrationStatuses.PendingPayment };
    db.DangKyGoiTap.Add(abandoned); await db.SaveChangesAsync();
    var abandonedPayment = new ThanhToan { MaDangKy = abandoned.MaDangKy, SoTien = package.GiaTien, NgayThanhToan = DateTime.UtcNow, PhuongThuc = PaymentMethods.Qr, TrangThai = PaymentStatuses.Pending, MaYeuCau = "CANCEL" + runId };
    db.ThanhToan.Add(abandonedPayment); await db.SaveChangesAsync();
    var abandonedPage = await http.GetStringAsync($"/Registrations/Details/{abandoned.MaDangKy}");
    Ensure(abandonedPage.Contains("Hủy yêu cầu chưa thanh toán"), "Manager must see the cancel action on an unpaid request.");
    var cancelled = await PostAsync($"/Registrations/Cancel/{abandoned.MaDangKy}", abandonedPage, new());
    db.ChangeTracker.Clear();
    Ensure(cancelled.StatusCode == HttpStatusCode.Redirect
        && (await db.DangKyGoiTap.AsNoTracking().SingleAsync(x => x.MaDangKy == abandoned.MaDangKy)).TrangThai == RegistrationStatuses.Cancelled
        && (await db.ThanhToan.AsNoTracking().SingleAsync(x => x.MaThanhToan == abandonedPayment.MaThanhToan)).TrangThai == PaymentStatuses.Failed,
        "Cancelling an unpaid request must cancel the registration and fail its pending payment together.");
    var paidCancel = await PostAsync($"/Registrations/Cancel/{saved.MaDangKy}", abandonedPage, new());
    Ensure(paidCancel.StatusCode == HttpStatusCode.Redirect && (await db.DangKyGoiTap.AsNoTracking().SingleAsync(x => x.MaDangKy == saved.MaDangKy)).TrangThai == RegistrationStatuses.Active, "A paid registration must never be cancelled.");

    // A new customer gets a profile only with a registration. QR keeps it a hidden draft until the money arrives.
    async Task<(HttpResponseMessage Response, int? MemberId)> RegisterNewAsync(string name, string phone, string method)
    {
        var page = await http.GetStringAsync("/Registrations/Create?memberId=-1");
        using var q = JsonDocument.Parse(await http.GetStringAsync($"/Registrations/Quote?memberId=-1&packageId={package.MaGoiTap}&startDate={DateTime.Today:yyyy-MM-dd}"));
        var response = await PostAsync("/Registrations/Create", page, new()
        {
            ["MaHoiVien"] = "-1", ["HoTenMoi"] = name, ["SoDienThoaiMoi"] = phone, ["MaGoiTap"] = package.MaGoiTap.ToString(),
            ["NgayBatDau"] = DateTime.Today.ToString("yyyy-MM-dd"), ["PhuongThucThanhToan"] = method,
            ["CashReceived"] = method == PaymentMethods.Cash ? "true" : "false", ["QuoteToken"] = q.RootElement.GetProperty("quoteToken").GetString()!
        });
        db.ChangeTracker.Clear();
        return (response, await db.HoiVien.AsNoTracking().Where(x => x.HoTen == name).Select(x => (int?)x.MaHoiVien).SingleOrDefaultAsync());
    }
    Ensure((await http.GetStringAsync("/Registrations/Create?memberId=-1")).Contains("data-new-customer"), "The desk registration offers a new-customer option.");
    Ensure((await http.GetAsync("/Members/Create")).StatusCode == HttpStatusCode.NotFound, "There is no standalone profile creation any more.");
    var cashNew = await RegisterNewAsync(marker + "NEW", "0900000197", PaymentMethods.Cash);
    Ensure(cashNew.Response.StatusCode == HttpStatusCode.Redirect && cashNew.MemberId.HasValue
        && WebUtility.HtmlDecode(await http.GetStringAsync("/Members?search=0900000197")).Contains(marker + "NEW"), "A new customer paying cash becomes a visible member at once.");
    var draftNew = await RegisterNewAsync(marker + "DRAFT", "0900000196", PaymentMethods.Qr);
    Ensure(draftNew.Response.StatusCode == HttpStatusCode.Redirect && draftNew.MemberId.HasValue, "A new customer paying by QR gets a draft profile to carry the QR.");
    Ensure(!WebUtility.HtmlDecode(await http.GetStringAsync("/Members?search=0900000196")).Contains(marker + "DRAFT")
        && !WebUtility.HtmlDecode(await http.GetStringAsync("/CheckIns?q=0900000196")).Contains(marker + "DRAFT"), "A draft profile is hidden from the member list and check-in search.");
    var draftRegistration = await db.DangKyGoiTap.AsNoTracking().SingleAsync(x => x.MaHoiVien == draftNew.MemberId);
    var draftDetail = await http.GetStringAsync($"/Registrations/Details/{draftRegistration.MaDangKy}");
    var draftConfirm = await PostAsync($"/Registrations/Confirm/{draftRegistration.MaDangKy}", draftDetail, new() { ["receiptVerified"] = "true" });
    Ensure(draftConfirm.StatusCode == HttpStatusCode.Redirect && WebUtility.HtmlDecode(await http.GetStringAsync("/Members?search=0900000196")).Contains(marker + "DRAFT"), "Once the QR money is confirmed the draft becomes a visible member.");
    var waiting = await RegisterNewAsync(marker + "WAIT", "0900000192", PaymentMethods.Qr);
    var waitingRegistrationId = await db.DangKyGoiTap.Where(x => x.MaHoiVien == waiting.MemberId).Select(x => x.MaDangKy).SingleAsync();
    var comeBack = await RegisterNewAsync(marker + "WAIT AGAIN", "0900000192", PaymentMethods.Cash);
    Ensure(comeBack.Response.StatusCode == HttpStatusCode.Redirect && comeBack.Response.Headers.Location!.ToString().EndsWith($"/Registrations/Details/{waitingRegistrationId}")
        && comeBack.MemberId is null && await db.HoiVien.CountAsync(x => x.SoDienThoai == "0900000192") == 1,
        "A new customer who already has an open QR request is sent to that request instead of failing on the phone or getting a second profile.");
    var dropped = await RegisterNewAsync(marker + "DROP", "0900000195", PaymentMethods.Qr);
    var droppedRegistration = await db.DangKyGoiTap.AsNoTracking().SingleAsync(x => x.MaHoiVien == dropped.MemberId);
    var droppedCancel = await PostAsync($"/Registrations/Cancel/{droppedRegistration.MaDangKy}", await http.GetStringAsync($"/Registrations/Details/{droppedRegistration.MaDangKy}"), new());
    Ensure(droppedCancel.StatusCode == HttpStatusCode.Redirect && !await db.HoiVien.AnyAsync(x => x.MaHoiVien == dropped.MemberId)
        && !await db.DangKyGoiTap.AnyAsync(x => x.MaDangKy == droppedRegistration.MaDangKy), "Cancelling a new customer's unpaid QR removes the draft profile with it.");
    var stale = await RegisterNewAsync(marker + "STALE", "0900000194", PaymentMethods.Qr);
    var staleRegistrationId = await db.DangKyGoiTap.Where(x => x.MaHoiVien == stale.MemberId).Select(x => x.MaDangKy).SingleAsync();
    await db.ThanhToan.Where(x => x.MaDangKy == staleRegistrationId).ExecuteUpdateAsync(set => set.SetProperty(x => x.NgayThanhToan, DateTime.UtcNow.AddDays(-1).AddHours(-1)));
    await http.GetStringAsync("/Members");
    Ensure(!await db.HoiVien.AnyAsync(x => x.MaHoiVien == stale.MemberId), "A draft whose QR was not paid by the end of the day is deleted.");
    Ensure(await db.HoiVien.AnyAsync(x => x.MaHoiVien == member.MaHoiVien), "Paid members are never purged.");
    var staffDraft = await RegisterNewAsync(marker + "DESK", "0900000193", PaymentMethods.Qr);
    var staffDraftRegistrationId = await db.DangKyGoiTap.Where(x => x.MaHoiVien == staffDraft.MemberId).Select(x => x.MaDangKy).SingleAsync();
    foreach (var route in new[] { "/", "/Members", "/Packages", "/CheckIns", "/Goods", "/Equipment", "/Training/Exercises", "/Accounts" })
        Ensure((await http.GetAsync(route)).IsSuccessStatusCode, route + " must render after workflow changes.");

    const string memberPassword = "Workflow@Test2026!";
    var accountForm = await http.GetStringAsync($"/MemberAccounts/Create?memberId={member.MaHoiVien}");
    var accountValues = new Dictionary<string, string> { ["MemberId"] = member.MaHoiVien.ToString(), ["UserName"] = username + "_member", ["Password"] = memberPassword, ["ConfirmPassword"] = memberPassword };
    var weakAccount = await PostAsync("/MemberAccounts/Create", accountForm, new(accountValues) { ["UseDefaultPassword"] = "false", ["Password"] = "abcdefgh", ["ConfirmPassword"] = "abcdefgh" });
    var weakText = WebUtility.HtmlDecode(await weakAccount.Content.ReadAsStringAsync());
    Ensure(weakAccount.StatusCode == HttpStatusCode.OK && weakText.Contains("Mật khẩu cần có") && !weakText.Contains("Passwords must"), "Password rules are explained in Vietnamese.");
    var createdAccount = await PostAsync("/MemberAccounts/Create", accountForm, accountValues);
    Ensure(createdAccount.StatusCode == HttpStatusCode.Redirect, "Desk staff can create an app account linked to an actual member.");
    var linkedUserId = await db.HoiVien.AsNoTracking().Where(x => x.MaHoiVien == member.MaHoiVien).Select(x => x.MaTaiKhoan).SingleAsync();
    Ensure(linkedUserId.HasValue && !await db.UserRoles.AnyAsync(x => x.UserId == linkedUserId), "Member account must not receive staff or manager permissions.");
    var memberUserName = await db.Users.AsNoTracking().Where(x => x.Id == linkedUserId!.Value).Select(x => x.UserName!).SingleAsync();
    Ensure(memberUserName == member.SoDienThoai.Trim(), "The app user name is the phone number whatever the form sends.");
    var memberPasswordHash = await db.Users.AsNoTracking().Where(x => x.Id == linkedUserId!.Value).Select(x => x.PasswordHash).SingleAsync();
    var employeeResetForm = await http.GetStringAsync($"/Accounts/SetPin/{user.Id}");
    var wrongAccountReset = await PostAsync("/Accounts/SetPin", employeeResetForm, new() { ["UserId"] = linkedUserId.Value.ToString(), ["UserName"] = username + "_member", ["NewPin"] = "987654", ["ConfirmPin"] = "987654" });
    Ensure(wrongAccountReset.StatusCode == HttpStatusCode.OK && (await db.Users.AsNoTracking().Where(x => x.Id == linkedUserId.Value).Select(x => x.PasswordHash).SingleAsync()) == memberPasswordHash, "Employee account administration must never alter a member app account.");
    Ensure((await http.GetStringAsync($"/Members/Details/{member.MaHoiVien}")).Contains(memberUserName), "Staff can look up the linked member username without exposing its password.");
    var duplicateAccount = await PostAsync("/MemberAccounts/Create", accountForm, accountValues);
    Ensure(duplicateAccount.StatusCode == HttpStatusCode.OK && await db.Users.CountAsync(x => x.UserName == memberUserName) == 1, "Repeated provisioning must not create an orphan or duplicate account.");
    Ensure(!(await http.GetStringAsync("/Accounts")).Contains(memberUserName), "Staff account list must not mix member app accounts.");
    var resetMemberForm = await http.GetStringAsync($"/MemberAccounts/ResetPassword?memberId={member.MaHoiVien}");
    Task LockOutAsync() => db.Users.Where(x => x.Id == linkedUserId.Value).ExecuteUpdateAsync(s => s.SetProperty(x => x.AccessFailedCount, 3).SetProperty(x => x.LockoutEnd, DateTimeOffset.UtcNow.AddMinutes(15)));
    Task<bool> LockClearedAsync() => db.Users.AsNoTracking().AnyAsync(x => x.Id == linkedUserId.Value && x.AccessFailedCount == 0 && x.LockoutEnd == null);
    await LockOutAsync();
    var resetMember = await PostAsync("/MemberAccounts/ResetPassword", resetMemberForm, new() { ["MemberId"] = member.MaHoiVien.ToString(), ["Password"] = memberPassword, ["ConfirmPassword"] = memberPassword });
    Ensure(resetMember.StatusCode == HttpStatusCode.Redirect, "Manager can reset the linked app account password.");
    Ensure(await LockClearedAsync(), "A desk password reset must also lift the wrong-password lockout.");
    await LockOutAsync();
    Ensure((await PostAsync("/MemberAccounts/ResetPassword", resetMemberForm, new() { ["MemberId"] = member.MaHoiVien.ToString() })).StatusCode == HttpStatusCode.Redirect
        && await LockClearedAsync(), "Resetting to the desk default must also lift the lockout.");

    var anotherMemberId = await db.HoiVien.Where(x => x.HoTen == marker + "NEW").Select(x => x.MaHoiVien).SingleAsync();
    var concurrentForm = await http.GetStringAsync($"/MemberAccounts/Create?memberId={anotherMemberId}");
    var concurrent = await Task.WhenAll(
        PostAsync("/MemberAccounts/Create", concurrentForm, new() { ["MemberId"] = anotherMemberId.ToString(), ["UserName"] = username + "_race_a", ["Password"] = memberPassword, ["ConfirmPassword"] = memberPassword }),
        PostAsync("/MemberAccounts/Create", concurrentForm, new() { ["MemberId"] = anotherMemberId.ToString(), ["UserName"] = username + "_race_b", ["Password"] = memberPassword, ["ConfirmPassword"] = memberPassword }));
    Ensure(concurrent.Count(x => x.StatusCode == HttpStatusCode.Redirect) == 1 && concurrent.Count(x => x.StatusCode == HttpStatusCode.OK) == 1, "Concurrent provisioning must save one account and reject the other safely.");
    var anotherPhone = await db.HoiVien.Where(x => x.MaHoiVien == anotherMemberId).Select(x => x.SoDienThoai.Trim()).SingleAsync();
    Ensure(await db.Users.CountAsync(x => x.UserName == anotherPhone || x.UserName == username + "_race_a" || x.UserName == username + "_race_b") == 1, "Rejected concurrent provisioning cannot leave an orphan user.");

    using (var memberHandler = new HttpClientHandler { AllowAutoRedirect = false, CookieContainer = new CookieContainer() })
    using (var memberHttp = new HttpClient(memberHandler) { BaseAddress = http.BaseAddress })
    {
        var memberLogin = await memberHttp.GetStringAsync("/Account/Login");
        var token = WebUtility.HtmlDecode(Regex.Match(Regex.Match(memberLogin, "<input[^>]*name=\"__RequestVerificationToken\"[^>]*>").Value, "value=\"([^\"]+)\"").Groups[1].Value);
        await memberHttp.PostAsync("/Account/Login", new FormUrlEncodedContent(new Dictionary<string, string> { ["__RequestVerificationToken"] = token, ["Pin"] = "000000", ["Role"] = "NhanVien" }));
        Ensure((await memberHttp.GetAsync("/")).StatusCode == HttpStatusCode.Redirect, "A member without a staff PIN must never access the staff dashboard.");
    }

    // Training profiles, plan suggestion and approval belong to the member app, not the staff web.
    foreach (var route in new[] { "/Training/Profiles", $"/Training/EditProfile?memberId={member.MaHoiVien}", $"/Training/Plans?memberId={member.MaHoiVien}", "/Training/Plan/1" })
        Ensure((await http.GetAsync(route)).StatusCode == HttpStatusCode.NotFound, route + " must not be served by the staff web.");
    var exercisesPage = await http.GetStringAsync("/Training/Exercises");
    var suggestFromWeb = await PostAsync("/Training/SuggestPlan", exercisesPage, new() { ["memberId"] = member.MaHoiVien.ToString() });
    // The removed action may answer 400 (antiforgery) or 404 depending on the filter order; either way nothing is created.
    Ensure((int)suggestFromWeb.StatusCode is >= 400 and < 500 && !await db.KeHoachTapLuyen.AnyAsync(x => x.MaHoiVien == member.MaHoiVien), $"Staff web must not create training plans (got {(int)suggestFromWeb.StatusCode}).");

    // Re-authenticate the fixture as ordinary staff; never change a real account.
    db.UserRoles.RemoveRange(db.UserRoles.Where(x => x.UserId == user.Id));
    await db.SaveChangesAsync();
    var staffRole = await db.Roles.SingleAsync(x => x.Name == "NhanVien");
    db.UserRoles.Add(new IdentityUserRole<int> { UserId = user.Id, RoleId = staffRole.Id });
    await db.SaveChangesAsync();
    foreach (Cookie cookie in handler.CookieContainer.GetAllCookies()) cookie.Expired = true;
    login = await http.GetStringAsync("/Account/Login");
    var staffWrongRole = await PostAsync("/Account/Login", login, new() { ["Pin"] = managerPin, ["Role"] = "QuanLy" });
    Ensure(staffWrongRole.StatusCode == HttpStatusCode.OK, "Employee PIN must not sign in through the manager selection.");
    await PostAsync("/Account/Login", login, new() { ["Pin"] = managerPin, ["Role"] = "NhanVien" });
    var staffLanding = await http.GetAsync("/");
    Ensure(staffLanding.StatusCode == HttpStatusCode.Redirect && staffLanding.Headers.Location!.ToString().Contains("/CheckIns"), "Desk staff must land on Check-in, not the manager dashboard.");
    var staffHome = WebUtility.HtmlDecode(await http.GetStringAsync("/CheckIns"));
    var staffNav = Regex.Match(staffHome, "<nav[^>]*class=\"ops-nav\"[^>]*>(.*?)</nav>", RegexOptions.Singleline).Groups[1].Value;
    Ensure(staffNav.Contains("Check-in") && staffNav.Contains("Hội viên") && staffNav.Contains("Đăng ký & gia hạn") && !staffNav.Contains("Sổ thu"), "Staff navigation keeps desk work; pending QR is confirmed from registrations.");
    Ensure(!staffHome.Contains("data-profile-missing"), "Staff with an employee profile must not see the missing-profile warning.");
    foreach (var hidden in new[] { "Tổng quan", "Tài khoản & nhân viên", "Báo cáo", "Gói tập", "Hàng hóa", "Danh mục bài tập", "Thông tin đơn vị" })
        Ensure(!staffNav.Contains(hidden), $"Staff navigation must not show manager destination '{hidden}'.");
    foreach (var route in new[] { "/Home/Snapshot", "/Packages", "/Promotions", "/Freezes", "/Goods", "/WarehouseDocuments", "/Training/Exercises" })
    {
        var denied = await http.GetAsync(route);
        Ensure(denied.StatusCode == HttpStatusCode.Redirect && denied.Headers.Location!.ToString().Contains("AccessDenied"), route + " must be manager-only.");
    }
    var staffSettings = await http.GetAsync("/Organization");
    Ensure(staffSettings.StatusCode == HttpStatusCode.Redirect && staffSettings.Headers.Location!.ToString().Contains("AccessDenied"), "Ordinary staff cannot access operator settings.");
    var staffAccounts = await http.GetAsync("/Accounts");
    Ensure(staffAccounts.StatusCode == HttpStatusCode.Redirect && staffAccounts.Headers.Location!.ToString().Contains("AccessDenied"), "Ordinary staff cannot administer employee accounts.");
    var staffReport = await http.GetAsync("/Reports");
    Ensure(staffReport.StatusCode == HttpStatusCode.Redirect && staffReport.Headers.Location!.ToString().Contains("AccessDenied"), "Ordinary staff cannot view manager reports.");
    var staffWrite = await PostAsync("/Organization/Setup", await http.GetStringAsync("/Registrations/Create"), new() { ["OrganizationName"] = "forbidden" });
    Ensure(staffWrite.StatusCode == HttpStatusCode.Redirect && staffWrite.Headers.Location!.ToString().Contains("AccessDenied"), "Ordinary staff cannot configure operator data.");
    var staffReset = await http.GetAsync($"/MemberAccounts/ResetPassword?memberId={member.MaHoiVien}");
    // Desk staff handle forgot-password requests, so they may open the member reset page.
    Ensure(staffReset.StatusCode == HttpStatusCode.OK, "Desk staff can reset a member app password (B3 forgot-password flow).");
    var staffCancel = await PostAsync($"/Registrations/Cancel/{saved.MaDangKy}", await http.GetStringAsync("/Registrations/Create"), new());
    Ensure(staffCancel.StatusCode == HttpStatusCode.Redirect && staffCancel.Headers.Location!.ToString().Contains("AccessDenied"), "Ordinary staff cannot cancel registrations.");
    var staffDraftCancel = await PostAsync($"/Registrations/Cancel/{staffDraftRegistrationId}", await http.GetStringAsync($"/Registrations/Details/{staffDraftRegistrationId}"), new());
    Ensure(staffDraftCancel.StatusCode == HttpStatusCode.Redirect && !await db.HoiVien.AnyAsync(x => x.MaHoiVien == staffDraft.MemberId), "Desk staff can drop a new customer's unpaid QR request.");
    Ensure((await http.GetAsync("/CheckIns?q=" + Uri.EscapeDataString(member.SoDienThoai))).IsSuccessStatusCode, "Desk staff can use counter check-in.");
    Ensure((await http.GetAsync("/Registrations?status=ChoThanhToan")).IsSuccessStatusCode && (await http.GetAsync($"/Registrations/Details/{saved.MaDangKy}")).IsSuccessStatusCode, "Desk staff can find pending QR registrations to confirm them.");
    var staffPackageCreate = await http.GetAsync("/Packages/Create");
    Ensure(staffPackageCreate.StatusCode == HttpStatusCode.Redirect && staffPackageCreate.Headers.Location!.ToString().Contains("AccessDenied"), "Desk staff cannot create package catalog entries.");
    // Counter sale from the desk: cash deducts stock and records one paid charge; a resent form does not sell twice.
    var saleGoods = new HangHoa { TenHang = marker + " nước", DonViTinh = "chai", GiaBan = 12000, TrangThai = "HoatDong" };
    db.HangHoa.Add(saleGoods);
    var receipt = new PhieuNhapXuatKho { MaNhanVien = employee.MaNhanVien, LoaiPhieu = "Nhap", NgayLap = DateTime.Now, TrangThai = "DaXacNhan" };
    db.PhieuNhapXuatKho.Add(receipt);
    await db.SaveChangesAsync();
    db.ChiTietPhieuKho.Add(new ChiTietPhieuKho { MaPhieu = receipt.MaPhieu, MaHangHoa = saleGoods.MaHangHoa, SoLuong = 5, DonGia = 12000 });
    await db.SaveChangesAsync();
    var salesPage = WebUtility.HtmlDecode(await http.GetStringAsync("/Sales"));
    Ensure(!salesPage.Contains("data-day-pass"), "Day pass is sold from Check-in only, not from the goods counter.");
    Ensure(salesPage.Contains($"data-goods=\"{saleGoods.MaHangHoa}\"") && salesPage.Contains("data-stock=\"5\""), "The sales screen must list goods with their stock.");
    var saleKey = Regex.Match(salesPage, "name=\"RequestKey\" value=\"([^\"]+)\"").Groups[1].Value;
    var saleForm = new Dictionary<string, string> { ["Lines[0].MaHangHoa"] = saleGoods.MaHangHoa.ToString(), ["Lines[0].SoLuong"] = "2", ["PhuongThuc"] = PaymentMethods.Cash, ["RequestKey"] = saleKey };
    var sold = await PostAsync("/Sales/Create", salesPage, new(saleForm));
    var resent = await PostAsync("/Sales/Create", salesPage, new(saleForm));
    var salePayments = await db.ThanhToan.AsNoTracking().Where(x => x.MaYeuCau == "BH-" + saleKey).ToListAsync();
    Ensure(sold.StatusCode == HttpStatusCode.Redirect && resent.StatusCode == HttpStatusCode.Redirect && salePayments.Count == 1
        && salePayments[0].SoTien == 24000 && salePayments[0].TrangThai == PaymentStatuses.Succeeded, "Desk staff can sell for cash exactly once per form.");
    Ensure(WebUtility.HtmlDecode(await http.GetStringAsync("/Sales")).Contains("data-stock=\"3\""), "A cash sale deducts stock at once.");
    // Shift close: the desk sees the cash it took since its last close, counts the drawer, the difference is kept.
    var shiftStartUtc = DateTimeOffset.UtcNow.ToOffset(TimeSpan.FromHours(7)).Date.AddHours(-7);
    var myCash = await db.ThanhToan.AsNoTracking().Where(x => x.MaNhanVien == employee.MaNhanVien && x.TrangThai == PaymentStatuses.Succeeded && x.PhuongThuc == PaymentMethods.Cash && x.NgayThanhToan >= shiftStartUtc).SumAsync(x => (decimal?)x.SoTien) ?? 0m;
    var shiftPage = await http.GetStringAsync("/Shifts");
    Ensure(shiftPage.Contains($"data-cash-total=\"{myCash.ToString("F2", CultureInfo.InvariantCulture)}\""), $"Shift close shows the cash this employee took ({myCash}).");
    var mySaleCash = await db.ThanhToan.AsNoTracking().Where(x => x.MaNhanVien == employee.MaNhanVien && x.MaPhieuKho != null && x.TrangThai == PaymentStatuses.Succeeded && x.PhuongThuc == PaymentMethods.Cash && x.NgayThanhToan >= shiftStartUtc).SumAsync(x => (decimal?)x.SoTien) ?? 0m;
    var sourceCash = Regex.Matches(shiftPage, "data-source=\"(\\w+)\" data-source-count=\"\\d+\" data-source-cash=\"([\\d.]+)\"").ToDictionary(m => m.Groups[1].Value, m => decimal.Parse(m.Groups[2].Value, CultureInfo.InvariantCulture));
    Ensure(sourceCash.Count == 4 && sourceCash["banhang"] == mySaleCash && mySaleCash > 0 && sourceCash.Values.Sum() == myCash,
        $"Shift close splits its cash by source; the goods row matches this employee's sales ({mySaleCash}) and the rows add up to the shift cash ({myCash}).");
    var periodStart = Regex.Match(shiftPage, "name=\"PeriodStart\" value=\"([^\"]+)\"").Groups[1].Value;
    var closed = await PostAsync("/Shifts/Close", shiftPage, new() { ["TienMatThucDem"] = (myCash - 1000m).ToString(CultureInfo.InvariantCulture), ["GhiChu"] = marker, ["PeriodStart"] = periodStart });
    var shiftRow = await db.CaLam.AsNoTracking().Where(x => x.MaNhanVien == employee.MaNhanVien).OrderByDescending(x => x.MaCa).FirstOrDefaultAsync();
    Ensure(closed.StatusCode == HttpStatusCode.Redirect && shiftRow is not null && shiftRow.TienMatHeThong == myCash && shiftRow.ChenhLech == -1000m, "Closing a shift stores system cash, counted cash and the difference.");
    Ensure((await http.GetStringAsync("/Shifts")).Contains("data-cash-total=\"0.00\""), "A new shift starts at zero after closing.");
    var shiftsBefore = await db.CaLam.CountAsync(x => x.MaNhanVien == employee.MaNhanVien);
    var staleClose = await PostAsync("/Shifts/Close", shiftPage, new() { ["TienMatThucDem"] = myCash.ToString(CultureInfo.InvariantCulture), ["PeriodStart"] = periodStart });
    Ensure(staleClose.StatusCode == HttpStatusCode.Redirect && await db.CaLam.CountAsync(x => x.MaNhanVien == employee.MaNhanVien) == shiftsBefore, "Resubmitting an already closed shift (Back, second tab) must not record a second shift.");
    // A forgotten close: money taken after the last close but on an earlier day still belongs to the next shift.
    var lastShift = shiftRow!.MaCa;
    await db.CaLam.Where(x => x.MaCa == lastShift).ExecuteUpdateAsync(s => s.SetProperty(x => x.TuLuc, DateTime.UtcNow.AddDays(-3)).SetProperty(x => x.DenLuc, DateTime.UtcNow.AddDays(-2)));
    db.ThanhToan.Add(new ThanhToan { MaDangKy = saved.MaDangKy, MaNhanVien = employee.MaNhanVien, MaYeuCau = marker + "CARRY", SoTien = 7000m, NgayThanhToan = DateTime.UtcNow.AddDays(-1), PhuongThuc = PaymentMethods.Cash, TrangThai = PaymentStatuses.Succeeded });
    await db.SaveChangesAsync();
    var carriedCash = myCash + 7000m;
    var carriedPage = await http.GetStringAsync("/Shifts");
    Ensure(carriedPage.Contains($"data-cash-total=\"{carriedCash.ToString("F2", CultureInfo.InvariantCulture)}\""), $"The next shift must include money from an unclosed day ({carriedCash}).");
    Ensure(carriedPage.Contains("data-carried-over"), "The shift page warns that it includes money from an earlier day.");
    var carriedStart = Regex.Match(carriedPage, "name=\"PeriodStart\" value=\"([^\"]+)\"").Groups[1].Value;
    var shiftsBeforeNote = await db.CaLam.CountAsync(x => x.MaNhanVien == employee.MaNhanVien);
    await PostAsync("/Shifts/Close", carriedPage, new() { ["TienMatThucDem"] = "0", ["PeriodStart"] = carriedStart });
    Ensure(await db.CaLam.CountAsync(x => x.MaNhanVien == employee.MaNhanVien) == shiftsBeforeNote
        && WebUtility.HtmlDecode(await http.GetStringAsync("/Shifts")).Contains("Nhập lý do chênh lệch"), "A shift with a cash difference cannot be closed without a reason.");
    // Two tabs closing the same shift at the same moment.
    Dictionary<string, string> CloseForm() => new() { ["TienMatThucDem"] = carriedCash.ToString(CultureInfo.InvariantCulture), ["PeriodStart"] = carriedStart };
    await Task.WhenAll(PostAsync("/Shifts/Close", carriedPage, CloseForm()), PostAsync("/Shifts/Close", carriedPage, CloseForm()));
    Ensure(await db.CaLam.CountAsync(x => x.MaNhanVien == employee.MaNhanVien) == shiftsBeforeNote + 1, "Two simultaneous closes of one shift record it once.");
    await db.ThanhToan.Where(x => x.MaYeuCau == marker + "CARRY").ExecuteDeleteAsync();
    // Audit log: money actions are recorded with who did them; only managers read it.
    var myActions = await db.NhatKyThaoTac.AsNoTracking().Where(x => x.MaTaiKhoan == user.Id).Select(x => x.HanhDong).ToListAsync();
    Ensure(myActions.Contains("Bán hàng") && myActions.Contains("Chốt ca") && myActions.Contains("Đăng ký gói") && myActions.Contains("Gia hạn gói"), "Sales and shift closes are written to the audit log: " + string.Join(", ", myActions));
    var staffAudit = await http.GetAsync("/AuditLog");
    Ensure(staffAudit.StatusCode == HttpStatusCode.Redirect && staffAudit.Headers.Location!.ToString().Contains("AccessDenied"), "Only managers read the audit log.");
    Ensure(WebUtility.HtmlDecode(await http.GetStringAsync("/CheckIns")).Contains("Bán hàng"), "Desk navigation must include counter sales.");
    // Walk-in day pass: no profile, attaches to the system member, cash records the entry at once, one per form.
    var walkIn = await db.HoiVien.AsNoTracking().SingleAsync(x => x.LaHeThong);
    var dayPassPackage = await db.GoiTap.AsNoTracking().SingleAsync(x => x.ThoiHanThang == 0 && x.ThoiHanNgay == 1 && x.TrangThai == "HoatDong");
    var deskForDayPass = WebUtility.HtmlDecode(await http.GetStringAsync("/CheckIns"));
    Ensure(deskForDayPass.Contains("data-day-pass") && deskForDayPass.Contains(VndMoneyText(dayPassPackage.GiaTien)), "Check-in must offer the day pass with its price.");
    var dayKey = Regex.Match(deskForDayPass, "name=\"RequestKey\" value=\"([^\"]+)\"").Groups[1].Value;
    var dayForm = new Dictionary<string, string> { ["PhuongThuc"] = PaymentMethods.Cash, ["RequestKey"] = dayKey };
    var dayPass = await PostAsync("/Sales/DayPass", deskForDayPass, new(dayForm));
    var dayPassAgain = await PostAsync("/Sales/DayPass", deskForDayPass, new(dayForm));
    var dayRegs = await db.DangKyGoiTap.AsNoTracking().Where(x => x.MaHoiVien == walkIn.MaHoiVien && x.MaNhanVien == employee.MaNhanVien).ToListAsync();
    Ensure(dayPass.StatusCode == HttpStatusCode.Redirect && dayPassAgain.StatusCode == HttpStatusCode.Redirect && dayRegs.Count == 1, "One day pass per form, attached to the walk-in member.");
    var dayReg = dayRegs[0];
    Ensure(dayReg.MaGoiTap == dayPassPackage.MaGoiTap && dayReg.NgayBatDau == DateTime.Today && dayReg.NgayKetThuc == DateTime.Today && dayReg.TongTien == dayPassPackage.GiaTien, "A day pass is valid today only, at the catalog price.");
    Ensure(await db.ThanhToan.CountAsync(x => x.MaDangKy == dayReg.MaDangKy && x.TrangThai == PaymentStatuses.Succeeded) == 1
        && await db.LichSuCheckIn.CountAsync(x => x.MaDangKy == dayReg.MaDangKy && x.PhuongThuc == CheckInMethods.Manual) == 1, "A cash day pass is paid and records the entry at once.");
    // QR day pass: entry is recorded when the money is confirmed, exactly once.
    var qrDesk = WebUtility.HtmlDecode(await http.GetStringAsync("/CheckIns"));
    var qrKey = Regex.Match(qrDesk, "name=\"RequestKey\" value=\"([^\"]+)\"").Groups[1].Value;
    await PostAsync("/Sales/DayPass", qrDesk, new() { ["PhuongThuc"] = PaymentMethods.Qr, ["RequestKey"] = qrKey });
    var qrReg = await db.DangKyGoiTap.AsNoTracking().Where(x => x.MaHoiVien == walkIn.MaHoiVien && x.MaNhanVien == employee.MaNhanVien && x.MaDangKy != dayReg.MaDangKy).SingleAsync();
    Ensure(!await db.LichSuCheckIn.AnyAsync(x => x.MaDangKy == qrReg.MaDangKy), "A QR day pass waits for the money before recording the entry.");
    var qrPayment = await db.ThanhToan.AsNoTracking().SingleAsync(x => x.MaDangKy == qrReg.MaDangKy);
    var confirmer = new FitGym.Infrastructure.Features.Payments.MembershipPaymentConfirmation(db);
    Ensure((await confirmer.ConfirmAsync(qrPayment.MaThanhToan, employee.MaNhanVien)).Succeeded
        && await db.LichSuCheckIn.CountAsync(x => x.MaDangKy == qrReg.MaDangKy && x.TrangThai == CheckInStatuses.Succeeded) == 1, "Confirming a QR day pass records the entry once.");
    // A day pass is not a membership: it cannot be renewed into one, and the walk-in record cannot be registered or opened.
    var regService = new FitGym.Infrastructure.Features.Registrations.RegistrationService(db);
    Ensure(!(await regService.QuoteRenewalAsync(dayReg.MaDangKy, package.MaGoiTap)).Succeeded, "A day pass must not be renewable into a monthly package.");
    Ensure((await http.GetAsync($"/Members/Details/{walkIn.MaHoiVien}")).StatusCode == HttpStatusCode.NotFound, "The walk-in system record has no member profile page.");
    Ensure((await http.GetAsync("/CheckIns")).Headers.CacheControl?.NoStore == true, "Check-in must not be restored from cache: its day-pass key must be fresh after Back.");
    // Editing the day pass (price) must keep it a day pass.
    var packages = new FitGym.Infrastructure.Features.Packages.PackageService(db);
    var dayPassEdit = await packages.UpdateAsync(new FitGym.Application.Features.Packages.PackageUpdateRequest(dayPassPackage.MaGoiTap, dayPassPackage.TenGoi, 0, dayPassPackage.GiaTien, dayPassPackage.MoTa, dayPassPackage.TrangThai));
    db.ChangeTracker.Clear();
    var dayPassAfter = await db.GoiTap.AsNoTracking().SingleAsync(x => x.MaGoiTap == dayPassPackage.MaGoiTap);
    Ensure(dayPassEdit.Succeeded && dayPassAfter.ThoiHanThang == 0 && dayPassAfter.ThoiHanNgay == 1, "Editing the day pass keeps it a one-day pass.");
    // The walk-in record never shows up as a member.
    Ensure(!(await http.GetStringAsync("/Members?search=" + Uri.EscapeDataString(walkIn.HoTen))).Contains($"/Members/Details/{walkIn.MaHoiVien}\""), "The walk-in system record must not be listed as a member.");
    Ensure(!(await http.GetStringAsync("/CheckIns?q=" + Uri.EscapeDataString(walkIn.HoTen))).Contains($"data-candidate=\"{walkIn.MaHoiVien}\""), "The walk-in system record must not be a check-in candidate.");
    Ensure(!(await http.GetStringAsync("/Registrations/Create")).Contains($"value=\"{dayPassPackage.MaGoiTap}\""), "The day pass is not offered as a membership package.");
    var dayPassPage = await http.GetStringAsync($"/Registrations/Details/{dayReg.MaDangKy}");
    Ensure(!dayPassPage.Contains("data-freeze-form") && !dayPassPage.Contains($"/Registrations/Renew/{dayReg.MaDangKy}") && !dayPassPage.Contains($"/Members/Details/{walkIn.MaHoiVien}\""),
        "A day-pass registration page offers no renew, freeze or member-profile links.");
    var dayPassEntries = await db.LichSuCheckIn.CountAsync(x => x.MaDangKy == dayReg.MaDangKy);
    await PostAsync("/CheckIns/Counter", deskForDayPass, new() { ["registrationId"] = dayReg.MaDangKy.ToString() });
    Ensure(await db.LichSuCheckIn.CountAsync(x => x.MaDangKy == dayReg.MaDangKy) == dayPassEntries, "One day pass lets one guest in: it cannot be reused at the counter.");
    // Staff report a broken machine: one step marks it under maintenance and logs who reported what.
    var machine = new ThietBi { TenThietBi = marker + " máy chạy", PhanLoai = "Cardio", NgayMua = DateTime.Today.AddYears(-1), TrangThai = "HoatDong" };
    db.ThietBi.Add(machine); await db.SaveChangesAsync();
    var machinePage = await http.GetStringAsync($"/Equipment/Details/{machine.MaThietBi}");
    Ensure(machinePage.Contains("data-report-broken"), "Equipment page offers staff a report-broken form.");
    var reported = await PostAsync($"/Equipment/ReportBroken/{machine.MaThietBi}", machinePage, new() { ["moTa"] = "Băng chạy kêu to" });
    db.ChangeTracker.Clear();
    Ensure(reported.StatusCode == HttpStatusCode.Redirect && await db.ThietBi.AnyAsync(x => x.MaThietBi == machine.MaThietBi && x.TrangThai == "DangBaoTri")
        && await db.LichSuBaoTri.AnyAsync(x => x.MaThietBi == machine.MaThietBi && x.MoTa.StartsWith("Báo hỏng") && x.ChiPhi == 0), "Reporting a broken machine marks it under maintenance and records the report.");
    var staffSaleCancel = await PostAsync($"/Sales/Cancel/{salePayments[0].MaPhieuKho}", salesPage, new());
    Ensure(staffSaleCancel.StatusCode == HttpStatusCode.Redirect && staffSaleCancel.Headers.Location!.ToString().Contains("AccessDenied"), "Only managers cancel a sale, as with registrations.");
    Console.WriteLine("approved Web workflow behavioral scenarios: PASS");

    async Task<HttpResponseMessage> PostAsync(string route, string html, Dictionary<string, string> values)
    {
        var input = Regex.Match(html, "<input[^>]*name=\"__RequestVerificationToken\"[^>]*>").Value;
        values["__RequestVerificationToken"] = WebUtility.HtmlDecode(Regex.Match(input, "value=\"([^\"]+)\"").Groups[1].Value);
        return await http.PostAsync(route, new FormUrlEncodedContent(values));
    }
}
finally
{
    if (process is { HasExited: false }) { process.Kill(true); await process.WaitForExitAsync(); }
    await CleanupAsync();
}

async Task CleanupAsync()
{
    db.ChangeTracker.Clear();
    var ids = await db.HoiVien.Where(x => x.HoTen.StartsWith(marker)).Select(x => x.MaHoiVien).ToListAsync();
    var memberAccountIds = await db.HoiVien.Where(x => x.HoTen.StartsWith(marker) && x.MaTaiKhoan != null).Select(x => x.MaTaiKhoan!.Value).ToListAsync();
    var registrations = await db.DangKyGoiTap.Where(x => ids.Contains(x.MaHoiVien)).Select(x => x.MaDangKy).ToListAsync();
    var plans = await db.KeHoachTapLuyen.Where(x => ids.Contains(x.MaHoiVien)).Select(x => x.MaKeHoach).ToListAsync();
    db.BuoiTap.RemoveRange(db.BuoiTap.Where(x => plans.Contains(x.MaKeHoach)));
    db.ChiTietKeHoach.RemoveRange(db.ChiTietKeHoach.Where(x => plans.Contains(x.MaKeHoach)));
    db.KeHoachTapLuyen.RemoveRange(db.KeHoachTapLuyen.Where(x => plans.Contains(x.MaKeHoach)));
    db.HoSoTapLuyen.RemoveRange(db.HoSoTapLuyen.Where(x => ids.Contains(x.MaHoiVien)));
    db.BaiTap.RemoveRange(db.BaiTap.Where(x => x.TenBaiTap.StartsWith(marker)));
    await db.BaoLuu.Where(x => registrations.Contains(x.MaDangKy)).ExecuteDeleteAsync();
    db.LichSuCheckIn.RemoveRange(db.LichSuCheckIn.Where(x => registrations.Contains(x.MaDangKy)));
    db.ThanhToan.RemoveRange(db.ThanhToan.Where(x => x.MaDangKy.HasValue && registrations.Contains(x.MaDangKy.Value)));
    db.DangKyGoiTap.RemoveRange(db.DangKyGoiTap.Where(x => registrations.Contains(x.MaDangKy)));
    db.DongYSinhTracHoc.RemoveRange(db.DongYSinhTracHoc.Where(x => ids.Contains(x.MaHoiVien)));
    db.DuLieuKhuonMat.RemoveRange(db.DuLieuKhuonMat.Where(x => ids.Contains(x.MaHoiVien)));
    db.HoiVien.RemoveRange(db.HoiVien.Where(x => ids.Contains(x.MaHoiVien)));
    // Day passes sold by the test employee, attached to the shared walk-in member.
    var testEmployees = await db.NhanVien.Where(x => x.HoTen == marker).Select(x => x.MaNhanVien).ToListAsync();
    var dayPassRegs = await db.DangKyGoiTap.Where(x => x.MaNhanVien != null && testEmployees.Contains(x.MaNhanVien.Value) && db.HoiVien.Any(m => m.MaHoiVien == x.MaHoiVien && m.LaHeThong)).Select(x => x.MaDangKy).ToListAsync();
    await db.LichSuCheckIn.Where(x => dayPassRegs.Contains(x.MaDangKy)).ExecuteDeleteAsync();
    await db.ThanhToan.Where(x => x.MaDangKy != null && dayPassRegs.Contains(x.MaDangKy.Value)).ExecuteDeleteAsync();
    await db.DangKyGoiTap.Where(x => dayPassRegs.Contains(x.MaDangKy)).ExecuteDeleteAsync();
    var testGoods = await db.HangHoa.Where(x => x.TenHang.StartsWith(marker)).Select(x => x.MaHangHoa).ToListAsync();
    var testDocs = await db.ChiTietPhieuKho.Where(x => testGoods.Contains(x.MaHangHoa)).Select(x => x.MaPhieu).Distinct().ToListAsync();
    await db.ThanhToan.Where(x => x.MaPhieuKho != null && testDocs.Contains(x.MaPhieuKho.Value)).ExecuteDeleteAsync();
    await db.ChiTietPhieuKho.Where(x => testDocs.Contains(x.MaPhieu)).ExecuteDeleteAsync();
    await db.PhieuNhapXuatKho.Where(x => testDocs.Contains(x.MaPhieu)).ExecuteDeleteAsync();
    await db.HangHoa.Where(x => testGoods.Contains(x.MaHangHoa)).ExecuteDeleteAsync();
    await db.KhuyenMai.Where(x => x.TenKhuyenMai.StartsWith(marker)).ExecuteDeleteAsync();
    await db.LichSuBaoTri.Where(x => db.ThietBi.Any(t => t.MaThietBi == x.MaThietBi && t.TenThietBi.StartsWith(marker))).ExecuteDeleteAsync();
    await db.GiaThucPham.Where(x => db.ThucPham.Any(t => t.MaThucPham == x.MaThucPham && t.TenThucPham.StartsWith(marker))).ExecuteDeleteAsync();
    await db.ThucPham.Where(x => x.TenThucPham.StartsWith(marker)).ExecuteDeleteAsync();
    await db.ThietBi.Where(x => x.TenThietBi.StartsWith(marker)).ExecuteDeleteAsync();
    db.GoiTap.RemoveRange(db.GoiTap.Where(x => x.TenGoi.StartsWith(marker)));
    await db.CaLam.Where(x => db.NhanVien.Any(n => n.MaNhanVien == x.MaNhanVien && n.HoTen == marker)).ExecuteDeleteAsync();
    var testStaffIds = await db.NhanSu.Where(x => x.HoTen.StartsWith(marker)).Select(x => x.MaNhanSu).ToListAsync();
    await db.LichPhanCa.Where(x => testStaffIds.Contains(x.MaNhanSu)).ExecuteDeleteAsync();
    await db.NhanSu.Where(x => testStaffIds.Contains(x.MaNhanSu)).ExecuteDeleteAsync();
    await db.NhatKyThaoTac.Where(x => x.TenDangNhap.StartsWith("fitgym_workflow_")).ExecuteDeleteAsync();
    db.NhanVien.RemoveRange(db.NhanVien.Where(x => x.HoTen == marker));
    await db.SaveChangesAsync();
    var users = db.Users.Where(x => x.UserName == username || x.UserName == username + "_member" || x.UserName == username + "_unlinked" || x.UserName == username + "_race_a" || x.UserName == username + "_race_b" || x.UserName == username + "_staff_no_email" || memberAccountIds.Contains(x.Id));
    var userIds = await users.Select(u => u.Id).ToListAsync();
    await db.NhatKyDangNhap.Where(x => x.MaTaiKhoan != null && userIds.Contains(x.MaTaiKhoan.Value)).ExecuteDeleteAsync();
    db.UserRoles.RemoveRange(db.UserRoles.Where(x => userIds.Contains(x.UserId)));
    db.Users.RemoveRange(users); await db.SaveChangesAsync();
}
static string VndMoneyText(decimal amount) => amount.ToString("#,0", CultureInfo.GetCultureInfo("vi-VN")) + " VND";

static void Ensure(bool condition, string message) { if (!condition) throw new Exception(message); }

sealed class ShiftedTime(TimeSpan shift) : TimeProvider
{
    public override DateTimeOffset GetUtcNow() => base.GetUtcNow() + shift;
}
