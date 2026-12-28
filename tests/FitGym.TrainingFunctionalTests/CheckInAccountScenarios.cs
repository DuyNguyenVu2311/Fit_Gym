// Daily check-in, plan adherence and account scenarios.
using FitGym.Application.Features.Members;
using FitGym.Application.Features.Training;
using FitGym.Application.Models;
using FitGym.Infrastructure.Features.Members;
using FitGym.Infrastructure.Features.Training;
using FitGym.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;

namespace FitGym.TrainingFunctionalTests;

internal static class CheckInAccountScenarios
{
    public static async Task RunAsync(FitGymDbContext db, string marker)
    {
        var today = new DateTime(2026, 12, 20); // Sunday

        // 1. Pure rule tests: 7-day rolling comparison (not calendar week), missing side -> "Chưa đủ dữ liệu".
        var cmpMissingPrev = ProgressRules.CompareSevenDays(
            today,
            completedSessionDates: [today.AddDays(-1), today.AddDays(-3)],
            setVolumes: [(today.AddDays(-1), 1200m), (today.AddDays(-3), 800m)],
            weights: [(today, 70.5m)]);
        Ensure(!cmpMissingPrev.Sessions.HasEnoughData && cmpMissingPrev.Sessions.Label == ProgressRules.InsufficientDataLabel
               && cmpMissingPrev.Sessions.PercentChange is null,
            "Missing previous 7-day sessions must return 'Chưa đủ dữ liệu', never 0%.");
        Ensure(!cmpMissingPrev.VolumeKg.HasEnoughData && cmpMissingPrev.VolumeKg.Label == ProgressRules.InsufficientDataLabel,
            "Missing previous 7-day volume must return 'Chưa đủ dữ liệu'.");
        Ensure(!cmpMissingPrev.WeightKg.HasEnoughData && cmpMissingPrev.WeightKg.Label == ProgressRules.InsufficientDataLabel,
            "Missing previous 7-day weight must return 'Chưa đủ dữ liệu'.");

        var cmpFull = ProgressRules.CompareSevenDays(
            today,
            completedSessionDates: [today, today.AddDays(-2), today.AddDays(-5), today.AddDays(-8), today.AddDays(-10)],
            setVolumes: [(today, 1500m), (today.AddDays(-2), 1500m), (today.AddDays(-8), 2000m)],
            weights: [(today, 71.0m), (today.AddDays(-9), 70.0m)]);
        Ensure(cmpFull.Sessions is { Current: 3m, Previous: 2m, Delta: 1m, PercentChange: 50.0m, HasEnoughData: true },
            "3 sessions in last 7 days vs 2 in previous 7 days must be +50.0%.");
        Ensure(cmpFull.VolumeKg is { Current: 3000m, Previous: 2000m, Delta: 1000m, PercentChange: 50.0m, HasEnoughData: true },
            "3000 kg vs 2000 kg must be +50.0%.");
        Ensure(cmpFull.VolumeKg.Label == "+50,0%",
            $"Percent label must use the Vietnamese decimal comma (+50,0%), got {cmpFull.VolumeKg.Label}.");
        Ensure(cmpFull.WeightKg is { Current: 71.0m, Previous: 70.0m, Delta: 1.0m, HasEnoughData: true },
            "Weight comparison must take latest measurement in each 7-day window.");

        // 2. Pure rule tests: plan adherence on ended Mon-Sun weeks, skipping frozen weeks, CanLapKeHoachMoi after 2 consecutive < 50% weeks.
        var mon1 = new DateTime(2026, 11, 30); // ended week 1
        var mon2 = new DateTime(2026, 12, 7);  // ended week 2 (will be frozen in second test)
        var mon3 = new DateTime(2026, 12, 14); // current week (today is Sun 2026-12-20, not ended yet)
        var adherenceTwoLow = ProgressRules.EvaluateAdherence(
            "Kế hoạch thử",
            today,
            planSessions:
            [
                (mon1, true), (mon1.AddDays(2), false), (mon1.AddDays(4), false), // 1/3 = 33.3% (< 50%)
                (mon2, true), (mon2.AddDays(2), false), (mon2.AddDays(4), false), // 1/3 = 33.3% (< 50%)
                (mon3, false), (mon3.AddDays(2), false), (mon3.AddDays(4), false) // current week -> ignored
            ],
            approvedFreezes: []);
        Ensure(adherenceTwoLow.HasActivePlan && adherenceTwoLow.Weeks.Count == 2
               && adherenceTwoLow.CompletedSessions == 2 && adherenceTwoLow.PlannedSessions == 6
               && adherenceTwoLow.CanLapKeHoachMoi,
            "Two consecutive ended weeks below 50% must set CanLapKeHoachMoi = true and ignore the unfinished current week.");

        var adherenceWithFreeze = ProgressRules.EvaluateAdherence(
            "Kế hoạch thử",
            today,
            planSessions:
            [
                (mon1, true), (mon1.AddDays(2), false), (mon1.AddDays(4), false), // 33.3%
                (mon2, false), (mon2.AddDays(2), false), (mon2.AddDays(4), false) // frozen -> skipped
            ],
            approvedFreezes: [(mon2.AddDays(1), mon2.AddDays(5))]);
        Ensure(adherenceWithFreeze.Weeks.Single(x => x.WeekStart == mon2).SkippedDueToFreeze
               && adherenceWithFreeze.PlannedSessions == 3 && !adherenceWithFreeze.CanLapKeHoachMoi,
            "An ended week overlapping an approved freeze must be excluded from adherence totals and not trigger CanLapKeHoachMoi.");

        // 3. Pure rule tests: recovery advice (sleep < 6h, health = Om, muscle soreness >= 4) & muscle recovery combination.
        var sickAdvice = ProgressRules.EvaluateAdvice(8m, ProgressRules.HealthSick, 1, []);
        Ensure(sickAdvice.ShouldRest && sickAdvice.ReduceLoad, "Health = 'Om' must advise resting.");
        var soreAdvice = ProgressRules.EvaluateAdvice(7.5m, ProgressRules.HealthHealthy, 2, [new MuscleSorenessItem("Đùi trước", 4)]);
        Ensure(soreAdvice.ReduceLoad && !soreAdvice.ShouldRest && soreAdvice.AffectedGroups.SequenceEqual(["Đùi trước"]),
            "Muscle soreness >= 4 must advise reducing load for that muscle group.");
        var combined = ProgressRules.CombineMuscleRecovery(
            [new MuscleActivity("Đùi trước", 0, null, "ChuaTap", false)],
            [new MuscleSorenessItem("Đùi trước", 4)]);
        Ensure(combined.Single(x => x.Group == "Đùi trước") is { State: "VuaTap", SorenessLevel: 4, ShouldRest: true },
            "Self-reported soreness >= 4 must mark the muscle group as needing rest in recovery view.");

        // 4. SQL & Service integration tests: daily check-in (SucKhoe, TamTrang, CHECKIN_DAU_CO, CHI_SO_CO_THE upsert, defer in CAI_DAT_HOI_VIEN).
        var memberService = new MemberService(db);
        var badPhone = await memberService.CreateAsync(new MemberCreateRequest(marker + " BADPHONE", null, null, null, "12345", DateTime.Today));
        Ensure(!badPhone.Succeeded, "Invalid Vietnamese phone number must be rejected by MemberService.");

        var created = await memberService.CreateAsync(new MemberCreateRequest(marker + " S19", null, "Nam", null, "0988776655", DateTime.Today));
        Ensure(created.Succeeded, "Valid 10-digit Vietnamese phone must create a member.");
        var dupPhone = await memberService.CreateAsync(new MemberCreateRequest(marker + " S19 DUP", null, "Nam", null, "0988776655", DateTime.Today));
        Ensure(!dupPhone.Succeeded && dupPhone.Error == "Số điện thoại đã có tài khoản.",
            "Duplicate phone number must return 'Số điện thoại đã có tài khoản.'.");

        var memberId = created.Value;
        var progress = new ProgressService(db);
        var localToday = SessionWindow.Today;

        var beforeCheckIn = await progress.DailyCheckInTodayAsync(memberId, localToday);
        Ensure(!beforeCheckIn.CheckedIn && !beforeCheckIn.DeferredToday && beforeCheckIn.ShouldPrompt,
            "Before check-in and without defer, shouldPrompt must be true.");

        Ensure((await progress.DeferDailyCheckInAsync(memberId, localToday)).Succeeded, "Defer must save to CAI_DAT_HOI_VIEN.");
        var afterDefer = await progress.DailyCheckInTodayAsync(memberId, localToday);
        Ensure(afterDefer.DeferredToday && !afterDefer.ShouldPrompt
               && await db.CaiDatHoiVien.AnyAsync(x => x.MaHoiVien == memberId && x.NgayHoanCheckIn == localToday),
            "Defer must persist NgayHoanCheckIn in SQL and suppress auto-prompt for today.");

        // Without a known height the weight cannot be stored: a made-up height would feed the calorie estimate.
        var noHeight = await progress.SaveDailyCheckInAsync(memberId, localToday,
            new DailyCheckInInput(6.5m, 3, 2, ProgressRules.HealthTired, 3, 72.5m, []));
        Ensure(!noHeight.Succeeded && noHeight.Error!.Contains("chiều cao")
               && !await db.ChiSoCoThe.AnyAsync(x => x.MaHoiVien == memberId) && !await db.CheckInNghiNgoi.AnyAsync(x => x.MaHoiVien == memberId),
            "A weight without any recorded height must be refused instead of storing an invented height.");
        db.ChiSoCoThe.Add(new ChiSoCoThe { MaHoiVien = memberId, NgayDo = localToday.AddDays(-1), ChieuCaoCm = 168m, CanNangKg = 73m });
        await db.SaveChangesAsync();
        var firstSave = await progress.SaveDailyCheckInAsync(memberId, localToday,
            new DailyCheckInInput(6.5m, 3, 2, ProgressRules.HealthTired, 3, 72.5m,
                [new MuscleSorenessItem("Đùi trước", 4), new MuscleSorenessItem("Vai", 2)]));
        Ensure(firstSave.Succeeded && firstSave.Value!.ReduceLoad && firstSave.Value.AffectedGroups.Contains("Đùi trước"),
            "Daily check-in with muscle soreness 4 must save and advise reducing load on Đùi trước.");
        Ensure(await db.ChiSoCoThe.AnyAsync(x => x.MaHoiVien == memberId && x.NgayDo == localToday && x.CanNangKg == 72.5m && x.ChieuCaoCm == 168m),
            "Weight entered in daily check-in must be stored in CHI_SO_CO_THE for today.");
        Ensure(await db.CheckInDauCo.CountAsync(x => db.CheckInNghiNgoi.Any(c => c.MaCheckIn == x.MaCheckIn && c.MaHoiVien == memberId)) == 2,
            "Per-muscle soreness rows must be saved in CHECKIN_DAU_CO.");

        // Updating check-in the same day must update existing rows (not duplicate CHECKIN_NGHI_NGOI or CHI_SO_CO_THE).
        var secondSave = await progress.SaveDailyCheckInAsync(memberId, localToday,
            new DailyCheckInInput(8m, 5, 1, ProgressRules.HealthHealthy, 5, 72.0m,
                [new MuscleSorenessItem("Lưng", 2)]));
        Ensure(secondSave.Succeeded && !secondSave.Value!.ReduceLoad
               && await db.CheckInNghiNgoi.CountAsync(x => x.MaHoiVien == memberId && x.Ngay == localToday) == 1
               && await db.ChiSoCoThe.CountAsync(x => x.MaHoiVien == memberId && x.NgayDo == localToday) == 1
               && await db.ChiSoCoThe.AnyAsync(x => x.MaHoiVien == memberId && x.NgayDo == localToday && x.CanNangKg == 72.0m)
               && await db.CheckInDauCo.CountAsync(x => db.CheckInNghiNgoi.Any(c => c.MaCheckIn == x.MaCheckIn && c.MaHoiVien == memberId)) == 1,
            "Editing daily check-in on the same day must update CHECKIN_NGHI_NGOI, CHI_SO_CO_THE and replace CHECKIN_DAU_CO without duplicates.");

        var badHealth = await progress.SaveDailyCheckInAsync(memberId, localToday,
            new DailyCheckInInput(7m, 3, 2, "KhongHopLe", 3, null, null));
        Ensure(!badHealth.Succeeded, "Invalid SucKhoe value must be rejected.");
        var badMuscle = await progress.SaveDailyCheckInAsync(memberId, localToday,
            new DailyCheckInInput(7m, 3, 2, ProgressRules.HealthHealthy, 3, null, [new MuscleSorenessItem("Chân", 3)]));
        Ensure(!badMuscle.Succeeded, "Muscle group outside the 10 fixed groups must be rejected.");
    }

    private static void Ensure(bool condition, string message)
    {
        if (!condition) throw new InvalidOperationException(message);
    }
}

