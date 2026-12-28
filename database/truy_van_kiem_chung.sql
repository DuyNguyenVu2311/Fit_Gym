-- Truy vấn kiểm chứng: tính lại các chỉ số của trang /Reports bằng SQL, độc lập với ReportService (C#).
-- Chạy: sqlcmd -S .\SQLEXPRESS -E -C -d FitGymDev -f 65001 -W -s "|" -v Tu="2026-11-01" Den="2026-11-30" NguongTon=5 -i database/truy_van_kiem_chung.sql
-- Quy ước thời gian (xem BaoCao/MinhChung_Tuan9/04_rang_buoc_va_chuan_hoa.md mục 6):
--   THANH_TOAN.NgayThanhToan lưu UTC, đổi sang ngày Việt Nam bằng cộng 7 giờ;
--   LICH_SU_CHECKIN.ThoiGianVao lưu giờ Việt Nam, dùng trực tiếp.
SET NOCOUNT ON;
DECLARE @Tu date = '$(Tu)', @Den date = '$(Den)', @NguongTon int = $(NguongTon);
DECLARE @HomNay date = CAST(DATEADD(hour, 7, SYSUTCDATETIME()) AS date);

-- Đăng ký của hội viên thật đã có khoản thu thành công (dùng cho đăng ký mới, gia hạn, tỉ lệ gia hạn).
WITH DaThu AS (
    SELECT DISTINCT MaDangKy FROM THANH_TOAN WHERE MaDangKy IS NOT NULL AND TrangThai = N'ThanhCong'
), DangKyBan AS (
    SELECT d.* FROM DANG_KY_GOI_TAP d
    JOIN HOI_VIEN h ON h.MaHoiVien = d.MaHoiVien AND h.LaHeThong = 0
    JOIN DaThu t ON t.MaDangKy = d.MaDangKy
    WHERE d.TrangThai <> N'DaHuy'
), GoiThang AS (
    SELECT b.* FROM DangKyBan b JOIN GOI_TAP g ON g.MaGoiTap = b.MaGoiTap AND g.ThoiHanThang > 0
), KetThucTrongKy AS (
    SELECT r.*, CASE WHEN EXISTS (SELECT 1 FROM GoiThang n WHERE n.MaHoiVien = r.MaHoiVien AND n.MaDangKy <> r.MaDangKy
                                  AND CAST(n.NgayBatDau AS date) > CAST(r.NgayBatDau AS date)
                                  AND CAST(n.NgayBatDau AS date) <= DATEADD(day, 7, CAST(r.NgayKetThuc AS date))) THEN 1 ELSE 0 END AS DaGiaHan
    FROM GoiThang r WHERE CAST(r.NgayKetThuc AS date) BETWEEN @Tu AND @Den
)
SELECT
    (SELECT COUNT(*) FROM THANH_TOAN WHERE MaDangKy IS NOT NULL AND TrangThai = N'ThanhCong'
        AND CAST(DATEADD(hour, 7, NgayThanhToan) AS date) BETWEEN @Tu AND @Den) AS PaidTransactions,
    (SELECT ISNULL(SUM(SoTien), 0) FROM THANH_TOAN WHERE MaDangKy IS NOT NULL AND TrangThai = N'ThanhCong'
        AND CAST(DATEADD(hour, 7, NgayThanhToan) AS date) BETWEEN @Tu AND @Den) AS Revenue,
    (SELECT COUNT(*) FROM THANH_TOAN WHERE MaDangKy IS NOT NULL AND TrangThai = N'ChoThanhToan' AND PhuongThuc = N'QR'
        AND CAST(DATEADD(hour, 7, NgayThanhToan) AS date) BETWEEN @Tu AND @Den) AS PendingQrRequests,
    (SELECT COUNT(*) FROM LICH_SU_CHECKIN WHERE TrangThai = N'ThanhCong' AND CAST(ThoiGianVao AS date) BETWEEN @Tu AND @Den) AS SuccessfulCheckIns,
    (SELECT COUNT(*) FROM LICH_SU_CHECKIN WHERE TrangThai <> N'ThanhCong' AND CAST(ThoiGianVao AS date) BETWEEN @Tu AND @Den) AS FailedCheckIns,
    (SELECT COUNT(*) FROM DangKyBan WHERE MaDangKyGoc IS NULL AND CAST(NgayBatDau AS date) BETWEEN @Tu AND @Den) AS NewRegistrations,
    (SELECT COUNT(*) FROM DangKyBan WHERE MaDangKyGoc IS NOT NULL AND CAST(NgayBatDau AS date) BETWEEN @Tu AND @Den) AS Renewals,
    (SELECT COUNT(*) FROM vw_TinhTrangDangKy WHERE TinhTrang = N'DangHieuLuc' AND SoNgayConLai <= 7) AS ExpiringRegistrations,
    (SELECT COUNT(*) FROM vw_TinhTrangDangKy WHERE TinhTrang = N'HetHan') AS ExpiredRegistrations,
    (SELECT COUNT(*) FROM vw_TonKho WHERE TrangThai = N'HoatDong' AND TonKho < @NguongTon) AS LowStockItems,
    (SELECT ISNULL(SUM(DoanhThu), 0) FROM vw_DoanhThuTheoNgay WHERE Nguon = N'Bán hàng' AND NgayVN BETWEEN @Tu AND @Den) AS GoodsRevenue,
    (SELECT ISNULL(SUM(SoGiaoDich), 0) FROM vw_DoanhThuTheoNgay WHERE Nguon = N'Bán hàng' AND NgayVN BETWEEN @Tu AND @Den) AS GoodsTransactions,
    (SELECT COUNT(*) FROM KetThucTrongKy WHERE DaGiaHan = 1 OR DATEADD(day, 7, CAST(NgayKetThuc AS date)) < @HomNay) AS RenewalBase,
    (SELECT COUNT(*) FROM KetThucTrongKy WHERE DaGiaHan = 1) AS Renewed,
    (SELECT ISNULL(SUM(ChiPhi), 0) FROM LICH_SU_BAO_TRI WHERE CAST(NgayBaoTri AS date) BETWEEN @Tu AND @Den) AS MaintenanceCost;

-- Doanh thu theo nguồn (so với Sources) và theo hình thức của khoản thu gói tập (so với Methods).
SELECT Nguon, SUM(SoGiaoDich) AS SoGiaoDich, SUM(DoanhThu) AS DoanhThu
FROM vw_DoanhThuTheoNgay WHERE NgayVN BETWEEN @Tu AND @Den GROUP BY Nguon ORDER BY Nguon;
SELECT PhuongThuc, SUM(SoGiaoDich) AS SoGiaoDich, SUM(DoanhThu) AS DoanhThu
FROM vw_DoanhThuTheoNgay WHERE Nguon <> N'Bán hàng' AND NgayVN BETWEEN @Tu AND @Den GROUP BY PhuongThuc ORDER BY PhuongThuc;

-- Lượt vào thành công theo phương thức và theo giờ (so với CheckInMethods, CheckInHours).
SELECT PhuongThuc, COUNT(*) AS SoLuot FROM LICH_SU_CHECKIN
WHERE TrangThai = N'ThanhCong' AND CAST(ThoiGianVao AS date) BETWEEN @Tu AND @Den GROUP BY PhuongThuc ORDER BY PhuongThuc;
SELECT RIGHT('0' + CAST(DATEPART(hour, ThoiGianVao) AS varchar(2)), 2) AS Gio, COUNT(*) AS SoLuot FROM LICH_SU_CHECKIN
WHERE TrangThai = N'ThanhCong' AND CAST(ThoiGianVao AS date) BETWEEN @Tu AND @Den GROUP BY DATEPART(hour, ThoiGianVao) ORDER BY Gio;

-- AI kiểm tra tư thế, từ luat-1.4: SoLanLoi của mỗi mã phải bằng số lần có mã đó trong LOI_TUNG_LAN_AI, và một lần đạt khi
-- không có mã nào là lỗi (LaGoiY = 0). SQ-FATIGUE tính cho cả hiệp nên không so. Hai truy vấn không trả dòng nào là khớp.
WITH AiMoi AS (
    SELECT a.MaPhanTich FROM KET_QUA_PHAN_TICH_AI a
    WHERE RIGHT(a.PhienBanMoHinh, 8) NOT IN (N'luat-1.0', N'luat-1.1', N'luat-1.2', N'luat-1.3')
      AND EXISTS (SELECT 1 FROM CHI_TIET_LAN_TAP_AI r WHERE r.MaPhanTich = a.MaPhanTich)
), TongTheoLan AS (
    SELECT MaPhanTich, MaLoi, COUNT(*) AS SoLan FROM LOI_TUNG_LAN_AI GROUP BY MaPhanTich, MaLoi
)
SELECT N'Lệch tổng' AS KiemTra, COALESCE(l.MaPhanTich, t.MaPhanTich) AS MaPhanTich, COALESCE(l.MaLoi, t.MaLoi) AS MaLoi, l.SoLanLoi, t.SoLan
FROM (SELECT c.* FROM CHI_TIET_LOI_AI c JOIN AiMoi m ON m.MaPhanTich = c.MaPhanTich JOIN DANH_MUC_LOI_AI d ON d.MaLoi = c.MaLoi AND d.ChiSo <> 'depthLossDeg') l
FULL JOIN TongTheoLan t ON t.MaPhanTich = l.MaPhanTich AND t.MaLoi = l.MaLoi
WHERE ISNULL(l.SoLanLoi, 0) <> ISNULL(t.SoLan, 0);

SELECT N'Lệch đạt' AS KiemTra, r.MaPhanTich, r.LanThu, r.Dat
FROM CHI_TIET_LAN_TAP_AI r
JOIN KET_QUA_PHAN_TICH_AI a ON a.MaPhanTich = r.MaPhanTich AND RIGHT(a.PhienBanMoHinh, 8) NOT IN (N'luat-1.0', N'luat-1.1', N'luat-1.2', N'luat-1.3')
WHERE r.Dat = CASE WHEN EXISTS (SELECT 1 FROM LOI_TUNG_LAN_AI l JOIN DANH_MUC_LOI_AI d ON d.MaLoi = l.MaLoi AND d.LaGoiY = 0
                                WHERE l.MaPhanTich = r.MaPhanTich AND l.LanThu = r.LanThu) THEN 1 ELSE 0 END;
