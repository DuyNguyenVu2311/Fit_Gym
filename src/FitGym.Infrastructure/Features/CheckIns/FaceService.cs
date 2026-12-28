using System.Runtime.InteropServices;
using FitGym.Application.Common;
using FitGym.Application.Features.CheckIns;
using FitGym.Application.Features.Members;
using FitGym.Application.Models;
using FitGym.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;

namespace FitGym.Infrastructure.Features.CheckIns;

public sealed class FaceService(FitGymDbContext db, IFaceEmbedder embedder, FaceSettings settings) : IFaceService
{
    private static float Cosine(float[] a, float[] b)
    {
        var sum = 0f;
        for (var i = 0; i < a.Length; i++) sum += a[i] * b[i];
        return sum;
    }

    private static float[] Normalize(float[] v)
    {
        var norm = MathF.Sqrt(v.Sum(x => x * x));
        return norm == 0 ? v : v.Select(x => x / norm).ToArray();
    }

    public async Task<FaceStatus> GetStatusAsync(int memberId, CancellationToken cancellationToken = default)
    {
        var face = await db.DuLieuKhuonMat.AsNoTracking()
            .FirstOrDefaultAsync(x => x.MaHoiVien == memberId && x.DangHoatDong, cancellationToken);
        var consent = await db.DongYSinhTracHoc.AsNoTracking()
            .AnyAsync(x => x.MaHoiVien == memberId && x.NgayRutLai == null, cancellationToken);
        return new FaceStatus(face is not null, consent, face?.NgayTao);
    }

    public async Task<OperationResult> EnrollAsync(int memberId, IReadOnlyList<byte[]> images, string consentVersion, CancellationToken cancellationToken = default)
    {
        if (images.Count != 3) return OperationResult.Failure("Cần đúng 3 ảnh khuôn mặt.");
        if (string.IsNullOrWhiteSpace(consentVersion)) return OperationResult.Failure("Thiếu phiên bản nội dung đồng ý.");
        var vectors = new List<float[]>();
        for (var i = 0; i < images.Count; i++)
        {
            var scan = embedder.Embed(images[i]);
            if (scan.Status == FaceScanStatus.NoFace) return OperationResult.Failure($"Ảnh {i + 1}: không thấy khuôn mặt.");
            if (scan.Status == FaceScanStatus.MultipleFaces) return OperationResult.Failure($"Ảnh {i + 1}: có nhiều hơn một khuôn mặt.");
            vectors.Add(scan.Vector);
        }
        // Every pair must match: a mean-based check lets one stranger in among two photos of the same person.
        for (var i = 0; i < vectors.Count; i++)
            for (var j = i + 1; j < vectors.Count; j++)
                if (Cosine(vectors[i], vectors[j]) < settings.MatchThreshold)
                    return OperationResult.Failure("Các ảnh không cùng một người, hãy chụp lại.");
        var mean = Normalize(Enumerable.Range(0, vectors[0].Length).Select(d => vectors.Average(v => v[d])).ToArray());

        // Prevent two active accounts from sharing the same biometric identity (same active filter as IdentifyAsync).
        // shortcut: concurrent enrollments of the same face within the same millisecond can pass together; fine for single-gym traffic.
        var version = embedder.ModelVersion;
        var otherVectors = await (from f in db.DuLieuKhuonMat.AsNoTracking()
                                  join m in db.HoiVien.AsNoTracking() on f.MaHoiVien equals m.MaHoiVien
                                  where f.MaHoiVien != memberId && f.DangHoatDong && f.PhienBanMoHinh == version &&
                                        m.TrangThai == MemberStatuses.Active &&
                                        db.DongYSinhTracHoc.Any(c => c.MaHoiVien == m.MaHoiVien && c.NgayRutLai == null)
                                  select f.VectorKhuonMat).ToListAsync(cancellationToken);
        var expectedBytes = mean.Length * sizeof(float);
        foreach (var raw in otherVectors)
        {
            if (raw.Length == expectedBytes && Cosine(mean, MemoryMarshal.Cast<byte, float>(raw).ToArray()) >= settings.MatchThreshold)
                return OperationResult.Failure("Khuôn mặt này đã được đăng ký cho một tài khoản hội viên khác. Vui lòng liên hệ quầy nếu cần hỗ trợ.");
        }

        var row = await db.DuLieuKhuonMat.FirstOrDefaultAsync(x => x.MaHoiVien == memberId, cancellationToken);
        if (row is null)
        {
            row = new DuLieuKhuonMat { MaHoiVien = memberId };
            db.DuLieuKhuonMat.Add(row);
        }
        row.VectorKhuonMat = MemoryMarshal.AsBytes(mean.AsSpan()).ToArray();
        row.PhienBanMoHinh = embedder.ModelVersion;
        row.NgayTao = DateTime.UtcNow;
        row.DangHoatDong = true;
        if (!await db.DongYSinhTracHoc.AnyAsync(x => x.MaHoiVien == memberId && x.NgayRutLai == null, cancellationToken))
            db.DongYSinhTracHoc.Add(new DongYSinhTracHoc { MaHoiVien = memberId, NgayDongY = DateTime.UtcNow, PhienBanNoiDung = consentVersion.Trim() });
        await db.SaveChangesAsync(cancellationToken);
        return OperationResult.Success();
    }

    public async Task<OperationResult> WithdrawAsync(int memberId, CancellationToken cancellationToken = default)
    {
        await db.DuLieuKhuonMat.Where(x => x.MaHoiVien == memberId).ExecuteDeleteAsync(cancellationToken);
        await db.DongYSinhTracHoc.Where(x => x.MaHoiVien == memberId && x.NgayRutLai == null)
            .ExecuteUpdateAsync(x => x.SetProperty(c => c.NgayRutLai, DateTime.UtcNow), cancellationToken);
        return OperationResult.Success();
    }

    public async Task<OperationResult<FaceMatch>> IdentifyAsync(byte[] image, CancellationToken cancellationToken = default)
    {
        var scan = embedder.Embed(image);
        if (scan.Status == FaceScanStatus.NoFace) return OperationResult<FaceMatch>.Failure("Không thấy khuôn mặt.");
        if (scan.Status == FaceScanStatus.MultipleFaces) return OperationResult<FaceMatch>.Failure("Mỗi lần chỉ một người đứng trước máy quét.");
        var version = embedder.ModelVersion;
        // shortcut: linear scan over all enrolled vectors, fine for one gym (hundreds of members); use a vector index beyond that.
        var candidates = await (from f in db.DuLieuKhuonMat.AsNoTracking()
                                join m in db.HoiVien.AsNoTracking() on f.MaHoiVien equals m.MaHoiVien
                                where f.DangHoatDong && f.PhienBanMoHinh == version && m.TrangThai == MemberStatuses.Active &&
                                      db.DongYSinhTracHoc.Any(c => c.MaHoiVien == m.MaHoiVien && c.NgayRutLai == null)
                                select new { m.MaHoiVien, m.HoTen, f.VectorKhuonMat }).ToListAsync(cancellationToken);
        var best = candidates
            .Where(c => c.VectorKhuonMat.Length == scan.Vector.Length * sizeof(float))
            .Select(c => (c.MaHoiVien, c.HoTen, Score: Cosine(scan.Vector, MemoryMarshal.Cast<byte, float>(c.VectorKhuonMat).ToArray())))
            .OrderByDescending(c => c.Score)
            .FirstOrDefault();
        return best.HoTen is not null && best.Score >= settings.MatchThreshold
            ? OperationResult<FaceMatch>.Success(new FaceMatch(best.MaHoiVien, best.HoTen, best.Score))
            : OperationResult<FaceMatch>.Failure("Không nhận ra khuôn mặt.");
    }
}
