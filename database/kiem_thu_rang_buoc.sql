-- Kiểm thử ràng buộc toàn vẹn ở tầng CSDL: 44 CHECK, 17 UNIQUE, 49 khóa ngoại và các khóa chính kép (sau migration PlanScheduleTemplate).
-- Cần chạy FitGym_danh_muc.sql trước (nạp lịch mẫu).
-- Mỗi phép thử chạy trong một savepoint; toàn bộ script nằm trong một transaction và ROLLBACK ở cuối,
-- nên CSDL không thay đổi. Chạy trên CSDL tạo mới từ FitGym_schema.sql + FitGym_danh_muc.sql:
--   sqlcmd -S .\SQLEXPRESS -E -C -d FitGymScriptCheck -f 65001 -W -s "|" -i database/kiem_thu_rang_buoc.sql
-- Cột MongDoi: LOI = câu lệnh phải bị CSDL từ chối, OK = phải được chấp nhận. Kỳ vọng lấy theo
-- thiết kế tuần 3 (mục 2.5); dòng "KHÔNG ĐẠT" là chỗ CSDL chưa giữ đúng thiết kế.
SET NOCOUNT ON;
SET XACT_ABORT OFF;
SET QUOTED_IDENTIFIER ON;
GO
IF OBJECT_ID('tempdb..#kq') IS NOT NULL DROP TABLE #kq;
IF OBJECT_ID('tempdb..#fx') IS NOT NULL DROP TABLE #fx;
CREATE TABLE #kq (STT int IDENTITY, Ma nvarchar(12), RangBuoc nvarchar(220), MongDoi varchar(3), ThucTe varchar(3), KetQua nvarchar(10), Loi nvarchar(300));
CREATE TABLE #fx (ten nvarchar(10) PRIMARY KEY, id int);
GO
-- Chạy một câu lệnh trong savepoint rồi hoàn tác. {ten} trong @sql được thay bằng id dữ liệu nền ở #fx.
-- @chua: nếu có, thông báo lỗi phải chứa chuỗi này (ví dụ tên ràng buộc) thì mới tính là đúng lỗi.
CREATE PROCEDURE #thu @ma nvarchar(12), @rb nvarchar(220), @mongDoi varchar(3), @sql nvarchar(max), @chua nvarchar(200) = NULL
AS
BEGIN
    DECLARE @ten nvarchar(10), @id int, @tt varchar(3), @msg nvarchar(2048);
    DECLARE c CURSOR LOCAL FAST_FORWARD FOR SELECT ten, id FROM #fx;
    OPEN c; FETCH NEXT FROM c INTO @ten, @id;
    WHILE @@FETCH_STATUS = 0 BEGIN SET @sql = REPLACE(@sql, '{' + @ten + '}', CAST(@id AS nvarchar(12))); FETCH NEXT FROM c INTO @ten, @id; END
    CLOSE c; DEALLOCATE c;
    SAVE TRANSACTION kt;
    BEGIN TRY EXEC sp_executesql @sql; SET @tt = 'OK'; END TRY
    BEGIN CATCH SET @tt = 'LOI'; SET @msg = ERROR_MESSAGE(); END CATCH
    IF XACT_STATE() = 1 ROLLBACK TRANSACTION kt;
    INSERT INTO #kq (Ma, RangBuoc, MongDoi, ThucTe, KetQua, Loi)
    VALUES (@ma, @rb, @mongDoi, @tt,
            CASE WHEN @tt = @mongDoi AND (@tt = 'OK' OR @chua IS NULL OR @msg LIKE '%' + @chua + '%') THEN N'Đạt' ELSE N'KHÔNG ĐẠT' END,
            LEFT(@msg, 300));
END
GO

BEGIN TRANSACTION;

-- ===== Dữ liệu nền: mỗi bảng một dòng, mọi cột khóa ngoại đều có giá trị =====
DECLARE @now datetime2 = SYSUTCDATETIME(), @today datetime2 = CAST(CAST(SYSUTCDATETIME() AS date) AS datetime2), @id int;
INSERT AspNetRoles (Name, NormalizedName) VALUES (N'KT_Role', N'KT_ROLE'); INSERT #fx VALUES ('role', SCOPE_IDENTITY());
INSERT AspNetRoles (Name, NormalizedName) VALUES (N'KT_Role2', N'KT_ROLE2'); INSERT #fx VALUES ('role2', SCOPE_IDENTITY());
INSERT AspNetUsers (TrangThai, EmailConfirmed, PhoneNumberConfirmed, TwoFactorEnabled, LockoutEnabled, AccessFailedCount, UserName, NormalizedUserName)
VALUES (N'HoatDong', 0, 0, 0, 1, 0, N'kt_nv', N'KT_NV'); INSERT #fx VALUES ('unv', SCOPE_IDENTITY());
INSERT AspNetUsers (TrangThai, EmailConfirmed, PhoneNumberConfirmed, TwoFactorEnabled, LockoutEnabled, AccessFailedCount, UserName, NormalizedUserName)
VALUES (N'HoatDong', 0, 0, 0, 1, 0, N'kt_hv', N'KT_HV'); INSERT #fx VALUES ('uhv', SCOPE_IDENTITY());
INSERT AspNetUsers (TrangThai, EmailConfirmed, PhoneNumberConfirmed, TwoFactorEnabled, LockoutEnabled, AccessFailedCount, UserName, NormalizedUserName)
VALUES (N'HoatDong', 0, 0, 0, 1, 0, N'kt_xoa', N'KT_XOA'); INSERT #fx VALUES ('uxoa', SCOPE_IDENTITY());
INSERT AspNetUserRoles (UserId, RoleId) SELECT (SELECT id FROM #fx WHERE ten='unv'), (SELECT id FROM #fx WHERE ten='role');
INSERT AspNetUserRoles (UserId, RoleId) SELECT (SELECT id FROM #fx WHERE ten='uxoa'), (SELECT id FROM #fx WHERE ten='role2');
INSERT AspNetUserClaims (UserId, ClaimType, ClaimValue) SELECT id, N'kt', N'kt' FROM #fx WHERE ten='uxoa';
INSERT AspNetUserLogins (LoginProvider, ProviderKey, ProviderDisplayName, UserId) SELECT N'kt', N'kt', N'kt', id FROM #fx WHERE ten='uxoa';
INSERT AspNetUserTokens (UserId, LoginProvider, Name, Value) SELECT id, N'kt', N'kt', N'kt' FROM #fx WHERE ten='uxoa';
INSERT AspNetRoleClaims (RoleId, ClaimType, ClaimValue) SELECT id, N'kt', N'kt' FROM #fx WHERE ten='role2';

IF NOT EXISTS (SELECT 1 FROM DON_VI_SU_DUNG WHERE MaDonVi = 1) INSERT DON_VI_SU_DUNG (MaDonVi, TenDonVi) VALUES (1, N'KT đơn vị');
INSERT CO_SO (MaDonVi, TenCoSo, DiaChi) VALUES (1, N'KT cơ sở', N'KT địa chỉ'); INSERT #fx VALUES ('coso', SCOPE_IDENTITY());
INSERT NHAN_VIEN (MaTaiKhoan, HoTen, ChucVu, NgayVaoLam, TrangThai) SELECT id, N'KT Nhân viên', N'Nhân viên', @today, N'HoatDong' FROM #fx WHERE ten='unv';
INSERT #fx VALUES ('nv', SCOPE_IDENTITY());
INSERT HOI_VIEN (MaTaiKhoan, HoTen, SoDienThoai, NgayThamGia, TrangThai) SELECT id, N'KT Hội viên', N'0900000001', @today, N'HoatDong' FROM #fx WHERE ten='uhv';
INSERT #fx VALUES ('hv', SCOPE_IDENTITY());
INSERT GOI_TAP (TenGoi, ThoiHanThang, ThoiHanNgay, GiaTien, TrangThai) VALUES (N'KT gói', 1, NULL, 100000, N'HoatDong'); INSERT #fx VALUES ('goi', SCOPE_IDENTITY());
INSERT KHUYEN_MAI (TenKhuyenMai, MaGoiTap, PhanTramGiam, NgayBatDau, NgayKetThuc, TrangThai)
SELECT N'KT khuyến mãi', id, 10, @today, DATEADD(day, 7, @today), N'HoatDong' FROM #fx WHERE ten='goi'; INSERT #fx VALUES ('km', SCOPE_IDENTITY());
INSERT DANG_KY_GOI_TAP (MaHoiVien, MaGoiTap, MaNhanVien, NgayBatDau, NgayKetThuc, TongTien, TrangThai, GiaGoc, MaKhuyenMai)
SELECT (SELECT id FROM #fx WHERE ten='hv'), (SELECT id FROM #fx WHERE ten='goi'), (SELECT id FROM #fx WHERE ten='nv'), @today, DATEADD(month, 1, @today), 90000, N'HieuLuc', 100000, (SELECT id FROM #fx WHERE ten='km');
INSERT #fx VALUES ('dk', SCOPE_IDENTITY());
INSERT DANG_KY_GOI_TAP (MaHoiVien, MaGoiTap, NgayBatDau, NgayKetThuc, TongTien, TrangThai, MaDangKyGoc)
SELECT (SELECT id FROM #fx WHERE ten='hv'), (SELECT id FROM #fx WHERE ten='goi'), DATEADD(month, 1, @today), DATEADD(month, 2, @today), 100000, N'ChoThanhToan', (SELECT id FROM #fx WHERE ten='dk');
INSERT #fx VALUES ('dk2', SCOPE_IDENTITY());
INSERT HANG_HOA (TenHang, DonViTinh, GiaBan, TrangThai) VALUES (N'KT nước', N'chai', 10000, N'HoatDong'); INSERT #fx VALUES ('hh', SCOPE_IDENTITY());
INSERT PHIEU_NHAP_XUAT_KHO (MaNhanVien, LoaiPhieu, NgayLap, TrangThai, NgayXacNhan, MaNguoiXacNhan)
SELECT id, N'Ban', @now, N'DaXacNhan', @now, id FROM #fx WHERE ten='nv'; INSERT #fx VALUES ('phieu', SCOPE_IDENTITY());
INSERT CHI_TIET_PHIEU_KHO (MaPhieu, MaHangHoa, SoLuong, DonGia) SELECT (SELECT id FROM #fx WHERE ten='phieu'), (SELECT id FROM #fx WHERE ten='hh'), 1, 10000;
INSERT #fx VALUES ('ctpk', SCOPE_IDENTITY());
INSERT THANH_TOAN (MaDangKy, MaNhanVien, SoTien, NgayThanhToan, PhuongThuc, TrangThai, MaYeuCau)
SELECT (SELECT id FROM #fx WHERE ten='dk'), (SELECT id FROM #fx WHERE ten='nv'), 90000, @now, N'TienMat', N'ThanhCong', N'KT-YC-1'; INSERT #fx VALUES ('tt', SCOPE_IDENTITY());
INSERT THANH_TOAN (MaPhieuKho, MaNhanVien, SoTien, NgayThanhToan, PhuongThuc, TrangThai, MaYeuCau)
SELECT (SELECT id FROM #fx WHERE ten='phieu'), (SELECT id FROM #fx WHERE ten='nv'), 10000, @now, N'QR', N'ThanhCong', N'KT-YC-2'; INSERT #fx VALUES ('tt2', SCOPE_IDENTITY());
INSERT LICH_SU_CHECKIN (MaDangKy, ThoiGianVao, PhuongThuc, TrangThai, MaSuKien) SELECT id, @now, N'ThuCong', N'ThanhCong', N'KT-SK-1' FROM #fx WHERE ten='dk';
INSERT #fx VALUES ('ci', SCOPE_IDENTITY());
INSERT DU_LIEU_KHUON_MAT (MaHoiVien, VectorKhuonMat, PhienBanMoHinh, NgayTao, DangHoatDong) SELECT id, 0x01, N'kt', @now, 1 FROM #fx WHERE ten='hv';
INSERT #fx VALUES ('mat', SCOPE_IDENTITY());
INSERT DONG_Y_SINH_TRAC_HOC (MaHoiVien, NgayDongY, NgayRutLai, PhienBanNoiDung) SELECT id, @now, NULL, N'v1' FROM #fx WHERE ten='hv';
INSERT #fx VALUES ('dy', SCOPE_IDENTITY());
INSERT THIET_BI (TenThietBi, PhanLoai, NgayMua, TrangThai) VALUES (N'KT máy', N'Cardio', @today, N'HoatDong'); INSERT #fx VALUES ('tb', SCOPE_IDENTITY());
INSERT LICH_SU_BAO_TRI (MaThietBi, MaNhanVien, NgayBaoTri, MoTa, ChiPhi) SELECT (SELECT id FROM #fx WHERE ten='tb'), (SELECT id FROM #fx WHERE ten='nv'), @today, N'KT', 0;
INSERT #fx VALUES ('bt_tri', SCOPE_IDENTITY());
INSERT HO_SO_TAP_LUYEN (MaHoiVien, MucTieu, TrinhDo, SoNgayTuan, SoPhutBuoi) SELECT id, N'Tăng cơ', N'Trung bình', 3, 45 FROM #fx WHERE ten='hv';
INSERT #fx VALUES ('hoso', SCOPE_IDENTITY());
INSERT #fx SELECT 'bai', MIN(MaBaiTap) FROM BAI_TAP;
INSERT KE_HOACH_TAP_LUYEN (MaHoiVien, TenKeHoach, NgayBatDau, NgayKetThuc, TrangThai) SELECT id, N'KT kế hoạch', @today, DATEADD(day, 27, @today), N'DangApDung' FROM #fx WHERE ten='hv';
INSERT #fx VALUES ('kh', SCOPE_IDENTITY());
INSERT CHI_TIET_KE_HOACH (MaKeHoach, MaBaiTap, ThuTrongTuan, ThuTu, SoHiep, SoLan, SoLanToiDa, NghiGiay) SELECT (SELECT id FROM #fx WHERE ten='kh'), (SELECT id FROM #fx WHERE ten='bai'), 1, 1, 3, 10, 12, 60;
INSERT #fx VALUES ('ctkh', SCOPE_IDENTITY());
INSERT BUOI_TAP (MaKeHoach, NgayTap, ThoiLuongPhut, TrangThai) SELECT id, @today, 0, N'DaLenLich' FROM #fx WHERE ten='kh'; INSERT #fx VALUES ('buoi', SCOPE_IDENTITY());
INSERT CHI_TIET_BUOI_TAP (MaBuoiTap, MaBaiTap, HiepSo, SoLan, KhoiLuongKg, ThoiDiem) SELECT (SELECT id FROM #fx WHERE ten='buoi'), (SELECT id FROM #fx WHERE ten='bai'), 1, 10, 20, @now;
INSERT #fx VALUES ('ctbt', SCOPE_IDENTITY());
INSERT KET_QUA_PHAN_TICH_AI (MaBuoiTap, MaBaiTap, SoLanDemDuoc, DoTinCay, NgayPhanTich, PhienBanMoHinh) SELECT (SELECT id FROM #fx WHERE ten='buoi'), (SELECT id FROM #fx WHERE ten='bai'), 5, 0.9, @now, N'kt';
INSERT #fx VALUES ('ai', SCOPE_IDENTITY());
-- Lần tập thử từ thư viện: không có buổi tập, hội viên sở hữu trực tiếp (CK_AI_ChuSoHuu).
INSERT KET_QUA_PHAN_TICH_AI (MaHoiVien, MaBaiTap, SoLanDemDuoc, SoLanDemTay, DoTinCay, Fps, ThietBi, NgayPhanTich, PhienBanMoHinh) SELECT (SELECT id FROM #fx WHERE ten='hv'), (SELECT id FROM #fx WHERE ten='bai'), 5, 6, 0.9, 25, N'web', @now, N'kt';
INSERT #fx VALUES ('ai2', SCOPE_IDENTITY());
INSERT CHI_TIET_LOI_AI (MaPhanTich, MaLoi, SoLanLoi) SELECT id, 'SQ-DEPTH', 2 FROM #fx WHERE ten='ai';
INSERT THONG_BAO_DA_DOC (MaHoiVien, MaThongBao, NgayDoc) SELECT id, 'plan-1', @now FROM #fx WHERE ten='hv';
INSERT BAO_LUU (MaDangKy, NgayBatDau, SoNgay, TrangThai, MaNguoiTao, NgayTao, MaNguoiDuyet) SELECT (SELECT id FROM #fx WHERE ten='dk'), @today, 7, N'ChoDuyet', (SELECT id FROM #fx WHERE ten='nv'), @now, (SELECT id FROM #fx WHERE ten='nv');
INSERT #fx VALUES ('bl', SCOPE_IDENTITY());
INSERT CA_LAM (MaNhanVien, TuLuc, DenLuc, TienMatHeThong, TienMatThucDem, ChenhLech, QrHeThong) SELECT id, @today, @now, 0, 0, 0, 0 FROM #fx WHERE ten='nv';
INSERT #fx VALUES ('ca', SCOPE_IDENTITY());
INSERT CHI_SO_CO_THE (MaHoiVien, NgayDo, ChieuCaoCm, CanNangKg) SELECT id, @today, 170, 70 FROM #fx WHERE ten='hv'; INSERT #fx VALUES ('cs', SCOPE_IDENTITY());
INSERT CAI_DAT_HOI_VIEN (MaHoiVien, BatDinhDuong) SELECT id, 0 FROM #fx WHERE ten='hv';
INSERT CHECKIN_NGHI_NGOI (MaHoiVien, Ngay, GioNgu, NangLuong, DauCo, ThoiDiem) SELECT id, @today, 7, 3, 2, SYSUTCDATETIME() FROM #fx WHERE ten='hv';

-- ===== 1. CHECK: mỗi ràng buộc một câu vi phạm (LOI) và một câu ở biên hợp lệ (OK) =====
EXEC #thu 'CK02a', N'CK_BAO_LUU_SoNgay: SoNgay = 31', 'LOI', N'UPDATE BAO_LUU SET SoNgay = 31 WHERE MaBaoLuu = {bl}', 'CK_BAO_LUU_SoNgay';
EXEC #thu 'CK02b', N'CK_BAO_LUU_SoNgay: SoNgay = 0', 'LOI', N'UPDATE BAO_LUU SET SoNgay = 0 WHERE MaBaoLuu = {bl}', 'CK_BAO_LUU_SoNgay';
EXEC #thu 'CK02c', N'CK_BAO_LUU_SoNgay: SoNgay = 30', 'OK', N'UPDATE BAO_LUU SET SoNgay = 30 WHERE MaBaoLuu = {bl}';
EXEC #thu 'CK03a', N'CK_BUOI_TAP_ThoiLuong: ThoiLuongPhut = -1', 'LOI', N'UPDATE BUOI_TAP SET ThoiLuongPhut = -1 WHERE MaBuoiTap = {buoi}', 'CK_BUOI_TAP_ThoiLuong';
EXEC #thu 'CK03b', N'CK_BUOI_TAP_ThoiLuong: ThoiLuongPhut = 0', 'OK', N'UPDATE BUOI_TAP SET ThoiLuongPhut = 0 WHERE MaBuoiTap = {buoi}';
EXEC #thu 'CK04a', N'CK_CHI_SO_CO_THE_CanNang: 19 kg', 'LOI', N'UPDATE CHI_SO_CO_THE SET CanNangKg = 19 WHERE MaChiSo = {cs}', 'CK_CHI_SO_CO_THE_CanNang';
EXEC #thu 'CK04b', N'CK_CHI_SO_CO_THE_CanNang: 301 kg', 'LOI', N'UPDATE CHI_SO_CO_THE SET CanNangKg = 301 WHERE MaChiSo = {cs}', 'CK_CHI_SO_CO_THE_CanNang';
EXEC #thu 'CK04c', N'CK_CHI_SO_CO_THE_CanNang: 20 kg và 300 kg', 'OK', N'UPDATE CHI_SO_CO_THE SET CanNangKg = 20 WHERE MaChiSo = {cs}; UPDATE CHI_SO_CO_THE SET CanNangKg = 300 WHERE MaChiSo = {cs}';
EXEC #thu 'CK05a', N'CK_CHI_SO_CO_THE_ChieuCao: 49 cm', 'LOI', N'UPDATE CHI_SO_CO_THE SET ChieuCaoCm = 49 WHERE MaChiSo = {cs}', 'CK_CHI_SO_CO_THE_ChieuCao';
EXEC #thu 'CK05b', N'CK_CHI_SO_CO_THE_ChieuCao: 251 cm', 'LOI', N'UPDATE CHI_SO_CO_THE SET ChieuCaoCm = 251 WHERE MaChiSo = {cs}', 'CK_CHI_SO_CO_THE_ChieuCao';
EXEC #thu 'CK05c', N'CK_CHI_SO_CO_THE_ChieuCao: 50 cm và 250 cm', 'OK', N'UPDATE CHI_SO_CO_THE SET ChieuCaoCm = 50 WHERE MaChiSo = {cs}; UPDATE CHI_SO_CO_THE SET ChieuCaoCm = 250 WHERE MaChiSo = {cs}';
EXEC #thu 'CK07a', N'CK_CHI_TIET_BUOI_TAP_HiepSo: HiepSo = 0', 'LOI', N'UPDATE CHI_TIET_BUOI_TAP SET HiepSo = 0 WHERE MaChiTietBuoiTap = {ctbt}', 'CK_CHI_TIET_BUOI_TAP_HiepSo';
EXEC #thu 'CK07b', N'CK_CHI_TIET_BUOI_TAP_HiepSo: HiepSo = 1', 'OK', N'UPDATE CHI_TIET_BUOI_TAP SET HiepSo = 1 WHERE MaChiTietBuoiTap = {ctbt}';
EXEC #thu 'CK08a', N'CK_CHI_TIET_BUOI_TAP_KhongAm: KhoiLuongKg = -1', 'LOI', N'UPDATE CHI_TIET_BUOI_TAP SET KhoiLuongKg = -1 WHERE MaChiTietBuoiTap = {ctbt}', 'CK_CHI_TIET_BUOI_TAP_KhongAm';
EXEC #thu 'CK08b', N'CK_CHI_TIET_BUOI_TAP_KhongAm: SoLan = -1', 'LOI', N'UPDATE CHI_TIET_BUOI_TAP SET SoLan = -1 WHERE MaChiTietBuoiTap = {ctbt}', 'CK_CHI_TIET_BUOI_TAP_KhongAm';
EXEC #thu 'CK08c', N'CK_CHI_TIET_BUOI_TAP_KhongAm: KhoiLuongKg = 0', 'OK', N'UPDATE CHI_TIET_BUOI_TAP SET KhoiLuongKg = 0 WHERE MaChiTietBuoiTap = {ctbt}';
EXEC #thu 'CK09a', N'CK_CHI_TIET_KE_HOACH_SoHiep: SoHiep = 0', 'LOI', N'UPDATE CHI_TIET_KE_HOACH SET SoHiep = 0 WHERE MaChiTietKeHoach = {ctkh}', 'CK_CHI_TIET_KE_HOACH_SoHiep';
EXEC #thu 'CK09b', N'CK_CHI_TIET_KE_HOACH_SoHiep: SoHiep = 1', 'OK', N'UPDATE CHI_TIET_KE_HOACH SET SoHiep = 1 WHERE MaChiTietKeHoach = {ctkh}';
EXEC #thu 'CK10a', N'CK_CHI_TIET_KE_HOACH_SoLan: SoLan = 0', 'LOI', N'UPDATE CHI_TIET_KE_HOACH SET SoLan = 0 WHERE MaChiTietKeHoach = {ctkh}', 'CK_CHI_TIET_KE_HOACH_SoLan';
EXEC #thu 'CK10b', N'CK_CHI_TIET_KE_HOACH_SoLan: SoLan = 1', 'OK', N'UPDATE CHI_TIET_KE_HOACH SET SoLan = 1 WHERE MaChiTietKeHoach = {ctkh}';
EXEC #thu 'CK11a', N'CK_CHI_TIET_KE_HOACH_Thu: ThuTrongTuan = 0', 'LOI', N'UPDATE CHI_TIET_KE_HOACH SET ThuTrongTuan = 0 WHERE MaChiTietKeHoach = {ctkh}', 'CK_CHI_TIET_KE_HOACH_Thu';
EXEC #thu 'CK11b', N'CK_CHI_TIET_KE_HOACH_Thu: ThuTrongTuan = 8', 'LOI', N'UPDATE CHI_TIET_KE_HOACH SET ThuTrongTuan = 8 WHERE MaChiTietKeHoach = {ctkh}', 'CK_CHI_TIET_KE_HOACH_Thu';
EXEC #thu 'CK11c', N'CK_CHI_TIET_KE_HOACH_Thu: ThuTrongTuan = 7', 'OK', N'UPDATE CHI_TIET_KE_HOACH SET ThuTrongTuan = 7 WHERE MaChiTietKeHoach = {ctkh}';
EXEC #thu 'CK12a', N'CK_CHI_TIET_PHIEU_DonGia: DonGia = -1', 'LOI', N'UPDATE CHI_TIET_PHIEU_KHO SET DonGia = -1 WHERE MaChiTiet = {ctpk}', 'CK_CHI_TIET_PHIEU_DonGia';
EXEC #thu 'CK12b', N'CK_CHI_TIET_PHIEU_DonGia: DonGia = 0', 'OK', N'UPDATE CHI_TIET_PHIEU_KHO SET DonGia = 0 WHERE MaChiTiet = {ctpk}';
EXEC #thu 'CK13a', N'CK_CHI_TIET_PHIEU_SoLuong: SoLuong = 0', 'LOI', N'UPDATE CHI_TIET_PHIEU_KHO SET SoLuong = 0 WHERE MaChiTiet = {ctpk}', 'CK_CHI_TIET_PHIEU_SoLuong';
EXEC #thu 'CK13b', N'CK_CHI_TIET_PHIEU_SoLuong: SoLuong = 1', 'OK', N'UPDATE CHI_TIET_PHIEU_KHO SET SoLuong = 1 WHERE MaChiTiet = {ctpk}';
EXEC #thu 'CK14a', N'CK_DANG_KY_TongTien: TongTien = -1', 'LOI', N'UPDATE DANG_KY_GOI_TAP SET TongTien = -1 WHERE MaDangKy = {dk}', 'CK_DANG_KY_TongTien';
EXEC #thu 'CK14b', N'CK_DANG_KY_TongTien: TongTien = 0 (khuyến mãi 100%)', 'OK', N'UPDATE DANG_KY_GOI_TAP SET TongTien = 0 WHERE MaDangKy = {dk}';
EXEC #thu 'CK15a', N'CK_DANG_KY_ThoiHan: ngày kết thúc trước ngày bắt đầu', 'LOI', N'UPDATE DANG_KY_GOI_TAP SET NgayKetThuc = DATEADD(day, -1, NgayBatDau) WHERE MaDangKy = {dk}', 'CK_DANG_KY_ThoiHan';
EXEC #thu 'CK15b', N'CK_DANG_KY_ThoiHan: ngày kết thúc bằng ngày bắt đầu (vé ngày)', 'OK', N'UPDATE DANG_KY_GOI_TAP SET NgayKetThuc = NgayBatDau WHERE MaDangKy = {dk}';
EXEC #thu 'CK16a', N'CK_DON_VI_SINGLE_INSTALL: thêm đơn vị thứ hai', 'LOI', N'INSERT DON_VI_SU_DUNG (MaDonVi, TenDonVi) VALUES (2, N''KT'')', 'CK_DON_VI_SINGLE_INSTALL';
EXEC #thu 'CK16b', N'CK_DON_VI_SINGLE_INSTALL: sửa đơn vị 1', 'OK', N'UPDATE DON_VI_SU_DUNG SET TenDonVi = N''KT sửa'' WHERE MaDonVi = 1';
EXEC #thu 'CK17a', N'CK_DONG_Y_NgayRutLai: rút lại trước ngày đồng ý', 'LOI', N'UPDATE DONG_Y_SINH_TRAC_HOC SET NgayRutLai = DATEADD(day, -1, NgayDongY) WHERE MaDongY = {dy}', 'CK_DONG_Y_NgayRutLai';
EXEC #thu 'CK17b', N'CK_DONG_Y_NgayRutLai: rút lại cùng thời điểm đồng ý', 'OK', N'UPDATE DONG_Y_SINH_TRAC_HOC SET NgayRutLai = NgayDongY WHERE MaDongY = {dy}';
EXEC #thu 'CK18a', N'CK_GOI_TAP_ThoiHan: 0 tháng và 0 ngày', 'LOI', N'UPDATE GOI_TAP SET ThoiHanThang = 0, ThoiHanNgay = 0 WHERE MaGoiTap = {goi}', 'CK_GOI_TAP_ThoiHan';
EXEC #thu 'CK18b', N'CK_GOI_TAP_ThoiHan: 0 tháng, ThoiHanNgay NULL (thiết kế tuần 3: thời hạn > 0)', 'LOI', N'UPDATE GOI_TAP SET ThoiHanThang = 0, ThoiHanNgay = NULL WHERE MaGoiTap = {goi}', 'CK_GOI_TAP_ThoiHan';
EXEC #thu 'CK18c', N'CK_GOI_TAP_ThoiHan: 0 tháng, 1 ngày (vé ngày)', 'OK', N'UPDATE GOI_TAP SET ThoiHanThang = 0, ThoiHanNgay = 1 WHERE MaGoiTap = {goi}';
EXEC #thu 'CK19a', N'CK_GOI_TAP_Gia: GiaTien = -1', 'LOI', N'UPDATE GOI_TAP SET GiaTien = -1 WHERE MaGoiTap = {goi}', 'CK_GOI_TAP_Gia';
EXEC #thu 'CK19b', N'CK_GOI_TAP_Gia: GiaTien = 0', 'OK', N'UPDATE GOI_TAP SET GiaTien = 0 WHERE MaGoiTap = {goi}';
EXEC #thu 'CK20a', N'CK_HANG_HOA_GiaBan: GiaBan = -1', 'LOI', N'UPDATE HANG_HOA SET GiaBan = -1 WHERE MaHangHoa = {hh}', 'CK_HANG_HOA_GiaBan';
EXEC #thu 'CK20b', N'CK_HANG_HOA_GiaBan: GiaBan = 0', 'OK', N'UPDATE HANG_HOA SET GiaBan = 0 WHERE MaHangHoa = {hh}';
EXEC #thu 'CK21a', N'CK_HO_SO_SoNgayTuan: 0 buổi', 'LOI', N'UPDATE HO_SO_TAP_LUYEN SET SoNgayTuan = 0 WHERE MaHoSo = {hoso}', 'CK_HO_SO_SoNgayTuan';
EXEC #thu 'CK21b', N'CK_HO_SO_SoNgayTuan: 8 buổi', 'LOI', N'UPDATE HO_SO_TAP_LUYEN SET SoNgayTuan = 8 WHERE MaHoSo = {hoso}', 'CK_HO_SO_SoNgayTuan';
EXEC #thu 'CK21c', N'CK_HO_SO_SoNgayTuan: 1 và 7 buổi', 'OK', N'UPDATE HO_SO_TAP_LUYEN SET SoNgayTuan = 1 WHERE MaHoSo = {hoso}; UPDATE HO_SO_TAP_LUYEN SET SoNgayTuan = 7 WHERE MaHoSo = {hoso}';
EXEC #thu 'CK22a', N'CK_HO_SO_SoPhutBuoi: 0 phút', 'LOI', N'UPDATE HO_SO_TAP_LUYEN SET SoPhutBuoi = 0 WHERE MaHoSo = {hoso}', 'CK_HO_SO_SoPhutBuoi';
EXEC #thu 'CK22b', N'CK_HO_SO_SoPhutBuoi: 1 phút', 'OK', N'UPDATE HO_SO_TAP_LUYEN SET SoPhutBuoi = 1 WHERE MaHoSo = {hoso}';
EXEC #thu 'CK23a', N'CK_KE_HOACH_ThoiHan: kết thúc trước bắt đầu', 'LOI', N'UPDATE KE_HOACH_TAP_LUYEN SET NgayKetThuc = DATEADD(day, -1, NgayBatDau) WHERE MaKeHoach = {kh}', 'CK_KE_HOACH_ThoiHan';
EXEC #thu 'CK23b', N'CK_KE_HOACH_ThoiHan: kết thúc bằng bắt đầu', 'OK', N'UPDATE KE_HOACH_TAP_LUYEN SET NgayKetThuc = NgayBatDau WHERE MaKeHoach = {kh}';
EXEC #thu 'CK24a', N'CK_AI_DoTinCay: 1.1', 'LOI', N'UPDATE KET_QUA_PHAN_TICH_AI SET DoTinCay = 1.1 WHERE MaPhanTich = {ai}', 'CK_AI_DoTinCay';
EXEC #thu 'CK24b', N'CK_AI_DoTinCay: -0.1', 'LOI', N'UPDATE KET_QUA_PHAN_TICH_AI SET DoTinCay = -0.1 WHERE MaPhanTich = {ai}', 'CK_AI_DoTinCay';
EXEC #thu 'CK24c', N'CK_AI_DoTinCay: 0 và 1', 'OK', N'UPDATE KET_QUA_PHAN_TICH_AI SET DoTinCay = 0 WHERE MaPhanTich = {ai}; UPDATE KET_QUA_PHAN_TICH_AI SET DoTinCay = 1 WHERE MaPhanTich = {ai}';
EXEC #thu 'CK25a', N'CK_AI_SoLan: -1 lần', 'LOI', N'UPDATE KET_QUA_PHAN_TICH_AI SET SoLanDemDuoc = -1 WHERE MaPhanTich = {ai}', 'CK_AI_SoLan';
EXEC #thu 'CK25b', N'CK_AI_SoLan: 0 lần', 'OK', N'UPDATE KET_QUA_PHAN_TICH_AI SET SoLanDemDuoc = 0 WHERE MaPhanTich = {ai}';
EXEC #thu 'CK26a', N'CK_KHUYEN_MAI_PhanTram: 0%', 'LOI', N'UPDATE KHUYEN_MAI SET PhanTramGiam = 0 WHERE MaKhuyenMai = {km}', 'CK_KHUYEN_MAI_PhanTram';
EXEC #thu 'CK26b', N'CK_KHUYEN_MAI_PhanTram: 101%', 'LOI', N'UPDATE KHUYEN_MAI SET PhanTramGiam = 101 WHERE MaKhuyenMai = {km}', 'CK_KHUYEN_MAI_PhanTram';
EXEC #thu 'CK26c', N'CK_KHUYEN_MAI_PhanTram: 1% và 100%', 'OK', N'UPDATE KHUYEN_MAI SET PhanTramGiam = 1 WHERE MaKhuyenMai = {km}; UPDATE KHUYEN_MAI SET PhanTramGiam = 100 WHERE MaKhuyenMai = {km}';
EXEC #thu 'CK27a', N'CK_KHUYEN_MAI_ThoiGian: kết thúc trước bắt đầu', 'LOI', N'UPDATE KHUYEN_MAI SET NgayKetThuc = DATEADD(day, -1, NgayBatDau) WHERE MaKhuyenMai = {km}', 'CK_KHUYEN_MAI_ThoiGian';
EXEC #thu 'CK27b', N'CK_KHUYEN_MAI_ThoiGian: kết thúc bằng bắt đầu', 'OK', N'UPDATE KHUYEN_MAI SET NgayKetThuc = NgayBatDau WHERE MaKhuyenMai = {km}';
EXEC #thu 'CK28a', N'CK_BAO_TRI_ChiPhi: -1', 'LOI', N'UPDATE LICH_SU_BAO_TRI SET ChiPhi = -1 WHERE MaBaoTri = {bt_tri}', 'CK_BAO_TRI_ChiPhi';
EXEC #thu 'CK28b', N'CK_BAO_TRI_ChiPhi: 0', 'OK', N'UPDATE LICH_SU_BAO_TRI SET ChiPhi = 0 WHERE MaBaoTri = {bt_tri}';
EXEC #thu 'CK29a', N'CK_THANH_TOAN_Nguon: có cả đăng ký và phiếu kho', 'LOI', N'UPDATE THANH_TOAN SET MaPhieuKho = {phieu} WHERE MaThanhToan = {tt}', 'CK_THANH_TOAN_Nguon';
EXEC #thu 'CK29b', N'CK_THANH_TOAN_Nguon: không có nguồn', 'LOI', N'UPDATE THANH_TOAN SET MaDangKy = NULL WHERE MaThanhToan = {tt}', 'CK_THANH_TOAN_Nguon';
EXEC #thu 'CK29c', N'CK_THANH_TOAN_Nguon: chỉ phiếu kho', 'OK', N'UPDATE THANH_TOAN SET MaDangKy = NULL, MaPhieuKho = {phieu} WHERE MaThanhToan = {tt}';
EXEC #thu 'CK30a', N'CK_THANH_TOAN_SoTien: -1', 'LOI', N'UPDATE THANH_TOAN SET SoTien = -1 WHERE MaThanhToan = {tt}', 'CK_THANH_TOAN_SoTien';
EXEC #thu 'CK30b', N'CK_THANH_TOAN_SoTien: 0 đồng (thiết kế tuần 3: số tiền thu > 0)', 'LOI', N'UPDATE THANH_TOAN SET SoTien = 0 WHERE MaThanhToan = {tt}', 'CK_THANH_TOAN_SoTien';
EXEC #thu 'CK30c', N'CK_THANH_TOAN_SoTien: 1 đồng', 'OK', N'UPDATE THANH_TOAN SET SoTien = 1 WHERE MaThanhToan = {tt}';
EXEC #thu 'CK31a', N'CK_AI_ChuSoHuu: có cả buổi tập và hội viên', 'LOI', N'UPDATE KET_QUA_PHAN_TICH_AI SET MaHoiVien = {hv} WHERE MaPhanTich = {ai}', 'CK_AI_ChuSoHuu';
EXEC #thu 'CK31b', N'CK_AI_ChuSoHuu: không có buổi tập lẫn hội viên', 'LOI', N'UPDATE KET_QUA_PHAN_TICH_AI SET MaHoiVien = NULL WHERE MaPhanTich = {ai2}', 'CK_AI_ChuSoHuu';
EXEC #thu 'CK31c', N'CK_AI_ChuSoHuu: lần tập thử chỉ có hội viên', 'OK', N'UPDATE KET_QUA_PHAN_TICH_AI SET SoLanDemDuoc = 4 WHERE MaPhanTich = {ai2}';
EXEC #thu 'CK32a', N'CK_AI_SoLanDemTay: -1 lần', 'LOI', N'UPDATE KET_QUA_PHAN_TICH_AI SET SoLanDemTay = -1 WHERE MaPhanTich = {ai2}', 'CK_AI_SoLanDemTay';
EXEC #thu 'CK32b', N'CK_AI_SoLanDemTay: 0 lần và để trống', 'OK', N'UPDATE KET_QUA_PHAN_TICH_AI SET SoLanDemTay = 0 WHERE MaPhanTich = {ai2}; UPDATE KET_QUA_PHAN_TICH_AI SET SoLanDemTay = NULL WHERE MaPhanTich = {ai2}';
EXEC #thu 'CK33a', N'CK_AI_Fps: 0 khung/giây', 'LOI', N'UPDATE KET_QUA_PHAN_TICH_AI SET Fps = 0 WHERE MaPhanTich = {ai2}', 'CK_AI_Fps';
EXEC #thu 'CK33b', N'CK_AI_Fps: 241 khung/giây', 'LOI', N'UPDATE KET_QUA_PHAN_TICH_AI SET Fps = 241 WHERE MaPhanTich = {ai2}', 'CK_AI_Fps';
EXEC #thu 'CK33c', N'CK_AI_Fps: 0.1 và 240', 'OK', N'UPDATE KET_QUA_PHAN_TICH_AI SET Fps = 0.1 WHERE MaPhanTich = {ai2}; UPDATE KET_QUA_PHAN_TICH_AI SET Fps = 240 WHERE MaPhanTich = {ai2}';
EXEC #thu 'CK34a', N'CK_CHI_TIET_LOI_AI_SoLanLoi: -1 lần', 'LOI', N'UPDATE CHI_TIET_LOI_AI SET SoLanLoi = -1 WHERE MaPhanTich = {ai}', 'CK_CHI_TIET_LOI_AI_SoLanLoi';
EXEC #thu 'CK34b', N'CK_CHI_TIET_LOI_AI_SoLanLoi: 0 lần', 'OK', N'UPDATE CHI_TIET_LOI_AI SET SoLanLoi = 0 WHERE MaPhanTich = {ai}';
EXEC #thu 'CK35a', N'CK_THONG_BAO_DA_DOC_MaThongBao: mã không thuộc 3 loại', 'LOI', N'UPDATE THONG_BAO_DA_DOC SET MaThongBao = ''abc-1'' WHERE MaHoiVien = {hv}', 'CK_THONG_BAO_DA_DOC_MaThongBao';
-- Quy tắc mục tiêu, lịch mẫu, khoảng rep và cardio (migration GoalRulesAndScheduleTemplates). Lịch mẫu nạp bằng FitGym_danh_muc.sql.
EXEC #thu 'CK36a', N'CK_CHI_TIET_KE_HOACH_SoLanToiDa: tối đa nhỏ hơn tối thiểu', 'LOI', N'UPDATE CHI_TIET_KE_HOACH SET SoLanToiDa = 9 WHERE MaChiTietKeHoach = {ctkh}', 'CK_CHI_TIET_KE_HOACH_SoLanToiDa';
EXEC #thu 'CK36b', N'CK_CHI_TIET_KE_HOACH_SoLanToiDa: 101 lần', 'LOI', N'UPDATE CHI_TIET_KE_HOACH SET SoLanToiDa = 101 WHERE MaChiTietKeHoach = {ctkh}', 'CK_CHI_TIET_KE_HOACH_SoLanToiDa';
EXEC #thu 'CK36c', N'CK_CHI_TIET_KE_HOACH_SoLanToiDa: bằng tối thiểu và 100', 'OK', N'UPDATE CHI_TIET_KE_HOACH SET SoLanToiDa = 10 WHERE MaChiTietKeHoach = {ctkh}; UPDATE CHI_TIET_KE_HOACH SET SoLanToiDa = 100 WHERE MaChiTietKeHoach = {ctkh}';
EXEC #thu 'CK37a', N'CK_KE_HOACH_PhutCardio: -1 phút', 'LOI', N'UPDATE KE_HOACH_TAP_LUYEN SET PhutCardioMoiBuoi = -1 WHERE MaKeHoach = {kh}', 'CK_KE_HOACH_PhutCardio';
EXEC #thu 'CK37b', N'CK_KE_HOACH_PhutCardio: 121 phút', 'LOI', N'UPDATE KE_HOACH_TAP_LUYEN SET PhutCardioMoiBuoi = 121 WHERE MaKeHoach = {kh}', 'CK_KE_HOACH_PhutCardio';
EXEC #thu 'CK37c', N'CK_KE_HOACH_PhutCardio: 0 và 120 phút', 'OK', N'UPDATE KE_HOACH_TAP_LUYEN SET PhutCardioMoiBuoi = 0 WHERE MaKeHoach = {kh}; UPDATE KE_HOACH_TAP_LUYEN SET PhutCardioMoiBuoi = 120 WHERE MaKeHoach = {kh}';
EXEC #thu 'CK38a', N'CK_MUC_TIEU_TAP_SoLanChinh: tối thiểu lớn hơn tối đa', 'LOI', N'UPDATE MUC_TIEU_TAP SET SoLanChinhToiThieu = 9 WHERE TenMucTieu = N''Tăng cơ''', 'CK_MUC_TIEU_TAP_SoLanChinh';
EXEC #thu 'CK38b', N'CK_MUC_TIEU_TAP_SoLanPhu: 0 lần', 'LOI', N'UPDATE MUC_TIEU_TAP SET SoLanPhuToiThieu = 0 WHERE TenMucTieu = N''Tăng cơ''', 'CK_MUC_TIEU_TAP_SoLanPhu';
EXEC #thu 'CK38c', N'CK_MUC_TIEU_TAP_SoHiep: 7 hiệp', 'LOI', N'UPDATE MUC_TIEU_TAP SET SoHiepToiDa = 7 WHERE TenMucTieu = N''Tăng cơ''', 'CK_MUC_TIEU_TAP_SoHiep';
EXEC #thu 'CK38d', N'CK_MUC_TIEU_TAP_SoBai: 0 bài', 'LOI', N'UPDATE MUC_TIEU_TAP SET SoBaiToiDa = 0 WHERE TenMucTieu = N''Tăng cơ''', 'CK_MUC_TIEU_TAP_SoBai';
EXEC #thu 'CK38e', N'CK_MUC_TIEU_TAP_Nghi: 601 giây', 'LOI', N'UPDATE MUC_TIEU_TAP SET NghiChinhGiay = 601 WHERE TenMucTieu = N''Tăng cơ''', 'CK_MUC_TIEU_TAP_Nghi';
EXEC #thu 'CK38f', N'CK_MUC_TIEU_TAP_Cardio: 61% thời gian', 'LOI', N'UPDATE MUC_TIEU_TAP SET TyLeCardio = 61 WHERE TenMucTieu = N''Giảm mỡ''', 'CK_MUC_TIEU_TAP_Cardio';
EXEC #thu 'CK38g', N'MUC_TIEU_TAP: sửa quy tắc hợp lệ (4–6 lần, 60% cardio)', 'OK', N'UPDATE MUC_TIEU_TAP SET SoLanChinhToiThieu = 4, SoLanChinhToiDa = 6, TyLeCardio = 60 WHERE TenMucTieu = N''Giảm mỡ''';
EXEC #thu 'CK39a', N'CK_MAU_LICH_TAP_SoBuoi: 7 buổi', 'LOI', N'UPDATE MAU_LICH_TAP SET SoBuoiTuan = 7 WHERE SoBuoiTuan = 6', 'CK_MAU_LICH_TAP_SoBuoi';
EXEC #thu 'CK39b', N'CK_MAU_BUOI_TAP_Thu: thứ 8', 'LOI', N'UPDATE TOP (1) MAU_BUOI_TAP SET ThuTrongTuan = 8', 'CK_MAU_BUOI_TAP_Thu';
EXEC #thu 'CK39c', N'CK_MAU_BAI_TAP_ThuTu: thứ tự 0', 'LOI', N'UPDATE TOP (1) MAU_BAI_TAP SET ThuTu = 0', 'CK_MAU_BAI_TAP_ThuTu';
-- Luật AI form-check trong SQL (migration AiRulesCatalog, 18/12/2026).
EXEC #thu 'CK40a', N'CK_DANH_MUC_LOI_AI_Nguong: luật không có ngưỡng nào', 'LOI', N'UPDATE TOP (1) DANH_MUC_LOI_AI SET NguongMin = NULL, NguongMax = NULL', 'CK_DANH_MUC_LOI_AI_Nguong';
EXEC #thu 'CK40b', N'CK_DANH_MUC_LOI_AI_Nguong: ngưỡng dưới lớn hơn ngưỡng trên', 'LOI', N'UPDATE TOP (1) DANH_MUC_LOI_AI SET NguongMin = 200, NguongMax = 100', 'CK_DANH_MUC_LOI_AI_Nguong';
EXEC #thu 'CK40c', N'CK_DANH_MUC_LOI_AI_MucDo: mức độ 4', 'LOI', N'UPDATE TOP (1) DANH_MUC_LOI_AI SET MucDo = 4', 'CK_DANH_MUC_LOI_AI_MucDo';
EXEC #thu 'CK40d', N'CK_DANH_MUC_LOI_AI_SoRep: báo lỗi từ 0 rep', 'LOI', N'UPDATE TOP (1) DANH_MUC_LOI_AI SET SoRepToiThieu = 0', 'CK_DANH_MUC_LOI_AI_SoRep';
EXEC #thu 'CK41a', N'CK_CAU_HINH_AI_DoRo: độ rõ tối thiểu 0', 'LOI', N'UPDATE TOP (1) CAU_HINH_AI_BAI_TAP SET DoRoToiThieu = 0', 'CK_CAU_HINH_AI_DoRo';
EXEC #thu 'CK41b', N'CK_CAU_HINH_AI_Goc: góc xuống bằng góc đứng (mất vùng trễ khi đếm rep)', 'LOI', N'UPDATE TOP (1) CAU_HINH_AI_BAI_TAP SET GocXuong = GocDung', 'CK_CAU_HINH_AI_Goc';
EXEC #thu 'CK41c', N'CK_CAU_HINH_AI_SoNguyen: cửa sổ làm mượt 0 khung', 'LOI', N'UPDATE TOP (1) CAU_HINH_AI_BAI_TAP SET CuaSoLamMuot = 0', 'CK_CAU_HINH_AI_SoNguyen';
EXEC #thu 'CK42', N'CK_BAI_SUA_LOI_SoLuong: bài sửa 0 hiệp', 'LOI', N'UPDATE TOP (1) BAI_SUA_LOI SET SoHiep = 0', 'CK_BAI_SUA_LOI_SoLuong';
EXEC #thu 'CK43a', N'CK_BAI_THEM_BUOI_TAP_SoLuong: bài thêm 0 lần', 'LOI', N'INSERT BAI_THEM_BUOI_TAP (MaBuoiTap, MaBaiTap, SoHiep, SoLan, NgayThem) VALUES ({buoi}, {bai}, 3, 0, SYSUTCDATETIME())', 'CK_BAI_THEM_BUOI_TAP_SoLuong';
-- Check-in nghỉ ngơi và cài đặt hội viên (migration ProgressRecovery, 18/12/2026).
EXEC #thu 'CK44a', N'CK_CHECKIN_NGHI_NGOI_GioNgu: ngủ 17 giờ', 'LOI', N'INSERT CHECKIN_NGHI_NGOI (MaHoiVien, Ngay, GioNgu, NangLuong, DauCo, ThoiDiem) VALUES ({hv}, ''2000-01-01'', 17, 3, 2, SYSUTCDATETIME())', 'CK_CHECKIN_NGHI_NGOI_GioNgu';
EXEC #thu 'CK44b', N'CK_CHECKIN_NGHI_NGOI_ThangDiem: năng lượng 0', 'LOI', N'INSERT CHECKIN_NGHI_NGOI (MaHoiVien, Ngay, GioNgu, NangLuong, DauCo, ThoiDiem) VALUES ({hv}, ''2000-01-01'', 7, 0, 2, SYSUTCDATETIME())', 'CK_CHECKIN_NGHI_NGOI_ThangDiem';
EXEC #thu 'CK44c', N'CK_CHECKIN_NGHI_NGOI: ngủ 7,5 giờ, năng lượng 4, đau 2', 'OK', N'INSERT CHECKIN_NGHI_NGOI (MaHoiVien, Ngay, GioNgu, NangLuong, DauCo, ThoiDiem) VALUES ({hv}, ''2000-01-01'', 7.5, 4, 2, SYSUTCDATETIME())';
EXEC #thu 'CK43b',N'CK_BAI_THEM_BUOI_TAP_SoLuong: bài thêm 3 x 10', 'OK', N'INSERT BAI_THEM_BUOI_TAP (MaBuoiTap, MaBaiTap, SoHiep, SoLan, NgayThem) VALUES ({buoi}, {bai}, 3, 10, SYSUTCDATETIME())';
EXEC #thu 'CK35b', N'CK_THONG_BAO_DA_DOC_MaThongBao: payment- và registration-', 'OK', N'UPDATE THONG_BAO_DA_DOC SET MaThongBao = ''payment-9'' WHERE MaHoiVien = {hv}; UPDATE THONG_BAO_DA_DOC SET MaThongBao = ''registration-9'' WHERE MaHoiVien = {hv}';

-- ===== 2. UNIQUE: chèn bản sao khóa duy nhất =====
EXEC #thu 'UQ01', N'RoleNameIndex: trùng tên vai trò', 'LOI', N'INSERT AspNetRoles (Name, NormalizedName) VALUES (N''kt_role'', N''KT_ROLE'')', 'RoleNameIndex';
EXEC #thu 'UQ02', N'UserNameIndex: trùng tên đăng nhập', 'LOI', N'INSERT AspNetUsers (TrangThai, EmailConfirmed, PhoneNumberConfirmed, TwoFactorEnabled, LockoutEnabled, AccessFailedCount, UserName, NormalizedUserName) VALUES (N''HoatDong'', 0, 0, 0, 1, 0, N''Kt_Nv'', N''KT_NV'')', 'UserNameIndex';
EXEC #thu 'UQ03a', N'IX_BAO_LUU_MaDangKy: yêu cầu bảo lưu thứ hai còn hiệu lực cho cùng đăng ký', 'LOI', N'INSERT BAO_LUU (MaDangKy, NgayBatDau, SoNgay, TrangThai, MaNguoiTao, NgayTao) VALUES ({dk}, SYSUTCDATETIME(), 5, N''ChoDuyet'', {nv}, SYSUTCDATETIME())', 'IX_BAO_LUU_MaDangKy';
EXEC #thu 'UQ03b', N'IX_BAO_LUU_MaDangKy: yêu cầu bị từ chối không tính trùng', 'OK', N'INSERT BAO_LUU (MaDangKy, NgayBatDau, SoNgay, TrangThai, MaNguoiTao, NgayTao) VALUES ({dk}, SYSUTCDATETIME(), 5, N''TuChoi'', {nv}, SYSUTCDATETIME())';
EXEC #thu 'UQ04', N'IX_CA_LAM_MaNhanVien_TuLuc: hai ca cùng giờ bắt đầu', 'LOI', N'INSERT CA_LAM (MaNhanVien, TuLuc, DenLuc, TienMatHeThong, TienMatThucDem, ChenhLech, QrHeThong) SELECT MaNhanVien, TuLuc, DenLuc, 0, 0, 0, 0 FROM CA_LAM WHERE MaCa = {ca}', 'IX_CA_LAM_MaNhanVien_TuLuc';
EXEC #thu 'UQ05', N'IX_CO_SO_MaDonVi_TenCoSo: trùng tên cơ sở', 'LOI', N'INSERT CO_SO (MaDonVi, TenCoSo, DiaChi) VALUES (1, N''KT cơ sở'', N''khác'')', 'IX_CO_SO_MaDonVi_TenCoSo';
EXEC #thu 'UQ06', N'IX_CHI_SO_CO_THE_MaHoiVien_NgayDo: hai lần đo cùng ngày', 'LOI', N'INSERT CHI_SO_CO_THE (MaHoiVien, NgayDo, ChieuCaoCm, CanNangKg) SELECT MaHoiVien, NgayDo, 171, 71 FROM CHI_SO_CO_THE WHERE MaChiSo = {cs}', 'IX_CHI_SO_CO_THE_MaHoiVien_NgayDo';
EXEC #thu 'UQ07', N'IX_CHI_TIET_BUOI_TAP_MaBuoiTap_MaBaiTap_HiepSo: ghi trùng hiệp', 'LOI', N'INSERT CHI_TIET_BUOI_TAP (MaBuoiTap, MaBaiTap, HiepSo, SoLan, ThoiDiem) VALUES ({buoi}, {bai}, 1, 8, SYSUTCDATETIME())', 'IX_CHI_TIET_BUOI_TAP_MaBuoiTap_MaBaiTap_HiepSo';
EXEC #thu 'UQ08a', N'IX_DONG_Y_SINH_TRAC_HOC_MaHoiVien: hai đồng ý còn hiệu lực', 'LOI', N'INSERT DONG_Y_SINH_TRAC_HOC (MaHoiVien, NgayDongY, PhienBanNoiDung) VALUES ({hv}, SYSUTCDATETIME(), N''v2'')', 'IX_DONG_Y_SINH_TRAC_HOC_MaHoiVien';
EXEC #thu 'UQ08b', N'IX_DONG_Y_SINH_TRAC_HOC_MaHoiVien: đồng ý cũ đã rút lại không tính trùng', 'OK', N'INSERT DONG_Y_SINH_TRAC_HOC (MaHoiVien, NgayDongY, NgayRutLai, PhienBanNoiDung) VALUES ({hv}, SYSUTCDATETIME(), SYSUTCDATETIME(), N''v0'')';
EXEC #thu 'UQ09', N'IX_DU_LIEU_KHUON_MAT_MaHoiVien: hai hồ sơ khuôn mặt', 'LOI', N'INSERT DU_LIEU_KHUON_MAT (MaHoiVien, VectorKhuonMat, PhienBanMoHinh, NgayTao, DangHoatDong) VALUES ({hv}, 0x02, N''kt'', SYSUTCDATETIME(), 0)', 'IX_DU_LIEU_KHUON_MAT_MaHoiVien';
EXEC #thu 'UQ10', N'IX_HO_SO_TAP_LUYEN_MaHoiVien: hai hồ sơ tập luyện', 'LOI', N'INSERT HO_SO_TAP_LUYEN (MaHoiVien, MucTieu, TrinhDo, SoNgayTuan, SoPhutBuoi) VALUES ({hv}, N''Giảm mỡ'', N''Mới bắt đầu'', 2, 30)', 'IX_HO_SO_TAP_LUYEN_MaHoiVien';
EXEC #thu 'UQ11a', N'IX_HOI_VIEN_MaTaiKhoan: một tài khoản hai hội viên', 'LOI', N'INSERT HOI_VIEN (MaTaiKhoan, HoTen, SoDienThoai, NgayThamGia, TrangThai) VALUES ({uhv}, N''KT'', N''0900000002'', SYSUTCDATETIME(), N''HoatDong'')', 'IX_HOI_VIEN_MaTaiKhoan';
EXEC #thu 'UQ11b', N'IX_HOI_VIEN_MaTaiKhoan: nhiều hội viên chưa có tài khoản', 'OK', N'INSERT HOI_VIEN (HoTen, SoDienThoai, NgayThamGia, TrangThai) VALUES (N''KT1'', N''0900000003'', SYSUTCDATETIME(), N''HoatDong''); INSERT HOI_VIEN (HoTen, SoDienThoai, NgayThamGia, TrangThai) VALUES (N''KT2'', N''0900000004'', SYSUTCDATETIME(), N''HoatDong'')';
EXEC #thu 'UQ12a', N'IX_LICH_SU_CHECKIN_MaSuKien: gửi lại cùng sự kiện', 'LOI', N'INSERT LICH_SU_CHECKIN (MaDangKy, ThoiGianVao, PhuongThuc, TrangThai, MaSuKien) VALUES ({dk}, SYSUTCDATETIME(), N''MaQR'', N''ThanhCong'', N''KT-SK-1'')', 'IX_LICH_SU_CHECKIN_MaSuKien';
EXEC #thu 'UQ12b', N'IX_LICH_SU_CHECKIN_MaSuKien: nhiều lượt thủ công không có mã sự kiện', 'OK', N'INSERT LICH_SU_CHECKIN (MaDangKy, ThoiGianVao, PhuongThuc, TrangThai) VALUES ({dk}, SYSUTCDATETIME(), N''ThuCong'', N''ThanhCong''); INSERT LICH_SU_CHECKIN (MaDangKy, ThoiGianVao, PhuongThuc, TrangThai) VALUES ({dk}, SYSUTCDATETIME(), N''ThuCong'', N''ThanhCong'')';
EXEC #thu 'UQ13', N'IX_NHAN_VIEN_MaTaiKhoan: một tài khoản hai nhân viên', 'LOI', N'INSERT NHAN_VIEN (MaTaiKhoan, HoTen, ChucVu, NgayVaoLam, TrangThai) VALUES ({unv}, N''KT'', N''Nhân viên'', SYSUTCDATETIME(), N''HoatDong'')', 'IX_NHAN_VIEN_MaTaiKhoan';
EXEC #thu 'UQ14', N'IX_THANH_TOAN_MaYeuCau: gửi lại cùng mã yêu cầu', 'LOI', N'INSERT THANH_TOAN (MaDangKy, SoTien, NgayThanhToan, PhuongThuc, TrangThai, MaYeuCau) VALUES ({dk}, 1, SYSUTCDATETIME(), N''TienMat'', N''ThanhCong'', N''KT-YC-1'')', 'IX_THANH_TOAN_MaYeuCau';
-- Thêm ở tuần 9 (migration Week9Constraints)
EXEC #thu 'UQ15a', N'IX_CHI_TIET_PHIEU_KHO_MaPhieu_MaHangHoa: một mặt hàng hai dòng trong cùng phiếu', 'LOI', N'INSERT CHI_TIET_PHIEU_KHO (MaPhieu, MaHangHoa, SoLuong, DonGia) VALUES ({phieu}, {hh}, 1, 10000)', 'IX_CHI_TIET_PHIEU_KHO_MaPhieu_MaHangHoa';
EXEC #thu 'UQ15b', N'IX_CHI_TIET_PHIEU_KHO_MaPhieu_MaHangHoa: mặt hàng khác trong cùng phiếu', 'OK', N'INSERT HANG_HOA (TenHang, DonViTinh, GiaBan, TrangThai) VALUES (N''KT hàng 2'', N''cái'', 1, N''HoatDong''); INSERT CHI_TIET_PHIEU_KHO (MaPhieu, MaHangHoa, SoLuong, DonGia) VALUES ({phieu}, SCOPE_IDENTITY(), 1, 1)';
EXEC #thu 'UQ16a', N'IX_CHI_TIET_KE_HOACH_MaKeHoach_ThuTrongTuan_ThuTu: hai bài cùng thứ, cùng vị trí', 'LOI', N'INSERT CHI_TIET_KE_HOACH (MaKeHoach, MaBaiTap, ThuTrongTuan, ThuTu, SoHiep, SoLan, SoLanToiDa, NghiGiay) VALUES ({kh}, {bai}, 1, 1, 3, 10, 12, 60)', 'IX_CHI_TIET_KE_HOACH_MaKeHoach_ThuTrongTuan_ThuTu';
EXEC #thu 'UQ16b', N'IX_CHI_TIET_KE_HOACH_MaKeHoach_ThuTrongTuan_ThuTu: cùng thứ, vị trí kế tiếp', 'OK', N'INSERT CHI_TIET_KE_HOACH (MaKeHoach, MaBaiTap, ThuTrongTuan, ThuTu, SoHiep, SoLan, SoLanToiDa, NghiGiay) VALUES ({kh}, {bai}, 1, 2, 3, 10, 12, 60)';
EXEC #thu 'UQ17', N'PK_CHI_TIET_LOI_AI: một mã lỗi hai lần trong cùng lần phân tích', 'LOI', N'INSERT CHI_TIET_LOI_AI (MaPhanTich, MaLoi, SoLanLoi) VALUES ({ai}, ''SQ-DEPTH'', 1)', 'PK_CHI_TIET_LOI_AI';
EXEC #thu 'UQ18', N'PK_THONG_BAO_DA_DOC: đánh dấu đã đọc hai lần', 'LOI', N'INSERT THONG_BAO_DA_DOC (MaHoiVien, MaThongBao, NgayDoc) VALUES ({hv}, ''plan-1'', SYSUTCDATETIME())', 'PK_THONG_BAO_DA_DOC';
EXEC #thu 'UQ19', N'IX_MAU_LICH_TAP_SoBuoiTuan: hai lịch mẫu cùng 3 buổi/tuần', 'LOI', N'INSERT MAU_LICH_TAP (SoBuoiTuan, TenLich) VALUES (3, N''Trùng'')', 'IX_MAU_LICH_TAP_SoBuoiTuan';
EXEC #thu 'UQ20', N'PK_MAU_BAI_TAP: hai bài cùng thứ tự trong một buổi mẫu', 'LOI', N'INSERT MAU_BAI_TAP (MaMau, ThuTrongTuan, ThuTu, MaBaiTap) SELECT TOP (1) MaMau, ThuTrongTuan, ThuTu, MaBaiTap FROM MAU_BAI_TAP', 'PK_MAU_BAI_TAP';
EXEC #thu 'UQ21', N'PK_MUC_TIEU_TAP: hai quy tắc cùng tên mục tiêu', 'LOI', N'INSERT MUC_TIEU_TAP (TenMucTieu, SoLanChinhToiThieu, SoLanChinhToiDa, SoLanPhuToiThieu, SoLanPhuToiDa, SoHiepToiDa, SoBaiToiDa, NghiChinhGiay, NghiPhuGiay, TyLeCardio, PhutCardioToiThieu) VALUES (N''Tăng cơ'', 6, 8, 10, 12, 3, 8, 120, 60, 0, 0)', 'PK_MUC_TIEU_TAP';
EXEC #thu 'UQ22', N'IX_DANH_MUC_LOI_AI_MaBaiTap_ThuTu: hai luật cùng thứ tự trong một bài', 'LOI', N'UPDATE DANH_MUC_LOI_AI SET ThuTu = 1 WHERE MaLoi = ''SQ-TORSO''', 'IX_DANH_MUC_LOI_AI_MaBaiTap_ThuTu';
EXEC #thu 'UQ23', N'PK_BAI_SUA_LOI: một bài sửa hai lần cho cùng mã lỗi', 'LOI', N'INSERT BAI_SUA_LOI (MaLoi, MaBaiTapSua, ThuTu, SoHiep, SoLan, NguonThamKhao) SELECT TOP (1) MaLoi, MaBaiTapSua, 9, 1, 1, N''x'' FROM BAI_SUA_LOI', 'PK_BAI_SUA_LOI';
EXEC #thu 'UQ24', N'PK_BAI_THEM_BUOI_TAP: thêm một bài hai lần vào cùng buổi', 'LOI', N'INSERT BAI_THEM_BUOI_TAP (MaBuoiTap, MaBaiTap, SoHiep, SoLan, NgayThem) VALUES ({buoi}, {bai}, 3, 10, SYSUTCDATETIME()), ({buoi}, {bai}, 3, 10, SYSUTCDATETIME())', 'PK_BAI_THEM_BUOI_TAP';
EXEC #thu 'UQ25', N'IX_CHECKIN_NGHI_NGOI_MaHoiVien_Ngay: hai check-in cùng ngày', 'LOI', N'INSERT CHECKIN_NGHI_NGOI (MaHoiVien, Ngay, GioNgu, NangLuong, DauCo, ThoiDiem) VALUES ({hv}, ''2000-01-02'', 7, 3, 2, SYSUTCDATETIME()), ({hv}, ''2000-01-02'', 6, 3, 2, SYSUTCDATETIME())', 'IX_CHECKIN_NGHI_NGOI_MaHoiVien_Ngay';
EXEC #thu 'UQ26', N'PK_CAI_DAT_HOI_VIEN: thêm dòng cài đặt thứ hai cho hội viên đã có', 'LOI', N'INSERT CAI_DAT_HOI_VIEN (MaHoiVien, BatDinhDuong) VALUES ({hv}, 0)', 'PK_CAI_DAT_HOI_VIEN';
EXEC #thu 'UQ27', N'PK_THAM_SO_HE_THONG: trùng mã tham số', 'LOI', N'INSERT THAM_SO_HE_THONG (MaThamSo, GiaTri, DonVi, MoTa, NguonThamKhao) VALUES (''NGU_IT_GIO'', 5, N''giờ'', N''x'', N''x'')', 'PK_THAM_SO_HE_THONG';
EXEC #thu 'FKND', N'FK_BAO_LUU_NHAN_VIEN_MaNguoiDuyet: người duyệt không tồn tại', 'LOI', N'UPDATE BAO_LUU SET MaNguoiDuyet = -999 WHERE MaBaoLuu = {bl}', 'FK_BAO_LUU_NHAN_VIEN_MaNguoiDuyet';

-- ===== 3. Khóa ngoại, sinh tự động từ sys.foreign_keys =====
-- (a) Con trỏ tới mã cha không tồn tại: phải bị từ chối bởi đúng khóa ngoại đó.
-- (b) Khóa ngoại NO ACTION: xóa dòng cha đang được tham chiếu phải bị từ chối.
DECLARE @fk sysname, @con sysname, @cot sysname, @cha sysname, @cotCha sysname, @xoa nvarchar(60), @n int = 0, @sql nvarchar(max), @rb nvarchar(220), @ma nvarchar(12);
DECLARE f CURSOR LOCAL FAST_FORWARD FOR
    SELECT fk.name, OBJECT_NAME(fk.parent_object_id), COL_NAME(fkc.parent_object_id, fkc.parent_column_id),
           OBJECT_NAME(fk.referenced_object_id), COL_NAME(fkc.referenced_object_id, fkc.referenced_column_id), fk.delete_referential_action_desc
    FROM sys.foreign_keys fk JOIN sys.foreign_key_columns fkc ON fkc.constraint_object_id = fk.object_id
    ORDER BY OBJECT_NAME(fk.parent_object_id), fk.name;
OPEN f; FETCH NEXT FROM f INTO @fk, @con, @cot, @cha, @cotCha, @xoa;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @n += 1;
    SET @ma = 'FK' + RIGHT('0' + CAST(@n AS varchar(3)), 2) + 'a';
    SET @rb = @fk + N': ' + @con + N'.' + @cot + N' trỏ tới mã không tồn tại';
    SET @sql = N'IF NOT EXISTS (SELECT 1 FROM ' + QUOTENAME(@con) + N' WHERE ' + QUOTENAME(@cot) + N' IS NOT NULL) THROW 50001, N''Thiếu dữ liệu nền'', 1; '
             + N'UPDATE TOP (1) ' + QUOTENAME(@con) + N' SET ' + QUOTENAME(@cot) + N' = -999 WHERE ' + QUOTENAME(@cot) + N' IS NOT NULL';
    -- MAU_BUOI_TAP rows all have MAU_BAI_TAP children (no ON UPDATE CASCADE), so the child FK would fire first: insert an orphan instead.
    IF @con = N'MAU_BUOI_TAP' SET @sql = N'INSERT MAU_BUOI_TAP (MaMau, ThuTrongTuan, TenBuoi) VALUES (-999, 1, N''Kiểm thử'')';
    EXEC #thu @ma, @rb, 'LOI', @sql, @fk;
    IF @xoa = 'NO_ACTION'
    BEGIN
        SET @ma = 'FK' + RIGHT('0' + CAST(@n AS varchar(3)), 2) + 'b';
        SET @rb = @fk + N': xóa ' + @cha + N' khi ' + @con + N' còn tham chiếu';
        SET @sql = N'DELETE FROM ' + QUOTENAME(@cha) + N' WHERE ' + QUOTENAME(@cotCha) + N' = (SELECT TOP (1) ' + QUOTENAME(@cot) + N' FROM ' + QUOTENAME(@con) + N' WHERE ' + QUOTENAME(@cot) + N' IS NOT NULL)';
        EXEC #thu @ma, @rb, 'LOI', @sql;
    END
    FETCH NEXT FROM f INTO @fk, @con, @cot, @cha, @cotCha, @xoa;
END
CLOSE f; DEALLOCATE f;

-- (c) Khóa ngoại CASCADE (6, đều của Identity): xóa tài khoản và vai trò kéo theo dòng con.
EXEC #thu 'FKC1', N'CASCADE AspNetUsers: xóa tài khoản xóa luôn claim, login, token, gán vai trò', 'OK',
    N'DELETE FROM AspNetUsers WHERE Id = {uxoa}; IF EXISTS (SELECT 1 FROM AspNetUserClaims WHERE UserId = {uxoa}) OR EXISTS (SELECT 1 FROM AspNetUserLogins WHERE UserId = {uxoa}) OR EXISTS (SELECT 1 FROM AspNetUserTokens WHERE UserId = {uxoa}) OR EXISTS (SELECT 1 FROM AspNetUserRoles WHERE UserId = {uxoa}) THROW 50002, N''Còn dòng con'', 1;';
EXEC #thu 'FKC2', N'CASCADE AspNetRoles: xóa vai trò xóa luôn claim và gán vai trò', 'OK',
    N'DELETE FROM AspNetRoles WHERE Id = {role2}; IF EXISTS (SELECT 1 FROM AspNetRoleClaims WHERE RoleId = {role2}) OR EXISTS (SELECT 1 FROM AspNetUserRoles WHERE RoleId = {role2}) THROW 50002, N''Còn dòng con'', 1;';

EXEC #thu 'FKC3', N'CASCADE KET_QUA_PHAN_TICH_AI: xóa lần phân tích xóa luôn chi tiết lỗi', 'OK',
    N'DELETE FROM KET_QUA_PHAN_TICH_AI WHERE MaPhanTich = {ai}; IF EXISTS (SELECT 1 FROM CHI_TIET_LOI_AI WHERE MaPhanTich = {ai}) THROW 50003, N''Còn chi tiết lỗi'', 1;';
EXEC #thu 'FKC4', N'CASCADE MAU_LICH_TAP: xóa lịch mẫu 3 buổi (sau khi gỡ kế hoạch đang dùng, FK32b chặn) xóa luôn buổi mẫu và bài mẫu', 'OK',
    N'DECLARE @m int = (SELECT MaMau FROM MAU_LICH_TAP WHERE SoBuoiTuan = 3); UPDATE KE_HOACH_TAP_LUYEN SET MaMau = NULL WHERE MaMau = @m; DELETE FROM MAU_LICH_TAP WHERE MaMau = @m; IF EXISTS (SELECT 1 FROM MAU_BUOI_TAP WHERE MaMau = @m) OR EXISTS (SELECT 1 FROM MAU_BAI_TAP WHERE MaMau = @m) THROW 50004, N''Còn dòng con'', 1;';

-- Biến bảng không bị ROLLBACK hoàn tác, nên chép kết quả ra trước khi hoàn tác dữ liệu nền.
DECLARE @kq TABLE (STT int, Ma nvarchar(12), RangBuoc nvarchar(220), MongDoi varchar(3), ThucTe varchar(3), KetQua nvarchar(10), Loi nvarchar(300));
INSERT @kq SELECT * FROM #kq;
ROLLBACK TRANSACTION;

-- ===== Kết quả =====
SELECT STT, Ma, RangBuoc, MongDoi, ThucTe, KetQua, Loi FROM @kq ORDER BY STT;
SELECT LEFT(Ma, 2) AS Nhom, COUNT(*) AS SoPhepThu, SUM(CASE WHEN KetQua = N'Đạt' THEN 1 ELSE 0 END) AS Dat,
       SUM(CASE WHEN KetQua = N'Đạt' THEN 0 ELSE 1 END) AS KhongDat
FROM @kq GROUP BY LEFT(Ma, 2) ORDER BY Nhom;
SELECT (SELECT COUNT(*) FROM AspNetUsers WHERE UserName LIKE N'kt[_]%') AS DuLieuNenConSot;
GO
