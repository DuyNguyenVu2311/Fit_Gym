-- Minh họa tranh chấp: hai phiên cùng bán món hàng cuối cùng (bước 1.7).
-- Cách làm giống WarehouseService.BeginStockWriteAsync: transaction SERIALIZABLE + sp_getapplock 'FitGym.Stock'.
-- Chạy trên CSDL thử (không chạy trên CSDL thật):
--   1) Chuẩn bị: sqlcmd ... -d FitGymScriptCheck -v CheDo=ChuanBi CoKhoa=0 Phien=0 -i database/tranh_chap_ban_hang.sql
--   2) Mở hai phiên cùng lúc, mỗi phiên:
--      sqlcmd ... -d FitGymScriptCheck -v CheDo=Ban CoKhoa=1 Phien=1 -i database/tranh_chap_ban_hang.sql
--      (CoKhoa=0 để xem chuyện gì xảy ra khi không khóa)
--   3) Xem kết quả: -v CheDo=KetQua CoKhoa=0 Phien=0
SET QUOTED_IDENTIFIER ON; SET ANSI_NULLS ON;
GO
SET NOCOUNT ON;
SET XACT_ABORT ON;
DECLARE @CheDo nvarchar(10) = N'$(CheDo)', @CoKhoa bit = $(CoKhoa), @Phien int = $(Phien);
DECLARE @MaHang int = (SELECT MaHangHoa FROM HANG_HOA WHERE TenHang = N'TC món cuối');

IF @CheDo = N'ChuanBi'
BEGIN
    -- Một nhân viên, một mặt hàng tồn đúng 1 đơn vị. Xóa dữ liệu của lần chạy trước.
    DELETE t FROM THANH_TOAN t JOIN PHIEU_NHAP_XUAT_KHO p ON p.MaPhieu = t.MaPhieuKho WHERE p.GhiChu LIKE N'TC %';
    DELETE c FROM CHI_TIET_PHIEU_KHO c JOIN PHIEU_NHAP_XUAT_KHO p ON p.MaPhieu = c.MaPhieu WHERE p.GhiChu LIKE N'TC %';
    DELETE FROM PHIEU_NHAP_XUAT_KHO WHERE GhiChu LIKE N'TC %';
    IF NOT EXISTS (SELECT 1 FROM AspNetUsers WHERE UserName = N'tc_nv')
        INSERT AspNetUsers (TrangThai, EmailConfirmed, PhoneNumberConfirmed, TwoFactorEnabled, LockoutEnabled, AccessFailedCount, PhaiDoiMatKhau, UserName, NormalizedUserName)
        VALUES (N'HoatDong', 0, 0, 0, 1, 0, 0, N'tc_nv', N'TC_NV');
    IF NOT EXISTS (SELECT 1 FROM NHAN_VIEN WHERE HoTen = N'TC Nhân viên')
        INSERT NHAN_VIEN (MaTaiKhoan, HoTen, ChucVu, NgayVaoLam, TrangThai)
        SELECT Id, N'TC Nhân viên', N'Nhân viên', SYSUTCDATETIME(), N'HoatDong' FROM AspNetUsers WHERE UserName = N'tc_nv';
    IF @MaHang IS NULL
    BEGIN
        INSERT HANG_HOA (TenHang, DonViTinh, GiaBan, TrangThai) VALUES (N'TC món cuối', N'chai', 10000, N'HoatDong');
        SET @MaHang = SCOPE_IDENTITY();
    END
    DECLARE @nv int = (SELECT MaNhanVien FROM NHAN_VIEN WHERE HoTen = N'TC Nhân viên');
    INSERT PHIEU_NHAP_XUAT_KHO (MaNhanVien, LoaiPhieu, NgayLap, TrangThai, NgayXacNhan, MaNguoiXacNhan, GhiChu)
    VALUES (@nv, N'Nhap', SYSDATETIME(), N'DaXacNhan', SYSDATETIME(), @nv, N'TC nhập 1');
    INSERT CHI_TIET_PHIEU_KHO (MaPhieu, MaHangHoa, SoLuong, DonGia) VALUES (SCOPE_IDENTITY(), @MaHang, 1, 8000);
    SELECT TonKho FROM vw_TonKho WHERE MaHangHoa = @MaHang;
END

IF @CheDo = N'Ban'
BEGIN
    DECLARE @ton int, @phieu int, @nv2 int = (SELECT MaNhanVien FROM NHAN_VIEN WHERE HoTen = N'TC Nhân viên');
    IF @CoKhoa = 1 SET TRANSACTION ISOLATION LEVEL SERIALIZABLE; ELSE SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    BEGIN TRANSACTION;
    IF @CoKhoa = 1
        EXEC sp_getapplock @Resource = 'FitGym.Stock', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 15000;
    SELECT @ton = TonKho FROM vw_TonKho WHERE MaHangHoa = @MaHang;
    WAITFOR DELAY '00:00:02';   -- khoảng thời gian thu ngân bấm "Thanh toán"; phiên kia chen vào ở đây
    IF @ton >= 1
    BEGIN
        INSERT PHIEU_NHAP_XUAT_KHO (MaNhanVien, LoaiPhieu, NgayLap, TrangThai, NgayXacNhan, MaNguoiXacNhan, GhiChu)
        VALUES (@nv2, N'Ban', SYSDATETIME(), N'DaXacNhan', SYSDATETIME(), @nv2, N'TC bán phiên ' + CAST(@Phien AS nvarchar(5)));
        SET @phieu = SCOPE_IDENTITY();
        INSERT CHI_TIET_PHIEU_KHO (MaPhieu, MaHangHoa, SoLuong, DonGia) VALUES (@phieu, @MaHang, 1, 10000);
        INSERT THANH_TOAN (MaPhieuKho, MaNhanVien, SoTien, NgayThanhToan, PhuongThuc, TrangThai, MaYeuCau)
        VALUES (@phieu, @nv2, 10000, SYSUTCDATETIME(), N'TienMat', N'ThanhCong', N'TC-' + CAST(NEWID() AS nvarchar(36)));
        PRINT N'Phiên ' + CAST(@Phien AS nvarchar(5)) + N': thấy tồn ' + CAST(@ton AS nvarchar(5)) + N', BÁN ĐƯỢC';
    END
    ELSE PRINT N'Phiên ' + CAST(@Phien AS nvarchar(5)) + N': thấy tồn ' + CAST(@ton AS nvarchar(5)) + N', từ chối: tồn kho không đủ';
    COMMIT TRANSACTION;
END

IF @CheDo = N'KetQua'
    SELECT (SELECT COUNT(*) FROM PHIEU_NHAP_XUAT_KHO WHERE GhiChu LIKE N'TC bán%') AS SoPhieuBan,
           (SELECT TonKho FROM vw_TonKho WHERE MaHangHoa = @MaHang) AS TonKhoSauCung;
