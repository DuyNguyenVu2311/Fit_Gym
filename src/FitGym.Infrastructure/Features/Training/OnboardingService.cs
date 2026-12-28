using FitGym.Application.Common;
using FitGym.Application.Features.Training;
using FitGym.Application.Models;
using FitGym.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;

namespace FitGym.Infrastructure.Features.Training;

public sealed class OnboardingService(FitGymDbContext db, ITrainingFoundationService foundation) : IOnboardingService
{
    private Task<ChiSoCoThe?> LatestMetricAsync(int memberId, CancellationToken cancellationToken) =>
        db.ChiSoCoThe.Where(x => x.MaHoiVien == memberId).OrderByDescending(x => x.NgayDo).FirstOrDefaultAsync(cancellationToken);

    public async Task<OnboardingProfile> GetAsync(int memberId, DateTime today, CancellationToken cancellationToken = default)
    {
        var member = await db.HoiVien.AsNoTracking().FirstAsync(x => x.MaHoiVien == memberId, cancellationToken);
        var profile = await db.HoSoTapLuyen.AsNoTracking().FirstOrDefaultAsync(x => x.MaHoiVien == memberId, cancellationToken);
        var metric = await LatestMetricAsync(memberId, cancellationToken);
        var birthYear = member.NgaySinh?.Year;
        // The rows carry no order, so both lists follow the fixed option order.
        var equipment = profile?.DaKhaiBaoDungCu == true ? EquipmentCodes.All.Where(x => profile.DungCu.Any(d => d.MaDungCu == x)).ToList() : null;
        var focus = MuscleGroups.All.Where(x => profile?.NhomCoUuTien.Any(g => g.NhomCo == x) == true).ToList();
        var missing = new List<string>();
        void Need(bool answered, string key) { if (!answered) missing.Add(key); }
        Need(member.GioiTinh is not null, "gender");
        Need(birthYear is not null, "birthYear");
        Need(metric is not null, "height");
        Need(metric is not null, "weight");
        Need(profile is not null, "level");
        Need(profile?.NoiTap is not null, "place");
        Need(equipment is not null, "equipment");
        Need(profile is not null, "goal");
        Need(profile is not null, "schedule");
        return new OnboardingProfile(profile is not null, member.GioiTinh, birthYear, metric?.ChieuCaoCm, metric?.CanNangKg,
            profile?.TrinhDo, profile?.NoiTap, equipment, profile?.MucTieu, focus, profile?.SoNgayTuan,
            profile?.SoPhutBuoi, profile?.DieuKienTap, profile?.CanNangMucTieuKg,
            Tdee.Estimate(member.GioiTinh, today.Year - birthYear, metric?.ChieuCaoCm, metric?.CanNangKg, profile?.SoNgayTuan), missing);
    }

    private static string? Validate(OnboardingUpdate u, DateTime today)
    {
        if (u.Gender is not null && !OnboardingOptions.Genders.Contains(u.Gender)) return "Giới tính không hợp lệ.";
        if (u.BirthYear is not null && today.Year - u.BirthYear is < 14 or > 90) return "Tuổi phải từ 14 đến 90.";
        if (u.HeightCm is < 50 or > 250) return "Chiều cao phải từ 50 đến 250 cm.";
        if (u.WeightKg is < 20 or > 300) return "Cân nặng phải từ 20 đến 300 kg.";
        if (u.TargetWeightKg is < 20 or > 300) return "Cân nặng mục tiêu phải từ 20 đến 300 kg.";
        if (u.Level is not null && !OnboardingOptions.Levels.Contains(u.Level)) return "Kinh nghiệm không hợp lệ.";
        if (u.Goal is not null && !OnboardingOptions.Goals.Contains(u.Goal)) return "Mục tiêu không hợp lệ.";
        if (u.Place is not null && !OnboardingOptions.Places.Contains(u.Place)) return "Nơi tập không hợp lệ.";
        if (u.Equipment?.Any(x => !EquipmentCodes.All.Contains(x)) == true) return "Dụng cụ không hợp lệ.";
        if (u.FocusGroups is not null && (u.FocusGroups.Count > 3 || u.FocusGroups.Any(x => !MuscleGroups.IsValid(x))))
            return "Chọn tối đa 3 nhóm cơ trong danh sách.";
        if (u.Conditions?.Length > 500) return "Lưu ý sức khỏe tối đa 500 ký tự.";
        return null;
    }

    public async Task<OperationResult> SaveAsync(int memberId, OnboardingUpdate u, DateTime today, CancellationToken cancellationToken = default)
    {
        if (Validate(u, today) is { } error) return OperationResult.Failure(error);
        var member = await db.HoiVien.FirstOrDefaultAsync(x => x.MaHoiVien == memberId, cancellationToken);
        if (member is null) return OperationResult.Failure("Không tìm thấy hội viên.");
        var profile = await db.HoSoTapLuyen.AsNoTracking().FirstOrDefaultAsync(x => x.MaHoiVien == memberId, cancellationToken);
        if (profile is null && (u.Goal is null || u.Level is null || u.DaysPerWeek is null || u.MinutesPerSession is null))
            return OperationResult.Failure("Cần trả lời mục tiêu, kinh nghiệm và lịch tập.");

        ChiSoCoThe? latest = null;
        if (u.HeightCm is not null || u.WeightKg is not null)
        {
            latest = await LatestMetricAsync(memberId, cancellationToken);
            if ((u.HeightCm ?? latest?.ChieuCaoCm) is null || (u.WeightKg ?? latest?.CanNangKg) is null)
                return OperationResult.Failure("Cần cả chiều cao và cân nặng.");
        }

        if (profile is null || u.Goal is not null || u.Level is not null || u.DaysPerWeek is not null || u.MinutesPerSession is not null || u.Conditions is not null)
        {
            var conditions = u.Conditions is null ? profile?.DieuKienTap : string.IsNullOrWhiteSpace(u.Conditions) ? null : u.Conditions.Trim();
            var core = await foundation.UpsertProfileAsync(new TrainingProfileRequest(memberId, u.Goal ?? profile!.MucTieu, u.Level ?? profile!.TrinhDo,
                u.DaysPerWeek ?? profile!.SoNgayTuan, u.MinutesPerSession ?? profile!.SoPhutBuoi, conditions), cancellationToken);
            if (!core.Succeeded) return core;
        }

        var row = await db.HoSoTapLuyen.FirstAsync(x => x.MaHoiVien == memberId, cancellationToken);
        if (u.Place is not null) row.NoiTap = u.Place;
        if (u.Equipment is not null)
        {
            row.DaKhaiBaoDungCu = true;
            row.DungCu.RemoveAll(x => !u.Equipment.Contains(x.MaDungCu));
            row.DungCu.AddRange(u.Equipment.Distinct().Except(row.DungCu.Select(x => x.MaDungCu)).Select(x => new HoSoDungCu { MaDungCu = x }).ToList());
        }
        if (u.FocusGroups is not null)
        {
            var groups = u.FocusGroups.Select(x => x.Trim()).Distinct().ToList();
            row.NhomCoUuTien.RemoveAll(x => !groups.Contains(x.NhomCo));
            row.NhomCoUuTien.AddRange(groups.Except(row.NhomCoUuTien.Select(x => x.NhomCo)).Select(x => new HoSoNhomCoUuTien { NhomCo = x }).ToList());
        }
        if (u.TargetWeightKg is not null) row.CanNangMucTieuKg = u.TargetWeightKg;
        if (u.Gender is not null) member.GioiTinh = u.Gender;
        // Keep a full birth date already on file when only the year is asked.
        if (u.BirthYear is not null && member.NgaySinh?.Year != u.BirthYear) member.NgaySinh = new DateTime(u.BirthYear.Value, 1, 1);
        if (u.HeightCm is not null || u.WeightKg is not null)
            Upsert(memberId, today, u.HeightCm ?? latest!.ChieuCaoCm, u.WeightKg ?? latest!.CanNangKg, await TodayMetricAsync(memberId, today, cancellationToken));
        await db.SaveChangesAsync(cancellationToken);
        return OperationResult.Success();
    }

    private Task<ChiSoCoThe?> TodayMetricAsync(int memberId, DateTime date, CancellationToken cancellationToken) =>
        db.ChiSoCoThe.FirstOrDefaultAsync(x => x.MaHoiVien == memberId && x.NgayDo == date.Date, cancellationToken);

    private void Upsert(int memberId, DateTime date, decimal height, decimal weight, ChiSoCoThe? row)
    {
        if (row is null)
        {
            row = new ChiSoCoThe { MaHoiVien = memberId, NgayDo = date.Date };
            db.ChiSoCoThe.Add(row);
        }
        row.ChieuCaoCm = height;
        row.CanNangKg = weight;
    }

    public async Task<IReadOnlyList<BodyMetric>> ListMetricsAsync(int memberId, CancellationToken cancellationToken = default) =>
        await db.ChiSoCoThe.AsNoTracking().Where(x => x.MaHoiVien == memberId).OrderBy(x => x.NgayDo)
            .Select(x => new BodyMetric(x.NgayDo, x.ChieuCaoCm, x.CanNangKg)).ToListAsync(cancellationToken);

    public async Task<OperationResult> AddMetricAsync(int memberId, decimal heightCm, decimal weightKg, DateTime date, CancellationToken cancellationToken = default)
    {
        if (heightCm is < 50 or > 250) return OperationResult.Failure("Chiều cao phải từ 50 đến 250 cm.");
        if (weightKg is < 20 or > 300) return OperationResult.Failure("Cân nặng phải từ 20 đến 300 kg.");
        Upsert(memberId, date, heightCm, weightKg, await TodayMetricAsync(memberId, date, cancellationToken));
        await db.SaveChangesAsync(cancellationToken);
        return OperationResult.Success();
    }
}
