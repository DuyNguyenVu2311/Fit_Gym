using FitGym.Application.Features.Training;
using FitGym.Application.Models;
using FitGym.Infrastructure.Features.Training;
using FitGym.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;

const string marker = "__FITGYM_TRAINING_TEST__";
var connectionString = Environment.GetEnvironmentVariable("FITGYM_TEST_CONNECTION")
    ?? "Server=.\\SQLEXPRESS;Database=FitGymDev;Trusted_Connection=True;TrustServerCertificate=True;MultipleActiveResultSets=true";
var options = new DbContextOptionsBuilder<FitGymDbContext>().UseSqlServer(connectionString).Options;
await using var db = new FitGymDbContext(options);
await CleanupAsync();

try
{
    var member = new HoiVien
    {
        HoTen = marker + " MEMBER",
        SoDienThoai = "0900000001",
        NgayThamGia = DateTime.Today,
        TrangThai = "HoatDong"
    };
    db.HoiVien.Add(member);
    await db.SaveChangesAsync();
    var service = new TrainingFoundationService(db);

    var invalidDays = await service.UpsertProfileAsync(new TrainingProfileRequest(
        member.MaHoiVien, "Tăng sức mạnh", "Mới bắt đầu", 8, 60, null));
    Ensure(!invalidDays.Succeeded, "More than seven training days must be rejected.");

    var profileResult = await service.UpsertProfileAsync(new TrainingProfileRequest(
        member.MaHoiVien, "Tăng sức mạnh", "Mới bắt đầu", 3, 60, "Đau gối do hội viên tự khai"));
    Ensure(profileResult.Succeeded, "A valid member training profile must be saved.");
    var profile = await service.GetProfileAsync(member.MaHoiVien);
    Ensure(profile is { SoNgayTuan: 3, SoPhutBuoi: 60 }, "Saved profile must be returned exactly.");

    var invalidVideo = await service.CreateExerciseAsync(new ExerciseRequest(
        0, marker + " SQUAT", "Chân", null, "not-a-url", false));
    Ensure(!invalidVideo.Succeeded, "Invalid exercise video URL must be rejected.");

    var exercise = await service.CreateExerciseAsync(new ExerciseRequest(
        0, marker + " SQUAT", "Đùi trước", "Mô tả kiểm thử", "https://example.test/squat", false));
    Ensure(exercise.Succeeded, "A valid exercise must be created.");
    var duplicate = await service.CreateExerciseAsync(new ExerciseRequest(
        0, marker + " SQUAT", "Đùi trước", null, null, false));
    Ensure(!duplicate.Succeeded, "Duplicate exercise names must be rejected.");

    var profileEntity = await db.HoSoTapLuyen.SingleAsync(x => x.MaHoiVien == member.MaHoiVien);
    var library = new[]
    {
        new BaiTap { MaBaiTap = 101, TenBaiTap = "Squat", NhomCoChinh = "Chân" },
        new BaiTap { MaBaiTap = 102, TenBaiTap = "Push-up", NhomCoChinh = "Ngực" },
        new BaiTap { MaBaiTap = 103, TenBaiTap = "Row", NhomCoChinh = "Lưng" }
    };
    var suggestion = PlanSuggestionRules.Build(profileEntity, library);
    Ensure(suggestion.Select(x => x.Weekday).Distinct().Count() == 3, "Three-day profile must create exactly three weekdays.");
    Ensure(suggestion.GroupBy(x => x.Weekday).All(x => x.Count() * 12 <= 60), "Suggested session must fit 60 minutes.");
    Ensure(suggestion.SequenceEqual(PlanSuggestionRules.Build(profileEntity, library)), "Rules must be deterministic.");

    var plans = new PlanSuggestionService(db);
    var monday = DateTime.Today.AddDays(-(((int)DateTime.Today.DayOfWeek + 6) % 7));
    var proposed = await plans.SuggestAsync(member.MaHoiVien, monday, monday.AddDays(27));
    Ensure(proposed.Succeeded, "Plan must be saved as a suggestion.");
    Ensure(await plans.GetCurrentAsync(member.MaHoiVien, monday) is null, "Member must not see unapproved plan.");
    Ensure((await plans.SessionsAsync(member.MaHoiVien, monday, monday.AddDays(27))).Count == 0, "Unapproved plan must have no sessions.");
    Ensure(!(await plans.ApplyAsync(member.MaHoiVien + 999999, proposed.Value!)).Succeeded, "Another member must not apply this plan.");
    Ensure((await plans.ApplyAsync(member.MaHoiVien, proposed.Value!)).Succeeded, "Member must be able to apply own plan.");
    Ensure(!(await plans.ApplyAsync(member.MaHoiVien, proposed.Value!)).Succeeded, "An applied plan must not be applied twice.");
    Ensure(await db.KeHoachTapLuyen.AsNoTracking().AnyAsync(x => x.MaKeHoach == proposed.Value && x.NgayDuyet != null), "Approval time must be persisted for member notifications.");
    var approved = await plans.GetCurrentAsync(member.MaHoiVien, monday);
    Ensure(approved?.Status == PlanStatuses.Active, "Member must see approved plan.");
    var sessions = await plans.SessionsAsync(member.MaHoiVien, monday, monday.AddDays(27));
    Ensure(sessions.Count == 12, "Four weeks with three days must have twelve sessions.");
    Ensure(sessions.All(x => x.DurationMinutes <= 60), "Sessions must not exceed the requested duration.");
    Ensure((await plans.CompleteAsync(member.MaHoiVien, sessions[0].Id)).Succeeded, "First completion must succeed.");
    Ensure((await plans.CompleteAsync(member.MaHoiVien, sessions[0].Id)).Succeeded, "Second completion must be idempotent.");
    Ensure(!(await plans.CompleteAsync(member.MaHoiVien + 999999, sessions[0].Id)).Succeeded, "Other member must not complete this session.");

    var discarded = await plans.SuggestAsync(member.MaHoiVien, monday, monday.AddDays(27));
    var replacement = await plans.SuggestAsync(member.MaHoiVien, monday, monday.AddDays(27));
    Ensure(!await db.KeHoachTapLuyen.AnyAsync(x => x.MaKeHoach == discarded.Value), "A newer suggestion must replace the unapplied one.");
    Ensure((await plans.ApplyAsync(member.MaHoiVien, replacement.Value!)).Succeeded, "Member must be able to switch to a new plan.");
    var switched = await plans.SessionsAsync(member.MaHoiVien, monday, monday.AddDays(27));
    Ensure(switched.Count == 13 && switched.Count(x => x.PlanId == proposed.Value) == 1 && switched.Single(x => x.PlanId == proposed.Value).Status == SessionStatuses.Completed,
        "Switching plans must keep the completed session and drop the old plan's unstarted sessions.");
    Ensure((await plans.GetCurrentAsync(member.MaHoiVien, monday))?.Id == replacement.Value, "The newly applied plan must be current.");

    var legacyGroup = await service.CreateExerciseAsync(new ExerciseRequest(
        0, marker + " LEGACY", "Chân", null, null, false));
    Ensure(!legacyGroup.Succeeded, "Muscle groups outside the fixed list must be rejected.");
    var plank = await service.CreateExerciseAsync(new ExerciseRequest(
        0, marker + " PLANK", "Bụng", null, null, false, LoaiDoLuong: "ThoiGian", CoTa: false));
    Ensure(plank.Succeeded, "A timed bodyweight exercise must be created.");
    Ensure(await db.BaiTap.AnyAsync(x => x.MaBaiTap == plank.Value && x.LoaiDoLuong == "ThoiGian" && !x.CoTa),
        "Measure type and weight flag must be stored.");

    var loggedSession = switched.First(x => x.Status != SessionStatuses.Completed).Id;
    db.ChiTietBuoiTap.Add(new ChiTietBuoiTap { MaBuoiTap = loggedSession, MaBaiTap = exercise.Value!, HiepSo = 1, SoLan = 10, ThoiGianGiay = 30, KhoiLuongKg = 40, ThoiDiem = DateTime.UtcNow });
    Ensure(await Throws(() => db.SaveChangesAsync()), "A set must not store both reps and seconds.");
    db.ChangeTracker.Clear();
    db.ChiTietBuoiTap.Add(new ChiTietBuoiTap { MaBuoiTap = loggedSession, MaBaiTap = exercise.Value!, HiepSo = 1, SoLan = 10, KhoiLuongKg = 40, ThoiDiem = DateTime.UtcNow });
    await db.SaveChangesAsync();
    db.ChiTietBuoiTap.Add(new ChiTietBuoiTap { MaBuoiTap = loggedSession, MaBaiTap = exercise.Value!, HiepSo = 1, SoLan = 8, KhoiLuongKg = 40, ThoiDiem = DateTime.UtcNow });
    Ensure(await Throws(() => db.SaveChangesAsync()), "The same set number must not be stored twice.");
    db.ChangeTracker.Clear();

    Console.WriteLine("training foundation functional scenarios: PASS");
}
finally
{
    await CleanupAsync();
}

async Task CleanupAsync()
{
    var memberIds = await db.HoiVien.Where(x => x.HoTen.StartsWith(marker)).Select(x => x.MaHoiVien).ToListAsync();
    var planIds = await db.KeHoachTapLuyen.Where(x => memberIds.Contains(x.MaHoiVien)).Select(x => x.MaKeHoach).ToListAsync();
    var sessionIds = await db.BuoiTap.Where(x => planIds.Contains(x.MaKeHoach)).Select(x => x.MaBuoiTap).ToListAsync();
    db.ChiTietBuoiTap.RemoveRange(db.ChiTietBuoiTap.Where(x => sessionIds.Contains(x.MaBuoiTap)));
    await db.SaveChangesAsync();
    db.BuoiTap.RemoveRange(db.BuoiTap.Where(x => planIds.Contains(x.MaKeHoach)));
    db.ChiTietKeHoach.RemoveRange(db.ChiTietKeHoach.Where(x => planIds.Contains(x.MaKeHoach)));
    db.KeHoachTapLuyen.RemoveRange(db.KeHoachTapLuyen.Where(x => planIds.Contains(x.MaKeHoach)));
    await db.SaveChangesAsync();
    db.HoSoTapLuyen.RemoveRange(db.HoSoTapLuyen.Where(x => memberIds.Contains(x.MaHoiVien)));
    db.HoiVien.RemoveRange(db.HoiVien.Where(x => memberIds.Contains(x.MaHoiVien)));
    db.BaiTap.RemoveRange(db.BaiTap.Where(x => x.TenBaiTap.StartsWith(marker)));
    await db.SaveChangesAsync();
}

static void Ensure(bool condition, string message)
{
    if (!condition) throw new InvalidOperationException(message);
}

static async Task<bool> Throws(Func<Task> action)
{
    try { await action(); return false; }
    catch (DbUpdateException) { return true; }
}
