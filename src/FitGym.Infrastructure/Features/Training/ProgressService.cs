using FitGym.Application.Common;
using FitGym.Application.Features.Freezes;
using FitGym.Application.Features.Training;
using FitGym.Application.Models;
using FitGym.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;

namespace FitGym.Infrastructure.Features.Training;

/// Progress figures beyond the set log summary (WorkoutLogService.SummaryAsync): weekly sets per muscle group,
/// AI faults per week, weight trend, rest check-in and reminder settings. Every number comes from SQL tables;
/// the rule values come from THAM_SO_HE_THONG.
public sealed class ProgressService(FitGymDbContext db) : IProgressService
{
    public const string IndirectSetFactor = "HE_SO_HIEP_GIAN_TIEP";
    public const string ShortSleepHours = "NGU_IT_GIO";
    public const string HighSoreness = "DAU_CO_CAO";
    public const string WeightSmoothing = "HE_SO_LAM_MUOT_CAN_NANG";

    private async Task<decimal> ParamAsync(string code, CancellationToken ct) =>
        await db.ThamSoHeThong.AsNoTracking().Where(x => x.MaThamSo == code).Select(x => (decimal?)x.GiaTri).FirstOrDefaultAsync(ct)
        ?? throw new InvalidOperationException($"THAM_SO_HE_THONG thiếu tham số {code}.");

    private static DateTime WeekStart(DateTime day) => day.Date.AddDays(-(((int)day.DayOfWeek + 6) % 7));

    private IQueryable<BuoiTap> MemberSessions(int memberId) =>
        from s in db.BuoiTap
        join p in db.KeHoachTapLuyen on s.MaKeHoach equals p.MaKeHoach
        where p.MaHoiVien == memberId
        select s;

    /// Sets per group in the week starting [weekStart] and the week before; a secondary muscle counts [indirect].
    public static IReadOnlyList<MuscleWeekSets> WeekSets<TGroups>(IEnumerable<(DateTime Date, TGroups Groups)> sets, DateTime weekStart, decimal indirect)
        where TGroups : IEnumerable<(string Group, bool Primary)>
    {
        var list = sets.ToList();
        decimal Count(string group, DateTime from) => list.Where(x => x.Date >= from && x.Date < from.AddDays(7))
            .Sum(x => x.Groups.Where(g => g.Group == group).Select(g => g.Primary ? 1m : indirect).DefaultIfEmpty(0m).Max());
        return MuscleGroups.All.Select(g => new MuscleWeekSets(g, Count(g, weekStart), Count(g, weekStart.AddDays(-7)))).ToList();
    }

    /// Exponential smoothing: trend += alpha × (weight − trend); the first entry starts the trend. Rounded to 0.01 kg.
    public static IReadOnlyList<WeightPoint> Trend(IEnumerable<(DateTime Date, decimal Kg)> points, decimal alpha)
    {
        decimal? trend = null;
        return points.OrderBy(x => x.Date).Select(p =>
        {
            trend = trend is null ? p.Kg : trend + alpha * (p.Kg - trend.Value);
            return new WeightPoint(p.Date, p.Kg, Math.Round(trend.Value, 2, MidpointRounding.AwayFromZero));
        }).ToList();
    }

    public async Task<IReadOnlyList<MuscleWeekSets>> MuscleSetsAsync(int memberId, DateTime today, CancellationToken cancellationToken = default)
    {
        var week = WeekStart(today);
        var lastWeek = week.AddDays(-7);
        var rows = await (
            from d in db.ChiTietBuoiTap.AsNoTracking()
            join s in MemberSessions(memberId) on d.MaBuoiTap equals s.MaBuoiTap
            join e in db.BaiTap.AsNoTracking() on d.MaBaiTap equals e.MaBaiTap
            where !d.LaKhoiDong && s.NgayTap >= lastWeek && s.NgayTap < week.AddDays(7)
            select new { s.NgayTap, e.HuongDan, e.NhomCoChinh }).ToListAsync(cancellationToken);
        var sets = rows.Select(r => (r.NgayTap, WorkoutLogService.WorkedGroups(r.HuongDan, r.NhomCoChinh)));
        return WeekSets(sets, week, await ParamAsync(IndirectSetFactor, cancellationToken));
    }

    public async Task<IReadOnlyList<AiFaultWeek>> AiFaultWeeksAsync(int memberId, DateTime today, int weeks, CancellationToken cancellationToken = default)
    {
        var first = WeekStart(today).AddDays(-7 * (weeks - 1));
        var sessions = MemberSessions(memberId).Select(s => (int?)s.MaBuoiTap);
        var rows = await (
            from l in db.ChiTietLoiAI.AsNoTracking()
            join a in db.KetQuaPhanTichAI.AsNoTracking() on l.MaPhanTich equals a.MaPhanTich
            join c in db.DanhMucLoiAI.AsNoTracking() on l.MaLoi equals c.MaLoi
            where l.SoLanLoi > 0 && !c.LaGoiY && (a.MaHoiVien == memberId || sessions.Contains(a.MaBuoiTap))
            select new { a.NgayPhanTich, l.MaLoi, c.TenLoi, l.SoLanLoi }).ToListAsync(cancellationToken);
        // NgayPhanTich is UTC; weeks follow the member's day in UTC+7.
        return rows.Select(r => new { Week = WeekStart(r.NgayPhanTich.AddHours(7)), r.MaLoi, r.TenLoi, r.SoLanLoi })
            .Where(r => r.Week >= first)
            .GroupBy(r => (r.Week, r.MaLoi, r.TenLoi))
            .Select(g => new AiFaultWeek(g.Key.Week, g.Key.MaLoi, g.Key.TenLoi, g.Sum(x => x.SoLanLoi)))
            .OrderBy(x => x.WeekStart).ThenBy(x => x.Code, StringComparer.Ordinal).ToList();
    }

    public async Task<IReadOnlyList<WeightPoint>> WeightTrendAsync(int memberId, CancellationToken cancellationToken = default)
    {
        var points = await db.ChiSoCoThe.AsNoTracking().Where(x => x.MaHoiVien == memberId)
            .Select(x => new { x.NgayDo, x.CanNangKg }).ToListAsync(cancellationToken);
        return Trend(points.Select(x => (x.NgayDo, x.CanNangKg)), await ParamAsync(WeightSmoothing, cancellationToken));
    }

    public async Task<RecoveryCheckIn?> RecoveryAsync(int memberId, DateTime date, CancellationToken cancellationToken = default)
    {
        var day = date.Date;
        var row = await db.CheckInNghiNgoi.AsNoTracking()
            .Include(x => x.DauCoTheoNhom)
            .FirstOrDefaultAsync(x => x.MaHoiVien == memberId && x.Ngay == day, cancellationToken);
        if (row is null) return null;
        var weight = await db.ChiSoCoThe.AsNoTracking()
            .Where(x => x.MaHoiVien == memberId && x.NgayDo == day)
            .Select(x => (decimal?)x.CanNangKg)
            .FirstOrDefaultAsync(cancellationToken);
        var muscles = row.DauCoTheoNhom
            .OrderBy(x => x.NhomCo, StringComparer.Ordinal)
            .Select(x => new MuscleSorenessItem(x.NhomCo, x.MucDau))
            .ToList();
        return new RecoveryCheckIn(row.Ngay, row.GioNgu, row.NangLuong, row.DauCo, row.SucKhoe, row.TamTrang, weight, muscles);
    }

    public Task<OperationResult<RecoveryAdvice>> SaveRecoveryAsync(int memberId, DateTime date, decimal sleepHours, int energy, int soreness,
        CancellationToken cancellationToken = default) =>
        SaveDailyCheckInAsync(memberId, date, new DailyCheckInInput(sleepHours, energy, soreness), cancellationToken);

    public async Task<DailyCheckInState> DailyCheckInTodayAsync(int memberId, DateTime today, CancellationToken cancellationToken = default)
    {
        var day = today.Date;
        var checkIn = await RecoveryAsync(memberId, day, cancellationToken);
        var deferredDate = await db.CaiDatHoiVien.AsNoTracking()
            .Where(x => x.MaHoiVien == memberId)
            .Select(x => x.NgayHoanCheckIn)
            .FirstOrDefaultAsync(cancellationToken);
        var deferredToday = deferredDate?.Date == day;
        RecoveryAdvice? advice = null;
        if (checkIn is not null)
        {
            var shortSleep = await ParamAsync(ShortSleepHours, cancellationToken);
            var highSoreness = (int)await ParamAsync(HighSoreness, cancellationToken);
            advice = ProgressRules.EvaluateAdvice(checkIn.SleepHours, checkIn.Health, checkIn.Soreness,
                checkIn.MuscleSoreness, shortSleep, highSoreness);
        }
        return new DailyCheckInState(day, checkIn is not null, deferredToday, checkIn is null && !deferredToday, checkIn, advice);
    }

    public async Task<OperationResult> DeferDailyCheckInAsync(int memberId, DateTime today, CancellationToken cancellationToken = default)
    {
        var row = await db.CaiDatHoiVien.FirstOrDefaultAsync(x => x.MaHoiVien == memberId, cancellationToken);
        if (row is null) db.CaiDatHoiVien.Add(row = new CaiDatHoiVien { MaHoiVien = memberId });
        row.NgayHoanCheckIn = today.Date;
        await db.SaveChangesAsync(cancellationToken);
        return OperationResult.Success();
    }

    public async Task<OperationResult<RecoveryAdvice>> SaveDailyCheckInAsync(int memberId, DateTime date, DailyCheckInInput input,
        CancellationToken cancellationToken = default)
    {
        if (input.SleepHours is < 0 or > 16) return OperationResult<RecoveryAdvice>.Failure("Giờ ngủ phải từ 0 đến 16.");
        if (input.Energy is < 1 or > 5 || input.Soreness is < 1 or > 5) return OperationResult<RecoveryAdvice>.Failure("Năng lượng và đau cơ chấm từ 1 đến 5.");
        var health = string.IsNullOrWhiteSpace(input.Health) ? ProgressRules.HealthHealthy : input.Health.Trim();
        if (!ProgressRules.ValidHealthStates.Contains(health, StringComparer.Ordinal))
            return OperationResult<RecoveryAdvice>.Failure("Trạng thái sức khỏe chỉ nhận Khoe, Met hoặc Om.");
        if (input.Mood is < 1 or > 5) return OperationResult<RecoveryAdvice>.Failure("Tâm trạng chấm từ 1 đến 5.");
        if (input.WeightKg is < 20m or > 300m) return OperationResult<RecoveryAdvice>.Failure("Cân nặng phải từ 20 đến 300 kg.");

        var muscleItems = (input.MuscleSoreness ?? []).Select(x => new MuscleSorenessItem(x?.Group?.Trim() ?? string.Empty, x?.Level ?? 0)).ToList();
        if (muscleItems.Any(x => !MuscleGroups.IsValid(x.Group) || x.Level is < 1 or > 5))
            return OperationResult<RecoveryAdvice>.Failure("Nhóm cơ hoặc mức đau (1 đến 5) không hợp lệ.");
        if (muscleItems.Select(x => x.Group).Distinct(StringComparer.Ordinal).Count() != muscleItems.Count)
            return OperationResult<RecoveryAdvice>.Failure("Không được gửi trùng nhóm cơ trong cùng một check-in.");

        var day = date.Date;
        var latestHeight = input.WeightKg is null ? null : await db.ChiSoCoThe.AsNoTracking()
            .Where(x => x.MaHoiVien == memberId)
            .OrderByDescending(x => x.NgayDo)
            .Select(x => (decimal?)x.ChieuCaoCm)
            .FirstOrDefaultAsync(cancellationToken);
        if (input.WeightKg is not null && latestHeight is null)
            return OperationResult<RecoveryAdvice>.Failure("Bạn chưa có chiều cao. Hãy nhập chiều cao trong hồ sơ tập luyện trước, hoặc bỏ trống cân nặng.");
        var row = await db.CheckInNghiNgoi
            .Include(x => x.DauCoTheoNhom)
            .FirstOrDefaultAsync(x => x.MaHoiVien == memberId && x.Ngay == day, cancellationToken);
        if (row is null) db.CheckInNghiNgoi.Add(row = new CheckInNghiNgoi { MaHoiVien = memberId, Ngay = day });
        row.GioNgu = input.SleepHours;
        row.NangLuong = input.Energy;
        row.DauCo = input.Soreness;
        row.SucKhoe = health;
        row.TamTrang = input.Mood;
        row.ThoiDiem = DateTime.UtcNow;

        db.CheckInDauCo.RemoveRange(row.DauCoTheoNhom);
        row.DauCoTheoNhom.Clear();
        foreach (var item in muscleItems)
            row.DauCoTheoNhom.Add(new CheckInDauCo { NhomCo = item.Group, MucDau = item.Level });

        if (input.WeightKg is decimal kg)
        {
            var metric = await db.ChiSoCoThe.FirstOrDefaultAsync(x => x.MaHoiVien == memberId && x.NgayDo == day, cancellationToken);
            if (metric is not null)
            {
                metric.CanNangKg = Math.Round(kg, 1, MidpointRounding.AwayFromZero);
            }
            else
            {
                db.ChiSoCoThe.Add(new ChiSoCoThe
                {
                    MaHoiVien = memberId,
                    NgayDo = day,
                    ChieuCaoCm = latestHeight!.Value,
                    CanNangKg = Math.Round(kg, 1, MidpointRounding.AwayFromZero)
                });
            }
        }

        await db.SaveChangesAsync(cancellationToken);

        var shortSleep = await ParamAsync(ShortSleepHours, cancellationToken);
        var highSoreness = (int)await ParamAsync(HighSoreness, cancellationToken);
        return OperationResult<RecoveryAdvice>.Success(
            ProgressRules.EvaluateAdvice(input.SleepHours, health, input.Soreness, muscleItems, shortSleep, highSoreness));
    }

    public async Task<SevenDayComparison> SevenDayComparisonAsync(int memberId, DateTime today, CancellationToken cancellationToken = default)
    {
        var day = today.Date;
        var from = day.AddDays(-13);
        var toExclusive = day.AddDays(1);

        var completedDates = await MemberSessions(memberId).AsNoTracking()
            .Where(x => x.TrangThai == SessionStatuses.Completed && x.NgayTap >= from && x.NgayTap < toExclusive)
            .Select(x => x.NgayTap)
            .ToListAsync(cancellationToken);

        var volumes = await (
            from d in db.ChiTietBuoiTap.AsNoTracking()
            join s in MemberSessions(memberId) on d.MaBuoiTap equals s.MaBuoiTap
            where !d.LaKhoiDong && d.KhoiLuongKg != null && s.NgayTap >= @from && s.NgayTap < toExclusive
            select new { s.NgayTap, Volume = d.KhoiLuongKg!.Value * d.SoLan })
            .ToListAsync(cancellationToken);

        var weights = await db.ChiSoCoThe.AsNoTracking()
            .Where(x => x.MaHoiVien == memberId && x.NgayDo >= from && x.NgayDo < toExclusive)
            .Select(x => new { x.NgayDo, x.CanNangKg })
            .ToListAsync(cancellationToken);

        return ProgressRules.CompareSevenDays(
            day,
            completedDates,
            volumes.Select(x => (x.NgayTap, x.Volume)),
            weights.Select(x => (x.NgayDo, x.CanNangKg)));
    }

    public async Task<PlanAdherenceSummary> PlanAdherenceAsync(int memberId, DateTime today, CancellationToken cancellationToken = default)
    {
        var plan = await db.KeHoachTapLuyen.AsNoTracking()
            .Where(x => x.MaHoiVien == memberId && x.TrangThai == PlanStatuses.Active)
            .OrderByDescending(x => x.NgayBatDau).ThenByDescending(x => x.MaKeHoach)
            .Select(x => new { x.MaKeHoach, x.TenKeHoach })
            .FirstOrDefaultAsync(cancellationToken);
        if (plan is null) return ProgressRules.EvaluateAdherence(null, today, [], []);

        var sessions = await db.BuoiTap.AsNoTracking()
            .Where(x => x.MaKeHoach == plan.MaKeHoach)
            .Select(x => new { x.NgayTap, Completed = x.TrangThai == SessionStatuses.Completed })
            .ToListAsync(cancellationToken);

        var freezes = await (
            from f in db.BaoLuu.AsNoTracking()
            join r in db.DangKyGoiTap.AsNoTracking() on f.MaDangKy equals r.MaDangKy
            where r.MaHoiVien == memberId && f.TrangThai == FreezeStatuses.Approved
            select new { f.NgayBatDau, f.SoNgay })
            .ToListAsync(cancellationToken);

        return ProgressRules.EvaluateAdherence(
            plan.TenKeHoach,
            today,
            sessions.Select(x => (x.NgayTap, x.Completed)),
            freezes.Select(x => (x.NgayBatDau.Date, x.NgayBatDau.Date.AddDays(x.SoNgay - 1))));
    }

    public async Task<IReadOnlyList<MuscleRecoveryItem>> MuscleRecoveryAsync(int memberId, DateTime today, DateTime nowUtc,
        IWorkoutLogService workoutLog, CancellationToken cancellationToken = default)
    {
        var activities = await workoutLog.MuscleActivityAsync(memberId, nowUtc, 7, cancellationToken);
        var checkIn = await RecoveryAsync(memberId, today.Date, cancellationToken);
        var highSoreness = (int)await ParamAsync(HighSoreness, cancellationToken);
        return ProgressRules.CombineMuscleRecovery(activities, checkIn?.MuscleSoreness, highSoreness);
    }

    public async Task<MemberSettings> SettingsAsync(int memberId, CancellationToken cancellationToken = default) =>
        await db.CaiDatHoiVien.AsNoTracking().Where(x => x.MaHoiVien == memberId)
            .Select(x => new MemberSettings(x.GioNhacNghiNgoi, x.BatNhacNghiNgoi, x.BatDinhDuong, x.NgayHoanCheckIn)).FirstOrDefaultAsync(cancellationToken)
        ?? new MemberSettings(new TimeOnly(7, 0), true, false, null);

    public async Task<OperationResult> SaveSettingsAsync(int memberId, MemberSettings settings, CancellationToken cancellationToken = default)
    {
        var row = await db.CaiDatHoiVien.FirstOrDefaultAsync(x => x.MaHoiVien == memberId, cancellationToken);
        if (row is null) db.CaiDatHoiVien.Add(row = new CaiDatHoiVien { MaHoiVien = memberId });
        row.GioNhacNghiNgoi = settings.ReminderTime;
        row.BatNhacNghiNgoi = settings.ReminderOn;
        row.BatDinhDuong = settings.NutritionOn;
        await db.SaveChangesAsync(cancellationToken);
        return OperationResult.Success();
    }
}
