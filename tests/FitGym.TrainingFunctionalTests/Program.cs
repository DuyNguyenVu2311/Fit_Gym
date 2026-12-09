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

    var catalog = new[]
    {
        new BaiTap { MaBaiTap = 201, TenBaiTap = "Squat", NhomCoChinh = "Đùi trước", DungCu = "Barbell", LaBaiChinh = true },
        new BaiTap { MaBaiTap = 202, TenBaiTap = "Bench Press", NhomCoChinh = "Ngực", DungCu = "Dumbbell", LaBaiChinh = true },
        new BaiTap { MaBaiTap = 203, TenBaiTap = "Row", NhomCoChinh = "Lưng", DungCu = "Dumbbell", LaBaiChinh = true },
        new BaiTap { MaBaiTap = 204, TenBaiTap = "Lunge", NhomCoChinh = "Mông", DungCu = "Dumbbell" },
        new BaiTap { MaBaiTap = 205, TenBaiTap = "Push-up", NhomCoChinh = "Ngực", CoTa = false },
        new BaiTap { MaBaiTap = 206, TenBaiTap = "Pull-up", NhomCoChinh = "Lưng", DungCu = "PullUpBar", CoTa = false, LaBaiChinh = true },
        new BaiTap { MaBaiTap = 207, TenBaiTap = "Plank", NhomCoChinh = "Bụng", LoaiDoLuong = "ThoiGian", CoTa = false },
        new BaiTap { MaBaiTap = 208, TenBaiTap = "Curl", NhomCoChinh = "Tay trước", DungCu = "Dumbbell" },
        new BaiTap { MaBaiTap = 209, TenBaiTap = "Glute Bridge", NhomCoChinh = "Mông", CoTa = false },
        new BaiTap { MaBaiTap = 210, TenBaiTap = "Fly", NhomCoChinh = "Ngực", DungCu = "Dumbbell" }
    };
    var byId = catalog.ToDictionary(x => x.MaBaiTap);
    var hypertrophy = PlanSuggestionRules.Build(new HoSoTapLuyen { MucTieu = "Tăng cơ", TrinhDo = "Trung bình", SoNgayTuan = 3, SoPhutBuoi = 60 }, catalog);
    Ensure(hypertrophy.GroupBy(x => x.Weekday).Count() == 3 && hypertrophy.GroupBy(x => x.Weekday).All(x => x.Count() == 5),
        "A 60-minute session must hold five exercises.");
    Ensure(hypertrophy.GroupBy(x => x.Weekday).All(day => day.Where(x => byId[x.ExerciseId].LaBaiChinh).Select(x => x.Order).DefaultIfEmpty(0).Max()
        < day.Where(x => !byId[x.ExerciseId].LaBaiChinh).Select(x => x.Order).DefaultIfEmpty(99).Min()), "Main lifts must come before accessories.");
    Ensure(hypertrophy.GroupBy(x => x.Weekday).All(day => day.GroupBy(x => byId[x.ExerciseId].NhomCoChinh).All(g => g.Count() <= 2)),
        "A session must hold at most two exercises per muscle group.");
    Ensure(hypertrophy.Where(x => byId[x.ExerciseId] is { LoaiDoLuong: "SoLan", LaBaiChinh: true }).All(x => x is { Sets: 3, Reps: 8, RestSeconds: 120, Seconds: null })
        && hypertrophy.Where(x => byId[x.ExerciseId] is { LoaiDoLuong: "SoLan", LaBaiChinh: false }).All(x => x is { Sets: 3, Reps: 12, RestSeconds: 75 }),
        "Muscle gain must use 3 x 8 / 120 s on main lifts and 3 x 12 / 75 s on accessories.");
    Ensure(hypertrophy.Where(x => x.ExerciseId == 207).All(x => x.Seconds == 45), "Timed exercises for non-beginners must hold 45 s.");
    Ensure(hypertrophy.SequenceEqual(PlanSuggestionRules.Build(new HoSoTapLuyen { MucTieu = "Tăng cơ", TrinhDo = "Trung bình", SoNgayTuan = 3, SoPhutBuoi = 60 }, catalog)),
        "New rules must stay deterministic.");
    var bodyweight = PlanSuggestionRules.Build(new HoSoTapLuyen { MucTieu = "Giảm mỡ", TrinhDo = "Mới bắt đầu", SoNgayTuan = 2, SoPhutBuoi = 30, DungCu = "" }, catalog);
    Ensure(bodyweight.GroupBy(x => x.Weekday).All(x => x.Count() == 3) && bodyweight.All(x => byId[x.ExerciseId].DungCu is null),
        "A 30-minute bodyweight plan must hold three exercises without equipment.");
    Ensure(bodyweight.Where(x => x.ExerciseId == 207).All(x => x is { Seconds: 30, Sets: 2, RestSeconds: 45 }) && bodyweight.Any(x => x.ExerciseId == 207),
        "A beginner Plank must hold 30 s for one set fewer.");
    var preferred = PlanSuggestionRules.Build(new HoSoTapLuyen { MucTieu = "Duy trì thể lực", TrinhDo = "Nâng cao", SoNgayTuan = 1, SoPhutBuoi = 45, NhomCoUuTien = "Tay trước" }, catalog);
    Ensure(preferred.Count == 4 && preferred.Any(x => x.ExerciseId == 208), "Preferred muscle groups must be included.");

    // Split by days a week (ACSM 2009): total body up to 3 days, upper/lower at 4, push/pull/legs at 6; 7 days keeps one rest day.
    var full = catalog.Concat(new[]
    {
        new BaiTap { MaBaiTap = 211, TenBaiTap = "Shoulder Press", NhomCoChinh = "Vai", DungCu = "Dumbbell", LaBaiChinh = true },
        new BaiTap { MaBaiTap = 212, TenBaiTap = "RDL", NhomCoChinh = "Đùi sau", DungCu = "Barbell", LaBaiChinh = true },
        new BaiTap { MaBaiTap = 213, TenBaiTap = "Pushdown", NhomCoChinh = "Tay sau", DungCu = "Cable" },
        new BaiTap { MaBaiTap = 214, TenBaiTap = "Calf Raise", NhomCoChinh = "Bắp chân", DungCu = "Machine" },
        new BaiTap { MaBaiTap = 215, TenBaiTap = "Leg Press", NhomCoChinh = "Đùi trước", DungCu = "Machine", LaBaiChinh = true }
    }).ToArray();
    var groupOf = full.ToDictionary(x => x.MaBaiTap, x => x.NhomCoChinh);
    string[] upperGroups = ["Ngực", "Lưng", "Vai", "Tay trước", "Tay sau"];
    for (var n = 1; n <= 7; n++)
    {
        var plan = PlanSuggestionRules.Build(new HoSoTapLuyen { MucTieu = "Tăng cơ", TrinhDo = "Trung bình", SoNgayTuan = n, SoPhutBuoi = 90 }, full);
        var weekdays = plan.Select(x => x.Weekday).Distinct().Order().ToArray();
        Ensure(weekdays.Length == Math.Min(n, 6), $"{n} days a week must train on {Math.Min(n, 6)} days.");
        // Same muscle group never on back-to-back days, Sunday to next Monday included (48 h recovery, Garber 2011).
        foreach (var g in plan.GroupBy(x => groupOf[x.ExerciseId]))
        {
            var d = g.Select(x => x.Weekday).Distinct().Order().ToArray();
            Ensure(d.Zip(d.Skip(1).Append(d[0] + 7), (a, b) => b - a).All(gap => d.Length == 1 || gap >= 2), $"{n} days: {g.Key} must rest 48 h between sessions.");
        }
        Ensure(plan.GroupBy(x => x.Weekday).All(day => day.Select(x => x.Order).Order().SequenceEqual(Enumerable.Range(1, day.Count()))), "Order must run 1..n each day.");
    }
    var upperLower = PlanSuggestionRules.Build(new HoSoTapLuyen { MucTieu = "Tăng cơ", TrinhDo = "Trung bình", SoNgayTuan = 4, SoPhutBuoi = 60 }, full);
    Ensure(upperLower.Where(x => x.Weekday is 1 or 4).All(x => upperGroups.Contains(groupOf[x.ExerciseId]))
        && upperLower.Where(x => x.Weekday is 2 or 6).All(x => !upperGroups.Contains(groupOf[x.ExerciseId])), "Four days must alternate upper and lower body.");
    Ensure(upperLower.Where(x => x.Weekday == 1).OrderBy(x => x.Order).Select(x => x.ExerciseId).SequenceEqual(upperLower.Where(x => x.Weekday == 4).OrderBy(x => x.Order).Select(x => x.ExerciseId)) is false,
        "The second upper day must rotate to other exercises.");
    var fullBody = PlanSuggestionRules.Build(new HoSoTapLuyen { MucTieu = "Tăng cơ", TrinhDo = "Mới bắt đầu", SoNgayTuan = 3, SoPhutBuoi = 30 }, full);
    Ensure(fullBody.GroupBy(x => x.Weekday).All(day => day.Select(x => groupOf[x.ExerciseId]).Order().SequenceEqual(new[] { "Lưng", "Ngực", "Đùi trước" }.Order())),
        "A 30-minute total-body day must hold one lower, one push and one pull lift.");
    Ensure(fullBody.All(x => x is { Sets: 2, Reps: 10 }), "Beginners must do one set fewer and at least 10 reps.");
    var advancedPlan = PlanSuggestionRules.Build(new HoSoTapLuyen { MucTieu = "Tăng cơ", TrinhDo = "Nâng cao", SoNgayTuan = 4, SoPhutBuoi = 60 }, full);
    Ensure(advancedPlan.Where(x => full.Single(b => b.MaBaiTap == x.ExerciseId).LaBaiChinh).All(x => x.Sets == 4), "Advanced members must do one more set on main lifts.");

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

    // Swapping two exercises on the same day must pass the unique (MaKeHoach, ThuTrongTuan, ThuTu) index.
    var toEdit = (await plans.GetAsync((await plans.SuggestAsync(member.MaHoiVien, monday, monday.AddDays(27))).Value!))!;
    var day = toEdit.Exercises.GroupBy(x => x.Weekday).First(g => g.Count() >= 2).OrderBy(x => x.Order).Take(2).ToArray();
    var swapped = toEdit.Exercises.Select(x => new PlanExerciseEdit(x.Id, x.ExerciseId, x.Weekday,
        x.Id == day[0].Id ? day[1].Order : x.Id == day[1].Id ? day[0].Order : x.Order, x.Sets, x.Reps, x.RestSeconds, x.Seconds)).ToList();
    Ensure((await plans.EditAsync(toEdit.Id, swapped)).Succeeded, "Swapping the order of two exercises must be saved.");
    var afterSwap = (await plans.GetAsync(toEdit.Id))!.Exercises;
    Ensure(afterSwap.Single(x => x.Id == day[0].Id).Order == day[1].Order && afterSwap.Single(x => x.Id == day[1].Id).Order == day[0].Order,
        "Swapped exercises must keep their new order.");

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

    var log = new WorkoutLogService(db);
    var fresh = switched.Where(x => x.PlanId == replacement.Value && x.Id != loggedSession).OrderBy(x => x.Date).Select(x => x.Id).ToList();
    var (sessionA, sessionB, sessionC) = (fresh[0], fresh[1], fresh[2]);
    // Sessions can only be logged from their day up to 6 days later (UTC+7): put the ones used below inside that window.
    var localToday = SessionWindow.Today;
    async Task SetDate(int id, DateTime date) => await db.BuoiTap.Where(x => x.MaBuoiTap == id).ExecuteUpdateAsync(x => x.SetProperty(b => b.NgayTap, date));
    await SetDate(sessionA, localToday.AddDays(-2));
    await SetDate(sessionB, localToday.AddDays(-1));
    await SetDate(sessionC, localToday);
    await SetDate(sessions[0].Id, localToday.AddDays(-3));
    var (future, old) = (fresh[3], fresh[4]);
    await SetDate(future, localToday.AddDays(1));
    await SetDate(old, localToday.AddDays(-SessionWindow.Days));
    Ensure((await log.SaveSetAsync(member.MaHoiVien, future, new LoggedSet(exercise.Value!, 1, 10, null, 40))).Error == SessionWindow.ClosedMessage,
        "A session in the future must not be logged.");
    Ensure((await log.SaveSetAsync(member.MaHoiVien, old, new LoggedSet(exercise.Value!, 1, 10, null, 40))).Error == SessionWindow.ClosedMessage,
        "A session 7 days old must not be logged.");
    Ensure((await log.FinishAsync(member.MaHoiVien, future, DateTime.UtcNow)).Error == SessionWindow.ClosedMessage &&
           (await plans.CompleteAsync(member.MaHoiVien, future)).Error == SessionWindow.ClosedMessage,
        "A future session must not be finished or marked done.");
    Ensure(!(await log.SaveSetAsync(member.MaHoiVien, sessionB, new LoggedSet(exercise.Value!, 1, 0, null, 40))).Succeeded &&
           !(await log.SaveSetAsync(member.MaHoiVien, sessionB, new LoggedSet(plank.Value!, 1, null, 0, null))).Succeeded,
        "A set of 0 reps or 0 seconds must be rejected.");
    Ensure(!(await log.SaveSetAsync(member.MaHoiVien, sessionB, new LoggedSet(exercise.Value!, 1, 10, null, null))).Succeeded,
        "A weighted exercise must need a weight.");
    Ensure(await log.GetLogAsync(member.MaHoiVien + 999999, sessionA) is null, "Another member must not read this session log.");
    Ensure(!(await log.SaveSetAsync(member.MaHoiVien + 999999, sessionA, new LoggedSet(exercise.Value!, 1, 10, null, 40))).Succeeded,
        "Another member must not log into this session.");
    Ensure((await log.SaveSetAsync(member.MaHoiVien, sessionA, new LoggedSet(exercise.Value!, 1, 10, null, 40))).Succeeded, "A valid set must be saved.");
    Ensure((await log.SaveSetAsync(member.MaHoiVien, sessionA, new LoggedSet(exercise.Value!, 1, 10, null, 40))).Succeeded, "Re-sending a set must succeed.");
    Ensure(await db.ChiTietBuoiTap.CountAsync(x => x.MaBuoiTap == sessionA) == 1, "Re-sending a set must not duplicate it.");
    Ensure((await log.SaveSetAsync(member.MaHoiVien, sessionA, new LoggedSet(exercise.Value!, 2, 8, null, 40))).Succeeded, "Second set must be saved.");
    Ensure(!(await log.SaveSetAsync(member.MaHoiVien, sessionA, new LoggedSet(plank.Value!, 1, 10, null, null))).Succeeded, "A timed exercise must reject reps.");
    Ensure(!(await log.SaveSetAsync(member.MaHoiVien, sessionA, new LoggedSet(exercise.Value!, 3, null, 30, 40))).Succeeded, "A reps exercise must reject seconds.");
    Ensure((await log.SaveSetAsync(member.MaHoiVien, sessionA, new LoggedSet(plank.Value!, 1, null, 45, null))).Succeeded, "A timed set must be saved.");
    var emptyFinish = await log.FinishAsync(member.MaHoiVien, sessionB, DateTime.UtcNow.AddMinutes(-20));
    Ensure(!emptyFinish.Succeeded && emptyFinish.Error == "Chưa ghi hiệp nào.", "Finishing without sets must be rejected.");
    var summary = await log.FinishAsync(member.MaHoiVien, sessionA, DateTime.UtcNow.AddMinutes(-30));
    Ensure(summary.Succeeded && summary.Value!.Sets == 3 && summary.Value.VolumeKg == 720 && summary.Value.Minutes == 30 && summary.Value.NewRecords.Count == 0,
        "Summary must count sets, volume 720 kg, 30 minutes and no record at an equal weight.");
    Ensure(await db.BuoiTap.AnyAsync(x => x.MaBuoiTap == sessionA && x.TrangThai == SessionStatuses.Completed && x.ThoiLuongPhut == 30), "Finishing must complete the session.");
    var again = await log.FinishAsync(member.MaHoiVien, sessionA, DateTime.UtcNow);
    Ensure(!again.Succeeded && await db.BuoiTap.AnyAsync(x => x.MaBuoiTap == sessionA && x.ThoiLuongPhut == 30),
        "Finishing a completed session again must be rejected and keep its duration.");
    Ensure((await plans.SessionsAsync(member.MaHoiVien, localToday.AddDays(-2), localToday.AddDays(-2))).Single(x => x.Id == sessionA).LoggedSets == 3,
        "The session list must count the logged sets.");
    Ensure((await log.SaveSetAsync(member.MaHoiVien, sessionC, new LoggedSet(exercise.Value!, 1, 5, null, 50))).Succeeded, "Heavier set must be saved.");
    // The first set was saved 25 minutes ago and the page reopened just now: the duration starts at the first set.
    await db.ChiTietBuoiTap.Where(x => x.MaBuoiTap == sessionC).ExecuteUpdateAsync(x => x.SetProperty(c => c.ThoiDiem, DateTime.UtcNow.AddMinutes(-25)));
    var record = await log.FinishAsync(member.MaHoiVien, sessionC, DateTime.UtcNow);
    Ensure(record.Succeeded && record.Value!.Minutes == 25, "The duration must start at the first saved set when the page was reopened.");
    Ensure(record.Value!.NewRecords.Contains(marker + " SQUAT"), "A higher estimated 1RM (50 kg x 5 = 58.3 over 40 kg x 10 = 53.3) must be reported as a new record.");
    var sessionLog = await log.GetLogAsync(member.MaHoiVien, sessionC);
    var squatLog = sessionLog!.Exercises.Single(x => x.ExerciseId == exercise.Value);
    Ensure(squatLog.Sets.Count == 1 && squatLog.Previous.Count == 2 && squatLog.Previous[0].WeightKg == 40,
        "The log must show this session's sets and the most recent earlier session's sets.");
    var endedPlanSession = sessions[0].Id;
    Ensure((await log.SaveSetAsync(member.MaHoiVien, endedPlanSession, new LoggedSet(exercise.Value!, 2, 6, null, 30))).Succeeded,
        "A session of an ended plan may still be logged by its owner.");
    Ensure(await db.KeHoachTapLuyen.AnyAsync(x => x.MaKeHoach == proposed.Value && x.TrangThai == PlanStatuses.Ended), "Logging must not reopen an ended plan.");

    var analysis = new AnalysisInput(exercise.Value!, 5, 0.86m, "Xuống chưa đủ sâu ở lần 4.", "mediapipe-pose-lite + luat-1.0");
    var notAi = await log.SaveAnalysisAsync(member.MaHoiVien, sessionC, analysis);
    Ensure(!notAi.Succeeded && notAi.Error == "Bài này chưa hỗ trợ phân tích AI.", "An exercise without AI support must be rejected.");
    await db.BaiTap.Where(x => x.MaBaiTap == exercise.Value).ExecuteUpdateAsync(x => x.SetProperty(b => b.HoTroAI, true));
    Ensure((await log.GetLogAsync(member.MaHoiVien, sessionC))!.Exercises.Single(x => x.ExerciseId == exercise.Value).SupportsAi,
        "The session log must mark exercises with AI support.");
    var stored = await log.SaveAnalysisAsync(member.MaHoiVien, sessionC, analysis);
    Ensure(stored.Succeeded && await db.KetQuaPhanTichAI.AnyAsync(x => x.MaPhanTich == stored.Value && x.MaBuoiTap == sessionC
        && x.SoLanDemDuoc == 5 && x.DoTinCay == 0.86m && x.PhienBanMoHinh == "mediapipe-pose-lite + luat-1.0"), "A valid analysis must be stored.");
    Ensure((await log.SaveAnalysisAsync(member.MaHoiVien + 999999, sessionC, analysis)).Error == "Không tìm thấy buổi tập.",
        "Another member must not store an analysis on this session.");
    Ensure(!(await log.SaveAnalysisAsync(member.MaHoiVien, sessionC, analysis with { Confidence = 1.2m })).Succeeded &&
           !(await log.SaveAnalysisAsync(member.MaHoiVien, sessionC, analysis with { Reps = -1 })).Succeeded &&
           !(await log.SaveAnalysisAsync(member.MaHoiVien, sessionC, analysis with { ModelVersion = " " })).Succeeded,
        "Confidence outside 0..1, negative reps or a missing model version must be rejected.");
    var inSession = (await log.GetLogAsync(member.MaHoiVien, sessionC))!.Exercises.Select(x => x.ExerciseId).ToList();
    var outside = await db.BaiTap.Where(x => !inSession.Contains(x.MaBaiTap)).Select(x => x.MaBaiTap).FirstAsync();
    Ensure((await log.SaveAnalysisAsync(member.MaHoiVien, sessionC, analysis with { ExerciseId = outside })).Error == "Bài tập không thuộc buổi tập này.",
        "An exercise outside the session must be rejected.");

    // Progress (wave 2D). Logged so far: loggedSession 40x10 (unique-index test), A 40x10 + 40x8 + Plank 45 s, C 50x5, ended plan 30x6.
    var progress = await log.SummaryAsync(member.MaHoiVien, monday.AddDays(60), 12);
    Ensure(progress.Weeks.Count == 12 && progress.Weeks.Sum(x => x.VolumeKg) == 1550m,
        "Weekly volume must sum kg x reps of every logged set (400 + 400 + 320 + 250 + 180).");
    Ensure(progress.Weeks.Sum(x => x.Sessions) >= 2, "Completed sessions must be counted per week.");
    Ensure(progress.Weeks.Sum(x => x.Seconds) == 45 && progress.Weeks.Sum(x => x.Reps) == 0,
        "Weeks must total the seconds of timed sets and the reps of sets without weight (only weighted reps here).");
    Ensure(progress.Records.Single(x => x.ExerciseId == exercise.Value) is { BestWeightKg: 50m, BestReps: 5, Estimated1RmKg: 58.3m } &&
           progress.Records.Single(x => x.ExerciseId == plank.Value) is { BestSeconds: 45, Estimated1RmKg: null },
        "Records must hold the set with the highest estimated 1RM (50x5 = 58.3 beats 40x10 = 53.3), or the longest hold.");
    Ensure(progress.Records.Select(x => x.Date).SequenceEqual(progress.Records.Select(x => x.Date).OrderByDescending(x => x)),
        "Records must list the newest first.");
    Ensure(WorkoutLogService.Estimated1Rm(37.5m, 10) == 50m && WorkoutLogService.Estimated1Rm(40m, 1) == 41.3m &&
           WorkoutLogService.Estimated1Rm(40m, 11) is null && WorkoutLogService.Estimated1Rm(null, 5) is null && WorkoutLogService.Estimated1Rm(0m, 5) is null,
        "Epley 1RM: 37.5 kg x 10 (50) must rank above 40 kg x 1 (41.3); no estimate past 10 reps or without weight.");
    var history = await log.HistoryAsync(member.MaHoiVien, exercise.Value!);
    Ensure(history.Count == 4 && history.Select(x => x.Date).SequenceEqual(history.Select(x => x.Date).OrderBy(x => x)) &&
           history.Any(x => x.BestWeightKg == 50m && x.VolumeKg == 250m) && history.Any(x => x.Sets == 2 && x.VolumeKg == 720m),
        "History must list each session's best weight and volume in date order.");
    Ensure((await log.HistoryAsync(member.MaHoiVien + 999999, exercise.Value!)).Count == 0, "Another member must not see this history.");
    var muscles = await log.MuscleActivityAsync(member.MaHoiVien, DateTime.UtcNow, 7);
    Ensure(muscles.Count == MuscleGroups.All.Length && muscles.Single(x => x.Group == "Đùi trước") is { Sets: 5, State: "VuaTap" } &&
           muscles.Single(x => x.Group == "Bụng") is { Sets: 1, State: "VuaTap" } && muscles.Single(x => x.Group == "Ngực") is { Sets: 0, State: "ChuaTap", LastTrainedUtc: null },
        "Muscle activity must count recent sets per group, mark groups trained within 48 hours and never-trained groups as ChuaTap.");
    Ensure(muscles.Single(x => x.Group == "Mông").State == "ChuaTap", "Without a guide the squat only works its NhomCoChinh.");
    await db.BaiTap.Where(x => x.MaBaiTap == exercise.Value).ExecuteUpdateAsync(x => x.SetProperty(b => b.HuongDan,
        """{"primary":["quadriceps","gluteusMaximus"],"secondary":["hamstrings","erectorSpinae","unknownMuscle"]}"""));
    var guided = await log.MuscleActivityAsync(member.MaHoiVien, DateTime.UtcNow, 7);
    Ensure(guided.Single(x => x.Group == "Mông") is { Sets: 5, State: "VuaTap", SecondaryOnly: false } &&
           guided.Single(x => x.Group == "Đùi sau") is { Sets: 5, State: "VuaTap", SecondaryOnly: true } &&
           guided.Single(x => x.Group == "Lưng") is { State: "VuaTap", SecondaryOnly: true } &&
           guided.Single(x => x.Group == "Ngực").State == "ChuaTap",
        "With a guide the squat must mark its primary and secondary groups; unknown muscle keys are ignored.");
    await db.BaiTap.Where(x => x.MaBaiTap == exercise.Value).ExecuteUpdateAsync(x => x.SetProperty(b => b.HuongDan, "not json"));
    Ensure((await log.MuscleActivityAsync(member.MaHoiVien, DateTime.UtcNow, 7)).Single(x => x.Group == "Mông").State == "ChuaTap",
        "A broken guide must fall back to NhomCoChinh instead of failing.");
    await db.BaiTap.Where(x => x.MaBaiTap == exercise.Value).ExecuteUpdateAsync(x => x.SetProperty(b => b.HuongDan, (string?)null));
    Ensure((await log.MuscleActivityAsync(member.MaHoiVien, DateTime.UtcNow.AddHours(60), 7)).Single(x => x.Group == "Đùi trước").State == "DangHoiPhuc" &&
           (await log.MuscleActivityAsync(member.MaHoiVien, DateTime.UtcNow.AddHours(100), 7)).Single(x => x.Group == "Đùi trước").State == "SanSang",
        "Recovery must move from 48-96 hours to ready after 96 hours.");

    // Onboarding (wave 2E).
    Ensure(Tdee.Estimate("Nam", 28, 170, 68, 3) == 2492 && Tdee.Estimate("Nữ", 28, 170, 68, 3) == 2234 &&
           Tdee.Estimate("Nam", 28, 170, 68, 7) == 2773 && Tdee.Estimate("Khác", 28, 170, 68, 3) is null &&
           Tdee.Estimate("Nam", null, 170, 68, 3) is null, "TDEE must follow Mifflin-St Jeor times the activity factor.");
    var newbie = new HoiVien { HoTen = marker + " NEWBIE", SoDienThoai = "0900000003", NgayThamGia = DateTime.Today, TrangThai = "HoatDong" };
    db.HoiVien.Add(newbie);
    await db.SaveChangesAsync();
    var onboarding = new OnboardingService(db, service);
    var today = DateTime.Today;
    var blank = await onboarding.GetAsync(newbie.MaHoiVien, today);
    Ensure(blank is { HasProfile: false, Tdee: null } && blank.Missing.Contains("goal") && blank.Missing.Contains("height"),
        "A member without a profile must see every required answer as missing.");
    var partial = await onboarding.SaveAsync(newbie.MaHoiVien, new OnboardingUpdate(Gender: "Nam"), today);
    Ensure(!partial.Succeeded && partial.Error == "Cần trả lời mục tiêu, kinh nghiệm và lịch tập.", "A first save must include the core plan answers.");
    var complete = new OnboardingUpdate("Nam", today.Year - 28, 170, 68, "Trung bình", "PhongGym", ["Dumbbell", "Barbell"], "Tăng cơ",
        ["Ngực", "Đùi trước"], 3, 60, "Đau gối", 72);
    Ensure((await onboarding.SaveAsync(newbie.MaHoiVien, complete, today)).Succeeded, "A complete questionnaire must be saved.");
    var saved = await onboarding.GetAsync(newbie.MaHoiVien, today);
    Ensure(saved is { HasProfile: true, Gender: "Nam", HeightCm: 170, WeightKg: 68, Place: "PhongGym", Goal: "Tăng cơ", DaysPerWeek: 3, TargetWeightKg: 72, Tdee: 2492 } &&
           saved.BirthYear == today.Year - 28 && saved.Missing.Count == 0 && saved.Equipment!.SequenceEqual(["Dumbbell", "Barbell"]) &&
           saved.FocusGroups.SequenceEqual(["Ngực", "Đùi trước"]) && saved.Conditions == "Đau gối", "Saved answers must be returned exactly.");
    Ensure(await db.HoiVien.AnyAsync(x => x.MaHoiVien == newbie.MaHoiVien && x.GioiTinh == "Nam" && x.NgaySinh!.Value.Year == today.Year - 28),
        "Gender and birth year must be stored on the member.");
    Ensure((await onboarding.SaveAsync(newbie.MaHoiVien, new OnboardingUpdate(WeightKg: 70, Equipment: [], Conditions: ""), today)).Succeeded,
        "A partial edit must be accepted once the profile exists.");
    var edited = await onboarding.GetAsync(newbie.MaHoiVien, today);
    Ensure(edited is { WeightKg: 70, HeightCm: 170, Goal: "Tăng cơ", Conditions: null } && edited.Equipment!.Count == 0 &&
           await db.ChiSoCoThe.CountAsync(x => x.MaHoiVien == newbie.MaHoiVien) == 1 &&
           await db.HoSoTapLuyen.AnyAsync(x => x.MaHoiVien == newbie.MaHoiVien && x.DungCu == ""),
        "A partial edit must keep other answers, update today's body metric and store bodyweight-only as an empty list.");
    foreach (var bad in new[]
    {
        new OnboardingUpdate(Gender: "X"), new OnboardingUpdate(BirthYear: today.Year - 10), new OnboardingUpdate(HeightCm: 300),
        new OnboardingUpdate(Place: "Cafe"), new OnboardingUpdate(Equipment: ["Rope"]), new OnboardingUpdate(FocusGroups: ["Chân"]),
        new OnboardingUpdate(FocusGroups: ["Ngực", "Lưng", "Vai", "Bụng"]), new OnboardingUpdate(Goal: "Tăng sức mạnh"),
        new OnboardingUpdate(Level: "Chuyên gia"), new OnboardingUpdate(TargetWeightKg: 10)
    })
        Ensure(!(await onboarding.SaveAsync(newbie.MaHoiVien, bad, today)).Succeeded, $"Invalid onboarding answer must be rejected: {bad}.");
    Ensure((await onboarding.AddMetricAsync(newbie.MaHoiVien, 170, 69, today.AddDays(1))).Succeeded &&
           !(await onboarding.AddMetricAsync(newbie.MaHoiVien, 170, 400, today)).Succeeded, "Body metrics must be validated and stored per day.");
    var metrics = await onboarding.ListMetricsAsync(newbie.MaHoiVien);
    Ensure(metrics.Count == 2 && metrics[0].WeightKg == 70 && metrics[1].WeightKg == 69, "Body metrics must be listed oldest first.");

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
    db.KetQuaPhanTichAI.RemoveRange(db.KetQuaPhanTichAI.Where(x => sessionIds.Contains(x.MaBuoiTap)));
    await db.SaveChangesAsync();
    db.BuoiTap.RemoveRange(db.BuoiTap.Where(x => planIds.Contains(x.MaKeHoach)));
    db.ChiTietKeHoach.RemoveRange(db.ChiTietKeHoach.Where(x => planIds.Contains(x.MaKeHoach)));
    db.KeHoachTapLuyen.RemoveRange(db.KeHoachTapLuyen.Where(x => planIds.Contains(x.MaKeHoach)));
    await db.SaveChangesAsync();
    db.ChiSoCoThe.RemoveRange(db.ChiSoCoThe.Where(x => memberIds.Contains(x.MaHoiVien)));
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
