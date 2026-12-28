-- Kiểm thử ràng buộc toàn vẹn ở tầng CSDL, bao gồm các bảng dinh dưỡng (sau migration NutritionTables).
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
INSERT HO_SO_DUNG_CU (MaHoSo, MaDungCu) SELECT id, N'Dumbbell' FROM #fx WHERE ten='hoso';
INSERT HO_SO_NHOM_CO_UU_TIEN (MaHoSo, NhomCo) SELECT id, N'Ngực' FROM #fx WHERE ten='hoso';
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
-- Lần 500, để các ca CK62 tự thêm lần 1 và 2.
INSERT CHI_TIET_LAN_TAP_AI (MaPhanTich, LanThu, GocGoi, GiayXuong, Dat) SELECT id, 500, 100, 1.5, 1 FROM #fx WHERE ten='ai';
INSERT LOI_TUNG_LAN_AI (MaPhanTich, LanThu, MaLoi) SELECT id, 500, 'SQ-DEPTH' FROM #fx WHERE ten='ai';
INSERT THONG_BAO_DA_DOC (MaHoiVien, MaThongBao, NgayDoc) SELECT id, 'plan-1', @now FROM #fx WHERE ten='hv';
INSERT BAO_LUU (MaDangKy, NgayBatDau, SoNgay, TrangThai, MaNguoiTao, NgayTao, MaNguoiDuyet) SELECT (SELECT id FROM #fx WHERE ten='dk'), @today, 7, N'ChoDuyet', (SELECT id FROM #fx WHERE ten='nv'), @now, (SELECT id FROM #fx WHERE ten='nv');
INSERT #fx VALUES ('bl', SCOPE_IDENTITY());
INSERT CA_LAM (MaNhanVien, TuLuc, DenLuc, TienMatHeThong, TienMatThucDem, QrHeThong) SELECT id, @today, @now, 0, 0, 0 FROM #fx WHERE ten='nv';
INSERT #fx VALUES ('ca', SCOPE_IDENTITY());
INSERT CHI_SO_CO_THE (MaHoiVien, NgayDo, ChieuCaoCm, CanNangKg) SELECT id, @today, 170, 70 FROM #fx WHERE ten='hv'; INSERT #fx VALUES ('cs', SCOPE_IDENTITY());
INSERT CAI_DAT_HOI_VIEN (MaHoiVien, BatDinhDuong) SELECT id, 0 FROM #fx WHERE ten='hv';
INSERT CHECKIN_NGHI_NGOI (MaHoiVien, Ngay, GioNgu, NangLuong, DauCo, SucKhoe, TamTrang, ThoiDiem) SELECT id, @today, 7, 3, 2, 'Khoe', 3, SYSUTCDATETIME() FROM #fx WHERE ten='hv';
INSERT #fx VALUES ('cinn', SCOPE_IDENTITY());
INSERT CHECKIN_DAU_CO (MaCheckIn, NhomCo, MucDau) SELECT id, N'Đùi trước', 3 FROM #fx WHERE ten='cinn';
INSERT #fx VALUES ('cidc', SCOPE_IDENTITY());
INSERT YEU_CAU_DAT_LAI_MAT_KHAU (MaHoiVien, SoDienThoai, TrangThai, GhiChu, NgayTao, MaNhanVienXuLy, NgayXuLy)
SELECT h.id, N'0900000001', 'ChoXuLy', N'KT quên mật khẩu', @now, n.id, @now FROM #fx h CROSS JOIN #fx n WHERE h.ten='hv' AND n.ten='nv';
INSERT #fx VALUES ('ycmk', SCOPE_IDENTITY());
INSERT NHAN_SU (HoTen, SoDienThoai, DangLam) VALUES (N'KT nhân sự 1', '0900000011', 1); INSERT #fx VALUES ('ns', SCOPE_IDENTITY());
INSERT NHAN_SU (HoTen, SoDienThoai, DangLam) VALUES (N'KT nhân sự 2', '0900000012', 1); INSERT #fx VALUES ('ns2', SCOPE_IDENTITY());
INSERT LICH_PHAN_CA (Ngay, Ca, MaNhanSu) SELECT CAST('2099-01-01' AS date), 'Sang', id FROM #fx WHERE ten='ns';
INSERT #fx VALUES ('lpc', SCOPE_IDENTITY());
INSERT NHAT_KY_DANG_NHAP (ThoiDiem, DiaChiIp, VaiTro, KetQua, MaTaiKhoan, NgoaiCa) SELECT @now, '127.0.0.1', 'NhanVien', 'ThanhCong', id, 0 FROM #fx WHERE ten='unv';
INSERT #fx VALUES ('nkdn', SCOPE_IDENTITY());
-- Các dòng nutrition dưới đây chỉ là fixture ràng buộc, không phải dữ liệu dinh dưỡng mẫu.
INSERT NOI_BAN (TenNoiBan, LoaiNoiBan) VALUES (N'KT nơi bán', 'SieuThi'); INSERT #fx VALUES ('nban', SCOPE_IDENTITY());
INSERT NGUONG_AN_TOAN (MaNguong, GiaTri, DonVi, MucCanhBao, DieuKienApDung, Nguon)
VALUES ('KT_THRESHOLD', 1, N'g', 'Info', 'KT', N'KT fixture');
INSERT THUC_PHAM (TenThucPham, NhomNOVA, KcalMoi100G, ProteinGMoi100G, ChatBeoGMoi100G, ChatBeoBaoHoaGMoi100G,
                  DuongTuDoGMoi100G, MuoiGMoi100G, LaThitDo, LaThitCheBien, LaCaNhieuThuyNgan, Nguon)
VALUES (N'KT thực phẩm', 1, 100, 10, 2, 1, 0, 0, 0, 0, 0, N'KT fixture'); INSERT #fx VALUES ('food', SCOPE_IDENTITY());
INSERT MON_AN (TenMon, LoaiBua, CachCheBien) VALUES (N'KT món', 'Sang', 'Luoc'); INSERT #fx VALUES ('dish', SCOPE_IDENTITY());
INSERT CONG_THUC_MON (MaMonAn, MaThucPham, SoGram) SELECT d.id, f.id, 100 FROM #fx d CROSS JOIN #fx f WHERE d.ten='dish' AND f.ten='food';
INSERT GIA_THUC_PHAM (MaThucPham, MaNoiBan, GiaVnd, KhoiLuongGram, NgayGhiNhan, LaKhuyenMai, LaDuLieuMau)
SELECT f.id, n.id, 10000, 100, CAST(@today AS date), 0, 1 FROM #fx f CROSS JOIN #fx n WHERE f.ten='food' AND n.ten='nban';
INSERT #fx VALUES ('price', SCOPE_IDENTITY());
INSERT HO_SO_DINH_DUONG (MaHoiVien, MucTieu, HeSoVanDong, NganSachNgayVnd, BenhThan, MangThai, ChoConBu, BenhNenKhac)
SELECT id, N'Duy trì', 1.5, 80000, 0, 0, 0, 0 FROM #fx WHERE ten='hv';
INSERT GIA_RIENG_HOI_VIEN (MaHoiVien, MaThucPham, GiaVnd, KhoiLuongGram, NgayCapNhat)
SELECT h.id, f.id, 10000, 100, CAST(@today AS date) FROM #fx h CROSS JOIN #fx f WHERE h.ten='hv' AND f.ten='food';
INSERT NGUYEN_LIEU_DA_MUA (MaHoiVien, TuanBatDau, MaThucPham, NgayMua)
SELECT h.id, '2026-12-28', f.id, '2026-12-28' FROM #fx h CROSS JOIN #fx f WHERE h.ten='hv' AND f.ten='food';
INSERT BUA_AN_GOI_Y (MaHoiVien, Ngay, LoaiBua, MaMonAn, TrangThai)
SELECT h.id, CAST(@today AS date), 'Sang', d.id, 'GoiY' FROM #fx h CROSS JOIN #fx d WHERE h.ten='hv' AND d.ten='dish';
INSERT #fx VALUES ('meal', SCOPE_IDENTITY());

-- ===== 1. CHECK: mỗi ràng buộc một câu vi phạm (LOI) và một câu ở biên hợp lệ (OK) =====
EXEC #thu 'CK02a', N'CK_BAO_LUU_SoNgay: SoNgay = 8', 'LOI', N'UPDATE BAO_LUU SET SoNgay = 8 WHERE MaBaoLuu = {bl}', 'CK_BAO_LUU_SoNgay';
EXEC #thu 'CK02b', N'CK_BAO_LUU_SoNgay: SoNgay = 0', 'LOI', N'UPDATE BAO_LUU SET SoNgay = 0 WHERE MaBaoLuu = {bl}', 'CK_BAO_LUU_SoNgay';
EXEC #thu 'CK02c', N'CK_BAO_LUU_SoNgay: SoNgay = 7', 'OK', N'UPDATE BAO_LUU SET SoNgay = 7 WHERE MaBaoLuu = {bl}';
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
EXEC #thu 'CK18d', N'CK_GOI_TAP_ThoiHan: 12 tháng (chỉ có gói 1 và 3 tháng)', 'LOI', N'UPDATE GOI_TAP SET ThoiHanThang = 12 WHERE MaGoiTap = {goi}', 'CK_GOI_TAP_ThoiHan';
EXEC #thu 'CK18e', N'CK_GOI_TAP_ThoiHan: 3 tháng', 'OK', N'UPDATE GOI_TAP SET ThoiHanThang = 3 WHERE MaGoiTap = {goi}';
EXEC #thu 'CK18c', N'CK_GOI_TAP_ThoiHan: 0 tháng, 1 ngày (vé ngày)', 'OK', N'UPDATE GOI_TAP SET ThoiHanThang = 0, ThoiHanNgay = 1 WHERE MaGoiTap = {goi}';
EXEC #thu 'CK19a', N'CK_GOI_TAP_Gia: GiaTien = -1', 'LOI', N'UPDATE GOI_TAP SET GiaTien = -1 WHERE MaGoiTap = {goi}', 'CK_GOI_TAP_Gia';
EXEC #thu 'CK19b', N'CK_GOI_TAP_Gia: GiaTien = 0', 'OK', N'UPDATE GOI_TAP SET GiaTien = 0 WHERE MaGoiTap = {goi}';
EXEC #thu 'CK20a', N'CK_HANG_HOA_GiaBan: GiaBan = -1', 'LOI', N'UPDATE HANG_HOA SET GiaBan = -1 WHERE MaHangHoa = {hh}', 'CK_HANG_HOA_GiaBan';
EXEC #thu 'CK20b', N'CK_HANG_HOA_GiaBan: GiaBan = 0', 'OK', N'UPDATE HANG_HOA SET GiaBan = 0 WHERE MaHangHoa = {hh}';
EXEC #thu 'CK20c', N'CK_HANG_HOA_DonViTinh: 1 chai', 'LOI', N'UPDATE HANG_HOA SET DonViTinh = N''1 chai'' WHERE MaHangHoa = {hh}', 'CK_HANG_HOA_DonViTinh';
EXEC #thu 'CK20d', N'CK_HANG_HOA_DonViTinh: hộp', 'OK', N'UPDATE HANG_HOA SET DonViTinh = N''hộp'' WHERE MaHangHoa = {hh}';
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
EXEC #thu 'CK30b', N'CK_THANH_TOAN_SoTien: 0 đồng (khuyến mãi tới 100%, chốt 20/12/2026)', 'OK', N'UPDATE THANH_TOAN SET SoTien = 0 WHERE MaThanhToan = {tt}';
EXEC #thu 'CK30c', N'CK_THANH_TOAN_SoTien: 1 đồng', 'OK', N'UPDATE THANH_TOAN SET SoTien = 1 WHERE MaThanhToan = {tt}';
EXEC #thu 'CK31a', N'CK_AI_ChuSoHuu: có cả buổi tập và hội viên', 'LOI', N'UPDATE KET_QUA_PHAN_TICH_AI SET MaHoiVien = {hv} WHERE MaPhanTich = {ai}', 'CK_AI_ChuSoHuu';
EXEC #thu 'CK31b', N'CK_AI_ChuSoHuu: không có buổi tập lẫn hội viên', 'LOI', N'UPDATE KET_QUA_PHAN_TICH_AI SET MaHoiVien = NULL WHERE MaPhanTich = {ai2}', 'CK_AI_ChuSoHuu';
EXEC #thu 'CK31c', N'CK_AI_ChuSoHuu: lần tập thử chỉ có hội viên', 'OK', N'UPDATE KET_QUA_PHAN_TICH_AI SET SoLanDemDuoc = 4 WHERE MaPhanTich = {ai2}';
EXEC #thu 'CK32a', N'CK_AI_SoLanDemTay: -1 lần', 'LOI', N'UPDATE KET_QUA_PHAN_TICH_AI SET SoLanDemTay = -1 WHERE MaPhanTich = {ai2}', 'CK_AI_SoLanDemTay';
EXEC #thu 'CK32b', N'CK_AI_SoLanDemTay: 0 lần và để trống', 'OK', N'UPDATE KET_QUA_PHAN_TICH_AI SET SoLanDemTay = 0 WHERE MaPhanTich = {ai2}; UPDATE KET_QUA_PHAN_TICH_AI SET SoLanDemTay = NULL WHERE MaPhanTich = {ai2}';
EXEC #thu 'CK33a', N'CK_AI_Fps: 0 khung/giây', 'LOI', N'UPDATE KET_QUA_PHAN_TICH_AI SET Fps = 0 WHERE MaPhanTich = {ai2}', 'CK_AI_Fps';
EXEC #thu 'CK33b', N'CK_AI_Fps: 241 khung/giây', 'LOI', N'UPDATE KET_QUA_PHAN_TICH_AI SET Fps = 241 WHERE MaPhanTich = {ai2}', 'CK_AI_Fps';
EXEC #thu 'CK33c', N'CK_AI_Fps: 0.1 và 240', 'OK', N'UPDATE KET_QUA_PHAN_TICH_AI SET Fps = 0.1 WHERE MaPhanTich = {ai2}; UPDATE KET_QUA_PHAN_TICH_AI SET Fps = 240 WHERE MaPhanTich = {ai2}';
EXEC #thu 'CK60a', N'CK_AI_NoiDau: nơi đau ngoài danh sách', 'LOI', N'UPDATE KET_QUA_PHAN_TICH_AI SET NoiDau = N''Sai'' WHERE MaPhanTich = {ai}', 'CK_AI_NoiDau';
EXEC #thu 'CK60b', N'CK_AI_NoiDau: Đầu gối và để trống', 'OK', N'UPDATE KET_QUA_PHAN_TICH_AI SET NoiDau = N''Đầu gối'' WHERE MaPhanTich = {ai}; UPDATE KET_QUA_PHAN_TICH_AI SET NoiDau = NULL WHERE MaPhanTich = {ai}';
EXEC #thu 'CK61a', N'CK_AI_NoiMoi: nơi mỏi ngoài danh sách', 'LOI', N'UPDATE KET_QUA_PHAN_TICH_AI SET NoiMoi = N''Sai'' WHERE MaPhanTich = {ai}', 'CK_AI_NoiMoi';
EXEC #thu 'CK61b', N'CK_AI_NoiMoi: Mông và để trống', 'OK', N'UPDATE KET_QUA_PHAN_TICH_AI SET NoiMoi = N''Mông'' WHERE MaPhanTich = {ai}; UPDATE KET_QUA_PHAN_TICH_AI SET NoiMoi = NULL WHERE MaPhanTich = {ai}';
EXEC #thu 'CK62a', N'CK_LAN_TAP_AI_LanThu: lần 0', 'LOI', N'INSERT CHI_TIET_LAN_TAP_AI (MaPhanTich, LanThu, GocGoi, GocThan, TiLeNhacGot, GiayXuong, Dat) VALUES ({ai}, 0, 100, 30, 0.01, 1.5, 1)', 'CK_LAN_TAP_AI_LanThu';
EXEC #thu 'CK62b', N'CK_LAN_TAP_AI_GocGoi: 181 độ', 'LOI', N'INSERT CHI_TIET_LAN_TAP_AI (MaPhanTich, LanThu, GocGoi, GocThan, TiLeNhacGot, GiayXuong, Dat) VALUES ({ai}, 1, 181, 30, 0.01, 1.5, 1)', 'CK_LAN_TAP_AI_GocGoi';
EXEC #thu 'CK62c', N'CK_LAN_TAP_AI_GocThan: -1 độ', 'LOI', N'INSERT CHI_TIET_LAN_TAP_AI (MaPhanTich, LanThu, GocGoi, GocThan, TiLeNhacGot, GiayXuong, Dat) VALUES ({ai}, 1, 100, -1, 0.01, 1.5, 1)', 'CK_LAN_TAP_AI_GocThan';
EXEC #thu 'CK62d', N'CK_LAN_TAP_AI_TiLeNhacGot: âm', 'LOI', N'INSERT CHI_TIET_LAN_TAP_AI (MaPhanTich, LanThu, GocGoi, GocThan, TiLeNhacGot, GiayXuong, Dat) VALUES ({ai}, 1, 100, 30, -0.01, 1.5, 1)', 'CK_LAN_TAP_AI_TiLeNhacGot';
EXEC #thu 'CK62e', N'CK_LAN_TAP_AI_GiayXuong: âm', 'LOI', N'INSERT CHI_TIET_LAN_TAP_AI (MaPhanTich, LanThu, GocGoi, GocThan, TiLeNhacGot, GiayXuong, Dat) VALUES ({ai}, 1, 100, 30, 0.01, -1, 1)', 'CK_LAN_TAP_AI_GiayXuong';
EXEC #thu 'CK62f', N'CHI_TIET_LAN_TAP_AI: đủ số đo, và lần không đo được thân, gót, nhịp', 'OK', N'INSERT CHI_TIET_LAN_TAP_AI (MaPhanTich, LanThu, GocGoi, GocThan, TiLeNhacGot, GiayXuong, Dat) VALUES ({ai}, 1, 100, 30, 0.01, 1.5, 1); INSERT CHI_TIET_LAN_TAP_AI (MaPhanTich, LanThu, GocGoi, GocThan, TiLeNhacGot, GiayXuong, Dat) VALUES ({ai}, 2, 0, NULL, NULL, NULL, 0)';
EXEC #thu 'CK62g', N'PK_CHI_TIET_LAN_TAP_AI: một lần tập ghi hai dòng', 'LOI', N'INSERT CHI_TIET_LAN_TAP_AI (MaPhanTich, LanThu, GocGoi, GocThan, TiLeNhacGot, GiayXuong, Dat) VALUES ({ai}, 1, 100, 30, 0.01, 1.5, 1); INSERT CHI_TIET_LAN_TAP_AI (MaPhanTich, LanThu, GocGoi, GocThan, TiLeNhacGot, GiayXuong, Dat) VALUES ({ai}, 1, 90, 30, 0.01, 1.5, 1)', 'PK_CHI_TIET_LAN_TAP_AI';
EXEC #thu 'CK62h', N'FK CHI_TIET_LAN_TAP_AI: lần phân tích không tồn tại', 'LOI', N'INSERT CHI_TIET_LAN_TAP_AI (MaPhanTich, LanThu, GocGoi, GocThan, TiLeNhacGot, GiayXuong, Dat) VALUES (-1, 1, 100, 30, 0.01, 1.5, 1)', 'FK_CHI_TIET_LAN_TAP_AI';
EXEC #thu 'CK62i', N'CASCADE KET_QUA_PHAN_TICH_AI: xóa lần phân tích xóa luôn số đo từng lần', 'OK', N'INSERT CHI_TIET_LAN_TAP_AI (MaPhanTich, LanThu, GocGoi, GocThan, TiLeNhacGot, GiayXuong, Dat) VALUES ({ai}, 1, 100, 30, 0.01, 1.5, 1); DELETE FROM KET_QUA_PHAN_TICH_AI WHERE MaPhanTich = {ai}; IF EXISTS (SELECT 1 FROM CHI_TIET_LAN_TAP_AI WHERE MaPhanTich = {ai}) THROW 50003, N''Còn số đo từng lần'', 1;';
EXEC #thu 'CK62k', N'CK_LAN_TAP_AI_GocOngChan: 91 độ', 'LOI', N'INSERT CHI_TIET_LAN_TAP_AI (MaPhanTich, LanThu, GocGoi, GocOngChan, Dat) VALUES ({ai}, 1, 100, 91, 1)', 'CK_LAN_TAP_AI_GocOngChan';
EXEC #thu 'CK62l', N'CK_LAN_TAP_AI_GocOngChan: -1 độ', 'LOI', N'INSERT CHI_TIET_LAN_TAP_AI (MaPhanTich, LanThu, GocGoi, GocOngChan, Dat) VALUES ({ai}, 1, 100, -1, 1)', 'CK_LAN_TAP_AI_GocOngChan';
EXEC #thu 'CK62m', N'CK_LAN_TAP_AI_GocOngChan: 90 độ và để trống', 'OK', N'INSERT CHI_TIET_LAN_TAP_AI (MaPhanTich, LanThu, GocGoi, GocOngChan, Dat) VALUES ({ai}, 1, 100, 90, 1); INSERT CHI_TIET_LAN_TAP_AI (MaPhanTich, LanThu, GocGoi, Dat) VALUES ({ai}, 2, 100, 1)';
EXEC #thu 'CK63a', N'LOI_TUNG_LAN_AI: lần đã có lỗi thêm một gợi ý', 'OK', N'INSERT LOI_TUNG_LAN_AI (MaPhanTich, LanThu, MaLoi) VALUES ({ai}, 500, ''SQ-TEMPO'')';
EXEC #thu 'CK63b', N'PK_LOI_TUNG_LAN_AI: một lỗi ghi hai lần cho cùng lần tập', 'LOI', N'INSERT LOI_TUNG_LAN_AI (MaPhanTich, LanThu, MaLoi) VALUES ({ai}, 500, ''SQ-DEPTH'')', 'PK_LOI_TUNG_LAN_AI';
EXEC #thu 'CK63c', N'FK LOI_TUNG_LAN_AI: lần tập chưa có số đo', 'LOI', N'INSERT LOI_TUNG_LAN_AI (MaPhanTich, LanThu, MaLoi) VALUES ({ai}, 499, ''SQ-DEPTH'')', 'FK_LOI_TUNG_LAN_AI_CHI_TIET_LAN_TAP_AI';
EXEC #thu 'CK63d', N'FK LOI_TUNG_LAN_AI: mã lỗi ngoài danh mục', 'LOI', N'INSERT LOI_TUNG_LAN_AI (MaPhanTich, LanThu, MaLoi) VALUES ({ai}, 500, ''SQ-KNEE'')', 'FK_LOI_TUNG_LAN_AI_DANH_MUC_LOI_AI';
EXEC #thu 'CK63e', N'CASCADE KET_QUA_PHAN_TICH_AI: xóa lần phân tích xóa luôn lỗi từng lần', 'OK', N'DELETE FROM KET_QUA_PHAN_TICH_AI WHERE MaPhanTich = {ai}; IF EXISTS (SELECT 1 FROM LOI_TUNG_LAN_AI WHERE MaPhanTich = {ai}) THROW 50004, N''Còn lỗi từng lần'', 1;';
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
EXEC #thu 'CK40e', N'CK_DANH_MUC_LOI_AI_MaLoiKem: luật kèm chính nó', 'LOI', N'UPDATE DANH_MUC_LOI_AI SET MaLoiKem = MaLoi WHERE MaLoi = ''SQ-HEEL''', 'CK_DANH_MUC_LOI_AI_MaLoiKem';
EXEC #thu 'CK40f', N'FK DANH_MUC_LOI_AI.MaLoiKem: kèm mã không có', 'LOI', N'UPDATE DANH_MUC_LOI_AI SET MaLoiKem = ''SQ-KNEE'' WHERE MaLoi = ''SQ-HEEL''', 'FK_DANH_MUC_LOI_AI_DANH_MUC_LOI_AI_MaLoiKem';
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
EXEC #thu 'UQ04', N'IX_CA_LAM_MaNhanVien_TuLuc: hai ca cùng giờ bắt đầu', 'LOI', N'INSERT CA_LAM (MaNhanVien, TuLuc, DenLuc, TienMatHeThong, TienMatThucDem, QrHeThong) SELECT MaNhanVien, TuLuc, DenLuc, 0, 0, 0 FROM CA_LAM WHERE MaCa = {ca}', 'IX_CA_LAM_MaNhanVien_TuLuc';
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
-- Dữ liệu nền riêng cho nhóm này: bài thêm vào buổi, bảo lưu do hội viên gửi, kế hoạch lấy từ lịch mẫu.
INSERT BAI_THEM_BUOI_TAP (MaBuoiTap, MaBaiTap, SoHiep, SoLan, MaLoiNguon, NgayThem) SELECT (SELECT id FROM #fx WHERE ten='buoi'), (SELECT MAX(MaBaiTap) FROM BAI_TAP), 3, 10, 'SQ-HEEL', SYSUTCDATETIME();
INSERT BAO_LUU (MaDangKy, NgayBatDau, SoNgay, TrangThai, MaHoiVienYeuCau, NgayTao) SELECT (SELECT id FROM #fx WHERE ten='dk'), SYSUTCDATETIME(), 5, N'TuChoi', id, SYSUTCDATETIME() FROM #fx WHERE ten='hv';
UPDATE KE_HOACH_TAP_LUYEN SET MaMau = (SELECT MIN(MaMau) FROM MAU_LICH_TAP) WHERE MaKeHoach = (SELECT id FROM #fx WHERE ten='kh');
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
    -- The same for a rep that has a LOI_TUNG_LAN_AI row.
    IF @con = N'CHI_TIET_LAN_TAP_AI' SET @sql = N'INSERT CHI_TIET_LAN_TAP_AI (MaPhanTich, LanThu, GocGoi, Dat) VALUES (-999, 1, 90, 1)';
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

-- (c) Khóa ngoại CASCADE của Identity: xóa tài khoản và vai trò kéo theo dòng con.
EXEC #thu 'FKC1', N'CASCADE AspNetUsers: xóa tài khoản xóa luôn claim, login, token, gán vai trò', 'OK',
    N'DELETE FROM AspNetUsers WHERE Id = {uxoa}; IF EXISTS (SELECT 1 FROM AspNetUserClaims WHERE UserId = {uxoa}) OR EXISTS (SELECT 1 FROM AspNetUserLogins WHERE UserId = {uxoa}) OR EXISTS (SELECT 1 FROM AspNetUserTokens WHERE UserId = {uxoa}) OR EXISTS (SELECT 1 FROM AspNetUserRoles WHERE UserId = {uxoa}) THROW 50002, N''Còn dòng con'', 1;';
EXEC #thu 'FKC2', N'CASCADE AspNetRoles: xóa vai trò xóa luôn claim và gán vai trò', 'OK',
    N'DELETE FROM AspNetRoles WHERE Id = {role2}; IF EXISTS (SELECT 1 FROM AspNetRoleClaims WHERE RoleId = {role2}) OR EXISTS (SELECT 1 FROM AspNetUserRoles WHERE RoleId = {role2}) THROW 50002, N''Còn dòng con'', 1;';

EXEC #thu 'FKC3', N'CASCADE KET_QUA_PHAN_TICH_AI: xóa lần phân tích xóa luôn chi tiết lỗi', 'OK',
    N'DELETE FROM KET_QUA_PHAN_TICH_AI WHERE MaPhanTich = {ai}; IF EXISTS (SELECT 1 FROM CHI_TIET_LOI_AI WHERE MaPhanTich = {ai}) THROW 50003, N''Còn chi tiết lỗi'', 1;';
EXEC #thu 'FKC4', N'CASCADE MAU_LICH_TAP: xóa lịch mẫu 3 buổi (sau khi gỡ kế hoạch đang dùng, FK32b chặn) xóa luôn buổi mẫu và bài mẫu', 'OK',
    N'DECLARE @m int = (SELECT MaMau FROM MAU_LICH_TAP WHERE SoBuoiTuan = 3); UPDATE KE_HOACH_TAP_LUYEN SET MaMau = NULL WHERE MaMau = @m; DELETE FROM MAU_LICH_TAP WHERE MaMau = @m; IF EXISTS (SELECT 1 FROM MAU_BUOI_TAP WHERE MaMau = @m) OR EXISTS (SELECT 1 FROM MAU_BAI_TAP WHERE MaMau = @m) THROW 50004, N''Còn dòng con'', 1;';

-- Bảo lưu do hội viên gửi: đúng một trong MaNguoiTao và MaHoiVienYeuCau phải có giá trị.
EXEC #thu 'FCK01', N'CK_BAO_LUU_NguoiTao: hai người tạo đều NULL', 'LOI', N'UPDATE BAO_LUU SET MaNguoiTao = NULL, MaHoiVienYeuCau = NULL WHERE MaBaoLuu = {bl}', 'CK_BAO_LUU_NguoiTao';
EXEC #thu 'FCK02', N'CK_BAO_LUU_NguoiTao: cả hai người tạo cùng có giá trị', 'LOI', N'UPDATE BAO_LUU SET MaNguoiTao = {nv}, MaHoiVienYeuCau = {hv} WHERE MaBaoLuu = {bl}', 'CK_BAO_LUU_NguoiTao';
EXEC #thu 'FCK03', N'CK_BAO_LUU_NguoiTao: chỉ hội viên tạo', 'OK', N'UPDATE BAO_LUU SET MaNguoiTao = NULL, MaHoiVienYeuCau = {hv} WHERE MaBaoLuu = {bl}';
EXEC #thu 'FFK01', N'FK_BAO_LUU_HOI_VIEN_MaHoiVienYeuCau: hội viên không tồn tại', 'LOI', N'UPDATE BAO_LUU SET MaNguoiTao = NULL, MaHoiVienYeuCau = 2147483647 WHERE MaBaoLuu = {bl}', 'FK_BAO_LUU_HOI_VIEN_MaHoiVienYeuCau';
-- ===== Nutrition: CHECK, UNIQUE, PK và FK của chín bảng mới =====
EXEC #thu 'NCK01', N'CK_THUC_PHAM_NhomNOVA: ngoài 1–4', 'LOI', N'UPDATE THUC_PHAM SET NhomNOVA = 5 WHERE MaThucPham = {food}', 'CK_THUC_PHAM_NhomNOVA';
EXEC #thu 'NCK02', N'CK_THUC_PHAM_DinhDuong: kcal âm', 'LOI', N'UPDATE THUC_PHAM SET KcalMoi100G = -1 WHERE MaThucPham = {food}', 'CK_THUC_PHAM_DinhDuong';
EXEC #thu 'NCK03', N'CK_NOI_BAN_Loai: mã cửa hàng không hợp lệ', 'LOI', N'UPDATE NOI_BAN SET LoaiNoiBan = ''Online'' WHERE MaNoiBan = {nban}', 'CK_NOI_BAN_Loai';
EXEC #thu 'NCK04', N'CK_GIA_THUC_PHAM_Gia: giá bằng 0', 'LOI', N'UPDATE GIA_THUC_PHAM SET GiaVnd = 0 WHERE MaGia = {price}', 'CK_GIA_THUC_PHAM_Gia';
EXEC #thu 'NCK05', N'CK_GIA_THUC_PHAM_KhoiLuong: khối lượng bằng 0', 'LOI', N'UPDATE GIA_THUC_PHAM SET KhoiLuongGram = 0 WHERE MaGia = {price}', 'CK_GIA_THUC_PHAM_KhoiLuong';
EXEC #thu 'NCK06', N'CK_MON_AN_LoaiBua: mã bữa không hợp lệ', 'LOI', N'UPDATE MON_AN SET LoaiBua = ''Phu'' WHERE MaMonAn = {dish}', 'CK_MON_AN_LoaiBua';
EXEC #thu 'NCK07', N'CK_MON_AN_CachCheBien: cách chế biến không hợp lệ', 'LOI', N'UPDATE MON_AN SET CachCheBien = ''ChienNgapDau'' WHERE MaMonAn = {dish}', 'CK_MON_AN_CachCheBien';
EXEC #thu 'NCK08', N'CK_CONG_THUC_MON_SoGram: khối lượng bằng 0', 'LOI', N'UPDATE CONG_THUC_MON SET SoGram = 0 WHERE MaMonAn = (SELECT id FROM #fx WHERE ten = ''dish'')', 'CK_CONG_THUC_MON_SoGram';
EXEC #thu 'NCK09', N'CK_CONG_THUC_MON_SoTrung: số trứng âm', 'LOI', N'UPDATE CONG_THUC_MON SET SoTrung = -1 WHERE MaMonAn = (SELECT id FROM #fx WHERE ten = ''dish'')', 'CK_CONG_THUC_MON_SoTrung';
EXEC #thu 'NCK10', N'CK_HO_SO_DINH_DUONG_MucTieu: mục tiêu ngoài danh sách', 'LOI', N'UPDATE HO_SO_DINH_DUONG SET MucTieu = N''Giảm mỡ'' WHERE MaHoiVien = {hv}', 'CK_HO_SO_DINH_DUONG_MucTieu';
EXEC #thu 'NCK11', N'CK_HO_SO_DINH_DUONG_HeSoVanDong: vượt 1,9', 'LOI', N'UPDATE HO_SO_DINH_DUONG SET HeSoVanDong = 2 WHERE MaHoiVien = {hv}', 'CK_HO_SO_DINH_DUONG_HeSoVanDong';
EXEC #thu 'NCK12', N'CK_HO_SO_DINH_DUONG_NganSach: ngân sách bằng 0', 'LOI', N'UPDATE HO_SO_DINH_DUONG SET NganSachNgayVnd = 0 WHERE MaHoiVien = {hv}', 'CK_HO_SO_DINH_DUONG_NganSach';
EXEC #thu 'NCK13', N'CK_BUA_AN_GOI_Y_TrangThai: trạng thái ngoài danh sách', 'LOI', N'UPDATE BUA_AN_GOI_Y SET TrangThai = ''Khac'' WHERE MaBuaAn = {meal}', 'CK_BUA_AN_GOI_Y_TrangThai';
EXEC #thu 'NCK14', N'CK_NGUONG_AN_TOAN_GiaTri: giá trị âm', 'LOI', N'INSERT NGUONG_AN_TOAN (MaNguong, GiaTri, DonVi, MucCanhBao, DieuKienApDung, Nguon) VALUES (''KT_BAD'', -1, N''g'', ''Red'', ''Daily'', N''KT'')', 'CK_NGUONG_AN_TOAN_GiaTri';
EXEC #thu 'NCK15', N'CK_NGUONG_AN_TOAN_MucCanhBao: mức không hợp lệ', 'LOI', N'INSERT NGUONG_AN_TOAN (MaNguong, GiaTri, DonVi, MucCanhBao, DieuKienApDung, Nguon) VALUES (''KT_BAD'', 1, N''g'', ''Critical'', ''Daily'', N''KT'')', 'CK_NGUONG_AN_TOAN_MucCanhBao';
EXEC #thu 'NCK16', N'CK_GIA_RIENG_HOI_VIEN_Gia: giá bằng 0', 'LOI', N'UPDATE GIA_RIENG_HOI_VIEN SET GiaVnd = 0 WHERE MaHoiVien = {hv} AND MaThucPham = {food}', 'CK_GIA_RIENG_HOI_VIEN_Gia';
EXEC #thu 'NCK17', N'CK_GIA_RIENG_HOI_VIEN_KhoiLuong: khối lượng bằng 0', 'LOI', N'UPDATE GIA_RIENG_HOI_VIEN SET KhoiLuongGram = 0 WHERE MaHoiVien = {hv} AND MaThucPham = {food}', 'CK_GIA_RIENG_HOI_VIEN_KhoiLuong';
EXEC #thu 'NCK18', N'CK_CONG_THUC_MON_SoPhanCa: số phần cá âm', 'LOI', N'UPDATE CONG_THUC_MON SET SoPhanCaNhieuThuyNgan = -1 WHERE MaMonAn = {dish} AND MaThucPham = {food}', 'CK_CONG_THUC_MON_SoPhanCa';
EXEC #thu 'NCK19', N'CK_BUA_AN_GOI_Y_LoaiBua: mã bữa không hợp lệ', 'LOI', N'UPDATE BUA_AN_GOI_Y SET LoaiBua = ''Phu'' WHERE MaBuaAn = {meal}', 'CK_BUA_AN_GOI_Y_LoaiBua';
EXEC #thu 'NCK20', N'CK_BUA_AN_GOI_Y_SoPhan: khẩu phần dưới 0,5', 'LOI', N'UPDATE BUA_AN_GOI_Y SET SoPhan = 0.4 WHERE MaBuaAn = {meal}', 'CK_BUA_AN_GOI_Y_SoPhan';
EXEC #thu 'NCK21', N'CK_BUA_AN_GOI_Y_SoPhan: khẩu phần 1,5 hợp lệ', 'OK', N'UPDATE BUA_AN_GOI_Y SET SoPhan = 1.5 WHERE MaBuaAn = {meal}';
EXEC #thu 'NCK22', N'CK_NGUYEN_LIEU_DA_MUA_ThuHai: tuần bắt đầu từ thứ Ba', 'LOI', N'UPDATE NGUYEN_LIEU_DA_MUA SET TuanBatDau = ''2026-12-29'' WHERE MaHoiVien = {hv} AND MaThucPham = {food}', 'CK_NGUYEN_LIEU_DA_MUA_ThuHai';
EXEC #thu 'NCK23', N'CK_NGUYEN_LIEU_DA_MUA_ThuHai: cùng nguyên liệu, tuần sau', 'OK', N'INSERT NGUYEN_LIEU_DA_MUA (MaHoiVien, TuanBatDau, MaThucPham, NgayMua) VALUES ({hv}, ''2027-01-04'', {food}, ''2027-01-04'')';

EXEC #thu 'NUQ01', N'IX_THUC_PHAM_TenThucPham: tên thực phẩm trùng', 'LOI', N'INSERT THUC_PHAM (TenThucPham, NhomNOVA, KcalMoi100G, ProteinGMoi100G, ChatBeoGMoi100G, ChatBeoBaoHoaGMoi100G, DuongTuDoGMoi100G, MuoiGMoi100G, LaThitDo, LaThitCheBien, LaCaNhieuThuyNgan, Nguon) SELECT TenThucPham, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, N''KT'' FROM THUC_PHAM WHERE MaThucPham = {food}', 'IX_THUC_PHAM_TenThucPham';
EXEC #thu 'NUQ07', N'IX_NOI_BAN_TenNoiBan: tên nơi bán trùng', 'LOI', N'INSERT NOI_BAN (TenNoiBan, LoaiNoiBan) SELECT TenNoiBan, LoaiNoiBan FROM NOI_BAN WHERE MaNoiBan = {nban}', 'IX_NOI_BAN_TenNoiBan';
EXEC #thu 'NUQ02', N'IX_GIA_THUC_PHAM: thực phẩm, nơi bán và ngày bị trùng', 'LOI', N'INSERT GIA_THUC_PHAM (MaThucPham, MaNoiBan, GiaVnd, KhoiLuongGram, NgayGhiNhan, LaKhuyenMai, LaDuLieuMau) SELECT MaThucPham, MaNoiBan, 20000, 100, NgayGhiNhan, 0, 1 FROM GIA_THUC_PHAM WHERE MaGia = {price}', 'IX_GIA_THUC_PHAM_MaThucPham_MaNoiBan_NgayGhiNhan';
EXEC #thu 'NUQ03', N'PK_GIA_RIENG_HOI_VIEN: lặp giá riêng cho hội viên và thực phẩm', 'LOI', N'INSERT GIA_RIENG_HOI_VIEN (MaHoiVien, MaThucPham, GiaVnd, KhoiLuongGram, NgayCapNhat) VALUES ({hv}, {food}, 20000, 100, CAST(GETDATE() AS date)), ({hv}, {food}, 30000, 100, CAST(GETDATE() AS date))', 'PK_GIA_RIENG_HOI_VIEN';
EXEC #thu 'NUQ04', N'PK_CONG_THUC_MON: nguyên liệu lặp trong một món', 'LOI', N'INSERT CONG_THUC_MON (MaMonAn, MaThucPham, SoGram) VALUES ({dish}, {food}, 50)', 'PK_CONG_THUC_MON';
EXEC #thu 'NUQ05', N'IX_MON_AN_TenMon_LoaiBua: tên món và bữa trùng', 'LOI', N'INSERT MON_AN (TenMon, LoaiBua, CachCheBien) SELECT TenMon, LoaiBua, ''Hap'' FROM MON_AN WHERE MaMonAn = {dish}', 'IX_MON_AN_TenMon_LoaiBua';
EXEC #thu 'NUQ06', N'IX_BUA_AN_GOI_Y: hội viên, ngày và bữa bị trùng', 'LOI', N'INSERT BUA_AN_GOI_Y (MaHoiVien, Ngay, LoaiBua, MaMonAn, TrangThai) SELECT MaHoiVien, Ngay, LoaiBua, MaMonAn, ''GoiY'' FROM BUA_AN_GOI_Y WHERE MaBuaAn = {meal}', 'IX_BUA_AN_GOI_Y_MaHoiVien_Ngay_LoaiBua';
EXEC #thu 'NUQ08', N'PK_HO_SO_DINH_DUONG: hồ sơ hội viên bị trùng', 'LOI', N'INSERT HO_SO_DINH_DUONG (MaHoiVien, MucTieu, HeSoVanDong, NganSachNgayVnd, BenhThan, MangThai, ChoConBu, BenhNenKhac) SELECT MaHoiVien, MucTieu, HeSoVanDong, NganSachNgayVnd, BenhThan, MangThai, ChoConBu, BenhNenKhac FROM HO_SO_DINH_DUONG WHERE MaHoiVien = {hv}', 'PK_HO_SO_DINH_DUONG';
EXEC #thu 'NUQ09', N'PK_NGUONG_AN_TOAN: mã ngưỡng bị trùng', 'LOI', N'INSERT NGUONG_AN_TOAN (MaNguong, GiaTri, DonVi, MucCanhBao, DieuKienApDung, Nguon) SELECT MaNguong, GiaTri, DonVi, MucCanhBao, DieuKienApDung, Nguon FROM NGUONG_AN_TOAN WHERE MaNguong = ''KT_THRESHOLD''', 'PK_NGUONG_AN_TOAN';
EXEC #thu 'NUQ10', N'PK_NGUYEN_LIEU_DA_MUA: đánh dấu hai lần cùng nguyên liệu trong một tuần', 'LOI', N'INSERT NGUYEN_LIEU_DA_MUA (MaHoiVien, TuanBatDau, MaThucPham, NgayMua) VALUES ({hv}, ''2026-12-28'', {food}, ''2026-12-28'')', 'PK_NGUYEN_LIEU_DA_MUA';

EXEC #thu 'NFK01', N'FK_GIA_THUC_PHAM_THUC_PHAM: thực phẩm không tồn tại', 'LOI', N'INSERT GIA_THUC_PHAM (MaThucPham, MaNoiBan, GiaVnd, KhoiLuongGram, NgayGhiNhan, LaKhuyenMai, LaDuLieuMau) VALUES (2147483647, {nban}, 100, 100, CAST(GETDATE() AS date), 0, 1)', 'FK_GIA_THUC_PHAM_THUC_PHAM';
EXEC #thu 'NFK02', N'FK_GIA_THUC_PHAM_NOI_BAN: nơi bán không tồn tại', 'LOI', N'INSERT GIA_THUC_PHAM (MaThucPham, MaNoiBan, GiaVnd, KhoiLuongGram, NgayGhiNhan, LaKhuyenMai, LaDuLieuMau) VALUES ({food}, 2147483647, 100, 100, CAST(GETDATE() AS date), 0, 1)', 'FK_GIA_THUC_PHAM_NOI_BAN';
EXEC #thu 'NFK03', N'FK_GIA_RIENG_HOI_VIEN_HOI_VIEN: hội viên không tồn tại', 'LOI', N'INSERT GIA_RIENG_HOI_VIEN (MaHoiVien, MaThucPham, GiaVnd, KhoiLuongGram, NgayCapNhat) VALUES (2147483647, {food}, 100, 100, CAST(GETDATE() AS date))';
EXEC #thu 'NFK04', N'FK_GIA_RIENG_HOI_VIEN_THUC_PHAM: thực phẩm không tồn tại', 'LOI', N'INSERT GIA_RIENG_HOI_VIEN (MaHoiVien, MaThucPham, GiaVnd, KhoiLuongGram, NgayCapNhat) VALUES ({hv}, 2147483647, 100, 100, CAST(GETDATE() AS date))';
EXEC #thu 'NFK05', N'FK_CONG_THUC_MON_MON_AN: món ăn không tồn tại', 'LOI', N'INSERT CONG_THUC_MON (MaMonAn, MaThucPham, SoGram) VALUES (2147483647, {food}, 10)';
EXEC #thu 'NFK06', N'FK_CONG_THUC_MON_THUC_PHAM: thực phẩm không tồn tại', 'LOI', N'INSERT CONG_THUC_MON (MaMonAn, MaThucPham, SoGram) VALUES ({dish}, 2147483647, 10)';
EXEC #thu 'NFK07', N'FK_HO_SO_DINH_DUONG_HOI_VIEN: hội viên không tồn tại', 'LOI', N'INSERT HO_SO_DINH_DUONG (MaHoiVien, MucTieu, HeSoVanDong, NganSachNgayVnd) VALUES (2147483647, N''Duy trì'', 1.5, 80000)';
EXEC #thu 'NFK08', N'FK_BUA_AN_GOI_Y_HOI_VIEN: hội viên không tồn tại', 'LOI', N'INSERT BUA_AN_GOI_Y (MaHoiVien, Ngay, LoaiBua, MaMonAn, TrangThai) VALUES (2147483647, CAST(GETDATE() AS date), ''Trua'', {dish}, ''GoiY'')';
EXEC #thu 'NFK09', N'FK_BUA_AN_GOI_Y_MON_AN: món ăn không tồn tại', 'LOI', N'INSERT BUA_AN_GOI_Y (MaHoiVien, Ngay, LoaiBua, MaMonAn, TrangThai) VALUES ({hv}, CAST(GETDATE() AS date), ''Trua'', 2147483647, ''GoiY'')';

-- ===== Tuần 9: CHECK, UNIQUE và CASCADE cho số điện thoại, check-in mỗi ngày và quên mật khẩu =====
EXEC #thu 'S19CK01a', N'CK_HOI_VIEN_SoDienThoai: số điện thoại không đúng 10 chữ số bắt đầu bằng 0', 'LOI', N'UPDATE HOI_VIEN SET SoDienThoai = N''12345'' WHERE MaHoiVien = {hv}', 'CK_HOI_VIEN_SoDienThoai';
EXEC #thu 'S19CK01b', N'CK_HOI_VIEN_SoDienThoai: số 10 chữ số bắt đầu bằng 0 hợp lệ', 'OK', N'UPDATE HOI_VIEN SET SoDienThoai = N''0987654321'' WHERE MaHoiVien = {hv}';
EXEC #thu 'S19CK02a', N'CK_CHECKIN_NGHI_NGOI_SucKhoe: giá trị ngoài Khoe/Met/Om', 'LOI', N'UPDATE CHECKIN_NGHI_NGOI SET SucKhoe = ''Khac'' WHERE MaCheckIn = {cinn}', 'CK_CHECKIN_NGHI_NGOI_SucKhoe';
EXEC #thu 'S19CK02b', N'CK_CHECKIN_NGHI_NGOI_SucKhoe: Om hợp lệ', 'OK', N'UPDATE CHECKIN_NGHI_NGOI SET SucKhoe = ''Om'' WHERE MaCheckIn = {cinn}';
EXEC #thu 'S19CK03a', N'CK_CHECKIN_NGHI_NGOI_TamTrang: TamTrang = 6 ngoài 1–5', 'LOI', N'UPDATE CHECKIN_NGHI_NGOI SET TamTrang = 6 WHERE MaCheckIn = {cinn}', 'CK_CHECKIN_NGHI_NGOI_TamTrang';
EXEC #thu 'S19CK03b', N'CK_CHECKIN_NGHI_NGOI_TamTrang: TamTrang = 5 hợp lệ', 'OK', N'UPDATE CHECKIN_NGHI_NGOI SET TamTrang = 5 WHERE MaCheckIn = {cinn}';
EXEC #thu 'S19CK04a', N'CK_CHECKIN_DAU_CO_NhomCo: nhóm cơ ngoài 10 nhóm cố định', 'LOI', N'INSERT CHECKIN_DAU_CO (MaCheckIn, NhomCo, MucDau) VALUES ({cinn}, N''Chân'', 3)', 'CK_CHECKIN_DAU_CO_NhomCo';
EXEC #thu 'S19CK04b', N'CK_CHECKIN_DAU_CO_MucDau: MucDau = 0 ngoài 1–5', 'LOI', N'UPDATE CHECKIN_DAU_CO SET MucDau = 0 WHERE MaCheckInDauCo = {cidc}', 'CK_CHECKIN_DAU_CO_MucDau';
EXEC #thu 'S19CK05a', N'CK_YEU_CAU_DAT_LAI_MAT_KHAU_TrangThai: trạng thái ngoài ChoXuLy/DaXuLy/TuChoi', 'LOI', N'UPDATE YEU_CAU_DAT_LAI_MAT_KHAU SET TrangThai = ''Huy'' WHERE MaYeuCau = {ycmk}', 'CK_YEU_CAU_DAT_LAI_MAT_KHAU_TrangThai';
EXEC #thu 'S19CK05b', N'CK_YEU_CAU_DAT_LAI_MAT_KHAU_SoDienThoai: số điện thoại sai định dạng', 'LOI', N'UPDATE YEU_CAU_DAT_LAI_MAT_KHAU SET SoDienThoai = N''abc'' WHERE MaYeuCau = {ycmk}', 'CK_YEU_CAU_DAT_LAI_MAT_KHAU_SoDienThoai';

EXEC #thu 'S19UQ01', N'IX_HOI_VIEN_SoDienThoai: hai hội viên cùng số điện thoại', 'LOI', N'INSERT HOI_VIEN (HoTen, SoDienThoai, NgayThamGia, TrangThai) VALUES (N''KT trùng SĐT'', N''0900000001'', SYSUTCDATETIME(), N''HoatDong'')', 'IX_HOI_VIEN_SoDienThoai';
EXEC #thu 'S19UQ02', N'IX_CHECKIN_DAU_CO_MaCheckIn_NhomCo: trùng nhóm cơ trong một check-in', 'LOI', N'INSERT CHECKIN_DAU_CO (MaCheckIn, NhomCo, MucDau) VALUES ({cinn}, N''Đùi trước'', 4)', 'IX_CHECKIN_DAU_CO_MaCheckIn_NhomCo';
EXEC #thu 'S19UQ03a', N'IX_YEU_CAU_DAT_LAI_MAT_KHAU_SoDienThoai_ChoXuLy: hai yêu cầu ChoXuLy cùng số', 'LOI', N'INSERT YEU_CAU_DAT_LAI_MAT_KHAU (MaHoiVien, SoDienThoai, TrangThai, NgayTao) VALUES ({hv}, N''0900000001'', ''ChoXuLy'', SYSUTCDATETIME())', 'IX_YEU_CAU_DAT_LAI_MAT_KHAU_SoDienThoai_ChoXuLy';
EXEC #thu 'S19UQ03b', N'IX_YEU_CAU_DAT_LAI_MAT_KHAU_SoDienThoai_ChoXuLy: yêu cầu đã xử lý không chặn yêu cầu mới', 'OK', N'INSERT YEU_CAU_DAT_LAI_MAT_KHAU (MaHoiVien, SoDienThoai, TrangThai, NgayTao) VALUES ({hv}, N''0900000001'', ''DaXuLy'', SYSUTCDATETIME())';
EXEC #thu 'S19FKC1', N'CASCADE CHECKIN_NGHI_NGOI: xóa check-in xóa luôn chi tiết đau cơ', 'OK', N'DELETE FROM CHECKIN_NGHI_NGOI WHERE MaCheckIn = {cinn}; IF EXISTS (SELECT 1 FROM CHECKIN_DAU_CO WHERE MaCheckIn = {cinn}) THROW 50005, N''Còn chi tiết đau cơ'', 1;';

-- ===== Vòng 20: CHECK, UNIQUE và FK cho mã 6 số, nhân sự, lịch phân ca, nhật ký đăng nhập =====
EXEC #thu 'V20CK01', N'CK_AspNetUsers_MaPinHash: hash không đủ 64 ký tự hex', 'LOI', N'UPDATE AspNetUsers SET MaPinHash = ''abc123'' WHERE Id = {unv}', 'CK_AspNetUsers_MaPinHash';
EXEC #thu 'V20CK02', N'CK_AspNetUsers_MaPinHash: hash 64 ký tự hex hợp lệ', 'OK', N'UPDATE AspNetUsers SET MaPinHash = REPLICATE(''a'', 64) WHERE Id = {unv}';
EXEC #thu 'V20UQ01', N'IX_AspNetUsers_MaPinHash: trùng mã hash giữa hai tài khoản', 'LOI', N'UPDATE AspNetUsers SET MaPinHash = REPLICATE(''b'', 64) WHERE Id = {unv}; UPDATE AspNetUsers SET MaPinHash = REPLICATE(''b'', 64) WHERE Id = {uhv};', 'IX_AspNetUsers_MaPinHash';
EXEC #thu 'V20CK03', N'CK_NHAN_VIEN_CaPhuTrach: ca ngoài Sang/Chieu', 'LOI', N'UPDATE NHAN_VIEN SET CaPhuTrach = ''Toi'' WHERE MaNhanVien = {nv}', 'CK_NHAN_VIEN_CaPhuTrach';
EXEC #thu 'V20UQ02', N'IX_NHAN_VIEN_CaPhuTrach: hai nhân viên cùng giữ ca Sang', 'LOI', N'UPDATE NHAN_VIEN SET CaPhuTrach = ''Sang'' WHERE MaNhanVien = {nv}; INSERT NHAN_VIEN (MaTaiKhoan, HoTen, ChucVu, NgayVaoLam, TrangThai, CaPhuTrach) VALUES ({uhv}, N''KT trùng ca'', N''NV'', CAST(GETDATE() AS date), N''HoatDong'', ''Sang'');', 'IX_NHAN_VIEN_CaPhuTrach';
EXEC #thu 'V20CK04', N'CK_NHAN_SU_SoDienThoai: SĐT nhân sự sai định dạng', 'LOI', N'UPDATE NHAN_SU SET SoDienThoai = ''12345'' WHERE MaNhanSu = {ns}', 'CK_NHAN_SU_SoDienThoai';
EXEC #thu 'V20UQ03', N'IX_NHAN_SU_SoDienThoai: trùng SĐT nhân sự', 'LOI', N'INSERT NHAN_SU (HoTen, SoDienThoai, DangLam) VALUES (N''KT trùng'', ''0900000011'', 1)', 'IX_NHAN_SU_SoDienThoai';
EXEC #thu 'V20CK05', N'CK_LICH_PHAN_CA_Ca: ca trực ngoài Sang/Chieu', 'LOI', N'INSERT LICH_PHAN_CA (Ngay, Ca, MaNhanSu) VALUES (DATEADD(day, 1, CAST(GETDATE() AS date)), ''Dem'', {ns})', 'CK_LICH_PHAN_CA_Ca';
EXEC #thu 'V20UQ04', N'IX_LICH_PHAN_CA_Ngay_Ca: trùng (Ngay, Ca)', 'LOI', N'INSERT LICH_PHAN_CA (Ngay, Ca, MaNhanSu) SELECT Ngay, Ca, {ns2} FROM LICH_PHAN_CA WHERE MaLich = {lpc}', 'IX_LICH_PHAN_CA_Ngay_Ca';
EXEC #thu 'V20CK06', N'CK_NHAT_KY_DANG_NHAP_VaiTro: vai trò ngoài QuanLy/NhanVien', 'LOI', N'UPDATE NHAT_KY_DANG_NHAP SET VaiTro = ''HoiVien'' WHERE Ma = {nkdn}', 'CK_NHAT_KY_DANG_NHAP_VaiTro';
EXEC #thu 'V20CK07', N'CK_NHAT_KY_DANG_NHAP_KetQua: kết quả ngoài danh sách', 'LOI', N'UPDATE NHAT_KY_DANG_NHAP SET KetQua = ''Khac'' WHERE Ma = {nkdn}', 'CK_NHAT_KY_DANG_NHAP_KetQua';
EXEC #thu 'V20CK08', N'CK_NHAT_KY_DANG_NHAP_KetQua: DangXuat hợp lệ', 'OK', N'INSERT NHAT_KY_DANG_NHAP (ThoiDiem, DiaChiIp, VaiTro, KetQua, MaTaiKhoan, NgoaiCa) VALUES (SYSUTCDATETIME(), ''127.0.0.1'', ''NhanVien'', ''DangXuat'', {unv}, 0)';

-- ===== Khắc phục góp ý tuần 8: miền giá trị, quy tắc chốt ca, vào lại, hai bảng con của hồ sơ tập luyện =====
EXEC #thu 'T801', N'CK_AspNetUsers_TrangThai: giá trị ngoài danh sách', 'LOI', N'UPDATE AspNetUsers SET TrangThai = N''Sai'' WHERE Id = {unv}', 'CK_AspNetUsers_TrangThai';
EXEC #thu 'T802', N'CK_BAI_TAP_DungCu: giá trị ngoài danh sách', 'LOI', N'UPDATE BAI_TAP SET DungCu = N''Sai'' WHERE MaBaiTap = {bai}', 'CK_BAI_TAP_DungCu';
EXEC #thu 'T803', N'CK_BAI_TAP_NhomCoChinh: giá trị ngoài danh sách', 'LOI', N'UPDATE BAI_TAP SET NhomCoChinh = N''Sai'' WHERE MaBaiTap = {bai}', 'CK_BAI_TAP_NhomCoChinh';
EXEC #thu 'T804', N'CK_BAO_LUU_TrangThai: giá trị ngoài danh sách', 'LOI', N'UPDATE BAO_LUU SET TrangThai = N''Sai'' WHERE MaBaoLuu = {bl}', 'CK_BAO_LUU_TrangThai';
EXEC #thu 'T805', N'CK_BUOI_TAP_TrangThai: giá trị ngoài danh sách', 'LOI', N'UPDATE BUOI_TAP SET TrangThai = N''Sai'' WHERE MaBuoiTap = {buoi}', 'CK_BUOI_TAP_TrangThai';
EXEC #thu 'T806', N'CK_DANG_KY_TrangThai: giá trị ngoài danh sách', 'LOI', N'UPDATE DANG_KY_GOI_TAP SET TrangThai = N''Sai'' WHERE MaDangKy = {dk}', 'CK_DANG_KY_TrangThai';
EXEC #thu 'T807', N'CK_GOI_TAP_TrangThai: giá trị ngoài danh sách', 'LOI', N'UPDATE GOI_TAP SET TrangThai = N''Sai'' WHERE MaGoiTap = {goi}', 'CK_GOI_TAP_TrangThai';
EXEC #thu 'T808', N'CK_HANG_HOA_TrangThai: giá trị ngoài danh sách', 'LOI', N'UPDATE HANG_HOA SET TrangThai = N''Sai'' WHERE MaHangHoa = {hh}', 'CK_HANG_HOA_TrangThai';
EXEC #thu 'T809', N'CK_HO_SO_DUNG_CU_MaDungCu: giá trị ngoài danh sách', 'LOI', N'UPDATE HO_SO_DUNG_CU SET MaDungCu = N''Sai'' WHERE MaHoSo = {hoso}', 'CK_HO_SO_DUNG_CU_MaDungCu';
EXEC #thu 'T810', N'CK_HO_SO_NHOM_CO_NhomCo: giá trị ngoài danh sách', 'LOI', N'UPDATE HO_SO_NHOM_CO_UU_TIEN SET NhomCo = N''Sai'' WHERE MaHoSo = {hoso}', 'CK_HO_SO_NHOM_CO_NhomCo';
EXEC #thu 'T811', N'CK_HO_SO_NoiTap: giá trị ngoài danh sách', 'LOI', N'UPDATE HO_SO_TAP_LUYEN SET NoiTap = N''Sai'' WHERE MaHoSo = {hoso}', 'CK_HO_SO_NoiTap';
EXEC #thu 'T812', N'CK_HO_SO_TrinhDo: giá trị ngoài danh sách', 'LOI', N'UPDATE HO_SO_TAP_LUYEN SET TrinhDo = N''Sai'' WHERE MaHoSo = {hoso}', 'CK_HO_SO_TrinhDo';
EXEC #thu 'T813', N'CK_HOI_VIEN_GioiTinh: giá trị ngoài danh sách', 'LOI', N'UPDATE HOI_VIEN SET GioiTinh = N''Sai'' WHERE MaHoiVien = {hv}', 'CK_HOI_VIEN_GioiTinh';
EXEC #thu 'T814', N'CK_HOI_VIEN_TrangThai: giá trị ngoài danh sách', 'LOI', N'UPDATE HOI_VIEN SET TrangThai = N''Sai'' WHERE MaHoiVien = {hv}', 'CK_HOI_VIEN_TrangThai';
EXEC #thu 'T815', N'CK_KE_HOACH_TrangThai: giá trị ngoài danh sách', 'LOI', N'UPDATE KE_HOACH_TAP_LUYEN SET TrangThai = N''Sai'' WHERE MaKeHoach = {kh}', 'CK_KE_HOACH_TrangThai';
EXEC #thu 'T816', N'CK_KHUYEN_MAI_TrangThai: giá trị ngoài danh sách', 'LOI', N'UPDATE KHUYEN_MAI SET TrangThai = N''Sai'' WHERE MaKhuyenMai = {km}', 'CK_KHUYEN_MAI_TrangThai';
EXEC #thu 'T817', N'CK_CHECKIN_PhuongThuc: giá trị ngoài danh sách', 'LOI', N'UPDATE LICH_SU_CHECKIN SET PhuongThuc = N''Sai'' WHERE MaCheckIn = {ci}', 'CK_CHECKIN_PhuongThuc';
EXEC #thu 'T818', N'CK_CHECKIN_TrangThai: giá trị ngoài danh sách', 'LOI', N'UPDATE LICH_SU_CHECKIN SET TrangThai = N''Sai'' WHERE MaCheckIn = {ci}', 'CK_CHECKIN_TrangThai';
EXEC #thu 'T819', N'CK_NHAN_VIEN_TrangThai: giá trị ngoài danh sách', 'LOI', N'UPDATE NHAN_VIEN SET TrangThai = N''Sai'' WHERE MaNhanVien = {nv}', 'CK_NHAN_VIEN_TrangThai';
EXEC #thu 'T820', N'CK_PHIEU_KHO_LoaiPhieu: giá trị ngoài danh sách', 'LOI', N'UPDATE PHIEU_NHAP_XUAT_KHO SET LoaiPhieu = N''Sai'' WHERE MaPhieu = {phieu}', 'CK_PHIEU_KHO_LoaiPhieu';
EXEC #thu 'T821', N'CK_PHIEU_KHO_TrangThai: giá trị ngoài danh sách', 'LOI', N'UPDATE PHIEU_NHAP_XUAT_KHO SET TrangThai = N''Sai'' WHERE MaPhieu = {phieu}', 'CK_PHIEU_KHO_TrangThai';
EXEC #thu 'T822', N'CK_THANH_TOAN_PhuongThuc: giá trị ngoài danh sách', 'LOI', N'UPDATE THANH_TOAN SET PhuongThuc = N''Sai'' WHERE MaThanhToan = {tt}', 'CK_THANH_TOAN_PhuongThuc';
EXEC #thu 'T823', N'CK_THANH_TOAN_TrangThai: giá trị ngoài danh sách', 'LOI', N'UPDATE THANH_TOAN SET TrangThai = N''Sai'' WHERE MaThanhToan = {tt}', 'CK_THANH_TOAN_TrangThai';
EXEC #thu 'T824', N'CK_THIET_BI_TrangThai: giá trị ngoài danh sách', 'LOI', N'UPDATE THIET_BI SET TrangThai = N''Sai'' WHERE MaThietBi = {tb}', 'CK_THIET_BI_TrangThai';
EXEC #thu 'T825', N'CK_CA_LAM_GhiChu: lệch 1.000đ mà không ghi lý do', 'LOI', N'INSERT CA_LAM (MaNhanVien, TuLuc, DenLuc, TienMatHeThong, TienMatThucDem, QrHeThong, GhiChu) VALUES ({nv}, ''2000-01-01'', ''2000-01-02'', 10000, 9000, 0, NULL)', 'CK_CA_LAM_GhiChu';
EXEC #thu 'T826', N'CK_CA_LAM_GhiChu: lệch 1.000đ có lý do; ChenhLech do SQL tự tính là -1.000', 'OK', N'INSERT CA_LAM (MaNhanVien, TuLuc, DenLuc, TienMatHeThong, TienMatThucDem, QrHeThong, GhiChu) VALUES ({nv}, ''2000-01-01'', ''2000-01-02'', 10000, 9000, 0, N''Thối nhầm''); IF NOT EXISTS (SELECT 1 FROM CA_LAM WHERE MaCa = SCOPE_IDENTITY() AND ChenhLech = -1000) THROW 50010, N''Sai chênh lệch'', 1;';
EXEC #thu 'T827', N'CK_CA_LAM_SoTien: tiền đếm được âm', 'LOI', N'INSERT CA_LAM (MaNhanVien, TuLuc, DenLuc, TienMatHeThong, TienMatThucDem, QrHeThong, GhiChu) VALUES ({nv}, ''2000-01-01'', ''2000-01-02'', 0, -1, 0, N''x'')', 'CK_CA_LAM_SoTien';
EXEC #thu 'T828', N'CK_CA_LAM_ThoiGian: kết thúc trước khi bắt đầu', 'LOI', N'INSERT CA_LAM (MaNhanVien, TuLuc, DenLuc, TienMatHeThong, TienMatThucDem, QrHeThong, GhiChu) VALUES ({nv}, ''2000-01-02'', ''2000-01-01'', 0, 0, 0, NULL)', 'CK_CA_LAM_ThoiGian';
EXEC #thu 'T829', N'CA_LAM.ChenhLech: không cho ghi tay vào cột tính', 'LOI', N'UPDATE CA_LAM SET ChenhLech = 5 WHERE MaCa = {ca}';
EXEC #thu 'T830', N'CK_CHECKIN_LyDoVaoLai: lý do rỗng', 'LOI', N'UPDATE LICH_SU_CHECKIN SET LyDoVaoLai = N'''' WHERE MaCheckIn = {ci}', 'CK_CHECKIN_LyDoVaoLai';
EXEC #thu 'T831', N'CK_CHECKIN_LyDoVaoLai: lượt quét mã không được kèm lý do', 'LOI', N'UPDATE LICH_SU_CHECKIN SET PhuongThuc = N''MaQR'', LyDoVaoLai = N''Quên đồ'' WHERE MaCheckIn = {ci}', 'CK_CHECKIN_LyDoVaoLai';
EXEC #thu 'T832', N'CK_CHECKIN_LyDoVaoLai: nhân viên cho vào lại có lý do', 'OK', N'UPDATE LICH_SU_CHECKIN SET LyDoVaoLai = N''Quên đồ'' WHERE MaCheckIn = {ci}';
EXEC #thu 'T833', N'CK_CHECKIN_NhanDienThatBai: nhận diện hỏng ở lượt thủ công', 'LOI', N'UPDATE LICH_SU_CHECKIN SET TrangThai = N''NhanDienThatBai'' WHERE MaCheckIn = {ci}', 'CK_CHECKIN_NhanDienThatBai';
EXEC #thu 'T834', N'PK_HO_SO_DUNG_CU: một dụng cụ hai lần trong một hồ sơ', 'LOI', N'INSERT HO_SO_DUNG_CU (MaHoSo, MaDungCu) VALUES ({hoso}, N''Dumbbell'')', 'PK_HO_SO_DUNG_CU';
EXEC #thu 'T835', N'PK_HO_SO_NHOM_CO_UU_TIEN: một nhóm cơ hai lần trong một hồ sơ', 'LOI', N'INSERT HO_SO_NHOM_CO_UU_TIEN (MaHoSo, NhomCo) VALUES ({hoso}, N''Ngực'')', 'PK_HO_SO_NHOM_CO_UU_TIEN';
EXEC #thu 'T836', N'CASCADE HO_SO_TAP_LUYEN: xóa hồ sơ xóa luôn dụng cụ và nhóm cơ', 'OK', N'DELETE FROM HO_SO_TAP_LUYEN WHERE MaHoSo = {hoso}; IF EXISTS (SELECT 1 FROM HO_SO_DUNG_CU WHERE MaHoSo = {hoso}) OR EXISTS (SELECT 1 FROM HO_SO_NHOM_CO_UU_TIEN WHERE MaHoSo = {hoso}) THROW 50011, N''Còn dòng con'', 1;';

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
