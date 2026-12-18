using FitGym.Application.Common;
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
            where l.SoLanLoi > 0 && (a.MaHoiVien == memberId || sessions.Contains(a.MaBuoiTap))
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

    public async Task<RecoveryCheckIn?> RecoveryAsync(int memberId, DateTime date, CancellationToken cancellationToken = default) =>
        await db.CheckInNghiNgoi.AsNoTracking().Where(x => x.MaHoiVien == memberId && x.Ngay == date.Date)
            .Select(x => new RecoveryCheckIn(x.Ngay, x.GioNgu, x.NangLuong, x.DauCo)).FirstOrDefaultAsync(cancellationToken);

    public async Task<OperationResult<RecoveryAdvice>> SaveRecoveryAsync(int memberId, DateTime date, decimal sleepHours, int energy, int soreness,
        CancellationToken cancellationToken = default)
    {
        if (sleepHours is < 0 or > 16) return OperationResult<RecoveryAdvice>.Failure("Giờ ngủ phải từ 0 đến 16.");
        if (energy is < 1 or > 5 || soreness is < 1 or > 5) return OperationResult<RecoveryAdvice>.Failure("Năng lượng và đau cơ chấm từ 1 đến 5.");
        var row = await db.CheckInNghiNgoi.FirstOrDefaultAsync(x => x.MaHoiVien == memberId && x.Ngay == date.Date, cancellationToken);
        if (row is null) db.CheckInNghiNgoi.Add(row = new CheckInNghiNgoi { MaHoiVien = memberId, Ngay = date.Date });
        row.GioNgu = sleepHours;
        row.NangLuong = energy;
        row.DauCo = soreness;
        row.ThoiDiem = DateTime.UtcNow;
        await db.SaveChangesAsync(cancellationToken);
        var reduce = sleepHours < await ParamAsync(ShortSleepHours, cancellationToken) || soreness >= await ParamAsync(HighSoreness, cancellationToken);
        return OperationResult<RecoveryAdvice>.Success(reduce
            ? new RecoveryAdvice(true, "Hôm nay nên tập nhẹ hơn: bớt một hiệp mỗi bài hoặc giảm mức tạ.")
            : new RecoveryAdvice(false, "Hồi phục ổn, tập theo kế hoạch."));
    }

    public async Task<MemberSettings> SettingsAsync(int memberId, CancellationToken cancellationToken = default) =>
        await db.CaiDatHoiVien.AsNoTracking().Where(x => x.MaHoiVien == memberId)
            .Select(x => new MemberSettings(x.GioNhacNghiNgoi, x.BatNhacNghiNgoi, x.BatDinhDuong)).FirstOrDefaultAsync(cancellationToken)
        ?? new MemberSettings(new TimeOnly(7, 0), true, false);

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
