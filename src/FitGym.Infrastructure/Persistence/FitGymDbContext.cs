using FitGym.Application.Features.CheckIns;
using FitGym.Application.Features.Equipment;
using FitGym.Application.Features.Freezes;
using FitGym.Application.Features.Members;
using FitGym.Application.Features.Packages;
using FitGym.Application.Features.Promotions;
using FitGym.Application.Features.Registrations;
using FitGym.Application.Features.Training;
using FitGym.Application.Features.Warehouse;
using FitGym.Application.Models;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Identity.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore;

namespace FitGym.Infrastructure.Persistence;

public sealed class AppUser : IdentityUser<int>
{
    public string TrangThai { get; set; } = "HoatDong";
    /// <summary>Set when a manager resets this employee's password; cleared once the employee chooses a new one.</summary>
    public bool PhaiDoiMatKhau { get; set; }
    /// <summary>HMAC-SHA256 hex digest of 6-digit staff PIN (D2). Null for member accounts.</summary>
    public string? MaPinHash { get; set; }
}

public sealed class FitGymDbContext(DbContextOptions<FitGymDbContext> options)
    : IdentityDbContext<AppUser, IdentityRole<int>, int>(options)
{
    public DbSet<DonViSuDung> DonViSuDung => Set<DonViSuDung>();
    public DbSet<CoSo> CoSo => Set<CoSo>();
    public DbSet<NhanVien> NhanVien => Set<NhanVien>();
    public DbSet<NhanSu> NhanSu => Set<NhanSu>();
    public DbSet<LichPhanCa> LichPhanCa => Set<LichPhanCa>();
    public DbSet<NhatKyDangNhap> NhatKyDangNhap => Set<NhatKyDangNhap>();
    public DbSet<HoiVien> HoiVien => Set<HoiVien>();
    public DbSet<KhuyenMai> KhuyenMai => Set<KhuyenMai>();
    public DbSet<CaLam> CaLam => Set<CaLam>();
    public DbSet<BaoLuu> BaoLuu => Set<BaoLuu>();
    public DbSet<NhatKyThaoTac> NhatKyThaoTac => Set<NhatKyThaoTac>();
    public DbSet<GoiTap> GoiTap => Set<GoiTap>();
    public DbSet<DangKyGoiTap> DangKyGoiTap => Set<DangKyGoiTap>();
    public DbSet<ThanhToan> ThanhToan => Set<ThanhToan>();
    public DbSet<LichSuCheckIn> LichSuCheckIn => Set<LichSuCheckIn>();
    public DbSet<DuLieuKhuonMat> DuLieuKhuonMat => Set<DuLieuKhuonMat>();
    public DbSet<DongYSinhTracHoc> DongYSinhTracHoc => Set<DongYSinhTracHoc>();
    public DbSet<HangHoa> HangHoa => Set<HangHoa>();
    public DbSet<PhieuNhapXuatKho> PhieuNhapXuatKho => Set<PhieuNhapXuatKho>();
    public DbSet<ChiTietPhieuKho> ChiTietPhieuKho => Set<ChiTietPhieuKho>();
    public DbSet<ThietBi> ThietBi => Set<ThietBi>();
    public DbSet<LichSuBaoTri> LichSuBaoTri => Set<LichSuBaoTri>();
    public DbSet<HoSoTapLuyen> HoSoTapLuyen => Set<HoSoTapLuyen>();
    public DbSet<BaiTap> BaiTap => Set<BaiTap>();
    public DbSet<KeHoachTapLuyen> KeHoachTapLuyen => Set<KeHoachTapLuyen>();
    public DbSet<ChiTietKeHoach> ChiTietKeHoach => Set<ChiTietKeHoach>();
    public DbSet<BuoiTap> BuoiTap => Set<BuoiTap>();
    public DbSet<ChiTietBuoiTap> ChiTietBuoiTap => Set<ChiTietBuoiTap>();
    public DbSet<ChiSoCoThe> ChiSoCoThe => Set<ChiSoCoThe>();
    public DbSet<KetQuaPhanTichAI> KetQuaPhanTichAI => Set<KetQuaPhanTichAI>();
    public DbSet<ChiTietLanTapAI> ChiTietLanTapAI => Set<ChiTietLanTapAI>();
    public DbSet<ChiTietLoiAI> ChiTietLoiAI => Set<ChiTietLoiAI>();
    public DbSet<LoiTungLanAI> LoiTungLanAI => Set<LoiTungLanAI>();
    public DbSet<ThongBaoDaDoc> ThongBaoDaDoc => Set<ThongBaoDaDoc>();
    public DbSet<DanhMucLoiAI> DanhMucLoiAI => Set<DanhMucLoiAI>();
    public DbSet<CauHinhAIBaiTap> CauHinhAIBaiTap => Set<CauHinhAIBaiTap>();
    public DbSet<BaiSuaLoi> BaiSuaLoi => Set<BaiSuaLoi>();
    public DbSet<BaiThemBuoiTap> BaiThemBuoiTap => Set<BaiThemBuoiTap>();
    public DbSet<CheckInNghiNgoi> CheckInNghiNgoi => Set<CheckInNghiNgoi>();
    public DbSet<CheckInDauCo> CheckInDauCo => Set<CheckInDauCo>();
    public DbSet<CaiDatHoiVien> CaiDatHoiVien => Set<CaiDatHoiVien>();
    public DbSet<YeuCauDatLaiMatKhau> YeuCauDatLaiMatKhau => Set<YeuCauDatLaiMatKhau>();
    public DbSet<ThamSoHeThong> ThamSoHeThong => Set<ThamSoHeThong>();
    public DbSet<MucTieuTap> MucTieuTap => Set<MucTieuTap>();
    public DbSet<MauLichTap> MauLichTap => Set<MauLichTap>();
    public DbSet<MauBuoiTap> MauBuoiTap => Set<MauBuoiTap>();
    public DbSet<MauBaiTap> MauBaiTap => Set<MauBaiTap>();
    public DbSet<ThucPham> ThucPham => Set<ThucPham>();
    public DbSet<NoiBan> NoiBan => Set<NoiBan>();
    public DbSet<GiaThucPham> GiaThucPham => Set<GiaThucPham>();
    public DbSet<GiaRiengHoiVien> GiaRiengHoiVien => Set<GiaRiengHoiVien>();
    public DbSet<MonAn> MonAn => Set<MonAn>();
    public DbSet<CongThucMon> CongThucMon => Set<CongThucMon>();
    public DbSet<HoSoDinhDuong> HoSoDinhDuong => Set<HoSoDinhDuong>();
    public DbSet<BuaAnGoiY> BuaAnGoiY => Set<BuaAnGoiY>();
    public DbSet<NguyenLieuDaMua> NguyenLieuDaMua => Set<NguyenLieuDaMua>();
    public DbSet<NguongAnToan> NguongAnToan => Set<NguongAnToan>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        base.OnModelCreating(modelBuilder);

        modelBuilder.Entity<DonViSuDung>(e =>
        {
            e.ToTable("DON_VI_SU_DUNG", table => table.HasCheckConstraint("CK_DON_VI_SINGLE_INSTALL", "[MaDonVi] = 1"));
            e.HasKey(x => x.MaDonVi);
            e.Property(x => x.MaDonVi).ValueGeneratedNever();
            e.Property(x => x.TenDonVi).HasMaxLength(200);
            e.Property(x => x.SoDienThoai).HasMaxLength(30);
            e.Property(x => x.LogoContentType).HasMaxLength(32);
        });
        modelBuilder.Entity<CoSo>(e =>
        {
            e.ToTable("CO_SO");
            e.HasKey(x => x.MaCoSo);
            e.Property(x => x.TenCoSo).HasMaxLength(200);
            e.Property(x => x.DiaChi).HasMaxLength(500);
            e.HasIndex(x => new { x.MaDonVi, x.TenCoSo }).IsUnique();
            e.HasOne<DonViSuDung>().WithMany().HasForeignKey(x => x.MaDonVi).OnDelete(DeleteBehavior.Restrict);
        });

        modelBuilder.Entity<NhanVien>(e =>
        {
            e.ToTable("NHAN_VIEN", t =>
                t.HasCheckConstraint("CK_NHAN_VIEN_CaPhuTrach", "[CaPhuTrach] IS NULL OR [CaPhuTrach] IN ('Sang','Chieu')"));
            e.HasKey(x => x.MaNhanVien);
            e.Property(x => x.CaPhuTrach).HasMaxLength(10).IsUnicode(false);
            e.HasIndex(x => x.CaPhuTrach).IsUnique().HasFilter("[CaPhuTrach] IS NOT NULL").HasDatabaseName("IX_NHAN_VIEN_CaPhuTrach");
            e.HasOne<AppUser>().WithOne().HasForeignKey<NhanVien>(x => x.MaTaiKhoan).OnDelete(DeleteBehavior.Restrict);
        });
        modelBuilder.Entity<AppUser>(e =>
        {
            e.ToTable("AspNetUsers", t =>
                t.HasCheckConstraint("CK_AspNetUsers_MaPinHash", "[MaPinHash] IS NULL OR (LEN([MaPinHash]) = 64 AND [MaPinHash] NOT LIKE '%[^0-9A-Fa-f]%')"));
            e.Property(x => x.MaPinHash).HasMaxLength(64).IsUnicode(false);
            e.HasIndex(x => x.MaPinHash).IsUnique().HasFilter("[MaPinHash] IS NOT NULL").HasDatabaseName("IX_AspNetUsers_MaPinHash");
        });
        modelBuilder.Entity<NhanSu>(e =>
        {
            e.ToTable("NHAN_SU", t =>
                t.HasCheckConstraint("CK_NHAN_SU_SoDienThoai", "[SoDienThoai] LIKE '0[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'"));
            e.HasKey(x => x.MaNhanSu);
            e.Property(x => x.HoTen).HasMaxLength(200).IsRequired();
            e.Property(x => x.SoDienThoai).HasMaxLength(15).IsUnicode(false).IsRequired();
            e.Property(x => x.DangLam).HasDefaultValue(true);
            e.HasIndex(x => x.SoDienThoai).IsUnique().HasDatabaseName("IX_NHAN_SU_SoDienThoai");
        });
        modelBuilder.Entity<LichPhanCa>(e =>
        {
            e.ToTable("LICH_PHAN_CA", t =>
                t.HasCheckConstraint("CK_LICH_PHAN_CA_Ca", "[Ca] IN ('Sang','Chieu')"));
            e.HasKey(x => x.MaLich);
            e.Property(x => x.Ngay).HasColumnType("date");
            e.Property(x => x.Ca).HasMaxLength(10).IsUnicode(false).IsRequired();
            e.HasIndex(x => new { x.Ngay, x.Ca }).IsUnique().HasDatabaseName("IX_LICH_PHAN_CA_Ngay_Ca");
            e.HasOne<NhanSu>().WithMany().HasForeignKey(x => x.MaNhanSu).OnDelete(DeleteBehavior.Restrict);
        });
        modelBuilder.Entity<NhatKyDangNhap>(e =>
        {
            e.ToTable("NHAT_KY_DANG_NHAP", t =>
            {
                t.HasCheckConstraint("CK_NHAT_KY_DANG_NHAP_VaiTro", "[VaiTro] IN ('QuanLy','NhanVien')");
                t.HasCheckConstraint("CK_NHAT_KY_DANG_NHAP_KetQua", "[KetQua] IN ('ThanhCong','SaiMa','BiKhoa','DangXuat')");
            });
            e.HasKey(x => x.Ma);
            e.Property(x => x.DiaChiIp).HasMaxLength(64).IsUnicode(false).IsRequired();
            e.Property(x => x.VaiTro).HasMaxLength(20).IsUnicode(false).IsRequired();
            e.Property(x => x.KetQua).HasMaxLength(20).IsUnicode(false).IsRequired();
            e.HasIndex(x => new { x.DiaChiIp, x.VaiTro, x.ThoiDiem }).HasDatabaseName("IX_NHAT_KY_DANG_NHAP_Ip_VaiTro_ThoiDiem");
            e.HasOne<AppUser>().WithMany().HasForeignKey(x => x.MaTaiKhoan).OnDelete(DeleteBehavior.Restrict);
        });
        modelBuilder.Entity<HoiVien>(e =>
        {
            e.ToTable("HOI_VIEN", t =>
            {
                t.HasCheckConstraint("CK_HOI_VIEN_SoDienThoai", "[LaHeThong] = 1 OR [SoDienThoai] LIKE '0[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'");
            });
            e.HasKey(x => x.MaHoiVien);
            e.Property(x => x.SoDienThoai).HasMaxLength(15).IsRequired();
            e.Property(x => x.LaHeThong).HasDefaultValue(false);
            e.HasIndex(x => x.SoDienThoai).IsUnique().HasFilter("[LaHeThong] = 0").HasDatabaseName("IX_HOI_VIEN_SoDienThoai");
            e.HasOne<AppUser>().WithOne().HasForeignKey<HoiVien>(x => x.MaTaiKhoan).OnDelete(DeleteBehavior.Restrict);
        });
        modelBuilder.Entity<GoiTap>(e =>
        {
            e.ToTable("GOI_TAP", t =>
            {
                // ISNULL: with ThoiHanNgay NULL the old check was UNKNOWN and let a 0-month package through.
                t.HasCheckConstraint("CK_GOI_TAP_ThoiHan", "[ThoiHanThang] IN (1, 3) OR ([ThoiHanThang] = 0 AND ISNULL([ThoiHanNgay], 0) = 1)");
                t.HasCheckConstraint("CK_GOI_TAP_Gia", "[GiaTien] >= 0");
            });
            e.HasKey(x => x.MaGoiTap);
        });
        modelBuilder.Entity<DangKyGoiTap>(e =>
        {
            e.ToTable("DANG_KY_GOI_TAP", t =>
            {
                // >= so a day pass can start and end on the same (inclusive) day.
                t.HasCheckConstraint("CK_DANG_KY_ThoiHan", "[NgayKetThuc] >= [NgayBatDau]");
                t.HasCheckConstraint("CK_DANG_KY_TongTien", "[TongTien] >= 0");
            });
            e.HasKey(x => x.MaDangKy);
            e.Property(x => x.GiaGoc).HasPrecision(18, 2);
            e.HasOne<DangKyGoiTap>().WithMany().HasForeignKey(x => x.MaDangKyGoc).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<HoiVien>().WithMany().HasForeignKey(x => x.MaHoiVien).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<GoiTap>().WithMany().HasForeignKey(x => x.MaGoiTap).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<NhanVien>().WithMany().HasForeignKey(x => x.MaNhanVien).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<KhuyenMai>().WithMany().HasForeignKey(x => x.MaKhuyenMai).OnDelete(DeleteBehavior.Restrict);
        });
        modelBuilder.Entity<BaoLuu>(e =>
        {
            e.ToTable("BAO_LUU", t =>
            {
                t.HasCheckConstraint("CK_BAO_LUU_SoNgay", "[SoNgay] BETWEEN 1 AND 7");
                t.HasCheckConstraint("CK_BAO_LUU_NguoiTao", "([MaNguoiTao] IS NULL AND [MaHoiVienYeuCau] IS NOT NULL) OR ([MaNguoiTao] IS NOT NULL AND [MaHoiVienYeuCau] IS NULL)");
            });
            e.HasKey(x => x.MaBaoLuu);
            e.Property(x => x.LyDo).HasMaxLength(500);
            e.Property(x => x.TrangThai).HasMaxLength(20);
            // One live freeze per registration; a rejected one can be asked again.
            e.HasIndex(x => x.MaDangKy).IsUnique().HasFilter("[TrangThai] <> N'TuChoi'");
            e.HasOne<DangKyGoiTap>().WithMany().HasForeignKey(x => x.MaDangKy).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<NhanVien>().WithMany().HasForeignKey(x => x.MaNguoiTao).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<HoiVien>().WithMany().HasForeignKey(x => x.MaHoiVienYeuCau).OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("FK_BAO_LUU_HOI_VIEN_MaHoiVienYeuCau");
            e.HasOne<NhanVien>().WithMany().HasForeignKey(x => x.MaNguoiDuyet).OnDelete(DeleteBehavior.Restrict);
        });
        modelBuilder.Entity<CaLam>(e =>
        {
            e.ToTable("CA_LAM", t =>
            {
                t.HasCheckConstraint("CK_CA_LAM_ThoiGian", "[DenLuc] > [TuLuc]");
                t.HasCheckConstraint("CK_CA_LAM_SoTien", "[TienMatHeThong] >= 0 AND [TienMatThucDem] >= 0 AND [QrHeThong] >= 0");
                t.HasCheckConstraint("CK_CA_LAM_GhiChu", "[TienMatThucDem] = [TienMatHeThong] OR LEN(ISNULL([GhiChu], N'')) > 0");
            });
            e.Property(x => x.ChenhLech).HasComputedColumnSql("[TienMatThucDem] - [TienMatHeThong]", stored: true);
            e.HasKey(x => x.MaCa);
            e.Property(x => x.GhiChu).HasMaxLength(500);
            e.HasIndex(x => new { x.MaNhanVien, x.DenLuc });
            e.HasIndex(x => new { x.MaNhanVien, x.TuLuc }).IsUnique(); // one close per period start: blocks double submits
            e.HasOne<NhanVien>().WithMany().HasForeignKey(x => x.MaNhanVien).OnDelete(DeleteBehavior.Restrict);
        });
        modelBuilder.Entity<NhatKyThaoTac>(e =>
        {
            e.ToTable("NHAT_KY_THAO_TAC");
            e.HasKey(x => x.MaNhatKy);
            e.Property(x => x.TenDangNhap).HasMaxLength(256);
            e.Property(x => x.HanhDong).HasMaxLength(100);
            e.Property(x => x.DoiTuong).HasMaxLength(100);
            e.Property(x => x.ChiTiet).HasMaxLength(1000);
            e.HasIndex(x => x.ThoiGian);
        });
        modelBuilder.Entity<KhuyenMai>(e =>
        {
            e.ToTable("KHUYEN_MAI", t =>
            {
                t.HasCheckConstraint("CK_KHUYEN_MAI_PhanTram", "[PhanTramGiam] BETWEEN 1 AND 100");
                t.HasCheckConstraint("CK_KHUYEN_MAI_ThoiGian", "[NgayKetThuc] >= [NgayBatDau]");
            });
            e.HasKey(x => x.MaKhuyenMai);
            e.Property(x => x.TenKhuyenMai).HasMaxLength(200);
            e.Property(x => x.TrangThai).HasMaxLength(20);
            e.HasIndex(x => new { x.MaGoiTap, x.NgayBatDau, x.NgayKetThuc });
            e.HasOne<GoiTap>().WithMany().HasForeignKey(x => x.MaGoiTap).OnDelete(DeleteBehavior.Restrict);
        });
        modelBuilder.Entity<ThanhToan>(e =>
        {
            e.ToTable("THANH_TOAN", t =>
            {
                t.HasCheckConstraint("CK_THANH_TOAN_Nguon", "([MaDangKy] IS NOT NULL AND [MaPhieuKho] IS NULL) OR ([MaDangKy] IS NULL AND [MaPhieuKho] IS NOT NULL)");
                t.HasCheckConstraint("CK_THANH_TOAN_SoTien", "[SoTien] >= 0");
            });
            e.HasKey(x => x.MaThanhToan);
            e.HasIndex(x => x.MaYeuCau).IsUnique();
            e.HasOne<DangKyGoiTap>().WithMany().HasForeignKey(x => x.MaDangKy).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<PhieuNhapXuatKho>().WithMany().HasForeignKey(x => x.MaPhieuKho).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<NhanVien>().WithMany().HasForeignKey(x => x.MaNhanVien).OnDelete(DeleteBehavior.Restrict);
        });
        modelBuilder.Entity<LichSuCheckIn>(e =>
        {
            e.ToTable("LICH_SU_CHECKIN");
            e.HasKey(x => x.MaCheckIn);
            e.Property(x => x.MaSuKien).HasMaxLength(64);
            e.Property(x => x.LyDoVaoLai).HasMaxLength(200);
            e.HasIndex(x => x.MaSuKien).IsUnique().HasFilter("[MaSuKien] IS NOT NULL");
            e.HasOne<DangKyGoiTap>().WithMany().HasForeignKey(x => x.MaDangKy).OnDelete(DeleteBehavior.Restrict);
        });
        modelBuilder.Entity<DuLieuKhuonMat>(e =>
        {
            e.ToTable("DU_LIEU_KHUON_MAT");
            e.HasKey(x => x.MaDuLieuMat);
            e.HasOne<HoiVien>().WithOne().HasForeignKey<DuLieuKhuonMat>(x => x.MaHoiVien).OnDelete(DeleteBehavior.Restrict);
        });
        modelBuilder.Entity<DongYSinhTracHoc>(e =>
        {
            e.ToTable("DONG_Y_SINH_TRAC_HOC", t =>
                t.HasCheckConstraint("CK_DONG_Y_NgayRutLai", "[NgayRutLai] IS NULL OR [NgayRutLai] >= [NgayDongY]"));
            e.HasKey(x => x.MaDongY);
            e.HasIndex(x => x.MaHoiVien).IsUnique().HasFilter("[NgayRutLai] IS NULL");
            e.HasOne<HoiVien>().WithMany().HasForeignKey(x => x.MaHoiVien).OnDelete(DeleteBehavior.Restrict);
        });
        modelBuilder.Entity<HangHoa>(e =>
        {
            e.ToTable("HANG_HOA", t =>
            {
                t.HasCheckConstraint("CK_HANG_HOA_GiaBan", "[GiaBan] >= 0");
                t.HasCheckConstraint("CK_HANG_HOA_DonViTinh", "[DonViTinh] NOT LIKE N'[0-9]%'");
            });
            e.HasKey(x => x.MaHangHoa);
        });
        modelBuilder.Entity<PhieuNhapXuatKho>(e =>
        {
            e.ToTable("PHIEU_NHAP_XUAT_KHO");
            e.HasKey(x => x.MaPhieu);
            e.HasOne<NhanVien>().WithMany().HasForeignKey(x => x.MaNhanVien).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<NhanVien>().WithMany().HasForeignKey(x => x.MaNguoiXacNhan).OnDelete(DeleteBehavior.Restrict);
        });
        modelBuilder.Entity<ChiTietPhieuKho>(e =>
        {
            e.ToTable("CHI_TIET_PHIEU_KHO", t =>
            {
                t.HasCheckConstraint("CK_CHI_TIET_PHIEU_SoLuong", "[SoLuong] > 0");
                t.HasCheckConstraint("CK_CHI_TIET_PHIEU_DonGia", "[DonGia] >= 0");
            });
            e.HasKey(x => x.MaChiTiet);
            e.HasIndex(x => new { x.MaPhieu, x.MaHangHoa }).IsUnique();
            e.HasOne<PhieuNhapXuatKho>().WithMany().HasForeignKey(x => x.MaPhieu).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<HangHoa>().WithMany().HasForeignKey(x => x.MaHangHoa).OnDelete(DeleteBehavior.Restrict);
        });
        modelBuilder.Entity<ThietBi>(e =>
        {
            e.ToTable("THIET_BI");
            e.HasKey(x => x.MaThietBi);
        });
        modelBuilder.Entity<LichSuBaoTri>(e =>
        {
            e.ToTable("LICH_SU_BAO_TRI", t => t.HasCheckConstraint("CK_BAO_TRI_ChiPhi", "[ChiPhi] >= 0"));
            e.HasKey(x => x.MaBaoTri);
            e.HasOne<ThietBi>().WithMany().HasForeignKey(x => x.MaThietBi).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<NhanVien>().WithMany().HasForeignKey(x => x.MaNhanVien).OnDelete(DeleteBehavior.Restrict);
        });
        modelBuilder.Entity<HoSoTapLuyen>(e =>
        {
            e.ToTable("HO_SO_TAP_LUYEN", t =>
            {
                t.HasCheckConstraint("CK_HO_SO_SoNgayTuan", "[SoNgayTuan] BETWEEN 1 AND 7");
                t.HasCheckConstraint("CK_HO_SO_SoPhutBuoi", "[SoPhutBuoi] > 0");
            });
            e.HasKey(x => x.MaHoSo);
            e.HasOne<HoiVien>().WithOne().HasForeignKey<HoSoTapLuyen>(x => x.MaHoiVien).OnDelete(DeleteBehavior.Restrict);
            e.Property(x => x.NoiTap).HasMaxLength(20);
            e.HasMany(x => x.DungCu).WithOne().HasForeignKey(x => x.MaHoSo).OnDelete(DeleteBehavior.Cascade);
            e.HasMany(x => x.NhomCoUuTien).WithOne().HasForeignKey(x => x.MaHoSo).OnDelete(DeleteBehavior.Cascade);
            // Every reader of a profile needs both lists.
            e.Navigation(x => x.DungCu).AutoInclude();
            e.Navigation(x => x.NhomCoUuTien).AutoInclude();
            e.Property(x => x.CanNangMucTieuKg).HasPrecision(5, 1);
            e.Property(x => x.HanMucTieu).HasColumnType("date");
            e.Property(x => x.MucTieu).HasMaxLength(50);
            e.HasOne<MucTieuTap>().WithMany().HasForeignKey(x => x.MucTieu).OnDelete(DeleteBehavior.Restrict);
        });
        modelBuilder.Entity<HoSoDungCu>(e =>
        {
            e.ToTable("HO_SO_DUNG_CU", t => t.HasCheckConstraint("CK_HO_SO_DUNG_CU_MaDungCu", In("MaDungCu", EquipmentCodes.All)));
            e.HasKey(x => new { x.MaHoSo, x.MaDungCu });
            e.Property(x => x.MaDungCu).HasMaxLength(30);
        });
        modelBuilder.Entity<HoSoNhomCoUuTien>(e =>
        {
            e.ToTable("HO_SO_NHOM_CO_UU_TIEN", t => t.HasCheckConstraint("CK_HO_SO_NHOM_CO_NhomCo", In("NhomCo", MuscleGroups.All)));
            e.HasKey(x => new { x.MaHoSo, x.NhomCo });
            e.Property(x => x.NhomCo).HasMaxLength(20);
        });
        modelBuilder.Entity<BaiTap>(e =>
        {
            e.ToTable("BAI_TAP");
            e.HasKey(x => x.MaBaiTap);
            e.Property(x => x.CoTa).HasDefaultValue(true);
            e.Property(x => x.DungCu).HasMaxLength(30);
        });
        modelBuilder.Entity<KeHoachTapLuyen>(e =>
        {
            e.ToTable("KE_HOACH_TAP_LUYEN", t =>
            {
                t.HasCheckConstraint("CK_KE_HOACH_ThoiHan", "[NgayKetThuc] >= [NgayBatDau]");
                t.HasCheckConstraint("CK_KE_HOACH_PhutCardio", "[PhutCardioMoiBuoi] BETWEEN 0 AND 120");
            });
            e.HasKey(x => x.MaKeHoach);
            e.HasOne<HoiVien>().WithMany().HasForeignKey(x => x.MaHoiVien).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<MauLichTap>().WithMany().HasForeignKey(x => x.MaMau).OnDelete(DeleteBehavior.Restrict);
        });
        modelBuilder.Entity<ChiTietKeHoach>(e =>
        {
            e.ToTable("CHI_TIET_KE_HOACH", t =>
            {
                t.HasCheckConstraint("CK_CHI_TIET_KE_HOACH_Thu", "[ThuTrongTuan] BETWEEN 1 AND 7");
                t.HasCheckConstraint("CK_CHI_TIET_KE_HOACH_SoHiep", "[SoHiep] > 0");
                t.HasCheckConstraint("CK_CHI_TIET_KE_HOACH_SoLan", "[SoLan] > 0");
                t.HasCheckConstraint("CK_CHI_TIET_KE_HOACH_SoLanToiDa", "[SoLanToiDa] >= [SoLan] AND [SoLanToiDa] <= 100");
            });
            e.HasKey(x => x.MaChiTietKeHoach);
            e.HasIndex(x => new { x.MaKeHoach, x.ThuTrongTuan, x.ThuTu }).IsUnique();
            e.HasOne<KeHoachTapLuyen>().WithMany().HasForeignKey(x => x.MaKeHoach).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<BaiTap>().WithMany().HasForeignKey(x => x.MaBaiTap).OnDelete(DeleteBehavior.Restrict);
        });
        modelBuilder.Entity<MucTieuTap>(e =>
        {
            e.ToTable("MUC_TIEU_TAP", t =>
            {
                t.HasCheckConstraint("CK_MUC_TIEU_TAP_SoLanChinh", "[SoLanChinhToiThieu] >= 1 AND [SoLanChinhToiThieu] <= [SoLanChinhToiDa] AND [SoLanChinhToiDa] <= 50");
                t.HasCheckConstraint("CK_MUC_TIEU_TAP_SoLanPhu", "[SoLanPhuToiThieu] >= 1 AND [SoLanPhuToiThieu] <= [SoLanPhuToiDa] AND [SoLanPhuToiDa] <= 50");
                t.HasCheckConstraint("CK_MUC_TIEU_TAP_SoHiep", "[SoHiepToiDa] BETWEEN 1 AND 6");
                t.HasCheckConstraint("CK_MUC_TIEU_TAP_SoBai", "[SoBaiToiDa] BETWEEN 1 AND 12");
                t.HasCheckConstraint("CK_MUC_TIEU_TAP_Nghi", "[NghiChinhGiay] BETWEEN 0 AND 600 AND [NghiPhuGiay] BETWEEN 0 AND 600");
                t.HasCheckConstraint("CK_MUC_TIEU_TAP_Cardio", "[TyLeCardio] BETWEEN 0 AND 60 AND [PhutCardioToiThieu] BETWEEN 0 AND 60");
            });
            e.HasKey(x => x.TenMucTieu);
            e.Property(x => x.TenMucTieu).HasMaxLength(50);
        });
        modelBuilder.Entity<MauLichTap>(e =>
        {
            e.ToTable("MAU_LICH_TAP", t => t.HasCheckConstraint("CK_MAU_LICH_TAP_SoBuoi", "[SoBuoiTuan] BETWEEN 1 AND 6"));
            e.HasKey(x => x.MaMau);
            e.HasIndex(x => x.SoBuoiTuan).IsUnique();
            e.Property(x => x.TenLich).HasMaxLength(100);
        });
        modelBuilder.Entity<MauBuoiTap>(e =>
        {
            e.ToTable("MAU_BUOI_TAP", t => t.HasCheckConstraint("CK_MAU_BUOI_TAP_Thu", "[ThuTrongTuan] BETWEEN 1 AND 7"));
            e.HasKey(x => new { x.MaMau, x.ThuTrongTuan });
            e.Property(x => x.TenBuoi).HasMaxLength(50);
            e.HasOne<MauLichTap>().WithMany().HasForeignKey(x => x.MaMau).OnDelete(DeleteBehavior.Cascade);
        });
        modelBuilder.Entity<MauBaiTap>(e =>
        {
            e.ToTable("MAU_BAI_TAP", t => t.HasCheckConstraint("CK_MAU_BAI_TAP_ThuTu", "[ThuTu] >= 1"));
            e.HasKey(x => new { x.MaMau, x.ThuTrongTuan, x.ThuTu });
            e.HasOne<MauBuoiTap>().WithMany().HasForeignKey(x => new { x.MaMau, x.ThuTrongTuan }).OnDelete(DeleteBehavior.Cascade);
            e.HasOne<BaiTap>().WithMany().HasForeignKey(x => x.MaBaiTap).OnDelete(DeleteBehavior.Restrict);
        });
        modelBuilder.Entity<BuoiTap>(e =>
        {
            e.ToTable("BUOI_TAP", t => t.HasCheckConstraint("CK_BUOI_TAP_ThoiLuong", "[ThoiLuongPhut] >= 0"));
            e.HasKey(x => x.MaBuoiTap);
            e.HasOne<KeHoachTapLuyen>().WithMany().HasForeignKey(x => x.MaKeHoach).OnDelete(DeleteBehavior.Restrict);
        });
        modelBuilder.Entity<ChiTietBuoiTap>(e =>
        {
            e.ToTable("CHI_TIET_BUOI_TAP", t =>
            {
                t.HasCheckConstraint("CK_CHI_TIET_BUOI_TAP_HiepSo", "[HiepSo] > 0");
                t.HasCheckConstraint("CK_CHI_TIET_BUOI_TAP_KhongAm", "[SoLan] >= 0 AND ISNULL([KhoiLuongKg], 0) >= 0");
            });
            e.HasKey(x => x.MaChiTietBuoiTap);
            e.Property(x => x.KhoiLuongKg).HasPrecision(6, 2);
            e.HasIndex(x => new { x.MaBuoiTap, x.MaBaiTap, x.HiepSo }).IsUnique();
            e.HasOne<BuoiTap>().WithMany().HasForeignKey(x => x.MaBuoiTap).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<BaiTap>().WithMany().HasForeignKey(x => x.MaBaiTap).OnDelete(DeleteBehavior.Restrict);
        });
        modelBuilder.Entity<ChiSoCoThe>(e =>
        {
            e.ToTable("CHI_SO_CO_THE", t =>
            {
                t.HasCheckConstraint("CK_CHI_SO_CO_THE_ChieuCao", "[ChieuCaoCm] BETWEEN 50 AND 250");
                t.HasCheckConstraint("CK_CHI_SO_CO_THE_CanNang", "[CanNangKg] BETWEEN 20 AND 300");
            });
            e.HasKey(x => x.MaChiSo);
            e.Property(x => x.ChieuCaoCm).HasPrecision(5, 1);
            e.Property(x => x.CanNangKg).HasPrecision(5, 1);
            e.HasIndex(x => new { x.MaHoiVien, x.NgayDo }).IsUnique();
            e.HasOne<HoiVien>().WithMany().HasForeignKey(x => x.MaHoiVien).OnDelete(DeleteBehavior.Restrict);
        });
        modelBuilder.Entity<KetQuaPhanTichAI>(e =>
        {
            e.ToTable("KET_QUA_PHAN_TICH_AI", t =>
            {
                t.HasCheckConstraint("CK_AI_SoLan", "[SoLanDemDuoc] >= 0");
                t.HasCheckConstraint("CK_AI_DoTinCay", "[DoTinCay] BETWEEN 0 AND 1");
                // Exactly one owner path: the session (its plan names the member) or the member directly.
                t.HasCheckConstraint("CK_AI_ChuSoHuu", "([MaBuoiTap] IS NULL AND [MaHoiVien] IS NOT NULL) OR ([MaBuoiTap] IS NOT NULL AND [MaHoiVien] IS NULL)");
                t.HasCheckConstraint("CK_AI_SoLanDemTay", "[SoLanDemTay] IS NULL OR [SoLanDemTay] >= 0");
                t.HasCheckConstraint("CK_AI_Fps", "[Fps] IS NULL OR ([Fps] > 0 AND [Fps] <= 240)");
                t.HasCheckConstraint("CK_AI_NoiDau", $"[NoiDau] IS NULL OR {In("NoiDau", FormFeedback.PainAreas)}");
                t.HasCheckConstraint("CK_AI_NoiMoi", $"[NoiMoi] IS NULL OR {In("NoiMoi", FormFeedback.TiredAreas)}");
            });
            e.HasKey(x => x.MaPhanTich);
            e.Property(x => x.Fps).HasPrecision(5, 1);
            e.Property(x => x.ThietBi).HasMaxLength(100);
            e.Property(x => x.NoiDau).HasMaxLength(30);
            e.Property(x => x.NoiMoi).HasMaxLength(30);
            e.HasOne<BuoiTap>().WithMany().HasForeignKey(x => x.MaBuoiTap).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<HoiVien>().WithMany().HasForeignKey(x => x.MaHoiVien).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<BaiTap>().WithMany().HasForeignKey(x => x.MaBaiTap).OnDelete(DeleteBehavior.Restrict);
        });
        modelBuilder.Entity<ChiTietLanTapAI>(e =>
        {
            e.ToTable("CHI_TIET_LAN_TAP_AI", t =>
            {
                t.HasCheckConstraint("CK_LAN_TAP_AI_LanThu", "[LanThu] BETWEEN 1 AND 500");
                t.HasCheckConstraint("CK_LAN_TAP_AI_GocGoi", "[GocGoi] BETWEEN 0 AND 180");
                t.HasCheckConstraint("CK_LAN_TAP_AI_GocThan", "[GocThan] IS NULL OR [GocThan] BETWEEN 0 AND 180");
                t.HasCheckConstraint("CK_LAN_TAP_AI_TiLeNhacGot", "[TiLeNhacGot] IS NULL OR [TiLeNhacGot] >= 0");
                t.HasCheckConstraint("CK_LAN_TAP_AI_GocOngChan", "[GocOngChan] IS NULL OR [GocOngChan] BETWEEN 0 AND 90");
                t.HasCheckConstraint("CK_LAN_TAP_AI_GiayXuong", "[GiayXuong] >= 0");
            });
            e.HasKey(x => new { x.MaPhanTich, x.LanThu });
            e.Property(x => x.GocGoi).HasColumnType("decimal(4,1)");
            e.Property(x => x.GocThan).HasColumnType("decimal(4,1)");
            e.Property(x => x.TiLeNhacGot).HasColumnType("decimal(5,4)");
            e.Property(x => x.GocOngChan).HasColumnType("decimal(4,1)");
            e.Property(x => x.GiayXuong).HasColumnType("decimal(5,2)");
            e.HasOne<KetQuaPhanTichAI>().WithMany(x => x.ChiTietLanTap).HasForeignKey(x => x.MaPhanTich).OnDelete(DeleteBehavior.Cascade);
        });
        modelBuilder.Entity<LoiTungLanAI>(e =>
        {
            e.ToTable("LOI_TUNG_LAN_AI");
            e.HasKey(x => new { x.MaPhanTich, x.LanThu, x.MaLoi });
            e.Property(x => x.MaLoi).HasMaxLength(50).IsUnicode(false);
            e.HasOne<ChiTietLanTapAI>().WithMany(x => x.Loi).HasForeignKey(x => new { x.MaPhanTich, x.LanThu }).OnDelete(DeleteBehavior.Cascade);
            e.HasOne<DanhMucLoiAI>().WithMany().HasForeignKey(x => x.MaLoi).OnDelete(DeleteBehavior.Restrict);
        });
        modelBuilder.Entity<ChiTietLoiAI>(e =>
        {
            e.ToTable("CHI_TIET_LOI_AI", t => t.HasCheckConstraint("CK_CHI_TIET_LOI_AI_SoLanLoi", "[SoLanLoi] >= 0"));
            e.HasKey(x => new { x.MaPhanTich, x.MaLoi });
            e.Property(x => x.MaLoi).HasMaxLength(50).IsUnicode(false);
            // The fault counts belong to the analysis and go with it.
            e.HasOne<KetQuaPhanTichAI>().WithMany(x => x.ChiTietLoi).HasForeignKey(x => x.MaPhanTich).OnDelete(DeleteBehavior.Cascade);
            e.HasOne<DanhMucLoiAI>().WithMany().HasForeignKey(x => x.MaLoi).OnDelete(DeleteBehavior.Restrict);
        });
        modelBuilder.Entity<DanhMucLoiAI>(e =>
        {
            e.ToTable("DANH_MUC_LOI_AI", t =>
            {
                t.HasCheckConstraint("CK_DANH_MUC_LOI_AI_Nguong", "([NguongMin] IS NOT NULL OR [NguongMax] IS NOT NULL) AND ([NguongMin] IS NULL OR [NguongMax] IS NULL OR [NguongMin] <= [NguongMax])");
                t.HasCheckConstraint("CK_DANH_MUC_LOI_AI_MucDo", "[MucDo] BETWEEN 1 AND 3");
                t.HasCheckConstraint("CK_DANH_MUC_LOI_AI_SoRep", "[SoRepGop] >= 1 AND [SoRepToiThieu] >= 1 AND [ThuTu] >= 1");
                t.HasCheckConstraint("CK_DANH_MUC_LOI_AI_MaLoiKem", "[MaLoiKem] IS NULL OR [MaLoiKem] <> [MaLoi]");
            });
            e.HasKey(x => x.MaLoi);
            e.Property(x => x.MaLoi).HasMaxLength(50).IsUnicode(false);
            e.Property(x => x.MaLoiKem).HasMaxLength(50).IsUnicode(false);
            e.HasOne<DanhMucLoiAI>().WithMany().HasForeignKey(x => x.MaLoiKem).OnDelete(DeleteBehavior.Restrict);
            e.Property(x => x.ChiSo).HasMaxLength(50).IsUnicode(false);
            e.Property(x => x.ChiSoGoc).HasMaxLength(50).IsUnicode(false);
            e.Property(x => x.DonVi).HasMaxLength(20);
            e.Property(x => x.TenLoi).HasMaxLength(100);
            e.Property(x => x.LoiKhuyen).HasMaxLength(500);
            e.Property(x => x.CauDat).HasMaxLength(200);
            e.Property(x => x.NguonThamKhao).HasMaxLength(500);
            e.Property(x => x.NguongMin).HasColumnType("decimal(9,4)");
            e.Property(x => x.NguongMax).HasColumnType("decimal(9,4)");
            e.HasIndex(x => new { x.MaBaiTap, x.ThuTu }).IsUnique();
            e.HasOne<BaiTap>().WithMany().HasForeignKey(x => x.MaBaiTap).OnDelete(DeleteBehavior.Restrict);
        });
        modelBuilder.Entity<CauHinhAIBaiTap>(e =>
        {
            e.ToTable("CAU_HINH_AI_BAI_TAP", t =>
            {
                t.HasCheckConstraint("CK_CAU_HINH_AI_DoRo", "[DoRoToiThieu] > 0 AND [DoRoToiThieu] <= 1");
                t.HasCheckConstraint("CK_CAU_HINH_AI_Goc", "[GocXuong] > 0 AND [GocXuong] < [GocDung] AND [GocDung] <= 180");
                t.HasCheckConstraint("CK_CAU_HINH_AI_SoNguyen", "[CuaSoLamMuot] >= 1 AND [SoRepLoiToiThieu] >= 1 AND [GiayMatKhung] > 0");
            });
            e.HasKey(x => x.MaBaiTap);
            e.Property(x => x.PhienBanLuat).HasMaxLength(50);
            e.Property(x => x.HuongDanDatMay).HasMaxLength(500);
            e.Property(x => x.NhacThuLai).HasMaxLength(500);
            e.Property(x => x.DoRoToiThieu).HasColumnType("decimal(3,2)");
            e.Property(x => x.GiayMatKhung).HasColumnType("decimal(4,1)");
            e.Property(x => x.GocDung).HasColumnType("decimal(5,1)");
            e.Property(x => x.GocXuong).HasColumnType("decimal(5,1)");
            e.HasOne<BaiTap>().WithOne().HasForeignKey<CauHinhAIBaiTap>(x => x.MaBaiTap).OnDelete(DeleteBehavior.Restrict);
        });
        modelBuilder.Entity<BaiSuaLoi>(e =>
        {
            e.ToTable("BAI_SUA_LOI", t => t.HasCheckConstraint("CK_BAI_SUA_LOI_SoLuong", "[SoHiep] BETWEEN 1 AND 10 AND [SoLan] BETWEEN 1 AND 100 AND [ThuTu] >= 1"));
            e.HasKey(x => new { x.MaLoi, x.MaBaiTapSua });
            e.Property(x => x.MaLoi).HasMaxLength(50).IsUnicode(false);
            e.Property(x => x.NguonThamKhao).HasMaxLength(500);
            e.HasOne<DanhMucLoiAI>().WithMany().HasForeignKey(x => x.MaLoi).OnDelete(DeleteBehavior.Cascade);
            e.HasOne<BaiTap>().WithMany().HasForeignKey(x => x.MaBaiTapSua).OnDelete(DeleteBehavior.Restrict);
        });
        modelBuilder.Entity<BaiThemBuoiTap>(e =>
        {
            e.ToTable("BAI_THEM_BUOI_TAP", t => t.HasCheckConstraint("CK_BAI_THEM_BUOI_TAP_SoLuong", "[SoHiep] BETWEEN 1 AND 10 AND [SoLan] BETWEEN 1 AND 100"));
            e.HasKey(x => new { x.MaBuoiTap, x.MaBaiTap });
            e.Property(x => x.MaLoiNguon).HasMaxLength(50).IsUnicode(false);
            e.HasOne<BuoiTap>().WithMany().HasForeignKey(x => x.MaBuoiTap).OnDelete(DeleteBehavior.Cascade);
            e.HasOne<BaiTap>().WithMany().HasForeignKey(x => x.MaBaiTap).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<DanhMucLoiAI>().WithMany().HasForeignKey(x => x.MaLoiNguon).OnDelete(DeleteBehavior.Restrict);
        });
        modelBuilder.Entity<CheckInNghiNgoi>(e =>
        {
            e.ToTable("CHECKIN_NGHI_NGOI", t =>
            {
                t.HasCheckConstraint("CK_CHECKIN_NGHI_NGOI_GioNgu", "[GioNgu] BETWEEN 0 AND 16");
                t.HasCheckConstraint("CK_CHECKIN_NGHI_NGOI_ThangDiem", "[NangLuong] BETWEEN 1 AND 5 AND [DauCo] BETWEEN 1 AND 5");
                t.HasCheckConstraint("CK_CHECKIN_NGHI_NGOI_SucKhoe", "[SucKhoe] IN ('Khoe','Met','Om')");
                t.HasCheckConstraint("CK_CHECKIN_NGHI_NGOI_TamTrang", "[TamTrang] BETWEEN 1 AND 5");
            });
            e.HasKey(x => x.MaCheckIn);
            e.Property(x => x.Ngay).HasColumnType("date");
            e.Property(x => x.GioNgu).HasColumnType("decimal(3,1)");
            e.Property(x => x.SucKhoe).HasMaxLength(10).IsUnicode(false).HasDefaultValue("Khoe");
            e.Property(x => x.TamTrang).HasDefaultValue(3);
            e.HasIndex(x => new { x.MaHoiVien, x.Ngay }).IsUnique();
            e.HasOne<HoiVien>().WithMany().HasForeignKey(x => x.MaHoiVien).OnDelete(DeleteBehavior.Restrict);
        });
        modelBuilder.Entity<CheckInDauCo>(e =>
        {
            e.ToTable("CHECKIN_DAU_CO", t =>
            {
                t.HasCheckConstraint("CK_CHECKIN_DAU_CO_NhomCo",
                    "[NhomCo] IN (N'Ngực',N'Lưng',N'Vai',N'Tay trước',N'Tay sau',N'Bụng',N'Mông',N'Đùi trước',N'Đùi sau',N'Bắp chân')");
                t.HasCheckConstraint("CK_CHECKIN_DAU_CO_MucDau", "[MucDau] BETWEEN 1 AND 5");
            });
            e.HasKey(x => x.MaCheckInDauCo);
            e.Property(x => x.NhomCo).HasMaxLength(30);
            e.HasIndex(x => new { x.MaCheckIn, x.NhomCo }).IsUnique().HasDatabaseName("IX_CHECKIN_DAU_CO_MaCheckIn_NhomCo");
            e.HasOne<CheckInNghiNgoi>().WithMany(x => x.DauCoTheoNhom).HasForeignKey(x => x.MaCheckIn).OnDelete(DeleteBehavior.Cascade);
        });
        modelBuilder.Entity<CaiDatHoiVien>(e =>
        {
            e.ToTable("CAI_DAT_HOI_VIEN");
            e.HasKey(x => x.MaHoiVien);
            e.Property(x => x.GioNhacNghiNgoi).HasDefaultValue(new TimeOnly(7, 0));
            e.Property(x => x.BatNhacNghiNgoi).HasDefaultValue(true);
            e.Property(x => x.NgayHoanCheckIn).HasColumnType("date");
            e.HasOne<HoiVien>().WithOne().HasForeignKey<CaiDatHoiVien>(x => x.MaHoiVien).OnDelete(DeleteBehavior.Restrict);
        });
        modelBuilder.Entity<YeuCauDatLaiMatKhau>(e =>
        {
            e.ToTable("YEU_CAU_DAT_LAI_MAT_KHAU", t =>
            {
                t.HasCheckConstraint("CK_YEU_CAU_DAT_LAI_MAT_KHAU_SoDienThoai", "[SoDienThoai] LIKE '0[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'");
                t.HasCheckConstraint("CK_YEU_CAU_DAT_LAI_MAT_KHAU_TrangThai", "[TrangThai] IN ('ChoXuLy','DaXuLy','TuChoi')");
            });
            e.HasKey(x => x.MaYeuCau);
            e.Property(x => x.SoDienThoai).HasMaxLength(15);
            e.Property(x => x.TrangThai).HasMaxLength(20).IsUnicode(false).HasDefaultValue("ChoXuLy");
            e.Property(x => x.GhiChu).HasMaxLength(300);
            e.HasIndex(x => x.SoDienThoai).IsUnique().HasFilter("[TrangThai] = 'ChoXuLy'")
                .HasDatabaseName("IX_YEU_CAU_DAT_LAI_MAT_KHAU_SoDienThoai_ChoXuLy");
            e.HasIndex(x => new { x.SoDienThoai, x.NgayTao });
            e.HasOne<HoiVien>().WithMany().HasForeignKey(x => x.MaHoiVien).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<NhanVien>().WithMany().HasForeignKey(x => x.MaNhanVienXuLy).OnDelete(DeleteBehavior.Restrict);
        });
        modelBuilder.Entity<ThamSoHeThong>(e =>
        {
            e.ToTable("THAM_SO_HE_THONG");
            e.HasKey(x => x.MaThamSo);
            e.Property(x => x.MaThamSo).HasMaxLength(50).IsUnicode(false);
            e.Property(x => x.GiaTri).HasColumnType("decimal(9,3)");
            e.Property(x => x.DonVi).HasMaxLength(20);
            e.Property(x => x.MoTa).HasMaxLength(300);
            e.Property(x => x.NguonThamKhao).HasMaxLength(500);
        });
        modelBuilder.Entity<ThongBaoDaDoc>(e =>
        {
            e.ToTable("THONG_BAO_DA_DOC", t => t.HasCheckConstraint("CK_THONG_BAO_DA_DOC_MaThongBao",
                "[MaThongBao] LIKE 'payment-%' OR [MaThongBao] LIKE 'registration-%' OR [MaThongBao] LIKE 'plan-%'"));
            e.HasKey(x => new { x.MaHoiVien, x.MaThongBao });
            e.Property(x => x.MaThongBao).HasMaxLength(50).IsUnicode(false);
            e.HasOne<HoiVien>().WithMany().HasForeignKey(x => x.MaHoiVien).OnDelete(DeleteBehavior.Restrict);
        });
        modelBuilder.Entity<ThucPham>(e =>
        {
            e.ToTable("THUC_PHAM", t =>
            {
                t.HasCheckConstraint("CK_THUC_PHAM_NhomNOVA", "[NhomNOVA] BETWEEN 1 AND 4");
                t.HasCheckConstraint("CK_THUC_PHAM_Nhom", "[NhomThucPham] IN ('ThitCa','TrungSuaDau','TinhBot','RauCu','TraiCay','ChatBeoHat')");
                t.HasCheckConstraint("CK_THUC_PHAM_DinhDuong", "[KcalMoi100G] >= 0 AND [ProteinGMoi100G] >= 0 AND [ChatBeoGMoi100G] >= 0 AND [ChatBeoBaoHoaGMoi100G] >= 0 AND [DuongTuDoGMoi100G] >= 0 AND [MuoiGMoi100G] >= 0");
            });
            e.HasKey(x => x.MaThucPham);
            e.Property(x => x.TenThucPham).HasMaxLength(200);
            e.Property(x => x.NhomThucPham).HasMaxLength(30).IsUnicode(false).HasDefaultValue("ThitCa");
            e.Property(x => x.Nguon).HasMaxLength(300);
            e.HasIndex(x => x.TenThucPham).IsUnique();
        });
        modelBuilder.Entity<NoiBan>(e =>
        {
            e.ToTable("NOI_BAN", t => t.HasCheckConstraint("CK_NOI_BAN_Loai", "[LoaiNoiBan] IN ('SieuThi','TienLoi','BachHoa','Cho')"));
            e.HasKey(x => x.MaNoiBan);
            e.Property(x => x.TenNoiBan).HasMaxLength(120);
            e.Property(x => x.LoaiNoiBan).HasMaxLength(20).IsUnicode(false);
            e.Property(x => x.KhuVuc).HasMaxLength(100);
            e.HasIndex(x => x.TenNoiBan).IsUnique();
        });
        modelBuilder.Entity<GiaThucPham>(e =>
        {
            e.ToTable("GIA_THUC_PHAM", t =>
            {
                t.HasCheckConstraint("CK_GIA_THUC_PHAM_Gia", "[GiaVnd] > 0");
                t.HasCheckConstraint("CK_GIA_THUC_PHAM_KhoiLuong", "[KhoiLuongGram] > 0");
            });
            e.HasKey(x => x.MaGia);
            e.Property(x => x.NgayGhiNhan).HasColumnType("date");
            e.Property(x => x.NguonUrl).HasMaxLength(1000);
            e.HasIndex(x => new { x.MaThucPham, x.MaNoiBan, x.NgayGhiNhan }).IsUnique();
            e.HasIndex(x => new { x.MaThucPham, x.NgayGhiNhan });
            e.HasOne<ThucPham>().WithMany().HasForeignKey(x => x.MaThucPham).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<NoiBan>().WithMany().HasForeignKey(x => x.MaNoiBan).OnDelete(DeleteBehavior.Restrict);
        });
        modelBuilder.Entity<GiaRiengHoiVien>(e =>
        {
            e.ToTable("GIA_RIENG_HOI_VIEN", t =>
            {
                t.HasCheckConstraint("CK_GIA_RIENG_HOI_VIEN_Gia", "[GiaVnd] > 0");
                t.HasCheckConstraint("CK_GIA_RIENG_HOI_VIEN_KhoiLuong", "[KhoiLuongGram] > 0");
            });
            e.HasKey(x => new { x.MaHoiVien, x.MaThucPham });
            e.Property(x => x.NgayCapNhat).HasColumnType("date");
            e.HasOne<HoiVien>().WithMany().HasForeignKey(x => x.MaHoiVien).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<ThucPham>().WithMany().HasForeignKey(x => x.MaThucPham).OnDelete(DeleteBehavior.Restrict);
        });
        modelBuilder.Entity<MonAn>(e =>
        {
            e.ToTable("MON_AN", t =>
            {
                t.HasCheckConstraint("CK_MON_AN_LoaiBua", "[LoaiBua] IN ('Sang','Trua','Toi')");
                t.HasCheckConstraint("CK_MON_AN_CachCheBien", "[CachCheBien] IN ('Luoc','Hap','ApChao','Canh','NoiChienKhongDau','Song')");
            });
            e.HasKey(x => x.MaMonAn);
            e.Property(x => x.TenMon).HasMaxLength(200);
            e.Property(x => x.LoaiBua).HasMaxLength(12).IsUnicode(false);
            e.Property(x => x.CachCheBien).HasMaxLength(30).IsUnicode(false);
            e.HasIndex(x => new { x.TenMon, x.LoaiBua }).IsUnique();
        });
        modelBuilder.Entity<CongThucMon>(e =>
        {
            e.ToTable("CONG_THUC_MON", t =>
            {
                t.HasCheckConstraint("CK_CONG_THUC_MON_SoGram", "[SoGram] > 0");
                t.HasCheckConstraint("CK_CONG_THUC_MON_SoTrung", "[SoTrung] IS NULL OR [SoTrung] >= 0");
                t.HasCheckConstraint("CK_CONG_THUC_MON_SoPhanCa", "[SoPhanCaNhieuThuyNgan] IS NULL OR [SoPhanCaNhieuThuyNgan] >= 0");
            });
            e.HasKey(x => new { x.MaMonAn, x.MaThucPham });
            e.HasOne<MonAn>().WithMany().HasForeignKey(x => x.MaMonAn).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<ThucPham>().WithMany().HasForeignKey(x => x.MaThucPham).OnDelete(DeleteBehavior.Restrict);
        });
        modelBuilder.Entity<HoSoDinhDuong>(e =>
        {
            e.ToTable("HO_SO_DINH_DUONG", t =>
            {
                t.HasCheckConstraint("CK_HO_SO_DINH_DUONG_MucTieu", "[MucTieu] IN (N'Giảm cân',N'Tăng cân',N'Duy trì',N'Tăng cơ giảm mỡ')");
                t.HasCheckConstraint("CK_HO_SO_DINH_DUONG_HeSoVanDong", "[HeSoVanDong] BETWEEN 1.2 AND 1.9");
                t.HasCheckConstraint("CK_HO_SO_DINH_DUONG_NganSach", "[NganSachNgayVnd] > 0");
            });
            e.HasKey(x => x.MaHoiVien);
            e.Property(x => x.MucTieu).HasMaxLength(30);
            e.HasOne<HoiVien>().WithOne().HasForeignKey<HoSoDinhDuong>(x => x.MaHoiVien).OnDelete(DeleteBehavior.Restrict);
        });
        modelBuilder.Entity<BuaAnGoiY>(e =>
        {
            e.ToTable("BUA_AN_GOI_Y", t =>
            {
                t.HasCheckConstraint("CK_BUA_AN_GOI_Y_LoaiBua", "[LoaiBua] IN ('Sang','Trua','Toi')");
                t.HasCheckConstraint("CK_BUA_AN_GOI_Y_TrangThai", "[TrangThai] IN ('GoiY','DaAn','AnKhac')");
                t.HasCheckConstraint("CK_BUA_AN_GOI_Y_SoPhan", "[SoPhan] BETWEEN 0.5 AND 3");
            });
            e.HasKey(x => x.MaBuaAn);
            e.Property(x => x.Ngay).HasColumnType("date");
            e.Property(x => x.LoaiBua).HasMaxLength(12).IsUnicode(false);
            e.Property(x => x.SoPhan).HasColumnType("decimal(3,1)").HasPrecision(3, 1).HasDefaultValue(1m);
            e.Property(x => x.TrangThai).HasMaxLength(12).IsUnicode(false).HasDefaultValue("GoiY");
            e.HasIndex(x => new { x.MaHoiVien, x.Ngay, x.LoaiBua }).IsUnique();
            e.HasOne<HoiVien>().WithMany().HasForeignKey(x => x.MaHoiVien).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<MonAn>().WithMany().HasForeignKey(x => x.MaMonAn).OnDelete(DeleteBehavior.Restrict);
        });
        modelBuilder.Entity<NguyenLieuDaMua>(e =>
        {
            // 01/01/1900 was a Monday, so the check does not depend on SET DATEFIRST.
            e.ToTable("NGUYEN_LIEU_DA_MUA", t =>
                t.HasCheckConstraint("CK_NGUYEN_LIEU_DA_MUA_ThuHai", "DATEDIFF(day, '19000101', [TuanBatDau]) % 7 = 0"));
            e.HasKey(x => new { x.MaHoiVien, x.TuanBatDau, x.MaThucPham });
            e.Property(x => x.TuanBatDau).HasColumnType("date");
            e.Property(x => x.NgayMua).HasColumnType("date");
            e.HasOne<HoiVien>().WithMany().HasForeignKey(x => x.MaHoiVien).OnDelete(DeleteBehavior.Restrict);
            e.HasOne<ThucPham>().WithMany().HasForeignKey(x => x.MaThucPham).OnDelete(DeleteBehavior.Restrict);
        });
        modelBuilder.Entity<NguongAnToan>(e =>
        {
            e.ToTable("NGUONG_AN_TOAN", t =>
            {
                t.HasCheckConstraint("CK_NGUONG_AN_TOAN_GiaTri", "[GiaTri] >= 0");
                t.HasCheckConstraint("CK_NGUONG_AN_TOAN_MucCanhBao", "[MucCanhBao] IN ('Reminder','Red','Info')");
            });
            e.HasKey(x => x.MaNguong);
            e.Property(x => x.MaNguong).HasMaxLength(50).IsUnicode(false);
            e.Property(x => x.DonVi).HasMaxLength(40);
            e.Property(x => x.MucCanhBao).HasMaxLength(20).IsUnicode(false);
            e.Property(x => x.DieuKienApDung).HasMaxLength(50).IsUnicode(false);
            e.Property(x => x.Nguon).HasMaxLength(300);
        });

        // Domain of every status/method column, generated from the constants the services use so SQL and code cannot drift apart.
        void Domain<T>(string name, string sql) where T : class => modelBuilder.Entity<T>().ToTable(t => t.HasCheckConstraint(name, sql));
        Domain<AppUser>("CK_AspNetUsers_TrangThai", In("TrangThai", MemberStatuses.Active, MemberStatuses.Inactive));
        Domain<NhanVien>("CK_NHAN_VIEN_TrangThai", In("TrangThai", MemberStatuses.Active, MemberStatuses.Inactive));
        Domain<HoiVien>("CK_HOI_VIEN_TrangThai", In("TrangThai", MemberStatuses.Active, MemberStatuses.Inactive));
        Domain<HoiVien>("CK_HOI_VIEN_GioiTinh", In("GioiTinh", OnboardingOptions.Genders));
        Domain<GoiTap>("CK_GOI_TAP_TrangThai", In("TrangThai", PackageStatuses.Active, PackageStatuses.Inactive));
        Domain<KhuyenMai>("CK_KHUYEN_MAI_TrangThai", In("TrangThai", PromotionStatuses.Active, PromotionStatuses.Stopped));
        Domain<DangKyGoiTap>("CK_DANG_KY_TrangThai", In("TrangThai", RegistrationStatuses.PendingPayment, RegistrationStatuses.Active, RegistrationStatuses.Cancelled));
        Domain<ThanhToan>("CK_THANH_TOAN_TrangThai", In("TrangThai", PaymentStatuses.Pending, PaymentStatuses.Succeeded, PaymentStatuses.Failed));
        Domain<ThanhToan>("CK_THANH_TOAN_PhuongThuc", In("PhuongThuc", PaymentMethods.Cash, PaymentMethods.Qr));
        Domain<BaoLuu>("CK_BAO_LUU_TrangThai", In("TrangThai", FreezeStatuses.Pending, FreezeStatuses.Approved, FreezeStatuses.Rejected));
        Domain<LichSuCheckIn>("CK_CHECKIN_TrangThai", In("TrangThai", CheckInStatuses.Succeeded, CheckInStatuses.FaceFailed));
        Domain<LichSuCheckIn>("CK_CHECKIN_PhuongThuc", In("PhuongThuc", CheckInMethods.Manual, CheckInMethods.QrCode, CheckInMethods.Face));
        Domain<LichSuCheckIn>("CK_CHECKIN_NhanDienThatBai", $"[TrangThai] <> N'{CheckInStatuses.FaceFailed}' OR [PhuongThuc] = N'{CheckInMethods.Face}'");
        Domain<LichSuCheckIn>("CK_CHECKIN_LyDoVaoLai", $"[LyDoVaoLai] IS NULL OR ([PhuongThuc] = N'{CheckInMethods.Manual}' AND LEN([LyDoVaoLai]) > 0)");
        Domain<HangHoa>("CK_HANG_HOA_TrangThai", In("TrangThai", GoodsStatuses.Active, GoodsStatuses.Inactive));
        Domain<PhieuNhapXuatKho>("CK_PHIEU_KHO_LoaiPhieu", In("LoaiPhieu", DocumentTypes.Inbound, DocumentTypes.Outbound, DocumentTypes.Sale));
        Domain<PhieuNhapXuatKho>("CK_PHIEU_KHO_TrangThai", In("TrangThai", DocumentStatuses.Draft, DocumentStatuses.Confirming, DocumentStatuses.Confirmed, DocumentStatuses.PendingPayment, DocumentStatuses.Cancelled));
        Domain<ThietBi>("CK_THIET_BI_TrangThai", In("TrangThai", EquipmentStatuses.Active, EquipmentStatuses.UnderMaintenance, EquipmentStatuses.Retired));
        Domain<HoSoTapLuyen>("CK_HO_SO_TrinhDo", In("TrinhDo", OnboardingOptions.Levels));
        Domain<HoSoTapLuyen>("CK_HO_SO_NoiTap", In("NoiTap", OnboardingOptions.Places));
        Domain<BaiTap>("CK_BAI_TAP_NhomCoChinh", In("NhomCoChinh", MuscleGroups.All));
        Domain<BaiTap>("CK_BAI_TAP_DungCu", In("DungCu", EquipmentCodes.All));
        Domain<KeHoachTapLuyen>("CK_KE_HOACH_TrangThai", In("TrangThai", PlanStatuses.Suggested, PlanStatuses.Active, PlanStatuses.Ended));
        Domain<BuoiTap>("CK_BUOI_TAP_TrangThai", In("TrangThai", SessionStatuses.Scheduled, SessionStatuses.Completed));

        foreach (var entityType in modelBuilder.Model.GetEntityTypes())
        {
            foreach (var property in entityType.GetProperties())
            {
                if (property.ClrType == typeof(string) && property.GetMaxLength() is null)
                    property.SetMaxLength(256);
                if (property.ClrType == typeof(decimal) && property.GetColumnType() is null)
                    property.SetColumnType(property.Name == "DoTinCay" ? "decimal(5,4)" : "decimal(18,2)");
            }
        }

        modelBuilder.Entity<ThanhToan>().Property(x => x.MaYeuCau).HasMaxLength(64);
        modelBuilder.Entity<HangHoa>().Property(x => x.TenHang).HasMaxLength(200);
        modelBuilder.Entity<GoiTap>().Property(x => x.MoTa).HasMaxLength(2000);
        modelBuilder.Entity<BaiTap>().Property(x => x.MoTa).HasMaxLength(2000);
        modelBuilder.Entity<BaiTap>().Property(x => x.LinkVideo).HasMaxLength(1000);
        modelBuilder.Entity<BaiTap>().Property(x => x.HuongDan).HasColumnType("nvarchar(max)").Metadata.SetMaxLength(null);
        modelBuilder.Entity<KetQuaPhanTichAI>().Property(x => x.NhanXet).HasMaxLength(2000);
    }

    // NULL passes a CHECK (UNKNOWN), so optional columns stay optional.
    private static string In(string column, params string[] values) => $"[{column}] IN ({string.Join(", ", values.Select(v => $"N'{v}'"))})";
}
