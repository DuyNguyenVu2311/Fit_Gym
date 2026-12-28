using FitGym.Application.Features.Training;
using FitGym.Application.Features.Freezes;
using FitGym.Application.Models;
using FitGym.Infrastructure.Features.Freezes;
using FitGym.Infrastructure.Features.Training;
using FitGym.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;
using FitGym.Application.Features.Nutrition;
using FitGym.Infrastructure.Features.Nutrition;

const string marker = "__FITGYM_TRAINING_TEST__";
var connectionString = Environment.GetEnvironmentVariable("FITGYM_TEST_CONNECTION")
    ?? throw new InvalidOperationException("FITGYM_TEST_CONNECTION is required: point it at a restored copy, never at FitGymDev.");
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
        member.MaHoiVien, "Tăng cơ", "Mới bắt đầu", 8, 60, null));
    Ensure(!invalidDays.Succeeded, "More than seven training days must be rejected.");

    var profileResult = await service.UpsertProfileAsync(new TrainingProfileRequest(
        member.MaHoiVien, "Tăng sức mạnh", "Mới bắt đầu", 3, 60, null));
    Ensure(!profileResult.Succeeded, "A goal outside MUC_TIEU_TAP must be rejected.");
    profileResult = await service.UpsertProfileAsync(new TrainingProfileRequest(
        member.MaHoiVien, "Tăng cơ", "Mới bắt đầu", 3, 60, "Đau gối do hội viên tự khai"));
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

    // Rules and schedule templates are read from SQL (MUC_TIEU_TAP, MAU_LICH_TAP, MAU_BAI_TAP), as the service does.
    var goalRules = await db.MucTieuTap.AsNoTracking().ToDictionaryAsync(x => x.TenMucTieu);
    Ensure(goalRules.Keys.Order().SequenceEqual(new[] { "Duy trì sức khỏe", "Giảm mỡ", "Tăng cơ" }.Order()), "There must be exactly three goals.");
    var catalogRows = await db.BaiTap.AsNoTracking().Where(x => !x.TenBaiTap.StartsWith(marker)).ToListAsync();
    var byId = catalogRows.ToDictionary(x => x.MaBaiTap);
    var templates = new Dictionary<int, List<MauBaiTap>>();
    for (var n = 1; n <= 6; n++)
    {
        var days = n;
        templates[n] = await (from r in db.MauBaiTap.AsNoTracking() join m in db.MauLichTap.AsNoTracking() on r.MaMau equals m.MaMau
                              where m.SoBuoiTuan == days select r).ToListAsync();
    }
    static string[] Codes(string? list) => (list ?? "").Split(',', StringSplitOptions.RemoveEmptyEntries);
    PlanDraft Plan(string goal, int days, int minutes, int block = 0, string? gear = null, string? focus = null) => PlanSuggestionRules.Build(
        new HoSoTapLuyen { MucTieu = goal, TrinhDo = "Trung bình", SoNgayTuan = days, SoPhutBuoi = minutes, DaKhaiBaoDungCu = gear is not null,
            DungCu = Codes(gear).Select(x => new HoSoDungCu { MaDungCu = x }).ToList(), NhomCoUuTien = Codes(focus).Select(x => new HoSoNhomCoUuTien { NhomCo = x }).ToList() },
        goalRules[goal], templates[Math.Min(days, PlanRuleSettings.MaxDays)], catalogRows, block);
    bool Main(PlanExerciseEdit x) => byId[x.ExerciseId].LaBaiChinh;
    bool Fits(PlanDraft p, int minutes) => p.Exercises.GroupBy(x => x.Weekday).All(d => PlanRuleSettings.SessionMinutes(p.CardioMinutes, d) <= minutes);

    // Weekdays per days a week (user's schedules: 6 = PPL x2, 5 = PPL + Upper/Lower, 4 = Upper/Lower x2, 3 = PPL, 1-2 = total body).
    var expectedDays = new Dictionary<int, int[]> { [1] = [3], [2] = [1, 4], [3] = [1, 3, 5], [4] = [1, 2, 4, 5], [5] = [1, 2, 3, 5, 6], [6] = [1, 2, 3, 4, 5, 6], [7] = [1, 2, 3, 4, 5, 6] };
    foreach (var (n, want) in expectedDays)
    {
        var plan = Plan("Tăng cơ", n, 90);
        Ensure(plan.Exercises.Select(x => x.Weekday).Distinct().Order().SequenceEqual(want), $"{n} days a week must train on {string.Join(",", want)}.");
        // Same muscle group never on back-to-back days, Sunday to next Monday included (48 h recovery, Garber 2011).
        foreach (var g in plan.Exercises.GroupBy(x => byId[x.ExerciseId].NhomCoChinh))
        {
            var d = g.Select(x => x.Weekday).Distinct().Order().ToArray();
            Ensure(d.Zip(d.Skip(1).Append(d[0] + 7), (a, b) => b - a).All(gap => d.Length == 1 || gap >= 2), $"{n} days: {g.Key} must rest 48 h between sessions.");
        }
        Ensure(plan.Exercises.GroupBy(x => x.Weekday).All(day => day.Select(x => x.Order).Order().SequenceEqual(Enumerable.Range(1, day.Count()))), "Order must run 1..n each day.");
        Ensure(plan.Exercises.GroupBy(x => x.Weekday).All(day => day.Select(x => x.ExerciseId).Distinct().Count() == day.Count()), "A day must not repeat an exercise.");
        Ensure(plan.Exercises.GroupBy(x => x.Weekday).All(day => day.Where(Main).Select(x => x.Order).DefaultIfEmpty(0).Max()
            < day.Where(x => !Main(x)).Select(x => x.Order).DefaultIfEmpty(99).Min()), "Compound lifts must come before isolation lifts.");
    }

    // Muscle gain (user rule): Compound 6-8 reps / 120 s, Isolation 10-12 reps / 60 s; 3 sets, 2 when time is short.
    var gain45 = Plan("Tăng cơ", 3, 45);
    Ensure(gain45.CardioMinutes == 0 && gain45.Exercises.All(x => x.Sets == 2), "3 x 45 min muscle gain must use 2 sets and no cardio.");
    Ensure(gain45.Exercises.Where(Main).All(x => x is { Reps: 6, RepsMax: 8, RestSeconds: 120 })
        && gain45.Exercises.Where(x => !Main(x)).All(x => x is { Reps: 10, RepsMax: 12, RestSeconds: 60 }), "Muscle gain reps must be 6-8 Compound and 10-12 Isolation.");
    Ensure(gain45.Exercises.GroupBy(x => x.Weekday).All(d => d.Count() >= 5) && Fits(gain45, 45), "3 x 45 min must keep at least five exercises and fit 45 minutes.");
    var gain90 = Plan("Tăng cơ", 6, 90);
    Ensure(gain90.Exercises.All(x => x.Sets == 3) && Fits(gain90, 90), "6 x 90 min muscle gain must use 3 sets.");
    var gain30 = Plan("Tăng cơ", 3, 30);
    Ensure(Fits(gain30, 30) && gain30.Exercises.Count < gain45.Exercises.Count && gain30.Exercises.Count(Main) == gain45.Exercises.Count(Main),
        "A shorter session must drop Isolation lifts before Compound lifts.");
    Ensure(Plan("Giảm mỡ", 3, 400).CardioMinutes <= 120, "Cardio must stay within the 0..120 minute CHECK for long sessions.");
    var crunchId = catalogRows.Single(x => x.TenBaiTap == "Cable Crunch").MaBaiTap;
    Ensure(!gain30.Exercises.Any(x => x.Weekday == 1 && x.ExerciseId == crunchId) && Plan("Tăng cơ", 3, 30, focus: "Bụng").Exercises.Any(x => x.Weekday == 1 && x.ExerciseId == crunchId),
        "A preferred muscle group must keep its lift when time is short.");

    // Fat loss (WHO 2020, ACSM 2009): fewer exercises, more reps, cardio in every session.
    var loss45 = Plan("Giảm mỡ", 3, 45);
    Ensure(loss45.CardioMinutes == 20 && loss45.Exercises.All(x => x is { Reps: 12, RepsMax: 15 }) && Fits(loss45, 45), "3 x 45 min fat loss must hold 20 min cardio and 12-15 reps.");
    Ensure(loss45.Exercises.GroupBy(x => x.Weekday).All(d => d.Count() <= goalRules["Giảm mỡ"].SoBaiToiDa) && loss45.Exercises.Count < gain45.Exercises.Count,
        "Fat loss must hold fewer exercises than muscle gain.");
    var keep45 = Plan("Duy trì sức khỏe", 3, 45);
    Ensure(keep45.CardioMinutes == 15 && keep45.Exercises.All(x => x is { Sets: 2, Reps: 8, RepsMax: 12 }) && Fits(keep45, 45), "Health maintenance must use 2 sets of 8-12 and 15 min cardio.");
    var loss15 = Plan("Giảm mỡ", 2, 15);
    Ensure(loss15.Exercises.Count > 0 && Fits(loss15, 15), "A 15-minute session must still hold one exercise and fit.");

    // Every 4-week plan rotates to other exercises of the same group and kind (block = plans already applied).
    var next = Plan("Tăng cơ", 3, 45, block: 1);
    Ensure(!next.Exercises.Select(x => x.ExerciseId).SequenceEqual(gain45.Exercises.Select(x => x.ExerciseId)), "The next plan must change exercises.");
    Ensure(next.Exercises.Zip(gain45.Exercises).All(p => byId[p.First.ExerciseId].NhomCoChinh == byId[p.Second.ExerciseId].NhomCoChinh && Main(p.First) == Main(p.Second)),
        "A rotated exercise must keep its muscle group and kind.");
    Ensure(Plan("Tăng cơ", 3, 45).Exercises.SequenceEqual(gain45.Exercises), "Rules must be deterministic.");
    var bodyweight = Plan("Giảm mỡ", 3, 45, gear: "");
    Ensure(bodyweight.Exercises.Count > 0 && bodyweight.Exercises.All(x => byId[x.ExerciseId].DungCu is null), "A bodyweight-only plan must use only exercises without equipment.");

    var plans = new PlanSuggestionService(db);
    var monday = DateTime.Today.AddDays(-(((int)DateTime.Today.DayOfWeek + 6) % 7));
    var proposed = await plans.SuggestAsync(member.MaHoiVien, monday, monday.AddDays(27));
    Ensure(proposed.Succeeded, "Plan must be saved as a suggestion.");
    var proposedPlan = (await plans.GetAsync(proposed.Value!))!;
    Ensure(proposedPlan.Title == "Kế hoạch Tăng cơ · Push/Pull/Legs 3 buổi" && proposedPlan.CardioMinutes == 0
        && proposedPlan.Exercises.All(x => x.RepsMax >= x.Reps), "The plan must take its name from the template and store the rep range.");
    Ensure(proposedPlan.Exercises.Where(x => x.Weekday == 1).All(x => x.DayName == "Push") && proposedPlan.Exercises.Where(x => x.Weekday == 3).All(x => x.DayName == "Pull")
        && proposedPlan.Exercises.Where(x => x.Weekday == 5).All(x => x.DayName == "Legs"), "Each day must carry the session name of its schedule template (MAU_BUOI_TAP).");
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
    Ensure(!toEdit.Exercises.Select(x => x.ExerciseId).SequenceEqual(proposedPlan.Exercises.Select(x => x.ExerciseId)),
        "The plan after an applied one must rotate exercises.");
    var day = toEdit.Exercises.GroupBy(x => x.Weekday).First(g => g.Count() >= 2).OrderBy(x => x.Order).Take(2).ToArray();
    var swapped = toEdit.Exercises.Select(x => new PlanExerciseEdit(x.Id, x.ExerciseId, x.Weekday,
        x.Id == day[0].Id ? day[1].Order : x.Id == day[1].Id ? day[0].Order : x.Order, x.Sets, x.Reps, x.RepsMax, x.RestSeconds)).ToList();
    Ensure(!(await plans.EditAsync(toEdit.Id, swapped.Select(x => x with { RepsMax = x.Reps - 1 }).ToList())).Succeeded, "A rep maximum below the minimum must be rejected.");
    Ensure(!(await plans.EditAsync(toEdit.Id, swapped.Select(x => x with { Sets = 6, RestSeconds = 300 }).ToList())).Succeeded, "An edit that overruns the session time must be rejected.");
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
    var crunch = await service.CreateExerciseAsync(new ExerciseRequest(
        0, marker + " CRUNCH", "Bụng", null, null, false, CoTa: false));
    Ensure(crunch.Succeeded, "A bodyweight exercise must be created.");
    Ensure(await db.BaiTap.AnyAsync(x => x.MaBaiTap == crunch.Value && !x.CoTa), "The weight flag must be stored.");

    var loggedSession = switched.First(x => x.Status != SessionStatuses.Completed).Id;
    db.ChiTietBuoiTap.Add(new ChiTietBuoiTap { MaBuoiTap = loggedSession, MaBaiTap = exercise.Value!, HiepSo = 1, SoLan = -1, KhoiLuongKg = 40, ThoiDiem = DateTime.UtcNow });
    Ensure(await Throws(() => db.SaveChangesAsync()), "A set must not store negative reps.");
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
    Ensure((await log.SaveSetAsync(member.MaHoiVien, future, new LoggedSet(exercise.Value!, 1, 10, 40))).Error == SessionWindow.ClosedMessage,
        "A session in the future must not be logged.");
    Ensure((await log.SaveSetAsync(member.MaHoiVien, old, new LoggedSet(exercise.Value!, 1, 10, 40))).Error == SessionWindow.ClosedMessage,
        "A session 7 days old must not be logged.");
    Ensure((await log.FinishAsync(member.MaHoiVien, future, DateTime.UtcNow)).Error == SessionWindow.ClosedMessage &&
           (await plans.CompleteAsync(member.MaHoiVien, future)).Error == SessionWindow.ClosedMessage,
        "A future session must not be finished or marked done.");
    Ensure(!(await log.SaveSetAsync(member.MaHoiVien, sessionB, new LoggedSet(exercise.Value!, 1, 0, 40))).Succeeded &&
           !(await log.SaveSetAsync(member.MaHoiVien, sessionB, new LoggedSet(crunch.Value!, 1, 0, null))).Succeeded,
        "A set of 0 reps must be rejected.");
    Ensure(!(await log.SaveSetAsync(member.MaHoiVien, sessionB, new LoggedSet(exercise.Value!, 1, 10, null))).Succeeded,
        "A weighted exercise must need a weight.");
    Ensure(await log.GetLogAsync(member.MaHoiVien + 999999, sessionA) is null, "Another member must not read this session log.");
    Ensure(!(await log.SaveSetAsync(member.MaHoiVien + 999999, sessionA, new LoggedSet(exercise.Value!, 1, 10, 40))).Succeeded,
        "Another member must not log into this session.");
    Ensure((await log.SaveSetAsync(member.MaHoiVien, sessionA, new LoggedSet(exercise.Value!, 1, 10, 40))).Succeeded, "A valid set must be saved.");
    Ensure((await log.SaveSetAsync(member.MaHoiVien, sessionA, new LoggedSet(exercise.Value!, 1, 10, 40))).Succeeded, "Re-sending a set must succeed.");
    Ensure(await db.ChiTietBuoiTap.CountAsync(x => x.MaBuoiTap == sessionA) == 1, "Re-sending a set must not duplicate it.");
    Ensure((await log.SaveSetAsync(member.MaHoiVien, sessionA, new LoggedSet(exercise.Value!, 2, 8, 40))).Succeeded, "Second set must be saved.");
    Ensure(!(await log.SaveSetAsync(member.MaHoiVien, sessionA, new LoggedSet(exercise.Value!, 3, 501, 40))).Succeeded, "More than 500 reps must be rejected.");
    Ensure((await log.SaveSetAsync(member.MaHoiVien, sessionA, new LoggedSet(crunch.Value!, 1, 15, null))).Succeeded, "A bodyweight set must be saved.");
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
    Ensure((await log.SaveSetAsync(member.MaHoiVien, sessionC, new LoggedSet(exercise.Value!, 1, 5, 50))).Succeeded, "Heavier set must be saved.");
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
    Ensure((await log.SaveSetAsync(member.MaHoiVien, endedPlanSession, new LoggedSet(exercise.Value!, 2, 6, 30))).Succeeded,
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

    // Evaluation details (17/12/2026): hand count, fault counts per rule, FPS and device all live in SQL, not in a CSV on the phone.
    var detailed = analysis with
    {
        ManualReps = 6, Fps = 24.5m, Device = "web",
        Faults = new[] { new AiFaultCount("SQ-DEPTH", 2), new AiFaultCount("SQ-TORSO", 0) }
    };
    var storedDetail = await log.SaveAnalysisAsync(member.MaHoiVien, sessionC, detailed);
    Ensure(storedDetail.Succeeded && await db.KetQuaPhanTichAI.AnyAsync(x => x.MaPhanTich == storedDetail.Value
        && x.SoLanDemTay == 6 && x.Fps == 24.5m && x.ThietBi == "web" && x.MaHoiVien == null),
        "A session analysis must store the hand count, FPS and device, and take its owner from the session.");
    Ensure((await db.ChiTietLoiAI.Where(x => x.MaPhanTich == storedDetail.Value).OrderBy(x => x.MaLoi)
            .Select(x => x.MaLoi + ":" + x.SoLanLoi).ToListAsync()).SequenceEqual(new[] { "SQ-DEPTH:2", "SQ-TORSO:0" }),
        "Each rule's fault count must be stored as one CHI_TIET_LOI_AI row.");
    Ensure(!(await log.SaveAnalysisAsync(member.MaHoiVien, sessionC, detailed with { ManualReps = -1 })).Succeeded &&
           !(await log.SaveAnalysisAsync(member.MaHoiVien, sessionC, detailed with { Fps = 0m })).Succeeded &&
           !(await log.SaveAnalysisAsync(member.MaHoiVien, sessionC, detailed with { Faults = new[] { new AiFaultCount("SQ-DEPTH", 1), new AiFaultCount("SQ-DEPTH", 2) } })).Succeeded &&
           !(await log.SaveAnalysisAsync(member.MaHoiVien, sessionC, detailed with { Faults = new[] { new AiFaultCount("SQ-DEPTH", -1) } })).Succeeded &&
           !(await log.SaveAnalysisAsync(member.MaHoiVien, sessionC, detailed with { Faults = new[] { new AiFaultCount(" ", 1) } })).Succeeded,
        "A negative hand count, FPS of 0, a repeated or blank fault code and a negative fault count must be rejected.");

    // A practice run opened from the library has no session: the member owns it directly.
    var practice = await log.SavePracticeAnalysisAsync(member.MaHoiVien, detailed);
    Ensure(practice.Succeeded && await db.KetQuaPhanTichAI.AnyAsync(x => x.MaPhanTich == practice.Value
        && x.MaBuoiTap == null && x.MaHoiVien == member.MaHoiVien && x.SoLanDemTay == 6)
        && await db.ChiTietLoiAI.CountAsync(x => x.MaPhanTich == practice.Value) == 2,
        "A practice run must be stored for the member with its fault counts.");
    Ensure((await log.SavePracticeAnalysisAsync(member.MaHoiVien + 999999, detailed)).Error == "Không tìm thấy hội viên.",
        "A practice run for an unknown member must be rejected.");

    // Reps one by one (CHI_TIET_LAN_TAP_AI), the two answers, and the history of practice runs.
    var twoReps = detailed with
    {
        Reps = 2, PainArea = "Đầu gối", TiredArea = "Mông",
        RepDetails = new[] { new AiRepMeasure(1, 92.44m, 38.2m, 0.004m, 1.234m, true), new AiRepMeasure(2, 118m, null, null, null, false) }
    };
    var byRep = await log.SavePracticeAnalysisAsync(member.MaHoiVien, twoReps);
    var repRows = await db.ChiTietLanTapAI.AsNoTracking().Where(x => x.MaPhanTich == byRep.Value).OrderBy(x => x.LanThu).ToListAsync();
    Ensure(byRep.Succeeded && repRows.Count == 2 && repRows[0] is { GocGoi: 92.4m, GocThan: 38.2m, GiayXuong: 1.23m, Dat: true }
        && repRows[1] is { GocGoi: 118m, GocThan: null, GiayXuong: null, Dat: false }, "Each rep must be stored as one row, an unmeasured lean or pace as NULL.");
    var checks = await log.AnalysesAsync(member.MaHoiVien, 50);
    Ensure(checks.Any(x => x.Id == byRep.Value && x.SessionId == null && x.SessionDate == null && x.PassedReps == 1 && x.PainArea == "Đầu gối" && x.TiredArea == "Mông")
        && checks.Any(x => x.Id == stored.Value && x.SessionId == sessionC && x.PassedReps == null),
        "The history must list practice runs with their passed reps, and older checks without rep rows.");
    Ensure((await log.AnalysesAsync(member.MaHoiVien + 999999, 50)).Count == 0, "Another member must not see these checks.");
    Ensure(!(await log.SavePracticeAnalysisAsync(member.MaHoiVien, twoReps with { Reps = 3 })).Succeeded &&
           !(await log.SavePracticeAnalysisAsync(member.MaHoiVien, twoReps with { RepDetails = new[] { twoReps.RepDetails![0], twoReps.RepDetails[0] } })).Succeeded &&
           !(await log.SavePracticeAnalysisAsync(member.MaHoiVien, twoReps with { RepDetails = new[] { twoReps.RepDetails[0] with { KneeDeg = 181m }, twoReps.RepDetails[1] } })).Succeeded &&
           !(await log.SavePracticeAnalysisAsync(member.MaHoiVien, twoReps with { PainArea = "Tim" })).Succeeded &&
           !(await log.SavePracticeAnalysisAsync(member.MaHoiVien, twoReps with { TiredArea = "Không đau" })).Succeeded,
        "Rep rows that do not match the count, repeated rep numbers, an angle over 180 and unknown answers must be rejected.");

    // luat-1.4 (28/12/2026): every rep names its faults and hints (LOI_TUNG_LAN_AI); a hint alone does not fail the rep.
    var named = twoReps with
    {
        Faults = new[] { new AiFaultCount("SQ-DEPTH", 1), new AiFaultCount("SQ-TEMPO", 1), new AiFaultCount("SQ-FATIGUE", 1), new AiFaultCount("SQ-HEEL", 0) },
        RepDetails = new[]
        {
            new AiRepMeasure(1, 92.4m, 38.2m, 0.004m, 0.5m, true, 31.26m, ["SQ-TEMPO"]),
            new AiRepMeasure(2, 124m, null, null, null, false, null, ["SQ-DEPTH"])
        }
    };
    var namedId = await log.SavePracticeAnalysisAsync(member.MaHoiVien, named);
    Ensure(namedId.Succeeded && (await db.LoiTungLanAI.AsNoTracking().Where(x => x.MaPhanTich == namedId.Value).OrderBy(x => x.LanThu)
            .Select(x => x.LanThu + ":" + x.MaLoi).ToListAsync()).SequenceEqual(new[] { "1:SQ-TEMPO", "2:SQ-DEPTH" })
        && await db.ChiTietLanTapAI.AnyAsync(x => x.MaPhanTich == namedId.Value && x.LanThu == 1 && x.GocOngChan == 31.3m && x.Dat),
        "Each fault and hint must be stored with its rep, and the shin lean with the measures.");
    async Task<string?> RepError(params AiRepMeasure[] reps) => (await log.SavePracticeAnalysisAsync(member.MaHoiVien, named with { RepDetails = reps })).Error;
    var (first, second) = (named.RepDetails![0], named.RepDetails[1]);
    Ensure(await RepError(first with { Passed = false }, second) == "Lần đạt hay không đạt không khớp lỗi của lần đó."
        && await RepError(first, second with { Passed = true }) == "Lần đạt hay không đạt không khớp lỗi của lần đó.",
        "A rep fails exactly when it has a fault that is not a hint.");
    Ensure(await RepError(first, second with { Faults = ["SQ-DEPTH", "SQ-HEEL"] }) == "Số lần lỗi không khớp chi tiết từng lần."
        && await RepError(first with { Faults = [] }, second) == "Số lần lỗi không khớp chi tiết từng lần.",
        "The totals per rule must equal the reps that name it.");
    Ensure(await RepError(first, second with { Faults = ["SQ-DEPTH", "SQ-DEPTH"] }) == "Mã lỗi của một lần tập không hợp lệ hoặc bị lặp."
        && await RepError(first, second with { Faults = ["SQ-KNEE"] }) == "Mã lỗi của một lần tập không hợp lệ hoặc bị lặp."
        && await RepError(first with { ShinDeg = 91m }, second) == "Số đo của một lần tập không hợp lệ.",
        "A repeated or unknown code and a shin past 90 degrees must be rejected.");
    Ensure((await log.SavePracticeAnalysisAsync(member.MaHoiVien, named with { Faults = new[] { new AiFaultCount("sq-depth", 1), new AiFaultCount("SQ-TEMPO", 1) } })).Error
            == "Số lần lỗi không khớp chi tiết từng lần.",
        "SQL finds a code whatever its case; the comparison with the reps must refuse it, not crash.");
    Ensure((await log.AnalysesAsync(member.MaHoiVien, 50)).Single(x => x.Id == namedId.Value).ModelVersion == named.ModelVersion,
        "The history must say which rules judged the check.");
    var noAi = await db.BaiTap.Where(x => !x.HoTroAI).Select(x => x.MaBaiTap).FirstAsync();
    Ensure((await log.SavePracticeAnalysisAsync(member.MaHoiVien, detailed with { ExerciseId = noAi })).Error == "Bài này chưa hỗ trợ phân tích AI.",
        "A practice run on an exercise without AI support must be rejected.");
    Ensure(await Throws(async () =>
        {
            db.KetQuaPhanTichAI.Add(new KetQuaPhanTichAI { MaBuoiTap = sessionC, MaHoiVien = member.MaHoiVien, MaBaiTap = exercise.Value!,
                SoLanDemDuoc = 1, DoTinCay = 0.5m, NgayPhanTich = DateTime.UtcNow, PhienBanMoHinh = "x" });
            await db.SaveChangesAsync();
        }),
        "CK_AI_ChuSoHuu must reject a row that names both a session and a member.");
    db.ChangeTracker.Clear();

    // AI rules live in SQL (18/12/2026): DANH_MUC_LOI_AI, CAU_HINH_AI_BAI_TAP, BAI_SUA_LOI; fault rows need a catalogued code.
    Ensure((await log.SaveAnalysisAsync(member.MaHoiVien, sessionC, detailed with { Faults = new[] { new AiFaultCount("SQ-KNEE", 1) } })).Error
        == "Mã lỗi tư thế không có trong danh mục.", "A fault code outside DANH_MUC_LOI_AI must be rejected before the FK fires.");
    var squatId = await db.BaiTap.Where(x => x.TenBaiTap == "Squat").Select(x => x.MaBaiTap).FirstAsync();
    var pushupId = await db.BaiTap.Where(x => x.TenBaiTap == "Push-up").Select(x => x.MaBaiTap).FirstAsync();
    var squatRules = await log.AiRulesAsync(squatId);
    Ensure(squatRules is { Version: "luat-1.4", StandAboveDeg: 150, DownBelowDeg: 140, SmoothWindow: 3, MinVisibility: 0.5m, MinFaultReps: 2 }
           && squatRules.Rules.Select(r => r.Code).SequenceEqual(["SQ-DEPTH", "SQ-TORSO", "SQ-HEEL", "SQ-TEMPO", "SQ-FATIGUE", "SQ-KNEE-FORWARD", "SQ-STANCE", "SQ-VALGUS", "SQ-DEPTH-MORE"])
           && squatRules.Rules[0] is { Metric: "minKneeDeg", Max: 115, Min: null, Severity: 2, Hint: false }
           && squatRules.Rules[2] is { Max: 0.12m, WithCode: "SQ-KNEE-FORWARD", Hint: false } && squatRules.Rules[3] is { Min: 0.8m, Max: null, Hint: true }
           && squatRules.Rules[5] is { Metric: "shinLeanDeg", Max: 30, Hint: true, WithCode: null }
           && squatRules.Rules[8] is { Metric: "minKneeDeg", Max: 100, Hint: true },
        "Squat rules must come from SQL in order with the thresholds of luat-1.4.");
    Ensure(squatRules!.Rules.Single(r => r.Code == "SQ-HEEL").Fixes.Any(f => f.Name == "Standing Calf Raise" && f.Sets > 0 && f.Reps > 0),
        "A fault must list its corrective exercises from BAI_SUA_LOI.");
    Ensure(await log.AiRulesAsync(pushupId) is null, "Push-up is out of scope (23/12/2026): its rules stay in SQL but the app gets none.");
    Ensure(await log.AiRulesAsync(noAi) is null, "An exercise without AI support must have no rules.");
    // tools/ai_eval/luat/*.json are copies of the API answer for the offline evaluator and Flutter tests; they must not drift from SQL.
    var luat = new DirectoryInfo(AppContext.BaseDirectory);
    while (luat is not null && !Directory.Exists(Path.Combine(luat.FullName, "tools", "ai_eval", "luat"))) luat = luat.Parent;
    foreach (var (file, set) in new[] { ("squat_rules.json", squatRules) })
    {
        using var copy = System.Text.Json.JsonDocument.Parse(File.ReadAllText(Path.Combine(luat!.FullName, "tools", "ai_eval", "luat", file)));
        var root = copy.RootElement;
        decimal? Num(System.Text.Json.JsonElement e, string name) => e.TryGetProperty(name, out var v) ? v.GetDecimal() : null;
        var rulesCopy = root.GetProperty("rules").EnumerateArray().ToList();
        var same = root.GetProperty("version").GetString() == set.Version && root.GetProperty("setupHint").GetString() == set.SetupHint
            && root.GetProperty("retryHint").GetString() == set.RetryHint && Num(root, "minVisibility") == set.MinVisibility
            && Num(root, "smoothWindow") == set.SmoothWindow && Num(root, "missingSeconds") == set.MissingSeconds
            && Num(root, "standAboveDeg") == set.StandAboveDeg && Num(root, "downBelowDeg") == set.DownBelowDeg
            && Num(root, "minFaultReps") == set.MinFaultReps && rulesCopy.Count == set.Rules.Count
            && rulesCopy.Zip(set.Rules).All(p =>
                p.First.GetProperty("code").GetString() == p.Second.Code && p.First.GetProperty("name").GetString() == p.Second.Name
                && p.First.GetProperty("metric").GetString() == p.Second.Metric && p.First.GetProperty("unit").GetString() == p.Second.Unit
                && Num(p.First.GetProperty("pass"), "max") == p.Second.Max && Num(p.First.GetProperty("pass"), "min") == p.Second.Min
                && Num(p.First, "severity") == p.Second.Severity && p.First.GetProperty("advice").GetString() == p.Second.Advice
                && p.First.GetProperty("good").GetString() == p.Second.Good
                && p.First.GetProperty("hint").GetBoolean() == p.Second.Hint
                && (p.First.TryGetProperty("withCode", out var with) ? with.GetString() : null) == p.Second.WithCode
                && (Num(p.First, "window") ?? 1) == p.Second.Window && (Num(p.First, "minReps") ?? 2) == p.Second.MinReps
                && p.First.GetProperty("fixes").EnumerateArray().Select(f => $"{f.GetProperty("name").GetString()}:{f.GetProperty("sets")}x{f.GetProperty("reps")}")
                    .SequenceEqual(p.Second.Fixes.Select(f => $"{f.Name}:{f.Sets}x{f.Reps}")));
        Ensure(same, $"tools/ai_eval/luat/{file} must match the rules in SQL.");
    }

    // "Thêm vào buổi tập tới": a corrective goes into the member's next scheduled session of the applied plan, once.
    var heelFix = squatRules.Rules.Single(r => r.Code == "SQ-HEEL").Fixes[0];
    var nextSession = await OwnedNextAsync(member.MaHoiVien, localToday);
    var added = await log.AddCorrectiveAsync(member.MaHoiVien, "SQ-HEEL", heelFix.ExerciseId, localToday);
    Ensure(nextSession is not null && added.Succeeded && added.Value == nextSession, "A corrective must go into the next scheduled session.");
    Ensure((await log.AddCorrectiveAsync(member.MaHoiVien, "SQ-HEEL", heelFix.ExerciseId, localToday)).Succeeded
           && await db.BaiThemBuoiTap.CountAsync(x => x.MaBuoiTap == nextSession) == 1, "Adding the same corrective twice must not duplicate it.");
    var extraLog = (await log.GetLogAsync(member.MaHoiVien, nextSession!.Value))!.Exercises.SingleOrDefault(x => x.ExerciseId == heelFix.ExerciseId);
    Ensure(extraLog is not null && extraLog.PlannedSets == heelFix.Sets && extraLog.PlannedReps == heelFix.Reps,
        "The session log must show the added corrective with its sets and reps.");
    Ensure((await log.AddCorrectiveAsync(member.MaHoiVien, "SQ-HEEL", squatId, localToday)).Error == "Bài này không phải bài sửa của lỗi đã chọn.",
        "Only a corrective listed for the fault may be added.");
    Ensure((await log.AddCorrectiveAsync(member.MaHoiVien + 999999, "SQ-HEEL", heelFix.ExerciseId, localToday)).Error == "Chưa có buổi tập nào sắp tới.",
        "A member without a coming session must be told so.");

    // Progress (wave 2D). Logged so far: loggedSession 40x10 (unique-index test), A 40x10 + 40x8 + crunch 15 reps, C 50x5, ended plan 30x6.
    var progress = await log.SummaryAsync(member.MaHoiVien, monday.AddDays(60), 12);
    Ensure(progress.Weeks.Count == 12 && progress.Weeks.Sum(x => x.VolumeKg) == 1550m,
        "Weekly volume must sum kg x reps of every logged set (400 + 400 + 320 + 250 + 180).");
    Ensure(progress.Weeks.Sum(x => x.Sessions) >= 2, "Completed sessions must be counted per week.");
    Ensure(progress.Weeks.Sum(x => x.Reps) == 15, "Weeks must total the reps of sets without weight (the 15 crunches).");
    Ensure(progress.Records.Single(x => x.ExerciseId == exercise.Value) is { BestWeightKg: 50m, BestReps: 5, Estimated1RmKg: 56.3m } &&
           progress.Records.Single(x => x.ExerciseId == crunch.Value) is { BestReps: 15, BestWeightKg: null, Estimated1RmKg: null },
        "Records must hold the set with the highest estimated 1RM (Brzycki 50x5 = 56.3 beats 40x10 = 53.3), or the most reps without weight.");
    Ensure(progress.Records.Select(x => x.Date).SequenceEqual(progress.Records.Select(x => x.Date).OrderByDescending(x => x)),
        "Records must list the newest first.");
    Ensure(WorkoutLogService.Estimated1Rm(37.5m, 10) == 50m && WorkoutLogService.Estimated1Rm(40m, 1) == 40m &&
           WorkoutLogService.Estimated1Rm(50m, 5) == 56.3m &&
           WorkoutLogService.Estimated1Rm(40m, 11) is null && WorkoutLogService.Estimated1Rm(null, 5) is null && WorkoutLogService.Estimated1Rm(0m, 5) is null,
        "Brzycki 1RM kg x 36 / (37 - reps): 37.5 kg x 10 (50) must rank above 40 kg x 1 (40); 50 x 5 rounds half up to 56.3; no estimate past 10 reps or without weight.");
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

    // Progress v2 (giai đoạn 3, 18/12/2026): warm-ups skipped, records by kind, weekly sets per group, AI faults per week,
    // weight trend, rest check-in and reminder settings.
    Ensure((await log.SaveSetAsync(member.MaHoiVien, sessionC, new LoggedSet(exercise.Value!, 9, 1, 100, Warmup: true))).Succeeded
           && await db.ChiTietBuoiTap.AnyAsync(x => x.MaBuoiTap == sessionC && x.HiepSo == 9 && x.LaKhoiDong), "A warm-up set must be saved with its flag.");
    var v2 = await log.SummaryAsync(member.MaHoiVien, monday.AddDays(60), 12);
    Ensure(v2.Weeks.Sum(x => x.VolumeKg) == 1550m
           && v2.Records.Single(x => x.ExerciseId == exercise.Value) is { HeaviestKg: 50m, BestSetVolumeKg: 400m, MostReps: 10, Estimated1RmKg: 56.3m },
        "Warm-up sets must not count; records by kind: heaviest 50 kg, best set 40x10 = 400 kg, most reps 10.");
    Ensure(v2.Records.Single(x => x.ExerciseId == crunch.Value) is { HeaviestKg: null, BestSetVolumeKg: null, MostReps: 15 },
        "Bodyweight records track reps only, never kg.");
    await db.ChiTietBuoiTap.Where(x => x.MaBuoiTap == sessionC && x.HiepSo == 9).ExecuteDeleteAsync();

    var wk = new DateTime(2026, 12, 14);
    var legs = new[] { ("Đùi trước", true), ("Mông", false) };
    var weekSets = ProgressService.WeekSets(new[] { (wk.AddDays(1), legs), (wk.AddDays(2), legs), (wk.AddDays(-3), legs) }, wk, 0.5m);
    Ensure(weekSets.Single(x => x.Group == "Đùi trước") is { ThisWeek: 2m, LastWeek: 1m } && weekSets.Single(x => x.Group == "Mông") is { ThisWeek: 1m, LastWeek: 0.5m }
           && weekSets.Single(x => x.Group == "Ngực") is { ThisWeek: 0m, LastWeek: 0m } && weekSets.Count == MuscleGroups.All.Length,
        "Weekly sets per group: a primary muscle counts 1, a secondary one 0.5, split into this week and last week.");
    var trend = ProgressService.Trend(new[] { (wk, 66m), (wk.AddDays(7), 66.4m), (wk.AddDays(14), 66.9m) }, 0.3m);
    Ensure(trend.Select(x => x.TrendKg).SequenceEqual(new[] { 66m, 66.12m, 66.35m }), "Weight trend: exponential smoothing, the first point starts the trend.");
    Ensure(ProgressService.Trend(Array.Empty<(DateTime, decimal)>(), 0.3m).Count == 0, "No weights, no trend.");

    var progressService = new ProgressService(db);
    Ensure((await progressService.MuscleSetsAsync(member.MaHoiVien, localToday)).Count == MuscleGroups.All.Length, "Weekly sets must list every muscle group.");
    var faultWeeks = await progressService.AiFaultWeeksAsync(member.MaHoiVien, localToday, 52);
    var faultTotal = await db.ChiTietLoiAI.Where(x => db.KetQuaPhanTichAI.Any(a => a.MaPhanTich == x.MaPhanTich
            && ((a.MaHoiVien == member.MaHoiVien) || (a.MaBuoiTap != null && db.BuoiTap.Any(b => b.MaBuoiTap == a.MaBuoiTap
                && db.KeHoachTapLuyen.Any(k => k.MaKeHoach == b.MaKeHoach && k.MaHoiVien == member.MaHoiVien))))))
        .Where(x => !db.DanhMucLoiAI.Any(c => c.MaLoi == x.MaLoi && c.LaGoiY)).SumAsync(x => x.SoLanLoi);
    Ensure(faultWeeks.Sum(x => x.Reps) == faultTotal && faultWeeks.All(x => x.Reps > 0) && faultWeeks.All(x => x.Code != "SQ-TEMPO"),
        "AI faults per week must add up to the member's stored fault reps, without zero rows and without hints.");

    var tired = await progressService.SaveRecoveryAsync(member.MaHoiVien, localToday, 5m, 3, 2);
    Ensure(tired.Succeeded && tired.Value!.ReduceLoad, "Under 6 hours of sleep must suggest a lighter session.");
    var rested = await progressService.SaveRecoveryAsync(member.MaHoiVien, localToday, 7.5m, 4, 2);
    Ensure(rested.Succeeded && !rested.Value!.ReduceLoad && await db.CheckInNghiNgoi.CountAsync(x => x.MaHoiVien == member.MaHoiVien) == 1,
        "A second check-in the same day must replace the first.");
    Ensure((await progressService.SaveRecoveryAsync(member.MaHoiVien, localToday, 7m, 3, 4)).Value!.ReduceLoad, "Soreness 4 of 5 must suggest a lighter session.");
    Ensure(!(await progressService.SaveRecoveryAsync(member.MaHoiVien, localToday, 17m, 3, 2)).Succeeded
           && !(await progressService.SaveRecoveryAsync(member.MaHoiVien, localToday, 7m, 0, 2)).Succeeded, "Out-of-range answers must be rejected.");
    Ensure((await progressService.RecoveryAsync(member.MaHoiVien, localToday)) is { SleepHours: 7m, Soreness: 4 }, "Today's check-in must be readable.");

    Ensure(await progressService.SettingsAsync(member.MaHoiVien) is { ReminderTime: var t0, ReminderOn: true, NutritionOn: false } && t0 == new TimeOnly(7, 0),
        "Without saved settings the rest reminder is on at 07:00 and nutrition is off.");
    Ensure((await progressService.SaveSettingsAsync(member.MaHoiVien, new MemberSettings(new TimeOnly(6, 30), false, true))).Succeeded
           && await progressService.SettingsAsync(member.MaHoiVien) is { ReminderTime: var t1, ReminderOn: false, NutritionOn: true } && t1 == new TimeOnly(6, 30),
        "Saved settings must be read back.");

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
           await db.HoSoTapLuyen.AnyAsync(x => x.MaHoiVien == newbie.MaHoiVien && x.DaKhaiBaoDungCu && !x.DungCu.Any()),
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

    // Nutrition: profile reads current body metrics; health flags block meal generation.
    var nutrition = new NutritionService(db);
    Ensure(!(await nutrition.SaveProfileAsync(newbie.MaHoiVien,
        new NutritionProfileUpdate("Tăng sức mạnh", 1.55m, 80000m))).Succeeded,
        "An unsupported nutrition goal must be rejected.");
    var nutritionProfile = await nutrition.SaveProfileAsync(newbie.MaHoiVien,
        new NutritionProfileUpdate(NutritionGoals.DuyTri, 1.55m, 80000m));
    Ensure(nutritionProfile.Succeeded && nutritionProfile.Value is { Enabled: true, Targets: not null },
        "A valid nutrition profile must calculate targets from member data and enable nutrition.");
    var sourcedWeek = await nutrition.CreateWeekAsync(newbie.MaHoiVien, today);
    Ensure(sourcedWeek.Succeeded && sourcedWeek.Value!.Meals.Count == 21 &&
           sourcedWeek.Value.Meals.All(x => x.Portion is >= 0.5m and <= 3m) &&
           sourcedWeek.Value.Meals.GroupBy(x => x.Date).All(d => d.Sum(x => x.CostVnd) <= 80000m),
        "A week from the sourced catalogue must have 21 meals, portions 0.5-3 and stay within the daily budget.");
    var kidneyProfile = await nutrition.SaveProfileAsync(newbie.MaHoiVien,
        new NutritionProfileUpdate(NutritionGoals.DuyTri, 1.55m, 80000m, KidneyDisease: true));
    Ensure(kidneyProfile.Succeeded && kidneyProfile.Value is { Targets: null, Recommendation: not null }
           && kidneyProfile.Value.Recommendation.Contains("bác sĩ", StringComparison.Ordinal),
        "A member reporting kidney disease must receive specialist advice without calculated targets.");
    var blockedWeek = await nutrition.CreateWeekAsync(newbie.MaHoiVien, today);
    Ensure(!blockedWeek.Succeeded && blockedWeek.Error!.Contains("bác sĩ", StringComparison.Ordinal),
        "Kidney disease must block self-generated menus.");
    Ensure((await nutrition.WarningsAsync(newbie.MaHoiVien, today)).Single().Alert.Code == "GROUP",
        "A health flag must return specialist advice as a safety warning.");
    Ensure(!(await nutrition.SavePriceAsync(newbie.MaHoiVien, new NutritionPriceUpdate(0, -1, 0))).Succeeded,
        "Invalid member price details must be rejected.");

    var freezePackage = new GoiTap { TenGoi = marker + " FREEZE PACKAGE", ThoiHanThang = 3, GiaTien = 900000, TrangThai = "HoatDong" };
    var oneMonthPackage = new GoiTap { TenGoi = marker + " ONE MONTH PACKAGE", ThoiHanThang = 1, GiaTien = 300000, TrangThai = "HoatDong" };
    db.GoiTap.AddRange(freezePackage, oneMonthPackage);
    await db.SaveChangesAsync();
    var freezeRegistration = new DangKyGoiTap
    {
        MaHoiVien = member.MaHoiVien, MaGoiTap = freezePackage.MaGoiTap,
        NgayBatDau = today.AddDays(-1), NgayKetThuc = today.AddDays(60), TongTien = freezePackage.GiaTien, TrangThai = "HieuLuc"
    };
    var oneMonthRegistration = new DangKyGoiTap
    {
        MaHoiVien = member.MaHoiVien, MaGoiTap = oneMonthPackage.MaGoiTap,
        NgayBatDau = today.AddDays(-1), NgayKetThuc = today.AddDays(30), TongTien = oneMonthPackage.GiaTien, TrangThai = "HieuLuc"
    };
    db.DangKyGoiTap.AddRange(freezeRegistration, oneMonthRegistration);
    await db.SaveChangesAsync();
    db.ThanhToan.AddRange(
        new ThanhToan { MaDangKy = freezeRegistration.MaDangKy, SoTien = freezePackage.GiaTien, NgayThanhToan = DateTime.UtcNow, PhuongThuc = "TienMat", TrangThai = "ThanhCong", MaYeuCau = "TRAINING-FREEZE-" + Guid.NewGuid().ToString("N") },
        new ThanhToan { MaDangKy = oneMonthRegistration.MaDangKy, SoTien = oneMonthPackage.GiaTien, NgayThanhToan = DateTime.UtcNow, PhuongThuc = "TienMat", TrangThai = "ThanhCong", MaYeuCau = "TRAINING-FREEZE-" + Guid.NewGuid().ToString("N") });
    await db.SaveChangesAsync();
    var freezes = new FreezeService(db);
    var freezeRequest = await freezes.RequestMemberAsync(freezeRegistration.MaDangKy, member.MaHoiVien, today.AddDays(1), 7, "Kiểm thử yêu cầu hội viên");
    Ensure(freezeRequest.Succeeded, "A paid three-month package must accept a member freeze request within its term.");
    var savedFreeze = await db.BaoLuu.AsNoTracking().SingleAsync(x => x.MaBaoLuu == freezeRequest.Value);
    Ensure(savedFreeze.MaNguoiTao is null && savedFreeze.MaHoiVienYeuCau == member.MaHoiVien,
        "Member requests must store the member creator and leave the employee creator null.");
    var duplicateFreeze = await freezes.RequestMemberAsync(freezeRegistration.MaDangKy, member.MaHoiVien, today.AddDays(2), 7, null);
    Ensure(!duplicateFreeze.Succeeded && duplicateFreeze.Error!.Contains("chờ duyệt", StringComparison.Ordinal),
        "A package with a pending freeze request must reject another request.");
    var listedFreeze = (await freezes.ListAsync(null)).Single(x => x.MaBaoLuu == freezeRequest.Value);
    Ensure(listedFreeze.NguoiTao == member.HoTen, "The web freeze list must show the member when no employee created the request.");
    var oneMonthFreeze = await freezes.RequestMemberAsync(oneMonthRegistration.MaDangKy, member.MaHoiVien, today.AddDays(1), 1, null);
    Ensure(!oneMonthFreeze.Succeeded && oneMonthFreeze.Error!.Contains("1 tháng", StringComparison.Ordinal),
        "A one-month package must explain in Vietnamese that it cannot be frozen.");
    await FitGym.TrainingFunctionalTests.CheckInAccountScenarios.RunAsync(db, marker);
    Console.WriteLine("training foundation functional scenarios: PASS");
}
finally
{
    await CleanupAsync();
}

async Task CleanupAsync()
{
    // Entities tracked by the scenarios would otherwise make EF refuse to delete their parent sessions.
    db.ChangeTracker.Clear();
    var memberIds = await db.HoiVien.Where(x => x.HoTen.StartsWith(marker)).Select(x => x.MaHoiVien).ToListAsync();
    var registrationIds = await db.DangKyGoiTap.Where(x => memberIds.Contains(x.MaHoiVien)).Select(x => x.MaDangKy).ToListAsync();
    await db.BaoLuu.Where(x => registrationIds.Contains(x.MaDangKy)).ExecuteDeleteAsync();
    db.ThanhToan.RemoveRange(db.ThanhToan.Where(x => x.MaDangKy != null && registrationIds.Contains(x.MaDangKy.Value)));
    await db.SaveChangesAsync();
    db.DangKyGoiTap.RemoveRange(db.DangKyGoiTap.Where(x => registrationIds.Contains(x.MaDangKy)));
    db.GoiTap.RemoveRange(db.GoiTap.Where(x => x.TenGoi.StartsWith(marker)));
    await db.SaveChangesAsync();
    var planIds = await db.KeHoachTapLuyen.Where(x => memberIds.Contains(x.MaHoiVien)).Select(x => x.MaKeHoach).ToListAsync();
    var sessionIds = await db.BuoiTap.Where(x => planIds.Contains(x.MaKeHoach)).Select(x => x.MaBuoiTap).ToListAsync();
    db.ChiTietBuoiTap.RemoveRange(db.ChiTietBuoiTap.Where(x => sessionIds.Contains(x.MaBuoiTap)));
    db.KetQuaPhanTichAI.RemoveRange(db.KetQuaPhanTichAI.Where(x => (x.MaBuoiTap != null && sessionIds.Contains(x.MaBuoiTap.Value))
        || (x.MaHoiVien != null && memberIds.Contains(x.MaHoiVien.Value))));
    db.BaiThemBuoiTap.RemoveRange(db.BaiThemBuoiTap.Where(x => sessionIds.Contains(x.MaBuoiTap)));
    await db.SaveChangesAsync();
    db.BuoiTap.RemoveRange(db.BuoiTap.Where(x => planIds.Contains(x.MaKeHoach)));
    db.ChiTietKeHoach.RemoveRange(db.ChiTietKeHoach.Where(x => planIds.Contains(x.MaKeHoach)));
    db.KeHoachTapLuyen.RemoveRange(db.KeHoachTapLuyen.Where(x => planIds.Contains(x.MaKeHoach)));
    await db.SaveChangesAsync();
    db.ChiSoCoThe.RemoveRange(db.ChiSoCoThe.Where(x => memberIds.Contains(x.MaHoiVien)));
    db.YeuCauDatLaiMatKhau.RemoveRange(db.YeuCauDatLaiMatKhau.Where(x => memberIds.Contains(x.MaHoiVien)));
    db.CheckInNghiNgoi.RemoveRange(db.CheckInNghiNgoi.Where(x => memberIds.Contains(x.MaHoiVien)));
    db.BuaAnGoiY.RemoveRange(db.BuaAnGoiY.Where(x => memberIds.Contains(x.MaHoiVien)));
    db.GiaRiengHoiVien.RemoveRange(db.GiaRiengHoiVien.Where(x => memberIds.Contains(x.MaHoiVien)));
    db.HoSoDinhDuong.RemoveRange(db.HoSoDinhDuong.Where(x => memberIds.Contains(x.MaHoiVien)));
    db.CaiDatHoiVien.RemoveRange(db.CaiDatHoiVien.Where(x => memberIds.Contains(x.MaHoiVien)));
    db.HoSoTapLuyen.RemoveRange(db.HoSoTapLuyen.Where(x => memberIds.Contains(x.MaHoiVien)));
    db.HoiVien.RemoveRange(db.HoiVien.Where(x => memberIds.Contains(x.MaHoiVien)));
    db.BaiTap.RemoveRange(db.BaiTap.Where(x => x.TenBaiTap.StartsWith(marker)));
    await db.SaveChangesAsync();
}

// Expected target of AddCorrectiveAsync, computed independently: earliest scheduled session from today of an applied plan.
async Task<int?> OwnedNextAsync(int memberId, DateTime today) =>
    await (from s in db.BuoiTap
           join p in db.KeHoachTapLuyen on s.MaKeHoach equals p.MaKeHoach
           where p.MaHoiVien == memberId && p.TrangThai == PlanStatuses.Active && s.TrangThai == SessionStatuses.Scheduled && s.NgayTap >= today
           orderby s.NgayTap, s.MaBuoiTap
           select (int?)s.MaBuoiTap).FirstOrDefaultAsync();

static void Ensure(bool condition, string message)
{
    if (!condition) throw new InvalidOperationException(message);
}

static async Task<bool> Throws(Func<Task> action)
{
    try { await action(); return false; }
    catch (DbUpdateException) { return true; }
}
