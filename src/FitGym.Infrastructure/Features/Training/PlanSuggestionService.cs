using FitGym.Application.Common;
using FitGym.Application.Features.Training;
using FitGym.Application.Models;
using FitGym.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;

namespace FitGym.Infrastructure.Features.Training;

public sealed class PlanSuggestionService(FitGymDbContext db) : IPlanSuggestionService
{
    public async Task<OperationResult<int>> SuggestAsync(int memberId, DateTime start, DateTime end, CancellationToken cancellationToken = default)
    {
        if (start.Date > end.Date || (end.Date - start.Date).TotalDays > 366)
            return OperationResult<int>.Failure("Khoảng ngày kế hoạch không hợp lệ (tối đa 367 ngày).");
        var profile = await db.HoSoTapLuyen.AsNoTracking().FirstOrDefaultAsync(x => x.MaHoiVien == memberId, cancellationToken);
        if (profile is null) return OperationResult<int>.Failure("Hội viên chưa có hồ sơ mục tiêu tập luyện.");
        var rule = await db.MucTieuTap.AsNoTracking().FirstOrDefaultAsync(x => x.TenMucTieu == profile.MucTieu, cancellationToken);
        if (rule is null) return OperationResult<int>.Failure("Mục tiêu tập luyện không hợp lệ.");
        var days = Math.Min(profile.SoNgayTuan, PlanRuleSettings.MaxDays);
        var schedule = await db.MauLichTap.AsNoTracking().FirstOrDefaultAsync(x => x.SoBuoiTuan == days, cancellationToken);
        if (schedule is null) return OperationResult<int>.Failure("Chưa có lịch mẫu cho số buổi này.");
        var template = await db.MauBaiTap.AsNoTracking().Where(x => x.MaMau == schedule.MaMau).ToListAsync(cancellationToken);
        var library = await db.BaiTap.AsNoTracking().ToListAsync(cancellationToken);
        // Every applied 4-week plan moves the next one to other lifts of the same groups.
        var block = await db.KeHoachTapLuyen.CountAsync(x => x.MaHoiVien == memberId && (x.TrangThai == PlanStatuses.Active || x.TrangThai == PlanStatuses.Ended), cancellationToken);
        var draft = PlanSuggestionRules.Build(profile, rule, template, library, block);
        var details = draft.Exercises;
        if (details.Count == 0) return OperationResult<int>.Failure("Cần ít nhất một bài tập và thời lượng từ 15 phút mỗi buổi.");
        // Only the latest preview is kept; older unapplied suggestions are discarded. One transaction, so a failed insert keeps the old preview.
        await using var transaction = await db.Database.BeginTransactionAsync(cancellationToken);
        var stale = await db.KeHoachTapLuyen.Where(x => x.MaHoiVien == memberId && x.TrangThai == PlanStatuses.Suggested).Select(x => x.MaKeHoach).ToListAsync(cancellationToken);
        db.ChiTietKeHoach.RemoveRange(db.ChiTietKeHoach.Where(x => stale.Contains(x.MaKeHoach)));
        db.KeHoachTapLuyen.RemoveRange(db.KeHoachTapLuyen.Where(x => stale.Contains(x.MaKeHoach)));
        var plan = new KeHoachTapLuyen { MaHoiVien = memberId, TenKeHoach = $"Kế hoạch {profile.MucTieu} · {schedule.TenLich}", NgayBatDau = start.Date, NgayKetThuc = end.Date, TrangThai = PlanStatuses.Suggested, PhutCardioMoiBuoi = draft.CardioMinutes, MaMau = schedule.MaMau };
        db.KeHoachTapLuyen.Add(plan);
        await db.SaveChangesAsync(cancellationToken);
        db.ChiTietKeHoach.AddRange(details.Select(x => new ChiTietKeHoach { MaKeHoach = plan.MaKeHoach, MaBaiTap = x.ExerciseId, ThuTrongTuan = x.Weekday, ThuTu = x.Order, SoHiep = x.Sets, SoLan = x.Reps, SoLanToiDa = x.RepsMax, NghiGiay = x.RestSeconds }));
        await db.SaveChangesAsync(cancellationToken);
        await transaction.CommitAsync(cancellationToken);
        return OperationResult<int>.Success(plan.MaKeHoach);
    }

    public async Task<TrainingPlan?> GetAsync(int id, CancellationToken cancellationToken = default)
    {
        var row = await (from p in db.KeHoachTapLuyen.AsNoTracking()
                         join m in db.HoiVien.AsNoTracking() on p.MaHoiVien equals m.MaHoiVien
                         join profile in db.HoSoTapLuyen.AsNoTracking() on m.MaHoiVien equals profile.MaHoiVien into profiles
                         from profile in profiles.DefaultIfEmpty()
                         where p.MaKeHoach == id
                         select new { Plan = p, m.HoTen, Conditions = profile == null ? null : profile.DieuKienTap }).FirstOrDefaultAsync(cancellationToken);
        if (row is null) return null;
        var details = await (from d in db.ChiTietKeHoach.AsNoTracking()
                             join exercise in db.BaiTap.AsNoTracking() on d.MaBaiTap equals exercise.MaBaiTap
                             where d.MaKeHoach == id
                             orderby d.ThuTrongTuan, d.ThuTu
                             select new PlanExercise(d.MaChiTietKeHoach, d.MaBaiTap, exercise.TenBaiTap, exercise.NhomCoChinh, d.ThuTrongTuan, d.ThuTu, d.SoHiep, d.SoLan, d.SoLanToiDa, d.NghiGiay, null)).ToListAsync(cancellationToken);
        // Session names (Push, Upper A...) come from the template days; a day the member added by hand has none.
        var dayNames = row.Plan.MaMau is int template
            ? await db.MauBuoiTap.AsNoTracking().Where(x => x.MaMau == template).ToDictionaryAsync(x => x.ThuTrongTuan, x => x.TenBuoi, cancellationToken)
            : [];
        details = details.Select(x => x with { DayName = dayNames.GetValueOrDefault(x.Weekday) }).ToList();
        return new TrainingPlan(id, row.Plan.MaHoiVien, row.HoTen, row.Plan.TenKeHoach, row.Plan.NgayBatDau, row.Plan.NgayKetThuc, row.Plan.TrangThai, row.Conditions, details, row.Plan.PhutCardioMoiBuoi);
    }

    public async Task<TrainingPlan?> GetCurrentAsync(int memberId, DateTime today, CancellationToken cancellationToken = default)
    {
        var id = await db.KeHoachTapLuyen.AsNoTracking().Where(x => x.MaHoiVien == memberId && x.TrangThai == PlanStatuses.Active && x.NgayBatDau <= today.Date && x.NgayKetThuc >= today.Date)
            .OrderByDescending(x => x.NgayBatDau).ThenByDescending(x => x.MaKeHoach).Select(x => x.MaKeHoach).FirstOrDefaultAsync(cancellationToken);
        return id == 0 ? null : await GetAsync(id, cancellationToken);
    }

    public async Task<IReadOnlyList<TrainingPlan>> ListAsync(int memberId, CancellationToken cancellationToken = default)
    {
        var ids = await db.KeHoachTapLuyen.AsNoTracking().Where(x => x.MaHoiVien == memberId).OrderByDescending(x => x.MaKeHoach).Select(x => x.MaKeHoach).ToListAsync(cancellationToken);
        var plans = new List<TrainingPlan>();
        foreach (var id in ids) plans.Add((await GetAsync(id, cancellationToken))!);
        return plans;
    }

    public async Task<OperationResult> EditAsync(int id, IReadOnlyList<PlanExerciseEdit> exercises, CancellationToken cancellationToken = default)
    {
        var plan = await db.KeHoachTapLuyen.FindAsync([id], cancellationToken);
        if (plan is null) return OperationResult.Failure("Không tìm thấy kế hoạch.");
        if (plan.TrangThai != PlanStatuses.Suggested) return OperationResult.Failure("Chỉ sửa kế hoạch chưa duyệt.");
        if (exercises.Count == 0 || exercises.Any(x => x.Weekday is < 1 or > 7 || x.Order < 1 || x.Sets < 1 || x.Reps < 1 || x.RepsMax < x.Reps || x.RepsMax > 100 || x.RestSeconds < 0))
            return OperationResult.Failure("Chi tiết bài tập không hợp lệ.");
        var profile = await db.HoSoTapLuyen.AsNoTracking().FirstOrDefaultAsync(x => x.MaHoiVien == plan.MaHoiVien, cancellationToken);
        if (profile is null || exercises.Select(x => x.Weekday).Distinct().Count() > profile.SoNgayTuan ||
            exercises.GroupBy(x => x.Weekday).Any(x => PlanRuleSettings.SessionMinutes(plan.PhutCardioMoiBuoi, x) > profile.SoPhutBuoi))
            return OperationResult.Failure("Số ngày hoặc thời lượng vượt quá mục tiêu của hội viên.");
        var ids = exercises.Select(x => x.ExerciseId).Distinct().ToList();
        if (await db.BaiTap.CountAsync(x => ids.Contains(x.MaBaiTap), cancellationToken) != ids.Count)
            return OperationResult.Failure("Có bài tập không tồn tại.");
        var existing = await db.ChiTietKeHoach.Where(x => x.MaKeHoach == id).ToListAsync(cancellationToken);
        if (exercises.Any(x => x.Id != 0 && existing.All(y => y.MaChiTietKeHoach != x.Id)) || exercises.GroupBy(x => (x.Weekday, x.Order)).Any(x => x.Count() > 1))
            return OperationResult.Failure("Chi tiết hoặc thứ tự bài tập không hợp lệ.");
        await using var transaction = await db.Database.BeginTransactionAsync(cancellationToken);
        db.ChiTietKeHoach.RemoveRange(existing.Where(x => exercises.All(y => y.Id != x.MaChiTietKeHoach)));
        // Park kept rows on unique negative slots first, so reordering never collides on (MaKeHoach, ThuTrongTuan, ThuTu).
        foreach (var row in existing.Where(x => exercises.Any(y => y.Id == x.MaChiTietKeHoach))) row.ThuTu = -row.MaChiTietKeHoach;
        await db.SaveChangesAsync(cancellationToken);
        foreach (var edit in exercises)
        {
            var row = existing.FirstOrDefault(x => x.MaChiTietKeHoach == edit.Id);
            if (row is null) { row = new ChiTietKeHoach { MaKeHoach = id }; db.ChiTietKeHoach.Add(row); }
            row.MaBaiTap = edit.ExerciseId; row.ThuTrongTuan = edit.Weekday; row.ThuTu = edit.Order;
            row.SoHiep = edit.Sets; row.SoLan = edit.Reps; row.SoLanToiDa = edit.RepsMax; row.NghiGiay = edit.RestSeconds;
        }
        await db.SaveChangesAsync(cancellationToken);
        await transaction.CommitAsync(cancellationToken);
        return OperationResult.Success();
    }

    public async Task<OperationResult> ApplyAsync(int memberId, int id, CancellationToken cancellationToken = default)
    {
        var plan = await db.KeHoachTapLuyen.FirstOrDefaultAsync(x => x.MaKeHoach == id && x.MaHoiVien == memberId, cancellationToken);
        if (plan is null) return OperationResult.Failure("Không tìm thấy kế hoạch.");
        if (plan.TrangThai != PlanStatuses.Suggested) return OperationResult.Failure("Kế hoạch đã được áp dụng.");
        var weekdays = await db.ChiTietKeHoach.AsNoTracking().Where(x => x.MaKeHoach == id).Select(x => x.ThuTrongTuan).Distinct().ToListAsync(cancellationToken);
        if (weekdays.Count == 0) return OperationResult.Failure("Kế hoạch chưa có bài tập.");
        var profile = await db.HoSoTapLuyen.AsNoTracking().FirstOrDefaultAsync(x => x.MaHoiVien == plan.MaHoiVien, cancellationToken);
        if (profile is null) return OperationResult.Failure("Hội viên chưa có hồ sơ mục tiêu.");
        var previous = await db.KeHoachTapLuyen.Where(x => x.MaHoiVien == plan.MaHoiVien && x.MaKeHoach != id && x.TrangThai == PlanStatuses.Active).ToListAsync(cancellationToken);
        foreach (var item in previous) item.TrangThai = PlanStatuses.Ended;
        // Drop the old plan's unstarted sessions so the calendar has one session per day; keep done or analysed ones.
        var previousIds = previous.Select(x => x.MaKeHoach).ToList();
        db.BuoiTap.RemoveRange(db.BuoiTap.Where(x => previousIds.Contains(x.MaKeHoach) && x.NgayTap >= plan.NgayBatDau.Date && x.TrangThai == SessionStatuses.Scheduled
            && !db.KetQuaPhanTichAI.Any(r => r.MaBuoiTap == x.MaBuoiTap)));
        plan.TrangThai = PlanStatuses.Active;
        plan.NgayDuyet = DateTime.UtcNow;
        var day = plan.NgayBatDau.Date;
        while (day <= plan.NgayKetThuc.Date)
        {
            var weekday = ((int)day.DayOfWeek + 6) % 7 + 1;
            if (weekdays.Contains(weekday)) db.BuoiTap.Add(new BuoiTap { MaKeHoach = id, NgayTap = day, ThoiLuongPhut = profile.SoPhutBuoi, TrangThai = SessionStatuses.Scheduled });
            day = day.AddDays(1);
        }
        await db.SaveChangesAsync(cancellationToken);
        return OperationResult.Success();
    }

    public async Task<IReadOnlyList<TrainingSession>> SessionsAsync(int memberId, DateTime startDate, DateTime endDate, CancellationToken cancellationToken = default) =>
        await (from session in db.BuoiTap.AsNoTracking()
               join plan in db.KeHoachTapLuyen.AsNoTracking() on session.MaKeHoach equals plan.MaKeHoach
               where plan.MaHoiVien == memberId && (plan.TrangThai == PlanStatuses.Active || plan.TrangThai == PlanStatuses.Ended) && session.NgayTap >= startDate.Date && session.NgayTap < endDate.Date.AddDays(1)
               orderby session.NgayTap, session.MaBuoiTap
               select new TrainingSession(session.MaBuoiTap, session.MaKeHoach, session.NgayTap, session.ThoiLuongPhut, session.TrangThai, session.GhiChu,
                   db.ChiTietBuoiTap.Count(x => x.MaBuoiTap == session.MaBuoiTap))).ToListAsync(cancellationToken);

    public async Task<TrainingSession?> GetSessionAsync(int memberId, int sessionId, CancellationToken cancellationToken = default) =>
        await (from session in db.BuoiTap.AsNoTracking()
               join plan in db.KeHoachTapLuyen.AsNoTracking() on session.MaKeHoach equals plan.MaKeHoach
               where session.MaBuoiTap == sessionId && plan.MaHoiVien == memberId && (plan.TrangThai == PlanStatuses.Active || plan.TrangThai == PlanStatuses.Ended)
               select new TrainingSession(session.MaBuoiTap, session.MaKeHoach, session.NgayTap, session.ThoiLuongPhut, session.TrangThai, session.GhiChu,
                   db.ChiTietBuoiTap.Count(x => x.MaBuoiTap == session.MaBuoiTap))).FirstOrDefaultAsync(cancellationToken);

    public async Task<OperationResult> CompleteAsync(int memberId, int sessionId, CancellationToken cancellationToken = default)
    {
        var session = await (from s in db.BuoiTap join p in db.KeHoachTapLuyen on s.MaKeHoach equals p.MaKeHoach
                             where s.MaBuoiTap == sessionId && p.MaHoiVien == memberId && (p.TrangThai == PlanStatuses.Active || p.TrangThai == PlanStatuses.Ended) select s).FirstOrDefaultAsync(cancellationToken);
        if (session is null) return OperationResult.Failure("Không tìm thấy buổi tập.");
        if (session.TrangThai != SessionStatuses.Completed && !SessionWindow.IsOpen(session.NgayTap, SessionWindow.Today))
            return OperationResult.Failure(SessionWindow.ClosedMessage);
        if (session.TrangThai != SessionStatuses.Completed) { session.TrangThai = SessionStatuses.Completed; await db.SaveChangesAsync(cancellationToken); }
        return OperationResult.Success();
    }
}
