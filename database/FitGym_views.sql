-- Năm view phục vụ tra cứu và kiểm chứng số liệu báo cáo bằng SQL độc lập với mã C#.
-- Ứng dụng không đọc các view này; chúng chỉ dùng cho truy vấn kiểm chứng (database/truy_van_kiem_chung.sql)
-- và cho người quản trị CSDL. Chạy lại nhiều lần được (CREATE OR ALTER).
-- Chạy: sqlcmd -S .\SQLEXPRESS -E -C -d <TenCSDL> -b -f 65001 -i database/FitGym_views.sql
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

-- 1. Doanh thu theo ngày Việt Nam, nguồn thu và hình thức thanh toán.
-- NgayThanhToan lưu UTC nên cộng 7 giờ. Chỉ tính khoản thu ThanhCong.
-- Nguồn: "Gói tập" (gói tháng), "Vé ngày" (ThoiHanThang = 0), "Bán hàng" (khoản thu gắn phiếu kho).
-- Cùng quy tắc với ReportService.GetAsync (src/FitGym.Infrastructure/Features/Reports/ReportService.cs).
CREATE OR ALTER VIEW dbo.vw_DoanhThuTheoNgay
AS
SELECT CAST(DATEADD(hour, 7, t.NgayThanhToan) AS date) AS NgayVN,
       CASE WHEN t.MaPhieuKho IS NOT NULL THEN N'Bán hàng'
            WHEN g.ThoiHanThang > 0 THEN N'Gói tập'
            ELSE N'Vé ngày' END AS Nguon,
       t.PhuongThuc,
       COUNT_BIG(*) AS SoGiaoDich,
       SUM(t.SoTien) AS DoanhThu
FROM dbo.THANH_TOAN t
LEFT JOIN dbo.DANG_KY_GOI_TAP d ON d.MaDangKy = t.MaDangKy
LEFT JOIN dbo.GOI_TAP g ON g.MaGoiTap = d.MaGoiTap
WHERE t.TrangThai = N'ThanhCong'
GROUP BY CAST(DATEADD(hour, 7, t.NgayThanhToan) AS date),
         CASE WHEN t.MaPhieuKho IS NOT NULL THEN N'Bán hàng' WHEN g.ThoiHanThang > 0 THEN N'Gói tập' ELSE N'Vé ngày' END,
         t.PhuongThuc;
GO

-- 2. Tồn kho từng mặt hàng: tổng nhập trừ tổng xuất và bán, chỉ tính phiếu DaXacNhan.
-- Cùng quy tắc với WarehouseService.StockAsync.
CREATE OR ALTER VIEW dbo.vw_TonKho
AS
SELECT h.MaHangHoa, h.TenHang, h.DonViTinh, h.TrangThai,
       ISNULL(SUM(CASE WHEN p.MaPhieu IS NULL THEN 0
                       WHEN p.LoaiPhieu = N'Nhap' THEN c.SoLuong
                       ELSE -c.SoLuong END), 0) AS TonKho
FROM dbo.HANG_HOA h
LEFT JOIN dbo.CHI_TIET_PHIEU_KHO c ON c.MaHangHoa = h.MaHangHoa
LEFT JOIN dbo.PHIEU_NHAP_XUAT_KHO p ON p.MaPhieu = c.MaPhieu AND p.TrangThai = N'DaXacNhan'
GROUP BY h.MaHangHoa, h.TenHang, h.DonViTinh, h.TrangThai;
GO

-- 3. Tình trạng từng đăng ký của hội viên thật (bỏ hội viên hệ thống "Khách vãng lai").
-- TinhTrang theo RegistrationValidity.Evaluate: DaHuy, ChuaXacNhanThanhToan, ChuaBatDau, HetHan, DangHieuLuc.
-- Hôm nay tính theo giờ Việt Nam; đăng ký còn dùng được hết ngày NgayKetThuc.
CREATE OR ALTER VIEW dbo.vw_TinhTrangDangKy
AS
SELECT d.MaDangKy, d.MaHoiVien, h.HoTen, h.SoDienThoai, g.TenGoi, d.NgayBatDau, d.NgayKetThuc, d.TongTien,
       d.MaDangKyGoc,
       CASE WHEN d.TrangThai = N'DaHuy' THEN N'DaHuy'
            WHEN d.TrangThai <> N'HieuLuc' OR tt.MaDangKy IS NULL THEN N'ChuaXacNhanThanhToan'
            WHEN CAST(d.NgayBatDau AS date) > hn.HomNay THEN N'ChuaBatDau'
            WHEN CAST(d.NgayKetThuc AS date) < hn.HomNay THEN N'HetHan'
            ELSE N'DangHieuLuc' END AS TinhTrang,
       DATEDIFF(day, hn.HomNay, CAST(d.NgayKetThuc AS date)) AS SoNgayConLai
FROM dbo.DANG_KY_GOI_TAP d
JOIN dbo.HOI_VIEN h ON h.MaHoiVien = d.MaHoiVien AND h.LaHeThong = 0
JOIN dbo.GOI_TAP g ON g.MaGoiTap = d.MaGoiTap
CROSS JOIN (SELECT CAST(DATEADD(hour, 7, SYSUTCDATETIME()) AS date) AS HomNay) hn
LEFT JOIN (SELECT DISTINCT MaDangKy FROM dbo.THANH_TOAN WHERE MaDangKy IS NOT NULL AND TrangThai = N'ThanhCong') tt
       ON tt.MaDangKy = d.MaDangKy;
GO

-- 4. Bảng đánh giá độ chính xác AI: mỗi lần kiểm tra tư thế một dòng, cùng cột với file ai_eval.csv cũ,
-- để tools/ai_eval/cham_diem.py chấm được dữ liệu lấy từ SQL. Chủ sở hữu là hội viên của buổi tập
-- (qua KE_HOACH_TAP_LUYEN) hoặc MaHoiVien của lần tập thử (CK_AI_ChuSoHuu bảo đảm chỉ có một).
-- Mã lỗi không có dòng trong CHI_TIET_LOI_AI tính là 0 lần.
-- Xuất CSV cho một bài, theo thứ tự thời gian:
--   sqlcmd -S .\SQLEXPRESS -E -C -d FitGymDev -f 65001 -s "," -W -h -1 -Q "SET NOCOUNT ON; SELECT * FROM vw_DanhGiaAI WHERE exercise = N'Squat' ORDER BY thoiDiem"
CREATE OR ALTER VIEW dbo.vw_DanhGiaAI
AS
SELECT a.MaPhanTich,
       COALESCE(a.MaHoiVien, kh.MaHoiVien) AS MaHoiVien,
       a.MaBuoiTap,
       DATEADD(hour, 7, a.NgayPhanTich) AS thoiDiem,
       b.TenBaiTap AS exercise,
       a.SoLanDemDuoc AS soLanApp,
       a.SoLanDemTay AS soLanDemTay,
       ISNULL(SUM(CASE WHEN l.MaLoi = 'SQ-DEPTH' THEN l.SoLanLoi END), 0) AS [SQ-DEPTH],
       ISNULL(SUM(CASE WHEN l.MaLoi = 'SQ-TORSO' THEN l.SoLanLoi END), 0) AS [SQ-TORSO],
       ISNULL(SUM(CASE WHEN l.MaLoi = 'SQ-HEEL' THEN l.SoLanLoi END), 0) AS [SQ-HEEL],
       ISNULL(SUM(CASE WHEN l.MaLoi = 'SQ-TEMPO' THEN l.SoLanLoi END), 0) AS [SQ-TEMPO],
       ISNULL(SUM(CASE WHEN l.MaLoi = 'SQ-FATIGUE' THEN l.SoLanLoi END), 0) AS [SQ-FATIGUE],
       ISNULL(SUM(CASE WHEN l.MaLoi = 'PU-DEPTH' THEN l.SoLanLoi END), 0) AS [PU-DEPTH],
       ISNULL(SUM(CASE WHEN l.MaLoi = 'PU-SAG' THEN l.SoLanLoi END), 0) AS [PU-SAG],
       ISNULL(SUM(CASE WHEN l.MaLoi = 'PU-PIKE' THEN l.SoLanLoi END), 0) AS [PU-PIKE],
       ISNULL(SUM(CASE WHEN l.MaLoi = 'PU-TEMPO' THEN l.SoLanLoi END), 0) AS [PU-TEMPO],
       ISNULL(SUM(CASE WHEN l.MaLoi = 'PU-FATIGUE' THEN l.SoLanLoi END), 0) AS [PU-FATIGUE],
       a.DoTinCay AS doTinCay,
       a.Fps AS fps,
       a.ThietBi AS may
FROM dbo.KET_QUA_PHAN_TICH_AI a
JOIN dbo.BAI_TAP b ON b.MaBaiTap = a.MaBaiTap
LEFT JOIN dbo.BUOI_TAP bt ON bt.MaBuoiTap = a.MaBuoiTap
LEFT JOIN dbo.KE_HOACH_TAP_LUYEN kh ON kh.MaKeHoach = bt.MaKeHoach
LEFT JOIN dbo.CHI_TIET_LOI_AI l ON l.MaPhanTich = a.MaPhanTich
GROUP BY a.MaPhanTich, a.MaHoiVien, kh.MaHoiVien, a.MaBuoiTap, a.NgayPhanTich, b.TenBaiTap,
         a.SoLanDemDuoc, a.SoLanDemTay, a.DoTinCay, a.Fps, a.ThietBi;
GO

-- Lịch mẫu theo số buổi/tuần: buổi nào, bài nào, thứ tự, Compound hay Isolation. Rep, set, nghỉ, cardio lấy theo mục tiêu ở MUC_TIEU_TAP.
-- Ví dụ: SELECT * FROM vw_LichMau WHERE SoBuoiTuan = 3 ORDER BY ThuTrongTuan, ThuTu;
CREATE OR ALTER VIEW dbo.vw_LichMau
AS
SELECT l.SoBuoiTuan, l.TenLich, bu.ThuTrongTuan, bu.TenBuoi, b.ThuTu, bt.TenBaiTap, bt.NhomCoChinh, bt.DungCu,
       CASE WHEN bt.LaBaiChinh = 1 THEN N'Compound' ELSE N'Isolation' END AS LoaiBai
FROM MAU_LICH_TAP l
JOIN MAU_BUOI_TAP bu ON bu.MaMau = l.MaMau
JOIN MAU_BAI_TAP b ON b.MaMau = bu.MaMau AND b.ThuTrongTuan = bu.ThuTrongTuan
JOIN BAI_TAP bt ON bt.MaBaiTap = b.MaBaiTap;
GO
