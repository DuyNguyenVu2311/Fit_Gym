using FitGym.Application.Features.Registrations;
using FitGym.Application.Models;
using FitGym.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;

namespace FitGym.Infrastructure.Features.Members;

/// <summary>
/// A profile becomes a member only once a package payment succeeded. Until then (a new customer waiting on a QR
/// transfer) it is a draft: hidden from member lists, search and check-in, and deleted if the payment never comes.
/// </summary>
public static class MemberDrafts
{
    public static IQueryable<HoiVien> Paid(this IQueryable<HoiVien> members, FitGymDbContext db) =>
        members.Where(m => db.DangKyGoiTap.Any(r => r.MaHoiVien == m.MaHoiVien
            && db.ThanhToan.Any(p => p.MaDangKy == r.MaDangKy && p.TrangThai == PaymentStatuses.Succeeded)));

    public static IQueryable<HoiVien> Drafts(this IQueryable<HoiVien> members, FitGymDbContext db) =>
        members.Where(m => !m.LaHeThong && m.MaTaiKhoan == null
            && !db.KeHoachTapLuyen.Any(k => k.MaHoiVien == m.MaHoiVien)
            && !db.DangKyGoiTap.Any(r => r.MaHoiVien == m.MaHoiVien
                && db.ThanhToan.Any(p => p.MaDangKy == r.MaDangKy && p.TrangThai == PaymentStatuses.Succeeded)));

    /// <summary>Removes draft profiles and everything they own. Call inside the caller's transaction.</summary>
    public static async Task<int> DeleteAsync(FitGymDbContext db, IReadOnlyCollection<int> memberIds, CancellationToken cancellationToken)
    {
        if (memberIds.Count == 0) return 0;
        var registrationIds = db.DangKyGoiTap.Where(r => memberIds.Contains(r.MaHoiVien)).Select(r => r.MaDangKy);
        await db.LichSuCheckIn.Where(x => registrationIds.Contains(x.MaDangKy)).ExecuteDeleteAsync(cancellationToken);
        await db.BaoLuu.Where(x => registrationIds.Contains(x.MaDangKy)).ExecuteDeleteAsync(cancellationToken);
        await db.ThanhToan.Where(x => x.MaDangKy != null && registrationIds.Contains(x.MaDangKy.Value)).ExecuteDeleteAsync(cancellationToken);
        await db.DangKyGoiTap.Where(x => memberIds.Contains(x.MaHoiVien)).ExecuteDeleteAsync(cancellationToken);
        await db.DongYSinhTracHoc.Where(x => memberIds.Contains(x.MaHoiVien)).ExecuteDeleteAsync(cancellationToken);
        await db.DuLieuKhuonMat.Where(x => memberIds.Contains(x.MaHoiVien)).ExecuteDeleteAsync(cancellationToken);
        await db.HoSoTapLuyen.Where(x => memberIds.Contains(x.MaHoiVien)).ExecuteDeleteAsync(cancellationToken);
        return await db.HoiVien.Where(x => memberIds.Contains(x.MaHoiVien)).ExecuteDeleteAsync(cancellationToken);
    }
}
