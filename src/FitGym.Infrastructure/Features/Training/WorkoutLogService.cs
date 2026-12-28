using System.Text.Json;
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
        var extras = await db.BaiThemBuoiTap.AsNoTracking().Where(x => x.MaBuoiTap == sessionId).OrderBy(x => x.NgayThem).ToListAsync(cancellationToken);
        var ids = planned.Select(x => x.MaBaiTap).Concat(extras.Select(x => x.MaBaiTap)).Concat(logged.Select(x => x.MaBaiTap)).Distinct().ToList();
        var exercises = await db.BaiTap.AsNoTracking().Where(x => ids.Contains(x.MaBaiTap)).ToDictionaryAsync(x => x.MaBaiTap, cancellationToken);
        var rows = new List<ExerciseLog>();
        foreach (var id in ids)
        {
            var exercise = exercises[id];
            var plan = planned.FirstOrDefault(x => x.MaBaiTap == id);
            var extra = extras.FirstOrDefault(x => x.MaBaiTap == id);
            rows.Add(new ExerciseLog(
                id, exercise.TenBaiTap, exercise.NhomCoChinh, exercise.CoTa,
                plan?.SoHiep ?? extra?.SoHiep ?? 3,
                plan?.SoLan ?? extra?.SoLan ?? 10,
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

    // Null when the session can be written to now; otherwise the reason it cannot.
    private async Task<string?> WriteBlockAsync(int memberId, int sessionId, CancellationToken cancellationToken)
    {
        var date = await OwnedSessions(memberId).Where(x => x.MaBuoiTap == sessionId).Select(x => (DateTime?)x.NgayTap).FirstOrDefaultAsync(cancellationToken);
        if (date is null) return NotFound;
        return SessionWindow.IsOpen(date.Value, SessionWindow.Today) ? null : SessionWindow.ClosedMessage;
    }

    public async Task<OperationResult> SaveSetAsync(int memberId, int sessionId, LoggedSet set, CancellationToken cancellationToken = default)
    {
        if (await WriteBlockAsync(memberId, sessionId, cancellationToken) is { } blocked) return OperationResult.Failure(blocked);
        var exercise = await db.BaiTap.AsNoTracking().FirstOrDefaultAsync(x => x.MaBaiTap == set.ExerciseId, cancellationToken);
        if (exercise is null) return OperationResult.Failure("Không tìm thấy bài tập.");
        if (set.SetNumber is < 1 or > 20) return OperationResult.Failure("Số hiệp không hợp lệ.");
        if (set.Reps is < 1 or > 500) return OperationResult.Failure("Số lần của hiệp phải từ 1 đến 500.");
        if (set.WeightKg is < 0 or > 1000) return OperationResult.Failure("Khối lượng không hợp lệ.");
        // 0 kg is allowed (empty bar, bodyweight); a blank weight would drop the set from volume and records.
        if (exercise.CoTa && set.WeightKg is null) return OperationResult.Failure("Nhập số kg của hiệp (0 nếu không thêm tạ).");
        var row = await db.ChiTietBuoiTap.FirstOrDefaultAsync(
            x => x.MaBuoiTap == sessionId && x.MaBaiTap == set.ExerciseId && x.HiepSo == set.SetNumber, cancellationToken);
        if (row is null)
        {
            row = new ChiTietBuoiTap { MaBuoiTap = sessionId, MaBaiTap = set.ExerciseId, HiepSo = set.SetNumber };
            db.ChiTietBuoiTap.Add(row);
        }
        row.SoLan = set.Reps;
        row.KhoiLuongKg = exercise.CoTa ? set.WeightKg : null;
        row.LaKhoiDong = set.Warmup;
        row.ThoiDiem = DateTime.UtcNow;
        await db.SaveChangesAsync(cancellationToken);
        return OperationResult.Success();
    }

    public async Task<OperationResult> DeleteSetAsync(int memberId, int sessionId, int exerciseId, int setNumber, CancellationToken cancellationToken = default)
    {
        if (await WriteBlockAsync(memberId, sessionId, cancellationToken) is { } blocked) return OperationResult.Failure(blocked);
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
        // Finishing again would overwrite the real duration with the time spent reviewing.
        if (session.TrangThai == SessionStatuses.Completed) return OperationResult<SessionSummary>.Failure("Buổi tập này đã kết thúc.");
        if (!SessionWindow.IsOpen(session.NgayTap, SessionWindow.Today)) return OperationResult<SessionSummary>.Failure(SessionWindow.ClosedMessage);
        var sets = await db.ChiTietBuoiTap.AsNoTracking().Where(x => x.MaBuoiTap == sessionId).ToListAsync(cancellationToken);
        if (sets.Count == 0) return OperationResult<SessionSummary>.Failure("Chưa ghi hiệp nào.");
        // From the first saved set or the page opening, whichever is earlier, so leaving and reopening the page keeps the time.
        var started = sets.Min(x => x.ThoiDiem) is var first && first < startedUtc ? first : startedUtc;
        var minutes = (int)Math.Clamp(Math.Round((DateTime.UtcNow - started).TotalMinutes), 1, 300);
        session.TrangThai = SessionStatuses.Completed;
        session.ThoiLuongPhut = minutes;
        await db.SaveChangesAsync(cancellationToken);

        var volume = sets.Where(x => x.KhoiLuongKg is not null && !x.LaKhoiDong).Sum(x => x.KhoiLuongKg!.Value * x.SoLan);
        var records = new List<string>();
        var owned = OwnedSessions(memberId).Select(x => x.MaBuoiTap);
        // Warm-up sets never make a record.
        foreach (var group in sets.Where(x => !x.LaKhoiDong).GroupBy(x => x.MaBaiTap))
        {
            var earlier = await db.ChiTietBuoiTap.AsNoTracking()
                .Where(x => x.MaBaiTap == group.Key && x.MaBuoiTap != sessionId && !x.LaKhoiDong && owned.Contains(x.MaBuoiTap))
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
        return await StoreAnalysisAsync(sessionId, null, input, cancellationToken);
    }

    public async Task<OperationResult<int>> SavePracticeAnalysisAsync(int memberId, AnalysisInput input, CancellationToken cancellationToken = default)
    {
        if (!await db.HoiVien.AnyAsync(x => x.MaHoiVien == memberId, cancellationToken))
            return OperationResult<int>.Failure("Không tìm thấy hội viên.");
        var supportsAi = await db.BaiTap.Where(x => x.MaBaiTap == input.ExerciseId).Select(x => (bool?)x.HoTroAI).FirstOrDefaultAsync(cancellationToken);
        if (supportsAi is null) return OperationResult<int>.Failure("Không tìm thấy bài tập.");
        if (supportsAi == false) return OperationResult<int>.Failure("Bài này chưa hỗ trợ phân tích AI.");
        return await StoreAnalysisAsync(null, memberId, input, cancellationToken);
    }

    // Owner is the session or the member, never both (CK_AI_ChuSoHuu). One SaveChanges is one transaction: the analysis and its fault rows land together or not at all.
    private async Task<OperationResult<int>> StoreAnalysisAsync(int? sessionId, int? memberId, AnalysisInput input, CancellationToken cancellationToken)
    {
        if (input.Reps is < 0 or > 500 || input.Confidence is < 0 or > 1 || input.ManualReps is < 0 or > 500)
            return OperationResult<int>.Failure("Số lần hoặc độ tin cậy không hợp lệ.");
        if (string.IsNullOrWhiteSpace(input.ModelVersion) || input.ModelVersion.Length > 100 || input.Note?.Length > 2000 || input.Device?.Length > 100)
            return OperationResult<int>.Failure("Phiên bản mô hình hoặc nhận xét không hợp lệ.");
        if (input.Fps is <= 0 or > 240) return OperationResult<int>.Failure("FPS phải lớn hơn 0 và không quá 240.");
        var faults = input.Faults ?? [];
        if (faults.Any(f => string.IsNullOrWhiteSpace(f.Code) || f.Code.Trim().Length > 50 || f.Count is < 0 or > 500)
            || faults.Select(f => f.Code.Trim()).Distinct().Count() != faults.Count)
            return OperationResult<int>.Failure("Mã lỗi tư thế không hợp lệ hoặc bị lặp.");
        var codes = faults.Select(f => f.Code.Trim()).ToList();
        if (await db.DanhMucLoiAI.CountAsync(x => codes.Contains(x.MaLoi), cancellationToken) != codes.Count)
            return OperationResult<int>.Failure("Mã lỗi tư thế không có trong danh mục.");
        var reps = input.RepDetails ?? [];
        if (reps.Count > 0 && (reps.Count != input.Reps || reps.Where((r, i) => r.Index != i + 1).Any()))
            return OperationResult<int>.Failure("Chi tiết từng lần không khớp số lần đếm được.");
        if (reps.Any(r => r.KneeDeg is < 0 or > 180 || r.TorsoDeg is < 0 or > 180 || r.HeelRise is < 0 or > 9 || r.ShinDeg is < 0 or > 90 || r.DescentSeconds is < 0 or > 900))
            return OperationResult<int>.Failure("Số đo của một lần tập không hợp lệ.");
        if (await RepFaultErrorAsync(reps, faults, cancellationToken) is { } mismatch) return OperationResult<int>.Failure(mismatch);
        if (input.PainArea is not null && !FormFeedback.PainAreas.Contains(input.PainArea) || input.TiredArea is not null && !FormFeedback.TiredAreas.Contains(input.TiredArea))
            return OperationResult<int>.Failure("Câu trả lời sau hiệp tập không hợp lệ.");
        var row = new KetQuaPhanTichAI
        {
            MaBuoiTap = sessionId,
            MaHoiVien = memberId,
            MaBaiTap = input.ExerciseId,
            SoLanDemDuoc = input.Reps,
            SoLanDemTay = input.ManualReps,
            DoTinCay = Math.Round(input.Confidence, 4),
            Fps = input.Fps is null ? null : Math.Round(input.Fps.Value, 1),
            ThietBi = string.IsNullOrWhiteSpace(input.Device) ? null : input.Device.Trim(),
            NhanXet = string.IsNullOrWhiteSpace(input.Note) ? null : input.Note.Trim(),
            PhienBanMoHinh = input.ModelVersion.Trim(),
            NgayPhanTich = DateTime.UtcNow,
            NoiDau = input.PainArea,
            NoiMoi = input.TiredArea,
            ChiTietLoi = faults.Select(f => new ChiTietLoiAI { MaLoi = f.Code.Trim(), SoLanLoi = f.Count }).ToList(),
            ChiTietLanTap = reps.Select(r => new ChiTietLanTapAI
            {
                LanThu = r.Index,
                GocGoi = Math.Round(r.KneeDeg, 1),
                GocThan = r.TorsoDeg is null ? null : Math.Round(r.TorsoDeg.Value, 1),
                TiLeNhacGot = r.HeelRise is null ? null : Math.Round(r.HeelRise.Value, 4),
                GocOngChan = r.ShinDeg is null ? null : Math.Round(r.ShinDeg.Value, 1),
                GiayXuong = r.DescentSeconds is null ? null : Math.Round(r.DescentSeconds.Value, 2),
                Dat = r.Passed,
                Loi = (r.Faults ?? []).Select(code => new LoiTungLanAI { MaLoi = code }).ToList()
            }).ToList()
        };
        db.KetQuaPhanTichAI.Add(row);
        await db.SaveChangesAsync(cancellationToken);
        return OperationResult<int>.Success(row.MaPhanTich);
    }

    /// <summary>What was found in each rep must agree with its Passed flag and with the totals per rule; null when it does or when nothing was sent.</summary>
    private async Task<string?> RepFaultErrorAsync(IReadOnlyList<AiRepMeasure> reps, IReadOnlyList<AiFaultCount> totals, CancellationToken cancellationToken)
    {
        if (reps.All(r => r.Faults is null)) return null;
        var rules = await db.DanhMucLoiAI.AsNoTracking().ToDictionaryAsync(x => x.MaLoi, StringComparer.OrdinalIgnoreCase, cancellationToken);
        if (reps.Any(r => r.Faults is null || r.Faults.Any(c => c is null || !rules.ContainsKey(c)) || r.Faults.Distinct().Count() != r.Faults.Count))
            return "Mã lỗi của một lần tập không hợp lệ hoặc bị lặp.";
        if (reps.Any(r => r.Passed != r.Faults!.All(c => rules[c].LaGoiY))) return "Lần đạt hay không đạt không khớp lỗi của lần đó.";
        var perRep = reps.SelectMany(r => r.Faults!).GroupBy(c => c).ToDictionary(g => g.Key, g => g.Count());
        // depthLossDeg compares the ends of the set, so no single rep carries it.
        var perSet = totals.Where(t => rules[t.Code.Trim()].ChiSo != "depthLossDeg" && t.Count > 0).ToDictionary(t => t.Code.Trim(), t => t.Count);
        return perRep.Count == perSet.Count && perRep.All(x => perSet.GetValueOrDefault(x.Key) == x.Value) ? null : "Số lần lỗi không khớp chi tiết từng lần.";
    }

    public async Task<AiRuleSet?> AiRulesAsync(int exerciseId, CancellationToken cancellationToken = default)
    {
        var config = await db.CauHinhAIBaiTap.AsNoTracking().FirstOrDefaultAsync(x => x.MaBaiTap == exerciseId, cancellationToken);
        if (config is null || !await db.BaiTap.AnyAsync(x => x.MaBaiTap == exerciseId && x.HoTroAI, cancellationToken)) return null;
        var rules = await db.DanhMucLoiAI.AsNoTracking().Where(x => x.MaBaiTap == exerciseId).OrderBy(x => x.ThuTu).ToListAsync(cancellationToken);
        var codes = rules.Select(x => x.MaLoi).ToList();
        var fixes = await (from f in db.BaiSuaLoi.AsNoTracking()
                           join e in db.BaiTap.AsNoTracking() on f.MaBaiTapSua equals e.MaBaiTap
                           where codes.Contains(f.MaLoi)
                           orderby f.ThuTu
                           select new { f.MaLoi, Fix = new AiFix(e.MaBaiTap, e.TenBaiTap, f.SoHiep, f.SoLan, f.NguonThamKhao) })
            .ToListAsync(cancellationToken);
        return new AiRuleSet(exerciseId, config.PhienBanLuat, config.HuongDanDatMay, config.NhacThuLai, config.DoRoToiThieu, config.CuaSoLamMuot,
            config.GiayMatKhung, config.GocDung, config.GocXuong, config.SoRepLoiToiThieu,
            rules.Select(r => new AiRule(r.MaLoi, r.TenLoi, r.ChiSo, r.DonVi, r.NguongMin, r.NguongMax, r.MucDo, r.LoiKhuyen, r.CauDat,
                r.ChiSoGoc, r.SoRepGop, r.SoRepToiThieu, r.NguonThamKhao,
                fixes.Where(f => f.MaLoi == r.MaLoi).Select(f => f.Fix).ToList(), r.LaGoiY, r.MaLoiKem)).ToList());
    }

    public async Task<OperationResult<int>> AddCorrectiveAsync(int memberId, string faultCode, int exerciseId, DateTime today, CancellationToken cancellationToken = default)
    {
        var fix = await db.BaiSuaLoi.AsNoTracking().FirstOrDefaultAsync(x => x.MaLoi == faultCode && x.MaBaiTapSua == exerciseId, cancellationToken);
        if (fix is null) return OperationResult<int>.Failure("Bài này không phải bài sửa của lỗi đã chọn.");
        // Next coming session of the applied plan; a past, missed session is not "next".
        var next = await OwnedSessions(memberId)
            .Where(x => x.TrangThai == SessionStatuses.Scheduled && x.NgayTap >= today.Date)
            .Join(db.KeHoachTapLuyen.Where(p => p.TrangThai == PlanStatuses.Active), s => s.MaKeHoach, p => p.MaKeHoach, (s, _) => s)
            .OrderBy(x => x.NgayTap).ThenBy(x => x.MaBuoiTap).Select(x => (int?)x.MaBuoiTap).FirstOrDefaultAsync(cancellationToken);
        if (next is null) return OperationResult<int>.Failure("Chưa có buổi tập nào sắp tới.");
        if (!await db.BaiThemBuoiTap.AnyAsync(x => x.MaBuoiTap == next && x.MaBaiTap == exerciseId, cancellationToken))
        {
            db.BaiThemBuoiTap.Add(new BaiThemBuoiTap { MaBuoiTap = next.Value, MaBaiTap = exerciseId, SoHiep = fix.SoHiep, SoLan = fix.SoLan,
                MaLoiNguon = faultCode, NgayThem = DateTime.UtcNow });
            await db.SaveChangesAsync(cancellationToken);
        }
        return OperationResult<int>.Success(next.Value);
    }

    public async Task<IReadOnlyList<AnalysisRecord>> AnalysesAsync(int memberId, int take, CancellationToken cancellationToken = default) =>
        await (from a in db.KetQuaPhanTichAI.AsNoTracking()
               // Left join: a practice run has no session and belongs to the member directly.
               join o in OwnedSessions(memberId) on a.MaBuoiTap equals (int?)o.MaBuoiTap into owned
               from s in owned.DefaultIfEmpty()
               join e in db.BaiTap.AsNoTracking() on a.MaBaiTap equals e.MaBaiTap
               where s != null || a.MaHoiVien == memberId
               orderby a.NgayPhanTich descending, a.MaPhanTich descending
               select new AnalysisRecord(a.MaPhanTich, a.MaBuoiTap, s == null ? null : s.NgayTap, a.NgayPhanTich, a.MaBaiTap, e.TenBaiTap, a.SoLanDemDuoc, a.DoTinCay, a.NhanXet,
                   a.ChiTietLanTap.Any() ? a.ChiTietLanTap.Count(r => r.Dat) : null, a.NoiDau, a.NoiMoi, a.PhienBanMoHinh))
            .Take(Math.Clamp(take, 1, 100)).ToListAsync(cancellationToken);

    private sealed record SetRow(int SessionId, DateTime Date, int ExerciseId, string Name, string Group, bool UsesWeight,
        int Reps, decimal? Kg, DateTime At);

    private Task<List<SetRow>> MemberSetsAsync(int memberId, CancellationToken cancellationToken, int? exerciseId = null) =>
        (from d in db.ChiTietBuoiTap.AsNoTracking()
         join s in OwnedSessions(memberId) on d.MaBuoiTap equals s.MaBuoiTap
         join e in db.BaiTap.AsNoTracking() on d.MaBaiTap equals e.MaBaiTap
         where (exerciseId == null || d.MaBaiTap == exerciseId) && !d.LaKhoiDong
         select new SetRow(s.MaBuoiTap, s.NgayTap, e.MaBaiTap, e.TenBaiTap, e.NhomCoChinh, e.CoTa,
             d.SoLan, d.KhoiLuongKg, d.ThoiDiem)).ToListAsync(cancellationToken);

    private static decimal Volume(IEnumerable<SetRow> rows) => rows.Sum(x => (x.Kg ?? 0) * x.Reps);

    /// <summary>
    /// Brzycki estimate of the one-rep max: kg × 36 / (37 − reps), rounded half up to 0.1 kg.
    /// Null outside 1–10 reps, where rep-based estimates drift (LeSuer et al. 1997); sources in docs/exercise-guides.
    /// </summary>
    public static decimal? Estimated1Rm(decimal? kg, int? reps) =>
        kg > 0 && reps is >= 1 and <= 10 ? Math.Round(kg.Value * 36m / (37 - reps.Value), 1, MidpointRounding.AwayFromZero) : null;

    /// <summary>Groups an exercise works: its guide's primary and secondary muscles, or NhomCoChinh when it has no usable guide.</summary>
    internal static IReadOnlyList<(string Group, bool Primary)> WorkedGroups(string? huongDan, string nhomCoChinh)
    {
        var fallback = new[] { (nhomCoChinh, true) };
        if (string.IsNullOrWhiteSpace(huongDan)) return fallback;
        try
        {
            using var doc = JsonDocument.Parse(huongDan);
            IEnumerable<(string, bool)> Read(string key, bool primary) =>
                doc.RootElement.TryGetProperty(key, out var list) && list.ValueKind == JsonValueKind.Array
                    ? list.EnumerateArray().Select(x => x.ValueKind == JsonValueKind.String ? x.GetString() : null)
                        .Where(x => x is not null && MuscleGroups.GuideMuscles.ContainsKey(x))
                        .Select(x => (MuscleGroups.GuideMuscles[x!], primary)).ToList()
                    : [];
            var groups = Read("primary", true).Concat(Read("secondary", false))
                .GroupBy(x => x.Item1).Select(g => (g.Key, g.Any(x => x.Item2))).ToList();
            return groups.Count == 0 ? fallback : groups;
        }
        catch (JsonException)
        {
            return fallback;
        }
    }

    public async Task<ProgressSummary> SummaryAsync(int memberId, DateTime today, int weeks, CancellationToken cancellationToken = default)
    {
        var current = today.Date.AddDays(-(((int)today.DayOfWeek + 6) % 7));
        var first = current.AddDays(-7 * (weeks - 1));
        var end = current.AddDays(7);
        // shortcut: loads every set of the member because records are all-time; move records to a stored table if this gets slow.
        var sets = await MemberSetsAsync(memberId, cancellationToken);
        var done = await OwnedSessions(memberId).AsNoTracking()
            .Where(x => x.TrangThai == SessionStatuses.Completed && x.NgayTap >= first && x.NgayTap < end)
            .Select(x => x.NgayTap).ToListAsync(cancellationToken);
        var rows = Enumerable.Range(0, weeks).Select(i => first.AddDays(7 * i)).Select(w =>
        {
            var week = sets.Where(x => x.Date >= w && x.Date < w.AddDays(7)).ToList();
            return new WeekProgress(w, done.Count(d => d >= w && d < w.AddDays(7)), Volume(week),
                week.Where(x => !(x.Kg > 0)).Sum(x => x.Reps));
        }).ToList();
        var records = sets.GroupBy(x => x.ExerciseId).Select(g =>
        {
            var weighted = g.Any(x => x.Kg > 0);
            // Weighted: highest estimated 1RM, so 37.5 kg × 10 beats 40 kg × 1; sets past 10 reps fall back to their kg.
            var best = weighted ? g.MaxBy(x => Estimated1Rm(x.Kg, x.Reps) ?? x.Kg ?? 0)! : g.MaxBy(x => x.Reps)!;
            return new ExerciseRecord(g.Key, best.Name, weighted ? best.Kg : null, best.Reps, best.Date,
                weighted ? Estimated1Rm(best.Kg, best.Reps) : null,
                weighted ? g.Max(x => x.Kg) : null, weighted ? g.Max(x => (x.Kg ?? 0) * x.Reps) : null, g.Max(x => x.Reps));
        }).OrderByDescending(x => x.Date).ThenBy(x => x.Name, StringComparer.Ordinal).ToList();
        return new ProgressSummary(rows, records);
    }

    public async Task<IReadOnlyList<ExerciseHistoryPoint>> HistoryAsync(int memberId, int exerciseId, CancellationToken cancellationToken = default) =>
        (await MemberSetsAsync(memberId, cancellationToken, exerciseId))
            .GroupBy(x => (x.SessionId, x.Date))
            .Select(g => new ExerciseHistoryPoint(g.Key.SessionId, g.Key.Date, g.Count(), g.Max(x => x.Kg), g.Max(x => x.Reps), Volume(g)))
            .OrderBy(x => x.Date).ThenBy(x => x.SessionId).ToList();

    public async Task<IReadOnlyList<MuscleActivity>> MuscleActivityAsync(int memberId, DateTime nowUtc, int days, CancellationToken cancellationToken = default)
    {
        var since = nowUtc.AddDays(-days);
        // One row per exercise the member has trained, aggregated in the database.
        var perExercise = await (
            from d in db.ChiTietBuoiTap.AsNoTracking()
            join s in OwnedSessions(memberId) on d.MaBuoiTap equals s.MaBuoiTap
            where d.ThoiDiem <= nowUtc
            group d by d.MaBaiTap into g
            select new { ExerciseId = g.Key, Last = g.Max(x => x.ThoiDiem), Recent = g.Count(x => x.ThoiDiem >= since) })
            .ToListAsync(cancellationToken);
        var ids = perExercise.Select(x => x.ExerciseId).ToList();
        var exercises = await db.BaiTap.AsNoTracking().Where(x => ids.Contains(x.MaBaiTap))
            .ToDictionaryAsync(x => x.MaBaiTap, x => WorkedGroups(x.HuongDan, x.NhomCoChinh), cancellationToken);
        var worked = perExercise.SelectMany(x => exercises[x.ExerciseId].Select(w => (w.Group, w.Primary, x.Last, x.Recent))).ToList();
        return MuscleGroups.All.Select(group =>
        {
            var mine = worked.Where(x => x.Group == group).ToList();
            if (mine.Count == 0) return new MuscleActivity(group, 0, null, "ChuaTap", false);
            var last = mine.Max(x => x.Last);
            var hours = (nowUtc - last).TotalHours;
            return new MuscleActivity(group, mine.Sum(x => x.Recent), last,
                hours < 48 ? "VuaTap" : hours <= 96 ? "DangHoiPhuc" : "SanSang", !mine.Any(x => x.Primary));
        }).ToList();
    }

    // Weighted sets compare kg, bodyweight sets compare reps.
    // Same yardstick as the progress records: estimated 1RM for weighted sets (kg beyond 10 reps), else reps.
    private static decimal Best(ChiTietBuoiTap x) =>
        // KhoiLuongKg is only stored for weighted exercises, so one exercise never mixes kg and plain reps.
        x.KhoiLuongKg is { } kg ? Estimated1Rm(kg, x.SoLan) ?? kg : x.SoLan;

    private static LoggedSet ToSet(ChiTietBuoiTap x) => new(x.MaBaiTap, x.HiepSo, x.SoLan, x.KhoiLuongKg, x.LaKhoiDong);
}
