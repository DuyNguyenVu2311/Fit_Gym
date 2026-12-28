IF OBJECT_ID(N'[__EFMigrationsHistory]') IS NULL
BEGIN
    CREATE TABLE [__EFMigrationsHistory] (
        [MigrationId] nvarchar(150) NOT NULL,
        [ProductVersion] nvarchar(32) NOT NULL,
        CONSTRAINT [PK___EFMigrationsHistory] PRIMARY KEY ([MigrationId])
    );
END;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE TABLE [AspNetRoles] (
        [Id] int NOT NULL IDENTITY,
        [Name] nvarchar(256) NULL,
        [NormalizedName] nvarchar(256) NULL,
        [ConcurrencyStamp] nvarchar(256) NULL,
        CONSTRAINT [PK_AspNetRoles] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE TABLE [AspNetUsers] (
        [Id] int NOT NULL IDENTITY,
        [HoTen] nvarchar(256) NOT NULL,
        [TrangThai] nvarchar(256) NOT NULL,
        [UserName] nvarchar(256) NULL,
        [NormalizedUserName] nvarchar(256) NULL,
        [Email] nvarchar(256) NULL,
        [NormalizedEmail] nvarchar(256) NULL,
        [EmailConfirmed] bit NOT NULL,
        [PasswordHash] nvarchar(256) NULL,
        [SecurityStamp] nvarchar(256) NULL,
        [ConcurrencyStamp] nvarchar(256) NULL,
        [PhoneNumber] nvarchar(256) NULL,
        [PhoneNumberConfirmed] bit NOT NULL,
        [TwoFactorEnabled] bit NOT NULL,
        [LockoutEnd] datetimeoffset NULL,
        [LockoutEnabled] bit NOT NULL,
        [AccessFailedCount] int NOT NULL,
        CONSTRAINT [PK_AspNetUsers] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE TABLE [BAI_TAP] (
        [MaBaiTap] int NOT NULL IDENTITY,
        [TenBaiTap] nvarchar(256) NOT NULL,
        [NhomCoChinh] nvarchar(256) NOT NULL,
        [MoTa] nvarchar(2000) NULL,
        [LinkVideo] nvarchar(1000) NULL,
        [HoTroAI] bit NOT NULL,
        CONSTRAINT [PK_BAI_TAP] PRIMARY KEY ([MaBaiTap])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE TABLE [GOI_TAP] (
        [MaGoiTap] int NOT NULL IDENTITY,
        [TenGoi] nvarchar(256) NOT NULL,
        [ThoiHanThang] int NOT NULL,
        [GiaTien] decimal(18,2) NOT NULL,
        [MoTa] nvarchar(2000) NULL,
        [TrangThai] nvarchar(256) NOT NULL,
        CONSTRAINT [PK_GOI_TAP] PRIMARY KEY ([MaGoiTap]),
        CONSTRAINT [CK_GOI_TAP_Gia] CHECK ([GiaTien] >= 0),
        CONSTRAINT [CK_GOI_TAP_ThoiHan] CHECK ([ThoiHanThang] > 0)
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE TABLE [HANG_HOA] (
        [MaHangHoa] int NOT NULL IDENTITY,
        [TenHang] nvarchar(200) NOT NULL,
        [DonViTinh] nvarchar(256) NOT NULL,
        [GiaBan] decimal(18,2) NOT NULL,
        [TrangThai] nvarchar(256) NOT NULL,
        CONSTRAINT [PK_HANG_HOA] PRIMARY KEY ([MaHangHoa]),
        CONSTRAINT [CK_HANG_HOA_GiaBan] CHECK ([GiaBan] >= 0)
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE TABLE [THIET_BI] (
        [MaThietBi] int NOT NULL IDENTITY,
        [TenThietBi] nvarchar(256) NOT NULL,
        [PhanLoai] nvarchar(256) NOT NULL,
        [NgayMua] datetime2 NOT NULL,
        [TrangThai] nvarchar(256) NOT NULL,
        CONSTRAINT [PK_THIET_BI] PRIMARY KEY ([MaThietBi])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE TABLE [AspNetRoleClaims] (
        [Id] int NOT NULL IDENTITY,
        [RoleId] int NOT NULL,
        [ClaimType] nvarchar(256) NULL,
        [ClaimValue] nvarchar(256) NULL,
        CONSTRAINT [PK_AspNetRoleClaims] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_AspNetRoleClaims_AspNetRoles_RoleId] FOREIGN KEY ([RoleId]) REFERENCES [AspNetRoles] ([Id]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE TABLE [AspNetUserClaims] (
        [Id] int NOT NULL IDENTITY,
        [UserId] int NOT NULL,
        [ClaimType] nvarchar(256) NULL,
        [ClaimValue] nvarchar(256) NULL,
        CONSTRAINT [PK_AspNetUserClaims] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_AspNetUserClaims_AspNetUsers_UserId] FOREIGN KEY ([UserId]) REFERENCES [AspNetUsers] ([Id]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE TABLE [AspNetUserLogins] (
        [LoginProvider] nvarchar(256) NOT NULL,
        [ProviderKey] nvarchar(256) NOT NULL,
        [ProviderDisplayName] nvarchar(256) NULL,
        [UserId] int NOT NULL,
        CONSTRAINT [PK_AspNetUserLogins] PRIMARY KEY ([LoginProvider], [ProviderKey]),
        CONSTRAINT [FK_AspNetUserLogins_AspNetUsers_UserId] FOREIGN KEY ([UserId]) REFERENCES [AspNetUsers] ([Id]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE TABLE [AspNetUserRoles] (
        [UserId] int NOT NULL,
        [RoleId] int NOT NULL,
        CONSTRAINT [PK_AspNetUserRoles] PRIMARY KEY ([UserId], [RoleId]),
        CONSTRAINT [FK_AspNetUserRoles_AspNetRoles_RoleId] FOREIGN KEY ([RoleId]) REFERENCES [AspNetRoles] ([Id]) ON DELETE CASCADE,
        CONSTRAINT [FK_AspNetUserRoles_AspNetUsers_UserId] FOREIGN KEY ([UserId]) REFERENCES [AspNetUsers] ([Id]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE TABLE [AspNetUserTokens] (
        [UserId] int NOT NULL,
        [LoginProvider] nvarchar(256) NOT NULL,
        [Name] nvarchar(256) NOT NULL,
        [Value] nvarchar(256) NULL,
        CONSTRAINT [PK_AspNetUserTokens] PRIMARY KEY ([UserId], [LoginProvider], [Name]),
        CONSTRAINT [FK_AspNetUserTokens_AspNetUsers_UserId] FOREIGN KEY ([UserId]) REFERENCES [AspNetUsers] ([Id]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE TABLE [HOI_VIEN] (
        [MaHoiVien] int NOT NULL IDENTITY,
        [MaTaiKhoan] int NULL,
        [HoTen] nvarchar(256) NOT NULL,
        [NgaySinh] datetime2 NULL,
        [GioiTinh] nvarchar(256) NULL,
        [DiaChi] nvarchar(256) NULL,
        [SoDienThoai] nvarchar(256) NOT NULL,
        [NgayThamGia] datetime2 NOT NULL,
        [TrangThai] nvarchar(256) NOT NULL,
        CONSTRAINT [PK_HOI_VIEN] PRIMARY KEY ([MaHoiVien]),
        CONSTRAINT [FK_HOI_VIEN_AspNetUsers_MaTaiKhoan] FOREIGN KEY ([MaTaiKhoan]) REFERENCES [AspNetUsers] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE TABLE [NHAN_VIEN] (
        [MaNhanVien] int NOT NULL IDENTITY,
        [MaTaiKhoan] int NOT NULL,
        [HoTen] nvarchar(256) NOT NULL,
        [ChucVu] nvarchar(256) NOT NULL,
        [NgayVaoLam] datetime2 NOT NULL,
        [TrangThai] nvarchar(256) NOT NULL,
        CONSTRAINT [PK_NHAN_VIEN] PRIMARY KEY ([MaNhanVien]),
        CONSTRAINT [FK_NHAN_VIEN_AspNetUsers_MaTaiKhoan] FOREIGN KEY ([MaTaiKhoan]) REFERENCES [AspNetUsers] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE TABLE [DONG_Y_SINH_TRAC_HOC] (
        [MaDongY] int NOT NULL IDENTITY,
        [MaHoiVien] int NOT NULL,
        [NgayDongY] datetime2 NOT NULL,
        [NgayRutLai] datetime2 NULL,
        [PhienBanNoiDung] nvarchar(256) NOT NULL,
        CONSTRAINT [PK_DONG_Y_SINH_TRAC_HOC] PRIMARY KEY ([MaDongY]),
        CONSTRAINT [CK_DONG_Y_NgayRutLai] CHECK ([NgayRutLai] IS NULL OR [NgayRutLai] >= [NgayDongY]),
        CONSTRAINT [FK_DONG_Y_SINH_TRAC_HOC_HOI_VIEN_MaHoiVien] FOREIGN KEY ([MaHoiVien]) REFERENCES [HOI_VIEN] ([MaHoiVien]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE TABLE [DU_LIEU_KHUON_MAT] (
        [MaDuLieuMat] int NOT NULL IDENTITY,
        [MaHoiVien] int NOT NULL,
        [VectorKhuonMat] varbinary(max) NOT NULL,
        [PhienBanMoHinh] nvarchar(256) NOT NULL,
        [NgayTao] datetime2 NOT NULL,
        [DangHoatDong] bit NOT NULL,
        CONSTRAINT [PK_DU_LIEU_KHUON_MAT] PRIMARY KEY ([MaDuLieuMat]),
        CONSTRAINT [FK_DU_LIEU_KHUON_MAT_HOI_VIEN_MaHoiVien] FOREIGN KEY ([MaHoiVien]) REFERENCES [HOI_VIEN] ([MaHoiVien]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE TABLE [HO_SO_TAP_LUYEN] (
        [MaHoSo] int NOT NULL IDENTITY,
        [MaHoiVien] int NOT NULL,
        [MucTieu] nvarchar(256) NOT NULL,
        [TrinhDo] nvarchar(256) NOT NULL,
        [SoNgayTuan] int NOT NULL,
        [SoPhutBuoi] int NOT NULL,
        [DieuKienTap] nvarchar(256) NULL,
        CONSTRAINT [PK_HO_SO_TAP_LUYEN] PRIMARY KEY ([MaHoSo]),
        CONSTRAINT [CK_HO_SO_SoNgayTuan] CHECK ([SoNgayTuan] BETWEEN 1 AND 7),
        CONSTRAINT [CK_HO_SO_SoPhutBuoi] CHECK ([SoPhutBuoi] > 0),
        CONSTRAINT [FK_HO_SO_TAP_LUYEN_HOI_VIEN_MaHoiVien] FOREIGN KEY ([MaHoiVien]) REFERENCES [HOI_VIEN] ([MaHoiVien]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE TABLE [KE_HOACH_TAP_LUYEN] (
        [MaKeHoach] int NOT NULL IDENTITY,
        [MaHoiVien] int NOT NULL,
        [TenKeHoach] nvarchar(256) NOT NULL,
        [NgayBatDau] datetime2 NOT NULL,
        [NgayKetThuc] datetime2 NOT NULL,
        [TrangThai] nvarchar(256) NOT NULL,
        CONSTRAINT [PK_KE_HOACH_TAP_LUYEN] PRIMARY KEY ([MaKeHoach]),
        CONSTRAINT [CK_KE_HOACH_ThoiHan] CHECK ([NgayKetThuc] >= [NgayBatDau]),
        CONSTRAINT [FK_KE_HOACH_TAP_LUYEN_HOI_VIEN_MaHoiVien] FOREIGN KEY ([MaHoiVien]) REFERENCES [HOI_VIEN] ([MaHoiVien]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE TABLE [DANG_KY_GOI_TAP] (
        [MaDangKy] int NOT NULL IDENTITY,
        [MaHoiVien] int NOT NULL,
        [MaGoiTap] int NOT NULL,
        [MaNhanVien] int NOT NULL,
        [NgayBatDau] datetime2 NOT NULL,
        [NgayKetThuc] datetime2 NOT NULL,
        [TongTien] decimal(18,2) NOT NULL,
        [TrangThai] nvarchar(256) NOT NULL,
        CONSTRAINT [PK_DANG_KY_GOI_TAP] PRIMARY KEY ([MaDangKy]),
        CONSTRAINT [CK_DANG_KY_ThoiHan] CHECK ([NgayKetThuc] > [NgayBatDau]),
        CONSTRAINT [CK_DANG_KY_TongTien] CHECK ([TongTien] >= 0),
        CONSTRAINT [FK_DANG_KY_GOI_TAP_GOI_TAP_MaGoiTap] FOREIGN KEY ([MaGoiTap]) REFERENCES [GOI_TAP] ([MaGoiTap]) ON DELETE NO ACTION,
        CONSTRAINT [FK_DANG_KY_GOI_TAP_HOI_VIEN_MaHoiVien] FOREIGN KEY ([MaHoiVien]) REFERENCES [HOI_VIEN] ([MaHoiVien]) ON DELETE NO ACTION,
        CONSTRAINT [FK_DANG_KY_GOI_TAP_NHAN_VIEN_MaNhanVien] FOREIGN KEY ([MaNhanVien]) REFERENCES [NHAN_VIEN] ([MaNhanVien]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE TABLE [LICH_SU_BAO_TRI] (
        [MaBaoTri] int NOT NULL IDENTITY,
        [MaThietBi] int NOT NULL,
        [MaNhanVien] int NOT NULL,
        [NgayBaoTri] datetime2 NOT NULL,
        [MoTa] nvarchar(256) NOT NULL,
        [ChiPhi] decimal(18,2) NOT NULL,
        CONSTRAINT [PK_LICH_SU_BAO_TRI] PRIMARY KEY ([MaBaoTri]),
        CONSTRAINT [CK_BAO_TRI_ChiPhi] CHECK ([ChiPhi] >= 0),
        CONSTRAINT [FK_LICH_SU_BAO_TRI_NHAN_VIEN_MaNhanVien] FOREIGN KEY ([MaNhanVien]) REFERENCES [NHAN_VIEN] ([MaNhanVien]) ON DELETE NO ACTION,
        CONSTRAINT [FK_LICH_SU_BAO_TRI_THIET_BI_MaThietBi] FOREIGN KEY ([MaThietBi]) REFERENCES [THIET_BI] ([MaThietBi]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE TABLE [PHIEU_NHAP_XUAT_KHO] (
        [MaPhieu] int NOT NULL IDENTITY,
        [MaNhanVien] int NOT NULL,
        [LoaiPhieu] nvarchar(256) NOT NULL,
        [NgayLap] datetime2 NOT NULL,
        [TrangThai] nvarchar(256) NOT NULL,
        [NgayXacNhan] datetime2 NULL,
        [MaNguoiXacNhan] int NULL,
        [GhiChu] nvarchar(256) NULL,
        CONSTRAINT [PK_PHIEU_NHAP_XUAT_KHO] PRIMARY KEY ([MaPhieu]),
        CONSTRAINT [FK_PHIEU_NHAP_XUAT_KHO_NHAN_VIEN_MaNguoiXacNhan] FOREIGN KEY ([MaNguoiXacNhan]) REFERENCES [NHAN_VIEN] ([MaNhanVien]) ON DELETE NO ACTION,
        CONSTRAINT [FK_PHIEU_NHAP_XUAT_KHO_NHAN_VIEN_MaNhanVien] FOREIGN KEY ([MaNhanVien]) REFERENCES [NHAN_VIEN] ([MaNhanVien]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE TABLE [BUOI_TAP] (
        [MaBuoiTap] int NOT NULL IDENTITY,
        [MaKeHoach] int NOT NULL,
        [NgayTap] datetime2 NOT NULL,
        [ThoiLuongPhut] int NOT NULL,
        [TrangThai] nvarchar(256) NOT NULL,
        [GhiChu] nvarchar(256) NULL,
        CONSTRAINT [PK_BUOI_TAP] PRIMARY KEY ([MaBuoiTap]),
        CONSTRAINT [CK_BUOI_TAP_ThoiLuong] CHECK ([ThoiLuongPhut] >= 0),
        CONSTRAINT [FK_BUOI_TAP_KE_HOACH_TAP_LUYEN_MaKeHoach] FOREIGN KEY ([MaKeHoach]) REFERENCES [KE_HOACH_TAP_LUYEN] ([MaKeHoach]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE TABLE [CHI_TIET_KE_HOACH] (
        [MaChiTietKeHoach] int NOT NULL IDENTITY,
        [MaKeHoach] int NOT NULL,
        [MaBaiTap] int NOT NULL,
        [ThuTrongTuan] int NOT NULL,
        [ThuTu] int NOT NULL,
        [SoHiep] int NOT NULL,
        [SoLan] int NOT NULL,
        [NghiGiay] int NOT NULL,
        CONSTRAINT [PK_CHI_TIET_KE_HOACH] PRIMARY KEY ([MaChiTietKeHoach]),
        CONSTRAINT [CK_CHI_TIET_KE_HOACH_SoHiep] CHECK ([SoHiep] > 0),
        CONSTRAINT [CK_CHI_TIET_KE_HOACH_SoLan] CHECK ([SoLan] > 0),
        CONSTRAINT [CK_CHI_TIET_KE_HOACH_Thu] CHECK ([ThuTrongTuan] BETWEEN 1 AND 7),
        CONSTRAINT [FK_CHI_TIET_KE_HOACH_BAI_TAP_MaBaiTap] FOREIGN KEY ([MaBaiTap]) REFERENCES [BAI_TAP] ([MaBaiTap]) ON DELETE NO ACTION,
        CONSTRAINT [FK_CHI_TIET_KE_HOACH_KE_HOACH_TAP_LUYEN_MaKeHoach] FOREIGN KEY ([MaKeHoach]) REFERENCES [KE_HOACH_TAP_LUYEN] ([MaKeHoach]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE TABLE [LICH_SU_CHECKIN] (
        [MaCheckIn] int NOT NULL IDENTITY,
        [MaDangKy] int NOT NULL,
        [ThoiGianVao] datetime2 NOT NULL,
        [PhuongThuc] nvarchar(256) NOT NULL,
        [TrangThai] nvarchar(256) NOT NULL,
        CONSTRAINT [PK_LICH_SU_CHECKIN] PRIMARY KEY ([MaCheckIn]),
        CONSTRAINT [FK_LICH_SU_CHECKIN_DANG_KY_GOI_TAP_MaDangKy] FOREIGN KEY ([MaDangKy]) REFERENCES [DANG_KY_GOI_TAP] ([MaDangKy]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE TABLE [CHI_TIET_PHIEU_KHO] (
        [MaChiTiet] int NOT NULL IDENTITY,
        [MaPhieu] int NOT NULL,
        [MaHangHoa] int NOT NULL,
        [SoLuong] int NOT NULL,
        [DonGia] decimal(18,2) NOT NULL,
        CONSTRAINT [PK_CHI_TIET_PHIEU_KHO] PRIMARY KEY ([MaChiTiet]),
        CONSTRAINT [CK_CHI_TIET_PHIEU_DonGia] CHECK ([DonGia] >= 0),
        CONSTRAINT [CK_CHI_TIET_PHIEU_SoLuong] CHECK ([SoLuong] > 0),
        CONSTRAINT [FK_CHI_TIET_PHIEU_KHO_HANG_HOA_MaHangHoa] FOREIGN KEY ([MaHangHoa]) REFERENCES [HANG_HOA] ([MaHangHoa]) ON DELETE NO ACTION,
        CONSTRAINT [FK_CHI_TIET_PHIEU_KHO_PHIEU_NHAP_XUAT_KHO_MaPhieu] FOREIGN KEY ([MaPhieu]) REFERENCES [PHIEU_NHAP_XUAT_KHO] ([MaPhieu]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE TABLE [THANH_TOAN] (
        [MaThanhToan] int NOT NULL IDENTITY,
        [MaDangKy] int NULL,
        [MaPhieuKho] int NULL,
        [MaNhanVien] int NOT NULL,
        [SoTien] decimal(18,2) NOT NULL,
        [NgayThanhToan] datetime2 NOT NULL,
        [PhuongThuc] nvarchar(256) NOT NULL,
        [TrangThai] nvarchar(256) NOT NULL,
        [MaYeuCau] nvarchar(64) NOT NULL,
        CONSTRAINT [PK_THANH_TOAN] PRIMARY KEY ([MaThanhToan]),
        CONSTRAINT [CK_THANH_TOAN_Nguon] CHECK (([MaDangKy] IS NOT NULL AND [MaPhieuKho] IS NULL) OR ([MaDangKy] IS NULL AND [MaPhieuKho] IS NOT NULL)),
        CONSTRAINT [CK_THANH_TOAN_SoTien] CHECK ([SoTien] >= 0),
        CONSTRAINT [FK_THANH_TOAN_DANG_KY_GOI_TAP_MaDangKy] FOREIGN KEY ([MaDangKy]) REFERENCES [DANG_KY_GOI_TAP] ([MaDangKy]) ON DELETE NO ACTION,
        CONSTRAINT [FK_THANH_TOAN_NHAN_VIEN_MaNhanVien] FOREIGN KEY ([MaNhanVien]) REFERENCES [NHAN_VIEN] ([MaNhanVien]) ON DELETE NO ACTION,
        CONSTRAINT [FK_THANH_TOAN_PHIEU_NHAP_XUAT_KHO_MaPhieuKho] FOREIGN KEY ([MaPhieuKho]) REFERENCES [PHIEU_NHAP_XUAT_KHO] ([MaPhieu]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE TABLE [KET_QUA_PHAN_TICH_AI] (
        [MaPhanTich] int NOT NULL IDENTITY,
        [MaBuoiTap] int NOT NULL,
        [MaBaiTap] int NOT NULL,
        [SoLanDemDuoc] int NOT NULL,
        [NhanXet] nvarchar(2000) NULL,
        [DoTinCay] decimal(5,4) NOT NULL,
        [NgayPhanTich] datetime2 NOT NULL,
        [PhienBanMoHinh] nvarchar(256) NOT NULL,
        CONSTRAINT [PK_KET_QUA_PHAN_TICH_AI] PRIMARY KEY ([MaPhanTich]),
        CONSTRAINT [CK_AI_DoTinCay] CHECK ([DoTinCay] BETWEEN 0 AND 1),
        CONSTRAINT [CK_AI_SoLan] CHECK ([SoLanDemDuoc] >= 0),
        CONSTRAINT [FK_KET_QUA_PHAN_TICH_AI_BAI_TAP_MaBaiTap] FOREIGN KEY ([MaBaiTap]) REFERENCES [BAI_TAP] ([MaBaiTap]) ON DELETE NO ACTION,
        CONSTRAINT [FK_KET_QUA_PHAN_TICH_AI_BUOI_TAP_MaBuoiTap] FOREIGN KEY ([MaBuoiTap]) REFERENCES [BUOI_TAP] ([MaBuoiTap]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE INDEX [IX_AspNetRoleClaims_RoleId] ON [AspNetRoleClaims] ([RoleId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [RoleNameIndex] ON [AspNetRoles] ([NormalizedName]) WHERE [NormalizedName] IS NOT NULL');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE INDEX [IX_AspNetUserClaims_UserId] ON [AspNetUserClaims] ([UserId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE INDEX [IX_AspNetUserLogins_UserId] ON [AspNetUserLogins] ([UserId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE INDEX [IX_AspNetUserRoles_RoleId] ON [AspNetUserRoles] ([RoleId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE INDEX [EmailIndex] ON [AspNetUsers] ([NormalizedEmail]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [UserNameIndex] ON [AspNetUsers] ([NormalizedUserName]) WHERE [NormalizedUserName] IS NOT NULL');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE INDEX [IX_BUOI_TAP_MaKeHoach] ON [BUOI_TAP] ([MaKeHoach]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE INDEX [IX_CHI_TIET_KE_HOACH_MaBaiTap] ON [CHI_TIET_KE_HOACH] ([MaBaiTap]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE INDEX [IX_CHI_TIET_KE_HOACH_MaKeHoach] ON [CHI_TIET_KE_HOACH] ([MaKeHoach]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE INDEX [IX_CHI_TIET_PHIEU_KHO_MaHangHoa] ON [CHI_TIET_PHIEU_KHO] ([MaHangHoa]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE INDEX [IX_CHI_TIET_PHIEU_KHO_MaPhieu] ON [CHI_TIET_PHIEU_KHO] ([MaPhieu]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE INDEX [IX_DANG_KY_GOI_TAP_MaGoiTap] ON [DANG_KY_GOI_TAP] ([MaGoiTap]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE INDEX [IX_DANG_KY_GOI_TAP_MaHoiVien] ON [DANG_KY_GOI_TAP] ([MaHoiVien]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE INDEX [IX_DANG_KY_GOI_TAP_MaNhanVien] ON [DANG_KY_GOI_TAP] ([MaNhanVien]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_DONG_Y_SINH_TRAC_HOC_MaHoiVien] ON [DONG_Y_SINH_TRAC_HOC] ([MaHoiVien]) WHERE [NgayRutLai] IS NULL');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE UNIQUE INDEX [IX_DU_LIEU_KHUON_MAT_MaHoiVien] ON [DU_LIEU_KHUON_MAT] ([MaHoiVien]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE UNIQUE INDEX [IX_HO_SO_TAP_LUYEN_MaHoiVien] ON [HO_SO_TAP_LUYEN] ([MaHoiVien]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_HOI_VIEN_MaTaiKhoan] ON [HOI_VIEN] ([MaTaiKhoan]) WHERE [MaTaiKhoan] IS NOT NULL');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE INDEX [IX_KE_HOACH_TAP_LUYEN_MaHoiVien] ON [KE_HOACH_TAP_LUYEN] ([MaHoiVien]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE INDEX [IX_KET_QUA_PHAN_TICH_AI_MaBaiTap] ON [KET_QUA_PHAN_TICH_AI] ([MaBaiTap]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE INDEX [IX_KET_QUA_PHAN_TICH_AI_MaBuoiTap] ON [KET_QUA_PHAN_TICH_AI] ([MaBuoiTap]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE INDEX [IX_LICH_SU_BAO_TRI_MaNhanVien] ON [LICH_SU_BAO_TRI] ([MaNhanVien]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE INDEX [IX_LICH_SU_BAO_TRI_MaThietBi] ON [LICH_SU_BAO_TRI] ([MaThietBi]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE INDEX [IX_LICH_SU_CHECKIN_MaDangKy] ON [LICH_SU_CHECKIN] ([MaDangKy]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE UNIQUE INDEX [IX_NHAN_VIEN_MaTaiKhoan] ON [NHAN_VIEN] ([MaTaiKhoan]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE INDEX [IX_PHIEU_NHAP_XUAT_KHO_MaNguoiXacNhan] ON [PHIEU_NHAP_XUAT_KHO] ([MaNguoiXacNhan]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE INDEX [IX_PHIEU_NHAP_XUAT_KHO_MaNhanVien] ON [PHIEU_NHAP_XUAT_KHO] ([MaNhanVien]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE INDEX [IX_THANH_TOAN_MaDangKy] ON [THANH_TOAN] ([MaDangKy]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE INDEX [IX_THANH_TOAN_MaNhanVien] ON [THANH_TOAN] ([MaNhanVien]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE INDEX [IX_THANH_TOAN_MaPhieuKho] ON [THANH_TOAN] ([MaPhieuKho]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    CREATE UNIQUE INDEX [IX_THANH_TOAN_MaYeuCau] ON [THANH_TOAN] ([MaYeuCau]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084137_InitialSchema'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261108084137_InitialSchema', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084637_AlignAccountWithErd'
)
BEGIN
    DECLARE @var0 sysname;
    SELECT @var0 = [d].[name]
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[AspNetUsers]') AND [c].[name] = N'HoTen');
    IF @var0 IS NOT NULL EXEC(N'ALTER TABLE [AspNetUsers] DROP CONSTRAINT [' + @var0 + '];');
    ALTER TABLE [AspNetUsers] DROP COLUMN [HoTen];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261108084637_AlignAccountWithErd'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261108084637_AlignAccountWithErd', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261119063212_AddOperatorProfileAndInitialSite'
)
BEGIN
    CREATE TABLE [DON_VI_SU_DUNG] (
        [MaDonVi] int NOT NULL,
        [TenDonVi] nvarchar(200) NOT NULL,
        [SoDienThoai] nvarchar(30) NULL,
        [Email] nvarchar(256) NULL,
        [Logo] varbinary(max) NULL,
        [LogoContentType] nvarchar(32) NULL,
        CONSTRAINT [PK_DON_VI_SU_DUNG] PRIMARY KEY ([MaDonVi]),
        CONSTRAINT [CK_DON_VI_SINGLE_INSTALL] CHECK ([MaDonVi] = 1)
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261119063212_AddOperatorProfileAndInitialSite'
)
BEGIN
    CREATE TABLE [CO_SO] (
        [MaCoSo] int NOT NULL IDENTITY,
        [MaDonVi] int NOT NULL,
        [TenCoSo] nvarchar(200) NOT NULL,
        [DiaChi] nvarchar(500) NOT NULL,
        CONSTRAINT [PK_CO_SO] PRIMARY KEY ([MaCoSo]),
        CONSTRAINT [FK_CO_SO_DON_VI_SU_DUNG_MaDonVi] FOREIGN KEY ([MaDonVi]) REFERENCES [DON_VI_SU_DUNG] ([MaDonVi]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261119063212_AddOperatorProfileAndInitialSite'
)
BEGIN
    CREATE UNIQUE INDEX [IX_CO_SO_MaDonVi_TenCoSo] ON [CO_SO] ([MaDonVi], [TenCoSo]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261119063212_AddOperatorProfileAndInitialSite'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261119063212_AddOperatorProfileAndInitialSite', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261122032520_AddOnlineRenewalOrigin'
)
BEGIN
    DECLARE @var1 sysname;
    SELECT @var1 = [d].[name]
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[THANH_TOAN]') AND [c].[name] = N'MaNhanVien');
    IF @var1 IS NOT NULL EXEC(N'ALTER TABLE [THANH_TOAN] DROP CONSTRAINT [' + @var1 + '];');
    ALTER TABLE [THANH_TOAN] ALTER COLUMN [MaNhanVien] int NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261122032520_AddOnlineRenewalOrigin'
)
BEGIN
    DECLARE @var2 sysname;
    SELECT @var2 = [d].[name]
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[DANG_KY_GOI_TAP]') AND [c].[name] = N'MaNhanVien');
    IF @var2 IS NOT NULL EXEC(N'ALTER TABLE [DANG_KY_GOI_TAP] DROP CONSTRAINT [' + @var2 + '];');
    ALTER TABLE [DANG_KY_GOI_TAP] ALTER COLUMN [MaNhanVien] int NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261122032520_AddOnlineRenewalOrigin'
)
BEGIN
    ALTER TABLE [DANG_KY_GOI_TAP] ADD [MaDangKyGoc] int NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261122032520_AddOnlineRenewalOrigin'
)
BEGIN
    CREATE INDEX [IX_DANG_KY_GOI_TAP_MaDangKyGoc] ON [DANG_KY_GOI_TAP] ([MaDangKyGoc]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261122032520_AddOnlineRenewalOrigin'
)
BEGIN
    ALTER TABLE [DANG_KY_GOI_TAP] ADD CONSTRAINT [FK_DANG_KY_GOI_TAP_DANG_KY_GOI_TAP_MaDangKyGoc] FOREIGN KEY ([MaDangKyGoc]) REFERENCES [DANG_KY_GOI_TAP] ([MaDangKy]) ON DELETE NO ACTION;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261122032520_AddOnlineRenewalOrigin'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261122032520_AddOnlineRenewalOrigin', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261122033105_AddGateEventId'
)
BEGIN
    ALTER TABLE [LICH_SU_CHECKIN] ADD [MaSuKien] nvarchar(64) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261122033105_AddGateEventId'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_LICH_SU_CHECKIN_MaSuKien] ON [LICH_SU_CHECKIN] ([MaSuKien]) WHERE [MaSuKien] IS NOT NULL');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261122033105_AddGateEventId'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261122033105_AddGateEventId', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261127104837_AddTrainingPlanApprovalTime'
)
BEGIN
    ALTER TABLE [KE_HOACH_TAP_LUYEN] ADD [NgayDuyet] datetime2 NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261127104837_AddTrainingPlanApprovalTime'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261127104837_AddTrainingPlanApprovalTime', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261129032235_DayPassSchema'
)
BEGIN
    ALTER TABLE [GOI_TAP] DROP CONSTRAINT [CK_GOI_TAP_ThoiHan];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261129032235_DayPassSchema'
)
BEGIN
    ALTER TABLE [DANG_KY_GOI_TAP] DROP CONSTRAINT [CK_DANG_KY_ThoiHan];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261129032235_DayPassSchema'
)
BEGIN
    ALTER TABLE [HOI_VIEN] ADD [LaHeThong] bit NOT NULL DEFAULT CAST(0 AS bit);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261129032235_DayPassSchema'
)
BEGIN
    ALTER TABLE [GOI_TAP] ADD [ThoiHanNgay] int NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261129032235_DayPassSchema'
)
BEGIN
    EXEC(N'ALTER TABLE [GOI_TAP] ADD CONSTRAINT [CK_GOI_TAP_ThoiHan] CHECK ([ThoiHanThang] > 0 OR [ThoiHanNgay] > 0)');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261129032235_DayPassSchema'
)
BEGIN
    EXEC(N'ALTER TABLE [DANG_KY_GOI_TAP] ADD CONSTRAINT [CK_DANG_KY_ThoiHan] CHECK ([NgayKetThuc] >= [NgayBatDau])');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261129032235_DayPassSchema'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261129032235_DayPassSchema', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261129032247_DayPassData'
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM GOI_TAP WHERE ThoiHanThang = 0 AND ThoiHanNgay = 1)
        INSERT INTO GOI_TAP (TenGoi, ThoiHanThang, ThoiHanNgay, GiaTien, MoTa, TrangThai)
        VALUES (N'Vé ngày', 0, 1, 30000, N'Khách vãng lai tập một ngày', N'HoatDong');

    IF NOT EXISTS (SELECT 1 FROM HOI_VIEN WHERE LaHeThong = 1)
        INSERT INTO HOI_VIEN (MaTaiKhoan, HoTen, NgaySinh, GioiTinh, DiaChi, SoDienThoai, NgayThamGia, TrangThai, LaHeThong)
        VALUES (NULL, N'Khách vãng lai', NULL, NULL, NULL, N'', CAST(GETDATE() AS date), N'HoatDong', 1);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261129032247_DayPassData'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261129032247_DayPassData', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261129040233_Promotions'
)
BEGIN
    ALTER TABLE [DANG_KY_GOI_TAP] ADD [GiaGoc] decimal(18,2) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261129040233_Promotions'
)
BEGIN
    ALTER TABLE [DANG_KY_GOI_TAP] ADD [MaKhuyenMai] int NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261129040233_Promotions'
)
BEGIN
    CREATE TABLE [KHUYEN_MAI] (
        [MaKhuyenMai] int NOT NULL IDENTITY,
        [TenKhuyenMai] nvarchar(200) NOT NULL,
        [MaGoiTap] int NOT NULL,
        [PhanTramGiam] int NOT NULL,
        [NgayBatDau] datetime2 NOT NULL,
        [NgayKetThuc] datetime2 NOT NULL,
        [TrangThai] nvarchar(20) NOT NULL,
        CONSTRAINT [PK_KHUYEN_MAI] PRIMARY KEY ([MaKhuyenMai]),
        CONSTRAINT [CK_KHUYEN_MAI_PhanTram] CHECK ([PhanTramGiam] BETWEEN 1 AND 100),
        CONSTRAINT [CK_KHUYEN_MAI_ThoiGian] CHECK ([NgayKetThuc] >= [NgayBatDau]),
        CONSTRAINT [FK_KHUYEN_MAI_GOI_TAP_MaGoiTap] FOREIGN KEY ([MaGoiTap]) REFERENCES [GOI_TAP] ([MaGoiTap]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261129040233_Promotions'
)
BEGIN
    CREATE INDEX [IX_DANG_KY_GOI_TAP_MaKhuyenMai] ON [DANG_KY_GOI_TAP] ([MaKhuyenMai]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261129040233_Promotions'
)
BEGIN
    CREATE INDEX [IX_KHUYEN_MAI_MaGoiTap_NgayBatDau_NgayKetThuc] ON [KHUYEN_MAI] ([MaGoiTap], [NgayBatDau], [NgayKetThuc]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261129040233_Promotions'
)
BEGIN
    ALTER TABLE [DANG_KY_GOI_TAP] ADD CONSTRAINT [FK_DANG_KY_GOI_TAP_KHUYEN_MAI_MaKhuyenMai] FOREIGN KEY ([MaKhuyenMai]) REFERENCES [KHUYEN_MAI] ([MaKhuyenMai]) ON DELETE NO ACTION;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261129040233_Promotions'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261129040233_Promotions', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261129075927_ShiftsAndAudit'
)
BEGIN
    ALTER TABLE [AspNetUsers] ADD [PhaiDoiMatKhau] bit NOT NULL DEFAULT CAST(0 AS bit);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261129075927_ShiftsAndAudit'
)
BEGIN
    CREATE TABLE [CA_LAM] (
        [MaCa] int NOT NULL IDENTITY,
        [MaNhanVien] int NOT NULL,
        [TuLuc] datetime2 NOT NULL,
        [DenLuc] datetime2 NOT NULL,
        [TienMatHeThong] decimal(18,2) NOT NULL,
        [TienMatThucDem] decimal(18,2) NOT NULL,
        [ChenhLech] decimal(18,2) NOT NULL,
        [QrHeThong] decimal(18,2) NOT NULL,
        [GhiChu] nvarchar(500) NULL,
        CONSTRAINT [PK_CA_LAM] PRIMARY KEY ([MaCa]),
        CONSTRAINT [FK_CA_LAM_NHAN_VIEN_MaNhanVien] FOREIGN KEY ([MaNhanVien]) REFERENCES [NHAN_VIEN] ([MaNhanVien]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261129075927_ShiftsAndAudit'
)
BEGIN
    CREATE TABLE [NHAT_KY_THAO_TAC] (
        [MaNhatKy] int NOT NULL IDENTITY,
        [MaTaiKhoan] int NULL,
        [TenDangNhap] nvarchar(256) NOT NULL,
        [ThoiGian] datetime2 NOT NULL,
        [HanhDong] nvarchar(100) NOT NULL,
        [DoiTuong] nvarchar(100) NOT NULL,
        [MaDoiTuong] int NULL,
        [ChiTiet] nvarchar(1000) NULL,
        CONSTRAINT [PK_NHAT_KY_THAO_TAC] PRIMARY KEY ([MaNhatKy])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261129075927_ShiftsAndAudit'
)
BEGIN
    CREATE INDEX [IX_CA_LAM_MaNhanVien_DenLuc] ON [CA_LAM] ([MaNhanVien], [DenLuc]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261129075927_ShiftsAndAudit'
)
BEGIN
    CREATE UNIQUE INDEX [IX_CA_LAM_MaNhanVien_TuLuc] ON [CA_LAM] ([MaNhanVien], [TuLuc]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261129075927_ShiftsAndAudit'
)
BEGIN
    CREATE INDEX [IX_NHAT_KY_THAO_TAC_ThoiGian] ON [NHAT_KY_THAO_TAC] ([ThoiGian]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261129075927_ShiftsAndAudit'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261129075927_ShiftsAndAudit', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261129080821_Freezes'
)
BEGIN
    CREATE TABLE [BAO_LUU] (
        [MaBaoLuu] int NOT NULL IDENTITY,
        [MaDangKy] int NOT NULL,
        [NgayBatDau] datetime2 NOT NULL,
        [SoNgay] int NOT NULL,
        [LyDo] nvarchar(500) NULL,
        [TrangThai] nvarchar(20) NOT NULL,
        [MaNguoiTao] int NOT NULL,
        [NgayTao] datetime2 NOT NULL,
        [MaNguoiDuyet] int NULL,
        [NgayDuyet] datetime2 NULL,
        CONSTRAINT [PK_BAO_LUU] PRIMARY KEY ([MaBaoLuu]),
        CONSTRAINT [CK_BAO_LUU_SoNgay] CHECK ([SoNgay] BETWEEN 1 AND 30),
        CONSTRAINT [FK_BAO_LUU_DANG_KY_GOI_TAP_MaDangKy] FOREIGN KEY ([MaDangKy]) REFERENCES [DANG_KY_GOI_TAP] ([MaDangKy]) ON DELETE NO ACTION,
        CONSTRAINT [FK_BAO_LUU_NHAN_VIEN_MaNguoiTao] FOREIGN KEY ([MaNguoiTao]) REFERENCES [NHAN_VIEN] ([MaNhanVien]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261129080821_Freezes'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_BAO_LUU_MaDangKy] ON [BAO_LUU] ([MaDangKy]) WHERE [TrangThai] <> N''TuChoi''');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261129080821_Freezes'
)
BEGIN
    CREATE INDEX [IX_BAO_LUU_MaNguoiTao] ON [BAO_LUU] ([MaNguoiTao]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261129080821_Freezes'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261129080821_Freezes', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261130125020_OverhaulWorkoutLogging'
)
BEGIN
    ALTER TABLE [HO_SO_TAP_LUYEN] ADD [CanNangMucTieuKg] decimal(5,1) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261130125020_OverhaulWorkoutLogging'
)
BEGIN
    ALTER TABLE [HO_SO_TAP_LUYEN] ADD [DungCu] nvarchar(200) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261130125020_OverhaulWorkoutLogging'
)
BEGIN
    ALTER TABLE [HO_SO_TAP_LUYEN] ADD [NhomCoUuTien] nvarchar(200) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261130125020_OverhaulWorkoutLogging'
)
BEGIN
    ALTER TABLE [HO_SO_TAP_LUYEN] ADD [NoiTap] nvarchar(20) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261130125020_OverhaulWorkoutLogging'
)
BEGIN
    ALTER TABLE [CHI_TIET_KE_HOACH] ADD [ThoiGianGiay] int NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261130125020_OverhaulWorkoutLogging'
)
BEGIN
    ALTER TABLE [BAI_TAP] ADD [CoTa] bit NOT NULL DEFAULT CAST(1 AS bit);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261130125020_OverhaulWorkoutLogging'
)
BEGIN
    ALTER TABLE [BAI_TAP] ADD [DungCu] nvarchar(30) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261130125020_OverhaulWorkoutLogging'
)
BEGIN
    ALTER TABLE [BAI_TAP] ADD [LaBaiChinh] bit NOT NULL DEFAULT CAST(0 AS bit);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261130125020_OverhaulWorkoutLogging'
)
BEGIN
    ALTER TABLE [BAI_TAP] ADD [LoaiDoLuong] nvarchar(10) NOT NULL DEFAULT N'SoLan';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261130125020_OverhaulWorkoutLogging'
)
BEGIN
    CREATE TABLE [CHI_SO_CO_THE] (
        [MaChiSo] int NOT NULL IDENTITY,
        [MaHoiVien] int NOT NULL,
        [NgayDo] datetime2 NOT NULL,
        [ChieuCaoCm] decimal(18,2) NOT NULL,
        [CanNangKg] decimal(18,2) NOT NULL,
        CONSTRAINT [PK_CHI_SO_CO_THE] PRIMARY KEY ([MaChiSo]),
        CONSTRAINT [CK_CHI_SO_CO_THE_CanNang] CHECK ([CanNangKg] BETWEEN 20 AND 300),
        CONSTRAINT [CK_CHI_SO_CO_THE_ChieuCao] CHECK ([ChieuCaoCm] BETWEEN 50 AND 250),
        CONSTRAINT [FK_CHI_SO_CO_THE_HOI_VIEN_MaHoiVien] FOREIGN KEY ([MaHoiVien]) REFERENCES [HOI_VIEN] ([MaHoiVien]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261130125020_OverhaulWorkoutLogging'
)
BEGIN
    CREATE TABLE [CHI_TIET_BUOI_TAP] (
        [MaChiTietBuoiTap] int NOT NULL IDENTITY,
        [MaBuoiTap] int NOT NULL,
        [MaBaiTap] int NOT NULL,
        [HiepSo] int NOT NULL,
        [SoLan] int NULL,
        [ThoiGianGiay] int NULL,
        [KhoiLuongKg] decimal(6,2) NULL,
        [ThoiDiem] datetime2 NOT NULL,
        CONSTRAINT [PK_CHI_TIET_BUOI_TAP] PRIMARY KEY ([MaChiTietBuoiTap]),
        CONSTRAINT [CK_CHI_TIET_BUOI_TAP_DoLuong] CHECK (([SoLan] IS NULL AND [ThoiGianGiay] IS NOT NULL) OR ([SoLan] IS NOT NULL AND [ThoiGianGiay] IS NULL)),
        CONSTRAINT [CK_CHI_TIET_BUOI_TAP_HiepSo] CHECK ([HiepSo] > 0),
        CONSTRAINT [CK_CHI_TIET_BUOI_TAP_KhongAm] CHECK (ISNULL([SoLan], 0) >= 0 AND ISNULL([ThoiGianGiay], 0) >= 0 AND ISNULL([KhoiLuongKg], 0) >= 0),
        CONSTRAINT [FK_CHI_TIET_BUOI_TAP_BAI_TAP_MaBaiTap] FOREIGN KEY ([MaBaiTap]) REFERENCES [BAI_TAP] ([MaBaiTap]) ON DELETE NO ACTION,
        CONSTRAINT [FK_CHI_TIET_BUOI_TAP_BUOI_TAP_MaBuoiTap] FOREIGN KEY ([MaBuoiTap]) REFERENCES [BUOI_TAP] ([MaBuoiTap]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261130125020_OverhaulWorkoutLogging'
)
BEGIN
    EXEC(N'ALTER TABLE [BAI_TAP] ADD CONSTRAINT [CK_BAI_TAP_LoaiDoLuong] CHECK ([LoaiDoLuong] IN (''SoLan'', ''ThoiGian''))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261130125020_OverhaulWorkoutLogging'
)
BEGIN
    CREATE UNIQUE INDEX [IX_CHI_SO_CO_THE_MaHoiVien_NgayDo] ON [CHI_SO_CO_THE] ([MaHoiVien], [NgayDo]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261130125020_OverhaulWorkoutLogging'
)
BEGIN
    CREATE INDEX [IX_CHI_TIET_BUOI_TAP_MaBaiTap] ON [CHI_TIET_BUOI_TAP] ([MaBaiTap]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261130125020_OverhaulWorkoutLogging'
)
BEGIN
    CREATE UNIQUE INDEX [IX_CHI_TIET_BUOI_TAP_MaBuoiTap_MaBaiTap_HiepSo] ON [CHI_TIET_BUOI_TAP] ([MaBuoiTap], [MaBaiTap], [HiepSo]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261130125020_OverhaulWorkoutLogging'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261130125020_OverhaulWorkoutLogging', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261205144825_AddExerciseGuide'
)
BEGIN
    ALTER TABLE [BAI_TAP] ADD [HuongDan] nvarchar(max) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261205144825_AddExerciseGuide'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261205144825_AddExerciseGuide', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261205144832_ExerciseGuideData'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"squat","equipment":"Không cần dụng cụ","primary":["gluteusMaximus","quadriceps"],"secondary":["hamstrings","erectorSpinae"],"setup":[{"text":"Đứng hai chân rộng hơn hông một chút, mũi chân hơi xoay ra ngoài, tay để hai bên.","src":[2]},{"text":"Kéo hai bả vai xuống và ra sau.","src":[2]}],"steps":[{"text":"Gồng chặt bụng, ngực mở, đầu hơi ngẩng, dồn trọng lượng về phía gót.","src":[2]},{"text":"Đẩy hông ra sau rồi hạ xuống, để gối tiến ra trước từ từ, kiểm soát cẳng chân không đổ về trước quá mức.","src":[2]},{"text":"Hạ tới khi đùi song song hoặc gần song song với sàn. Dừng sớm hơn nếu gót bắt đầu nhấc hoặc lưng bắt đầu cong.","src":[2]},{"text":"Đứng lên: đạp chân xuống sàn bằng gót, duỗi hông và gối cùng lúc, hông và thân đi lên cùng nhau.","src":[2]}],"posture":[{"at":"spine","text":"Lưng phẳng, ngực mở suốt động tác","src":[2]},{"at":"knee","text":"Gối hướng theo ngón chân thứ hai, không đổ vào trong","src":[2]},{"at":"heel","text":"Gót luôn chạm sàn","src":[2]},{"at":"shin","text":"Ở điểm thấp nhất, cẳng chân và thân gần song song","src":[2]}],"force":{"text":"Đạp sàn qua gót; hông và thân đi lên cùng tốc độ.","src":[2]},"breathing":{"text":"Hít vào khi hạ xuống, thở ra khi đứng lên.","src":[2],"general":false},"phases":[{"name":"Hạ xuống","contract":[],"lengthen":["gluteusMaximus","quadriceps"]},{"name":"Đứng lên","contract":["gluteusMaximus","quadriceps"],"lengthen":[]}],"mistakes":[{"error":"Lưng cong khi xuống sâu","fix":"Chỉ xuống tới độ sâu còn giữ được lưng phẳng","src":[2]},{"error":"Gót nhấc lên","fix":"Dồn trọng lượng về gót, giảm độ sâu","src":[2]},{"error":"Gối đổ vào trong","fix":"Giữ gối hướng theo ngón chân thứ hai","src":[2]}],"notes":[],"muscles":[{"name":"Cơ mông lớn","latin":"gluteus maximus","group":"glutes","origin":"Mặt sau xương chậu, xương cùng, xương cụt","insertion":"Lồi củ mông xương đùi và dải chậu chày","action":"Duỗi hông, đưa đùi ra sau","src":[1,22],"key":"gluteusMaximus"},{"name":"Cơ tứ đầu đùi","latin":"quadriceps femoris","group":"quads","origin":"Thẳng đùi: gai chậu trước dưới, bờ trên ổ cối. Rộng ngoài: mấu chuyển lớn, đường gian mấu, đường ráp. Rộng trong: đường ráp, đường gian mấu. Rộng giữa: đầu trên thân xương đùi","insertion":"Gân chung bám xương bánh chè, tiếp bằng dây chằng bánh chè xuống lồi củ xương chày","action":"Duỗi gối; phần thẳng đùi phụ gập hông","src":[1],"key":"quadriceps"},{"name":"Nhóm cơ đùi sau","latin":"biceps femoris, semitendinosus, semimembranosus","group":"hamstrings","origin":"Ụ ngồi; nhị đầu đùi có thêm đầu ở đường ráp và đầu dưới xương đùi","insertion":"Nhị đầu đùi: chỏm xương mác. Bán gân: mặt trong đầu trên xương chày. Bán màng: lồi cầu trong xương chày","action":"Gập gối, duỗi hông","src":[1,24,25,26],"key":"hamstrings"},{"name":"Cơ dựng sống","latin":"erector spinae","group":"back","origin":"Gai đốt sống T9–T12, dốc trong mào chậu mặt sau","insertion":"Gai đốt sống T1–T2 và các đốt sống cổ","action":"Duỗi cột sống, kiểm soát gập và xoay, giữ đường cong thắt lưng","src":[1,21],"key":"erectorSpinae"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":2,"text":"American Council on Exercise, \"Bodyweight Squat,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/135/bodyweight-squat/"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":21,"text":"\"Erector spinae muscles,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Erector_spinae_muscles"},{"n":22,"text":"\"Gluteus maximus,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Gluteus_maximus"},{"n":24,"text":"\"Biceps femoris muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Biceps_femoris_muscle"},{"n":25,"text":"\"Semitendinosus muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Semitendinosus_muscle"},{"n":26,"text":"\"Semimembranosus muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Semimembranosus_muscle"}]}' WHERE TenBaiTap = N'Squat';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261205144832_ExerciseGuideData'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"lunge","equipment":"Không cần dụng cụ","primary":["gluteusMaximus","quadriceps","hamstrings"],"secondary":["gluteusMedius","obliques","transversusAbdominis"],"setup":[{"text":"Đứng hai chân sát nhau.","src":[3]},{"text":"Kéo bả vai xuống và ra sau nhưng không ưỡn thắt lưng; gồng bụng giữ cột sống cứng.","src":[3]}],"steps":[{"text":"Nhấc một chân lên, đứng thăng bằng trên chân kia một nhịp.","src":[3]},{"text":"Bước chân ra trước, gót chạm sàn trước, rồi dồn trọng lượng sang chân trước.","src":[3]},{"text":"Hạ hông thẳng xuống sàn, không đẩy hông về trước. Hạ tới độ sâu thoải mái hoặc tới khi đùi trước song song với sàn; thân có thể hơi gập ở hông nhưng lưng vẫn phẳng.","src":[3]},{"text":"Đạp mạnh chân trước để trở về tư thế đứng.","src":[3]}],"posture":[{"at":"torso","text":"Thân không nghiêng hay lắc sang bên","src":[3]},{"at":"heel","text":"Chân đứng yên tại chỗ","src":[3]},{"at":"spine","text":"Lưng phẳng","src":[3]}],"force":{"text":"Đạp chân trước để về, lực từ tứ đầu đùi và cơ mông.","src":[3]},"breathing":{"text":"Hít vào khi hạ xuống, thở ra khi đạp về (nguyên tắc chung, trang ACE của bài không ghi).","src":[2],"general":true},"phases":[{"name":"Hạ xuống","contract":[],"lengthen":["gluteusMaximus","quadriceps"]},{"name":"Đạp về","contract":["gluteusMaximus","quadriceps"],"lengthen":[]}],"mistakes":[{"error":"Đẩy hông về trước làm gối vượt xa","fix":"Nghĩ tới việc hạ hông thẳng xuống","src":[3]},{"error":"Lắc người sang bên","fix":"Tập đứng một chân cho vững trước","src":[3]}],"notes":[],"muscles":[{"name":"Cơ mông lớn","latin":"gluteus maximus","group":"glutes","origin":"Mặt sau xương chậu, xương cùng, xương cụt","insertion":"Lồi củ mông xương đùi và dải chậu chày","action":"Duỗi hông, đưa đùi ra sau","src":[1,22],"key":"gluteusMaximus"},{"name":"Cơ tứ đầu đùi","latin":"quadriceps femoris","group":"quads","origin":"Thẳng đùi: gai chậu trước dưới, bờ trên ổ cối. Rộng ngoài: mấu chuyển lớn, đường gian mấu, đường ráp. Rộng trong: đường ráp, đường gian mấu. Rộng giữa: đầu trên thân xương đùi","insertion":"Gân chung bám xương bánh chè, tiếp bằng dây chằng bánh chè xuống lồi củ xương chày","action":"Duỗi gối; phần thẳng đùi phụ gập hông","src":[1],"key":"quadriceps"},{"name":"Nhóm cơ đùi sau","latin":"biceps femoris, semitendinosus, semimembranosus","group":"hamstrings","origin":"Ụ ngồi; nhị đầu đùi có thêm đầu ở đường ráp và đầu dưới xương đùi","insertion":"Nhị đầu đùi: chỏm xương mác. Bán gân: mặt trong đầu trên xương chày. Bán màng: lồi cầu trong xương chày","action":"Gập gối, duỗi hông","src":[1,24,25,26],"key":"hamstrings"},{"name":"Cơ mông nhỡ","latin":"gluteus medius","group":"glutes","origin":"Mặt ngoài xương chậu","insertion":"Mấu chuyển lớn xương đùi","action":"Dạng đùi (đưa đùi sang bên)","src":[1,23],"key":"gluteusMedius"},{"name":"Cơ chéo bụng ngoài và trong","latin":"obliquus externus / internus","group":"abs","origin":"Xương sườn 5–12, xương chậu","insertion":"Xương sườn 7–10, đường trắng, xương chậu","action":"Xoay thân, nghiêng thân sang bên","src":[1],"key":"obliques"},{"name":"Cơ ngang bụng","latin":"transversus abdominis","group":"abs","origin":"Xương chậu, sụn sườn 5–10","insertion":"Xương ức, đường trắng giữa bụng, xương mu","action":"Ép ổ bụng, giữ thân cứng","src":[1],"key":"transversusAbdominis"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":2,"text":"American Council on Exercise, \"Bodyweight Squat,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/135/bodyweight-squat/"},{"n":3,"text":"American Council on Exercise, \"Forward Lunge,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/94/forward-lunge/"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":22,"text":"\"Gluteus maximus,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Gluteus_maximus"},{"n":23,"text":"\"Gluteus medius,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Gluteus_medius"},{"n":24,"text":"\"Biceps femoris muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Biceps_femoris_muscle"},{"n":25,"text":"\"Semitendinosus muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Semitendinosus_muscle"},{"n":26,"text":"\"Semimembranosus muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Semimembranosus_muscle"}]}' WHERE TenBaiTap = N'Lunge';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261205144832_ExerciseGuideData'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"pushUp","equipment":"Không cần dụng cụ","primary":["pectoralisMajor","deltoid","tricepsBrachii"],"secondary":["rectusAbdominis","gluteusMaximus","quadriceps"],"setup":[{"text":"Quỳ trên thảm, cúi người đặt hai lòng bàn tay xuống sàn rộng bằng vai, ngón tay hướng ra trước hoặc hơi xoay vào.","src":[4]},{"text":"Dồn người tới khi vai nằm ngay trên bàn tay.","src":[4]},{"text":"Duỗi thẳng người, hông và gối không gập; gồng bụng, mông, đùi; đầu thẳng hàng cột sống; hai chân khép, mũi chân chống sàn.","src":[4]}],"steps":[{"text":"Hạ người xuống với thân cứng như tấm ván, tới khi ngực hoặc cằm chạm sàn.","src":[4]},{"text":"Đẩy người lên như đang đẩy mặt sàn ra xa, tới khi khuỷu duỗi hẳn.","src":[4]}],"posture":[{"at":"spine","text":"Thắt lưng không võng xuống","src":[4]},{"at":"hip","text":"Hông không nhô lên","src":[4]},{"at":"head","text":"Đầu thẳng hàng cột sống","src":[4]}],"force":{"text":"\"Đẩy sàn ra xa\"; dồn lực qua gót bàn tay và mép ngoài lòng bàn tay để vai vững hơn.","src":[4]},"breathing":{"text":"Hít vào khi hạ xuống, thở ra khi đẩy lên (nguyên tắc chung, trang ACE của bài không ghi).","src":[2],"general":true},"phases":[{"name":"Hạ xuống","contract":[],"lengthen":["pectoralisMajor","deltoid","tricepsBrachii"]},{"name":"Đẩy lên","contract":["pectoralisMajor","deltoid","tricepsBrachii"],"lengthen":[]}],"mistakes":[{"error":"Võng lưng","fix":"Gồng bụng và mông suốt hiệp","src":[4]},{"error":"Nhô hông","fix":"Giữ người thẳng một đường từ đầu tới gót","src":[4]}],"notes":[{"text":"Biến thể: bàn tay hướng thẳng ra trước, khuỷu khép sát thân sẽ dồn tải sang tam đầu và có thể giảm áp lực lên vai.","src":[4]}],"muscles":[{"name":"Cơ ngực lớn","latin":"pectoralis major","group":"chest","origin":"Xương đòn, xương ức, sụn sườn 1–6 (hoặc 1–7), cân cơ chéo bụng ngoài","insertion":"Mép ngoài rãnh gian củ xương cánh tay","action":"Đưa cánh tay ra trước, khép hai khuỷu lại gần nhau","src":[1,15],"key":"pectoralisMajor"},{"name":"Cơ delta","latin":"deltoid","group":"shoulders","origin":"1/3 ngoài xương đòn, mỏm cùng vai, gai vai","insertion":"Lồi củ delta xương cánh tay","action":"Nâng (dạng) cánh tay; phần trước gập vai, phần sau duỗi vai","src":[1,16],"key":"deltoid"},{"name":"Cơ tam đầu cánh tay","latin":"triceps brachii","group":"triceps","origin":"Củ dưới ổ chảo xương bả vai, mặt sau thân xương cánh tay","insertion":"Mỏm khuỷu xương trụ","action":"Duỗi khuỷu","src":[1,19],"key":"tricepsBrachii"},{"name":"Cơ thẳng bụng","latin":"rectus abdominis","group":"abs","origin":"Mào mu và khớp mu","insertion":"Xương ức, sụn sườn 5–7","action":"Gập thân (cột sống)","src":[1],"key":"rectusAbdominis"},{"name":"Cơ mông lớn","latin":"gluteus maximus","group":"glutes","origin":"Mặt sau xương chậu, xương cùng, xương cụt","insertion":"Lồi củ mông xương đùi và dải chậu chày","action":"Duỗi hông, đưa đùi ra sau","src":[1,22],"key":"gluteusMaximus"},{"name":"Cơ tứ đầu đùi","latin":"quadriceps femoris","group":"quads","origin":"Thẳng đùi: gai chậu trước dưới, bờ trên ổ cối. Rộng ngoài: mấu chuyển lớn, đường gian mấu, đường ráp. Rộng trong: đường ráp, đường gian mấu. Rộng giữa: đầu trên thân xương đùi","insertion":"Gân chung bám xương bánh chè, tiếp bằng dây chằng bánh chè xuống lồi củ xương chày","action":"Duỗi gối; phần thẳng đùi phụ gập hông","src":[1],"key":"quadriceps"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":2,"text":"American Council on Exercise, \"Bodyweight Squat,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/135/bodyweight-squat/"},{"n":4,"text":"American Council on Exercise, \"Push-up,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/41/push-up/"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":15,"text":"\"Pectoralis major,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Pectoralis_major"},{"n":16,"text":"\"Deltoid muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Deltoid_muscle"},{"n":19,"text":"\"Triceps,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Triceps"},{"n":22,"text":"\"Gluteus maximus,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Gluteus_maximus"}]}' WHERE TenBaiTap = N'Push-up';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261205144832_ExerciseGuideData'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"benchPress","equipment":"Ghế phẳng, 2 tạ đơn","primary":["pectoralisMajor","deltoid","tricepsBrachii"],"secondary":[],"setup":[{"text":"Cầm hai tạ, nằm ngửa trên ghế phẳng, hai bàn chân đặt chắc trên sàn.","src":[5]},{"text":"Kéo bả vai xuống và ra sau, ép vào ghế; đầu, vai, mông chạm ghế, chân chạm sàn suốt bài.","src":[5]},{"text":"Nắm tạ lòng bàn tay hướng về phía chân, ngón cái quấn quanh tay cầm; đẩy tạ lên tới khi khuỷu duỗi hẳn, tạ ngang hoặc hơi thấp hơn tầm mắt, cổ tay thẳng.","src":[5]},{"text":"Cần người hỗ trợ khi tạ nặng.","src":[5]}],"steps":[{"text":"Hạ tạ có kiểm soát về giữa ngực, hơi mở ra về phía nách, chạm ngực nhẹ, không nảy.","src":[5]},{"text":"Đẩy tạ lên tới khi khuỷu duỗi hẳn.","src":[5]},{"text":"Hết hiệp thì ra hiệu cho người hỗ trợ đỡ tạ.","src":[5]}],"posture":[{"at":"spine","text":"Thắt lưng không ưỡn khỏi ghế","src":[5]},{"at":"wrist","text":"Cổ tay thẳng hàng cẳng tay","src":[5]},{"at":"shoulder","text":"Đầu, vai, mông luôn chạm ghế","src":[5]}],"force":{"text":"Đẩy thẳng lên từ ngực. Khép khuỷu gần thân dồn nhiều vào tam đầu; mở khuỷu dồn nhiều vào ngực.","src":[5]},"breathing":{"text":"Hít vào khi hạ tạ, thở ra khi đẩy lên.","src":[5],"general":false},"phases":[{"name":"Hạ tạ","contract":[],"lengthen":["pectoralisMajor","tricepsBrachii"]},{"name":"Đẩy lên","contract":["pectoralisMajor","tricepsBrachii"],"lengthen":[]}],"mistakes":[{"error":"Nảy tạ khỏi ngực","fix":"Chạm nhẹ rồi mới đẩy","src":[5]},{"error":"Ưỡn lưng để đẩy","fix":"Giảm tạ, giữ mông chạm ghế","src":[5]},{"error":"Gập cổ tay","fix":"Giữ cổ tay thẳng","src":[5]}],"notes":[],"muscles":[{"name":"Cơ ngực lớn","latin":"pectoralis major","group":"chest","origin":"Xương đòn, xương ức, sụn sườn 1–6 (hoặc 1–7), cân cơ chéo bụng ngoài","insertion":"Mép ngoài rãnh gian củ xương cánh tay","action":"Đưa cánh tay ra trước, khép hai khuỷu lại gần nhau","src":[1,15],"key":"pectoralisMajor"},{"name":"Cơ delta","latin":"deltoid","group":"shoulders","origin":"1/3 ngoài xương đòn, mỏm cùng vai, gai vai","insertion":"Lồi củ delta xương cánh tay","action":"Nâng (dạng) cánh tay; phần trước gập vai, phần sau duỗi vai","src":[1,16],"key":"deltoid"},{"name":"Cơ tam đầu cánh tay","latin":"triceps brachii","group":"triceps","origin":"Củ dưới ổ chảo xương bả vai, mặt sau thân xương cánh tay","insertion":"Mỏm khuỷu xương trụ","action":"Duỗi khuỷu","src":[1,19],"key":"tricepsBrachii"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":5,"text":"American Council on Exercise, \"Chest Press,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/19/chest-press/"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":15,"text":"\"Pectoralis major,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Pectoralis_major"},{"n":16,"text":"\"Deltoid muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Deltoid_muscle"},{"n":19,"text":"\"Triceps,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Triceps"}]}' WHERE TenBaiTap = N'Dumbbell Bench Press';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261205144832_ExerciseGuideData'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"row","equipment":"Ghế phẳng, 1 tạ đơn","primary":["latissimusDorsi","rhomboidMajor","trapezius"],"secondary":["bicepsBrachii","brachialis"],"setup":[{"text":"Tay phải cầm tạ. Gối trái và tay trái chống lên ghế, tay trái ngay dưới vai, gối trái ngay dưới hông.","src":[6]},{"text":"Gồng bụng; lưng phẳng, đầu thẳng hàng cột sống.","src":[6]},{"text":"Kéo bả vai xuống và ra sau nhưng không ưỡn thắt lưng, giữ nguyên tư thế đó.","src":[6]},{"text":"Thả tay phải duỗi thẳng xuống sàn, không xoay thân, không xệ vai.","src":[6]}],"steps":[{"text":"Kéo tạ lên bằng cách gập khuỷu, đưa cánh tay ra sau, tay sát thân. Dừng ở điểm cao nhất mà thân chưa phải xoay.","src":[6]},{"text":"Hạ tạ chậm về vị trí đầu, giữ lưng phẳng và bả vai không trượt ra.","src":[6]},{"text":"Làm xong một bên rồi đổi tay.","src":[]}],"posture":[{"at":"spine","text":"Lưng phẳng","src":[6]},{"at":"torso","text":"Thân không xoay khi kéo","src":[6]},{"at":"shoulder","text":"Bả vai giữ ở tư thế kéo về sau","src":[6]}],"force":{"text":"Đưa khuỷu ra sau, không giật bằng cổ tay. Có thể nhìn gương để kiểm tra lưng, vai và độ xoay thân.","src":[6]},"breathing":{"text":"Thở ra khi kéo lên, hít vào khi hạ xuống.","src":[6],"general":false},"phases":[{"name":"Kéo lên","contract":["latissimusDorsi","rhomboidMajor","bicepsBrachii"],"lengthen":[]},{"name":"Hạ xuống","contract":[],"lengthen":["latissimusDorsi","rhomboidMajor","bicepsBrachii"]}],"mistakes":[{"error":"Xoay thân để kéo cao hơn","fix":"Dừng ở điểm cao nhất mà thân vẫn yên","src":[6]},{"error":"Lưng cong","fix":"Gồng bụng, giữ lưng phẳng","src":[6]}],"notes":[{"text":"ACE chỉ ghi vùng cơ là lưng; tên các cơ tham gia được suy từ chức năng cơ.","src":[1]}],"muscles":[{"name":"Cơ lưng rộng (lưng xô)","latin":"latissimus dorsi","group":"back","origin":"Gai đốt sống ngực T7–T12, các đốt dưới, xương sườn 9–12, mào chậu","insertion":"Đáy rãnh gian củ xương cánh tay","action":"Kéo khuỷu ra sau và xuống, khép cánh tay vào thân","src":[1,17],"key":"latissimusDorsi"},{"name":"Cơ trám lớn","latin":"rhomboid major","group":"back","origin":"Gai đốt sống T2–T5","insertion":"Bờ trong xương bả vai","action":"Kéo bả vai vào trong, giữ vững bả vai","src":[1],"key":"rhomboidMajor"},{"name":"Cơ thang","latin":"trapezius","group":"back","origin":"Xương chẩm, cột sống cổ – ngực","insertion":"1/3 ngoài xương đòn, mỏm cùng vai, gai vai","action":"Nhún vai, kéo hai bả vai lại gần nhau, hạ bả vai","src":[1],"key":"trapezius"},{"name":"Cơ nhị đầu cánh tay","latin":"biceps brachii","group":"biceps","origin":"Mỏm quạ và củ trên ổ chảo xương bả vai","insertion":"Lồi củ xương quay và cân cơ nhị đầu","action":"Gập khuỷu, ngửa cẳng tay, phụ gập vai","src":[1,18],"key":"bicepsBrachii"},{"name":"Cơ cánh tay","latin":"brachialis","group":"biceps","origin":"Mặt trước đầu dưới xương cánh tay","insertion":"Mỏm vẹt và lồi củ xương trụ","action":"Gập khuỷu, tăng lực khi gập","src":[1,20],"key":"brachialis"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":6,"text":"American Council on Exercise, \"Single-arm Row,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/126/single-arm-row/"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":17,"text":"\"Latissimus dorsi muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Latissimus_dorsi_muscle"},{"n":18,"text":"\"Biceps,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Biceps"},{"n":20,"text":"\"Brachialis muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Brachialis_muscle"}]}' WHERE TenBaiTap = N'One-arm Dumbbell Row';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261205144832_ExerciseGuideData'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"pullUp","equipment":"Xà đơn","primary":["latissimusDorsi"],"secondary":["bicepsBrachii","brachialis","rhomboidMajor","trapezius"],"setup":[{"text":"Đứng dưới xà, nắm xà lòng bàn tay hướng ra trước, ngón cái quấn quanh xà.","src":[7]},{"text":"Bắt chéo hai chân, gồng bụng, đầu thẳng hàng với thân, cổ tay thẳng.","src":[7]},{"text":"Kéo bả vai ra sau và xuống, giữ nguyên suốt bài.","src":[7]}],"steps":[{"text":"Kéo người lên bằng cách gập khuỷu và kéo khuỷu xuống về phía hông.","src":[7]},{"text":"Lên tới khi cằm ngang xà, dừng một nhịp.","src":[7]},{"text":"Hạ chậm tới khi tay duỗi thẳng hẳn.","src":[7]}],"posture":[{"at":"torso","text":"Thân thẳng đứng, không đu người","src":[7]},{"at":"shoulder","text":"Bả vai kéo xuống và ra sau","src":[7]},{"at":"wrist","text":"Cổ tay thẳng","src":[7]}],"force":{"text":"Nghĩ tới việc kéo khuỷu xuống sàn, khuỷu ở khoảng vị trí 3 giờ và 9 giờ.","src":[7]},"breathing":{"text":"Thở ra chậm khi kéo lên; hít vào khi hạ xuống (pha hạ theo nguyên tắc chung).","src":[7,2],"general":false},"phases":[{"name":"Kéo lên","contract":["latissimusDorsi","bicepsBrachii"],"lengthen":[]},{"name":"Hạ xuống","contract":[],"lengthen":["latissimusDorsi","bicepsBrachii"]}],"mistakes":[{"error":"Đu người lấy đà","fix":"Bắt chéo chân, gồng bụng","src":[7]},{"error":"Thả rơi khi hạ","fix":"Hạ chậm","src":[7]}],"notes":[],"muscles":[{"name":"Cơ lưng rộng (lưng xô)","latin":"latissimus dorsi","group":"back","origin":"Gai đốt sống ngực T7–T12, các đốt dưới, xương sườn 9–12, mào chậu","insertion":"Đáy rãnh gian củ xương cánh tay","action":"Kéo khuỷu ra sau và xuống, khép cánh tay vào thân","src":[1,17],"key":"latissimusDorsi"},{"name":"Cơ nhị đầu cánh tay","latin":"biceps brachii","group":"biceps","origin":"Mỏm quạ và củ trên ổ chảo xương bả vai","insertion":"Lồi củ xương quay và cân cơ nhị đầu","action":"Gập khuỷu, ngửa cẳng tay, phụ gập vai","src":[1,18],"key":"bicepsBrachii"},{"name":"Cơ cánh tay","latin":"brachialis","group":"biceps","origin":"Mặt trước đầu dưới xương cánh tay","insertion":"Mỏm vẹt và lồi củ xương trụ","action":"Gập khuỷu, tăng lực khi gập","src":[1,20],"key":"brachialis"},{"name":"Cơ trám lớn","latin":"rhomboid major","group":"back","origin":"Gai đốt sống T2–T5","insertion":"Bờ trong xương bả vai","action":"Kéo bả vai vào trong, giữ vững bả vai","src":[1],"key":"rhomboidMajor"},{"name":"Cơ thang","latin":"trapezius","group":"back","origin":"Xương chẩm, cột sống cổ – ngực","insertion":"1/3 ngoài xương đòn, mỏm cùng vai, gai vai","action":"Nhún vai, kéo hai bả vai lại gần nhau, hạ bả vai","src":[1],"key":"trapezius"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":2,"text":"American Council on Exercise, \"Bodyweight Squat,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/135/bodyweight-squat/"},{"n":7,"text":"American Council on Exercise, \"Pull-ups,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/191/pull-ups/"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":17,"text":"\"Latissimus dorsi muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Latissimus_dorsi_muscle"},{"n":18,"text":"\"Biceps,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Biceps"},{"n":20,"text":"\"Brachialis muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Brachialis_muscle"}]}' WHERE TenBaiTap = N'Pull-up';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261205144832_ExerciseGuideData'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"shoulderPress","equipment":"Ghế có tựa lưng, 2 tạ đơn","primary":["deltoid","tricepsBrachii"],"secondary":[],"setup":[{"text":"Ngồi tựa lưng sao cho đầu, vai, mông chạm ghế, bàn chân đặt chắc trên sàn; gồng bụng.","src":[8]},{"text":"Đưa tạ lên ngang vai, lòng bàn tay hướng ra trước, hai tay rộng bằng hoặc hơn vai một chút, cổ tay thẳng.","src":[8]},{"text":"Kéo bả vai xuống và ra sau, giữ suốt bài.","src":[8]}],"steps":[{"text":"Đẩy tạ lên qua đầu tới khi khuỷu duỗi hẳn; khuỷu có thể hơi hướng ra trước cho thoải mái.","src":[8]},{"text":"Hạ tạ có kiểm soát về ngang vai, chủ động kéo tạ xuống bằng cơ lưng, không để tạ rơi theo trọng lực.","src":[8]}],"posture":[{"at":"spine","text":"Thắt lưng không ưỡn","src":[8]},{"at":"wrist","text":"Cổ tay thẳng","src":[8]},{"at":"shoulder","text":"Đầu, vai, mông luôn chạm ghế","src":[8]}],"force":{"text":"Đẩy thẳng lên, thân giữ cứng.","src":[8]},"breathing":{"text":"Thở ra khi đẩy lên, hít vào khi hạ xuống.","src":[8],"general":false},"phases":[{"name":"Đẩy lên","contract":["deltoid","tricepsBrachii"],"lengthen":[]},{"name":"Hạ xuống","contract":[],"lengthen":["deltoid","tricepsBrachii"]}],"mistakes":[{"error":"Ưỡn lưng để đẩy tạ nặng","fix":"Giảm tạ, giữ lưng chạm ghế","src":[8]},{"error":"Thả tạ rơi","fix":"Hạ chậm, chủ động kéo xuống","src":[8]}],"notes":[],"muscles":[{"name":"Cơ delta","latin":"deltoid","group":"shoulders","origin":"1/3 ngoài xương đòn, mỏm cùng vai, gai vai","insertion":"Lồi củ delta xương cánh tay","action":"Nâng (dạng) cánh tay; phần trước gập vai, phần sau duỗi vai","src":[1,16],"key":"deltoid"},{"name":"Cơ tam đầu cánh tay","latin":"triceps brachii","group":"triceps","origin":"Củ dưới ổ chảo xương bả vai, mặt sau thân xương cánh tay","insertion":"Mỏm khuỷu xương trụ","action":"Duỗi khuỷu","src":[1,19],"key":"tricepsBrachii"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":8,"text":"American Council on Exercise, \"Seated Overhead Press,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/45/seated-overhead-press/"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":16,"text":"\"Deltoid muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Deltoid_muscle"},{"n":19,"text":"\"Triceps,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Triceps"}]}' WHERE TenBaiTap = N'Dumbbell Shoulder Press';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261205144832_ExerciseGuideData'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"romanianDeadlift","equipment":"Tạ đơn hoặc thanh đòn","primary":["gluteusMaximus","hamstrings"],"secondary":["erectorSpinae","adductorMagnus"],"setup":[{"text":"Cầm tạ bằng hai tay, tạ đặt trước đùi.","src":[9]},{"text":"Gối hơi chùng, lưng thẳng.","src":[9]}],"steps":[{"text":"Đẩy hông ra sau, hạ tạ dọc theo chân xuống phía sàn tới khi thấy căng dọc mặt sau đùi.","src":[9]},{"text":"Đạp gót xuống sàn, kéo gối về sau để đứng thẳng lên, tạ vẫn sát người.","src":[9]}],"posture":[{"at":"spine","text":"Lưng thẳng suốt động tác","src":[9]},{"at":"knee","text":"Gối giữ độ chùng cố định","src":[9]},{"at":"shin","text":"Tạ đi sát chân","src":[9]}],"force":{"text":"Đạp gót xuống sàn và kéo gối ra sau.","src":[9]},"breathing":{"text":"Hít vào khi hạ, thở ra khi đứng lên (nguyên tắc chung, trang ACE của bài không ghi). Không nín thở.","src":[2,13],"general":true},"phases":[{"name":"Hạ tạ","contract":[],"lengthen":["gluteusMaximus","hamstrings"]},{"name":"Đứng lên","contract":["gluteusMaximus","hamstrings"],"lengthen":[]}],"mistakes":[{"error":"Cong lưng khi hạ","fix":"Chỉ hạ tới khi thấy căng sau đùi","src":[9]},{"error":"Tạ rời xa chân","fix":"Giữ tạ sát đùi và ống chân","src":[9]}],"notes":[{"text":"Trang ACE hướng dẫn với thanh đòn; với tạ đơn cách thực hiện giống nhau, tạ đi sát chân.","src":[9]}],"muscles":[{"name":"Cơ mông lớn","latin":"gluteus maximus","group":"glutes","origin":"Mặt sau xương chậu, xương cùng, xương cụt","insertion":"Lồi củ mông xương đùi và dải chậu chày","action":"Duỗi hông, đưa đùi ra sau","src":[1,22],"key":"gluteusMaximus"},{"name":"Nhóm cơ đùi sau","latin":"biceps femoris, semitendinosus, semimembranosus","group":"hamstrings","origin":"Ụ ngồi; nhị đầu đùi có thêm đầu ở đường ráp và đầu dưới xương đùi","insertion":"Nhị đầu đùi: chỏm xương mác. Bán gân: mặt trong đầu trên xương chày. Bán màng: lồi cầu trong xương chày","action":"Gập gối, duỗi hông","src":[1,24,25,26],"key":"hamstrings"},{"name":"Cơ dựng sống","latin":"erector spinae","group":"back","origin":"Gai đốt sống T9–T12, dốc trong mào chậu mặt sau","insertion":"Gai đốt sống T1–T2 và các đốt sống cổ","action":"Duỗi cột sống, kiểm soát gập và xoay, giữ đường cong thắt lưng","src":[1,21],"key":"erectorSpinae"},{"name":"Cơ khép lớn","latin":"adductor magnus","group":"hamstrings","origin":"Ngành ngồi, ngành mu, ụ ngồi","insertion":"Đường ráp và củ cơ khép xương đùi","action":"Khép đùi, phụ duỗi hông","src":[1,27],"key":"adductorMagnus"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":2,"text":"American Council on Exercise, \"Bodyweight Squat,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/135/bodyweight-squat/"},{"n":9,"text":"American Council on Exercise, \"Romanian Deadlift,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/317/romanian-deadlift/"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":21,"text":"\"Erector spinae muscles,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Erector_spinae_muscles"},{"n":22,"text":"\"Gluteus maximus,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Gluteus_maximus"},{"n":24,"text":"\"Biceps femoris muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Biceps_femoris_muscle"},{"n":25,"text":"\"Semitendinosus muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Semitendinosus_muscle"},{"n":26,"text":"\"Semimembranosus muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Semimembranosus_muscle"},{"n":27,"text":"\"Adductor magnus muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Adductor_magnus_muscle"}]}' WHERE TenBaiTap = N'Romanian Deadlift';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261205144832_ExerciseGuideData'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"plank","equipment":"Không cần dụng cụ","primary":["rectusAbdominis","transversusAbdominis","erectorSpinae"],"secondary":[],"setup":[{"text":"Nằm sấp trên thảm, khuỷu sát thân và ngay dưới vai, lòng bàn tay úp, tay hướng ra trước.","src":[10]},{"text":"Gồng đùi để duỗi thẳng chân, mũi chân chống sàn; gồng bụng cho thân cứng lại.","src":[10]}],"steps":[{"text":"Nâng cả thân lên khỏi sàn, thân và chân giữ cứng.","src":[10]},{"text":"Giữ tư thế theo thời gian đặt ra (từ 5 giây trở lên).","src":[10]},{"text":"Hạ người xuống sàn, vẫn giữ thân cứng và gối thẳng, rồi thả lỏng.","src":[10]}],"posture":[{"at":"spine","text":"Thắt lưng không võng","src":[10]},{"at":"hip","text":"Hông không nhô cao","src":[10]},{"at":"knee","text":"Gối thẳng","src":[10]},{"at":"shoulder","text":"Không nhún vai, vai ngay trên khuỷu","src":[10]}],"force":{"text":"Bài giữ tĩnh: lực đến từ gồng bụng, gồng đùi và giữ vai vững.","src":[10]},"breathing":{"text":"Tiếp tục thở đều trong lúc giữ, không nín thở.","src":[10],"general":false},"phases":[{"name":"Giữ","contract":["rectusAbdominis","transversusAbdominis","erectorSpinae"],"lengthen":[],"isometric":true}],"mistakes":[{"error":"Võng lưng","fix":"Gồng bụng và mông","src":[10]},{"error":"Nhún vai","fix":"Đẩy sàn ra xa bằng cẳng tay, vai ngay trên khuỷu","src":[10]}],"notes":[{"text":"Đau thắt lưng thì dừng ngay và hỏi bác sĩ.","src":[10]}],"muscles":[{"name":"Cơ thẳng bụng","latin":"rectus abdominis","group":"abs","origin":"Mào mu và khớp mu","insertion":"Xương ức, sụn sườn 5–7","action":"Gập thân (cột sống)","src":[1],"key":"rectusAbdominis"},{"name":"Cơ ngang bụng","latin":"transversus abdominis","group":"abs","origin":"Xương chậu, sụn sườn 5–10","insertion":"Xương ức, đường trắng giữa bụng, xương mu","action":"Ép ổ bụng, giữ thân cứng","src":[1],"key":"transversusAbdominis"},{"name":"Cơ dựng sống","latin":"erector spinae","group":"back","origin":"Gai đốt sống T9–T12, dốc trong mào chậu mặt sau","insertion":"Gai đốt sống T1–T2 và các đốt sống cổ","action":"Duỗi cột sống, kiểm soát gập và xoay, giữ đường cong thắt lưng","src":[1,21],"key":"erectorSpinae"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":21,"text":"\"Erector spinae muscles,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Erector_spinae_muscles"}]}' WHERE TenBaiTap = N'Plank';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261205144832_ExerciseGuideData'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"bicepsCurl","equipment":"2 tạ đơn","primary":["bicepsBrachii"],"secondary":["brachialis"],"setup":[{"text":"Đứng thẳng, khuỷu sát hai bên thân (hoặc ngồi tựa lưng, đầu, vai, mông chạm ghế, bàn chân phẳng trên sàn).","src":[12,11]},{"text":"Nắm tạ lòng bàn tay ngửa ra trước, tay buông sát thân.","src":[11]},{"text":"Kéo bả vai xuống và ra sau.","src":[11]}],"steps":[{"text":"Gập hai khuỷu cùng lúc, đưa tạ lên về phía ngực.","src":[11]},{"text":"Hạ chậm về vị trí ban đầu.","src":[11,12]}],"posture":[{"at":"elbow","text":"Khuỷu ghim sát thân, không đưa ra trước","src":[11,12]},{"at":"spine","text":"Không ưỡn lưng, ngực giữ yên","src":[11,12]},{"at":"wrist","text":"Cổ tay thẳng hàng cẳng tay","src":[11]},{"at":"shoulder","text":"Không nhún vai","src":[11]}],"force":{"text":"Chỉ dùng cánh tay, thân không đánh đà.","src":[12]},"breathing":{"text":"Thở ra khi cuốn lên, hít vào khi hạ xuống.","src":[11],"general":false},"phases":[{"name":"Cuốn lên","contract":["bicepsBrachii","brachialis"],"lengthen":[]},{"name":"Hạ xuống","contract":[],"lengthen":["bicepsBrachii","brachialis"]}],"mistakes":[{"error":"Đánh đà bằng lưng","fix":"Giữ ngực yên, giảm tạ","src":[12]},{"error":"Khuỷu trôi ra trước","fix":"Ghim khuỷu sát thân","src":[11]}],"notes":[],"muscles":[{"name":"Cơ nhị đầu cánh tay","latin":"biceps brachii","group":"biceps","origin":"Mỏm quạ và củ trên ổ chảo xương bả vai","insertion":"Lồi củ xương quay và cân cơ nhị đầu","action":"Gập khuỷu, ngửa cẳng tay, phụ gập vai","src":[1,18],"key":"bicepsBrachii"},{"name":"Cơ cánh tay","latin":"brachialis","group":"biceps","origin":"Mặt trước đầu dưới xương cánh tay","insertion":"Mỏm vẹt và lồi củ xương trụ","action":"Gập khuỷu, tăng lực khi gập","src":[1,20],"key":"brachialis"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":11,"text":"American Council on Exercise, \"Seated Biceps Curl,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/44/seated-biceps-curl/"},{"n":12,"text":"American Council on Exercise, \"Bicep Curl,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/70/bicep-curl/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":18,"text":"\"Biceps,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Biceps"},{"n":20,"text":"\"Brachialis muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Brachialis_muscle"}]}' WHERE TenBaiTap = N'Dumbbell Biceps Curl';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261205144832_ExerciseGuideData'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261205144832_ExerciseGuideData', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261206074734_ExerciseCatalogData'
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM BAI_TAP WHERE TenBaiTap = N'Barbell Bench Press') INSERT INTO BAI_TAP (TenBaiTap, NhomCoChinh, MoTa, HoTroAI, LoaiDoLuong, CoTa, DungCu, LaBaiChinh) VALUES (N'Barbell Bench Press', N'Ngực', N'Nằm ngửa trên ghế phẳng, hai bàn chân đặt chắc trên sàn, nắm thanh đòn rộng hơn vai một chút. Hạ thanh đòn có kiểm soát xuống giữa ngực rồi đẩy thẳng lên đến khi duỗi tay. Khi nâng nặng nên có người hỗ trợ.', 0, 'SoLan', 1, N'Barbell', 1);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261206074734_ExerciseCatalogData'
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM BAI_TAP WHERE TenBaiTap = N'Incline Dumbbell Press') INSERT INTO BAI_TAP (TenBaiTap, NhomCoChinh, MoTa, HoTroAI, LoaiDoLuong, CoTa, DungCu, LaBaiChinh) VALUES (N'Incline Dumbbell Press', N'Ngực', N'Ngồi trên ghế dốc khoảng 30–45 độ, cầm tạ đơn ngang ngực. Đẩy hai tạ lên phía trên vai đến khi gần duỗi tay rồi hạ chậm về ngang ngực.', 0, 'SoLan', 1, N'Dumbbell', 1);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261206074734_ExerciseCatalogData'
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM BAI_TAP WHERE TenBaiTap = N'Lat Pulldown') INSERT INTO BAI_TAP (TenBaiTap, NhomCoChinh, MoTa, HoTroAI, LoaiDoLuong, CoTa, DungCu, LaBaiChinh) VALUES (N'Lat Pulldown', N'Lưng', N'Ngồi ở máy kéo xô, chặn đùi dưới đệm, nắm thanh rộng hơn vai. Kéo thanh xuống trước mặt tới ngực trên, kéo bả vai xuống và ra sau, rồi thả lên chậm đến khi tay duỗi.', 0, 'SoLan', 1, N'Cable', 1);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261206074734_ExerciseCatalogData'
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM BAI_TAP WHERE TenBaiTap = N'Seated Cable Row') INSERT INTO BAI_TAP (TenBaiTap, NhomCoChinh, MoTa, HoTroAI, LoaiDoLuong, CoTa, DungCu, LaBaiChinh) VALUES (N'Seated Cable Row', N'Lưng', N'Ngồi thẳng lưng, chân đặt lên bàn đạp, gối hơi chùng. Kéo tay cầm về phía bụng, ép hai bả vai lại với nhau, rồi duỗi tay về chậm mà không gập lưng.', 0, 'SoLan', 1, N'Cable', 1);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261206074734_ExerciseCatalogData'
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM BAI_TAP WHERE TenBaiTap = N'Leg Press') INSERT INTO BAI_TAP (TenBaiTap, NhomCoChinh, MoTa, HoTroAI, LoaiDoLuong, CoTa, DungCu, LaBaiChinh) VALUES (N'Leg Press', N'Đùi trước', N'Ngồi tựa lưng vào máy, đặt hai bàn chân rộng bằng vai trên bàn đạp. Hạ bàn đạp đến khi gối gập khoảng 90 độ mà hông không nhấc khỏi ghế, rồi đẩy lên nhưng không khóa cứng gối.', 0, 'SoLan', 1, N'Machine', 1);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261206074734_ExerciseCatalogData'
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM BAI_TAP WHERE TenBaiTap = N'Goblet Squat') INSERT INTO BAI_TAP (TenBaiTap, NhomCoChinh, MoTa, HoTroAI, LoaiDoLuong, CoTa, DungCu, LaBaiChinh) VALUES (N'Goblet Squat', N'Đùi trước', N'Ôm một quả tạ đơn sát ngực, hai chân rộng bằng vai. Ngồi xuống giữ lưng thẳng, gối đi theo hướng mũi chân, rồi đứng lên.', 0, 'SoLan', 1, N'Dumbbell', 1);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261206074734_ExerciseCatalogData'
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM BAI_TAP WHERE TenBaiTap = N'Barbell Hip Thrust') INSERT INTO BAI_TAP (TenBaiTap, NhomCoChinh, MoTa, HoTroAI, LoaiDoLuong, CoTa, DungCu, LaBaiChinh) VALUES (N'Barbell Hip Thrust', N'Mông', N'Tựa lưng trên vào cạnh ghế, thanh đòn có đệm lót đặt ngang hông, hai bàn chân trên sàn. Đẩy hông lên đến khi thân thẳng từ vai tới gối, siết mông ở điểm cao nhất rồi hạ xuống chậm.', 0, 'SoLan', 1, N'Barbell', 1);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261206074734_ExerciseCatalogData'
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM BAI_TAP WHERE TenBaiTap = N'Lying Leg Curl') INSERT INTO BAI_TAP (TenBaiTap, NhomCoChinh, MoTa, HoTroAI, LoaiDoLuong, CoTa, DungCu, LaBaiChinh) VALUES (N'Lying Leg Curl', N'Đùi sau', N'Nằm sấp trên máy, đệm chặn đặt ngay trên gót chân. Gập gối kéo đệm về phía mông, giữ hông áp sát đệm, rồi duỗi chân về chậm.', 0, 'SoLan', 1, N'Machine', 0);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261206074734_ExerciseCatalogData'
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM BAI_TAP WHERE TenBaiTap = N'Leg Extension') INSERT INTO BAI_TAP (TenBaiTap, NhomCoChinh, MoTa, HoTroAI, LoaiDoLuong, CoTa, DungCu, LaBaiChinh) VALUES (N'Leg Extension', N'Đùi trước', N'Ngồi trên máy, lưng tựa sát ghế, đệm chặn đặt ở cổ chân. Duỗi gối nâng đệm lên đến khi chân gần thẳng rồi hạ xuống chậm.', 0, 'SoLan', 1, N'Machine', 0);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261206074734_ExerciseCatalogData'
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM BAI_TAP WHERE TenBaiTap = N'Standing Calf Raise') INSERT INTO BAI_TAP (TenBaiTap, NhomCoChinh, MoTa, HoTroAI, LoaiDoLuong, CoTa, DungCu, LaBaiChinh) VALUES (N'Standing Calf Raise', N'Bắp chân', N'Đứng ở máy nâng bắp chân, mũi chân trên bậc, gót thả thấp. Kiễng gót lên cao nhất, giữ một nhịp rồi hạ gót xuống chậm dưới mặt bậc.', 0, 'SoLan', 1, N'Machine', 0);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261206074734_ExerciseCatalogData'
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM BAI_TAP WHERE TenBaiTap = N'Single-leg Calf Raise') INSERT INTO BAI_TAP (TenBaiTap, NhomCoChinh, MoTa, HoTroAI, LoaiDoLuong, CoTa, DungCu, LaBaiChinh) VALUES (N'Single-leg Calf Raise', N'Bắp chân', N'Đứng một chân trên bậc thềm, tay vịn để giữ thăng bằng. Kiễng gót lên cao nhất rồi hạ xuống chậm; tập hết số lần rồi đổi chân.', 0, 'SoLan', 0, NULL, 0);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261206074734_ExerciseCatalogData'
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM BAI_TAP WHERE TenBaiTap = N'Dumbbell Lateral Raise') INSERT INTO BAI_TAP (TenBaiTap, NhomCoChinh, MoTa, HoTroAI, LoaiDoLuong, CoTa, DungCu, LaBaiChinh) VALUES (N'Dumbbell Lateral Raise', N'Vai', N'Đứng thẳng, cầm tạ đơn hai bên thân, khuỷu hơi chùng. Nâng tạ sang ngang tới ngang vai rồi hạ xuống chậm, không đung đưa người.', 0, 'SoLan', 1, N'Dumbbell', 0);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261206074734_ExerciseCatalogData'
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM BAI_TAP WHERE TenBaiTap = N'Cable Triceps Pushdown') INSERT INTO BAI_TAP (TenBaiTap, NhomCoChinh, MoTa, HoTroAI, LoaiDoLuong, CoTa, DungCu, LaBaiChinh) VALUES (N'Cable Triceps Pushdown', N'Tay sau', N'Đứng trước máy cáp, nắm thanh ở ròng rọc cao, khuỷu tay ép sát thân. Đẩy thanh xuống đến khi duỗi thẳng tay rồi để thanh lên chậm, giữ khuỷu cố định.', 0, 'SoLan', 1, N'Cable', 0);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261206074734_ExerciseCatalogData'
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM BAI_TAP WHERE TenBaiTap = N'Bench Dip') INSERT INTO BAI_TAP (TenBaiTap, NhomCoChinh, MoTa, HoTroAI, LoaiDoLuong, CoTa, DungCu, LaBaiChinh) VALUES (N'Bench Dip', N'Tay sau', N'Chống hai tay ra sau lên mép ghế, chân duỗi phía trước. Gập khuỷu hạ người đến khi cánh tay trên gần song song sàn, rồi duỗi tay đẩy người lên.', 0, 'SoLan', 0, NULL, 0);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261206074734_ExerciseCatalogData'
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM BAI_TAP WHERE TenBaiTap = N'Hammer Curl') INSERT INTO BAI_TAP (TenBaiTap, NhomCoChinh, MoTa, HoTroAI, LoaiDoLuong, CoTa, DungCu, LaBaiChinh) VALUES (N'Hammer Curl', N'Tay trước', N'Đứng thẳng, cầm tạ đơn với lòng bàn tay hướng vào nhau. Gập khuỷu đưa tạ lên phía vai, giữ khuỷu sát thân, rồi hạ xuống chậm.', 0, 'SoLan', 1, N'Dumbbell', 0);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261206074734_ExerciseCatalogData'
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM BAI_TAP WHERE TenBaiTap = N'Glute Bridge') INSERT INTO BAI_TAP (TenBaiTap, NhomCoChinh, MoTa, HoTroAI, LoaiDoLuong, CoTa, DungCu, LaBaiChinh) VALUES (N'Glute Bridge', N'Mông', N'Nằm ngửa, gập gối, hai bàn chân đặt trên sàn. Đẩy hông lên đến khi thân thẳng từ vai tới gối, siết mông rồi hạ xuống chậm.', 0, 'SoLan', 0, NULL, 0);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261206074734_ExerciseCatalogData'
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM BAI_TAP WHERE TenBaiTap = N'Dead Bug') INSERT INTO BAI_TAP (TenBaiTap, NhomCoChinh, MoTa, HoTroAI, LoaiDoLuong, CoTa, DungCu, LaBaiChinh) VALUES (N'Dead Bug', N'Bụng', N'Nằm ngửa, hai tay đưa thẳng lên trần, hông và gối gập 90 độ. Giữ lưng dưới áp sàn, duỗi tay và chân đối bên ra xa rồi đưa về, đổi bên luân phiên.', 0, 'SoLan', 0, NULL, 0);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261206074734_ExerciseCatalogData'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261206074734_ExerciseCatalogData', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261206122316_ExerciseGuideMore'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"barbellBenchPress","equipment":"Ghế phẳng, thanh đòn, giá đỡ","primary":["pectoralisMajor","deltoid","tricepsBrachii"],"secondary":[],"setup":[{"text":"Nằm ngửa trên ghế phẳng, nắm thanh đòn rộng hơn vai một chút.","src":[41]},{"text":"Đạp hai bàn chân xuống sàn và ép hông vào ghế khi nhấc thanh khỏi giá.","src":[41]}],"steps":[{"text":"Hạ thanh xuống ngực, để khuỷu mở sang hai bên.","src":[41]},{"text":"Dừng khi khuỷu xuống thấp hơn mặt ghế một chút.","src":[41]},{"text":"Đạp chân xuống sàn và đẩy thanh về vị trí đầu.","src":[41]}],"posture":[{"at":"hip","text":"Hông áp vào ghế suốt động tác","src":[41]},{"at":"heel","text":"Bàn chân đạp chắc xuống sàn","src":[41]},{"at":"elbow","text":"Khuỷu mở sang hai bên khi hạ","src":[41]}],"force":{"text":"Đạp chân xuống sàn khi đẩy thanh lên.","src":[41]},"breathing":{"text":"Hít vào khi hạ thanh, thở ra khi đẩy lên. Không nín thở (nguyên tắc chung, trang ACE của bài không ghi).","src":[2,13],"general":true},"phases":[{"name":"Hạ thanh","contract":[],"lengthen":["pectoralisMajor","deltoid","tricepsBrachii"]},{"name":"Đẩy lên","contract":["pectoralisMajor","deltoid","tricepsBrachii"],"lengthen":[]}],"mistakes":[{"error":"Hông nhấc khỏi ghế","fix":"Ép hông vào ghế, đạp chân xuống sàn","src":[41]},{"error":"Hạ quá sâu","fix":"Dừng khi khuỷu vừa thấp hơn mặt ghế","src":[41]}],"notes":[{"text":"ACE chỉ ghi vùng cơ; tên các cơ tham gia được suy từ chức năng cơ.","src":[1]},{"text":"Khi nâng nặng nên có người hỗ trợ đứng sau đầu.","src":[36]}],"muscles":[{"name":"Cơ ngực lớn","latin":"pectoralis major","group":"chest","origin":"Xương đòn, xương ức, sụn sườn 1–6 (hoặc 1–7), cân cơ chéo bụng ngoài","insertion":"Mép ngoài rãnh gian củ xương cánh tay","action":"Đưa cánh tay ra trước, khép hai khuỷu lại gần nhau","src":[1,15],"key":"pectoralisMajor"},{"name":"Cơ delta","latin":"deltoid","group":"shoulders","origin":"1/3 ngoài xương đòn, mỏm cùng vai, gai vai","insertion":"Lồi củ delta xương cánh tay","action":"Nâng (dạng) cánh tay; phần trước gập vai, phần sau duỗi vai","src":[1,16],"key":"deltoid"},{"name":"Cơ tam đầu cánh tay","latin":"triceps brachii","group":"triceps","origin":"Củ dưới ổ chảo xương bả vai, mặt sau thân xương cánh tay","insertion":"Mỏm khuỷu xương trụ","action":"Duỗi khuỷu","src":[1,19],"key":"tricepsBrachii"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":2,"text":"American Council on Exercise, \"Bodyweight Squat,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/135/bodyweight-squat/"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":15,"text":"\"Pectoralis major,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Pectoralis_major"},{"n":16,"text":"\"Deltoid muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Deltoid_muscle"},{"n":19,"text":"\"Triceps,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Triceps"},{"n":36,"text":"American Council on Exercise, \"Incline Chest Press,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/25/incline-chest-press/"},{"n":41,"text":"American Council on Exercise, \"Chest Press,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/5/chest-press/"}]}' WHERE TenBaiTap = N'Barbell Bench Press';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261206122316_ExerciseGuideMore'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"inclinePress","equipment":"Ghế dốc 45–60°, 2 tạ đơn","primary":["pectoralisMajor","deltoid"],"secondary":["tricepsBrachii"],"setup":[{"text":"Ngồi tựa ghế dốc 45–60 độ, bàn chân đặt phẳng trên sàn, cột sống trung tính.","src":[36]},{"text":"Kéo bả vai xuống và ra sau, áp chắc vào ghế.","src":[36]},{"text":"Đẩy hai tạ lên trên ngang mắt hoặc cao hơn một chút, khuỷu duỗi hết, cổ tay thẳng.","src":[36]}],"steps":[{"text":"Hít vào, hạ tạ chậm về phía ngực trên, hơi chếch về nách, khuỷu nằm dưới cổ tay.","src":[36]},{"text":"Chạm nhẹ tạ vào ngực, không nảy.","src":[36]},{"text":"Thở ra, đẩy tạ lên tới khi khuỷu duỗi hết, giữ nguyên các điểm tựa và cổ tay thẳng.","src":[36]}],"posture":[{"at":"spine","text":"Không ưỡn thắt lưng","src":[36]},{"at":"shoulder","text":"Bả vai áp chắc vào ghế","src":[36]},{"at":"wrist","text":"Cổ tay thẳng","src":[36]},{"at":"elbow","text":"Khuỷu luôn nằm dưới cổ tay","src":[36]}],"force":{"text":"Khuỷu khép sát thân thì tam đầu làm nhiều hơn; khuỷu mở thì ngực làm nhiều hơn.","src":[36]},"breathing":{"text":"Hít vào khi hạ tạ, thở ra khi đẩy lên.","src":[36],"general":false},"phases":[{"name":"Hạ tạ","contract":[],"lengthen":["pectoralisMajor","deltoid"]},{"name":"Đẩy lên","contract":["pectoralisMajor","deltoid","tricepsBrachii"],"lengthen":[]}],"mistakes":[{"error":"Nảy tạ trên ngực","fix":"Chạm nhẹ rồi đẩy lên","src":[36]},{"error":"Ưỡn lưng khỏi ghế","fix":"Giữ cột sống trung tính, bả vai áp ghế","src":[36]}],"notes":[{"text":"ACE chỉ ghi vùng cơ; tên các cơ tham gia được suy từ chức năng cơ.","src":[1]},{"text":"Hết hiệp, báo người hỗ trợ và giữ chắc tạ tới khi họ đỡ lấy.","src":[36]}],"muscles":[{"name":"Cơ ngực lớn","latin":"pectoralis major","group":"chest","origin":"Xương đòn, xương ức, sụn sườn 1–6 (hoặc 1–7), cân cơ chéo bụng ngoài","insertion":"Mép ngoài rãnh gian củ xương cánh tay","action":"Đưa cánh tay ra trước, khép hai khuỷu lại gần nhau","src":[1,15],"key":"pectoralisMajor"},{"name":"Cơ delta","latin":"deltoid","group":"shoulders","origin":"1/3 ngoài xương đòn, mỏm cùng vai, gai vai","insertion":"Lồi củ delta xương cánh tay","action":"Nâng (dạng) cánh tay; phần trước gập vai, phần sau duỗi vai","src":[1,16],"key":"deltoid"},{"name":"Cơ tam đầu cánh tay","latin":"triceps brachii","group":"triceps","origin":"Củ dưới ổ chảo xương bả vai, mặt sau thân xương cánh tay","insertion":"Mỏm khuỷu xương trụ","action":"Duỗi khuỷu","src":[1,19],"key":"tricepsBrachii"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":15,"text":"\"Pectoralis major,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Pectoralis_major"},{"n":16,"text":"\"Deltoid muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Deltoid_muscle"},{"n":19,"text":"\"Triceps,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Triceps"},{"n":36,"text":"American Council on Exercise, \"Incline Chest Press,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/25/incline-chest-press/"}]}' WHERE TenBaiTap = N'Incline Dumbbell Press';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261206122316_ExerciseGuideMore'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"latPulldown","equipment":"Máy kéo xô (cáp)","primary":["latissimusDorsi"],"secondary":["bicepsBrachii","brachialis","rhomboidMajor","trapezius"],"setup":[{"text":"Ngồi vào máy, chỉnh đệm đùi ôm chặt đùi.","src":[28]},{"text":"Gồng bụng, nắm thanh, kéo bả vai xuống và ra sau.","src":[28]},{"text":"Ngả người ra sau không quá khoảng 30 độ, đầu thẳng hàng cột sống.","src":[28]}],"steps":[{"text":"Thở ra, kéo thanh về phía ngực trên hoặc giữa ngực, khuỷu đi xuống phía sàn; không ngả thêm.","src":[28]},{"text":"Dừng khi khuỷu thôi đi xuống và bắt đầu lùi ra sau; kéo tiếp sẽ gây thêm áp lực lên khớp vai.","src":[28]},{"text":"Dừng một nhịp rồi thả thanh lên chậm tới khi khuỷu duỗi hết, để bả vai nâng lên nhẹ.","src":[28]}],"posture":[{"at":"spine","text":"Ngả sau tối đa khoảng 30 độ, không ngả thêm khi kéo","src":[28]},{"at":"shoulder","text":"Kéo bả vai xuống trước khi gập khuỷu","src":[28]},{"at":"head","text":"Đầu thẳng hàng cột sống","src":[28]},{"at":"elbow","text":"Khuỷu đi thẳng xuống sàn","src":[28]}],"force":{"text":"Nghĩ tới việc kéo khuỷu xuống sàn, không giật bằng lưng.","src":[28]},"breathing":{"text":"Thở ra khi kéo xuống, hít vào khi thả lên (pha thả theo nguyên tắc chung).","src":[28,2],"general":false},"phases":[{"name":"Kéo xuống","contract":["latissimusDorsi","bicepsBrachii","rhomboidMajor"],"lengthen":[]},{"name":"Thả lên","contract":[],"lengthen":["latissimusDorsi","bicepsBrachii","rhomboidMajor"]}],"mistakes":[{"error":"Ngả người ra sau để kéo","fix":"Giữ góc ngả cố định, giảm tạ","src":[28]},{"error":"Kéo thanh quá thấp","fix":"Dừng khi khuỷu bắt đầu lùi ra sau","src":[28]}],"notes":[{"text":"ACE chỉ ghi vùng cơ; tên các cơ tham gia được suy từ chức năng cơ.","src":[1]}],"muscles":[{"name":"Cơ lưng rộng (lưng xô)","latin":"latissimus dorsi","group":"back","origin":"Gai đốt sống ngực T7–T12, các đốt dưới, xương sườn 9–12, mào chậu","insertion":"Đáy rãnh gian củ xương cánh tay","action":"Kéo khuỷu ra sau và xuống, khép cánh tay vào thân","src":[1,17],"key":"latissimusDorsi"},{"name":"Cơ nhị đầu cánh tay","latin":"biceps brachii","group":"biceps","origin":"Mỏm quạ và củ trên ổ chảo xương bả vai","insertion":"Lồi củ xương quay và cân cơ nhị đầu","action":"Gập khuỷu, ngửa cẳng tay, phụ gập vai","src":[1,18],"key":"bicepsBrachii"},{"name":"Cơ cánh tay","latin":"brachialis","group":"biceps","origin":"Mặt trước đầu dưới xương cánh tay","insertion":"Mỏm vẹt và lồi củ xương trụ","action":"Gập khuỷu, tăng lực khi gập","src":[1,20],"key":"brachialis"},{"name":"Cơ trám lớn","latin":"rhomboid major","group":"back","origin":"Gai đốt sống T2–T5","insertion":"Bờ trong xương bả vai","action":"Kéo bả vai vào trong, giữ vững bả vai","src":[1],"key":"rhomboidMajor"},{"name":"Cơ thang","latin":"trapezius","group":"back","origin":"Xương chẩm, cột sống cổ – ngực","insertion":"1/3 ngoài xương đòn, mỏm cùng vai, gai vai","action":"Nhún vai, kéo hai bả vai lại gần nhau, hạ bả vai","src":[1],"key":"trapezius"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":2,"text":"American Council on Exercise, \"Bodyweight Squat,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/135/bodyweight-squat/"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":17,"text":"\"Latissimus dorsi muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Latissimus_dorsi_muscle"},{"n":18,"text":"\"Biceps,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Biceps"},{"n":20,"text":"\"Brachialis muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Brachialis_muscle"},{"n":28,"text":"American Council on Exercise, \"Seated Lat Pulldown,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/158/seated-lat-pulldown/"}]}' WHERE TenBaiTap = N'Lat Pulldown';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261206122316_ExerciseGuideMore'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"seatedRow","equipment":"Máy kéo cáp ngồi","primary":["latissimusDorsi","rhomboidMajor","trapezius"],"secondary":["bicepsBrachii","brachialis"],"setup":[{"text":"Ngồi thẳng, bàn chân đặt chắc, tay cầm ngang tầm vai.","src":[29]},{"text":"Gồng bụng, kéo bả vai xuống và ra sau, cổ tay thẳng.","src":[29]}],"steps":[{"text":"Thở ra, kéo khuỷu về phía sau, sát hai bên thân.","src":[29]},{"text":"Kéo tới khi khuỷu đi qua hai bên thân, dừng một nhịp.","src":[29]},{"text":"Duỗi tay về chậm, thân vẫn thẳng, bả vai không đổ ra trước.","src":[29]}],"posture":[{"at":"spine","text":"Không ngả ra sau, không ưỡn thắt lưng","src":[29]},{"at":"torso","text":"Thân thẳng đứng suốt động tác","src":[29]},{"at":"wrist","text":"Cổ tay thẳng","src":[29]},{"at":"head","text":"Đầu giữ yên","src":[29]}],"force":{"text":"Kéo bằng khuỷu ra sau; học kéo mà bả vai đứng yên trước, rồi mới thêm động tác khép bả vai.","src":[29]},"breathing":{"text":"Thở ra khi kéo, hít vào khi duỗi tay về (pha về theo nguyên tắc chung).","src":[29,2],"general":false},"phases":[{"name":"Kéo về","contract":["latissimusDorsi","rhomboidMajor","bicepsBrachii"],"lengthen":[]},{"name":"Duỗi tay","contract":[],"lengthen":["latissimusDorsi","rhomboidMajor","bicepsBrachii"]}],"mistakes":[{"error":"Ngả người ra sau để kéo","fix":"Giữ thân thẳng, giảm tạ","src":[29]},{"error":"Bả vai đổ ra trước khi duỗi tay","fix":"Giữ bả vai ở tư thế kéo về sau","src":[29]}],"notes":[{"text":"ACE chỉ ghi vùng cơ; tên các cơ tham gia được suy từ chức năng cơ.","src":[1]},{"text":"Trang ACE hướng dẫn trên máy kéo ngồi có đệm ngực; với tay cầm cáp, cách kéo giống nhau và thân giữ thẳng, không ngả.","src":[29]}],"muscles":[{"name":"Cơ lưng rộng (lưng xô)","latin":"latissimus dorsi","group":"back","origin":"Gai đốt sống ngực T7–T12, các đốt dưới, xương sườn 9–12, mào chậu","insertion":"Đáy rãnh gian củ xương cánh tay","action":"Kéo khuỷu ra sau và xuống, khép cánh tay vào thân","src":[1,17],"key":"latissimusDorsi"},{"name":"Cơ trám lớn","latin":"rhomboid major","group":"back","origin":"Gai đốt sống T2–T5","insertion":"Bờ trong xương bả vai","action":"Kéo bả vai vào trong, giữ vững bả vai","src":[1],"key":"rhomboidMajor"},{"name":"Cơ thang","latin":"trapezius","group":"back","origin":"Xương chẩm, cột sống cổ – ngực","insertion":"1/3 ngoài xương đòn, mỏm cùng vai, gai vai","action":"Nhún vai, kéo hai bả vai lại gần nhau, hạ bả vai","src":[1],"key":"trapezius"},{"name":"Cơ nhị đầu cánh tay","latin":"biceps brachii","group":"biceps","origin":"Mỏm quạ và củ trên ổ chảo xương bả vai","insertion":"Lồi củ xương quay và cân cơ nhị đầu","action":"Gập khuỷu, ngửa cẳng tay, phụ gập vai","src":[1,18],"key":"bicepsBrachii"},{"name":"Cơ cánh tay","latin":"brachialis","group":"biceps","origin":"Mặt trước đầu dưới xương cánh tay","insertion":"Mỏm vẹt và lồi củ xương trụ","action":"Gập khuỷu, tăng lực khi gập","src":[1,20],"key":"brachialis"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":2,"text":"American Council on Exercise, \"Bodyweight Squat,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/135/bodyweight-squat/"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":17,"text":"\"Latissimus dorsi muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Latissimus_dorsi_muscle"},{"n":18,"text":"\"Biceps,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Biceps"},{"n":20,"text":"\"Brachialis muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Brachialis_muscle"},{"n":29,"text":"American Council on Exercise, \"Seated Row,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/168/seated-row/"}]}' WHERE TenBaiTap = N'Seated Cable Row';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261206122316_ExerciseGuideMore'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"legPress","equipment":"Máy đạp chân","primary":["quadriceps","gluteusMaximus"],"secondary":["hamstrings"],"setup":[{"text":"Lưng và xương cùng áp phẳng vào tựa.","src":[30]},{"text":"Đặt bàn chân lên bàn đạp, mũi chân hướng thẳng, gối gập khoảng 90 độ, gót phẳng.","src":[30]},{"text":"Nắm nhẹ tay cầm, gồng bụng, giữ thắt lưng yên.","src":[30]}],"steps":[{"text":"Thở ra, đẩy bàn đạp ra xa bằng cơ mông, đùi trước và đùi sau, gót vẫn áp bàn đạp.","src":[30]},{"text":"Duỗi hông và gối tới tư thế duỗi thả lỏng, không khóa cứng gối.","src":[30]},{"text":"Dừng một nhịp rồi gập hông và gối về chậm, có kiểm soát.","src":[30]}],"posture":[{"at":"knee","text":"Không khóa cứng gối khi duỗi","src":[30]},{"at":"heel","text":"Gót luôn áp bàn đạp","src":[30]},{"at":"hip","text":"Mông không nhấc khỏi đệm","src":[30]},{"at":"spine","text":"Thắt lưng không cong","src":[30]}],"force":{"text":"Đạp qua cả bàn chân, gót không rời bàn đạp.","src":[30]},"breathing":{"text":"Thở ra khi đẩy, hít vào khi hạ về (pha hạ theo nguyên tắc chung).","src":[30,2],"general":false},"phases":[{"name":"Đẩy ra","contract":["quadriceps","gluteusMaximus"],"lengthen":[]},{"name":"Hạ về","contract":[],"lengthen":["quadriceps","gluteusMaximus"]}],"mistakes":[{"error":"Khóa cứng gối","fix":"Dừng ở tư thế duỗi thả lỏng","src":[30]},{"error":"Đùi ép sát vào ngực khi hạ","fix":"Dừng khi gối khoảng 90 độ","src":[30]},{"error":"Mông nhấc khỏi đệm","fix":"Giảm tạ, giữ lưng áp tựa","src":[30]}],"notes":[{"text":"ACE chỉ ghi vùng cơ; tên các cơ tham gia được suy từ chức năng cơ.","src":[1]}],"muscles":[{"name":"Cơ tứ đầu đùi","latin":"quadriceps femoris","group":"quads","origin":"Thẳng đùi: gai chậu trước dưới, bờ trên ổ cối. Rộng ngoài: mấu chuyển lớn, đường gian mấu, đường ráp. Rộng trong: đường ráp, đường gian mấu. Rộng giữa: đầu trên thân xương đùi","insertion":"Gân chung bám xương bánh chè, tiếp bằng dây chằng bánh chè xuống lồi củ xương chày","action":"Duỗi gối; phần thẳng đùi phụ gập hông","src":[1],"key":"quadriceps"},{"name":"Cơ mông lớn","latin":"gluteus maximus","group":"glutes","origin":"Mặt sau xương chậu, xương cùng, xương cụt","insertion":"Lồi củ mông xương đùi và dải chậu chày","action":"Duỗi hông, đưa đùi ra sau","src":[1,22],"key":"gluteusMaximus"},{"name":"Nhóm cơ đùi sau","latin":"biceps femoris, semitendinosus, semimembranosus","group":"hamstrings","origin":"Ụ ngồi; nhị đầu đùi có thêm đầu ở đường ráp và đầu dưới xương đùi","insertion":"Nhị đầu đùi: chỏm xương mác. Bán gân: mặt trong đầu trên xương chày. Bán màng: lồi cầu trong xương chày","action":"Gập gối, duỗi hông","src":[1,24,25,26],"key":"hamstrings"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":2,"text":"American Council on Exercise, \"Bodyweight Squat,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/135/bodyweight-squat/"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":22,"text":"\"Gluteus maximus,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Gluteus_maximus"},{"n":24,"text":"\"Biceps femoris muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Biceps_femoris_muscle"},{"n":25,"text":"\"Semitendinosus muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Semitendinosus_muscle"},{"n":26,"text":"\"Semimembranosus muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Semimembranosus_muscle"},{"n":30,"text":"American Council on Exercise, \"Seated Leg Press,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/154/seated-leg-press/"}]}' WHERE TenBaiTap = N'Leg Press';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261206122316_ExerciseGuideMore'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"gobletSquat","equipment":"1 tạ đơn","primary":["quadriceps","gluteusMaximus"],"secondary":["hamstrings","erectorSpinae"],"setup":[{"text":"Đứng hai chân rộng khoảng bằng vai.","src":[35]},{"text":"Cầm một tạ đơn dựng đứng ngay trước ngực, khuỷu sát mạng sườn.","src":[35]}],"steps":[{"text":"Giữ lưng thẳng, hạ người xuống tới khi hông thấp hơn gối.","src":[35]},{"text":"Đạp hai bàn chân xuống sàn để đứng lên.","src":[35]}],"posture":[{"at":"spine","text":"Lưng thẳng khi hạ xuống","src":[35]},{"at":"elbow","text":"Khuỷu sát mạng sườn","src":[35]}],"force":{"text":"Đạp cả hai bàn chân xuống sàn để đứng lên.","src":[35]},"breathing":{"text":"Hít vào khi hạ xuống, thở ra khi đứng lên (nguyên tắc chung, trang ACE của bài không ghi).","src":[2],"general":true},"phases":[{"name":"Hạ xuống","contract":[],"lengthen":["quadriceps","gluteusMaximus"]},{"name":"Đứng lên","contract":["quadriceps","gluteusMaximus"],"lengthen":[]}],"mistakes":[{"error":"Lưng cong khi xuống sâu","fix":"Chỉ xuống tới độ sâu còn giữ được lưng thẳng","src":[35]}],"notes":[{"text":"ACE chỉ ghi vùng cơ; tên các cơ tham gia được suy từ chức năng cơ.","src":[1]}],"muscles":[{"name":"Cơ tứ đầu đùi","latin":"quadriceps femoris","group":"quads","origin":"Thẳng đùi: gai chậu trước dưới, bờ trên ổ cối. Rộng ngoài: mấu chuyển lớn, đường gian mấu, đường ráp. Rộng trong: đường ráp, đường gian mấu. Rộng giữa: đầu trên thân xương đùi","insertion":"Gân chung bám xương bánh chè, tiếp bằng dây chằng bánh chè xuống lồi củ xương chày","action":"Duỗi gối; phần thẳng đùi phụ gập hông","src":[1],"key":"quadriceps"},{"name":"Cơ mông lớn","latin":"gluteus maximus","group":"glutes","origin":"Mặt sau xương chậu, xương cùng, xương cụt","insertion":"Lồi củ mông xương đùi và dải chậu chày","action":"Duỗi hông, đưa đùi ra sau","src":[1,22],"key":"gluteusMaximus"},{"name":"Nhóm cơ đùi sau","latin":"biceps femoris, semitendinosus, semimembranosus","group":"hamstrings","origin":"Ụ ngồi; nhị đầu đùi có thêm đầu ở đường ráp và đầu dưới xương đùi","insertion":"Nhị đầu đùi: chỏm xương mác. Bán gân: mặt trong đầu trên xương chày. Bán màng: lồi cầu trong xương chày","action":"Gập gối, duỗi hông","src":[1,24,25,26],"key":"hamstrings"},{"name":"Cơ dựng sống","latin":"erector spinae","group":"back","origin":"Gai đốt sống T9–T12, dốc trong mào chậu mặt sau","insertion":"Gai đốt sống T1–T2 và các đốt sống cổ","action":"Duỗi cột sống, kiểm soát gập và xoay, giữ đường cong thắt lưng","src":[1,21],"key":"erectorSpinae"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":2,"text":"American Council on Exercise, \"Bodyweight Squat,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/135/bodyweight-squat/"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":21,"text":"\"Erector spinae muscles,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Erector_spinae_muscles"},{"n":22,"text":"\"Gluteus maximus,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Gluteus_maximus"},{"n":24,"text":"\"Biceps femoris muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Biceps_femoris_muscle"},{"n":25,"text":"\"Semitendinosus muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Semitendinosus_muscle"},{"n":26,"text":"\"Semimembranosus muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Semimembranosus_muscle"},{"n":35,"text":"American Council on Exercise, \"Goblet Squat,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/362/goblet-squat/"}]}' WHERE TenBaiTap = N'Goblet Squat';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261206122316_ExerciseGuideMore'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"hipThrust","equipment":"Ghế, thanh đòn có đệm","primary":["gluteusMaximus"],"secondary":["hamstrings","adductorMagnus","gluteusMedius"],"setup":[{"text":"Tựa vai trên cạnh ghế, gối gập, bàn chân đặt phẳng trên sàn.","src":[43]},{"text":"Đặt thanh đòn ngang hông, thường có đệm lót.","src":[43]}],"steps":[{"text":"Đẩy hông lên tới khi hông duỗi hết.","src":[43]},{"text":"Hạ hông xuống chậm rồi lặp lại.","src":[43,31]}],"posture":[{"at":"hip","text":"Ở điểm cao nhất hông duỗi hết, tạ nằm ngay trên khớp hông","src":[43]},{"at":"heel","text":"Bàn chân đặt phẳng, đạp xuống sàn","src":[43,31]},{"at":"spine","text":"Không ưỡn thắt lưng khi đẩy lên","src":[31]}],"force":{"text":"Siết cơ mông để đẩy hông, đạp gót xuống sàn.","src":[31]},"breathing":{"text":"Thở ra khi đẩy hông lên, hít vào khi hạ xuống (theo hướng dẫn bài cầu mông của ACE).","src":[31],"general":false},"phases":[{"name":"Đẩy hông","contract":["gluteusMaximus","hamstrings"],"lengthen":[]},{"name":"Hạ xuống","contract":[],"lengthen":["gluteusMaximus","hamstrings"]}],"mistakes":[{"error":"Ưỡn thắt lưng ở điểm cao","fix":"Gồng bụng, không đẩy hông quá cao","src":[31]}],"notes":[{"text":"Bài viết ACE gọi đây là bài cầu mông có thêm tạ; tạ nặng có thể gây khó chịu ở khớp hông.","src":[43]},{"text":"Cơ duỗi hông theo bài viết: mông lớn, đùi sau (nhị đầu đùi, bán gân, bán màng) và khép lớn.","src":[43]}],"muscles":[{"name":"Cơ mông lớn","latin":"gluteus maximus","group":"glutes","origin":"Mặt sau xương chậu, xương cùng, xương cụt","insertion":"Lồi củ mông xương đùi và dải chậu chày","action":"Duỗi hông, đưa đùi ra sau","src":[1,22],"key":"gluteusMaximus"},{"name":"Nhóm cơ đùi sau","latin":"biceps femoris, semitendinosus, semimembranosus","group":"hamstrings","origin":"Ụ ngồi; nhị đầu đùi có thêm đầu ở đường ráp và đầu dưới xương đùi","insertion":"Nhị đầu đùi: chỏm xương mác. Bán gân: mặt trong đầu trên xương chày. Bán màng: lồi cầu trong xương chày","action":"Gập gối, duỗi hông","src":[1,24,25,26],"key":"hamstrings"},{"name":"Cơ khép lớn","latin":"adductor magnus","group":"hamstrings","origin":"Ngành ngồi, ngành mu, ụ ngồi","insertion":"Đường ráp và củ cơ khép xương đùi","action":"Khép đùi, phụ duỗi hông","src":[1,27],"key":"adductorMagnus"},{"name":"Cơ mông nhỡ","latin":"gluteus medius","group":"glutes","origin":"Mặt ngoài xương chậu","insertion":"Mấu chuyển lớn xương đùi","action":"Dạng đùi (đưa đùi sang bên)","src":[1,23],"key":"gluteusMedius"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":22,"text":"\"Gluteus maximus,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Gluteus_maximus"},{"n":23,"text":"\"Gluteus medius,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Gluteus_medius"},{"n":24,"text":"\"Biceps femoris muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Biceps_femoris_muscle"},{"n":25,"text":"\"Semitendinosus muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Semitendinosus_muscle"},{"n":26,"text":"\"Semimembranosus muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Semimembranosus_muscle"},{"n":27,"text":"\"Adductor magnus muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Adductor_magnus_muscle"},{"n":31,"text":"American Council on Exercise, \"Glute Bridge,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/49/glute-bridge/"},{"n":43,"text":"P. McCall, \"Understanding the barbell hip thrust,\" ACE Certified, Nov. 2019. [Online]. Available: https://www.acefitness.org/continuing-education/certified/november-2019/7403/understanding-the-barbell-hip-thrust/"}]}' WHERE TenBaiTap = N'Barbell Hip Thrust';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261206122316_ExerciseGuideMore'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"gluteBridge","equipment":"Không cần dụng cụ","primary":["gluteusMaximus"],"secondary":["hamstrings","rectusAbdominis","transversusAbdominis"],"setup":[{"text":"Nằm ngửa, gối gập, bàn chân phẳng trên sàn rộng bằng hông.","src":[31]},{"text":"Siết nhẹ bụng cho thắt lưng phẳng, giữ suốt bài.","src":[31]}],"steps":[{"text":"Thở ra, giữ bụng siết, siết mông đẩy hông lên, gót đạp xuống sàn.","src":[31]},{"text":"Không đẩy hông quá cao vì sẽ làm thắt lưng ưỡn.","src":[31]},{"text":"Hít vào, hạ hông xuống chậm về vị trí đầu.","src":[31]}],"posture":[{"at":"spine","text":"Không ưỡn thắt lưng khi đẩy hông","src":[31]},{"at":"heel","text":"Gót đạp xuống sàn","src":[31]},{"at":"torso","text":"Bụng siết suốt bài","src":[31]}],"force":{"text":"Lực từ cơ mông, gót đạp xuống sàn.","src":[31]},"breathing":{"text":"Thở ra khi đẩy hông lên, hít vào khi hạ xuống.","src":[31],"general":false},"phases":[{"name":"Đẩy hông","contract":["gluteusMaximus","hamstrings"],"lengthen":[]},{"name":"Hạ xuống","contract":[],"lengthen":["gluteusMaximus","hamstrings"]}],"mistakes":[{"error":"Ưỡn thắt lưng","fix":"Siết bụng trước khi đẩy, không đẩy quá cao","src":[31]}],"notes":[{"text":"ACE chỉ ghi vùng cơ; tên các cơ tham gia được suy từ chức năng cơ.","src":[1]},{"text":"Nâng độ khó: khi hông đã lên, duỗi một chân ra.","src":[31]}],"muscles":[{"name":"Cơ mông lớn","latin":"gluteus maximus","group":"glutes","origin":"Mặt sau xương chậu, xương cùng, xương cụt","insertion":"Lồi củ mông xương đùi và dải chậu chày","action":"Duỗi hông, đưa đùi ra sau","src":[1,22],"key":"gluteusMaximus"},{"name":"Nhóm cơ đùi sau","latin":"biceps femoris, semitendinosus, semimembranosus","group":"hamstrings","origin":"Ụ ngồi; nhị đầu đùi có thêm đầu ở đường ráp và đầu dưới xương đùi","insertion":"Nhị đầu đùi: chỏm xương mác. Bán gân: mặt trong đầu trên xương chày. Bán màng: lồi cầu trong xương chày","action":"Gập gối, duỗi hông","src":[1,24,25,26],"key":"hamstrings"},{"name":"Cơ thẳng bụng","latin":"rectus abdominis","group":"abs","origin":"Mào mu và khớp mu","insertion":"Xương ức, sụn sườn 5–7","action":"Gập thân (cột sống)","src":[1],"key":"rectusAbdominis"},{"name":"Cơ ngang bụng","latin":"transversus abdominis","group":"abs","origin":"Xương chậu, sụn sườn 5–10","insertion":"Xương ức, đường trắng giữa bụng, xương mu","action":"Ép ổ bụng, giữ thân cứng","src":[1],"key":"transversusAbdominis"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":22,"text":"\"Gluteus maximus,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Gluteus_maximus"},{"n":24,"text":"\"Biceps femoris muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Biceps_femoris_muscle"},{"n":25,"text":"\"Semitendinosus muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Semitendinosus_muscle"},{"n":26,"text":"\"Semimembranosus muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Semimembranosus_muscle"},{"n":31,"text":"American Council on Exercise, \"Glute Bridge,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/49/glute-bridge/"}]}' WHERE TenBaiTap = N'Glute Bridge';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261206122316_ExerciseGuideMore'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"lyingLegCurl","equipment":"Máy cuốn đùi nằm","primary":["hamstrings"],"secondary":["gastrocnemius"],"setup":[{"text":"Nằm sấp trên máy, khớp gối thẳng hàng trục xoay của máy.","src":[39]},{"text":"Đệm đặt trên cẳng chân, không chạm gót.","src":[39]},{"text":"Nắm nhẹ tay cầm, gồng bụng, giữ thắt lưng yên.","src":[39]}],"steps":[{"text":"Thở ra, siết đùi sau, gập gối kéo đệm về phía mông, có kiểm soát.","src":[39]},{"text":"Cuốn tới khi gối gập quá 90 độ, cẳng chân thẳng đứng hoặc đệm gần chạm mông.","src":[39]},{"text":"Dừng một nhịp rồi hạ về có kiểm soát.","src":[39]}],"posture":[{"at":"spine","text":"Không ưỡn lưng khi cuốn","src":[39]},{"at":"knee","text":"Gối thẳng hàng trục xoay của máy","src":[39]}],"force":{"text":"Lực từ đùi sau; ưỡn lưng là đang dùng cơ dựng sống thay cho đùi sau.","src":[39]},"breathing":{"text":"Thở ra khi cuốn lên, hít vào khi hạ về (pha hạ theo nguyên tắc chung).","src":[39,2],"general":false},"phases":[{"name":"Cuốn lên","contract":["hamstrings","gastrocnemius"],"lengthen":[]},{"name":"Hạ về","contract":[],"lengthen":["hamstrings","gastrocnemius"]}],"mistakes":[{"error":"Ưỡn lưng để kéo","fix":"Giữ thắt lưng yên; không kiểm soát được thì giảm tạ","src":[39]}],"notes":[{"text":"ACE chỉ ghi vùng cơ; tên các cơ tham gia được suy từ chức năng cơ.","src":[1]}],"muscles":[{"name":"Nhóm cơ đùi sau","latin":"biceps femoris, semitendinosus, semimembranosus","group":"hamstrings","origin":"Ụ ngồi; nhị đầu đùi có thêm đầu ở đường ráp và đầu dưới xương đùi","insertion":"Nhị đầu đùi: chỏm xương mác. Bán gân: mặt trong đầu trên xương chày. Bán màng: lồi cầu trong xương chày","action":"Gập gối, duỗi hông","src":[1,24,25,26],"key":"hamstrings"},{"name":"Cơ bụng chân","latin":"gastrocnemius","group":"calves","origin":"Hai đầu: mặt sau lồi cầu trong và lồi cầu ngoài xương đùi","insertion":"Mặt sau xương gót qua gân gót (gân Achilles), chung với cơ dép","action":"Gập gan bàn chân (kiễng gót), gập gối","src":[44],"key":"gastrocnemius"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":2,"text":"American Council on Exercise, \"Bodyweight Squat,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/135/bodyweight-squat/"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":24,"text":"\"Biceps femoris muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Biceps_femoris_muscle"},{"n":25,"text":"\"Semitendinosus muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Semitendinosus_muscle"},{"n":26,"text":"\"Semimembranosus muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Semimembranosus_muscle"},{"n":39,"text":"American Council on Exercise, \"Lying Hamstrings Curl,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/153/lying-hamstrings-curl/"},{"n":44,"text":"\"Gastrocnemius muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Gastrocnemius_muscle"}]}' WHERE TenBaiTap = N'Lying Leg Curl';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261206122316_ExerciseGuideMore'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"calfRaise","equipment":"Máy nâng bắp chân hoặc thanh đòn trên vai","primary":["gastrocnemius","soleus"],"secondary":[],"setup":[{"text":"Tải đặt trên lưng trên và vai (thanh đòn hoặc đệm vai của máy), tay nắm ngoài vai.","src":[37]},{"text":"Ngực mở, lưng thẳng; hai bàn chân rộng bằng hông, mũi chân hướng thẳng.","src":[37]}],"steps":[{"text":"Gối hơi chùng, ấn mũi chân xuống và nâng gót lên.","src":[37]},{"text":"Dừng một nhịp ở điểm cao, hạ xuống chậm, dừng một nhịp ở điểm thấp rồi lặp lại.","src":[37]}],"posture":[{"at":"spine","text":"Lưng thẳng, ngực mở","src":[37]},{"at":"knee","text":"Gối hơi chùng, không khóa","src":[37]},{"at":"heel","text":"Hạ gót chậm, có kiểm soát","src":[37]}],"force":{"text":"Ấn qua mũi chân để nâng gót.","src":[37]},"breathing":{"text":"Thở ra khi nâng gót, hít vào khi hạ (nguyên tắc chung, trang ACE của bài không ghi).","src":[38],"general":true},"phases":[{"name":"Nâng gót","contract":["gastrocnemius","soleus"],"lengthen":[]},{"name":"Hạ gót","contract":[],"lengthen":["gastrocnemius","soleus"]}],"mistakes":[{"error":"Nảy nhanh ở điểm thấp","fix":"Dừng một nhịp ở điểm thấp","src":[37]}],"notes":[{"text":"ACE chỉ ghi vùng cơ; tên các cơ tham gia được suy từ chức năng cơ.","src":[1]},{"text":"Trang ACE hướng dẫn với thanh đòn; máy có đệm vai dùng cùng cách nâng gót.","src":[37]}],"muscles":[{"name":"Cơ bụng chân","latin":"gastrocnemius","group":"calves","origin":"Hai đầu: mặt sau lồi cầu trong và lồi cầu ngoài xương đùi","insertion":"Mặt sau xương gót qua gân gót (gân Achilles), chung với cơ dép","action":"Gập gan bàn chân (kiễng gót), gập gối","src":[44],"key":"gastrocnemius"},{"name":"Cơ dép","latin":"soleus","group":"calves","origin":"Mặt sau chỏm và thân xương mác, đường cơ dép và bờ trong xương chày","insertion":"Mặt sau xương gót qua gân gót (gân Achilles)","action":"Gập gan bàn chân, hiệu quả nhất khi gối gập","src":[45],"key":"soleus"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":37,"text":"American Council on Exercise, \"Calf Raises,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/51/calf-raises/"},{"n":38,"text":"American Council on Exercise, \"Standing Calf Raises - Wall,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/73/standing-calf-raises-wall/"},{"n":44,"text":"\"Gastrocnemius muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Gastrocnemius_muscle"},{"n":45,"text":"\"Soleus muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Soleus_muscle"}]}' WHERE TenBaiTap = N'Standing Calf Raise';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261206122316_ExerciseGuideMore'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"singleLegCalfRaise","equipment":"Không cần dụng cụ (tường hoặc tay vịn)","primary":["gastrocnemius","soleus"],"secondary":[],"setup":[{"text":"Đứng cách tường 15–30 cm, mặt hướng vào tường, hai lòng bàn tay áp tường ngang ngực hoặc vai.","src":[38]},{"text":"Đứng trên một chân.","src":[38]}],"steps":[{"text":"Thở ra, nâng gót lên chậm, gối thẳng, bàn chân không xoay; dựa tường để giữ thăng bằng và giữ một nhịp.","src":[38]},{"text":"Hít vào, hạ gót xuống chậm.","src":[38]},{"text":"Làm hết số lần rồi đổi chân.","src":[38]}],"posture":[{"at":"knee","text":"Gối thẳng","src":[38]},{"at":"heel","text":"Bàn chân không xoay khi nâng","src":[38]}],"force":{"text":"Dùng tường để giữ thăng bằng, không để đẩy người lên.","src":[38]},"breathing":{"text":"Thở ra khi nâng gót, hít vào khi hạ.","src":[38],"general":false},"phases":[{"name":"Nâng gót","contract":["gastrocnemius","soleus"],"lengthen":[]},{"name":"Hạ gót","contract":[],"lengthen":["gastrocnemius","soleus"]}],"mistakes":[{"error":"Bàn chân xoay khi nâng","fix":"Giữ mũi chân hướng thẳng","src":[38]}],"notes":[{"text":"Xoay mũi chân vào trong thì phần cơ phía trong làm nhiều hơn, xoay ra ngoài thì phần phía ngoài làm nhiều hơn.","src":[38]},{"text":"Cơ bụng chân có nhiều sợi co nhanh; khi đã vững kỹ thuật có thể nâng nhanh hơn.","src":[38]}],"muscles":[{"name":"Cơ bụng chân","latin":"gastrocnemius","group":"calves","origin":"Hai đầu: mặt sau lồi cầu trong và lồi cầu ngoài xương đùi","insertion":"Mặt sau xương gót qua gân gót (gân Achilles), chung với cơ dép","action":"Gập gan bàn chân (kiễng gót), gập gối","src":[44],"key":"gastrocnemius"},{"name":"Cơ dép","latin":"soleus","group":"calves","origin":"Mặt sau chỏm và thân xương mác, đường cơ dép và bờ trong xương chày","insertion":"Mặt sau xương gót qua gân gót (gân Achilles)","action":"Gập gan bàn chân, hiệu quả nhất khi gối gập","src":[45],"key":"soleus"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":38,"text":"American Council on Exercise, \"Standing Calf Raises - Wall,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/73/standing-calf-raises-wall/"},{"n":44,"text":"\"Gastrocnemius muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Gastrocnemius_muscle"},{"n":45,"text":"\"Soleus muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Soleus_muscle"}]}' WHERE TenBaiTap = N'Single-leg Calf Raise';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261206122316_ExerciseGuideMore'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"lateralRaise","equipment":"2 tạ đơn","primary":["deltoid"],"secondary":["trapezius"],"setup":[{"text":"Đứng chân rộng hơn hông một chút hoặc một chân trước một chân sau, tạ cầm hai bên đùi, lòng bàn tay hướng vào nhau, khuỷu thẳng hoặc hơi chùng.","src":[33]},{"text":"Gồng bụng, kéo bả vai xuống và ra sau, đầu thẳng hàng cột sống.","src":[33]}],"steps":[{"text":"Thở ra, nâng tạ sang ngang, khuỷu và cánh tay trên đi trước cẳng tay một chút.","src":[33]},{"text":"Qua khoảng 60–70 độ, xoay nhẹ cho mép trước của tạ hướng lên; nâng tới ngang vai.","src":[33]},{"text":"Hít vào, hạ chậm, khuỷu hơi chùng, xoay tạ về khi tay qua 60–70 độ.","src":[33]}],"posture":[{"at":"torso","text":"Thân thẳng, không đung đưa","src":[33]},{"at":"wrist","text":"Cổ tay thẳng","src":[33]},{"at":"elbow","text":"Khuỷu hơi chùng","src":[33]},{"at":"shoulder","text":"Nâng tới ngang vai, không cao hơn","src":[33]}],"force":{"text":"Khuỷu dẫn đường; xoay nhẹ ra ngoài ở đoạn trên có thể giảm nguy cơ chèn ép vai.","src":[33]},"breathing":{"text":"Thở ra khi nâng, hít vào khi hạ.","src":[33],"general":false},"phases":[{"name":"Nâng tạ","contract":["deltoid"],"lengthen":[]},{"name":"Hạ tạ","contract":[],"lengthen":["deltoid"]}],"mistakes":[{"error":"Đung đưa thân để nâng","fix":"Gồng bụng, giảm tạ","src":[33]},{"error":"Nâng cao hơn vai","fix":"Dừng ở ngang vai","src":[33]}],"notes":[{"text":"ACE chỉ ghi vùng cơ; tên các cơ tham gia được suy từ chức năng cơ.","src":[1]}],"muscles":[{"name":"Cơ delta","latin":"deltoid","group":"shoulders","origin":"1/3 ngoài xương đòn, mỏm cùng vai, gai vai","insertion":"Lồi củ delta xương cánh tay","action":"Nâng (dạng) cánh tay; phần trước gập vai, phần sau duỗi vai","src":[1,16],"key":"deltoid"},{"name":"Cơ thang","latin":"trapezius","group":"back","origin":"Xương chẩm, cột sống cổ – ngực","insertion":"1/3 ngoài xương đòn, mỏm cùng vai, gai vai","action":"Nhún vai, kéo hai bả vai lại gần nhau, hạ bả vai","src":[1],"key":"trapezius"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":16,"text":"\"Deltoid muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Deltoid_muscle"},{"n":33,"text":"American Council on Exercise, \"Lateral Raise,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/26/lateral-raise/"}]}' WHERE TenBaiTap = N'Dumbbell Lateral Raise';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261206122316_ExerciseGuideMore'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"tricepsPushdown","equipment":"Máy cáp, ròng rọc cao, dây thừng","primary":["tricepsBrachii"],"secondary":[],"setup":[{"text":"Đứng chân rộng bằng hông, hông và lưng thẳng, gối hơi chùng.","src":[34]},{"text":"Đặt ròng rọc ở vị trí cao nhất, gắn dây thừng, hai tay nắm hai đầu dây.","src":[34]},{"text":"Kéo khuỷu sát hai bên thân.","src":[34]}],"steps":[{"text":"Đẩy tay xuống chậm về phía sàn tới khi tay duỗi thẳng.","src":[34]},{"text":"Gập khuỷu để về vị trí đầu.","src":[34]}],"posture":[{"at":"elbow","text":"Khuỷu ghim sát thân","src":[34]},{"at":"spine","text":"Lưng thẳng","src":[34]},{"at":"knee","text":"Gối hơi chùng","src":[34]}],"force":{"text":"Chỉ cẳng tay chuyển động, khuỷu đứng yên.","src":[34]},"breathing":{"text":"Thở ra khi đẩy xuống, hít vào khi về (nguyên tắc chung, trang ACE của bài không ghi).","src":[2],"general":true},"phases":[{"name":"Đẩy xuống","contract":["tricepsBrachii"],"lengthen":[]},{"name":"Về","contract":[],"lengthen":["tricepsBrachii"]}],"mistakes":[{"error":"Khuỷu trôi ra trước","fix":"Ghim khuỷu sát thân","src":[34]}],"notes":[{"text":"ACE chỉ ghi vùng cơ; tên các cơ tham gia được suy từ chức năng cơ.","src":[1]}],"muscles":[{"name":"Cơ tam đầu cánh tay","latin":"triceps brachii","group":"triceps","origin":"Củ dưới ổ chảo xương bả vai, mặt sau thân xương cánh tay","insertion":"Mỏm khuỷu xương trụ","action":"Duỗi khuỷu","src":[1,19],"key":"tricepsBrachii"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":2,"text":"American Council on Exercise, \"Bodyweight Squat,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/135/bodyweight-squat/"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":19,"text":"\"Triceps,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Triceps"},{"n":34,"text":"American Council on Exercise, \"Triceps Pressdown,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/3/triceps-pressdown/"}]}' WHERE TenBaiTap = N'Cable Triceps Pushdown';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261206122316_ExerciseGuideMore'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"benchDip","equipment":"Ghế phẳng","primary":["tricepsBrachii"],"secondary":["pectoralisMajor","deltoid"],"setup":[{"text":"Ngồi trên ghế, đặt lòng bàn tay cạnh hông, ngón tay hướng xuống.","src":[42]},{"text":"Gối gập là dễ hơn, chân duỗi thẳng là khó hơn.","src":[42]}],"steps":[{"text":"Nhấc hông khỏi ghế, gập khuỷu hạ người tới khi khuỷu khoảng 90 độ.","src":[42]},{"text":"Duỗi tay đẩy người về vị trí đầu.","src":[42]}],"posture":[{"at":"elbow","text":"Hạ tới khuỷu khoảng 90 độ","src":[42]}],"force":{"text":"Đẩy bằng tay, chân chỉ đỡ phần nhỏ trọng lượng.","src":[42]},"breathing":{"text":"Hít vào khi hạ, thở ra khi đẩy lên (nguyên tắc chung, trang ACE của bài không ghi).","src":[2],"general":true},"phases":[{"name":"Hạ người","contract":[],"lengthen":["tricepsBrachii"]},{"name":"Đẩy lên","contract":["tricepsBrachii"],"lengthen":[]}],"mistakes":[],"notes":[{"text":"ACE chỉ ghi vùng cơ; tên các cơ tham gia được suy từ chức năng cơ.","src":[1]},{"text":"Bài viết ACE dùng biến thể có xoay thân: sau khi duỗi tay, một tay với chéo qua thân rồi đổi bên. Phần hướng dẫn ở đây là bài cơ bản không xoay.","src":[42]}],"muscles":[{"name":"Cơ tam đầu cánh tay","latin":"triceps brachii","group":"triceps","origin":"Củ dưới ổ chảo xương bả vai, mặt sau thân xương cánh tay","insertion":"Mỏm khuỷu xương trụ","action":"Duỗi khuỷu","src":[1,19],"key":"tricepsBrachii"},{"name":"Cơ ngực lớn","latin":"pectoralis major","group":"chest","origin":"Xương đòn, xương ức, sụn sườn 1–6 (hoặc 1–7), cân cơ chéo bụng ngoài","insertion":"Mép ngoài rãnh gian củ xương cánh tay","action":"Đưa cánh tay ra trước, khép hai khuỷu lại gần nhau","src":[1,15],"key":"pectoralisMajor"},{"name":"Cơ delta","latin":"deltoid","group":"shoulders","origin":"1/3 ngoài xương đòn, mỏm cùng vai, gai vai","insertion":"Lồi củ delta xương cánh tay","action":"Nâng (dạng) cánh tay; phần trước gập vai, phần sau duỗi vai","src":[1,16],"key":"deltoid"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":2,"text":"American Council on Exercise, \"Bodyweight Squat,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/135/bodyweight-squat/"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":15,"text":"\"Pectoralis major,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Pectoralis_major"},{"n":16,"text":"\"Deltoid muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Deltoid_muscle"},{"n":19,"text":"\"Triceps,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Triceps"},{"n":42,"text":"E. Kovar, \"6 exercises for stronger triceps,\" American Council on Exercise, Feb. 27, 2023. [Online]. Available: https://www.acefitness.org/resources/pros/expert-articles/6112/6-exercises-for-stronger-triceps/"}]}' WHERE TenBaiTap = N'Bench Dip';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261206122316_ExerciseGuideMore'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"bicepsCurl","equipment":"2 tạ đơn","primary":["brachialis","bicepsBrachii"],"secondary":[],"setup":[{"text":"Đứng một chân trước một chân sau, cầm tạ lòng bàn tay hướng vào nhau, tay duỗi hết dọc đùi.","src":[40]},{"text":"Gồng bụng, kéo bả vai xuống và ra sau, đầu thẳng hàng cột sống.","src":[40]}],"steps":[{"text":"Thở ra, gập một hoặc hai khuỷu tới khi tạ lên tới trước vai.","src":[40]},{"text":"Hít vào, hạ tới khi khuỷu duỗi hết, vẫn giữ lòng bàn tay hướng vào nhau.","src":[40]}],"posture":[{"at":"torso","text":"Thân thẳng","src":[40]},{"at":"elbow","text":"Khuỷu đứng yên","src":[40]},{"at":"wrist","text":"Cổ tay thẳng","src":[40]},{"at":"shoulder","text":"Không nhún vai","src":[40]}],"force":{"text":"Chỉ gập khuỷu; thân và vai đứng yên.","src":[40]},"breathing":{"text":"Thở ra khi cuốn lên, hít vào khi hạ xuống.","src":[40],"general":false},"phases":[{"name":"Cuốn lên","contract":["brachialis","bicepsBrachii"],"lengthen":[]},{"name":"Hạ xuống","contract":[],"lengthen":["brachialis","bicepsBrachii"]}],"mistakes":[{"error":"Nhún vai khi cuốn","fix":"Giữ bả vai kéo xuống","src":[40]}],"notes":[{"text":"ACE chỉ ghi vùng cơ; tên các cơ tham gia được suy từ chức năng cơ.","src":[1]},{"text":"Nếu thả tạ sát hông mà cổ tay phải gập, chọn vị trí tạ giữ được cổ tay thẳng hàng cẳng tay.","src":[40]}],"muscles":[{"name":"Cơ cánh tay","latin":"brachialis","group":"biceps","origin":"Mặt trước đầu dưới xương cánh tay","insertion":"Mỏm vẹt và lồi củ xương trụ","action":"Gập khuỷu, tăng lực khi gập","src":[1,20],"key":"brachialis"},{"name":"Cơ nhị đầu cánh tay","latin":"biceps brachii","group":"biceps","origin":"Mỏm quạ và củ trên ổ chảo xương bả vai","insertion":"Lồi củ xương quay và cân cơ nhị đầu","action":"Gập khuỷu, ngửa cẳng tay, phụ gập vai","src":[1,18],"key":"bicepsBrachii"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":18,"text":"\"Biceps,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Biceps"},{"n":20,"text":"\"Brachialis muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Brachialis_muscle"},{"n":40,"text":"American Council on Exercise, \"Hammer Curl,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/10/hammer-curl/"}]}' WHERE TenBaiTap = N'Hammer Curl';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261206122316_ExerciseGuideMore'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"deadBug","equipment":"Không cần dụng cụ","primary":["transversusAbdominis","rectusAbdominis"],"secondary":["obliques"],"setup":[{"text":"Nằm ngửa, gối gập, bàn chân cách mông khoảng 30–45 cm.","src":[32]},{"text":"Kéo bả vai xuống và ra sau mà không ưỡn lưng hay nhấc hông.","src":[32]},{"text":"Cuối một hơi thở, siết sàn chậu và hóp rốn về phía cột sống mà hông và lồng ngực không di chuyển.","src":[32]},{"text":"Nâng tay chân: gối trên hông gập 90 độ, khuỷu trên vai, tay chỉ lên phía đầu.","src":[32]}],"steps":[{"text":"Hít vào, giữ bụng hóp, hạ chậm gót phải và tay trái về phía sàn, chạm nhẹ, không đặt hẳn xuống.","src":[32]},{"text":"Thở ra, đưa về, rồi đổi bên.","src":[32]}],"posture":[{"at":"spine","text":"Thắt lưng không ưỡn, hông không nhấc","src":[32]},{"at":"torso","text":"Bụng hóp suốt bài","src":[32]}],"force":{"text":"Giữ thân yên, chỉ tay chân chuyển động.","src":[32]},"breathing":{"text":"Hít vào khi hạ tay chân, thở ra khi đưa về; vẫn thở đều trong lúc giữ bụng.","src":[32],"general":false},"phases":[{"name":"Hạ tay chân đối bên","contract":["transversusAbdominis","rectusAbdominis"],"lengthen":[]},{"name":"Đưa về","contract":["transversusAbdominis"],"lengthen":[]}],"mistakes":[{"error":"Thắt lưng ưỡn khi hạ chân","fix":"Hạ ít hơn, giữ bụng hóp","src":[32]}],"notes":[{"text":"ACE chỉ ghi vùng cơ; tên các cơ tham gia được suy từ chức năng cơ.","src":[1]},{"text":"Dễ hơn: tay đặt trên sàn phía trên đầu, chân đặt trước mông, rồi nâng tay phải và chân trái cùng lúc, đổi bên.","src":[32]}],"muscles":[{"name":"Cơ ngang bụng","latin":"transversus abdominis","group":"abs","origin":"Xương chậu, sụn sườn 5–10","insertion":"Xương ức, đường trắng giữa bụng, xương mu","action":"Ép ổ bụng, giữ thân cứng","src":[1],"key":"transversusAbdominis"},{"name":"Cơ thẳng bụng","latin":"rectus abdominis","group":"abs","origin":"Mào mu và khớp mu","insertion":"Xương ức, sụn sườn 5–7","action":"Gập thân (cột sống)","src":[1],"key":"rectusAbdominis"},{"name":"Cơ chéo bụng ngoài và trong","latin":"obliquus externus / internus","group":"abs","origin":"Xương sườn 5–12, xương chậu","insertion":"Xương sườn 7–10, đường trắng, xương chậu","action":"Xoay thân, nghiêng thân sang bên","src":[1],"key":"obliques"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":32,"text":"American Council on Exercise, \"Supine Dead Bug,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/exercise-library-details/1/147/"}]}' WHERE TenBaiTap = N'Dead Bug';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261206122316_ExerciseGuideMore'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261206122316_ExerciseGuideMore', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209105401_Week9Constraints'
)
BEGIN
    ALTER TABLE [GOI_TAP] DROP CONSTRAINT [CK_GOI_TAP_ThoiHan];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209105401_Week9Constraints'
)
BEGIN
    DROP INDEX [IX_CHI_TIET_PHIEU_KHO_MaPhieu] ON [CHI_TIET_PHIEU_KHO];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209105401_Week9Constraints'
)
BEGIN
    DROP INDEX [IX_CHI_TIET_KE_HOACH_MaKeHoach] ON [CHI_TIET_KE_HOACH];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209105401_Week9Constraints'
)
BEGIN
    EXEC(N'ALTER TABLE [GOI_TAP] ADD CONSTRAINT [CK_GOI_TAP_ThoiHan] CHECK ([ThoiHanThang] > 0 OR ISNULL([ThoiHanNgay], 0) > 0)');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209105401_Week9Constraints'
)
BEGIN
    CREATE UNIQUE INDEX [IX_CHI_TIET_PHIEU_KHO_MaPhieu_MaHangHoa] ON [CHI_TIET_PHIEU_KHO] ([MaPhieu], [MaHangHoa]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209105401_Week9Constraints'
)
BEGIN
    CREATE UNIQUE INDEX [IX_CHI_TIET_KE_HOACH_MaKeHoach_ThuTrongTuan_ThuTu] ON [CHI_TIET_KE_HOACH] ([MaKeHoach], [ThuTrongTuan], [ThuTu]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209105401_Week9Constraints'
)
BEGIN
    CREATE INDEX [IX_BAO_LUU_MaNguoiDuyet] ON [BAO_LUU] ([MaNguoiDuyet]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209105401_Week9Constraints'
)
BEGIN
    ALTER TABLE [BAO_LUU] ADD CONSTRAINT [FK_BAO_LUU_NHAN_VIEN_MaNguoiDuyet] FOREIGN KEY ([MaNguoiDuyet]) REFERENCES [NHAN_VIEN] ([MaNhanVien]) ON DELETE NO ACTION;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209105401_Week9Constraints'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261209105401_Week9Constraints', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209183705_ExerciseGuideLegExtension'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"legExtension","equipment":"Máy duỗi đùi","primary":["quadriceps"],"secondary":[],"setup":[{"text":"Ngồi trên máy, lưng áp vào đệm tựa.","src":[46]},{"text":"Chỉnh ghế để khớp gối thẳng hàng trục xoay của máy.","src":[46]},{"text":"Đệm chặn đặt trên cổ chân, gối gập khoảng 90 độ.","src":[46]}],"steps":[{"text":"Thở ra, siết đùi trước, duỗi gối nâng đệm lên.","src":[46]},{"text":"Duỗi tới khi chân gần thẳng, không khóa gối.","src":[46]},{"text":"Dừng một nhịp ở trên, rồi hít vào và hạ đệm về chậm, có kiểm soát.","src":[46]}],"posture":[{"at":"knee","text":"Gối thẳng hàng trục xoay của máy","src":[46]},{"at":"spine","text":"Lưng áp sát đệm, không ưỡn khỏi ghế","src":[46]}],"force":{"text":"Lực từ đùi trước; hất chân lấy đà là đang dùng quán tính thay cho cơ.","src":[46]},"breathing":{"text":"Thở ra khi duỗi gối, hít vào khi hạ về; gồng bụng suốt hiệp.","src":[46],"general":false},"phases":[{"name":"Duỗi gối","contract":["quadriceps"],"lengthen":[]},{"name":"Hạ về","contract":[],"lengthen":["quadriceps"]}],"mistakes":[{"error":"Khóa gối ở điểm cao nhất","fix":"Dừng khi chân gần thẳng, gối còn hơi chùng","src":[46]},{"error":"Hất chân lấy đà","fix":"Nâng và hạ có kiểm soát; không giữ được nhịp thì giảm tạ","src":[46]},{"error":"Đặt đệm sai chỗ trên cẳng chân","fix":"Đệm nằm ngay trên cổ chân","src":[46]}],"notes":[{"text":"Chức năng duỗi gối của cơ tứ đầu theo giáo trình giải phẫu.","src":[1]}],"muscles":[{"name":"Cơ tứ đầu đùi","latin":"quadriceps femoris","group":"quads","origin":"Thẳng đùi: gai chậu trước dưới, bờ trên ổ cối. Rộng ngoài: mấu chuyển lớn, đường gian mấu, đường ráp. Rộng trong: đường ráp, đường gian mấu. Rộng giữa: đầu trên thân xương đùi","insertion":"Gân chung bám xương bánh chè, tiếp bằng dây chằng bánh chè xuống lồi củ xương chày","action":"Duỗi gối; phần thẳng đùi phụ gập hông","src":[1],"key":"quadriceps"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":46,"text":"Motra, \"Machine Leg Extension - Exercise Guide,\" Motra Exercise Library. [Online]. Available: https://motra.com/exercises/legExtension"}]}' WHERE TenBaiTap = N'Leg Extension';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261209183705_ExerciseGuideLegExtension'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261209183705_ExerciseGuideLegExtension', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261210035759_ExerciseGuideHammerCurlGrip'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = REPLACE(HuongDan, N'"motion":"bicepsCurl"', N'"motion":"hammerCurl"')
    WHERE TenBaiTap = N'Hammer Curl';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261210035759_ExerciseGuideHammerCurlGrip'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261210035759_ExerciseGuideHammerCurlGrip', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261211130000_ExercisePushupAi'
)
BEGIN
    UPDATE BAI_TAP SET HoTroAI = 1 WHERE TenBaiTap = N'Push-up';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261211130000_ExercisePushupAi'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261211130000_ExercisePushupAi', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261212090000_ExerciseSwapFive'
)
BEGIN
    DELETE FROM KET_QUA_PHAN_TICH_AI WHERE MaBaiTap IN (SELECT MaBaiTap FROM BAI_TAP WHERE TenBaiTap IN (N'Goblet Squat', N'Glute Bridge', N'Single-leg Calf Raise', N'Bench Dip', N'Dead Bug'));
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261212090000_ExerciseSwapFive'
)
BEGIN
    DELETE FROM CHI_TIET_BUOI_TAP WHERE MaBaiTap IN (SELECT MaBaiTap FROM BAI_TAP WHERE TenBaiTap IN (N'Goblet Squat', N'Glute Bridge', N'Single-leg Calf Raise', N'Bench Dip', N'Dead Bug'));
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261212090000_ExerciseSwapFive'
)
BEGIN
    DELETE FROM CHI_TIET_KE_HOACH WHERE MaBaiTap IN (SELECT MaBaiTap FROM BAI_TAP WHERE TenBaiTap IN (N'Goblet Squat', N'Glute Bridge', N'Single-leg Calf Raise', N'Bench Dip', N'Dead Bug'));
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261212090000_ExerciseSwapFive'
)
BEGIN
    DELETE FROM BAI_TAP WHERE TenBaiTap IN (N'Goblet Squat', N'Glute Bridge', N'Single-leg Calf Raise', N'Bench Dip', N'Dead Bug');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261212090000_ExerciseSwapFive'
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM BAI_TAP WHERE TenBaiTap = N'Conventional Deadlift') INSERT INTO BAI_TAP (TenBaiTap, NhomCoChinh, MoTa, HoTroAI, LoaiDoLuong, CoTa, DungCu, LaBaiChinh) VALUES (N'Conventional Deadlift', N'Đùi sau', N'Đạp mạnh gót chân xuống sàn, kéo thanh đòn đi sát ống chân và đùi lên trên. Khi thanh qua đầu gối, đẩy hông về trước siết chặt mông để đứng thẳng tự nhiên (lockout). Gập hông đưa mông ra sau trước, qua đầu gối mới gập gối hạ thanh có kiểm soát xuống sàn.', 0, 'SoLan', 1, N'Barbell', 1);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261212090000_ExerciseSwapFive'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"deadlift","equipment":"Thanh đòn, bánh tạ","primary":["gluteusMaximus","hamstrings","erectorSpinae"],"secondary":["quadriceps","trapezius","adductorMagnus"],"setup":[{"text":"Đứng hai chân rộng bằng hông, thanh đòn nằm thẳng trên giữa bàn chân.","src":[56]},{"text":"Gập hông và gập gối vừa đủ để nắm thanh đòn ngay ngoài cẳng chân, hai tay thẳng.","src":[56]},{"text":"Hít sâu, gồng chặt cơ bụng (bracing), kéo ngực mở và ghìm bả vai xuống để khóa lưng phẳng.","src":[56]}],"steps":[{"text":"Đạp mạnh gót chân xuống sàn, kéo thanh đòn đi sát ống chân và đùi lên trên.","src":[56]},{"text":"Khi thanh qua đầu gối, đẩy hông về trước siết chặt mông để đứng thẳng tự nhiên (lockout).","src":[56]},{"text":"Gập hông đưa mông ra sau trước, qua đầu gối mới gập gối hạ thanh có kiểm soát xuống sàn.","src":[56]}],"posture":[{"at":"spine","text":"Giữ cột sống trung tính, không gù lưng dưới khi kéo","src":[56]},{"at":"hip","text":"Đẩy hông ra sau khi hạ, không ngả lưng quá mức ở đỉnh","src":[56]},{"at":"bar","text":"Thanh đòn luôn sát cẳng chân và đùi","src":[56]}],"force":{"text":"Đạp sàn bằng cả bàn chân kết hợp duỗi hông mạnh, tay chỉ đóng vai trò móc giữ thanh đòn.","src":[56]},"breathing":{"text":"Hít sâu gồng bụng trước khi kéo, giữ hơi qua đoạn nặng nhất rồi thở ra khi đứng thẳng hoặc khi đặt tạ xuống.","src":[56,14],"general":false},"phases":[{"name":"Kéo lên","contract":["gluteusMaximus","hamstrings","erectorSpinae","quadriceps"],"lengthen":[]},{"name":"Hạ xuống","contract":["erectorSpinae"],"lengthen":["gluteusMaximus","hamstrings"]}],"mistakes":[{"error":"Gù lưng dưới khi rời tạ khỏi sàn","fix":"Giảm tạ, kéo căng thanh trước khi nhấc và giữ ngực mở","src":[56]},{"error":"Thanh đòn trôi xa khỏi ống chân","fix":"Kéo cơ xô ép thanh sát chân suốt chuyển động","src":[56]}],"notes":[{"text":"Nên dùng giày đế phẳng để ổn định lực đạp sàn.","src":[56]}],"muscles":[{"name":"Cơ mông lớn","latin":"gluteus maximus","group":"glutes","origin":"Mặt sau xương chậu, xương cùng, xương cụt","insertion":"Lồi củ mông xương đùi và dải chậu chày","action":"Duỗi hông, đưa đùi ra sau","src":[1,22],"key":"gluteusMaximus"},{"name":"Nhóm cơ đùi sau","latin":"biceps femoris, semitendinosus, semimembranosus","group":"hamstrings","origin":"Ụ ngồi; nhị đầu đùi có thêm đầu ở đường ráp và đầu dưới xương đùi","insertion":"Nhị đầu đùi: chỏm xương mác. Bán gân: mặt trong đầu trên xương chày. Bán màng: lồi cầu trong xương chày","action":"Gập gối, duỗi hông","src":[1,24,25,26],"key":"hamstrings"},{"name":"Cơ dựng sống","latin":"erector spinae","group":"back","origin":"Gai đốt sống T9–T12, dốc trong mào chậu mặt sau","insertion":"Gai đốt sống T1–T2 và các đốt sống cổ","action":"Duỗi cột sống, kiểm soát gập và xoay, giữ đường cong thắt lưng","src":[1,21],"key":"erectorSpinae"},{"name":"Cơ tứ đầu đùi","latin":"quadriceps femoris","group":"quads","origin":"Thẳng đùi: gai chậu trước dưới, bờ trên ổ cối. Rộng ngoài: mấu chuyển lớn, đường gian mấu, đường ráp. Rộng trong: đường ráp, đường gian mấu. Rộng giữa: đầu trên thân xương đùi","insertion":"Gân chung bám xương bánh chè, tiếp bằng dây chằng bánh chè xuống lồi củ xương chày","action":"Duỗi gối; phần thẳng đùi phụ gập hông","src":[1],"key":"quadriceps"},{"name":"Cơ thang","latin":"trapezius","group":"back","origin":"Xương chẩm, cột sống cổ – ngực","insertion":"1/3 ngoài xương đòn, mỏm cùng vai, gai vai","action":"Nhún vai, kéo hai bả vai lại gần nhau, hạ bả vai","src":[1],"key":"trapezius"},{"name":"Cơ khép lớn","latin":"adductor magnus","group":"hamstrings","origin":"Ngành ngồi, ngành mu, ụ ngồi","insertion":"Đường ráp và củ cơ khép xương đùi","action":"Khép đùi, phụ duỗi hông","src":[1,27],"key":"adductorMagnus"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":21,"text":"\"Erector spinae muscles,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Erector_spinae_muscles"},{"n":22,"text":"\"Gluteus maximus,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Gluteus_maximus"},{"n":24,"text":"\"Biceps femoris muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Biceps_femoris_muscle"},{"n":25,"text":"\"Semitendinosus muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Semitendinosus_muscle"},{"n":26,"text":"\"Semimembranosus muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Semimembranosus_muscle"},{"n":27,"text":"\"Adductor magnus muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Adductor_magnus_muscle"},{"n":56,"text":"G. G. Haff and N. T. Triplett, Eds., Essentials of Strength Training and Conditioning (Barbell Deadlift), 4th ed. Human Kinetics / NSCA, 2016."}]}' WHERE TenBaiTap = N'Conventional Deadlift';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261212090000_ExerciseSwapFive'
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM BAI_TAP WHERE TenBaiTap = N'Barbell Row') INSERT INTO BAI_TAP (TenBaiTap, NhomCoChinh, MoTa, HoTroAI, LoaiDoLuong, CoTa, DungCu, LaBaiChinh) VALUES (N'Barbell Row', N'Lưng', N'Thở ra, kéo thanh đòn về phía bụng dưới hoặc rốn bằng cách dẫn khuỷu tay ra sau và khép hai bả vai. Dừng nửa giây ở đỉnh khi thanh chạm nhẹ vùng bụng, giữ góc nghiêng thân ổn định. Hít vào, hạ thanh chậm có kiểm soát tới khi hai tay duỗi thẳng hoàn toàn.', 0, 'SoLan', 1, N'Barbell', 1);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261212090000_ExerciseSwapFive'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"barbellRow","equipment":"Thanh đòn, bánh tạ","primary":["latissimusDorsi","rhomboidMajor","trapezius"],"secondary":["bicepsBrachii","brachialis","erectorSpinae"],"setup":[{"text":"Đứng hai chân rộng bằng vai, nắm thanh đòn rộng hơn vai một chút, lòng bàn tay hướng về thân.","src":[57]},{"text":"Gập gối nhẹ, đẩy hông ra sau cho thân trên nghiêng khoảng 45 độ, lưng giữ phẳng.","src":[57]}],"steps":[{"text":"Thở ra, kéo thanh đòn về phía bụng dưới hoặc rốn bằng cách dẫn khuỷu tay ra sau và khép hai bả vai.","src":[57]},{"text":"Dừng nửa giây ở đỉnh khi thanh chạm nhẹ vùng bụng, giữ góc nghiêng thân ổn định.","src":[57]},{"text":"Hít vào, hạ thanh chậm có kiểm soát tới khi hai tay duỗi thẳng hoàn toàn.","src":[57]}],"posture":[{"at":"spine","text":"Giữ lưng phẳng và góc nghiêng thân cố định suốt hiệp","src":[57]},{"at":"shoulder","text":"Ép bả vai vào nhau ở đỉnh kéo, không nhún vai lên tai","src":[57]},{"at":"head","text":"Mắt nhìn chếch xuống sàn phía trước, cổ thẳng hàng lưng","src":[57]}],"force":{"text":"Kéo khuỷu tay lùi về phía hông và siết lưng giữa, không giật thân trên lên để ăn gian.","src":[57]},"breathing":{"text":"Thở ra khi kéo thanh lên, hít vào khi hạ thanh xuống.","src":[57,2],"general":false},"phases":[{"name":"Kéo lên","contract":["latissimusDorsi","rhomboidMajor","trapezius","bicepsBrachii"],"lengthen":[]},{"name":"Hạ xuống","contract":["erectorSpinae"],"lengthen":["latissimusDorsi","rhomboidMajor","trapezius"]}],"mistakes":[{"error":"Vung thân trên lên xuống để kéo tạ","fix":"Giảm mức tạ và giữ góc nghiêng thân cố định","src":[57]},{"error":"Kéo thanh lên quá cao sát ngực làm nhún vai","fix":"Hướng thanh về vùng bụng dưới hoặc rốn","src":[57]}],"notes":[{"text":"Nằm trong nhóm bài kích hoạt đồng thời nhiều lớp cơ lưng trên hiệu quả nhất theo nghiên cứu EMG của ACE.","src":[57]}],"muscles":[{"name":"Cơ lưng rộng (lưng xô)","latin":"latissimus dorsi","group":"back","origin":"Gai đốt sống ngực T7–T12, các đốt dưới, xương sườn 9–12, mào chậu","insertion":"Đáy rãnh gian củ xương cánh tay","action":"Kéo khuỷu ra sau và xuống, khép cánh tay vào thân","src":[1,17],"key":"latissimusDorsi"},{"name":"Cơ trám lớn","latin":"rhomboid major","group":"back","origin":"Gai đốt sống T2–T5","insertion":"Bờ trong xương bả vai","action":"Kéo bả vai vào trong, giữ vững bả vai","src":[1],"key":"rhomboidMajor"},{"name":"Cơ thang","latin":"trapezius","group":"back","origin":"Xương chẩm, cột sống cổ – ngực","insertion":"1/3 ngoài xương đòn, mỏm cùng vai, gai vai","action":"Nhún vai, kéo hai bả vai lại gần nhau, hạ bả vai","src":[1],"key":"trapezius"},{"name":"Cơ nhị đầu cánh tay","latin":"biceps brachii","group":"biceps","origin":"Mỏm quạ và củ trên ổ chảo xương bả vai","insertion":"Lồi củ xương quay và cân cơ nhị đầu","action":"Gập khuỷu, ngửa cẳng tay, phụ gập vai","src":[1,18],"key":"bicepsBrachii"},{"name":"Cơ cánh tay","latin":"brachialis","group":"biceps","origin":"Mặt trước đầu dưới xương cánh tay","insertion":"Mỏm vẹt và lồi củ xương trụ","action":"Gập khuỷu, tăng lực khi gập","src":[1,20],"key":"brachialis"},{"name":"Cơ dựng sống","latin":"erector spinae","group":"back","origin":"Gai đốt sống T9–T12, dốc trong mào chậu mặt sau","insertion":"Gai đốt sống T1–T2 và các đốt sống cổ","action":"Duỗi cột sống, kiểm soát gập và xoay, giữ đường cong thắt lưng","src":[1,21],"key":"erectorSpinae"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":2,"text":"American Council on Exercise, \"Bodyweight Squat,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/135/bodyweight-squat/"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":17,"text":"\"Latissimus dorsi muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Latissimus_dorsi_muscle"},{"n":18,"text":"\"Biceps,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Biceps"},{"n":20,"text":"\"Brachialis muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Brachialis_muscle"},{"n":21,"text":"\"Erector spinae muscles,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Erector_spinae_muscles"},{"n":57,"text":"American Council on Exercise, \"Bent-Over Row,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/"}]}' WHERE TenBaiTap = N'Barbell Row';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261212090000_ExerciseSwapFive'
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM BAI_TAP WHERE TenBaiTap = N'Cable Chest Fly') INSERT INTO BAI_TAP (TenBaiTap, NhomCoChinh, MoTa, HoTroAI, LoaiDoLuong, CoTa, DungCu, LaBaiChinh) VALUES (N'Cable Chest Fly', N'Ngực', N'Thở ra, khép hai cánh tay theo hình vòng cung về phía trước giữa ngực tới khi hai bàn tay gần chạm nhau. Siết cơ ngực khoảng 0,5 giây ở điểm khép tay. Hít vào, mở tay chậm có kiểm soát trở về ngang vai cho đến khi cảm nhận cơ ngực giãn vừa đủ.', 0, 'SoLan', 1, N'Cable', 0);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261212090000_ExerciseSwapFive'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"cableFly","equipment":"Máy kéo cáp đôi","primary":["pectoralisMajor"],"secondary":["deltoid"],"setup":[{"text":"Chỉnh hai ròng rọc máy cáp ở ngang ngực hoặc hơi cao hơn vai, gắn tay cầm đơn.","src":[58]},{"text":"Nắm hai tay cầm, bước một chân lên trước tạo thế đứng vững, hơi đổ thân về trước và mở ngực.","src":[58]},{"text":"Giữ khuỷu tay hơi cong nhẹ cố định khoảng 15–20 độ.","src":[58]}],"steps":[{"text":"Thở ra, khép hai cánh tay theo hình vòng cung về phía trước giữa ngực tới khi hai bàn tay gần chạm nhau.","src":[58]},{"text":"Siết cơ ngực khoảng 0,5 giây ở điểm khép tay.","src":[58]},{"text":"Hít vào, mở tay chậm có kiểm soát trở về ngang vai cho đến khi cảm nhận cơ ngực giãn vừa đủ.","src":[58]}],"posture":[{"at":"elbow","text":"Giữ góc cong khuỷu cố định, không biến thành động tác đẩy","src":[58]},{"at":"shoulder","text":"Ghìm vai xuống và ra sau, không để vai cuộn về trước","src":[58]},{"at":"spine","text":"Gồng bụng giữ thân ổn định, không lao người theo đà","src":[58]}],"force":{"text":"Khép cánh tay bằng cơ ngực lớn theo cung tròn rộng, duy trì lực căng liên tục của dây cáp.","src":[58]},"breathing":{"text":"Thở ra khi khép hai tay về trước ngực, hít vào khi mở tay ra.","src":[58,2],"general":false},"phases":[{"name":"Khép tay","contract":["pectoralisMajor","deltoid"],"lengthen":[]},{"name":"Mở tay","contract":[],"lengthen":["pectoralisMajor","deltoid"]}],"mistakes":[{"error":"Mở tay quá sâu ra sau vai gây căng khớp vai trước","fix":"Dừng khi cánh tay ngang đường vai","src":[58]},{"error":"Gập khuỷu nhiều rồi đẩy thẳng tay như đẩy ngực","fix":"Giảm tạ và giữ cố định góc khuỷu tay","src":[58]}],"notes":[{"text":"Nghiên cứu EMG của ACE ghi nhận Cable Crossover kích hoạt cơ ngực lớn tương đương Barbell Bench Press.","src":[58]}],"muscles":[{"name":"Cơ ngực lớn","latin":"pectoralis major","group":"chest","origin":"Xương đòn, xương ức, sụn sườn 1–6 (hoặc 1–7), cân cơ chéo bụng ngoài","insertion":"Mép ngoài rãnh gian củ xương cánh tay","action":"Đưa cánh tay ra trước, khép hai khuỷu lại gần nhau","src":[1,15],"key":"pectoralisMajor"},{"name":"Cơ delta","latin":"deltoid","group":"shoulders","origin":"1/3 ngoài xương đòn, mỏm cùng vai, gai vai","insertion":"Lồi củ delta xương cánh tay","action":"Nâng (dạng) cánh tay; phần trước gập vai, phần sau duỗi vai","src":[1,16],"key":"deltoid"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":2,"text":"American Council on Exercise, \"Bodyweight Squat,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/135/bodyweight-squat/"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":15,"text":"\"Pectoralis major,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Pectoralis_major"},{"n":16,"text":"\"Deltoid muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Deltoid_muscle"},{"n":58,"text":"J. P. Porcari et al., \"Top 3 Most Effective Chest Exercises (Barbell Bench Press, Pec Deck, Cable Crossover),\" ACE-Sponsored Research, Univ. of Wisconsin-La Crosse."}]}' WHERE TenBaiTap = N'Cable Chest Fly';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261212090000_ExerciseSwapFive'
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM BAI_TAP WHERE TenBaiTap = N'Face Pull') INSERT INTO BAI_TAP (TenBaiTap, NhomCoChinh, MoTa, HoTroAI, LoaiDoLuong, CoTa, DungCu, LaBaiChinh) VALUES (N'Face Pull', N'Vai', N'Thở ra, kéo hai đầu dây về hai bên tai đồng thời tách rộng dây sang hai bên. Xoay ngoài khớp vai ở cuối biên độ sao cho nắm tay nằm ngang hoặc hơi cao hơn khuỷu tay, siết lưng trên 1 nhịp. Hít vào, thả tay về trước chậm có kiểm soát tới khi tay duỗi thẳng.', 0, 'SoLan', 1, N'Cable', 0);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261212090000_ExerciseSwapFive'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"facePull","equipment":"Máy kéo cáp, dây thừng","primary":["deltoid","rhomboidMajor","trapezius"],"secondary":["bicepsBrachii"],"setup":[{"text":"Đặt ròng rọc ngang mặt hoặc ngang ngực trên, gắn dây thừng.","src":[59]},{"text":"Nắm hai đầu dây với ngón cái hướng về phía mặt, lùi lại cho dây căng, đứng vững hơi gồng bụng.","src":[59]}],"steps":[{"text":"Thở ra, kéo hai đầu dây về hai bên tai đồng thời tách rộng dây sang hai bên.","src":[59]},{"text":"Xoay ngoài khớp vai ở cuối biên độ sao cho nắm tay nằm ngang hoặc hơi cao hơn khuỷu tay, siết lưng trên 1 nhịp.","src":[59]},{"text":"Hít vào, thả tay về trước chậm có kiểm soát tới khi tay duỗi thẳng.","src":[59]}],"posture":[{"at":"shoulder","text":"Kéo khuỷu tay cao ngang vai và xoay ngoài cổ tay ở cuối nhịp","src":[59]},{"at":"spine","text":"Giữ thân đứng thẳng, không ưỡn thắt lưng khi kéo","src":[59]},{"at":"head","text":"Giữ đầu ổn định, không rướn cổ về phía dây cáp","src":[59]}],"force":{"text":"Kéo bằng cơ vai sau và lưng trên, tách rộng hai đầu dây sang hai bên tai thay vì kéo bằng tay trước.","src":[59]},"breathing":{"text":"Thở ra khi kéo dây về phía mặt, hít vào khi thả tay ra.","src":[59,2],"general":false},"phases":[{"name":"Kéo về mặt","contract":["deltoid","rhomboidMajor","trapezius","bicepsBrachii"],"lengthen":[]},{"name":"Thả về trước","contract":[],"lengthen":["deltoid","rhomboidMajor","trapezius"]}],"mistakes":[{"error":"Dùng tạ quá nặng rồi ngả cả người ra sau để kéo","fix":"Chọn tạ nhẹ vừa sức, giữ thân đứng vững","src":[59]},{"error":"Khuỷu tay rớt thấp hơn vai làm mất xoay ngoài","fix":"Nâng khuỷu ngang vai và tách rộng dây ở cuối nhịp","src":[59]}],"notes":[{"text":"Giúp cân bằng sức mạnh vai sau và hỗ trợ ổn định khớp vai khi tập nhiều bài đẩy.","src":[59]}],"muscles":[{"name":"Cơ delta","latin":"deltoid","group":"shoulders","origin":"1/3 ngoài xương đòn, mỏm cùng vai, gai vai","insertion":"Lồi củ delta xương cánh tay","action":"Nâng (dạng) cánh tay; phần trước gập vai, phần sau duỗi vai","src":[1,16],"key":"deltoid"},{"name":"Cơ trám lớn","latin":"rhomboid major","group":"back","origin":"Gai đốt sống T2–T5","insertion":"Bờ trong xương bả vai","action":"Kéo bả vai vào trong, giữ vững bả vai","src":[1],"key":"rhomboidMajor"},{"name":"Cơ thang","latin":"trapezius","group":"back","origin":"Xương chẩm, cột sống cổ – ngực","insertion":"1/3 ngoài xương đòn, mỏm cùng vai, gai vai","action":"Nhún vai, kéo hai bả vai lại gần nhau, hạ bả vai","src":[1],"key":"trapezius"},{"name":"Cơ nhị đầu cánh tay","latin":"biceps brachii","group":"biceps","origin":"Mỏm quạ và củ trên ổ chảo xương bả vai","insertion":"Lồi củ xương quay và cân cơ nhị đầu","action":"Gập khuỷu, ngửa cẳng tay, phụ gập vai","src":[1,18],"key":"bicepsBrachii"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":2,"text":"American Council on Exercise, \"Bodyweight Squat,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/135/bodyweight-squat/"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":16,"text":"\"Deltoid muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Deltoid_muscle"},{"n":18,"text":"\"Biceps,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Biceps"},{"n":59,"text":"American Council on Exercise & StrengthLog, \"Face Pull (Rear Deltoid and Scapular Retraction),\" ACE / StrengthLog Exercise Guides."}]}' WHERE TenBaiTap = N'Face Pull';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261212090000_ExerciseSwapFive'
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM BAI_TAP WHERE TenBaiTap = N'Cable Overhead Triceps Extension') INSERT INTO BAI_TAP (TenBaiTap, NhomCoChinh, MoTa, HoTroAI, LoaiDoLuong, CoTa, DungCu, LaBaiChinh) VALUES (N'Cable Overhead Triceps Extension', N'Tay sau', N'Thở ra, duỗi thẳng khuỷu tay đẩy dây cáp lên trước và hơi chếch lên trên tới khi tay gần thẳng. Siết chặt cơ tay sau ở đỉnh khoảng 0,5 giây mà không di chuyển bả vai. Hít vào, gập khuỷu chậm có kiểm soát đưa dây ra sau đầu để kéo giãn tối đa đầu dài cơ tam đầu.', 0, 'SoLan', 1, N'Cable', 0);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261212090000_ExerciseSwapFive'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"overheadTriceps","equipment":"Máy kéo cáp, dây thừng","primary":["tricepsBrachii"],"secondary":[],"setup":[{"text":"Đặt ròng rọc ở mức thấp hoặc ngang hông, gắn dây thừng và quay lưng lại máy cáp.","src":[60]},{"text":"Đưa hai tay nắm dây lên qua đầu, bước một chân lên trước giữ thăng bằng, hơi nghiêng thân về trước.","src":[60]},{"text":"Khép hai khuỷu tay hướng về phía trước, cánh tay trên cố định sát hai bên đầu.","src":[60]}],"steps":[{"text":"Thở ra, duỗi thẳng khuỷu tay đẩy dây cáp lên trước và hơi chếch lên trên tới khi tay gần thẳng.","src":[60]},{"text":"Siết chặt cơ tay sau ở đỉnh khoảng 0,5 giây mà không di chuyển bả vai.","src":[60]},{"text":"Hít vào, gập khuỷu chậm có kiểm soát đưa dây ra sau đầu để kéo giãn tối đa đầu dài cơ tam đầu.","src":[60]}],"posture":[{"at":"elbow","text":"Cố định cánh tay trên, chỉ gập và duỗi tại khớp khuỷu","src":[60]},{"at":"spine","text":"Gồng bụng giữ lưng trung tính, không võng thắt lưng","src":[60]}],"force":{"text":"Duỗi khớp khuỷu từ vị trí đầu dài cơ tam đầu đang giãn sâu phía sau đầu.","src":[60]},"breathing":{"text":"Thở ra khi duỗi tay lên, hít vào khi hạ dây ra sau đầu.","src":[60,2],"general":false},"phases":[{"name":"Duỗi tay","contract":["tricepsBrachii"],"lengthen":[]},{"name":"Hạ sau đầu","contract":[],"lengthen":["tricepsBrachii"]}],"mistakes":[{"error":"Banh rộng hai khuỷu tay sang hai bên","fix":"Giữ khuỷu hướng về trước, giảm tạ nếu cần","src":[60]},{"error":"Võng thắt lưng để đẩy tạ lên","fix":"Bước chân trước sau vững chắc và siết bụng","src":[60]}],"notes":[{"text":"Nghiên cứu MRI của Maeo và cộng sự (2023) cho thấy duỗi tay sau qua đầu tăng thể tích cơ tam đầu cao hơn so với đẩy cáp thẳng đứng nhờ kéo giãn đầu dài.","src":[60]}],"muscles":[{"name":"Cơ tam đầu cánh tay","latin":"triceps brachii","group":"triceps","origin":"Củ dưới ổ chảo xương bả vai, mặt sau thân xương cánh tay","insertion":"Mỏm khuỷu xương trụ","action":"Duỗi khuỷu","src":[1,19],"key":"tricepsBrachii"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":2,"text":"American Council on Exercise, \"Bodyweight Squat,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/135/bodyweight-squat/"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":19,"text":"\"Triceps,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Triceps"},{"n":60,"text":"S. Maeo et al., \"Triceps brachii hypertrophy is substantially greater after elbow extension training performed in the overhead versus neutral arm position,\" Eur. J. Sport Sci., vol. 23, no. 7, pp. 1240-1250, Jul. 2023."}]}' WHERE TenBaiTap = N'Cable Overhead Triceps Extension';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261212090000_ExerciseSwapFive'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261212090000_ExerciseSwapFive', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261213100000_ExerciseGuideSquatBarbell'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = JSON_MODIFY(JSON_MODIFY(JSON_MODIFY(JSON_MODIFY(HuongDan,
        '$.equipment', N'Thanh đòn, giá đỡ'),
        '$.setup[0].text', N'Đặt thanh đòn lên phần cơ thang phía trên lưng, hai tay nắm thanh rộng hơn vai; đứng hai chân rộng hơn hông một chút, mũi chân hơi xoay ra ngoài.'),
        '$.setup[0].src', JSON_QUERY(N'[2,61]')),
        'append $.refs', JSON_QUERY(N'{"n":61,"text":"G. G. Haff and N. T. Triplett, Eds., Essentials of Strength Training and Conditioning (Back Squat), 4th ed. Human Kinetics / NSCA, 2016."}'))
    WHERE TenBaiTap = N'Squat' AND JSON_VALUE(HuongDan, '$.equipment') = N'Không cần dụng cụ';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261213100000_ExerciseGuideSquatBarbell'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261213100000_ExerciseGuideSquatBarbell', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214180000_ExerciseSwapPlank'
)
BEGIN
    DELETE FROM KET_QUA_PHAN_TICH_AI WHERE MaBaiTap IN (SELECT MaBaiTap FROM BAI_TAP WHERE TenBaiTap = N'Plank');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214180000_ExerciseSwapPlank'
)
BEGIN
    DELETE FROM CHI_TIET_BUOI_TAP WHERE MaBaiTap IN (SELECT MaBaiTap FROM BAI_TAP WHERE TenBaiTap = N'Plank');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214180000_ExerciseSwapPlank'
)
BEGIN
    DELETE FROM CHI_TIET_KE_HOACH WHERE MaBaiTap IN (SELECT MaBaiTap FROM BAI_TAP WHERE TenBaiTap = N'Plank');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214180000_ExerciseSwapPlank'
)
BEGIN
    DELETE FROM BAI_TAP WHERE TenBaiTap = N'Plank';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214180000_ExerciseSwapPlank'
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM BAI_TAP WHERE TenBaiTap = N'Cable Crunch') INSERT INTO BAI_TAP (TenBaiTap, NhomCoChinh, MoTa, HoTroAI, LoaiDoLuong, CoTa, DungCu, LaBaiChinh) VALUES (N'Cable Crunch', N'Bụng', N'Thở ra, siết cơ bụng gập thân trên về trước và xuống dưới. Trở về tư thế ban đầu chậm và có kiểm soát.', 0, 'SoLan', 1, N'Cable', 0);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214180000_ExerciseSwapPlank'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"cableCrunch","equipment":"Máy kéo cáp, dây thừng","primary":["rectusAbdominis"],"secondary":["obliques"],"setup":[{"text":"Gắn dây thừng vào ròng rọc ở vị trí cao, quỳ gối cách máy vài bước chân, mặt hướng vào máy.","src":[62]},{"text":"Hai tay nắm hai đầu dây, giữ dây ở hai bên đầu suốt động tác.","src":[62]}],"steps":[{"text":"Thở ra, siết cơ bụng gập thân trên về trước và xuống dưới.","src":[62]},{"text":"Trở về tư thế ban đầu chậm và có kiểm soát.","src":[62]}],"posture":[{"at":"shoulder","text":"Dây giữ sát hai bên đầu, tay không kéo dây","src":[62]}],"force":{"text":"Lực đến từ cơ bụng gập thân, không đến từ tay.","src":[62]},"breathing":{"text":"Thở ra khi gập thân, hít vào khi trở về.","src":[2],"general":true},"phases":[{"name":"Gập thân","contract":["rectusAbdominis","obliques"],"lengthen":[]},{"name":"Trở về","contract":[],"lengthen":["rectusAbdominis","obliques"]}],"mistakes":[{"error":"Kéo dây bằng tay, dây rời khỏi hai bên đầu","fix":"Giữ dây sát hai bên đầu, chỉ gập thân","src":[62]},{"error":"Thả tạ kéo người bật lên nhanh","fix":"Trở về chậm và có kiểm soát","src":[62]}],"notes":[{"text":"So với gập bụng trên sàn, cáp cho chỉnh mức tạ dễ hơn và biên độ chuyển động tốt.","src":[62]}],"muscles":[{"name":"Cơ thẳng bụng","latin":"rectus abdominis","group":"abs","origin":"Mào mu và khớp mu","insertion":"Xương ức, sụn sườn 5–7","action":"Gập thân (cột sống)","src":[1],"key":"rectusAbdominis"},{"name":"Cơ chéo bụng ngoài và trong","latin":"obliquus externus / internus","group":"abs","origin":"Xương sườn 5–12, xương chậu","insertion":"Xương sườn 7–10, đường trắng, xương chậu","action":"Xoay thân, nghiêng thân sang bên","src":[1],"key":"obliques"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":2,"text":"American Council on Exercise, \"Bodyweight Squat,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/135/bodyweight-squat/"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":62,"text":"StrengthLog, \"How to Do Cable Crunch: Muscles Worked & Proper Form,\" StrengthLog Exercise Directory. [Online]. Available: https://www.strengthlog.com/cable-crunch/"}]}' WHERE TenBaiTap = N'Cable Crunch';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214180000_ExerciseSwapPlank'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"hammerCurl","equipment":"2 tạ đơn","primary":["brachialis","bicepsBrachii"],"secondary":["brachioradialis"],"setup":[{"text":"Đứng một chân trước một chân sau, cầm tạ lòng bàn tay hướng vào nhau, tay duỗi hết dọc đùi.","src":[40]},{"text":"Gồng bụng, kéo bả vai xuống và ra sau, đầu thẳng hàng cột sống.","src":[40]}],"steps":[{"text":"Thở ra, gập một hoặc hai khuỷu tới khi tạ lên tới trước vai.","src":[40]},{"text":"Hít vào, hạ tới khi khuỷu duỗi hết, vẫn giữ lòng bàn tay hướng vào nhau.","src":[40]}],"posture":[{"at":"torso","text":"Thân thẳng","src":[40]},{"at":"elbow","text":"Khuỷu đứng yên","src":[40]},{"at":"wrist","text":"Cổ tay thẳng","src":[40]},{"at":"shoulder","text":"Không nhún vai","src":[40]}],"force":{"text":"Giữ cổ tay trung tính (neutral grip, lòng bàn tay hướng vào nhau), chỉ gập khuỷu, thân và vai đứng yên.","src":[40]},"breathing":{"text":"Thở ra khi cuốn lên, hít vào khi hạ xuống.","src":[40],"general":false},"phases":[{"name":"Cuốn lên","contract":["brachialis","bicepsBrachii","brachioradialis"],"lengthen":[]},{"name":"Hạ xuống","contract":[],"lengthen":["brachialis","bicepsBrachii","brachioradialis"]}],"mistakes":[{"error":"Nhún vai khi cuốn","fix":"Giữ bả vai kéo xuống","src":[40]}],"notes":[{"text":"ACE chỉ ghi vùng cơ; tên các cơ tham gia được suy từ chức năng cơ.","src":[1]},{"text":"Nếu thả tạ sát hông mà cổ tay phải gập, chọn vị trí tạ giữ được cổ tay thẳng hàng cẳng tay.","src":[40]}],"muscles":[{"name":"Cơ cánh tay","latin":"brachialis","group":"biceps","origin":"Mặt trước đầu dưới xương cánh tay","insertion":"Mỏm vẹt và lồi củ xương trụ","action":"Gập khuỷu, tăng lực khi gập","src":[1,20],"key":"brachialis"},{"name":"Cơ nhị đầu cánh tay","latin":"biceps brachii","group":"biceps","origin":"Mỏm quạ và củ trên ổ chảo xương bả vai","insertion":"Lồi củ xương quay và cân cơ nhị đầu","action":"Gập khuỷu, ngửa cẳng tay, phụ gập vai","src":[1,18],"key":"bicepsBrachii"},{"name":"Cơ cánh tay quay","latin":"brachioradialis","group":"biceps","origin":"Gờ trên lồi cầu ngoài xương cánh tay","insertion":"Mỏm trâm xương quay","action":"Gập khuỷu, mạnh nhất khi cẳng tay ở tư thế trung tính","src":[1],"key":"brachioradialis"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":18,"text":"\"Biceps,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Biceps"},{"n":20,"text":"\"Brachialis muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Brachialis_muscle"},{"n":40,"text":"American Council on Exercise, \"Hammer Curl,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/10/hammer-curl/"}]}' WHERE TenBaiTap = N'Hammer Curl';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214180000_ExerciseSwapPlank'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"overheadTriceps","equipment":"Máy kéo cáp, dây thừng","primary":["tricepsBrachii"],"secondary":[],"setup":[{"text":"Đặt ròng rọc ở mức cao ngang hoặc trên đầu, gắn dây thừng và quay lưng lại máy cáp. Có thể đặt thấp ngang hông: chọn biến thể hợp với cơ thể và vai của bạn.","src":[60]},{"text":"Đưa hai tay nắm dây lên qua đầu, bước một chân lên trước giữ thăng bằng, hơi nghiêng thân về trước.","src":[60]},{"text":"Khép hai khuỷu tay hướng về phía trước, cánh tay trên cố định sát hai bên đầu.","src":[60]}],"steps":[{"text":"Thở ra, duỗi thẳng khuỷu tay đẩy dây cáp lên trước và hơi chếch lên trên tới khi tay gần thẳng.","src":[60]},{"text":"Siết chặt cơ tay sau ở đỉnh khoảng 0,5 giây mà không di chuyển bả vai.","src":[60]},{"text":"Hít vào, gập khuỷu chậm có kiểm soát đưa dây ra sau đầu để kéo giãn tối đa đầu dài cơ tam đầu.","src":[60]}],"posture":[{"at":"elbow","text":"Cố định cánh tay trên, chỉ gập và duỗi tại khớp khuỷu","src":[60]},{"at":"spine","text":"Gồng bụng giữ lưng trung tính, không võng thắt lưng","src":[60]}],"force":{"text":"Duỗi khớp khuỷu từ vị trí đầu dài cơ tam đầu đang giãn sâu phía sau đầu.","src":[60]},"breathing":{"text":"Thở ra khi duỗi tay lên, hít vào khi hạ dây ra sau đầu.","src":[60,2],"general":false},"phases":[{"name":"Duỗi tay","contract":["tricepsBrachii"],"lengthen":[]},{"name":"Hạ sau đầu","contract":[],"lengthen":["tricepsBrachii"]}],"mistakes":[{"error":"Banh rộng hai khuỷu tay sang hai bên","fix":"Giữ khuỷu hướng về trước, giảm tạ nếu cần","src":[60]},{"error":"Võng thắt lưng để đẩy tạ lên","fix":"Bước chân trước sau vững chắc và siết bụng","src":[60]}],"notes":[{"text":"Nghiên cứu MRI của Maeo và cộng sự (2023) cho thấy duỗi tay sau qua đầu tăng thể tích cơ tam đầu cao hơn so với đẩy cáp thẳng đứng nhờ kéo giãn đầu dài.","src":[60]}],"muscles":[{"name":"Cơ tam đầu cánh tay","latin":"triceps brachii","group":"triceps","origin":"Củ dưới ổ chảo xương bả vai, mặt sau thân xương cánh tay","insertion":"Mỏm khuỷu xương trụ","action":"Duỗi khuỷu","src":[1,19],"key":"tricepsBrachii"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":2,"text":"American Council on Exercise, \"Bodyweight Squat,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/135/bodyweight-squat/"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":19,"text":"\"Triceps,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Triceps"},{"n":60,"text":"S. Maeo et al., \"Triceps brachii hypertrophy is substantially greater after elbow extension training performed in the overhead versus neutral arm position,\" Eur. J. Sport Sci., vol. 23, no. 7, pp. 1240-1250, Jul. 2023."}]}' WHERE TenBaiTap = N'Cable Overhead Triceps Extension';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214180000_ExerciseSwapPlank'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261214180000_ExerciseSwapPlank', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214190557_DropTimedMeasure'
)
BEGIN
    ALTER TABLE [CHI_TIET_BUOI_TAP] DROP CONSTRAINT [CK_CHI_TIET_BUOI_TAP_DoLuong];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214190557_DropTimedMeasure'
)
BEGIN
    ALTER TABLE [CHI_TIET_BUOI_TAP] DROP CONSTRAINT [CK_CHI_TIET_BUOI_TAP_KhongAm];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214190557_DropTimedMeasure'
)
BEGIN
    ALTER TABLE [BAI_TAP] DROP CONSTRAINT [CK_BAI_TAP_LoaiDoLuong];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214190557_DropTimedMeasure'
)
BEGIN
    DECLARE @var3 sysname;
    SELECT @var3 = [d].[name]
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[CHI_TIET_KE_HOACH]') AND [c].[name] = N'ThoiGianGiay');
    IF @var3 IS NOT NULL EXEC(N'ALTER TABLE [CHI_TIET_KE_HOACH] DROP CONSTRAINT [' + @var3 + '];');
    ALTER TABLE [CHI_TIET_KE_HOACH] DROP COLUMN [ThoiGianGiay];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214190557_DropTimedMeasure'
)
BEGIN
    DECLARE @var4 sysname;
    SELECT @var4 = [d].[name]
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[CHI_TIET_BUOI_TAP]') AND [c].[name] = N'ThoiGianGiay');
    IF @var4 IS NOT NULL EXEC(N'ALTER TABLE [CHI_TIET_BUOI_TAP] DROP CONSTRAINT [' + @var4 + '];');
    ALTER TABLE [CHI_TIET_BUOI_TAP] DROP COLUMN [ThoiGianGiay];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214190557_DropTimedMeasure'
)
BEGIN
    DECLARE @var5 sysname;
    SELECT @var5 = [d].[name]
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[BAI_TAP]') AND [c].[name] = N'LoaiDoLuong');
    IF @var5 IS NOT NULL EXEC(N'ALTER TABLE [BAI_TAP] DROP CONSTRAINT [' + @var5 + '];');
    ALTER TABLE [BAI_TAP] DROP COLUMN [LoaiDoLuong];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214190557_DropTimedMeasure'
)
BEGIN
    DECLARE @var6 sysname;
    SELECT @var6 = [d].[name]
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[CHI_TIET_BUOI_TAP]') AND [c].[name] = N'SoLan');
    IF @var6 IS NOT NULL EXEC(N'ALTER TABLE [CHI_TIET_BUOI_TAP] DROP CONSTRAINT [' + @var6 + '];');
    EXEC(N'UPDATE [CHI_TIET_BUOI_TAP] SET [SoLan] = 0 WHERE [SoLan] IS NULL');
    ALTER TABLE [CHI_TIET_BUOI_TAP] ALTER COLUMN [SoLan] int NOT NULL;
    ALTER TABLE [CHI_TIET_BUOI_TAP] ADD DEFAULT 0 FOR [SoLan];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214190557_DropTimedMeasure'
)
BEGIN
    EXEC(N'ALTER TABLE [CHI_TIET_BUOI_TAP] ADD CONSTRAINT [CK_CHI_TIET_BUOI_TAP_KhongAm] CHECK ([SoLan] >= 0 AND ISNULL([KhoiLuongKg], 0) >= 0)');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261214190557_DropTimedMeasure'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261214190557_DropTimedMeasure', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261215120000_ExerciseMuscleResearch'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"squat","equipment":"Thanh đòn, giá đỡ","primary":["gluteusMaximus","quadriceps"],"secondary":["erectorSpinae","adductorMagnus"],"setup":[{"text":"Đặt thanh đòn lên phần cơ thang phía trên lưng, hai tay nắm thanh rộng hơn vai; đứng hai chân rộng hơn hông một chút, mũi chân hơi xoay ra ngoài.","src":[2,61]},{"text":"Kéo hai bả vai xuống và ra sau.","src":[2]}],"steps":[{"text":"Gồng chặt bụng, ngực mở, đầu hơi ngẩng, dồn trọng lượng về phía gót.","src":[2]},{"text":"Đẩy hông ra sau rồi hạ xuống, để gối tiến ra trước từ từ, kiểm soát cẳng chân không đổ về trước quá mức.","src":[2]},{"text":"Hạ tới khi đùi song song hoặc gần song song với sàn. Dừng sớm hơn nếu gót bắt đầu nhấc hoặc lưng bắt đầu cong.","src":[2]},{"text":"Đứng lên: đạp chân xuống sàn bằng gót, duỗi hông và gối cùng lúc, hông và thân đi lên cùng nhau.","src":[2]}],"posture":[{"at":"spine","text":"Lưng phẳng, ngực mở suốt động tác","src":[2]},{"at":"knee","text":"Gối hướng theo ngón chân thứ hai, không đổ vào trong","src":[2]},{"at":"heel","text":"Gót luôn chạm sàn","src":[2]},{"at":"shin","text":"Ở điểm thấp nhất, cẳng chân và thân gần song song","src":[2]}],"force":{"text":"Đạp đều qua cả bàn chân (tripod foot: gót, gốc ngón cái và gốc ngón út); hông và thân đi lên cùng tốc độ.","src":[2]},"breathing":{"text":"Hít vào khi hạ xuống, thở ra khi đứng lên.","src":[2],"general":false},"phases":[{"name":"Hạ xuống","contract":[],"lengthen":["gluteusMaximus","quadriceps"]},{"name":"Đứng lên","contract":["gluteusMaximus","quadriceps"],"lengthen":[]}],"mistakes":[{"error":"Lưng cong khi xuống sâu","fix":"Chỉ xuống tới độ sâu còn giữ được lưng phẳng","src":[2]},{"error":"Gót nhấc lên","fix":"Dồn trọng lượng về gót, giảm độ sâu","src":[2]},{"error":"Gối đổ vào trong","fix":"Giữ gối hướng theo ngón chân thứ hai","src":[2]}],"notes":[{"text":"Đùi sau hoạt động khi squat nhưng không to lên sau 10 tuần tập; cơ khép lớn và cơ mông thì có (đo MRI). Vì vậy đùi sau không tô màu.","src":[65]}],"muscles":[{"name":"Cơ mông lớn","latin":"gluteus maximus","group":"glutes","origin":"Mặt sau xương chậu, xương cùng, xương cụt","insertion":"Lồi củ mông xương đùi và dải chậu chày","action":"Duỗi hông, đưa đùi ra sau","src":[1,22],"key":"gluteusMaximus"},{"name":"Cơ tứ đầu đùi","latin":"quadriceps femoris","group":"quads","origin":"Thẳng đùi: gai chậu trước dưới, bờ trên ổ cối. Rộng ngoài: mấu chuyển lớn, đường gian mấu, đường ráp. Rộng trong: đường ráp, đường gian mấu. Rộng giữa: đầu trên thân xương đùi","insertion":"Gân chung bám xương bánh chè, tiếp bằng dây chằng bánh chè xuống lồi củ xương chày","action":"Duỗi gối; phần thẳng đùi phụ gập hông","src":[1],"key":"quadriceps"},{"name":"Cơ dựng sống","latin":"erector spinae","group":"back","origin":"Gai đốt sống T9–T12, dốc trong mào chậu mặt sau","insertion":"Gai đốt sống T1–T2 và các đốt sống cổ","action":"Duỗi cột sống, kiểm soát gập và xoay, giữ đường cong thắt lưng","src":[1,21],"key":"erectorSpinae"},{"name":"Cơ khép lớn","latin":"adductor magnus","group":"hamstrings","origin":"Ngành ngồi, ngành mu, ụ ngồi","insertion":"Đường ráp và củ cơ khép xương đùi","action":"Khép đùi, phụ duỗi hông","src":[1,27],"key":"adductorMagnus"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":2,"text":"American Council on Exercise, \"Bodyweight Squat,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/135/bodyweight-squat/"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":21,"text":"\"Erector spinae muscles,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Erector_spinae_muscles"},{"n":22,"text":"\"Gluteus maximus,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Gluteus_maximus"},{"n":27,"text":"\"Adductor magnus muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Adductor_magnus_muscle"},{"n":61,"text":"G. G. Haff and N. T. Triplett, Eds., Essentials of Strength Training and Conditioning (Back Squat), 4th ed. Human Kinetics / NSCA, 2016."},{"n":65,"text":"K. Kubo, T. Ikebukuro, and H. Yata, \"Effects of squat training with different depths on lower limb muscle volumes,\" Eur. J. Appl. Physiol., vol. 119, no. 9, pp. 1933–1942, 2019, doi: 10.1007/s00421-019-04181-y."}]}' WHERE TenBaiTap = N'Squat';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261215120000_ExerciseMuscleResearch'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"pushUp","equipment":"Không cần dụng cụ","primary":["pectoralisMajor"],"secondary":["deltoid","tricepsBrachii","rectusAbdominis","gluteusMaximus","quadriceps"],"setup":[{"text":"Quỳ trên thảm, cúi người đặt hai lòng bàn tay xuống sàn rộng bằng vai, ngón tay hướng ra trước hoặc hơi xoay vào.","src":[4]},{"text":"Dồn người tới khi vai nằm ngay trên bàn tay.","src":[4]},{"text":"Duỗi thẳng người, hông và gối không gập; gồng bụng, mông, đùi; đầu thẳng hàng cột sống; hai chân khép, mũi chân chống sàn.","src":[4]}],"steps":[{"text":"Hạ người xuống với thân cứng như tấm ván, tới khi ngực hoặc cằm chạm sàn.","src":[4]},{"text":"Đẩy người lên như đang đẩy mặt sàn ra xa, tới khi khuỷu duỗi hẳn.","src":[4]}],"posture":[{"at":"spine","text":"Thắt lưng không võng xuống","src":[4]},{"at":"hip","text":"Hông không nhô lên","src":[4]},{"at":"head","text":"Đầu thẳng hàng cột sống","src":[4]}],"force":{"text":"\"Đẩy sàn ra xa\"; dồn lực qua gót bàn tay và mép ngoài lòng bàn tay để vai vững hơn.","src":[4]},"breathing":{"text":"Hít vào khi hạ xuống, thở ra khi đẩy lên.","src":[2],"general":true},"phases":[{"name":"Hạ xuống","contract":[],"lengthen":["pectoralisMajor","deltoid","tricepsBrachii"]},{"name":"Đẩy lên","contract":["pectoralisMajor","deltoid","tricepsBrachii"],"lengthen":[]}],"mistakes":[{"error":"Võng lưng","fix":"Gồng bụng và mông suốt hiệp","src":[4]},{"error":"Nhô hông","fix":"Giữ người thẳng một đường từ đầu tới gót","src":[4]}],"notes":[{"text":"Biến thể: bàn tay hướng thẳng ra trước, khuỷu khép sát thân sẽ dồn tải sang tam đầu và có thể giảm áp lực lên vai.","src":[4]},{"text":"Ngực là cơ chính; delt trước và tam đầu là cơ phụ vì mức hoạt động EMG thấp hơn ngực. Đặt tay hẹp hoặc khép khuỷu sát thân thì tam đầu làm nhiều hơn.","src":[63,64]}],"muscles":[{"name":"Cơ ngực lớn","latin":"pectoralis major","group":"chest","origin":"Xương đòn, xương ức, sụn sườn 1–6 (hoặc 1–7), cân cơ chéo bụng ngoài","insertion":"Mép ngoài rãnh gian củ xương cánh tay","action":"Đưa cánh tay ra trước, khép hai khuỷu lại gần nhau","src":[1,15],"key":"pectoralisMajor"},{"name":"Cơ delta","latin":"deltoid","group":"shoulders","origin":"1/3 ngoài xương đòn, mỏm cùng vai, gai vai","insertion":"Lồi củ delta xương cánh tay","action":"Nâng (dạng) cánh tay; phần trước gập vai, phần sau duỗi vai","src":[1,16],"key":"deltoid"},{"name":"Cơ tam đầu cánh tay","latin":"triceps brachii","group":"triceps","origin":"Củ dưới ổ chảo xương bả vai, mặt sau thân xương cánh tay","insertion":"Mỏm khuỷu xương trụ","action":"Duỗi khuỷu","src":[1,19],"key":"tricepsBrachii"},{"name":"Cơ thẳng bụng","latin":"rectus abdominis","group":"abs","origin":"Mào mu và khớp mu","insertion":"Xương ức, sụn sườn 5–7","action":"Gập thân (cột sống)","src":[1],"key":"rectusAbdominis"},{"name":"Cơ mông lớn","latin":"gluteus maximus","group":"glutes","origin":"Mặt sau xương chậu, xương cùng, xương cụt","insertion":"Lồi củ mông xương đùi và dải chậu chày","action":"Duỗi hông, đưa đùi ra sau","src":[1,22],"key":"gluteusMaximus"},{"name":"Cơ tứ đầu đùi","latin":"quadriceps femoris","group":"quads","origin":"Thẳng đùi: gai chậu trước dưới, bờ trên ổ cối. Rộng ngoài: mấu chuyển lớn, đường gian mấu, đường ráp. Rộng trong: đường ráp, đường gian mấu. Rộng giữa: đầu trên thân xương đùi","insertion":"Gân chung bám xương bánh chè, tiếp bằng dây chằng bánh chè xuống lồi củ xương chày","action":"Duỗi gối; phần thẳng đùi phụ gập hông","src":[1],"key":"quadriceps"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":2,"text":"American Council on Exercise, \"Bodyweight Squat,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/135/bodyweight-squat/"},{"n":4,"text":"American Council on Exercise, \"Push-up,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/41/push-up/"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":15,"text":"\"Pectoralis major,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Pectoralis_major"},{"n":16,"text":"\"Deltoid muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Deltoid_muscle"},{"n":19,"text":"\"Triceps,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Triceps"},{"n":22,"text":"\"Gluteus maximus,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Gluteus_maximus"},{"n":63,"text":"Y. A. C. Campos et al., \"Different shoulder exercises affect the activation of deltoid portions in resistance-trained individuals,\" J. Hum. Kinet., vol. 75, pp. 5–14, 2020, doi: 10.2478/hukin-2020-0033."},{"n":64,"text":"S. Alizadeh, M. Rayner, M. M. I. Mahmoud, and D. G. Behm, \"Push-ups vs. bench press differences in repetitions and muscle activation between sexes,\" J. Sports Sci. Med., vol. 19, no. 2, pp. 289–297, 2020."}]}' WHERE TenBaiTap = N'Push-up';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261215120000_ExerciseMuscleResearch'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"benchPress","equipment":"Ghế phẳng, 2 tạ đơn","primary":["pectoralisMajor"],"secondary":["deltoid","tricepsBrachii"],"setup":[{"text":"Cầm hai tạ, nằm ngửa trên ghế phẳng, hai bàn chân đặt chắc trên sàn.","src":[5]},{"text":"Kéo bả vai xuống và ra sau, ép vào ghế; đầu, vai, mông chạm ghế, chân chạm sàn suốt bài.","src":[5]},{"text":"Nắm tạ lòng bàn tay hướng về phía chân, ngón cái quấn quanh tay cầm; đẩy tạ lên tới khi khuỷu duỗi hẳn, tạ ngang hoặc hơi thấp hơn tầm mắt, cổ tay thẳng.","src":[5]},{"text":"Cần người hỗ trợ khi tạ nặng.","src":[5]}],"steps":[{"text":"Hạ tạ có kiểm soát về giữa ngực, hơi mở ra về phía nách, chạm ngực nhẹ, không nảy.","src":[5]},{"text":"Đẩy tạ lên tới khi khuỷu duỗi hẳn.","src":[5]},{"text":"Hết hiệp thì ra hiệu cho người hỗ trợ đỡ tạ.","src":[5]}],"posture":[{"at":"spine","text":"Thắt lưng không ưỡn khỏi ghế","src":[5]},{"at":"wrist","text":"Cổ tay thẳng hàng cẳng tay","src":[5]},{"at":"shoulder","text":"Đầu, vai, mông luôn chạm ghế","src":[5]}],"force":{"text":"Đẩy thẳng lên từ ngực. Khép khuỷu gần thân dồn nhiều vào tam đầu; mở khuỷu dồn nhiều vào ngực.","src":[5]},"breathing":{"text":"Hít vào khi hạ tạ, thở ra khi đẩy lên.","src":[5],"general":false},"phases":[{"name":"Hạ tạ","contract":[],"lengthen":["pectoralisMajor","tricepsBrachii"]},{"name":"Đẩy lên","contract":["pectoralisMajor","tricepsBrachii"],"lengthen":[]}],"mistakes":[{"error":"Nảy tạ khỏi ngực","fix":"Chạm nhẹ rồi mới đẩy","src":[5]},{"error":"Ưỡn lưng để đẩy","fix":"Giảm tạ, giữ mông chạm ghế","src":[5]},{"error":"Gập cổ tay","fix":"Giữ cổ tay thẳng","src":[5]}],"notes":[{"text":"Ngực là cơ chính; delt trước và tam đầu là cơ phụ vì mức hoạt động EMG thấp hơn ngực. Đặt tay hẹp hoặc khép khuỷu sát thân thì tam đầu làm nhiều hơn.","src":[63,64]}],"muscles":[{"name":"Cơ ngực lớn","latin":"pectoralis major","group":"chest","origin":"Xương đòn, xương ức, sụn sườn 1–6 (hoặc 1–7), cân cơ chéo bụng ngoài","insertion":"Mép ngoài rãnh gian củ xương cánh tay","action":"Đưa cánh tay ra trước, khép hai khuỷu lại gần nhau","src":[1,15],"key":"pectoralisMajor"},{"name":"Cơ delta","latin":"deltoid","group":"shoulders","origin":"1/3 ngoài xương đòn, mỏm cùng vai, gai vai","insertion":"Lồi củ delta xương cánh tay","action":"Nâng (dạng) cánh tay; phần trước gập vai, phần sau duỗi vai","src":[1,16],"key":"deltoid"},{"name":"Cơ tam đầu cánh tay","latin":"triceps brachii","group":"triceps","origin":"Củ dưới ổ chảo xương bả vai, mặt sau thân xương cánh tay","insertion":"Mỏm khuỷu xương trụ","action":"Duỗi khuỷu","src":[1,19],"key":"tricepsBrachii"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":5,"text":"American Council on Exercise, \"Chest Press,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/19/chest-press/"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":15,"text":"\"Pectoralis major,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Pectoralis_major"},{"n":16,"text":"\"Deltoid muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Deltoid_muscle"},{"n":19,"text":"\"Triceps,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Triceps"},{"n":63,"text":"Y. A. C. Campos et al., \"Different shoulder exercises affect the activation of deltoid portions in resistance-trained individuals,\" J. Hum. Kinet., vol. 75, pp. 5–14, 2020, doi: 10.2478/hukin-2020-0033."},{"n":64,"text":"S. Alizadeh, M. Rayner, M. M. I. Mahmoud, and D. G. Behm, \"Push-ups vs. bench press differences in repetitions and muscle activation between sexes,\" J. Sports Sci. Med., vol. 19, no. 2, pp. 289–297, 2020."}]}' WHERE TenBaiTap = N'Dumbbell Bench Press';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261215120000_ExerciseMuscleResearch'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"row","equipment":"Ghế phẳng, 1 tạ đơn","primary":["latissimusDorsi","rhomboidMajor","trapezius"],"secondary":["bicepsBrachii","brachialis","brachioradialis"],"setup":[{"text":"Tay phải cầm tạ. Gối trái và tay trái chống lên ghế, tay trái ngay dưới vai, gối trái ngay dưới hông.","src":[6]},{"text":"Gồng bụng; lưng phẳng, đầu thẳng hàng cột sống.","src":[6]},{"text":"Kéo bả vai xuống và ra sau nhưng không ưỡn thắt lưng, giữ nguyên tư thế đó.","src":[6]},{"text":"Thả tay phải duỗi thẳng xuống sàn, không xoay thân, không xệ vai.","src":[6]}],"steps":[{"text":"Kéo tạ lên bằng cách gập khuỷu, đưa cánh tay ra sau, tay sát thân. Dừng ở điểm cao nhất mà thân chưa phải xoay.","src":[6]},{"text":"Hạ tạ chậm về vị trí đầu, giữ lưng phẳng và bả vai không trượt ra.","src":[6]},{"text":"Làm xong một bên rồi đổi tay.","src":[]}],"posture":[{"at":"spine","text":"Lưng phẳng","src":[6]},{"at":"torso","text":"Thân không xoay khi kéo","src":[6]},{"at":"shoulder","text":"Bả vai giữ ở tư thế kéo về sau","src":[6]}],"force":{"text":"Đưa khuỷu ra sau, không giật bằng cổ tay. Có thể nhìn gương để kiểm tra lưng, vai và độ xoay thân.","src":[6]},"breathing":{"text":"Thở ra khi kéo lên, hít vào khi hạ xuống.","src":[6],"general":false},"phases":[{"name":"Kéo lên","contract":["latissimusDorsi","rhomboidMajor","bicepsBrachii"],"lengthen":[]},{"name":"Hạ xuống","contract":[],"lengthen":["latissimusDorsi","rhomboidMajor","bicepsBrachii"]}],"mistakes":[{"error":"Xoay thân để kéo cao hơn","fix":"Dừng ở điểm cao nhất mà thân vẫn yên","src":[6]},{"error":"Lưng cong","fix":"Gồng bụng, giữ lưng phẳng","src":[6]}],"notes":[{"text":"ACE chỉ ghi vùng cơ là lưng; tên các cơ tham gia được suy từ chức năng cơ.","src":[1]},{"text":"Cơ cánh tay quay (brachioradialis, mặt trên cẳng tay) cùng nhị đầu và cơ cánh tay trước tham gia gập khuỷu khi kéo; cơ nắm ở cẳng tay chỉ giữ tay cầm nên không tô.","src":[66,67]}],"muscles":[{"name":"Cơ lưng rộng (lưng xô)","latin":"latissimus dorsi","group":"back","origin":"Gai đốt sống ngực T7–T12, các đốt dưới, xương sườn 9–12, mào chậu","insertion":"Đáy rãnh gian củ xương cánh tay","action":"Kéo khuỷu ra sau và xuống, khép cánh tay vào thân","src":[1,17],"key":"latissimusDorsi"},{"name":"Cơ trám lớn","latin":"rhomboid major","group":"back","origin":"Gai đốt sống T2–T5","insertion":"Bờ trong xương bả vai","action":"Kéo bả vai vào trong, giữ vững bả vai","src":[1],"key":"rhomboidMajor"},{"name":"Cơ thang","latin":"trapezius","group":"back","origin":"Xương chẩm, cột sống cổ – ngực","insertion":"1/3 ngoài xương đòn, mỏm cùng vai, gai vai","action":"Nhún vai, kéo hai bả vai lại gần nhau, hạ bả vai","src":[1],"key":"trapezius"},{"name":"Cơ nhị đầu cánh tay","latin":"biceps brachii","group":"biceps","origin":"Mỏm quạ và củ trên ổ chảo xương bả vai","insertion":"Lồi củ xương quay và cân cơ nhị đầu","action":"Gập khuỷu, ngửa cẳng tay, phụ gập vai","src":[1,18],"key":"bicepsBrachii"},{"name":"Cơ cánh tay","latin":"brachialis","group":"biceps","origin":"Mặt trước đầu dưới xương cánh tay","insertion":"Mỏm vẹt và lồi củ xương trụ","action":"Gập khuỷu, tăng lực khi gập","src":[1,20],"key":"brachialis"},{"name":"Cơ cánh tay quay","latin":"brachioradialis","group":"biceps","origin":"Gờ trên lồi cầu ngoài xương cánh tay","insertion":"Mỏm trâm xương quay","action":"Gập khuỷu, mạnh nhất khi cẳng tay ở tư thế trung tính","src":[1],"key":"brachioradialis"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":6,"text":"American Council on Exercise, \"Single-arm Row,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/126/single-arm-row/"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":17,"text":"\"Latissimus dorsi muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Latissimus_dorsi_muscle"},{"n":18,"text":"\"Biceps,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Biceps"},{"n":20,"text":"\"Brachialis muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Brachialis_muscle"},{"n":66,"text":"T. Kleiber, L. Kunz, and C. Disselhorst-Klug, \"Muscular coordination of biceps brachii and brachioradialis in elbow flexion with respect to hand position,\" Front. Physiol., vol. 6, art. no. 215, 2015, doi: 10.3389/fphys.2015.00215."},{"n":67,"text":"J. A. Dickie, J. A. Faulkner, M. J. Barnes, and S. D. Lark, \"Electromyographic analysis of muscle activation during pull-up variations,\" J. Electromyogr. Kinesiol., vol. 32, pp. 30–36, 2017, doi: 10.1016/j.jelekin.2016.11.004."}]}' WHERE TenBaiTap = N'One-arm Dumbbell Row';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261215120000_ExerciseMuscleResearch'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"pullUp","equipment":"Xà đơn","primary":["latissimusDorsi"],"secondary":["bicepsBrachii","brachialis","rhomboidMajor","trapezius","brachioradialis"],"setup":[{"text":"Đứng dưới xà, nắm xà lòng bàn tay hướng ra trước, ngón cái quấn quanh xà.","src":[7]},{"text":"Bắt chéo hai chân, gồng bụng, đầu thẳng hàng với thân, cổ tay thẳng.","src":[7]},{"text":"Kéo bả vai ra sau và xuống, giữ nguyên suốt bài.","src":[7]}],"steps":[{"text":"Kéo người lên bằng cách gập khuỷu và kéo khuỷu xuống về phía hông.","src":[7]},{"text":"Lên tới khi cằm ngang xà, dừng một nhịp.","src":[7]},{"text":"Hạ chậm tới khi tay duỗi thẳng hẳn.","src":[7]}],"posture":[{"at":"torso","text":"Thân thẳng đứng, không đu người","src":[7]},{"at":"shoulder","text":"Bả vai kéo xuống và ra sau","src":[7]},{"at":"wrist","text":"Cổ tay thẳng","src":[7]}],"force":{"text":"Nghĩ tới việc kéo khuỷu xuống sàn, khuỷu ở khoảng vị trí 3 giờ và 9 giờ.","src":[7]},"breathing":{"text":"Thở ra chậm khi kéo lên; hít vào khi hạ xuống.","src":[7,2],"general":false},"phases":[{"name":"Kéo lên","contract":["latissimusDorsi","bicepsBrachii"],"lengthen":[]},{"name":"Hạ xuống","contract":[],"lengthen":["latissimusDorsi","bicepsBrachii"]}],"mistakes":[{"error":"Đu người lấy đà","fix":"Bắt chéo chân, gồng bụng","src":[7]},{"error":"Thả rơi khi hạ","fix":"Hạ chậm","src":[7]}],"notes":[{"text":"Cơ cánh tay quay (brachioradialis, mặt trên cẳng tay) cùng nhị đầu và cơ cánh tay trước tham gia gập khuỷu khi kéo; cơ nắm ở cẳng tay chỉ giữ tay cầm nên không tô.","src":[66,67,68]}],"muscles":[{"name":"Cơ lưng rộng (lưng xô)","latin":"latissimus dorsi","group":"back","origin":"Gai đốt sống ngực T7–T12, các đốt dưới, xương sườn 9–12, mào chậu","insertion":"Đáy rãnh gian củ xương cánh tay","action":"Kéo khuỷu ra sau và xuống, khép cánh tay vào thân","src":[1,17],"key":"latissimusDorsi"},{"name":"Cơ nhị đầu cánh tay","latin":"biceps brachii","group":"biceps","origin":"Mỏm quạ và củ trên ổ chảo xương bả vai","insertion":"Lồi củ xương quay và cân cơ nhị đầu","action":"Gập khuỷu, ngửa cẳng tay, phụ gập vai","src":[1,18],"key":"bicepsBrachii"},{"name":"Cơ cánh tay","latin":"brachialis","group":"biceps","origin":"Mặt trước đầu dưới xương cánh tay","insertion":"Mỏm vẹt và lồi củ xương trụ","action":"Gập khuỷu, tăng lực khi gập","src":[1,20],"key":"brachialis"},{"name":"Cơ trám lớn","latin":"rhomboid major","group":"back","origin":"Gai đốt sống T2–T5","insertion":"Bờ trong xương bả vai","action":"Kéo bả vai vào trong, giữ vững bả vai","src":[1],"key":"rhomboidMajor"},{"name":"Cơ thang","latin":"trapezius","group":"back","origin":"Xương chẩm, cột sống cổ – ngực","insertion":"1/3 ngoài xương đòn, mỏm cùng vai, gai vai","action":"Nhún vai, kéo hai bả vai lại gần nhau, hạ bả vai","src":[1],"key":"trapezius"},{"name":"Cơ cánh tay quay","latin":"brachioradialis","group":"biceps","origin":"Gờ trên lồi cầu ngoài xương cánh tay","insertion":"Mỏm trâm xương quay","action":"Gập khuỷu, mạnh nhất khi cẳng tay ở tư thế trung tính","src":[1],"key":"brachioradialis"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":2,"text":"American Council on Exercise, \"Bodyweight Squat,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/135/bodyweight-squat/"},{"n":7,"text":"American Council on Exercise, \"Pull-ups,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/191/pull-ups/"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":17,"text":"\"Latissimus dorsi muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Latissimus_dorsi_muscle"},{"n":18,"text":"\"Biceps,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Biceps"},{"n":20,"text":"\"Brachialis muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Brachialis_muscle"},{"n":66,"text":"T. Kleiber, L. Kunz, and C. Disselhorst-Klug, \"Muscular coordination of biceps brachii and brachioradialis in elbow flexion with respect to hand position,\" Front. Physiol., vol. 6, art. no. 215, 2015, doi: 10.3389/fphys.2015.00215."},{"n":67,"text":"J. A. Dickie, J. A. Faulkner, M. J. Barnes, and S. D. Lark, \"Electromyographic analysis of muscle activation during pull-up variations,\" J. Electromyogr. Kinesiol., vol. 32, pp. 30–36, 2017, doi: 10.1016/j.jelekin.2016.11.004."},{"n":68,"text":"J. W. Youdas et al., \"Surface electromyographic activation patterns and elbow joint motion during a pull-up, chin-up, or perfect-pullup rotational exercise,\" J. Strength Cond. Res., vol. 24, no. 12, pp. 3404–3414, 2010, doi: 10.1519/JSC.0b013e3181f1598c."}]}' WHERE TenBaiTap = N'Pull-up';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261215120000_ExerciseMuscleResearch'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"bicepsCurl","equipment":"2 tạ đơn","primary":["bicepsBrachii"],"secondary":["brachialis","brachioradialis"],"setup":[{"text":"Đứng thẳng, khuỷu sát hai bên thân (hoặc ngồi tựa lưng, đầu, vai, mông chạm ghế, bàn chân phẳng trên sàn).","src":[12,11]},{"text":"Nắm tạ lòng bàn tay ngửa ra trước, tay buông sát thân.","src":[11]},{"text":"Kéo bả vai xuống và ra sau.","src":[11]}],"steps":[{"text":"Gập hai khuỷu cùng lúc, đưa tạ lên về phía ngực.","src":[11]},{"text":"Hạ chậm về vị trí ban đầu.","src":[11,12]}],"posture":[{"at":"elbow","text":"Khuỷu ghim sát thân, không đưa ra trước","src":[11,12]},{"at":"spine","text":"Không ưỡn lưng, ngực giữ yên","src":[11,12]},{"at":"wrist","text":"Cổ tay thẳng hàng cẳng tay","src":[11]},{"at":"shoulder","text":"Không nhún vai","src":[11]}],"force":{"text":"Giữ khuỷu sát thân, xoay cổ tay ngửa lên (supinate) khi cuốn tạ, thân không đánh đà.","src":[12]},"breathing":{"text":"Thở ra khi cuốn lên, hít vào khi hạ xuống.","src":[11],"general":false},"phases":[{"name":"Cuốn lên","contract":["bicepsBrachii","brachialis"],"lengthen":[]},{"name":"Hạ xuống","contract":[],"lengthen":["bicepsBrachii","brachialis"]}],"mistakes":[{"error":"Đánh đà bằng lưng","fix":"Giữ ngực yên, giảm tạ","src":[12]},{"error":"Khuỷu trôi ra trước","fix":"Ghim khuỷu sát thân","src":[11]}],"notes":[{"text":"Cơ cánh tay quay (brachioradialis) phụ gập khuỷu; hoạt động của nó không khác nhiều giữa cầm ngửa và cầm dọc, tăng rõ khi cầm úp.","src":[66]}],"muscles":[{"name":"Cơ nhị đầu cánh tay","latin":"biceps brachii","group":"biceps","origin":"Mỏm quạ và củ trên ổ chảo xương bả vai","insertion":"Lồi củ xương quay và cân cơ nhị đầu","action":"Gập khuỷu, ngửa cẳng tay, phụ gập vai","src":[1,18],"key":"bicepsBrachii"},{"name":"Cơ cánh tay","latin":"brachialis","group":"biceps","origin":"Mặt trước đầu dưới xương cánh tay","insertion":"Mỏm vẹt và lồi củ xương trụ","action":"Gập khuỷu, tăng lực khi gập","src":[1,20],"key":"brachialis"},{"name":"Cơ cánh tay quay","latin":"brachioradialis","group":"biceps","origin":"Gờ trên lồi cầu ngoài xương cánh tay","insertion":"Mỏm trâm xương quay","action":"Gập khuỷu, mạnh nhất khi cẳng tay ở tư thế trung tính","src":[1],"key":"brachioradialis"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":11,"text":"American Council on Exercise, \"Seated Biceps Curl,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/44/seated-biceps-curl/"},{"n":12,"text":"American Council on Exercise, \"Bicep Curl,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/70/bicep-curl/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":18,"text":"\"Biceps,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Biceps"},{"n":20,"text":"\"Brachialis muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Brachialis_muscle"},{"n":66,"text":"T. Kleiber, L. Kunz, and C. Disselhorst-Klug, \"Muscular coordination of biceps brachii and brachioradialis in elbow flexion with respect to hand position,\" Front. Physiol., vol. 6, art. no. 215, 2015, doi: 10.3389/fphys.2015.00215."}]}' WHERE TenBaiTap = N'Dumbbell Biceps Curl';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261215120000_ExerciseMuscleResearch'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"barbellBenchPress","equipment":"Ghế phẳng, thanh đòn, giá đỡ","primary":["pectoralisMajor"],"secondary":["deltoid","tricepsBrachii"],"setup":[{"text":"Nằm ngửa trên ghế phẳng, nắm thanh đòn rộng hơn vai một chút.","src":[41]},{"text":"Đạp hai bàn chân xuống sàn và ép hông vào ghế khi nhấc thanh khỏi giá.","src":[41]}],"steps":[{"text":"Hạ thanh xuống ngực, để khuỷu mở sang hai bên.","src":[41]},{"text":"Dừng khi khuỷu xuống thấp hơn mặt ghế một chút.","src":[41]},{"text":"Đạp chân xuống sàn và đẩy thanh về vị trí đầu.","src":[41]}],"posture":[{"at":"hip","text":"Hông áp vào ghế suốt động tác","src":[41]},{"at":"heel","text":"Bàn chân đạp chắc xuống sàn","src":[41]},{"at":"elbow","text":"Khuỷu mở sang hai bên khi hạ","src":[41]}],"force":{"text":"Đạp chân xuống sàn khi đẩy thanh lên.","src":[41]},"breathing":{"text":"Hít vào khi hạ thanh, thở ra khi đẩy lên. Không nín thở.","src":[2,13],"general":true},"phases":[{"name":"Hạ thanh","contract":[],"lengthen":["pectoralisMajor","deltoid","tricepsBrachii"]},{"name":"Đẩy lên","contract":["pectoralisMajor","deltoid","tricepsBrachii"],"lengthen":[]}],"mistakes":[{"error":"Hông nhấc khỏi ghế","fix":"Ép hông vào ghế, đạp chân xuống sàn","src":[41]},{"error":"Hạ quá sâu","fix":"Dừng khi khuỷu vừa thấp hơn mặt ghế","src":[41]}],"notes":[{"text":"ACE chỉ ghi vùng cơ; tên các cơ tham gia được suy từ chức năng cơ.","src":[1]},{"text":"Khi nâng nặng nên có người hỗ trợ đứng sau đầu.","src":[36]},{"text":"Ngực là cơ chính; delt trước và tam đầu là cơ phụ vì mức hoạt động EMG thấp hơn ngực. Đặt tay hẹp hoặc khép khuỷu sát thân thì tam đầu làm nhiều hơn.","src":[63,64]}],"muscles":[{"name":"Cơ ngực lớn","latin":"pectoralis major","group":"chest","origin":"Xương đòn, xương ức, sụn sườn 1–6 (hoặc 1–7), cân cơ chéo bụng ngoài","insertion":"Mép ngoài rãnh gian củ xương cánh tay","action":"Đưa cánh tay ra trước, khép hai khuỷu lại gần nhau","src":[1,15],"key":"pectoralisMajor"},{"name":"Cơ delta","latin":"deltoid","group":"shoulders","origin":"1/3 ngoài xương đòn, mỏm cùng vai, gai vai","insertion":"Lồi củ delta xương cánh tay","action":"Nâng (dạng) cánh tay; phần trước gập vai, phần sau duỗi vai","src":[1,16],"key":"deltoid"},{"name":"Cơ tam đầu cánh tay","latin":"triceps brachii","group":"triceps","origin":"Củ dưới ổ chảo xương bả vai, mặt sau thân xương cánh tay","insertion":"Mỏm khuỷu xương trụ","action":"Duỗi khuỷu","src":[1,19],"key":"tricepsBrachii"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":2,"text":"American Council on Exercise, \"Bodyweight Squat,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/135/bodyweight-squat/"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":15,"text":"\"Pectoralis major,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Pectoralis_major"},{"n":16,"text":"\"Deltoid muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Deltoid_muscle"},{"n":19,"text":"\"Triceps,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Triceps"},{"n":36,"text":"American Council on Exercise, \"Incline Chest Press,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/25/incline-chest-press/"},{"n":41,"text":"American Council on Exercise, \"Chest Press,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/5/chest-press/"},{"n":63,"text":"Y. A. C. Campos et al., \"Different shoulder exercises affect the activation of deltoid portions in resistance-trained individuals,\" J. Hum. Kinet., vol. 75, pp. 5–14, 2020, doi: 10.2478/hukin-2020-0033."},{"n":64,"text":"S. Alizadeh, M. Rayner, M. M. I. Mahmoud, and D. G. Behm, \"Push-ups vs. bench press differences in repetitions and muscle activation between sexes,\" J. Sports Sci. Med., vol. 19, no. 2, pp. 289–297, 2020."}]}' WHERE TenBaiTap = N'Barbell Bench Press';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261215120000_ExerciseMuscleResearch'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"inclinePress","equipment":"Ghế dốc 30–45°, 2 tạ đơn","primary":["pectoralisMajor"],"secondary":["deltoid","tricepsBrachii"],"setup":[{"text":"Ngồi tựa ghế dốc 45–60 độ, bàn chân đặt phẳng trên sàn, cột sống trung tính.","src":[36]},{"text":"Kéo bả vai xuống và ra sau, áp chắc vào ghế.","src":[36]},{"text":"Đẩy hai tạ lên trên ngang mắt hoặc cao hơn một chút, khuỷu duỗi hết, cổ tay thẳng.","src":[36]}],"steps":[{"text":"Hít vào, hạ tạ chậm về phía ngực trên, hơi chếch về nách, khuỷu nằm dưới cổ tay.","src":[36]},{"text":"Chạm nhẹ tạ vào ngực, không nảy.","src":[36]},{"text":"Thở ra, đẩy tạ lên tới khi khuỷu duỗi hết, giữ nguyên các điểm tựa và cổ tay thẳng.","src":[36]}],"posture":[{"at":"spine","text":"Không ưỡn thắt lưng","src":[36]},{"at":"shoulder","text":"Bả vai áp chắc vào ghế","src":[36]},{"at":"wrist","text":"Cổ tay thẳng","src":[36]},{"at":"elbow","text":"Khuỷu luôn nằm dưới cổ tay","src":[36]}],"force":{"text":"Khuỷu khép sát thân thì tam đầu làm nhiều hơn; khuỷu mở thì ngực làm nhiều hơn.","src":[36]},"breathing":{"text":"Hít vào khi hạ tạ, thở ra khi đẩy lên.","src":[36],"general":false},"phases":[{"name":"Hạ tạ","contract":[],"lengthen":["pectoralisMajor","deltoid"]},{"name":"Đẩy lên","contract":["pectoralisMajor","deltoid","tricepsBrachii"],"lengthen":[]}],"mistakes":[{"error":"Nảy tạ trên ngực","fix":"Chạm nhẹ rồi đẩy lên","src":[36]},{"error":"Ưỡn lưng khỏi ghế","fix":"Giữ cột sống trung tính, bả vai áp ghế","src":[36]}],"notes":[{"text":"ACE chỉ ghi vùng cơ; tên các cơ tham gia được suy từ chức năng cơ.","src":[1]},{"text":"Hết hiệp, báo người hỗ trợ và giữ chắc tạ tới khi họ đỡ lấy.","src":[36]},{"text":"Ngực là cơ chính; delt trước và tam đầu là cơ phụ vì mức hoạt động EMG thấp hơn ngực. Đặt tay hẹp hoặc khép khuỷu sát thân thì tam đầu làm nhiều hơn.","src":[63,64]}],"muscles":[{"name":"Cơ ngực lớn","latin":"pectoralis major","group":"chest","origin":"Xương đòn, xương ức, sụn sườn 1–6 (hoặc 1–7), cân cơ chéo bụng ngoài","insertion":"Mép ngoài rãnh gian củ xương cánh tay","action":"Đưa cánh tay ra trước, khép hai khuỷu lại gần nhau","src":[1,15],"key":"pectoralisMajor"},{"name":"Cơ delta","latin":"deltoid","group":"shoulders","origin":"1/3 ngoài xương đòn, mỏm cùng vai, gai vai","insertion":"Lồi củ delta xương cánh tay","action":"Nâng (dạng) cánh tay; phần trước gập vai, phần sau duỗi vai","src":[1,16],"key":"deltoid"},{"name":"Cơ tam đầu cánh tay","latin":"triceps brachii","group":"triceps","origin":"Củ dưới ổ chảo xương bả vai, mặt sau thân xương cánh tay","insertion":"Mỏm khuỷu xương trụ","action":"Duỗi khuỷu","src":[1,19],"key":"tricepsBrachii"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":15,"text":"\"Pectoralis major,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Pectoralis_major"},{"n":16,"text":"\"Deltoid muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Deltoid_muscle"},{"n":19,"text":"\"Triceps,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Triceps"},{"n":36,"text":"American Council on Exercise, \"Incline Chest Press,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/25/incline-chest-press/"},{"n":63,"text":"Y. A. C. Campos et al., \"Different shoulder exercises affect the activation of deltoid portions in resistance-trained individuals,\" J. Hum. Kinet., vol. 75, pp. 5–14, 2020, doi: 10.2478/hukin-2020-0033."},{"n":64,"text":"S. Alizadeh, M. Rayner, M. M. I. Mahmoud, and D. G. Behm, \"Push-ups vs. bench press differences in repetitions and muscle activation between sexes,\" J. Sports Sci. Med., vol. 19, no. 2, pp. 289–297, 2020."}]}' WHERE TenBaiTap = N'Incline Dumbbell Press';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261215120000_ExerciseMuscleResearch'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"latPulldown","equipment":"Máy kéo xô (cáp)","primary":["latissimusDorsi"],"secondary":["bicepsBrachii","brachialis","rhomboidMajor","trapezius","brachioradialis"],"setup":[{"text":"Ngồi vào máy, chỉnh đệm đùi ôm chặt đùi.","src":[28]},{"text":"Gồng bụng, nắm thanh, kéo bả vai xuống và ra sau.","src":[28]},{"text":"Ngả người ra sau không quá khoảng 30 độ, đầu thẳng hàng cột sống.","src":[28]}],"steps":[{"text":"Thở ra, kéo thanh về phía ngực trên hoặc giữa ngực, khuỷu đi xuống phía sàn; không ngả thêm.","src":[28]},{"text":"Dừng khi khuỷu thôi đi xuống và bắt đầu lùi ra sau; kéo tiếp sẽ gây thêm áp lực lên khớp vai.","src":[28]},{"text":"Dừng một nhịp rồi thả thanh lên chậm tới khi khuỷu duỗi hết, để bả vai nâng lên nhẹ.","src":[28]}],"posture":[{"at":"spine","text":"Ngả sau tối đa khoảng 30 độ, không ngả thêm khi kéo","src":[28]},{"at":"shoulder","text":"Kéo bả vai xuống trước khi gập khuỷu","src":[28]},{"at":"head","text":"Đầu thẳng hàng cột sống","src":[28]},{"at":"elbow","text":"Khuỷu đi thẳng xuống sàn","src":[28]}],"force":{"text":"Hạ bả vai xuống rồi kéo khuỷu hướng xuống hông, thanh kéo về trước ngực trên, không giật bằng lưng.","src":[28]},"breathing":{"text":"Thở ra khi kéo xuống, hít vào khi thả lên.","src":[28,2],"general":false},"phases":[{"name":"Kéo xuống","contract":["latissimusDorsi","bicepsBrachii","rhomboidMajor"],"lengthen":[]},{"name":"Thả lên","contract":[],"lengthen":["latissimusDorsi","bicepsBrachii","rhomboidMajor"]}],"mistakes":[{"error":"Ngả người ra sau để kéo","fix":"Giữ góc ngả cố định, giảm tạ","src":[28]},{"error":"Kéo thanh quá thấp","fix":"Dừng khi khuỷu bắt đầu lùi ra sau","src":[28]}],"notes":[{"text":"ACE chỉ ghi vùng cơ; tên các cơ tham gia được suy từ chức năng cơ.","src":[1]},{"text":"Cơ cánh tay quay (brachioradialis, mặt trên cẳng tay) cùng nhị đầu và cơ cánh tay trước tham gia gập khuỷu khi kéo; cơ nắm ở cẳng tay chỉ giữ tay cầm nên không tô.","src":[66,67]}],"muscles":[{"name":"Cơ lưng rộng (lưng xô)","latin":"latissimus dorsi","group":"back","origin":"Gai đốt sống ngực T7–T12, các đốt dưới, xương sườn 9–12, mào chậu","insertion":"Đáy rãnh gian củ xương cánh tay","action":"Kéo khuỷu ra sau và xuống, khép cánh tay vào thân","src":[1,17],"key":"latissimusDorsi"},{"name":"Cơ nhị đầu cánh tay","latin":"biceps brachii","group":"biceps","origin":"Mỏm quạ và củ trên ổ chảo xương bả vai","insertion":"Lồi củ xương quay và cân cơ nhị đầu","action":"Gập khuỷu, ngửa cẳng tay, phụ gập vai","src":[1,18],"key":"bicepsBrachii"},{"name":"Cơ cánh tay","latin":"brachialis","group":"biceps","origin":"Mặt trước đầu dưới xương cánh tay","insertion":"Mỏm vẹt và lồi củ xương trụ","action":"Gập khuỷu, tăng lực khi gập","src":[1,20],"key":"brachialis"},{"name":"Cơ trám lớn","latin":"rhomboid major","group":"back","origin":"Gai đốt sống T2–T5","insertion":"Bờ trong xương bả vai","action":"Kéo bả vai vào trong, giữ vững bả vai","src":[1],"key":"rhomboidMajor"},{"name":"Cơ thang","latin":"trapezius","group":"back","origin":"Xương chẩm, cột sống cổ – ngực","insertion":"1/3 ngoài xương đòn, mỏm cùng vai, gai vai","action":"Nhún vai, kéo hai bả vai lại gần nhau, hạ bả vai","src":[1],"key":"trapezius"},{"name":"Cơ cánh tay quay","latin":"brachioradialis","group":"biceps","origin":"Gờ trên lồi cầu ngoài xương cánh tay","insertion":"Mỏm trâm xương quay","action":"Gập khuỷu, mạnh nhất khi cẳng tay ở tư thế trung tính","src":[1],"key":"brachioradialis"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":2,"text":"American Council on Exercise, \"Bodyweight Squat,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/135/bodyweight-squat/"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":17,"text":"\"Latissimus dorsi muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Latissimus_dorsi_muscle"},{"n":18,"text":"\"Biceps,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Biceps"},{"n":20,"text":"\"Brachialis muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Brachialis_muscle"},{"n":28,"text":"American Council on Exercise, \"Seated Lat Pulldown,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/158/seated-lat-pulldown/"},{"n":66,"text":"T. Kleiber, L. Kunz, and C. Disselhorst-Klug, \"Muscular coordination of biceps brachii and brachioradialis in elbow flexion with respect to hand position,\" Front. Physiol., vol. 6, art. no. 215, 2015, doi: 10.3389/fphys.2015.00215."},{"n":67,"text":"J. A. Dickie, J. A. Faulkner, M. J. Barnes, and S. D. Lark, \"Electromyographic analysis of muscle activation during pull-up variations,\" J. Electromyogr. Kinesiol., vol. 32, pp. 30–36, 2017, doi: 10.1016/j.jelekin.2016.11.004."}]}' WHERE TenBaiTap = N'Lat Pulldown';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261215120000_ExerciseMuscleResearch'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"seatedRow","equipment":"Máy kéo cáp ngồi","primary":["latissimusDorsi","rhomboidMajor","trapezius"],"secondary":["bicepsBrachii","brachialis","brachioradialis"],"setup":[{"text":"Ngồi thẳng, bàn chân đặt chắc, tay cầm ngang tầm vai.","src":[29]},{"text":"Gồng bụng, kéo bả vai xuống và ra sau, cổ tay thẳng.","src":[29]}],"steps":[{"text":"Thở ra, kéo khuỷu về phía sau, sát hai bên thân.","src":[29]},{"text":"Kéo tới khi khuỷu đi qua hai bên thân, dừng một nhịp.","src":[29]},{"text":"Duỗi tay về chậm, thân vẫn thẳng, bả vai không đổ ra trước.","src":[29]}],"posture":[{"at":"spine","text":"Không ngả ra sau, không ưỡn thắt lưng","src":[29]},{"at":"torso","text":"Thân thẳng đứng suốt động tác","src":[29]},{"at":"wrist","text":"Cổ tay thẳng","src":[29]},{"at":"head","text":"Đầu giữ yên","src":[29]}],"force":{"text":"Kéo khuỷu ra sau về phía hông, khép bả vai (retract scapula) ở cuối pha kéo, không ngả người giật tạ.","src":[29]},"breathing":{"text":"Thở ra khi kéo, hít vào khi duỗi tay về.","src":[29,2],"general":false},"phases":[{"name":"Kéo về","contract":["latissimusDorsi","rhomboidMajor","bicepsBrachii"],"lengthen":[]},{"name":"Duỗi tay","contract":[],"lengthen":["latissimusDorsi","rhomboidMajor","bicepsBrachii"]}],"mistakes":[{"error":"Ngả người ra sau để kéo","fix":"Giữ thân thẳng, giảm tạ","src":[29]},{"error":"Bả vai đổ ra trước khi duỗi tay","fix":"Giữ bả vai ở tư thế kéo về sau","src":[29]}],"notes":[{"text":"ACE chỉ ghi vùng cơ; tên các cơ tham gia được suy từ chức năng cơ.","src":[1]},{"text":"Trang ACE hướng dẫn trên máy kéo ngồi có đệm ngực; với tay cầm cáp, cách kéo giống nhau và thân giữ thẳng, không ngả.","src":[29]},{"text":"Cơ cánh tay quay (brachioradialis, mặt trên cẳng tay) cùng nhị đầu và cơ cánh tay trước tham gia gập khuỷu khi kéo; cơ nắm ở cẳng tay chỉ giữ tay cầm nên không tô.","src":[66,67]}],"muscles":[{"name":"Cơ lưng rộng (lưng xô)","latin":"latissimus dorsi","group":"back","origin":"Gai đốt sống ngực T7–T12, các đốt dưới, xương sườn 9–12, mào chậu","insertion":"Đáy rãnh gian củ xương cánh tay","action":"Kéo khuỷu ra sau và xuống, khép cánh tay vào thân","src":[1,17],"key":"latissimusDorsi"},{"name":"Cơ trám lớn","latin":"rhomboid major","group":"back","origin":"Gai đốt sống T2–T5","insertion":"Bờ trong xương bả vai","action":"Kéo bả vai vào trong, giữ vững bả vai","src":[1],"key":"rhomboidMajor"},{"name":"Cơ thang","latin":"trapezius","group":"back","origin":"Xương chẩm, cột sống cổ – ngực","insertion":"1/3 ngoài xương đòn, mỏm cùng vai, gai vai","action":"Nhún vai, kéo hai bả vai lại gần nhau, hạ bả vai","src":[1],"key":"trapezius"},{"name":"Cơ nhị đầu cánh tay","latin":"biceps brachii","group":"biceps","origin":"Mỏm quạ và củ trên ổ chảo xương bả vai","insertion":"Lồi củ xương quay và cân cơ nhị đầu","action":"Gập khuỷu, ngửa cẳng tay, phụ gập vai","src":[1,18],"key":"bicepsBrachii"},{"name":"Cơ cánh tay","latin":"brachialis","group":"biceps","origin":"Mặt trước đầu dưới xương cánh tay","insertion":"Mỏm vẹt và lồi củ xương trụ","action":"Gập khuỷu, tăng lực khi gập","src":[1,20],"key":"brachialis"},{"name":"Cơ cánh tay quay","latin":"brachioradialis","group":"biceps","origin":"Gờ trên lồi cầu ngoài xương cánh tay","insertion":"Mỏm trâm xương quay","action":"Gập khuỷu, mạnh nhất khi cẳng tay ở tư thế trung tính","src":[1],"key":"brachioradialis"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":2,"text":"American Council on Exercise, \"Bodyweight Squat,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/135/bodyweight-squat/"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":17,"text":"\"Latissimus dorsi muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Latissimus_dorsi_muscle"},{"n":18,"text":"\"Biceps,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Biceps"},{"n":20,"text":"\"Brachialis muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Brachialis_muscle"},{"n":29,"text":"American Council on Exercise, \"Seated Row,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/168/seated-row/"},{"n":66,"text":"T. Kleiber, L. Kunz, and C. Disselhorst-Klug, \"Muscular coordination of biceps brachii and brachioradialis in elbow flexion with respect to hand position,\" Front. Physiol., vol. 6, art. no. 215, 2015, doi: 10.3389/fphys.2015.00215."},{"n":67,"text":"J. A. Dickie, J. A. Faulkner, M. J. Barnes, and S. D. Lark, \"Electromyographic analysis of muscle activation during pull-up variations,\" J. Electromyogr. Kinesiol., vol. 32, pp. 30–36, 2017, doi: 10.1016/j.jelekin.2016.11.004."}]}' WHERE TenBaiTap = N'Seated Cable Row';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261215120000_ExerciseMuscleResearch'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"barbellRow","equipment":"Thanh đòn, bánh tạ","primary":["latissimusDorsi","rhomboidMajor","trapezius"],"secondary":["bicepsBrachii","brachialis","erectorSpinae","brachioradialis"],"setup":[{"text":"Đứng hai chân rộng bằng vai, nắm thanh đòn rộng hơn vai một chút, lòng bàn tay hướng về thân.","src":[57]},{"text":"Gập gối nhẹ, đẩy hông ra sau cho thân trên nghiêng khoảng 45 độ, lưng giữ phẳng.","src":[57]}],"steps":[{"text":"Thở ra, kéo thanh đòn về phía bụng dưới hoặc rốn bằng cách dẫn khuỷu tay ra sau và khép hai bả vai.","src":[57]},{"text":"Dừng nửa giây ở đỉnh khi thanh chạm nhẹ vùng bụng, giữ góc nghiêng thân ổn định.","src":[57]},{"text":"Hít vào, hạ thanh chậm có kiểm soát tới khi hai tay duỗi thẳng hoàn toàn.","src":[57]}],"posture":[{"at":"spine","text":"Giữ lưng phẳng và góc nghiêng thân cố định suốt hiệp","src":[57]},{"at":"shoulder","text":"Ép bả vai vào nhau ở đỉnh kéo, không nhún vai lên tai","src":[57]},{"at":"head","text":"Mắt nhìn chếch xuống sàn phía trước, cổ thẳng hàng lưng","src":[57]}],"force":{"text":"Kéo khuỷu tay lùi về phía hông và siết lưng giữa, không giật thân trên lên để ăn gian.","src":[57]},"breathing":{"text":"Thở ra khi kéo thanh lên, hít vào khi hạ thanh xuống.","src":[57,2],"general":false},"phases":[{"name":"Kéo lên","contract":["latissimusDorsi","rhomboidMajor","trapezius","bicepsBrachii"],"lengthen":[]},{"name":"Hạ xuống","contract":["erectorSpinae"],"lengthen":["latissimusDorsi","rhomboidMajor","trapezius"]}],"mistakes":[{"error":"Vung thân trên lên xuống để kéo tạ","fix":"Giảm mức tạ và giữ góc nghiêng thân cố định","src":[57]},{"error":"Kéo thanh lên quá cao sát ngực làm nhún vai","fix":"Hướng thanh về vùng bụng dưới hoặc rốn","src":[57]}],"notes":[{"text":"Nằm trong nhóm bài kích hoạt đồng thời nhiều lớp cơ lưng trên hiệu quả nhất theo nghiên cứu EMG của ACE.","src":[57]},{"text":"Cơ cánh tay quay (brachioradialis, mặt trên cẳng tay) cùng nhị đầu và cơ cánh tay trước tham gia gập khuỷu khi kéo; cơ nắm ở cẳng tay chỉ giữ tay cầm nên không tô.","src":[66,67]}],"muscles":[{"name":"Cơ lưng rộng (lưng xô)","latin":"latissimus dorsi","group":"back","origin":"Gai đốt sống ngực T7–T12, các đốt dưới, xương sườn 9–12, mào chậu","insertion":"Đáy rãnh gian củ xương cánh tay","action":"Kéo khuỷu ra sau và xuống, khép cánh tay vào thân","src":[1,17],"key":"latissimusDorsi"},{"name":"Cơ trám lớn","latin":"rhomboid major","group":"back","origin":"Gai đốt sống T2–T5","insertion":"Bờ trong xương bả vai","action":"Kéo bả vai vào trong, giữ vững bả vai","src":[1],"key":"rhomboidMajor"},{"name":"Cơ thang","latin":"trapezius","group":"back","origin":"Xương chẩm, cột sống cổ – ngực","insertion":"1/3 ngoài xương đòn, mỏm cùng vai, gai vai","action":"Nhún vai, kéo hai bả vai lại gần nhau, hạ bả vai","src":[1],"key":"trapezius"},{"name":"Cơ nhị đầu cánh tay","latin":"biceps brachii","group":"biceps","origin":"Mỏm quạ và củ trên ổ chảo xương bả vai","insertion":"Lồi củ xương quay và cân cơ nhị đầu","action":"Gập khuỷu, ngửa cẳng tay, phụ gập vai","src":[1,18],"key":"bicepsBrachii"},{"name":"Cơ cánh tay","latin":"brachialis","group":"biceps","origin":"Mặt trước đầu dưới xương cánh tay","insertion":"Mỏm vẹt và lồi củ xương trụ","action":"Gập khuỷu, tăng lực khi gập","src":[1,20],"key":"brachialis"},{"name":"Cơ dựng sống","latin":"erector spinae","group":"back","origin":"Gai đốt sống T9–T12, dốc trong mào chậu mặt sau","insertion":"Gai đốt sống T1–T2 và các đốt sống cổ","action":"Duỗi cột sống, kiểm soát gập và xoay, giữ đường cong thắt lưng","src":[1,21],"key":"erectorSpinae"},{"name":"Cơ cánh tay quay","latin":"brachioradialis","group":"biceps","origin":"Gờ trên lồi cầu ngoài xương cánh tay","insertion":"Mỏm trâm xương quay","action":"Gập khuỷu, mạnh nhất khi cẳng tay ở tư thế trung tính","src":[1],"key":"brachioradialis"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":2,"text":"American Council on Exercise, \"Bodyweight Squat,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/135/bodyweight-squat/"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":17,"text":"\"Latissimus dorsi muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Latissimus_dorsi_muscle"},{"n":18,"text":"\"Biceps,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Biceps"},{"n":20,"text":"\"Brachialis muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Brachialis_muscle"},{"n":21,"text":"\"Erector spinae muscles,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Erector_spinae_muscles"},{"n":57,"text":"American Council on Exercise, \"Bent-Over Row,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/"},{"n":66,"text":"T. Kleiber, L. Kunz, and C. Disselhorst-Klug, \"Muscular coordination of biceps brachii and brachioradialis in elbow flexion with respect to hand position,\" Front. Physiol., vol. 6, art. no. 215, 2015, doi: 10.3389/fphys.2015.00215."},{"n":67,"text":"J. A. Dickie, J. A. Faulkner, M. J. Barnes, and S. D. Lark, \"Electromyographic analysis of muscle activation during pull-up variations,\" J. Electromyogr. Kinesiol., vol. 32, pp. 30–36, 2017, doi: 10.1016/j.jelekin.2016.11.004."}]}' WHERE TenBaiTap = N'Barbell Row';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261215120000_ExerciseMuscleResearch'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"facePull","equipment":"Máy kéo cáp, dây thừng","primary":["deltoid","rhomboidMajor","trapezius"],"secondary":["bicepsBrachii","brachialis","brachioradialis"],"setup":[{"text":"Đặt ròng rọc ngang mặt hoặc ngang ngực trên, gắn dây thừng.","src":[59]},{"text":"Nắm hai đầu dây với ngón cái hướng về phía mặt, lùi lại cho dây căng, đứng vững hơi gồng bụng.","src":[59]}],"steps":[{"text":"Thở ra, kéo hai đầu dây về hai bên tai đồng thời tách rộng dây sang hai bên.","src":[59]},{"text":"Xoay ngoài khớp vai ở cuối biên độ sao cho nắm tay nằm ngang hoặc hơi cao hơn khuỷu tay, siết lưng trên 1 nhịp.","src":[59]},{"text":"Hít vào, thả tay về trước chậm có kiểm soát tới khi tay duỗi thẳng.","src":[59]}],"posture":[{"at":"shoulder","text":"Kéo khuỷu tay cao ngang vai và xoay ngoài cổ tay ở cuối nhịp","src":[59]},{"at":"spine","text":"Giữ thân đứng thẳng, không ưỡn thắt lưng khi kéo","src":[59]},{"at":"head","text":"Giữ đầu ổn định, không rướn cổ về phía dây cáp","src":[59]}],"force":{"text":"Kéo bằng cơ vai sau và lưng trên, tách rộng hai đầu dây sang hai bên tai thay vì kéo bằng tay trước.","src":[59]},"breathing":{"text":"Thở ra khi kéo dây về phía mặt, hít vào khi thả tay ra.","src":[59,2],"general":false},"phases":[{"name":"Kéo về mặt","contract":["deltoid","rhomboidMajor","trapezius","bicepsBrachii"],"lengthen":[]},{"name":"Thả về trước","contract":[],"lengthen":["deltoid","rhomboidMajor","trapezius"]}],"mistakes":[{"error":"Dùng tạ quá nặng rồi ngả cả người ra sau để kéo","fix":"Chọn tạ nhẹ vừa sức, giữ thân đứng vững","src":[59]},{"error":"Khuỷu tay rớt thấp hơn vai làm mất xoay ngoài","fix":"Nâng khuỷu ngang vai và tách rộng dây ở cuối nhịp","src":[59]}],"notes":[{"text":"Giúp cân bằng sức mạnh vai sau và hỗ trợ ổn định khớp vai khi tập nhiều bài đẩy.","src":[59]},{"text":"Cơ cánh tay quay (brachioradialis, mặt trên cẳng tay) cùng nhị đầu và cơ cánh tay trước tham gia gập khuỷu khi kéo; cơ nắm ở cẳng tay chỉ giữ tay cầm nên không tô.","src":[66]}],"muscles":[{"name":"Cơ delta","latin":"deltoid","group":"shoulders","origin":"1/3 ngoài xương đòn, mỏm cùng vai, gai vai","insertion":"Lồi củ delta xương cánh tay","action":"Nâng (dạng) cánh tay; phần trước gập vai, phần sau duỗi vai","src":[1,16],"key":"deltoid"},{"name":"Cơ trám lớn","latin":"rhomboid major","group":"back","origin":"Gai đốt sống T2–T5","insertion":"Bờ trong xương bả vai","action":"Kéo bả vai vào trong, giữ vững bả vai","src":[1],"key":"rhomboidMajor"},{"name":"Cơ thang","latin":"trapezius","group":"back","origin":"Xương chẩm, cột sống cổ – ngực","insertion":"1/3 ngoài xương đòn, mỏm cùng vai, gai vai","action":"Nhún vai, kéo hai bả vai lại gần nhau, hạ bả vai","src":[1],"key":"trapezius"},{"name":"Cơ nhị đầu cánh tay","latin":"biceps brachii","group":"biceps","origin":"Mỏm quạ và củ trên ổ chảo xương bả vai","insertion":"Lồi củ xương quay và cân cơ nhị đầu","action":"Gập khuỷu, ngửa cẳng tay, phụ gập vai","src":[1,18],"key":"bicepsBrachii"},{"name":"Cơ cánh tay","latin":"brachialis","group":"biceps","origin":"Mặt trước đầu dưới xương cánh tay","insertion":"Mỏm vẹt và lồi củ xương trụ","action":"Gập khuỷu, tăng lực khi gập","src":[1,20],"key":"brachialis"},{"name":"Cơ cánh tay quay","latin":"brachioradialis","group":"biceps","origin":"Gờ trên lồi cầu ngoài xương cánh tay","insertion":"Mỏm trâm xương quay","action":"Gập khuỷu, mạnh nhất khi cẳng tay ở tư thế trung tính","src":[1],"key":"brachioradialis"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":2,"text":"American Council on Exercise, \"Bodyweight Squat,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/135/bodyweight-squat/"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":16,"text":"\"Deltoid muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Deltoid_muscle"},{"n":18,"text":"\"Biceps,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Biceps"},{"n":20,"text":"\"Brachialis muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Brachialis_muscle"},{"n":59,"text":"American Council on Exercise & StrengthLog, \"Face Pull (Rear Deltoid and Scapular Retraction),\" ACE / StrengthLog Exercise Guides."},{"n":66,"text":"T. Kleiber, L. Kunz, and C. Disselhorst-Klug, \"Muscular coordination of biceps brachii and brachioradialis in elbow flexion with respect to hand position,\" Front. Physiol., vol. 6, art. no. 215, 2015, doi: 10.3389/fphys.2015.00215."}]}' WHERE TenBaiTap = N'Face Pull';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261215120000_ExerciseMuscleResearch'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"lunge","equipment":"Không cần dụng cụ","primary":["gluteusMaximus","quadriceps","hamstrings"],"secondary":["gluteusMedius","obliques","transversusAbdominis"],"setup":[{"text":"Đứng hai chân sát nhau.","src":[3]},{"text":"Kéo bả vai xuống và ra sau nhưng không ưỡn thắt lưng; gồng bụng giữ cột sống cứng.","src":[3]}],"steps":[{"text":"Nhấc một chân lên, đứng thăng bằng trên chân kia một nhịp.","src":[3]},{"text":"Bước chân ra trước, gót chạm sàn trước, rồi dồn trọng lượng sang chân trước.","src":[3]},{"text":"Hạ hông thẳng xuống sàn, không đẩy hông về trước. Hạ tới độ sâu thoải mái hoặc tới khi đùi trước song song với sàn; thân có thể hơi gập ở hông nhưng lưng vẫn phẳng.","src":[3]},{"text":"Đạp mạnh chân trước để trở về tư thế đứng.","src":[3]}],"posture":[{"at":"torso","text":"Thân không nghiêng hay lắc sang bên","src":[3]},{"at":"heel","text":"Chân đứng yên tại chỗ","src":[3]},{"at":"spine","text":"Lưng phẳng","src":[3]}],"force":{"text":"Đạp chân trước để về, lực từ tứ đầu đùi và cơ mông.","src":[3]},"breathing":{"text":"Hít vào khi hạ xuống, thở ra khi đạp về.","src":[2],"general":true},"phases":[{"name":"Hạ xuống","contract":[],"lengthen":["gluteusMaximus","quadriceps"]},{"name":"Đạp về","contract":["gluteusMaximus","quadriceps"],"lengthen":[]}],"mistakes":[{"error":"Đẩy hông về trước làm gối vượt xa","fix":"Nghĩ tới việc hạ hông thẳng xuống","src":[3]},{"error":"Lắc người sang bên","fix":"Tập đứng một chân cho vững trước","src":[3]}],"notes":[],"muscles":[{"name":"Cơ mông lớn","latin":"gluteus maximus","group":"glutes","origin":"Mặt sau xương chậu, xương cùng, xương cụt","insertion":"Lồi củ mông xương đùi và dải chậu chày","action":"Duỗi hông, đưa đùi ra sau","src":[1,22],"key":"gluteusMaximus"},{"name":"Cơ tứ đầu đùi","latin":"quadriceps femoris","group":"quads","origin":"Thẳng đùi: gai chậu trước dưới, bờ trên ổ cối. Rộng ngoài: mấu chuyển lớn, đường gian mấu, đường ráp. Rộng trong: đường ráp, đường gian mấu. Rộng giữa: đầu trên thân xương đùi","insertion":"Gân chung bám xương bánh chè, tiếp bằng dây chằng bánh chè xuống lồi củ xương chày","action":"Duỗi gối; phần thẳng đùi phụ gập hông","src":[1],"key":"quadriceps"},{"name":"Nhóm cơ đùi sau","latin":"biceps femoris, semitendinosus, semimembranosus","group":"hamstrings","origin":"Ụ ngồi; nhị đầu đùi có thêm đầu ở đường ráp và đầu dưới xương đùi","insertion":"Nhị đầu đùi: chỏm xương mác. Bán gân: mặt trong đầu trên xương chày. Bán màng: lồi cầu trong xương chày","action":"Gập gối, duỗi hông","src":[1,24,25,26],"key":"hamstrings"},{"name":"Cơ mông nhỡ","latin":"gluteus medius","group":"glutes","origin":"Mặt ngoài xương chậu","insertion":"Mấu chuyển lớn xương đùi","action":"Dạng đùi (đưa đùi sang bên)","src":[1,23],"key":"gluteusMedius"},{"name":"Cơ chéo bụng ngoài và trong","latin":"obliquus externus / internus","group":"abs","origin":"Xương sườn 5–12, xương chậu","insertion":"Xương sườn 7–10, đường trắng, xương chậu","action":"Xoay thân, nghiêng thân sang bên","src":[1],"key":"obliques"},{"name":"Cơ ngang bụng","latin":"transversus abdominis","group":"abs","origin":"Xương chậu, sụn sườn 5–10","insertion":"Xương ức, đường trắng giữa bụng, xương mu","action":"Ép ổ bụng, giữ thân cứng","src":[1],"key":"transversusAbdominis"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":2,"text":"American Council on Exercise, \"Bodyweight Squat,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/135/bodyweight-squat/"},{"n":3,"text":"American Council on Exercise, \"Forward Lunge,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/94/forward-lunge/"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":22,"text":"\"Gluteus maximus,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Gluteus_maximus"},{"n":23,"text":"\"Gluteus medius,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Gluteus_medius"},{"n":24,"text":"\"Biceps femoris muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Biceps_femoris_muscle"},{"n":25,"text":"\"Semitendinosus muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Semitendinosus_muscle"},{"n":26,"text":"\"Semimembranosus muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Semimembranosus_muscle"}]}' WHERE TenBaiTap = N'Lunge';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261215120000_ExerciseMuscleResearch'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"romanianDeadlift","equipment":"Tạ đơn hoặc thanh đòn","primary":["gluteusMaximus","hamstrings"],"secondary":["erectorSpinae","adductorMagnus"],"setup":[{"text":"Cầm tạ bằng hai tay, tạ đặt trước đùi.","src":[9]},{"text":"Gối hơi chùng, lưng thẳng.","src":[9]}],"steps":[{"text":"Đẩy hông ra sau, hạ tạ dọc theo chân xuống phía sàn tới khi thấy căng dọc mặt sau đùi.","src":[9]},{"text":"Đạp gót xuống sàn, kéo gối về sau để đứng thẳng lên, tạ vẫn sát người.","src":[9]}],"posture":[{"at":"spine","text":"Lưng thẳng suốt động tác","src":[9]},{"at":"knee","text":"Gối giữ độ chùng cố định","src":[9]},{"at":"shin","text":"Tạ đi sát chân","src":[9]}],"force":{"text":"Thực hiện hip hinge (đẩy hông ra sau, giữ gối chùng cố định 15–20°), rồi siết mông và đùi sau để kéo hông về trước.","src":[9]},"breathing":{"text":"Hít vào khi hạ, thở ra khi đứng lên. Không nín thở.","src":[2,13],"general":true},"phases":[{"name":"Hạ tạ","contract":[],"lengthen":["gluteusMaximus","hamstrings"]},{"name":"Đứng lên","contract":["gluteusMaximus","hamstrings"],"lengthen":[]}],"mistakes":[{"error":"Cong lưng khi hạ","fix":"Chỉ hạ tới khi thấy căng sau đùi","src":[9]},{"error":"Tạ rời xa chân","fix":"Giữ tạ sát đùi và ống chân","src":[9]}],"notes":[{"text":"Trang ACE hướng dẫn với thanh đòn; với tạ đơn cách thực hiện giống nhau, tạ đi sát chân.","src":[9]}],"muscles":[{"name":"Cơ mông lớn","latin":"gluteus maximus","group":"glutes","origin":"Mặt sau xương chậu, xương cùng, xương cụt","insertion":"Lồi củ mông xương đùi và dải chậu chày","action":"Duỗi hông, đưa đùi ra sau","src":[1,22],"key":"gluteusMaximus"},{"name":"Nhóm cơ đùi sau","latin":"biceps femoris, semitendinosus, semimembranosus","group":"hamstrings","origin":"Ụ ngồi; nhị đầu đùi có thêm đầu ở đường ráp và đầu dưới xương đùi","insertion":"Nhị đầu đùi: chỏm xương mác. Bán gân: mặt trong đầu trên xương chày. Bán màng: lồi cầu trong xương chày","action":"Gập gối, duỗi hông","src":[1,24,25,26],"key":"hamstrings"},{"name":"Cơ dựng sống","latin":"erector spinae","group":"back","origin":"Gai đốt sống T9–T12, dốc trong mào chậu mặt sau","insertion":"Gai đốt sống T1–T2 và các đốt sống cổ","action":"Duỗi cột sống, kiểm soát gập và xoay, giữ đường cong thắt lưng","src":[1,21],"key":"erectorSpinae"},{"name":"Cơ khép lớn","latin":"adductor magnus","group":"hamstrings","origin":"Ngành ngồi, ngành mu, ụ ngồi","insertion":"Đường ráp và củ cơ khép xương đùi","action":"Khép đùi, phụ duỗi hông","src":[1,27],"key":"adductorMagnus"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":2,"text":"American Council on Exercise, \"Bodyweight Squat,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/135/bodyweight-squat/"},{"n":9,"text":"American Council on Exercise, \"Romanian Deadlift,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/317/romanian-deadlift/"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":21,"text":"\"Erector spinae muscles,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Erector_spinae_muscles"},{"n":22,"text":"\"Gluteus maximus,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Gluteus_maximus"},{"n":24,"text":"\"Biceps femoris muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Biceps_femoris_muscle"},{"n":25,"text":"\"Semitendinosus muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Semitendinosus_muscle"},{"n":26,"text":"\"Semimembranosus muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Semimembranosus_muscle"},{"n":27,"text":"\"Adductor magnus muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Adductor_magnus_muscle"}]}' WHERE TenBaiTap = N'Romanian Deadlift';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261215120000_ExerciseMuscleResearch'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"legPress","equipment":"Máy đạp chân","primary":["quadriceps","gluteusMaximus"],"secondary":["hamstrings"],"setup":[{"text":"Lưng và xương cùng áp phẳng vào tựa.","src":[30]},{"text":"Đặt bàn chân lên bàn đạp, mũi chân hướng thẳng, gối gập khoảng 90 độ, gót phẳng.","src":[30]},{"text":"Nắm nhẹ tay cầm, gồng bụng, giữ thắt lưng yên.","src":[30]}],"steps":[{"text":"Thở ra, đẩy bàn đạp ra xa bằng cơ mông, đùi trước và đùi sau, gót vẫn áp bàn đạp.","src":[30]},{"text":"Duỗi hông và gối tới tư thế duỗi thả lỏng, không khóa cứng gối.","src":[30]},{"text":"Dừng một nhịp rồi gập hông và gối về chậm, có kiểm soát.","src":[30]}],"posture":[{"at":"knee","text":"Không khóa cứng gối khi duỗi","src":[30]},{"at":"heel","text":"Gót luôn áp bàn đạp","src":[30]},{"at":"hip","text":"Mông không nhấc khỏi đệm","src":[30]},{"at":"spine","text":"Thắt lưng không cong","src":[30]}],"force":{"text":"Đạp qua cả bàn chân, gót không rời bàn đạp.","src":[30]},"breathing":{"text":"Thở ra khi đẩy, hít vào khi hạ về.","src":[30,2],"general":false},"phases":[{"name":"Đẩy ra","contract":["quadriceps","gluteusMaximus"],"lengthen":[]},{"name":"Hạ về","contract":[],"lengthen":["quadriceps","gluteusMaximus"]}],"mistakes":[{"error":"Khóa cứng gối","fix":"Dừng ở tư thế duỗi thả lỏng","src":[30]},{"error":"Đùi ép sát vào ngực khi hạ","fix":"Dừng khi gối khoảng 90 độ","src":[30]},{"error":"Mông nhấc khỏi đệm","fix":"Giảm tạ, giữ lưng áp tựa","src":[30]}],"notes":[{"text":"ACE chỉ ghi vùng cơ; tên các cơ tham gia được suy từ chức năng cơ.","src":[1]}],"muscles":[{"name":"Cơ tứ đầu đùi","latin":"quadriceps femoris","group":"quads","origin":"Thẳng đùi: gai chậu trước dưới, bờ trên ổ cối. Rộng ngoài: mấu chuyển lớn, đường gian mấu, đường ráp. Rộng trong: đường ráp, đường gian mấu. Rộng giữa: đầu trên thân xương đùi","insertion":"Gân chung bám xương bánh chè, tiếp bằng dây chằng bánh chè xuống lồi củ xương chày","action":"Duỗi gối; phần thẳng đùi phụ gập hông","src":[1],"key":"quadriceps"},{"name":"Cơ mông lớn","latin":"gluteus maximus","group":"glutes","origin":"Mặt sau xương chậu, xương cùng, xương cụt","insertion":"Lồi củ mông xương đùi và dải chậu chày","action":"Duỗi hông, đưa đùi ra sau","src":[1,22],"key":"gluteusMaximus"},{"name":"Nhóm cơ đùi sau","latin":"biceps femoris, semitendinosus, semimembranosus","group":"hamstrings","origin":"Ụ ngồi; nhị đầu đùi có thêm đầu ở đường ráp và đầu dưới xương đùi","insertion":"Nhị đầu đùi: chỏm xương mác. Bán gân: mặt trong đầu trên xương chày. Bán màng: lồi cầu trong xương chày","action":"Gập gối, duỗi hông","src":[1,24,25,26],"key":"hamstrings"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":2,"text":"American Council on Exercise, \"Bodyweight Squat,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/135/bodyweight-squat/"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":22,"text":"\"Gluteus maximus,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Gluteus_maximus"},{"n":24,"text":"\"Biceps femoris muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Biceps_femoris_muscle"},{"n":25,"text":"\"Semitendinosus muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Semitendinosus_muscle"},{"n":26,"text":"\"Semimembranosus muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Semimembranosus_muscle"},{"n":30,"text":"American Council on Exercise, \"Seated Leg Press,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/154/seated-leg-press/"}]}' WHERE TenBaiTap = N'Leg Press';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261215120000_ExerciseMuscleResearch'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"hipThrust","equipment":"Ghế, thanh đòn có đệm","primary":["gluteusMaximus"],"secondary":["hamstrings","adductorMagnus","gluteusMedius"],"setup":[{"text":"Tựa vai trên cạnh ghế, gối gập, bàn chân đặt phẳng trên sàn.","src":[43]},{"text":"Đặt thanh đòn ngang hông, thường có đệm lót.","src":[43]}],"steps":[{"text":"Đẩy hông lên tới khi hông duỗi hết.","src":[43]},{"text":"Hạ hông xuống chậm rồi lặp lại.","src":[43,31]}],"posture":[{"at":"hip","text":"Ở điểm cao nhất hông duỗi hết, tạ nằm ngay trên khớp hông","src":[43]},{"at":"heel","text":"Bàn chân đặt phẳng, đạp xuống sàn","src":[43,31]},{"at":"spine","text":"Không ưỡn thắt lưng khi đẩy lên","src":[31]}],"force":{"text":"Siết cơ mông để đẩy hông, đạp gót xuống sàn.","src":[31]},"breathing":{"text":"Thở ra khi đẩy hông lên, hít vào khi hạ xuống.","src":[31],"general":false},"phases":[{"name":"Đẩy hông","contract":["gluteusMaximus","hamstrings"],"lengthen":[]},{"name":"Hạ xuống","contract":[],"lengthen":["gluteusMaximus","hamstrings"]}],"mistakes":[{"error":"Ưỡn thắt lưng ở điểm cao","fix":"Gồng bụng, không đẩy hông quá cao","src":[31]}],"notes":[{"text":"Bài viết ACE gọi đây là bài cầu mông có thêm tạ; tạ nặng có thể gây khó chịu ở khớp hông.","src":[43]},{"text":"Cơ duỗi hông theo bài viết: mông lớn, đùi sau (nhị đầu đùi, bán gân, bán màng) và khép lớn.","src":[43]}],"muscles":[{"name":"Cơ mông lớn","latin":"gluteus maximus","group":"glutes","origin":"Mặt sau xương chậu, xương cùng, xương cụt","insertion":"Lồi củ mông xương đùi và dải chậu chày","action":"Duỗi hông, đưa đùi ra sau","src":[1,22],"key":"gluteusMaximus"},{"name":"Nhóm cơ đùi sau","latin":"biceps femoris, semitendinosus, semimembranosus","group":"hamstrings","origin":"Ụ ngồi; nhị đầu đùi có thêm đầu ở đường ráp và đầu dưới xương đùi","insertion":"Nhị đầu đùi: chỏm xương mác. Bán gân: mặt trong đầu trên xương chày. Bán màng: lồi cầu trong xương chày","action":"Gập gối, duỗi hông","src":[1,24,25,26],"key":"hamstrings"},{"name":"Cơ khép lớn","latin":"adductor magnus","group":"hamstrings","origin":"Ngành ngồi, ngành mu, ụ ngồi","insertion":"Đường ráp và củ cơ khép xương đùi","action":"Khép đùi, phụ duỗi hông","src":[1,27],"key":"adductorMagnus"},{"name":"Cơ mông nhỡ","latin":"gluteus medius","group":"glutes","origin":"Mặt ngoài xương chậu","insertion":"Mấu chuyển lớn xương đùi","action":"Dạng đùi (đưa đùi sang bên)","src":[1,23],"key":"gluteusMedius"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":22,"text":"\"Gluteus maximus,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Gluteus_maximus"},{"n":23,"text":"\"Gluteus medius,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Gluteus_medius"},{"n":24,"text":"\"Biceps femoris muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Biceps_femoris_muscle"},{"n":25,"text":"\"Semitendinosus muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Semitendinosus_muscle"},{"n":26,"text":"\"Semimembranosus muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Semimembranosus_muscle"},{"n":27,"text":"\"Adductor magnus muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Adductor_magnus_muscle"},{"n":31,"text":"American Council on Exercise, \"Glute Bridge,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/49/glute-bridge/"},{"n":43,"text":"P. McCall, \"Understanding the barbell hip thrust,\" ACE Certified, Nov. 2019. [Online]. Available: https://www.acefitness.org/continuing-education/certified/november-2019/7403/understanding-the-barbell-hip-thrust/"}]}' WHERE TenBaiTap = N'Barbell Hip Thrust';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261215120000_ExerciseMuscleResearch'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"lyingLegCurl","equipment":"Máy cuốn đùi nằm","primary":["hamstrings"],"secondary":["gastrocnemius"],"setup":[{"text":"Nằm sấp trên máy, khớp gối thẳng hàng trục xoay của máy.","src":[39]},{"text":"Đệm đặt trên cẳng chân, không chạm gót.","src":[39]},{"text":"Nắm nhẹ tay cầm, gồng bụng, giữ thắt lưng yên.","src":[39]}],"steps":[{"text":"Thở ra, siết đùi sau, gập gối kéo đệm về phía mông, có kiểm soát.","src":[39]},{"text":"Cuốn tới khi gối gập quá 90 độ, cẳng chân thẳng đứng hoặc đệm gần chạm mông.","src":[39]},{"text":"Dừng một nhịp rồi hạ về có kiểm soát.","src":[39]}],"posture":[{"at":"spine","text":"Không ưỡn lưng khi cuốn","src":[39]},{"at":"knee","text":"Gối thẳng hàng trục xoay của máy","src":[39]}],"force":{"text":"Lực từ đùi sau; ưỡn lưng là đang dùng cơ dựng sống thay cho đùi sau.","src":[39]},"breathing":{"text":"Thở ra khi cuốn lên, hít vào khi hạ về.","src":[39,2],"general":false},"phases":[{"name":"Cuốn lên","contract":["hamstrings","gastrocnemius"],"lengthen":[]},{"name":"Hạ về","contract":[],"lengthen":["hamstrings","gastrocnemius"]}],"mistakes":[{"error":"Ưỡn lưng để kéo","fix":"Giữ thắt lưng yên; không kiểm soát được thì giảm tạ","src":[39]}],"notes":[{"text":"ACE chỉ ghi vùng cơ; tên các cơ tham gia được suy từ chức năng cơ.","src":[1]}],"muscles":[{"name":"Nhóm cơ đùi sau","latin":"biceps femoris, semitendinosus, semimembranosus","group":"hamstrings","origin":"Ụ ngồi; nhị đầu đùi có thêm đầu ở đường ráp và đầu dưới xương đùi","insertion":"Nhị đầu đùi: chỏm xương mác. Bán gân: mặt trong đầu trên xương chày. Bán màng: lồi cầu trong xương chày","action":"Gập gối, duỗi hông","src":[1,24,25,26],"key":"hamstrings"},{"name":"Cơ bụng chân","latin":"gastrocnemius","group":"calves","origin":"Hai đầu: mặt sau lồi cầu trong và lồi cầu ngoài xương đùi","insertion":"Mặt sau xương gót qua gân gót (gân Achilles), chung với cơ dép","action":"Gập gan bàn chân (kiễng gót), gập gối","src":[44],"key":"gastrocnemius"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":2,"text":"American Council on Exercise, \"Bodyweight Squat,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/135/bodyweight-squat/"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":24,"text":"\"Biceps femoris muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Biceps_femoris_muscle"},{"n":25,"text":"\"Semitendinosus muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Semitendinosus_muscle"},{"n":26,"text":"\"Semimembranosus muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Semimembranosus_muscle"},{"n":39,"text":"American Council on Exercise, \"Lying Hamstrings Curl,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/153/lying-hamstrings-curl/"},{"n":44,"text":"\"Gastrocnemius muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Gastrocnemius_muscle"}]}' WHERE TenBaiTap = N'Lying Leg Curl';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261215120000_ExerciseMuscleResearch'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"calfRaise","equipment":"Máy nâng bắp chân hoặc thanh đòn trên vai","primary":["gastrocnemius","soleus"],"secondary":[],"setup":[{"text":"Tải đặt trên lưng trên và vai (thanh đòn hoặc đệm vai của máy), tay nắm ngoài vai.","src":[37]},{"text":"Ngực mở, lưng thẳng; hai bàn chân rộng bằng hông, mũi chân hướng thẳng.","src":[37]}],"steps":[{"text":"Gối hơi chùng, ấn mũi chân xuống và nâng gót lên.","src":[37]},{"text":"Dừng một nhịp ở điểm cao, hạ xuống chậm, dừng một nhịp ở điểm thấp rồi lặp lại.","src":[37]}],"posture":[{"at":"spine","text":"Lưng thẳng, ngực mở","src":[37]},{"at":"knee","text":"Gối hơi chùng, không khóa","src":[37]},{"at":"heel","text":"Hạ gót chậm, có kiểm soát","src":[37]}],"force":{"text":"Ấn qua mũi chân để nâng gót.","src":[37]},"breathing":{"text":"Thở ra khi nâng gót, hít vào khi hạ.","src":[38],"general":true},"phases":[{"name":"Nâng gót","contract":["gastrocnemius","soleus"],"lengthen":[]},{"name":"Hạ gót","contract":[],"lengthen":["gastrocnemius","soleus"]}],"mistakes":[{"error":"Nảy nhanh ở điểm thấp","fix":"Dừng một nhịp ở điểm thấp","src":[37]}],"notes":[{"text":"ACE chỉ ghi vùng cơ; tên các cơ tham gia được suy từ chức năng cơ.","src":[1]},{"text":"Trang ACE hướng dẫn với thanh đòn; máy có đệm vai dùng cùng cách nâng gót.","src":[37]}],"muscles":[{"name":"Cơ bụng chân","latin":"gastrocnemius","group":"calves","origin":"Hai đầu: mặt sau lồi cầu trong và lồi cầu ngoài xương đùi","insertion":"Mặt sau xương gót qua gân gót (gân Achilles), chung với cơ dép","action":"Gập gan bàn chân (kiễng gót), gập gối","src":[44],"key":"gastrocnemius"},{"name":"Cơ dép","latin":"soleus","group":"calves","origin":"Mặt sau chỏm và thân xương mác, đường cơ dép và bờ trong xương chày","insertion":"Mặt sau xương gót qua gân gót (gân Achilles)","action":"Gập gan bàn chân, hiệu quả nhất khi gối gập","src":[45],"key":"soleus"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":37,"text":"American Council on Exercise, \"Calf Raises,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/51/calf-raises/"},{"n":38,"text":"American Council on Exercise, \"Standing Calf Raises - Wall,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/73/standing-calf-raises-wall/"},{"n":44,"text":"\"Gastrocnemius muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Gastrocnemius_muscle"},{"n":45,"text":"\"Soleus muscle,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Soleus_muscle"}]}' WHERE TenBaiTap = N'Standing Calf Raise';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261215120000_ExerciseMuscleResearch'
)
BEGIN
    UPDATE BAI_TAP SET HuongDan = N'{"motion":"tricepsPushdown","equipment":"Máy cáp, ròng rọc cao (V-bar hoặc dây thừng)","primary":["tricepsBrachii"],"secondary":[],"setup":[{"text":"Đứng chân rộng bằng hông, hông và lưng thẳng, gối hơi chùng.","src":[34]},{"text":"Đặt ròng rọc ở vị trí cao nhất, gắn dây thừng, hai tay nắm hai đầu dây.","src":[34]},{"text":"Kéo khuỷu sát hai bên thân.","src":[34]}],"steps":[{"text":"Đẩy tay xuống chậm về phía sàn tới khi tay duỗi thẳng.","src":[34]},{"text":"Gập khuỷu để về vị trí đầu.","src":[34]}],"posture":[{"at":"elbow","text":"Khuỷu ghim sát thân","src":[34]},{"at":"spine","text":"Lưng thẳng","src":[34]},{"at":"knee","text":"Gối hơi chùng","src":[34]}],"force":{"text":"Chỉ cẳng tay chuyển động, khuỷu đứng yên.","src":[34]},"breathing":{"text":"Thở ra khi đẩy xuống, hít vào khi về.","src":[2],"general":true},"phases":[{"name":"Đẩy xuống","contract":["tricepsBrachii"],"lengthen":[]},{"name":"Về","contract":[],"lengthen":["tricepsBrachii"]}],"mistakes":[{"error":"Khuỷu trôi ra trước","fix":"Ghim khuỷu sát thân","src":[34]}],"notes":[{"text":"ACE chỉ ghi vùng cơ; tên các cơ tham gia được suy từ chức năng cơ.","src":[1]}],"muscles":[{"name":"Cơ tam đầu cánh tay","latin":"triceps brachii","group":"triceps","origin":"Củ dưới ổ chảo xương bả vai, mặt sau thân xương cánh tay","insertion":"Mỏm khuỷu xương trụ","action":"Duỗi khuỷu","src":[1,19],"key":"tricepsBrachii"}],"safety":[{"text":"Dừng tập nếu đau khớp hoặc đau thắt lưng.","src":[10]},{"text":"Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng và không nín thở khi nâng tạ.","src":[13,14]},{"text":"Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.","src":[]}],"refs":[{"n":1,"text":"J. G. Betts et al., Anatomy and Physiology 2e. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e"},{"n":2,"text":"American Council on Exercise, \"Bodyweight Squat,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/135/bodyweight-squat/"},{"n":10,"text":"American Council on Exercise, \"Front Plank,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/"},{"n":13,"text":"A. Zaleski, \"Exercise for the prevention and treatment of hypertension,\" American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/"},{"n":14,"text":"J. A. Narloch and M. E. Brandstater, \"Influence of breathing technique on arterial blood pressure during heavy weight lifting,\" Arch. Phys. Med. Rehabil., vol. 76, no. 5, pp. 457–462, 1995."},{"n":19,"text":"\"Triceps,\" Wikipedia. [Online]. Available: https://en.wikipedia.org/wiki/Triceps"},{"n":34,"text":"American Council on Exercise, \"Triceps Pressdown,\" ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/3/triceps-pressdown/"}]}' WHERE TenBaiTap = N'Cable Triceps Pushdown';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261215120000_ExerciseMuscleResearch'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261215120000_ExerciseMuscleResearch', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217034607_AiDetailsAndNoticeRead'
)
BEGIN
    DECLARE @var7 sysname;
    SELECT @var7 = [d].[name]
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[KET_QUA_PHAN_TICH_AI]') AND [c].[name] = N'MaBuoiTap');
    IF @var7 IS NOT NULL EXEC(N'ALTER TABLE [KET_QUA_PHAN_TICH_AI] DROP CONSTRAINT [' + @var7 + '];');
    ALTER TABLE [KET_QUA_PHAN_TICH_AI] ALTER COLUMN [MaBuoiTap] int NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217034607_AiDetailsAndNoticeRead'
)
BEGIN
    ALTER TABLE [KET_QUA_PHAN_TICH_AI] ADD [Fps] decimal(5,1) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217034607_AiDetailsAndNoticeRead'
)
BEGIN
    ALTER TABLE [KET_QUA_PHAN_TICH_AI] ADD [MaHoiVien] int NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217034607_AiDetailsAndNoticeRead'
)
BEGIN
    ALTER TABLE [KET_QUA_PHAN_TICH_AI] ADD [SoLanDemTay] int NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217034607_AiDetailsAndNoticeRead'
)
BEGIN
    ALTER TABLE [KET_QUA_PHAN_TICH_AI] ADD [ThietBi] nvarchar(100) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217034607_AiDetailsAndNoticeRead'
)
BEGIN
    CREATE TABLE [CHI_TIET_LOI_AI] (
        [MaPhanTich] int NOT NULL,
        [MaLoi] varchar(50) NOT NULL,
        [SoLanLoi] int NOT NULL,
        CONSTRAINT [PK_CHI_TIET_LOI_AI] PRIMARY KEY ([MaPhanTich], [MaLoi]),
        CONSTRAINT [CK_CHI_TIET_LOI_AI_SoLanLoi] CHECK ([SoLanLoi] >= 0),
        CONSTRAINT [FK_CHI_TIET_LOI_AI_KET_QUA_PHAN_TICH_AI_MaPhanTich] FOREIGN KEY ([MaPhanTich]) REFERENCES [KET_QUA_PHAN_TICH_AI] ([MaPhanTich]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217034607_AiDetailsAndNoticeRead'
)
BEGIN
    CREATE TABLE [THONG_BAO_DA_DOC] (
        [MaHoiVien] int NOT NULL,
        [MaThongBao] varchar(50) NOT NULL,
        [NgayDoc] datetime2 NOT NULL,
        CONSTRAINT [PK_THONG_BAO_DA_DOC] PRIMARY KEY ([MaHoiVien], [MaThongBao]),
        CONSTRAINT [CK_THONG_BAO_DA_DOC_MaThongBao] CHECK ([MaThongBao] LIKE 'payment-%' OR [MaThongBao] LIKE 'registration-%' OR [MaThongBao] LIKE 'plan-%'),
        CONSTRAINT [FK_THONG_BAO_DA_DOC_HOI_VIEN_MaHoiVien] FOREIGN KEY ([MaHoiVien]) REFERENCES [HOI_VIEN] ([MaHoiVien]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217034607_AiDetailsAndNoticeRead'
)
BEGIN
    CREATE INDEX [IX_KET_QUA_PHAN_TICH_AI_MaHoiVien] ON [KET_QUA_PHAN_TICH_AI] ([MaHoiVien]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217034607_AiDetailsAndNoticeRead'
)
BEGIN
    EXEC(N'ALTER TABLE [KET_QUA_PHAN_TICH_AI] ADD CONSTRAINT [CK_AI_ChuSoHuu] CHECK (([MaBuoiTap] IS NULL AND [MaHoiVien] IS NOT NULL) OR ([MaBuoiTap] IS NOT NULL AND [MaHoiVien] IS NULL))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217034607_AiDetailsAndNoticeRead'
)
BEGIN
    EXEC(N'ALTER TABLE [KET_QUA_PHAN_TICH_AI] ADD CONSTRAINT [CK_AI_Fps] CHECK ([Fps] IS NULL OR ([Fps] > 0 AND [Fps] <= 240))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217034607_AiDetailsAndNoticeRead'
)
BEGIN
    EXEC(N'ALTER TABLE [KET_QUA_PHAN_TICH_AI] ADD CONSTRAINT [CK_AI_SoLanDemTay] CHECK ([SoLanDemTay] IS NULL OR [SoLanDemTay] >= 0)');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217034607_AiDetailsAndNoticeRead'
)
BEGIN
    ALTER TABLE [KET_QUA_PHAN_TICH_AI] ADD CONSTRAINT [FK_KET_QUA_PHAN_TICH_AI_HOI_VIEN_MaHoiVien] FOREIGN KEY ([MaHoiVien]) REFERENCES [HOI_VIEN] ([MaHoiVien]) ON DELETE NO ACTION;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217034607_AiDetailsAndNoticeRead'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261217034607_AiDetailsAndNoticeRead', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217064556_GoalRulesAndScheduleTemplates'
)
BEGIN
    ALTER TABLE [KE_HOACH_TAP_LUYEN] ADD [PhutCardioMoiBuoi] int NOT NULL DEFAULT 0;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217064556_GoalRulesAndScheduleTemplates'
)
BEGIN
    DECLARE @var8 sysname;
    SELECT @var8 = [d].[name]
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[HO_SO_TAP_LUYEN]') AND [c].[name] = N'MucTieu');
    IF @var8 IS NOT NULL EXEC(N'ALTER TABLE [HO_SO_TAP_LUYEN] DROP CONSTRAINT [' + @var8 + '];');
    ALTER TABLE [HO_SO_TAP_LUYEN] ALTER COLUMN [MucTieu] nvarchar(50) NOT NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217064556_GoalRulesAndScheduleTemplates'
)
BEGIN
    ALTER TABLE [CHI_TIET_KE_HOACH] ADD [SoLanToiDa] int NOT NULL DEFAULT 0;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217064556_GoalRulesAndScheduleTemplates'
)
BEGIN
    CREATE TABLE [MAU_LICH_TAP] (
        [MaMau] int NOT NULL IDENTITY,
        [SoBuoiTuan] int NOT NULL,
        [TenLich] nvarchar(100) NOT NULL,
        CONSTRAINT [PK_MAU_LICH_TAP] PRIMARY KEY ([MaMau]),
        CONSTRAINT [CK_MAU_LICH_TAP_SoBuoi] CHECK ([SoBuoiTuan] BETWEEN 1 AND 6)
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217064556_GoalRulesAndScheduleTemplates'
)
BEGIN
    CREATE TABLE [MUC_TIEU_TAP] (
        [TenMucTieu] nvarchar(50) NOT NULL,
        [SoLanChinhToiThieu] int NOT NULL,
        [SoLanChinhToiDa] int NOT NULL,
        [SoLanPhuToiThieu] int NOT NULL,
        [SoLanPhuToiDa] int NOT NULL,
        [SoHiepToiDa] int NOT NULL,
        [SoBaiToiDa] int NOT NULL,
        [NghiChinhGiay] int NOT NULL,
        [NghiPhuGiay] int NOT NULL,
        [TyLeCardio] int NOT NULL,
        [PhutCardioToiThieu] int NOT NULL,
        CONSTRAINT [PK_MUC_TIEU_TAP] PRIMARY KEY ([TenMucTieu]),
        CONSTRAINT [CK_MUC_TIEU_TAP_Cardio] CHECK ([TyLeCardio] BETWEEN 0 AND 60 AND [PhutCardioToiThieu] BETWEEN 0 AND 60),
        CONSTRAINT [CK_MUC_TIEU_TAP_Nghi] CHECK ([NghiChinhGiay] BETWEEN 0 AND 600 AND [NghiPhuGiay] BETWEEN 0 AND 600),
        CONSTRAINT [CK_MUC_TIEU_TAP_SoBai] CHECK ([SoBaiToiDa] BETWEEN 1 AND 12),
        CONSTRAINT [CK_MUC_TIEU_TAP_SoHiep] CHECK ([SoHiepToiDa] BETWEEN 1 AND 6),
        CONSTRAINT [CK_MUC_TIEU_TAP_SoLanChinh] CHECK ([SoLanChinhToiThieu] >= 1 AND [SoLanChinhToiThieu] <= [SoLanChinhToiDa] AND [SoLanChinhToiDa] <= 50),
        CONSTRAINT [CK_MUC_TIEU_TAP_SoLanPhu] CHECK ([SoLanPhuToiThieu] >= 1 AND [SoLanPhuToiThieu] <= [SoLanPhuToiDa] AND [SoLanPhuToiDa] <= 50)
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217064556_GoalRulesAndScheduleTemplates'
)
BEGIN
    CREATE TABLE [MAU_BUOI_TAP] (
        [MaMau] int NOT NULL,
        [ThuTrongTuan] int NOT NULL,
        [TenBuoi] nvarchar(50) NOT NULL,
        CONSTRAINT [PK_MAU_BUOI_TAP] PRIMARY KEY ([MaMau], [ThuTrongTuan]),
        CONSTRAINT [CK_MAU_BUOI_TAP_Thu] CHECK ([ThuTrongTuan] BETWEEN 1 AND 7),
        CONSTRAINT [FK_MAU_BUOI_TAP_MAU_LICH_TAP_MaMau] FOREIGN KEY ([MaMau]) REFERENCES [MAU_LICH_TAP] ([MaMau]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217064556_GoalRulesAndScheduleTemplates'
)
BEGIN
    CREATE TABLE [MAU_BAI_TAP] (
        [MaMau] int NOT NULL,
        [ThuTrongTuan] int NOT NULL,
        [ThuTu] int NOT NULL,
        [MaBaiTap] int NOT NULL,
        CONSTRAINT [PK_MAU_BAI_TAP] PRIMARY KEY ([MaMau], [ThuTrongTuan], [ThuTu]),
        CONSTRAINT [CK_MAU_BAI_TAP_ThuTu] CHECK ([ThuTu] >= 1),
        CONSTRAINT [FK_MAU_BAI_TAP_BAI_TAP_MaBaiTap] FOREIGN KEY ([MaBaiTap]) REFERENCES [BAI_TAP] ([MaBaiTap]) ON DELETE NO ACTION,
        CONSTRAINT [FK_MAU_BAI_TAP_MAU_BUOI_TAP_MaMau_ThuTrongTuan] FOREIGN KEY ([MaMau], [ThuTrongTuan]) REFERENCES [MAU_BUOI_TAP] ([MaMau], [ThuTrongTuan]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217064556_GoalRulesAndScheduleTemplates'
)
BEGIN
    UPDATE CHI_TIET_KE_HOACH SET SoLanToiDa = SoLan;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217064556_GoalRulesAndScheduleTemplates'
)
BEGIN
    INSERT INTO MUC_TIEU_TAP (TenMucTieu, SoLanChinhToiThieu, SoLanChinhToiDa, SoLanPhuToiThieu, SoLanPhuToiDa, SoHiepToiDa, SoBaiToiDa, NghiChinhGiay, NghiPhuGiay, TyLeCardio, PhutCardioToiThieu) VALUES
    (N'Tăng cơ', 6, 8, 10, 12, 3, 8, 120, 60, 0, 0),
    (N'Giảm mỡ', 12, 15, 12, 15, 3, 4, 45, 45, 40, 20),
    (N'Duy trì sức khỏe', 8, 12, 8, 12, 2, 5, 90, 60, 30, 15);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217064556_GoalRulesAndScheduleTemplates'
)
BEGIN
    UPDATE HO_SO_TAP_LUYEN SET MucTieu = N'Duy trì sức khỏe' WHERE MucTieu NOT IN (N'Tăng cơ', N'Giảm mỡ');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217064556_GoalRulesAndScheduleTemplates'
)
BEGIN
    EXEC(N'ALTER TABLE [KE_HOACH_TAP_LUYEN] ADD CONSTRAINT [CK_KE_HOACH_PhutCardio] CHECK ([PhutCardioMoiBuoi] BETWEEN 0 AND 120)');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217064556_GoalRulesAndScheduleTemplates'
)
BEGIN
    CREATE INDEX [IX_HO_SO_TAP_LUYEN_MucTieu] ON [HO_SO_TAP_LUYEN] ([MucTieu]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217064556_GoalRulesAndScheduleTemplates'
)
BEGIN
    EXEC(N'ALTER TABLE [CHI_TIET_KE_HOACH] ADD CONSTRAINT [CK_CHI_TIET_KE_HOACH_SoLanToiDa] CHECK ([SoLanToiDa] >= [SoLan] AND [SoLanToiDa] <= 100)');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217064556_GoalRulesAndScheduleTemplates'
)
BEGIN
    CREATE INDEX [IX_MAU_BAI_TAP_MaBaiTap] ON [MAU_BAI_TAP] ([MaBaiTap]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217064556_GoalRulesAndScheduleTemplates'
)
BEGIN
    CREATE UNIQUE INDEX [IX_MAU_LICH_TAP_SoBuoiTuan] ON [MAU_LICH_TAP] ([SoBuoiTuan]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217064556_GoalRulesAndScheduleTemplates'
)
BEGIN
    ALTER TABLE [HO_SO_TAP_LUYEN] ADD CONSTRAINT [FK_HO_SO_TAP_LUYEN_MUC_TIEU_TAP_MucTieu] FOREIGN KEY ([MucTieu]) REFERENCES [MUC_TIEU_TAP] ([TenMucTieu]) ON DELETE NO ACTION;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217064556_GoalRulesAndScheduleTemplates'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261217064556_GoalRulesAndScheduleTemplates', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217074816_PlanScheduleTemplate'
)
BEGIN
    ALTER TABLE [KE_HOACH_TAP_LUYEN] ADD [MaMau] int NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217074816_PlanScheduleTemplate'
)
BEGIN
    UPDATE p SET MaMau = l.MaMau FROM KE_HOACH_TAP_LUYEN p JOIN MAU_LICH_TAP l ON p.TenKeHoach LIKE N'% · ' + l.TenLich;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217074816_PlanScheduleTemplate'
)
BEGIN
    CREATE INDEX [IX_KE_HOACH_TAP_LUYEN_MaMau] ON [KE_HOACH_TAP_LUYEN] ([MaMau]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217074816_PlanScheduleTemplate'
)
BEGIN
    ALTER TABLE [KE_HOACH_TAP_LUYEN] ADD CONSTRAINT [FK_KE_HOACH_TAP_LUYEN_MAU_LICH_TAP_MaMau] FOREIGN KEY ([MaMau]) REFERENCES [MAU_LICH_TAP] ([MaMau]) ON DELETE NO ACTION;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217074816_PlanScheduleTemplate'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261217074816_PlanScheduleTemplate', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217173553_AiRulesCatalog'
)
BEGIN
    CREATE TABLE [CAU_HINH_AI_BAI_TAP] (
        [MaBaiTap] int NOT NULL,
        [PhienBanLuat] nvarchar(50) NOT NULL,
        [HuongDanDatMay] nvarchar(500) NOT NULL,
        [NhacThuLai] nvarchar(500) NOT NULL,
        [DoRoToiThieu] decimal(3,2) NOT NULL,
        [CuaSoLamMuot] int NOT NULL,
        [GiayMatKhung] decimal(4,1) NOT NULL,
        [GocDung] decimal(5,1) NOT NULL,
        [GocXuong] decimal(5,1) NOT NULL,
        [SoRepLoiToiThieu] int NOT NULL,
        CONSTRAINT [PK_CAU_HINH_AI_BAI_TAP] PRIMARY KEY ([MaBaiTap]),
        CONSTRAINT [CK_CAU_HINH_AI_DoRo] CHECK ([DoRoToiThieu] > 0 AND [DoRoToiThieu] <= 1),
        CONSTRAINT [CK_CAU_HINH_AI_Goc] CHECK ([GocXuong] > 0 AND [GocXuong] < [GocDung] AND [GocDung] <= 180),
        CONSTRAINT [CK_CAU_HINH_AI_SoNguyen] CHECK ([CuaSoLamMuot] >= 1 AND [SoRepLoiToiThieu] >= 1 AND [GiayMatKhung] > 0),
        CONSTRAINT [FK_CAU_HINH_AI_BAI_TAP_BAI_TAP_MaBaiTap] FOREIGN KEY ([MaBaiTap]) REFERENCES [BAI_TAP] ([MaBaiTap]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217173553_AiRulesCatalog'
)
BEGIN
    CREATE TABLE [DANH_MUC_LOI_AI] (
        [MaLoi] varchar(50) NOT NULL,
        [MaBaiTap] int NOT NULL,
        [ThuTu] int NOT NULL,
        [TenLoi] nvarchar(100) NOT NULL,
        [ChiSo] varchar(50) NOT NULL,
        [DonVi] nvarchar(20) NOT NULL,
        [NguongMin] decimal(9,4) NULL,
        [NguongMax] decimal(9,4) NULL,
        [MucDo] int NOT NULL,
        [LoiKhuyen] nvarchar(500) NOT NULL,
        [CauDat] nvarchar(200) NOT NULL,
        [ChiSoGoc] varchar(50) NULL,
        [SoRepGop] int NOT NULL,
        [SoRepToiThieu] int NOT NULL,
        [NguonThamKhao] nvarchar(500) NOT NULL,
        CONSTRAINT [PK_DANH_MUC_LOI_AI] PRIMARY KEY ([MaLoi]),
        CONSTRAINT [CK_DANH_MUC_LOI_AI_MucDo] CHECK ([MucDo] BETWEEN 1 AND 3),
        CONSTRAINT [CK_DANH_MUC_LOI_AI_Nguong] CHECK (([NguongMin] IS NOT NULL OR [NguongMax] IS NOT NULL) AND ([NguongMin] IS NULL OR [NguongMax] IS NULL OR [NguongMin] <= [NguongMax])),
        CONSTRAINT [CK_DANH_MUC_LOI_AI_SoRep] CHECK ([SoRepGop] >= 1 AND [SoRepToiThieu] >= 1 AND [ThuTu] >= 1),
        CONSTRAINT [FK_DANH_MUC_LOI_AI_BAI_TAP_MaBaiTap] FOREIGN KEY ([MaBaiTap]) REFERENCES [BAI_TAP] ([MaBaiTap]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217173553_AiRulesCatalog'
)
BEGIN
    CREATE TABLE [BAI_SUA_LOI] (
        [MaLoi] varchar(50) NOT NULL,
        [MaBaiTapSua] int NOT NULL,
        [ThuTu] int NOT NULL,
        [SoHiep] int NOT NULL,
        [SoLan] int NOT NULL,
        [NguonThamKhao] nvarchar(500) NOT NULL,
        CONSTRAINT [PK_BAI_SUA_LOI] PRIMARY KEY ([MaLoi], [MaBaiTapSua]),
        CONSTRAINT [CK_BAI_SUA_LOI_SoLuong] CHECK ([SoHiep] BETWEEN 1 AND 10 AND [SoLan] BETWEEN 1 AND 100 AND [ThuTu] >= 1),
        CONSTRAINT [FK_BAI_SUA_LOI_BAI_TAP_MaBaiTapSua] FOREIGN KEY ([MaBaiTapSua]) REFERENCES [BAI_TAP] ([MaBaiTap]) ON DELETE NO ACTION,
        CONSTRAINT [FK_BAI_SUA_LOI_DANH_MUC_LOI_AI_MaLoi] FOREIGN KEY ([MaLoi]) REFERENCES [DANH_MUC_LOI_AI] ([MaLoi]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217173553_AiRulesCatalog'
)
BEGIN
    CREATE TABLE [BAI_THEM_BUOI_TAP] (
        [MaBuoiTap] int NOT NULL,
        [MaBaiTap] int NOT NULL,
        [SoHiep] int NOT NULL,
        [SoLan] int NOT NULL,
        [MaLoiNguon] varchar(50) NULL,
        [NgayThem] datetime2 NOT NULL,
        CONSTRAINT [PK_BAI_THEM_BUOI_TAP] PRIMARY KEY ([MaBuoiTap], [MaBaiTap]),
        CONSTRAINT [CK_BAI_THEM_BUOI_TAP_SoLuong] CHECK ([SoHiep] BETWEEN 1 AND 10 AND [SoLan] BETWEEN 1 AND 100),
        CONSTRAINT [FK_BAI_THEM_BUOI_TAP_BAI_TAP_MaBaiTap] FOREIGN KEY ([MaBaiTap]) REFERENCES [BAI_TAP] ([MaBaiTap]) ON DELETE NO ACTION,
        CONSTRAINT [FK_BAI_THEM_BUOI_TAP_BUOI_TAP_MaBuoiTap] FOREIGN KEY ([MaBuoiTap]) REFERENCES [BUOI_TAP] ([MaBuoiTap]) ON DELETE CASCADE,
        CONSTRAINT [FK_BAI_THEM_BUOI_TAP_DANH_MUC_LOI_AI_MaLoiNguon] FOREIGN KEY ([MaLoiNguon]) REFERENCES [DANH_MUC_LOI_AI] ([MaLoi]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217173553_AiRulesCatalog'
)
BEGIN
    CREATE INDEX [IX_CHI_TIET_LOI_AI_MaLoi] ON [CHI_TIET_LOI_AI] ([MaLoi]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217173553_AiRulesCatalog'
)
BEGIN
    CREATE INDEX [IX_BAI_SUA_LOI_MaBaiTapSua] ON [BAI_SUA_LOI] ([MaBaiTapSua]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217173553_AiRulesCatalog'
)
BEGIN
    CREATE INDEX [IX_BAI_THEM_BUOI_TAP_MaBaiTap] ON [BAI_THEM_BUOI_TAP] ([MaBaiTap]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217173553_AiRulesCatalog'
)
BEGIN
    CREATE INDEX [IX_BAI_THEM_BUOI_TAP_MaLoiNguon] ON [BAI_THEM_BUOI_TAP] ([MaLoiNguon]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217173553_AiRulesCatalog'
)
BEGIN
    CREATE UNIQUE INDEX [IX_DANH_MUC_LOI_AI_MaBaiTap_ThuTu] ON [DANH_MUC_LOI_AI] ([MaBaiTap], [ThuTu]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217173553_AiRulesCatalog'
)
BEGIN
    INSERT INTO CAU_HINH_AI_BAI_TAP (MaBaiTap, PhienBanLuat, HuongDanDatMay, NhacThuLai, DoRoToiThieu, CuaSoLamMuot, GiayMatKhung, GocDung, GocXuong, SoRepLoiToiThieu)
    SELECT b.MaBaiTap, v.PB, v.HD, v.NT, v.DR, v.CS, v.GM, v.GD, v.GX, v.SR
    FROM (VALUES
      (N'Squat', N'luat-1.0', N'Đặt máy ngang hông, cách 2 đến 3 mét. Đứng nghiêng so với camera, thấy cả người từ đầu đến bàn chân, đủ sáng.',
       N'Chưa đếm được lần nào. Đứng nghiêng, thấy toàn thân từ đầu đến bàn chân rồi thử lại.', 0.5, 3, 1.0, 160, 110, 2),
      (N'Push-up', N'luat-1.0', N'Đặt máy sát sàn (cao khoảng 20 đến 40 cm), cách khoảng 2 mét. Nằm nghiêng ngang so với camera, thấy rõ toàn thân từ vai, khuỷu tay, hông đến cổ chân, đủ sáng.',
       N'Chưa đếm được lần nào. Đặt máy sát sàn nhìn ngang người, thấy rõ từ vai đến cổ chân rồi thử lại.', 0.5, 3, 1.0, 155, 110, 2)
    ) v(Ten, PB, HD, NT, DR, CS, GM, GD, GX, SR)
    JOIN BAI_TAP b ON b.TenBaiTap = v.Ten
    WHERE NOT EXISTS (SELECT 1 FROM CAU_HINH_AI_BAI_TAP c WHERE c.MaBaiTap = b.MaBaiTap);

    INSERT INTO DANH_MUC_LOI_AI (MaLoi, MaBaiTap, ThuTu, TenLoi, ChiSo, DonVi, NguongMin, NguongMax, MucDo, LoiKhuyen, CauDat, ChiSoGoc, SoRepGop, SoRepToiThieu, NguonThamKhao)
    SELECT v.Ma, b.MaBaiTap, v.TT, v.TenLoi, v.ChiSo, v.DonVi, v.Mn, v.Mx, v.MD, v.LK, v.CD, v.Goc, v.Gop, v.TT2, v.Nguon
    FROM (VALUES
      (N'Squat', 'SQ-DEPTH', 1, N'Xuống chưa đủ sâu', 'minKneeDeg', N'°', NULL, 100, 2, N'Ngồi hông ra sau, xuống đến khi đùi gần song song với sàn.', N'Độ sâu đạt ở mọi lần.', NULL, 1, 2, N'docs/AI_FORM_CHECK.md mục 6, chưa được huấn luyện viên xác nhận'),
      (N'Squat', 'SQ-TORSO', 2, N'Thân người đổ về trước', 'torsoAtBottomDeg', N'°', NULL, 50, 2, N'Ưỡn ngực, nhìn thẳng phía trước, siết bụng trước khi xuống.', N'Thân người giữ thẳng tốt.', NULL, 1, 2, N'docs/AI_FORM_CHECK.md mục 6, chưa được huấn luyện viên xác nhận'),
      (N'Squat', 'SQ-HEEL', 3, N'Gót chân nhấc lên', 'heelRiseRatio', N'', NULL, 0.015, 1, N'Dồn lực qua gót chân, giữ cả bàn chân chạm sàn.', N'Gót chân giữ chạm sàn.', NULL, 1, 2, N'docs/AI_FORM_CHECK.md mục 6, chưa được huấn luyện viên xác nhận'),
      (N'Squat', 'SQ-TEMPO', 4, N'Xuống quá nhanh', 'descentSeconds', N' giây', 0.8, NULL, 1, N'Xuống chậm hơn, kiểm soát nhịp trong khoảng 2 giây.', N'Nhịp xuống có kiểm soát.', NULL, 1, 2, N'docs/AI_FORM_CHECK.md mục 6, chưa được huấn luyện viên xác nhận'),
      (N'Squat', 'SQ-FATIGUE', 5, N'Độ sâu giảm dần', 'depthLossDeg', N'°', NULL, 15, 1, N'Nghỉ lâu hơn hoặc giảm số lần mỗi hiệp.', N'Độ sâu đều trong cả hiệp.', 'minKneeDeg', 1, 2, N'docs/AI_FORM_CHECK.md mục 6, chưa được huấn luyện viên xác nhận'),
      (N'Push-up', 'PU-DEPTH', 1, N'Xuống chưa đủ sâu', 'minElbowDeg', N'°', NULL, 100, 2, N'Hạ ngực đến gần sàn, khuỷu tay gập khoảng 90 độ.', N'Độ sâu đạt ở mọi lần.', NULL, 1, 2, N'NSCA, ACE, Cogley et al. (2005); chưa được huấn luyện viên xác nhận'),
      (N'Push-up', 'PU-SAG', 2, N'Hông võng xuống', 'sagLineDeg', N'°', 160, NULL, 2, N'Siết bụng và mông, giữ vai, hông, cổ chân trên một đường thẳng.', N'Thân người giữ thẳng, hông không võng.', NULL, 1, 2, N'NSCA, ACE, Cogley et al. (2005); chưa được huấn luyện viên xác nhận'),
      (N'Push-up', 'PU-PIKE', 3, N'Mông đẩy cao', 'pikeLineDeg', N'°', 160, NULL, 2, N'Hạ hông xuống ngang vai, giữ thân thẳng như tấm ván.', N'Hông không đẩy cao.', NULL, 1, 2, N'NSCA, ACE, Cogley et al. (2005); chưa được huấn luyện viên xác nhận'),
      (N'Push-up', 'PU-TEMPO', 4, N'Hạ người quá nhanh', 'descentSeconds', N' giây', 0.7, NULL, 1, N'Hạ người chậm hơn, kiểm soát nhịp khoảng 1 đến 2 giây.', N'Nhịp hạ người có kiểm soát.', NULL, 1, 2, N'NSCA, ACE, Cogley et al. (2005); chưa được huấn luyện viên xác nhận'),
      (N'Push-up', 'PU-FATIGUE', 5, N'Độ sâu giảm dần', 'depthLossDeg', N'°', NULL, 12, 1, N'Nghỉ lâu hơn hoặc giảm số lần mỗi hiệp.', N'Độ sâu đều trong cả hiệp.', 'minElbowDeg', 2, 6, N'NSCA, ACE, Cogley et al. (2005); chưa được huấn luyện viên xác nhận')
    ) v(Ten, Ma, TT, TenLoi, ChiSo, DonVi, Mn, Mx, MD, LK, CD, Goc, Gop, TT2, Nguon)
    JOIN BAI_TAP b ON b.TenBaiTap = v.Ten
    WHERE NOT EXISTS (SELECT 1 FROM DANH_MUC_LOI_AI d WHERE d.MaLoi = v.Ma);

    -- Corrective picks are a project convention among exercises already in BAI_TAP; the fault-to-muscle link follows the sources named.
    INSERT INTO BAI_SUA_LOI (MaLoi, MaBaiTapSua, ThuTu, SoHiep, SoLan, NguonThamKhao)
    SELECT v.Ma, b.MaBaiTap, v.TT, v.SH, v.SL, v.Nguon
    FROM (VALUES
      ('SQ-DEPTH', N'Leg Press', 1, 3, 12, N'NASM Overhead Squat Assessment; chọn bài: quy ước đồ án'),
      ('SQ-DEPTH', N'Lunge', 2, 2, 10, N'NASM Overhead Squat Assessment; chọn bài: quy ước đồ án'),
      ('SQ-TORSO', N'Romanian Deadlift', 1, 3, 10, N'NASM Overhead Squat Assessment (thân đổ trước: mông, cơ dựng sống, core); chọn bài: quy ước đồ án'),
      ('SQ-TORSO', N'Cable Crunch', 2, 3, 12, N'NASM Overhead Squat Assessment (thân đổ trước: mông, cơ dựng sống, core); chọn bài: quy ước đồ án'),
      ('SQ-HEEL', N'Standing Calf Raise', 1, 3, 15, N'NASM Overhead Squat Assessment (gót nhấc: bắp chân); chọn bài: quy ước đồ án'),
      ('PU-DEPTH', N'Incline Dumbbell Press', 1, 3, 10, N'ACE push-up progression; chọn bài: quy ước đồ án'),
      ('PU-DEPTH', N'Dumbbell Bench Press', 2, 3, 10, N'ACE push-up progression; chọn bài: quy ước đồ án'),
      ('PU-SAG', N'Cable Crunch', 1, 3, 12, N'ACE (giữ thân thẳng: core); chọn bài: quy ước đồ án'),
      ('PU-PIKE', N'Cable Crunch', 1, 3, 12, N'ACE (giữ thân thẳng: core); chọn bài: quy ước đồ án')
    ) v(Ma, Ten, TT, SH, SL, Nguon)
    JOIN BAI_TAP b ON b.TenBaiTap = v.Ten
    WHERE EXISTS (SELECT 1 FROM DANH_MUC_LOI_AI d WHERE d.MaLoi = v.Ma)
      AND NOT EXISTS (SELECT 1 FROM BAI_SUA_LOI s WHERE s.MaLoi = v.Ma AND s.MaBaiTapSua = b.MaBaiTap);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217173553_AiRulesCatalog'
)
BEGIN
    ALTER TABLE [CHI_TIET_LOI_AI] ADD CONSTRAINT [FK_CHI_TIET_LOI_AI_DANH_MUC_LOI_AI_MaLoi] FOREIGN KEY ([MaLoi]) REFERENCES [DANH_MUC_LOI_AI] ([MaLoi]) ON DELETE NO ACTION;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261217173553_AiRulesCatalog'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261217173553_AiRulesCatalog', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261218012906_ProgressRecovery'
)
BEGIN
    ALTER TABLE [CHI_TIET_BUOI_TAP] ADD [LaKhoiDong] bit NOT NULL DEFAULT CAST(0 AS bit);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261218012906_ProgressRecovery'
)
BEGIN
    CREATE TABLE [CAI_DAT_HOI_VIEN] (
        [MaHoiVien] int NOT NULL,
        [GioNhacNghiNgoi] time NOT NULL DEFAULT '07:00:00',
        [BatNhacNghiNgoi] bit NOT NULL DEFAULT CAST(1 AS bit),
        [BatDinhDuong] bit NOT NULL,
        CONSTRAINT [PK_CAI_DAT_HOI_VIEN] PRIMARY KEY ([MaHoiVien]),
        CONSTRAINT [FK_CAI_DAT_HOI_VIEN_HOI_VIEN_MaHoiVien] FOREIGN KEY ([MaHoiVien]) REFERENCES [HOI_VIEN] ([MaHoiVien]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261218012906_ProgressRecovery'
)
BEGIN
    CREATE TABLE [CHECKIN_NGHI_NGOI] (
        [MaCheckIn] int NOT NULL IDENTITY,
        [MaHoiVien] int NOT NULL,
        [Ngay] date NOT NULL,
        [GioNgu] decimal(3,1) NOT NULL,
        [NangLuong] int NOT NULL,
        [DauCo] int NOT NULL,
        [ThoiDiem] datetime2 NOT NULL,
        CONSTRAINT [PK_CHECKIN_NGHI_NGOI] PRIMARY KEY ([MaCheckIn]),
        CONSTRAINT [CK_CHECKIN_NGHI_NGOI_GioNgu] CHECK ([GioNgu] BETWEEN 0 AND 16),
        CONSTRAINT [CK_CHECKIN_NGHI_NGOI_ThangDiem] CHECK ([NangLuong] BETWEEN 1 AND 5 AND [DauCo] BETWEEN 1 AND 5),
        CONSTRAINT [FK_CHECKIN_NGHI_NGOI_HOI_VIEN_MaHoiVien] FOREIGN KEY ([MaHoiVien]) REFERENCES [HOI_VIEN] ([MaHoiVien]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261218012906_ProgressRecovery'
)
BEGIN
    CREATE TABLE [THAM_SO_HE_THONG] (
        [MaThamSo] varchar(50) NOT NULL,
        [GiaTri] decimal(9,3) NOT NULL,
        [DonVi] nvarchar(20) NOT NULL,
        [MoTa] nvarchar(300) NOT NULL,
        [NguonThamKhao] nvarchar(500) NOT NULL,
        CONSTRAINT [PK_THAM_SO_HE_THONG] PRIMARY KEY ([MaThamSo])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261218012906_ProgressRecovery'
)
BEGIN
    CREATE UNIQUE INDEX [IX_CHECKIN_NGHI_NGOI_MaHoiVien_Ngay] ON [CHECKIN_NGHI_NGOI] ([MaHoiVien], [Ngay]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261218012906_ProgressRecovery'
)
BEGIN
    INSERT INTO THAM_SO_HE_THONG (MaThamSo, GiaTri, DonVi, MoTa, NguonThamKhao)
    SELECT v.MaThamSo, v.GiaTri, v.DonVi, v.MoTa, v.NguonThamKhao
    FROM (VALUES
        ('HE_SO_HIEP_GIAN_TIEP', 0.5, N'hiệp', N'Một hiệp tính cho nhóm cơ phụ của bài khi đếm số hiệp mỗi tuần',
         N'Pelland và cộng sự 2025, cách đếm "fractional" (preprint SportRxiv, chưa bình duyệt)'),
        ('NGU_IT_GIO', 6, N'giờ', N'Ngủ dưới mức này thì gợi ý tập nhẹ hơn', N'Quy ước đồ án'),
        ('DAU_CO_CAO', 4, N'điểm 1-5', N'Đau cơ từ mức này thì gợi ý tập nhẹ hơn', N'Quy ước đồ án'),
        ('HE_SO_LAM_MUOT_CAN_NANG', 0.3, N'hệ số', N'Hệ số làm mượt hàm mũ cho đường xu hướng cân nặng', N'Quy ước đồ án')
    ) v(MaThamSo, GiaTri, DonVi, MoTa, NguonThamKhao)
    WHERE NOT EXISTS (SELECT 1 FROM THAM_SO_HE_THONG t WHERE t.MaThamSo = v.MaThamSo);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261218012906_ProgressRecovery'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261218012906_ProgressRecovery', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261218065922_NutritionTables'
)
BEGIN
    CREATE TABLE [HO_SO_DINH_DUONG] (
        [MaHoiVien] int NOT NULL,
        [MucTieu] nvarchar(30) NOT NULL,
        [HeSoVanDong] decimal(18,2) NOT NULL,
        [NganSachNgayVnd] decimal(18,2) NOT NULL,
        [BenhThan] bit NOT NULL,
        [MangThai] bit NOT NULL,
        [ChoConBu] bit NOT NULL,
        [BenhNenKhac] bit NOT NULL,
        CONSTRAINT [PK_HO_SO_DINH_DUONG] PRIMARY KEY ([MaHoiVien]),
        CONSTRAINT [CK_HO_SO_DINH_DUONG_HeSoVanDong] CHECK ([HeSoVanDong] BETWEEN 1.2 AND 1.9),
        CONSTRAINT [CK_HO_SO_DINH_DUONG_MucTieu] CHECK ([MucTieu] IN (N'Giảm cân',N'Tăng cân',N'Duy trì',N'Tăng cơ giảm mỡ')),
        CONSTRAINT [CK_HO_SO_DINH_DUONG_NganSach] CHECK ([NganSachNgayVnd] > 0),
        CONSTRAINT [FK_HO_SO_DINH_DUONG_HOI_VIEN_MaHoiVien] FOREIGN KEY ([MaHoiVien]) REFERENCES [HOI_VIEN] ([MaHoiVien]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261218065922_NutritionTables'
)
BEGIN
    CREATE TABLE [MON_AN] (
        [MaMonAn] int NOT NULL IDENTITY,
        [TenMon] nvarchar(200) NOT NULL,
        [LoaiBua] varchar(12) NOT NULL,
        [CachCheBien] varchar(30) NOT NULL,
        CONSTRAINT [PK_MON_AN] PRIMARY KEY ([MaMonAn]),
        CONSTRAINT [CK_MON_AN_CachCheBien] CHECK ([CachCheBien] IN ('Luoc','Hap','ApChao','Canh','NoiChienKhongDau','Song')),
        CONSTRAINT [CK_MON_AN_LoaiBua] CHECK ([LoaiBua] IN ('Sang','Trua','Toi'))
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261218065922_NutritionTables'
)
BEGIN
    CREATE TABLE [NGUONG_AN_TOAN] (
        [MaNguong] varchar(50) NOT NULL,
        [GiaTri] decimal(18,2) NOT NULL,
        [DonVi] nvarchar(40) NOT NULL,
        [MucCanhBao] varchar(20) NOT NULL,
        [DieuKienApDung] varchar(50) NOT NULL,
        [Nguon] nvarchar(300) NOT NULL,
        CONSTRAINT [PK_NGUONG_AN_TOAN] PRIMARY KEY ([MaNguong]),
        CONSTRAINT [CK_NGUONG_AN_TOAN_GiaTri] CHECK ([GiaTri] >= 0),
        CONSTRAINT [CK_NGUONG_AN_TOAN_MucCanhBao] CHECK ([MucCanhBao] IN ('Reminder','Red','Info'))
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261218065922_NutritionTables'
)
BEGIN
    CREATE TABLE [NOI_BAN] (
        [MaNoiBan] int NOT NULL IDENTITY,
        [TenNoiBan] nvarchar(120) NOT NULL,
        [LoaiNoiBan] varchar(20) NOT NULL,
        [KhuVuc] nvarchar(100) NULL,
        CONSTRAINT [PK_NOI_BAN] PRIMARY KEY ([MaNoiBan]),
        CONSTRAINT [CK_NOI_BAN_Loai] CHECK ([LoaiNoiBan] IN ('SieuThi','TienLoi','BachHoa','Cho'))
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261218065922_NutritionTables'
)
BEGIN
    CREATE TABLE [THUC_PHAM] (
        [MaThucPham] int NOT NULL IDENTITY,
        [TenThucPham] nvarchar(200) NOT NULL,
        [NhomNOVA] int NOT NULL,
        [KcalMoi100G] decimal(18,2) NOT NULL,
        [ProteinGMoi100G] decimal(18,2) NOT NULL,
        [ChatBeoGMoi100G] decimal(18,2) NOT NULL,
        [ChatBeoBaoHoaGMoi100G] decimal(18,2) NOT NULL,
        [DuongTuDoGMoi100G] decimal(18,2) NOT NULL,
        [MuoiGMoi100G] decimal(18,2) NOT NULL,
        [LaThitDo] bit NOT NULL,
        [LaThitCheBien] bit NOT NULL,
        [LaCaNhieuThuyNgan] bit NOT NULL,
        [Nguon] nvarchar(300) NOT NULL,
        CONSTRAINT [PK_THUC_PHAM] PRIMARY KEY ([MaThucPham]),
        CONSTRAINT [CK_THUC_PHAM_DinhDuong] CHECK ([KcalMoi100G] >= 0 AND [ProteinGMoi100G] >= 0 AND [ChatBeoGMoi100G] >= 0 AND [ChatBeoBaoHoaGMoi100G] >= 0 AND [DuongTuDoGMoi100G] >= 0 AND [MuoiGMoi100G] >= 0),
        CONSTRAINT [CK_THUC_PHAM_NhomNOVA] CHECK ([NhomNOVA] BETWEEN 1 AND 4)
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261218065922_NutritionTables'
)
BEGIN
    CREATE TABLE [BUA_AN_GOI_Y] (
        [MaBuaAn] int NOT NULL IDENTITY,
        [MaHoiVien] int NOT NULL,
        [Ngay] date NOT NULL,
        [LoaiBua] varchar(12) NOT NULL,
        [MaMonAn] int NOT NULL,
        [TrangThai] varchar(12) NOT NULL DEFAULT 'GoiY',
        CONSTRAINT [PK_BUA_AN_GOI_Y] PRIMARY KEY ([MaBuaAn]),
        CONSTRAINT [CK_BUA_AN_GOI_Y_LoaiBua] CHECK ([LoaiBua] IN ('Sang','Trua','Toi')),
        CONSTRAINT [CK_BUA_AN_GOI_Y_TrangThai] CHECK ([TrangThai] IN ('GoiY','DaAn','AnKhac')),
        CONSTRAINT [FK_BUA_AN_GOI_Y_HOI_VIEN_MaHoiVien] FOREIGN KEY ([MaHoiVien]) REFERENCES [HOI_VIEN] ([MaHoiVien]) ON DELETE NO ACTION,
        CONSTRAINT [FK_BUA_AN_GOI_Y_MON_AN_MaMonAn] FOREIGN KEY ([MaMonAn]) REFERENCES [MON_AN] ([MaMonAn]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261218065922_NutritionTables'
)
BEGIN
    CREATE TABLE [CONG_THUC_MON] (
        [MaMonAn] int NOT NULL,
        [MaThucPham] int NOT NULL,
        [SoGram] decimal(18,2) NOT NULL,
        [SoTrung] decimal(18,2) NULL,
        [SoPhanCaNhieuThuyNgan] decimal(18,2) NULL,
        CONSTRAINT [PK_CONG_THUC_MON] PRIMARY KEY ([MaMonAn], [MaThucPham]),
        CONSTRAINT [CK_CONG_THUC_MON_SoGram] CHECK ([SoGram] > 0),
        CONSTRAINT [CK_CONG_THUC_MON_SoPhanCa] CHECK ([SoPhanCaNhieuThuyNgan] IS NULL OR [SoPhanCaNhieuThuyNgan] >= 0),
        CONSTRAINT [CK_CONG_THUC_MON_SoTrung] CHECK ([SoTrung] IS NULL OR [SoTrung] >= 0),
        CONSTRAINT [FK_CONG_THUC_MON_MON_AN_MaMonAn] FOREIGN KEY ([MaMonAn]) REFERENCES [MON_AN] ([MaMonAn]) ON DELETE NO ACTION,
        CONSTRAINT [FK_CONG_THUC_MON_THUC_PHAM_MaThucPham] FOREIGN KEY ([MaThucPham]) REFERENCES [THUC_PHAM] ([MaThucPham]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261218065922_NutritionTables'
)
BEGIN
    CREATE TABLE [GIA_RIENG_HOI_VIEN] (
        [MaHoiVien] int NOT NULL,
        [MaThucPham] int NOT NULL,
        [GiaVnd] decimal(18,2) NOT NULL,
        [KhoiLuongGram] decimal(18,2) NOT NULL,
        [NgayCapNhat] date NOT NULL,
        CONSTRAINT [PK_GIA_RIENG_HOI_VIEN] PRIMARY KEY ([MaHoiVien], [MaThucPham]),
        CONSTRAINT [CK_GIA_RIENG_HOI_VIEN_Gia] CHECK ([GiaVnd] > 0),
        CONSTRAINT [CK_GIA_RIENG_HOI_VIEN_KhoiLuong] CHECK ([KhoiLuongGram] > 0),
        CONSTRAINT [FK_GIA_RIENG_HOI_VIEN_HOI_VIEN_MaHoiVien] FOREIGN KEY ([MaHoiVien]) REFERENCES [HOI_VIEN] ([MaHoiVien]) ON DELETE NO ACTION,
        CONSTRAINT [FK_GIA_RIENG_HOI_VIEN_THUC_PHAM_MaThucPham] FOREIGN KEY ([MaThucPham]) REFERENCES [THUC_PHAM] ([MaThucPham]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261218065922_NutritionTables'
)
BEGIN
    CREATE TABLE [GIA_THUC_PHAM] (
        [MaGia] int NOT NULL IDENTITY,
        [MaThucPham] int NOT NULL,
        [MaNoiBan] int NOT NULL,
        [GiaVnd] decimal(18,2) NOT NULL,
        [KhoiLuongGram] decimal(18,2) NOT NULL,
        [NgayGhiNhan] date NOT NULL,
        [LaKhuyenMai] bit NOT NULL,
        [LaDuLieuMau] bit NOT NULL,
        [NguonUrl] nvarchar(1000) NULL,
        CONSTRAINT [PK_GIA_THUC_PHAM] PRIMARY KEY ([MaGia]),
        CONSTRAINT [CK_GIA_THUC_PHAM_Gia] CHECK ([GiaVnd] > 0),
        CONSTRAINT [CK_GIA_THUC_PHAM_KhoiLuong] CHECK ([KhoiLuongGram] > 0),
        CONSTRAINT [FK_GIA_THUC_PHAM_NOI_BAN_MaNoiBan] FOREIGN KEY ([MaNoiBan]) REFERENCES [NOI_BAN] ([MaNoiBan]) ON DELETE NO ACTION,
        CONSTRAINT [FK_GIA_THUC_PHAM_THUC_PHAM_MaThucPham] FOREIGN KEY ([MaThucPham]) REFERENCES [THUC_PHAM] ([MaThucPham]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261218065922_NutritionTables'
)
BEGIN
    CREATE UNIQUE INDEX [IX_BUA_AN_GOI_Y_MaHoiVien_Ngay_LoaiBua] ON [BUA_AN_GOI_Y] ([MaHoiVien], [Ngay], [LoaiBua]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261218065922_NutritionTables'
)
BEGIN
    CREATE INDEX [IX_BUA_AN_GOI_Y_MaMonAn] ON [BUA_AN_GOI_Y] ([MaMonAn]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261218065922_NutritionTables'
)
BEGIN
    CREATE INDEX [IX_CONG_THUC_MON_MaThucPham] ON [CONG_THUC_MON] ([MaThucPham]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261218065922_NutritionTables'
)
BEGIN
    CREATE INDEX [IX_GIA_RIENG_HOI_VIEN_MaThucPham] ON [GIA_RIENG_HOI_VIEN] ([MaThucPham]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261218065922_NutritionTables'
)
BEGIN
    CREATE INDEX [IX_GIA_THUC_PHAM_MaNoiBan] ON [GIA_THUC_PHAM] ([MaNoiBan]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261218065922_NutritionTables'
)
BEGIN
    CREATE UNIQUE INDEX [IX_GIA_THUC_PHAM_MaThucPham_MaNoiBan_NgayGhiNhan] ON [GIA_THUC_PHAM] ([MaThucPham], [MaNoiBan], [NgayGhiNhan]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261218065922_NutritionTables'
)
BEGIN
    CREATE INDEX [IX_GIA_THUC_PHAM_MaThucPham_NgayGhiNhan] ON [GIA_THUC_PHAM] ([MaThucPham], [NgayGhiNhan]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261218065922_NutritionTables'
)
BEGIN
    CREATE UNIQUE INDEX [IX_MON_AN_TenMon_LoaiBua] ON [MON_AN] ([TenMon], [LoaiBua]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261218065922_NutritionTables'
)
BEGIN
    CREATE UNIQUE INDEX [IX_NOI_BAN_TenNoiBan] ON [NOI_BAN] ([TenNoiBan]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261218065922_NutritionTables'
)
BEGIN
    CREATE UNIQUE INDEX [IX_THUC_PHAM_TenThucPham] ON [THUC_PHAM] ([TenThucPham]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261218065922_NutritionTables'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261218065922_NutritionTables', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261218074232_MemberFreezeRequest'
)
BEGIN
    ALTER TABLE [BAO_LUU] DROP CONSTRAINT [FK_BAO_LUU_NHAN_VIEN_MaNguoiTao];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261218074232_MemberFreezeRequest'
)
BEGIN
    DROP INDEX [IX_BAO_LUU_MaNguoiTao] ON [BAO_LUU];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261218074232_MemberFreezeRequest'
)
BEGIN
    DECLARE @var9 sysname;
    SELECT @var9 = [d].[name]
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[BAO_LUU]') AND [c].[name] = N'MaNguoiTao');
    IF @var9 IS NOT NULL EXEC(N'ALTER TABLE [BAO_LUU] DROP CONSTRAINT [' + @var9 + '];');
    ALTER TABLE [BAO_LUU] ALTER COLUMN [MaNguoiTao] int NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261218074232_MemberFreezeRequest'
)
BEGIN
    ALTER TABLE [BAO_LUU] ADD [MaHoiVienYeuCau] int NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261218074232_MemberFreezeRequest'
)
BEGIN
    CREATE INDEX [IX_BAO_LUU_MaHoiVienYeuCau] ON [BAO_LUU] ([MaHoiVienYeuCau]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261218074232_MemberFreezeRequest'
)
BEGIN
    CREATE INDEX [IX_BAO_LUU_MaNguoiTao] ON [BAO_LUU] ([MaNguoiTao]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261218074232_MemberFreezeRequest'
)
BEGIN
    EXEC(N'ALTER TABLE [BAO_LUU] ADD CONSTRAINT [CK_BAO_LUU_NguoiTao] CHECK (([MaNguoiTao] IS NULL AND [MaHoiVienYeuCau] IS NOT NULL) OR ([MaNguoiTao] IS NOT NULL AND [MaHoiVienYeuCau] IS NULL))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261218074232_MemberFreezeRequest'
)
BEGIN
    ALTER TABLE [BAO_LUU] ADD CONSTRAINT [FK_BAO_LUU_NHAN_VIEN_MaNguoiTao] FOREIGN KEY ([MaNguoiTao]) REFERENCES [NHAN_VIEN] ([MaNhanVien]) ON DELETE NO ACTION;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261218074232_MemberFreezeRequest'
)
BEGIN
    ALTER TABLE [BAO_LUU] ADD CONSTRAINT [FK_BAO_LUU_HOI_VIEN_MaHoiVienYeuCau] FOREIGN KEY ([MaHoiVienYeuCau]) REFERENCES [HOI_VIEN] ([MaHoiVien]) ON DELETE NO ACTION;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261218074232_MemberFreezeRequest'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261218074232_MemberFreezeRequest', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261218101227_MealPortion'
)
BEGIN
    ALTER TABLE [BUA_AN_GOI_Y] ADD [SoPhan] decimal(3,1) NOT NULL DEFAULT 1.0;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261218101227_MealPortion'
)
BEGIN
    EXEC(N'ALTER TABLE [BUA_AN_GOI_Y] ADD CONSTRAINT [CK_BUA_AN_GOI_Y_SoPhan] CHECK ([SoPhan] BETWEEN 0.5 AND 3)');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261218101227_MealPortion'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261218101227_MealPortion', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261219171452_Swarm19DailyCheckInAndAccount'
)
BEGIN
    DECLARE @var10 sysname;
    SELECT @var10 = [d].[name]
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[HOI_VIEN]') AND [c].[name] = N'SoDienThoai');
    IF @var10 IS NOT NULL EXEC(N'ALTER TABLE [HOI_VIEN] DROP CONSTRAINT [' + @var10 + '];');
    ALTER TABLE [HOI_VIEN] ALTER COLUMN [SoDienThoai] nvarchar(15) NOT NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261219171452_Swarm19DailyCheckInAndAccount'
)
BEGIN
    ALTER TABLE [CHECKIN_NGHI_NGOI] ADD [SucKhoe] varchar(10) NOT NULL DEFAULT 'Khoe';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261219171452_Swarm19DailyCheckInAndAccount'
)
BEGIN
    ALTER TABLE [CHECKIN_NGHI_NGOI] ADD [TamTrang] int NOT NULL DEFAULT 3;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261219171452_Swarm19DailyCheckInAndAccount'
)
BEGIN
    ALTER TABLE [CAI_DAT_HOI_VIEN] ADD [NgayHoanCheckIn] date NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261219171452_Swarm19DailyCheckInAndAccount'
)
BEGIN
    CREATE TABLE [CHECKIN_DAU_CO] (
        [MaCheckInDauCo] int NOT NULL IDENTITY,
        [MaCheckIn] int NOT NULL,
        [NhomCo] nvarchar(30) NOT NULL,
        [MucDau] int NOT NULL,
        CONSTRAINT [PK_CHECKIN_DAU_CO] PRIMARY KEY ([MaCheckInDauCo]),
        CONSTRAINT [CK_CHECKIN_DAU_CO_MucDau] CHECK ([MucDau] BETWEEN 1 AND 5),
        CONSTRAINT [CK_CHECKIN_DAU_CO_NhomCo] CHECK ([NhomCo] IN (N'Ngực',N'Lưng',N'Vai',N'Tay trước',N'Tay sau',N'Bụng',N'Mông',N'Đùi trước',N'Đùi sau',N'Bắp chân')),
        CONSTRAINT [FK_CHECKIN_DAU_CO_CHECKIN_NGHI_NGOI_MaCheckIn] FOREIGN KEY ([MaCheckIn]) REFERENCES [CHECKIN_NGHI_NGOI] ([MaCheckIn]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261219171452_Swarm19DailyCheckInAndAccount'
)
BEGIN
    CREATE TABLE [YEU_CAU_DAT_LAI_MAT_KHAU] (
        [MaYeuCau] int NOT NULL IDENTITY,
        [MaHoiVien] int NOT NULL,
        [SoDienThoai] nvarchar(15) NOT NULL,
        [TrangThai] varchar(20) NOT NULL DEFAULT 'ChoXuLy',
        [GhiChu] nvarchar(300) NULL,
        [NgayTao] datetime2 NOT NULL,
        [MaNhanVienXuLy] int NULL,
        [NgayXuLy] datetime2 NULL,
        CONSTRAINT [PK_YEU_CAU_DAT_LAI_MAT_KHAU] PRIMARY KEY ([MaYeuCau]),
        CONSTRAINT [CK_YEU_CAU_DAT_LAI_MAT_KHAU_SoDienThoai] CHECK ([SoDienThoai] LIKE '0[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'),
        CONSTRAINT [CK_YEU_CAU_DAT_LAI_MAT_KHAU_TrangThai] CHECK ([TrangThai] IN ('ChoXuLy','DaXuLy','TuChoi')),
        CONSTRAINT [FK_YEU_CAU_DAT_LAI_MAT_KHAU_HOI_VIEN_MaHoiVien] FOREIGN KEY ([MaHoiVien]) REFERENCES [HOI_VIEN] ([MaHoiVien]) ON DELETE NO ACTION,
        CONSTRAINT [FK_YEU_CAU_DAT_LAI_MAT_KHAU_NHAN_VIEN_MaNhanVienXuLy] FOREIGN KEY ([MaNhanVienXuLy]) REFERENCES [NHAN_VIEN] ([MaNhanVien]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261219171452_Swarm19DailyCheckInAndAccount'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_HOI_VIEN_SoDienThoai] ON [HOI_VIEN] ([SoDienThoai]) WHERE [LaHeThong] = 0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261219171452_Swarm19DailyCheckInAndAccount'
)
BEGIN
    EXEC(N'ALTER TABLE [HOI_VIEN] ADD CONSTRAINT [CK_HOI_VIEN_SoDienThoai] CHECK ([LaHeThong] = 1 OR [SoDienThoai] LIKE ''0[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'')');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261219171452_Swarm19DailyCheckInAndAccount'
)
BEGIN
    EXEC(N'ALTER TABLE [CHECKIN_NGHI_NGOI] ADD CONSTRAINT [CK_CHECKIN_NGHI_NGOI_SucKhoe] CHECK ([SucKhoe] IN (''Khoe'',''Met'',''Om''))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261219171452_Swarm19DailyCheckInAndAccount'
)
BEGIN
    EXEC(N'ALTER TABLE [CHECKIN_NGHI_NGOI] ADD CONSTRAINT [CK_CHECKIN_NGHI_NGOI_TamTrang] CHECK ([TamTrang] BETWEEN 1 AND 5)');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261219171452_Swarm19DailyCheckInAndAccount'
)
BEGIN
    CREATE UNIQUE INDEX [IX_CHECKIN_DAU_CO_MaCheckIn_NhomCo] ON [CHECKIN_DAU_CO] ([MaCheckIn], [NhomCo]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261219171452_Swarm19DailyCheckInAndAccount'
)
BEGIN
    CREATE INDEX [IX_YEU_CAU_DAT_LAI_MAT_KHAU_MaHoiVien] ON [YEU_CAU_DAT_LAI_MAT_KHAU] ([MaHoiVien]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261219171452_Swarm19DailyCheckInAndAccount'
)
BEGIN
    CREATE INDEX [IX_YEU_CAU_DAT_LAI_MAT_KHAU_MaNhanVienXuLy] ON [YEU_CAU_DAT_LAI_MAT_KHAU] ([MaNhanVienXuLy]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261219171452_Swarm19DailyCheckInAndAccount'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_YEU_CAU_DAT_LAI_MAT_KHAU_SoDienThoai_ChoXuLy] ON [YEU_CAU_DAT_LAI_MAT_KHAU] ([SoDienThoai]) WHERE [TrangThai] = ''ChoXuLy''');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261219171452_Swarm19DailyCheckInAndAccount'
)
BEGIN
    CREATE INDEX [IX_YEU_CAU_DAT_LAI_MAT_KHAU_SoDienThoai_NgayTao] ON [YEU_CAU_DAT_LAI_MAT_KHAU] ([SoDienThoai], [NgayTao]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261219171452_Swarm19DailyCheckInAndAccount'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261219171452_Swarm19DailyCheckInAndAccount', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261220052421_StaffPinAndShiftRoster'
)
BEGIN
    ALTER TABLE [NHAN_VIEN] ADD [CaPhuTrach] varchar(10) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261220052421_StaffPinAndShiftRoster'
)
BEGIN
    ALTER TABLE [AspNetUsers] ADD [MaPinHash] varchar(64) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261220052421_StaffPinAndShiftRoster'
)
BEGIN
    CREATE TABLE [NHAN_SU] (
        [MaNhanSu] int NOT NULL IDENTITY,
        [HoTen] nvarchar(200) NOT NULL,
        [SoDienThoai] varchar(15) NOT NULL,
        [DangLam] bit NOT NULL DEFAULT CAST(1 AS bit),
        CONSTRAINT [PK_NHAN_SU] PRIMARY KEY ([MaNhanSu]),
        CONSTRAINT [CK_NHAN_SU_SoDienThoai] CHECK ([SoDienThoai] LIKE '0[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]')
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261220052421_StaffPinAndShiftRoster'
)
BEGIN
    CREATE TABLE [NHAT_KY_DANG_NHAP] (
        [Ma] int NOT NULL IDENTITY,
        [ThoiDiem] datetime2 NOT NULL,
        [DiaChiIp] varchar(64) NOT NULL,
        [VaiTro] varchar(20) NOT NULL,
        [KetQua] varchar(20) NOT NULL,
        [MaTaiKhoan] int NULL,
        [NgoaiCa] bit NOT NULL,
        CONSTRAINT [PK_NHAT_KY_DANG_NHAP] PRIMARY KEY ([Ma]),
        CONSTRAINT [CK_NHAT_KY_DANG_NHAP_KetQua] CHECK ([KetQua] IN ('ThanhCong','SaiMa','BiKhoa','DangXuat')),
        CONSTRAINT [CK_NHAT_KY_DANG_NHAP_VaiTro] CHECK ([VaiTro] IN ('QuanLy','NhanVien')),
        CONSTRAINT [FK_NHAT_KY_DANG_NHAP_AspNetUsers_MaTaiKhoan] FOREIGN KEY ([MaTaiKhoan]) REFERENCES [AspNetUsers] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261220052421_StaffPinAndShiftRoster'
)
BEGIN
    CREATE TABLE [LICH_PHAN_CA] (
        [MaLich] int NOT NULL IDENTITY,
        [Ngay] date NOT NULL,
        [Ca] varchar(10) NOT NULL,
        [MaNhanSu] int NOT NULL,
        CONSTRAINT [PK_LICH_PHAN_CA] PRIMARY KEY ([MaLich]),
        CONSTRAINT [CK_LICH_PHAN_CA_Ca] CHECK ([Ca] IN ('Sang','Chieu')),
        CONSTRAINT [FK_LICH_PHAN_CA_NHAN_SU_MaNhanSu] FOREIGN KEY ([MaNhanSu]) REFERENCES [NHAN_SU] ([MaNhanSu]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261220052421_StaffPinAndShiftRoster'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_NHAN_VIEN_CaPhuTrach] ON [NHAN_VIEN] ([CaPhuTrach]) WHERE [CaPhuTrach] IS NOT NULL');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261220052421_StaffPinAndShiftRoster'
)
BEGIN
    EXEC(N'ALTER TABLE [NHAN_VIEN] ADD CONSTRAINT [CK_NHAN_VIEN_CaPhuTrach] CHECK ([CaPhuTrach] IS NULL OR [CaPhuTrach] IN (''Sang'',''Chieu''))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261220052421_StaffPinAndShiftRoster'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_AspNetUsers_MaPinHash] ON [AspNetUsers] ([MaPinHash]) WHERE [MaPinHash] IS NOT NULL');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261220052421_StaffPinAndShiftRoster'
)
BEGIN
    EXEC(N'ALTER TABLE [AspNetUsers] ADD CONSTRAINT [CK_AspNetUsers_MaPinHash] CHECK ([MaPinHash] IS NULL OR (LEN([MaPinHash]) = 64 AND [MaPinHash] NOT LIKE ''%[^0-9A-Fa-f]%''))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261220052421_StaffPinAndShiftRoster'
)
BEGIN
    CREATE INDEX [IX_LICH_PHAN_CA_MaNhanSu] ON [LICH_PHAN_CA] ([MaNhanSu]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261220052421_StaffPinAndShiftRoster'
)
BEGIN
    CREATE UNIQUE INDEX [IX_LICH_PHAN_CA_Ngay_Ca] ON [LICH_PHAN_CA] ([Ngay], [Ca]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261220052421_StaffPinAndShiftRoster'
)
BEGIN
    CREATE UNIQUE INDEX [IX_NHAN_SU_SoDienThoai] ON [NHAN_SU] ([SoDienThoai]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261220052421_StaffPinAndShiftRoster'
)
BEGIN
    CREATE INDEX [IX_NHAT_KY_DANG_NHAP_Ip_VaiTro_ThoiDiem] ON [NHAT_KY_DANG_NHAP] ([DiaChiIp], [VaiTro], [ThoiDiem]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261220052421_StaffPinAndShiftRoster'
)
BEGIN
    CREATE INDEX [IX_NHAT_KY_DANG_NHAP_MaTaiKhoan] ON [NHAT_KY_DANG_NHAP] ([MaTaiKhoan]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261220052421_StaffPinAndShiftRoster'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261220052421_StaffPinAndShiftRoster', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221063136_AiRulesV11'
)
BEGIN
    DECLARE @SquatId int = (SELECT TOP 1 MaBaiTap FROM BAI_TAP WHERE TenBaiTap = N'Squat');
    IF @SquatId IS NOT NULL
    BEGIN
        UPDATE CAU_HINH_AI_BAI_TAP
        SET PhienBanLuat = N'luat-1.1',
            HuongDanDatMay = N'Đặt máy ngang hông, cách 2 đến 3 mét. Đứng nghiêng hoặc chéo 45° so với camera, thấy cả người từ đầu đến bàn chân, đủ sáng.',
            NhacThuLai = N'Chưa đếm được lần nào. Đứng nghiêng hoặc chéo 45°, thấy toàn thân từ đầu đến bàn chân rồi thử lại.'
        WHERE MaBaiTap = @SquatId;

        UPDATE DANH_MUC_LOI_AI
        SET NguongMax = 0.0450
        WHERE MaLoi = 'SQ-HEEL';

        INSERT INTO DANH_MUC_LOI_AI
            (MaLoi, MaBaiTap, ThuTu, TenLoi, ChiSo, DonVi, NguongMin, NguongMax, MucDo, LoiKhuyen, CauDat, ChiSoGoc, SoRepGop, SoRepToiThieu, NguonThamKhao)
        SELECT v.MaLoi, @SquatId, v.ThuTu, v.TenLoi, v.ChiSo, v.DonVi, v.NguongMin, v.NguongMax, v.MucDo, v.LoiKhuyen, v.CauDat, NULL, 1, 2, v.NguonThamKhao
        FROM (VALUES
            ('SQ-KNEE-FORWARD', 6, N'Đầu gối đẩy quá mũi chân', 'kneeOverToeRatio', N'', CAST(NULL AS decimal(9,4)), CAST(0.1200 AS decimal(9,4)), 1,
             N'Đẩy hông ra sau trước khi gập gối, giữ trọng tâm ở giữa bàn chân.',
             N'Đầu gối giữ ổn định theo trục bàn chân.',
             N'NSCA Essentials of Strength Training and Conditioning; quy ước đồ án'),
            ('SQ-STANCE', 7, N'Chân chưa rộng bằng vai', 'stanceWidthRatio', N'', CAST(0.8500 AS decimal(9,4)), CAST(NULL AS decimal(9,4)), 1,
             N'Mở hai bàn chân rộng bằng hoặc nhỉnh hơn vai một chút, mũi chân hơi chếch ra ngoài.',
             N'Khoảng cách hai bàn chân ổn định.',
             N'NSCA Squat technique guidelines; quy ước đồ án'),
            ('SQ-VALGUS', 8, N'Đầu gối chụm vào trong', 'kneeValgusRatio', N'', CAST(0.8200 AS decimal(9,4)), CAST(NULL AS decimal(9,4)), 2,
             N'Chủ động mở gối theo hướng mũi chân khi xuống và đẩy lên.',
             N'Đầu gối giữ thẳng trục, không chụm vào trong.',
             N'NASM Overhead Squat Assessment (knee valgus); quy ước đồ án')
        ) v(MaLoi, ThuTu, TenLoi, ChiSo, DonVi, NguongMin, NguongMax, MucDo, LoiKhuyen, CauDat, NguonThamKhao)
        WHERE NOT EXISTS (SELECT 1 FROM DANH_MUC_LOI_AI d WHERE d.MaLoi = v.MaLoi);
    END
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221063136_AiRulesV11'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261221063136_AiRulesV11', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221063621_NutritionMacrosAndBudgetBuffer'
)
BEGIN
    ALTER TABLE [THUC_PHAM] ADD [CarbGMoi100G] decimal(18,2) NOT NULL DEFAULT 0.0;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221063621_NutritionMacrosAndBudgetBuffer'
)
BEGIN
    ALTER TABLE [THUC_PHAM] ADD [ChatXoGMoi100G] decimal(18,2) NOT NULL DEFAULT 0.0;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221063621_NutritionMacrosAndBudgetBuffer'
)
BEGIN
    ALTER TABLE [THUC_PHAM] ADD [KaliMgMoi100G] decimal(18,2) NOT NULL DEFAULT 0.0;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221063621_NutritionMacrosAndBudgetBuffer'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261221063621_NutritionMacrosAndBudgetBuffer', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221063655_NutritionViChatCheck'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261221063655_NutritionViChatCheck', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221104352_NutritionFoodCategory'
)
BEGIN
    ALTER TABLE [THUC_PHAM] ADD [NhomThucPham] varchar(30) NOT NULL DEFAULT 'ThitCa';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221104352_NutritionFoodCategory'
)
BEGIN
    EXEC(N'ALTER TABLE [THUC_PHAM] ADD CONSTRAINT [CK_THUC_PHAM_Nhom] CHECK ([NhomThucPham] IN (''ThitCa'',''TrungSuaDau'',''TinhBot'',''RauCu'',''TraiCay'',''ChatBeoHat''))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261221104352_NutritionFoodCategory'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261221104352_NutritionFoodCategory', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223125216_GoodsUnitWithoutNumber'
)
BEGIN
    UPDATE [HANG_HOA] SET [DonViTinh] = LTRIM(STUFF([DonViTinh], 1, 2, N'')) WHERE [DonViTinh] LIKE N'1 _%';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223125216_GoodsUnitWithoutNumber'
)
BEGIN
    EXEC(N'ALTER TABLE [HANG_HOA] ADD CONSTRAINT [CK_HANG_HOA_DonViTinh] CHECK ([DonViTinh] NOT LIKE N''[0-9]%'')');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223125216_GoodsUnitWithoutNumber'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261223125216_GoodsUnitWithoutNumber', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223145958_BusinessDomainsAndProfileLists'
)
BEGIN
    ALTER TABLE [LICH_SU_CHECKIN] ADD [LyDoVaoLai] nvarchar(200) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223145958_BusinessDomainsAndProfileLists'
)
BEGIN
    ALTER TABLE [HO_SO_TAP_LUYEN] ADD [DaKhaiBaoDungCu] bit NOT NULL DEFAULT CAST(0 AS bit);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223145958_BusinessDomainsAndProfileLists'
)
BEGIN
    DECLARE @var11 sysname;
    SELECT @var11 = [d].[name]
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[CA_LAM]') AND [c].[name] = N'ChenhLech');
    IF @var11 IS NOT NULL EXEC(N'ALTER TABLE [CA_LAM] DROP CONSTRAINT [' + @var11 + '];');
    ALTER TABLE [CA_LAM] DROP COLUMN [ChenhLech];
    EXEC(N'ALTER TABLE [CA_LAM] ADD [ChenhLech] AS [TienMatThucDem] - [TienMatHeThong] PERSISTED');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223145958_BusinessDomainsAndProfileLists'
)
BEGIN
    CREATE TABLE [HO_SO_DUNG_CU] (
        [MaHoSo] int NOT NULL,
        [MaDungCu] nvarchar(30) NOT NULL,
        CONSTRAINT [PK_HO_SO_DUNG_CU] PRIMARY KEY ([MaHoSo], [MaDungCu]),
        CONSTRAINT [CK_HO_SO_DUNG_CU_MaDungCu] CHECK ([MaDungCu] IN (N'Dumbbell', N'Barbell', N'Machine', N'Cable', N'PullUpBar')),
        CONSTRAINT [FK_HO_SO_DUNG_CU_HO_SO_TAP_LUYEN_MaHoSo] FOREIGN KEY ([MaHoSo]) REFERENCES [HO_SO_TAP_LUYEN] ([MaHoSo]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223145958_BusinessDomainsAndProfileLists'
)
BEGIN
    CREATE TABLE [HO_SO_NHOM_CO_UU_TIEN] (
        [MaHoSo] int NOT NULL,
        [NhomCo] nvarchar(20) NOT NULL,
        CONSTRAINT [PK_HO_SO_NHOM_CO_UU_TIEN] PRIMARY KEY ([MaHoSo], [NhomCo]),
        CONSTRAINT [CK_HO_SO_NHOM_CO_NhomCo] CHECK ([NhomCo] IN (N'Ngực', N'Lưng', N'Vai', N'Tay trước', N'Tay sau', N'Bụng', N'Mông', N'Đùi trước', N'Đùi sau', N'Bắp chân')),
        CONSTRAINT [FK_HO_SO_NHOM_CO_UU_TIEN_HO_SO_TAP_LUYEN_MaHoSo] FOREIGN KEY ([MaHoSo]) REFERENCES [HO_SO_TAP_LUYEN] ([MaHoSo]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223145958_BusinessDomainsAndProfileLists'
)
BEGIN
    UPDATE CA_LAM SET TienMatThucDem = 0, GhiChu = N'Dữ liệu mẫu' WHERE TienMatThucDem < 0 AND GhiChu LIKE N'Dữ liệu mẫu%';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223145958_BusinessDomainsAndProfileLists'
)
BEGIN
    UPDATE HO_SO_TAP_LUYEN SET DaKhaiBaoDungCu = 1 WHERE DungCu IS NOT NULL;
    INSERT HO_SO_DUNG_CU (MaHoSo, MaDungCu)
    SELECT DISTINCT h.MaHoSo, LTRIM(RTRIM(s.value)) FROM HO_SO_TAP_LUYEN h CROSS APPLY STRING_SPLIT(h.DungCu, ',') s WHERE LTRIM(RTRIM(s.value)) <> '';
    INSERT HO_SO_NHOM_CO_UU_TIEN (MaHoSo, NhomCo)
    SELECT DISTINCT h.MaHoSo, LTRIM(RTRIM(s.value)) FROM HO_SO_TAP_LUYEN h CROSS APPLY STRING_SPLIT(h.NhomCoUuTien, ',') s WHERE LTRIM(RTRIM(s.value)) <> '';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223145958_BusinessDomainsAndProfileLists'
)
BEGIN
    DECLARE @var12 sysname;
    SELECT @var12 = [d].[name]
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[HO_SO_TAP_LUYEN]') AND [c].[name] = N'DungCu');
    IF @var12 IS NOT NULL EXEC(N'ALTER TABLE [HO_SO_TAP_LUYEN] DROP CONSTRAINT [' + @var12 + '];');
    ALTER TABLE [HO_SO_TAP_LUYEN] DROP COLUMN [DungCu];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223145958_BusinessDomainsAndProfileLists'
)
BEGIN
    DECLARE @var13 sysname;
    SELECT @var13 = [d].[name]
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[HO_SO_TAP_LUYEN]') AND [c].[name] = N'NhomCoUuTien');
    IF @var13 IS NOT NULL EXEC(N'ALTER TABLE [HO_SO_TAP_LUYEN] DROP CONSTRAINT [' + @var13 + '];');
    ALTER TABLE [HO_SO_TAP_LUYEN] DROP COLUMN [NhomCoUuTien];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223145958_BusinessDomainsAndProfileLists'
)
BEGIN
    EXEC(N'ALTER TABLE [THIET_BI] ADD CONSTRAINT [CK_THIET_BI_TrangThai] CHECK ([TrangThai] IN (N''HoatDong'', N''DangBaoTri'', N''NgungSuDung''))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223145958_BusinessDomainsAndProfileLists'
)
BEGIN
    EXEC(N'ALTER TABLE [THANH_TOAN] ADD CONSTRAINT [CK_THANH_TOAN_PhuongThuc] CHECK ([PhuongThuc] IN (N''TienMat'', N''QR''))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223145958_BusinessDomainsAndProfileLists'
)
BEGIN
    EXEC(N'ALTER TABLE [THANH_TOAN] ADD CONSTRAINT [CK_THANH_TOAN_TrangThai] CHECK ([TrangThai] IN (N''ChoThanhToan'', N''ThanhCong'', N''ThatBai''))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223145958_BusinessDomainsAndProfileLists'
)
BEGIN
    EXEC(N'ALTER TABLE [PHIEU_NHAP_XUAT_KHO] ADD CONSTRAINT [CK_PHIEU_KHO_LoaiPhieu] CHECK ([LoaiPhieu] IN (N''Nhap'', N''Xuat'', N''Ban''))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223145958_BusinessDomainsAndProfileLists'
)
BEGIN
    EXEC(N'ALTER TABLE [PHIEU_NHAP_XUAT_KHO] ADD CONSTRAINT [CK_PHIEU_KHO_TrangThai] CHECK ([TrangThai] IN (N''BanNhap'', N''DangXacNhan'', N''DaXacNhan'', N''ChoThanhToan'', N''DaHuy''))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223145958_BusinessDomainsAndProfileLists'
)
BEGIN
    EXEC(N'ALTER TABLE [NHAN_VIEN] ADD CONSTRAINT [CK_NHAN_VIEN_TrangThai] CHECK ([TrangThai] IN (N''HoatDong'', N''NgungHoatDong''))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223145958_BusinessDomainsAndProfileLists'
)
BEGIN
    EXEC(N'ALTER TABLE [LICH_SU_CHECKIN] ADD CONSTRAINT [CK_CHECKIN_LyDoVaoLai] CHECK ([LyDoVaoLai] IS NULL OR ([PhuongThuc] = N''ThuCong'' AND LEN([LyDoVaoLai]) > 0))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223145958_BusinessDomainsAndProfileLists'
)
BEGIN
    EXEC(N'ALTER TABLE [LICH_SU_CHECKIN] ADD CONSTRAINT [CK_CHECKIN_NhanDienThatBai] CHECK ([TrangThai] <> N''NhanDienThatBai'' OR [PhuongThuc] = N''KhuonMat'')');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223145958_BusinessDomainsAndProfileLists'
)
BEGIN
    EXEC(N'ALTER TABLE [LICH_SU_CHECKIN] ADD CONSTRAINT [CK_CHECKIN_PhuongThuc] CHECK ([PhuongThuc] IN (N''ThuCong'', N''MaQR'', N''KhuonMat''))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223145958_BusinessDomainsAndProfileLists'
)
BEGIN
    EXEC(N'ALTER TABLE [LICH_SU_CHECKIN] ADD CONSTRAINT [CK_CHECKIN_TrangThai] CHECK ([TrangThai] IN (N''ThanhCong'', N''NhanDienThatBai''))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223145958_BusinessDomainsAndProfileLists'
)
BEGIN
    EXEC(N'ALTER TABLE [KHUYEN_MAI] ADD CONSTRAINT [CK_KHUYEN_MAI_TrangThai] CHECK ([TrangThai] IN (N''HoatDong'', N''DaDung''))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223145958_BusinessDomainsAndProfileLists'
)
BEGIN
    EXEC(N'ALTER TABLE [KE_HOACH_TAP_LUYEN] ADD CONSTRAINT [CK_KE_HOACH_TrangThai] CHECK ([TrangThai] IN (N''DeXuat'', N''DangApDung'', N''DaKetThuc''))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223145958_BusinessDomainsAndProfileLists'
)
BEGIN
    EXEC(N'ALTER TABLE [HOI_VIEN] ADD CONSTRAINT [CK_HOI_VIEN_GioiTinh] CHECK ([GioiTinh] IN (N''Nam'', N''Nữ'', N''Khác''))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223145958_BusinessDomainsAndProfileLists'
)
BEGIN
    EXEC(N'ALTER TABLE [HOI_VIEN] ADD CONSTRAINT [CK_HOI_VIEN_TrangThai] CHECK ([TrangThai] IN (N''HoatDong'', N''NgungHoatDong''))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223145958_BusinessDomainsAndProfileLists'
)
BEGIN
    EXEC(N'ALTER TABLE [HO_SO_TAP_LUYEN] ADD CONSTRAINT [CK_HO_SO_NoiTap] CHECK ([NoiTap] IN (N''PhongGym'', N''TaiNha''))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223145958_BusinessDomainsAndProfileLists'
)
BEGIN
    EXEC(N'ALTER TABLE [HO_SO_TAP_LUYEN] ADD CONSTRAINT [CK_HO_SO_TrinhDo] CHECK ([TrinhDo] IN (N''Mới bắt đầu'', N''Trung bình'', N''Nâng cao''))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223145958_BusinessDomainsAndProfileLists'
)
BEGIN
    EXEC(N'ALTER TABLE [HANG_HOA] ADD CONSTRAINT [CK_HANG_HOA_TrangThai] CHECK ([TrangThai] IN (N''HoatDong'', N''NgungHoatDong''))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223145958_BusinessDomainsAndProfileLists'
)
BEGIN
    EXEC(N'ALTER TABLE [GOI_TAP] ADD CONSTRAINT [CK_GOI_TAP_TrangThai] CHECK ([TrangThai] IN (N''HoatDong'', N''NgungHoatDong''))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223145958_BusinessDomainsAndProfileLists'
)
BEGIN
    EXEC(N'ALTER TABLE [DANG_KY_GOI_TAP] ADD CONSTRAINT [CK_DANG_KY_TrangThai] CHECK ([TrangThai] IN (N''ChoThanhToan'', N''HieuLuc'', N''DaHuy''))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223145958_BusinessDomainsAndProfileLists'
)
BEGIN
    EXEC(N'ALTER TABLE [CA_LAM] ADD CONSTRAINT [CK_CA_LAM_GhiChu] CHECK ([TienMatThucDem] = [TienMatHeThong] OR LEN(ISNULL([GhiChu], N'''')) > 0)');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223145958_BusinessDomainsAndProfileLists'
)
BEGIN
    EXEC(N'ALTER TABLE [CA_LAM] ADD CONSTRAINT [CK_CA_LAM_SoTien] CHECK ([TienMatHeThong] >= 0 AND [TienMatThucDem] >= 0 AND [QrHeThong] >= 0)');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223145958_BusinessDomainsAndProfileLists'
)
BEGIN
    EXEC(N'ALTER TABLE [CA_LAM] ADD CONSTRAINT [CK_CA_LAM_ThoiGian] CHECK ([DenLuc] > [TuLuc])');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223145958_BusinessDomainsAndProfileLists'
)
BEGIN
    EXEC(N'ALTER TABLE [BUOI_TAP] ADD CONSTRAINT [CK_BUOI_TAP_TrangThai] CHECK ([TrangThai] IN (N''DaLenLich'', N''HoanThanh''))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223145958_BusinessDomainsAndProfileLists'
)
BEGIN
    EXEC(N'ALTER TABLE [BAO_LUU] ADD CONSTRAINT [CK_BAO_LUU_TrangThai] CHECK ([TrangThai] IN (N''ChoDuyet'', N''DaDuyet'', N''TuChoi''))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223145958_BusinessDomainsAndProfileLists'
)
BEGIN
    EXEC(N'ALTER TABLE [BAI_TAP] ADD CONSTRAINT [CK_BAI_TAP_DungCu] CHECK ([DungCu] IN (N''Dumbbell'', N''Barbell'', N''Machine'', N''Cable'', N''PullUpBar''))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223145958_BusinessDomainsAndProfileLists'
)
BEGIN
    EXEC(N'ALTER TABLE [BAI_TAP] ADD CONSTRAINT [CK_BAI_TAP_NhomCoChinh] CHECK ([NhomCoChinh] IN (N''Ngực'', N''Lưng'', N''Vai'', N''Tay trước'', N''Tay sau'', N''Bụng'', N''Mông'', N''Đùi trước'', N''Đùi sau'', N''Bắp chân''))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223145958_BusinessDomainsAndProfileLists'
)
BEGIN
    EXEC(N'ALTER TABLE [AspNetUsers] ADD CONSTRAINT [CK_AspNetUsers_TrangThai] CHECK ([TrangThai] IN (N''HoatDong'', N''NgungHoatDong''))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223145958_BusinessDomainsAndProfileLists'
)
BEGIN
    UPDATE BAI_TAP SET HoTroAI = 0 WHERE TenBaiTap = N'Push-up';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261223145958_BusinessDomainsAndProfileLists'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261223145958_BusinessDomainsAndProfileLists', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261226035505_AiRepDetailsAndGoalDeadline'
)
BEGIN
    ALTER TABLE [KET_QUA_PHAN_TICH_AI] ADD [NoiDau] nvarchar(30) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261226035505_AiRepDetailsAndGoalDeadline'
)
BEGIN
    ALTER TABLE [KET_QUA_PHAN_TICH_AI] ADD [NoiMoi] nvarchar(30) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261226035505_AiRepDetailsAndGoalDeadline'
)
BEGIN
    ALTER TABLE [HO_SO_TAP_LUYEN] ADD [HanMucTieu] date NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261226035505_AiRepDetailsAndGoalDeadline'
)
BEGIN
    CREATE TABLE [CHI_TIET_LAN_TAP_AI] (
        [MaPhanTich] int NOT NULL,
        [LanThu] int NOT NULL,
        [GocGoi] decimal(4,1) NOT NULL,
        [GocThan] decimal(4,1) NULL,
        [TiLeNhacGot] decimal(5,4) NULL,
        [GiayXuong] decimal(5,2) NOT NULL,
        [Dat] bit NOT NULL,
        CONSTRAINT [PK_CHI_TIET_LAN_TAP_AI] PRIMARY KEY ([MaPhanTich], [LanThu]),
        CONSTRAINT [CK_LAN_TAP_AI_GiayXuong] CHECK ([GiayXuong] >= 0),
        CONSTRAINT [CK_LAN_TAP_AI_GocGoi] CHECK ([GocGoi] BETWEEN 0 AND 180),
        CONSTRAINT [CK_LAN_TAP_AI_GocThan] CHECK ([GocThan] IS NULL OR [GocThan] BETWEEN 0 AND 180),
        CONSTRAINT [CK_LAN_TAP_AI_LanThu] CHECK ([LanThu] BETWEEN 1 AND 500),
        CONSTRAINT [CK_LAN_TAP_AI_TiLeNhacGot] CHECK ([TiLeNhacGot] IS NULL OR [TiLeNhacGot] >= 0),
        CONSTRAINT [FK_CHI_TIET_LAN_TAP_AI_KET_QUA_PHAN_TICH_AI_MaPhanTich] FOREIGN KEY ([MaPhanTich]) REFERENCES [KET_QUA_PHAN_TICH_AI] ([MaPhanTich]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261226035505_AiRepDetailsAndGoalDeadline'
)
BEGIN
    EXEC(N'ALTER TABLE [KET_QUA_PHAN_TICH_AI] ADD CONSTRAINT [CK_AI_NoiDau] CHECK ([NoiDau] IS NULL OR [NoiDau] IN (N''Không đau'', N''Đầu gối'', N''Lưng dưới'', N''Hông'', N''Cổ chân'', N''Nơi khác''))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261226035505_AiRepDetailsAndGoalDeadline'
)
BEGIN
    EXEC(N'ALTER TABLE [KET_QUA_PHAN_TICH_AI] ADD CONSTRAINT [CK_AI_NoiMoi] CHECK ([NoiMoi] IS NULL OR [NoiMoi] IN (N''Đùi trước'', N''Mông'', N''Lưng dưới'', N''Chưa thấy mỏi''))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261226035505_AiRepDetailsAndGoalDeadline'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261226035505_AiRepDetailsAndGoalDeadline', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261226072254_SquatCountAngle'
)
BEGIN
    UPDATE c SET PhienBanLuat = N'luat-1.2', GocXuong = 130
    FROM CAU_HINH_AI_BAI_TAP c JOIN BAI_TAP b ON b.MaBaiTap = c.MaBaiTap
    WHERE b.TenBaiTap = N'Squat' AND c.PhienBanLuat = N'luat-1.1';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261226072254_SquatCountAngle'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261226072254_SquatCountAngle', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261226191427_OnlyOneAndThreeMonthPackages'
)
BEGIN
    ALTER TABLE [GOI_TAP] DROP CONSTRAINT [CK_GOI_TAP_ThoiHan];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261226191427_OnlyOneAndThreeMonthPackages'
)
BEGIN
    ALTER TABLE [BAO_LUU] DROP CONSTRAINT [CK_BAO_LUU_SoNgay];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261226191427_OnlyOneAndThreeMonthPackages'
)
BEGIN
    UPDATE d SET NgayKetThuc = DATEADD(day, 7 - b.SoNgay, d.NgayKetThuc)
    FROM DANG_KY_GOI_TAP d JOIN BAO_LUU b ON b.MaDangKy = d.MaDangKy
    WHERE b.TrangThai = N'DaDuyet' AND b.SoNgay > 7;
    UPDATE BAO_LUU SET SoNgay = 7 WHERE SoNgay > 7;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261226191427_OnlyOneAndThreeMonthPackages'
)
BEGIN
    EXEC(N'ALTER TABLE [GOI_TAP] ADD CONSTRAINT [CK_GOI_TAP_ThoiHan] CHECK ([ThoiHanThang] IN (1, 3) OR ([ThoiHanThang] = 0 AND ISNULL([ThoiHanNgay], 0) = 1))');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261226191427_OnlyOneAndThreeMonthPackages'
)
BEGIN
    EXEC(N'ALTER TABLE [BAO_LUU] ADD CONSTRAINT [CK_BAO_LUU_SoNgay] CHECK ([SoNgay] BETWEEN 1 AND 7)');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261226191427_OnlyOneAndThreeMonthPackages'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261226191427_OnlyOneAndThreeMonthPackages', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261227110731_SquatRulesV13'
)
BEGIN
    UPDATE c
    SET PhienBanLuat = N'luat-1.3', GocDung = 150,
        HuongDanDatMay = N'Đặt máy ngang hông, cách 2 đến 3 mét. Đứng nghiêng so với camera, thấy cả người từ đầu đến bàn chân, đủ sáng.',
        NhacThuLai = N'Chưa đếm được lần nào. Đứng nghiêng, thấy toàn thân từ đầu đến bàn chân rồi thử lại.'
    FROM CAU_HINH_AI_BAI_TAP c JOIN BAI_TAP b ON b.MaBaiTap = c.MaBaiTap
    WHERE b.TenBaiTap = N'Squat' AND c.PhienBanLuat = N'luat-1.2';
    UPDATE l SET NguongMax = 0.1500
    FROM DANH_MUC_LOI_AI l JOIN CAU_HINH_AI_BAI_TAP c ON c.MaBaiTap = l.MaBaiTap
    WHERE l.MaLoi = 'SQ-HEEL' AND c.PhienBanLuat = N'luat-1.3';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261227110731_SquatRulesV13'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261227110731_SquatRulesV13', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261227112752_AiRepPaceOptional'
)
BEGIN
    DECLARE @var14 sysname;
    SELECT @var14 = [d].[name]
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[CHI_TIET_LAN_TAP_AI]') AND [c].[name] = N'GiayXuong');
    IF @var14 IS NOT NULL EXEC(N'ALTER TABLE [CHI_TIET_LAN_TAP_AI] DROP CONSTRAINT [' + @var14 + '];');
    ALTER TABLE [CHI_TIET_LAN_TAP_AI] ALTER COLUMN [GiayXuong] decimal(5,2) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261227112752_AiRepPaceOptional'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261227112752_AiRepPaceOptional', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261227191933_AiRepFaults'
)
BEGIN
    ALTER TABLE [DANH_MUC_LOI_AI] ADD [LaGoiY] bit NOT NULL DEFAULT CAST(0 AS bit);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261227191933_AiRepFaults'
)
BEGIN
    ALTER TABLE [DANH_MUC_LOI_AI] ADD [MaLoiKem] varchar(50) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261227191933_AiRepFaults'
)
BEGIN
    ALTER TABLE [CHI_TIET_LAN_TAP_AI] ADD [GocOngChan] decimal(4,1) NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261227191933_AiRepFaults'
)
BEGIN
    CREATE TABLE [LOI_TUNG_LAN_AI] (
        [MaPhanTich] int NOT NULL,
        [LanThu] int NOT NULL,
        [MaLoi] varchar(50) NOT NULL,
        CONSTRAINT [PK_LOI_TUNG_LAN_AI] PRIMARY KEY ([MaPhanTich], [LanThu], [MaLoi]),
        CONSTRAINT [FK_LOI_TUNG_LAN_AI_CHI_TIET_LAN_TAP_AI_MaPhanTich_LanThu] FOREIGN KEY ([MaPhanTich], [LanThu]) REFERENCES [CHI_TIET_LAN_TAP_AI] ([MaPhanTich], [LanThu]) ON DELETE CASCADE,
        CONSTRAINT [FK_LOI_TUNG_LAN_AI_DANH_MUC_LOI_AI_MaLoi] FOREIGN KEY ([MaLoi]) REFERENCES [DANH_MUC_LOI_AI] ([MaLoi]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261227191933_AiRepFaults'
)
BEGIN
    CREATE INDEX [IX_DANH_MUC_LOI_AI_MaLoiKem] ON [DANH_MUC_LOI_AI] ([MaLoiKem]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261227191933_AiRepFaults'
)
BEGIN
    EXEC(N'ALTER TABLE [DANH_MUC_LOI_AI] ADD CONSTRAINT [CK_DANH_MUC_LOI_AI_MaLoiKem] CHECK ([MaLoiKem] IS NULL OR [MaLoiKem] <> [MaLoi])');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261227191933_AiRepFaults'
)
BEGIN
    EXEC(N'ALTER TABLE [CHI_TIET_LAN_TAP_AI] ADD CONSTRAINT [CK_LAN_TAP_AI_GocOngChan] CHECK ([GocOngChan] IS NULL OR [GocOngChan] BETWEEN 0 AND 90)');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261227191933_AiRepFaults'
)
BEGIN
    CREATE INDEX [IX_LOI_TUNG_LAN_AI_MaLoi] ON [LOI_TUNG_LAN_AI] ([MaLoi]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261227191933_AiRepFaults'
)
BEGIN
    ALTER TABLE [DANH_MUC_LOI_AI] ADD CONSTRAINT [FK_DANH_MUC_LOI_AI_DANH_MUC_LOI_AI_MaLoiKem] FOREIGN KEY ([MaLoiKem]) REFERENCES [DANH_MUC_LOI_AI] ([MaLoi]) ON DELETE NO ACTION;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261227191933_AiRepFaults'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261227191933_AiRepFaults', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261227191942_SquatRulesV14'
)
BEGIN
    UPDATE c SET PhienBanLuat = N'luat-1.4', GocXuong = 140
    FROM CAU_HINH_AI_BAI_TAP c JOIN BAI_TAP b ON b.MaBaiTap = c.MaBaiTap
    WHERE b.TenBaiTap = N'Squat' AND c.PhienBanLuat = N'luat-1.3';

    UPDATE l SET NguongMax = 115
    FROM DANH_MUC_LOI_AI l JOIN CAU_HINH_AI_BAI_TAP c ON c.MaBaiTap = l.MaBaiTap
    WHERE l.MaLoi = 'SQ-DEPTH' AND c.PhienBanLuat = N'luat-1.4';

    UPDATE l SET NguongMax = 0.1200, MaLoiKem = 'SQ-KNEE-FORWARD', CauDat = N'Không thấy gót chân nhấc rõ.'
    FROM DANH_MUC_LOI_AI l JOIN CAU_HINH_AI_BAI_TAP c ON c.MaBaiTap = l.MaBaiTap
    WHERE l.MaLoi = 'SQ-HEEL' AND c.PhienBanLuat = N'luat-1.4';

    UPDATE l SET TenLoi = N'Đầu gối đẩy tới trước nhiều', ChiSo = 'shinLeanDeg', DonVi = N'°', NguongMax = 30,
        CauDat = N'Đầu gối không đẩy tới trước quá nhiều.',
        NguonThamKhao = N'Góc ngả ống chân; ngưỡng chọn từ clip thử 12/2026, chưa được huấn luyện viên xác nhận'
    FROM DANH_MUC_LOI_AI l JOIN CAU_HINH_AI_BAI_TAP c ON c.MaBaiTap = l.MaBaiTap
    WHERE l.MaLoi = 'SQ-KNEE-FORWARD' AND c.PhienBanLuat = N'luat-1.4';

    UPDATE l SET LaGoiY = 1
    FROM DANH_MUC_LOI_AI l JOIN CAU_HINH_AI_BAI_TAP c ON c.MaBaiTap = l.MaBaiTap
    WHERE l.MaLoi IN ('SQ-TEMPO', 'SQ-KNEE-FORWARD', 'SQ-STANCE', 'SQ-VALGUS') AND c.PhienBanLuat = N'luat-1.4';

    INSERT INTO DANH_MUC_LOI_AI (MaLoi, MaBaiTap, ThuTu, TenLoi, ChiSo, DonVi, NguongMin, NguongMax, MucDo, LaGoiY, LoiKhuyen, CauDat, SoRepGop, SoRepToiThieu, NguonThamKhao)
    SELECT 'SQ-DEPTH-MORE', c.MaBaiTap, 9, N'Có thể xuống sâu hơn', 'minKneeDeg', N'°', NULL, 100, 1, 1,
           N'Nếu gót vẫn chạm sàn và không đau, xuống thêm đến khi đùi gần song song với sàn.', N'Độ sâu đạt ở mọi lần.', 1, 2,
           N'docs/AI_FORM_CHECK.md mục 6, chưa được huấn luyện viên xác nhận'
    FROM CAU_HINH_AI_BAI_TAP c JOIN BAI_TAP b ON b.MaBaiTap = c.MaBaiTap
    WHERE b.TenBaiTap = N'Squat' AND c.PhienBanLuat = N'luat-1.4'
      AND NOT EXISTS (SELECT 1 FROM DANH_MUC_LOI_AI WHERE MaLoi = 'SQ-DEPTH-MORE');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261227191942_SquatRulesV14'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261227191942_SquatRulesV14', N'9.0.0');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261228061828_BoughtFoods'
)
BEGIN
    CREATE TABLE [NGUYEN_LIEU_DA_MUA] (
        [MaHoiVien] int NOT NULL,
        [TuanBatDau] date NOT NULL,
        [MaThucPham] int NOT NULL,
        [NgayMua] date NOT NULL,
        CONSTRAINT [PK_NGUYEN_LIEU_DA_MUA] PRIMARY KEY ([MaHoiVien], [TuanBatDau], [MaThucPham]),
        CONSTRAINT [CK_NGUYEN_LIEU_DA_MUA_ThuHai] CHECK (DATEDIFF(day, '19000101', [TuanBatDau]) % 7 = 0),
        CONSTRAINT [FK_NGUYEN_LIEU_DA_MUA_HOI_VIEN_MaHoiVien] FOREIGN KEY ([MaHoiVien]) REFERENCES [HOI_VIEN] ([MaHoiVien]) ON DELETE NO ACTION,
        CONSTRAINT [FK_NGUYEN_LIEU_DA_MUA_THUC_PHAM_MaThucPham] FOREIGN KEY ([MaThucPham]) REFERENCES [THUC_PHAM] ([MaThucPham]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261228061828_BoughtFoods'
)
BEGIN
    CREATE INDEX [IX_NGUYEN_LIEU_DA_MUA_MaThucPham] ON [NGUYEN_LIEU_DA_MUA] ([MaThucPham]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261228061828_BoughtFoods'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261228061828_BoughtFoods', N'9.0.0');
END;

COMMIT;
GO

