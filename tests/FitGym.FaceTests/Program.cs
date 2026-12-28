using FitGym.Application.Features.CheckIns;
using FitGym.Application.Models;
using FitGym.Infrastructure.Features.CheckIns;
using FitGym.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;

const string marker = "__FITGYM_FACE_TEST__";
var connectionString = Environment.GetEnvironmentVariable("FITGYM_TEST_CONNECTION")
    ?? throw new InvalidOperationException("FITGYM_TEST_CONNECTION is required: point it at a restored copy, never at FitGymDev.");
var options = new DbContextOptionsBuilder<FitGymDbContext>().UseSqlServer(connectionString).Options;
await using var db = new FitGymDbContext(options);
await CleanupAsync();

try
{
    HoiVien NewMember(string name) => new()
    {
        HoTen = $"{marker} {name}", SoDienThoai = "0900009" + Random.Shared.Next(100, 999), NgayThamGia = DateTime.Today, TrangThai = "HoatDong"
    };
    var anna = NewMember("ANNA");
    var binh = NewMember("BINH");
    var legacy = NewMember("LEGACY");
    db.HoiVien.AddRange(anna, binh, legacy);
    await db.SaveChangesAsync();
    // A sample vector from an older model must never take part in matching.
    db.DuLieuKhuonMat.Add(new DuLieuKhuonMat { MaHoiVien = legacy.MaHoiVien, VectorKhuonMat = new byte[512], PhienBanMoHinh = "old-model", NgayTao = DateTime.UtcNow, DangHoatDong = true });
    db.DongYSinhTracHoc.Add(new DongYSinhTracHoc { MaHoiVien = legacy.MaHoiVien, NgayDongY = DateTime.UtcNow, PhienBanNoiDung = "old" });
    await db.SaveChangesAsync();

    var faces = new FaceService(db, new FakeEmbedder(), new FaceSettings());
    byte[] Face(int person, int noise) => [1, (byte)person, (byte)noise];
    byte[] NoFace() => [0, 0, 0];
    byte[] TwoFaces() => [2, 0, 0];

    var before = await faces.GetStatusAsync(anna.MaHoiVien);
    Ensure(before is { Enrolled: false, ConsentActive: false }, "A new member has no face data and no consent.");
    var tooFew = await faces.EnrollAsync(anna.MaHoiVien, [Face(1, 1), Face(1, 2)], FaceSettings.ConsentVersion);
    Ensure(!tooFew.Succeeded && tooFew.Error == "Cần đúng 3 ảnh khuôn mặt.", "Enrolment needs exactly three samples.");
    var noFace = await faces.EnrollAsync(anna.MaHoiVien, [Face(1, 1), NoFace(), Face(1, 3)], FaceSettings.ConsentVersion);
    Ensure(!noFace.Succeeded && noFace.Error == "Ảnh 2: không thấy khuôn mặt.", "Each sample must show a face.");
    var crowd = await faces.EnrollAsync(anna.MaHoiVien, [Face(1, 1), TwoFaces(), Face(1, 3)], FaceSettings.ConsentVersion);
    Ensure(!crowd.Succeeded && crowd.Error == "Ảnh 2: có nhiều hơn một khuôn mặt.", "Each sample must show exactly one face.");
    var mixed = await faces.EnrollAsync(anna.MaHoiVien, [Face(1, 1), Face(2, 2), Face(1, 3)], FaceSettings.ConsentVersion);
    Ensure(!mixed.Succeeded && mixed.Error == "Các ảnh không cùng một người, hãy chụp lại.", "Samples of different people must be rejected.");
    Ensure(!(await faces.EnrollAsync(anna.MaHoiVien, [Face(1, 1), Face(1, 2), Face(1, 3)], " ")).Succeeded, "Consent text version is required.");
    Ensure(!await db.DuLieuKhuonMat.AnyAsync(x => x.MaHoiVien == anna.MaHoiVien) && !await db.DongYSinhTracHoc.AnyAsync(x => x.MaHoiVien == anna.MaHoiVien),
        "Failed enrolments must store nothing.");

    Ensure((await faces.EnrollAsync(anna.MaHoiVien, [Face(1, 1), Face(1, 2), Face(1, 3)], FaceSettings.ConsentVersion)).Succeeded, "Three samples of one person enrol.");
    var duplicateFace = await faces.EnrollAsync(binh.MaHoiVien, [Face(1, 4), Face(1, 5), Face(1, 6)], FaceSettings.ConsentVersion);
    Ensure(!duplicateFace.Succeeded
        && duplicateFace.Error == "Khuôn mặt này đã được đăng ký cho một tài khoản hội viên khác. Vui lòng liên hệ quầy nếu cần hỗ trợ."
        && !await db.DuLieuKhuonMat.AnyAsync(x => x.MaHoiVien == binh.MaHoiVien)
        && !await db.DongYSinhTracHoc.AnyAsync(x => x.MaHoiVien == binh.MaHoiVien),
        "Enrolling a face already owned by another active member must be rejected without saving anything.");
    Ensure((await faces.EnrollAsync(binh.MaHoiVien, [Face(2, 1), Face(2, 2), Face(2, 3)], FaceSettings.ConsentVersion)).Succeeded, "A second member enrols.");
    var enrolled = await faces.GetStatusAsync(anna.MaHoiVien);
    Ensure(enrolled is { Enrolled: true, ConsentActive: true } && enrolled.EnrolledAt is not null, "Status shows the enrolment and the consent.");
    var stored = await db.DuLieuKhuonMat.AsNoTracking().SingleAsync(x => x.MaHoiVien == anna.MaHoiVien);
    Ensure(stored is { DangHoatDong: true, PhienBanMoHinh: FakeEmbedder.Version } && stored.VectorKhuonMat.Length == FakeEmbedder.Dims * 4,
        "Only the vector is stored, tagged with the model version.");
    Ensure(await db.DongYSinhTracHoc.CountAsync(x => x.MaHoiVien == anna.MaHoiVien && x.NgayRutLai == null && x.PhienBanNoiDung == FaceSettings.ConsentVersion) == 1,
        "Enrolment records the consent once.");

    var match = await faces.IdentifyAsync(Face(1, 9));
    Ensure(match.Succeeded && match.Value!.MemberId == anna.MaHoiVien && match.Value.Score > 0.9f, "A new photo of an enrolled member is recognised.");
    var stranger = await faces.IdentifyAsync(Face(7, 1));
    Ensure(!stranger.Succeeded && stranger.Error == "Không nhận ra khuôn mặt.", "An unknown person is not matched.");
    Ensure((await faces.IdentifyAsync(NoFace())).Error == "Không thấy khuôn mặt.", "A frame without a face is reported.");
    Ensure((await faces.IdentifyAsync(TwoFaces())).Error == "Mỗi lần chỉ một người đứng trước máy quét.", "A frame with two people is refused.");

    Ensure((await faces.EnrollAsync(anna.MaHoiVien, [Face(1, 4), Face(1, 5), Face(1, 6)], FaceSettings.ConsentVersion)).Succeeded &&
           await db.DuLieuKhuonMat.CountAsync(x => x.MaHoiVien == anna.MaHoiVien) == 1 &&
           await db.DongYSinhTracHoc.CountAsync(x => x.MaHoiVien == anna.MaHoiVien) == 1, "Re-enrolment replaces the vector without a second consent.");

    Ensure((await faces.WithdrawAsync(anna.MaHoiVien)).Succeeded, "A member can withdraw consent.");
    Ensure(!await db.DuLieuKhuonMat.AnyAsync(x => x.MaHoiVien == anna.MaHoiVien) &&
           await db.DongYSinhTracHoc.AllAsync(x => x.MaHoiVien != anna.MaHoiVien || x.NgayRutLai != null), "Withdrawal deletes the vector and closes the consent.");
    Ensure(!(await faces.IdentifyAsync(Face(1, 9))).Succeeded, "A withdrawn member is no longer recognised.");
    Ensure((await faces.GetStatusAsync(anna.MaHoiVien)) is { Enrolled: false, ConsentActive: false }, "Status reflects the withdrawal.");
    Ensure((await faces.IdentifyAsync(Face(2, 9))).Value?.MemberId == binh.MaHoiVien, "Other members still match after one withdraws.");
    var reuseAfterWithdraw = await faces.EnrollAsync(binh.MaHoiVien, [Face(1, 7), Face(1, 8), Face(1, 9)], FaceSettings.ConsentVersion);
    Ensure(reuseAfterWithdraw.Succeeded, "Once the previous owner withdraws consent, another member is not blocked from enrolling that face.");
    Ensure((await faces.EnrollAsync(binh.MaHoiVien, [Face(2, 1), Face(2, 2), Face(2, 3)], FaceSettings.ConsentVersion)).Succeeded, "Restore binh face for inactive test.");

    binh.TrangThai = "NgungHoatDong";
    await db.SaveChangesAsync();
    Ensure(!(await faces.IdentifyAsync(Face(2, 9))).Succeeded, "An inactive member is not recognised.");

    // Optional check of the real OpenCV models on local photos (never committed):
    // FITGYM_FACE_SAMPLES = folder with same-1.*, same-2.* (one person) and other.* (someone else).
    var samples = Environment.GetEnvironmentVariable("FITGYM_FACE_SAMPLES");
    if (Directory.Exists(samples))
    {
        var root = new DirectoryInfo(AppContext.BaseDirectory);
        while (root is not null && !File.Exists(Path.Combine(root.FullName, "FitGym.sln"))) root = root.Parent;
        using var real = new OpenCvFaceEmbedder(new FaceSettings { ModelDirectory = Path.Combine(root!.FullName, "src", "FitGym.Api", "models", "face") });
        float[] Vec(string name) => real.Embed(File.ReadAllBytes(Directory.GetFiles(samples, name + ".*").Single())).Vector;
        float Cos(float[] a, float[] b) => a.Zip(b, (x, y) => x * y).Sum();
        var (s1, s2, other) = (Vec("same-1"), Vec("same-2"), Vec("other"));
        Ensure(s1.Length == 128 && s2.Length == 128 && other.Length == 128, "Each sample photo must contain one detectable face.");
        Console.WriteLine($"real model: same person {Cos(s1, s2):F3}, different people {Cos(s1, other):F3} (threshold {new FaceSettings().MatchThreshold})");
        Ensure(Cos(s1, s2) >= new FaceSettings().MatchThreshold && Cos(s1, other) < new FaceSettings().MatchThreshold,
            "The real model must accept the same person and reject someone else.");
    }

    Console.WriteLine("face check-in scenarios: PASS");
}
finally
{
    await CleanupAsync();
}

async Task CleanupAsync()
{
    db.ChangeTracker.Clear();
    var ids = await db.HoiVien.Where(x => x.HoTen.StartsWith(marker)).Select(x => x.MaHoiVien).ToListAsync();
    await db.DuLieuKhuonMat.Where(x => ids.Contains(x.MaHoiVien)).ExecuteDeleteAsync();
    await db.DongYSinhTracHoc.Where(x => ids.Contains(x.MaHoiVien)).ExecuteDeleteAsync();
    await db.HoiVien.Where(x => ids.Contains(x.MaHoiVien)).ExecuteDeleteAsync();
}

static void Ensure(bool condition, string message)
{
    if (!condition) throw new InvalidOperationException(message);
}

/// Test double: byte 0 = 0 no face, 1 one face, 2 two faces; byte 1 = person; byte 2 = photo noise.
sealed class FakeEmbedder : IFaceEmbedder
{
    public const string Version = "fake-face-1";
    public const int Dims = 128;
    public string ModelVersion => Version;

    public FaceScan Embed(byte[] image)
    {
        if (image[0] == 0) return new FaceScan(FaceScanStatus.NoFace, []);
        if (image[0] == 2) return new FaceScan(FaceScanStatus.MultipleFaces, []);
        var person = new Random(image[1]);
        var noise = new Random(1000 + image[1] * 31 + image[2]);
        var v = Enumerable.Range(0, Dims).Select(_ => (float)(person.NextDouble() - 0.5) + (float)(noise.NextDouble() - 0.5) * 0.05f).ToArray();
        var norm = MathF.Sqrt(v.Sum(x => x * x));
        return new FaceScan(FaceScanStatus.Ok, v.Select(x => x / norm).ToArray());
    }
}
