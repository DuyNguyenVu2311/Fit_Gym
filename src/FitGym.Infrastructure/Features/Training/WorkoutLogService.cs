using FitGym.Application.Common;
using FitGym.Application.Features.Training;
using FitGym.Application.Models;
using FitGym.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;

namespace FitGym.Infrastructure.Features.Training;

public sealed class WorkoutLogService(FitGymDbContext db) : IWorkoutLogService
{
    private const string NotFound = "Không tìm thấy buổi tập.";

    // Sessions of applied or ended plans owned by the member; suggestions have no sessions.
    private IQueryable<BuoiTap> OwnedSessions(int memberId) =>
        from s in db.BuoiTap
        join p in db.KeHoachTapLuyen on s.MaKeHoach equals p.MaKeHoach
        where p.MaHoiVien == memberId && (p.TrangThai == PlanStatuses.Active || p.TrangThai == PlanStatuses.Ended)
        select s;

    public async Task<SessionLog?> GetLogAsync(int memberId, int sessionId, CancellationToken cancellationToken = default)
    {
        var session = await OwnedSessions(memberId).AsNoTracking().FirstOrDefaultAsync(x => x.MaBuoiTap == sessionId, cancellationToken);
        if (session is null) return null;
        var weekday = ((int)session.NgayTap.DayOfWeek + 6) % 7 + 1;
        var planned = await db.ChiTietKeHoach.AsNoTracking()
            .Where(x => x.MaKeHoach == session.MaKeHoach && x.ThuTrongTuan == weekday)
            .OrderBy(x => x.ThuTu).ToListAsync(cancellationToken);
        var logged = await db.ChiTietBuoiTap.AsNoTracking().Where(x => x.MaBuoiTap == sessionId).ToListAsync(cancellationToken);
        var ids = planned.Select(x => x.MaBaiTap).Concat(logged.Select(x => x.MaBaiTap)).Distinct().ToList();
        var exercises = await db.BaiTap.AsNoTracking().Where(x => ids.Contains(x.MaBaiTap)).ToDictionaryAsync(x => x.MaBaiTap, cancellationToken);
        var rows = new List<ExerciseLog>();
        foreach (var id in ids)
        {
            var exercise = exercises[id];
            var plan = planned.FirstOrDefault(x => x.MaBaiTap == id);
            var timed = exercise.LoaiDoLuong == "ThoiGian";
            rows.Add(new ExerciseLog(
                id, exercise.TenBaiTap, exercise.NhomCoChinh, exercise.LoaiDoLuong, exercise.CoTa,
                plan?.SoHiep ?? 3,
                timed ? null : plan?.SoLan ?? 10,
                timed ? plan?.ThoiGianGiay ?? 30 : null,
                plan?.NghiGiay ?? 60,
                logged.Where(x => x.MaBaiTap == id).OrderBy(x => x.HiepSo).Select(ToSet).ToList(),
                await PreviousAsync(memberId, sessionId, id, cancellationToken),
                exercise.HoTroAI));
        }
        return new SessionLog(session.MaBuoiTap, session.NgayTap, session.TrangThai, rows);
    }

    // Sets of the exercise from the member's most recently logged other session.
    private async Task<IReadOnlyList<LoggedSet>> PreviousAsync(int memberId, int sessionId, int exerciseId, CancellationToken cancellationToken)
    {
        var owned = OwnedSessions(memberId).Select(x => x.MaBuoiTap);
        var lastSession = await db.ChiTietBuoiTap.AsNoTracking()
            .Where(x => x.MaBaiTap == exerciseId && x.MaBuoiTap != sessionId && owned.Contains(x.MaBuoiTap))
            .GroupBy(x => x.MaBuoiTap)
            .Select(g => new { g.Key, Last = g.Max(x => x.ThoiDiem) })
            .OrderByDescending(x => x.Last).ThenByDescending(x => x.Key)
            .Select(x => (int?)x.Key).FirstOrDefaultAsync(cancellationToken);
        if (lastSession is null) return [];
        return (await db.ChiTietBuoiTap.AsNoTracking()
            .Where(x => x.MaBuoiTap == lastSession && x.MaBaiTap == exerciseId)
            .OrderBy(x => x.HiepSo).ToListAsync(cancellationToken)).Select(ToSet).ToList();
    }

    public async Task<OperationResult> SaveSetAsync(int memberId, int sessionId, LoggedSet set, CancellationToken cancellationToken = default)
    {
        if (!await OwnedSessions(memberId).AnyAsync(x => x.MaBuoiTap == sessionId, cancellationToken)) return OperationResult.Failure(NotFound);
        var exercise = await db.BaiTap.AsNoTracking().FirstOrDefaultAsync(x => x.MaBaiTap == set.ExerciseId, cancellationToken);
        if (exercise is null) return OperationResult.Failure("Không tìm thấy bài tập.");
        if (set.SetNumber is < 1 or > 20) return OperationResult.Failure("Số hiệp không hợp lệ.");
        var timed = exercise.LoaiDoLuong == "ThoiGian";
        if (timed && (set.Seconds is null or < 0 or > 3600 || set.Reps is not null))
            return OperationResult.Failure("Bài này ghi theo số giây.");
        if (!timed && (set.Reps is null or < 0 or > 500 || set.Seconds is not null))
            return OperationResult.Failure("Bài này ghi theo số lần.");
        if (set.WeightKg is < 0 or > 1000) return OperationResult.Failure("Khối lượng không hợp lệ.");
        var row = await db.ChiTietBuoiTap.FirstOrDefaultAsync(
            x => x.MaBuoiTap == sessionId && x.MaBaiTap == set.ExerciseId && x.HiepSo == set.SetNumber, cancellationToken);
        if (row is null)
        {
            row = new ChiTietBuoiTap { MaBuoiTap = sessionId, MaBaiTap = set.ExerciseId, HiepSo = set.SetNumber };
            db.ChiTietBuoiTap.Add(row);
        }
        row.SoLan = set.Reps;
        row.ThoiGianGiay = set.Seconds;
        row.KhoiLuongKg = exercise.CoTa ? set.WeightKg : null;
        row.ThoiDiem = DateTime.UtcNow;
        await db.SaveChangesAsync(cancellationToken);
        return OperationResult.Success();
    }

    public async Task<OperationResult> DeleteSetAsync(int memberId, int sessionId, int exerciseId, int setNumber, CancellationToken cancellationToken = default)
    {
        if (!await OwnedSessions(memberId).AnyAsync(x => x.MaBuoiTap == sessionId, cancellationToken)) return OperationResult.Failure(NotFound);
        var row = await db.ChiTietBuoiTap.FirstOrDefaultAsync(
            x => x.MaBuoiTap == sessionId && x.MaBaiTap == exerciseId && x.HiepSo == setNumber, cancellationToken);
        if (row is not null)
        {
            db.ChiTietBuoiTap.Remove(row);
            await db.SaveChangesAsync(cancellationToken);
        }
        return OperationResult.Success();
    }

    public async Task<OperationResult<SessionSummary>> FinishAsync(int memberId, int sessionId, DateTime startedUtc, CancellationToken cancellationToken = default)
    {
        var session = await OwnedSessions(memberId).FirstOrDefaultAsync(x => x.MaBuoiTap == sessionId, cancellationToken);
        if (session is null) return OperationResult<SessionSummary>.Failure(NotFound);
        var sets = await db.ChiTietBuoiTap.AsNoTracking().Where(x => x.MaBuoiTap == sessionId).ToListAsync(cancellationToken);
        if (sets.Count == 0) return OperationResult<SessionSummary>.Failure("Chưa ghi hiệp nào.");
        var minutes = (int)Math.Clamp(Math.Round((DateTime.UtcNow - startedUtc).TotalMinutes), 1, 300);
        session.TrangThai = SessionStatuses.Completed;
        session.ThoiLuongPhut = minutes;
        await db.SaveChangesAsync(cancellationToken);

        var volume = sets.Where(x => x.KhoiLuongKg is not null && x.SoLan is not null).Sum(x => x.KhoiLuongKg!.Value * x.SoLan!.Value);
        var records = new List<string>();
        var owned = OwnedSessions(memberId).Select(x => x.MaBuoiTap);
        foreach (var group in sets.GroupBy(x => x.MaBaiTap))
        {
            var earlier = await db.ChiTietBuoiTap.AsNoTracking()
                .Where(x => x.MaBaiTap == group.Key && x.MaBuoiTap != sessionId && owned.Contains(x.MaBuoiTap))
                .ToListAsync(cancellationToken);
            // A first-ever attempt is a baseline, not a record.
            if (earlier.Count == 0 || group.Max(Best) <= earlier.Max(Best)) continue;
            records.Add(await db.BaiTap.Where(x => x.MaBaiTap == group.Key).Select(x => x.TenBaiTap).FirstAsync(cancellationToken));
        }
        return OperationResult<SessionSummary>.Success(new SessionSummary(sessionId, sets.Count, volume, minutes, records));
    }

    public async Task<OperationResult<int>> SaveAnalysisAsync(int memberId, int sessionId, AnalysisInput input, CancellationToken cancellationToken = default)
    {
        var log = await GetLogAsync(memberId, sessionId, cancellationToken);
        if (log is null) return OperationResult<int>.Failure(NotFound);
        var exercise = log.Exercises.FirstOrDefault(x => x.ExerciseId == input.ExerciseId);
        if (exercise is null) return OperationResult<int>.Failure("Bài tập không thuộc buổi tập này.");
        if (!exercise.SupportsAi) return OperationResult<int>.Failure("Bài này chưa hỗ trợ phân tích AI.");
        if (input.Reps is < 0 or > 500 || input.Confidence is < 0 or > 1)
            return OperationResult<int>.Failure("Số lần hoặc độ tin cậy không hợp lệ.");
        if (string.IsNullOrWhiteSpace(input.ModelVersion) || input.ModelVersion.Length > 100 || input.Note?.Length > 2000)
            return OperationResult<int>.Failure("Phiên bản mô hình hoặc nhận xét không hợp lệ.");
        var row = new KetQuaPhanTichAI
        {
            MaBuoiTap = sessionId,
            MaBaiTap = input.ExerciseId,
            SoLanDemDuoc = input.Reps,
            DoTinCay = Math.Round(input.Confidence, 4),
            NhanXet = string.IsNullOrWhiteSpace(input.Note) ? null : input.Note.Trim(),
            PhienBanMoHinh = input.ModelVersion.Trim(),
            NgayPhanTich = DateTime.UtcNow
        };
        db.KetQuaPhanTichAI.Add(row);
        await db.SaveChangesAsync(cancellationToken);
        return OperationResult<int>.Success(row.MaPhanTich);
    }

    private sealed record SetRow(int SessionId, DateTime Date, int ExerciseId, string Name, string Group, string Measure, bool UsesWeight,
        int? Reps, int? Seconds, decimal? Kg, DateTime At);

    private Task<List<SetRow>> MemberSetsAsync(int memberId, CancellationToken cancellationToken) =>
        (from d in db.ChiTietBuoiTap.AsNoTracking()
         join s in OwnedSessions(memberId) on d.MaBuoiTap equals s.MaBuoiTap
         join e in db.BaiTap.AsNoTracking() on d.MaBaiTap equals e.MaBaiTap
         select new SetRow(s.MaBuoiTap, s.NgayTap, e.MaBaiTap, e.TenBaiTap, e.NhomCoChinh, e.LoaiDoLuong, e.CoTa,
             d.SoLan, d.ThoiGianGiay, d.KhoiLuongKg, d.ThoiDiem)).ToListAsync(cancellationToken);

    private static decimal Volume(IEnumerable<SetRow> rows) => rows.Sum(x => (x.Kg ?? 0) * (x.Reps ?? 0));

    public async Task<ProgressSummary> SummaryAsync(int memberId, DateTime today, int weeks, CancellationToken cancellationToken = default)
    {
        var current = today.Date.AddDays(-(((int)today.DayOfWeek + 6) % 7));
        var first = current.AddDays(-7 * (weeks - 1));
        var end = current.AddDays(7);
        var sets = await MemberSetsAsync(memberId, cancellationToken);
        var done = await OwnedSessions(memberId).AsNoTracking()
            .Where(x => x.TrangThai == SessionStatuses.Completed && x.NgayTap >= first && x.NgayTap < end)
            .Select(x => x.NgayTap).ToListAsync(cancellationToken);
        var rows = Enumerable.Range(0, weeks).Select(i => first.AddDays(7 * i)).Select(w => new WeekProgress(w,
            done.Count(d => d >= w && d < w.AddDays(7)),
            Volume(sets.Where(x => x.Date >= w && x.Date < w.AddDays(7))))).ToList();
        var records = sets.GroupBy(x => x.ExerciseId).Select(g =>
        {
            var timed = g.First().Measure == "ThoiGian";
            var weighted = !timed && g.Any(x => x.Kg > 0);
            var best = timed ? g.MaxBy(x => x.Seconds ?? 0)! : weighted ? g.MaxBy(x => x.Kg ?? 0)! : g.MaxBy(x => x.Reps ?? 0)!;
            return new ExerciseRecord(g.Key, best.Name, best.Measure, weighted ? best.Kg : null,
                timed ? null : best.Reps, timed ? best.Seconds : null, best.Date);
        }).OrderBy(x => x.Name, StringComparer.Ordinal).ToList();
        return new ProgressSummary(rows, records);
    }

    public async Task<IReadOnlyList<ExerciseHistoryPoint>> HistoryAsync(int memberId, int exerciseId, CancellationToken cancellationToken = default) =>
        (await MemberSetsAsync(memberId, cancellationToken)).Where(x => x.ExerciseId == exerciseId)
            .GroupBy(x => (x.SessionId, x.Date))
            .Select(g => new ExerciseHistoryPoint(g.Key.SessionId, g.Key.Date, g.Count(), g.Max(x => x.Kg), g.Max(x => x.Reps),
                g.Max(x => x.Seconds), Volume(g)))
            .OrderBy(x => x.Date).ThenBy(x => x.SessionId).ToList();

    public async Task<IReadOnlyList<MuscleActivity>> MuscleActivityAsync(int memberId, DateTime nowUtc, int days, CancellationToken cancellationToken = default)
    {
        var sets = (await MemberSetsAsync(memberId, cancellationToken)).Where(x => x.At <= nowUtc).ToList();
        return MuscleGroups.All.Select(group =>
        {
            var mine = sets.Where(x => x.Group == group).ToList();
            DateTime? last = mine.Count == 0 ? null : mine.Max(x => x.At);
            var hours = last is null ? double.MaxValue : (nowUtc - last.Value).TotalHours;
            return new MuscleActivity(group, mine.Count(x => x.At >= nowUtc.AddDays(-days)), last,
                hours < 48 ? "VuaTap" : hours <= 96 ? "DangHoiPhuc" : "SanSang");
        }).ToList();
    }

    // Weighted sets compare kg, bodyweight sets compare reps, timed sets compare seconds.
    private static decimal Best(ChiTietBuoiTap x) => x.KhoiLuongKg ?? x.SoLan ?? x.ThoiGianGiay ?? 0;

    private static LoggedSet ToSet(ChiTietBuoiTap x) => new(x.MaBaiTap, x.HiepSo, x.SoLan, x.ThoiGianGiay, x.KhoiLuongKg);
}
