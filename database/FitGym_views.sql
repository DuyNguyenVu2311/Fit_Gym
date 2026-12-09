-- Ba view phục vụ tra cứu và kiểm chứng số liệu báo cáo bằng SQL độc lập với mã C#.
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
