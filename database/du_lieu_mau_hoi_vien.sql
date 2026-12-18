-- Dữ liệu mẫu để thử app hội viên: chỉ số cơ thể, lịch sử buổi tập (từng hiệp), check-in và kết quả AI form check.
-- Toàn bộ là dữ liệu giả định để demo, không phải số liệu đo thật.
-- Chạy: sqlcmd -S .\SQLEXPRESS -E -C -d FitGymDev -b -f 65001 -i database/du_lieu_mau_hoi_vien.sql
-- Đổi @TenDangNhap để nạp cho tài khoản khác. Buổi mẫu ghi GhiChu = N'Dữ liệu mẫu'; đã có thì không nạp lại.
SET NOCOUNT ON;
SET XACT_ABORT ON;
SET QUOTED_IDENTIFIER ON; -- chỉ mục có lọc IX_LICH_SU_CHECKIN_MaSuKien cần bật
DECLARE @TenDangNhap nvarchar(256) = N'Duy';
DECLARE @HomNay date = CAST(GETDATE() AS date);
DECLARE @MaHoiVien int = (
    SELECT h.MaHoiVien FROM HOI_VIEN h JOIN AspNetUsers u ON u.Id = h.MaTaiKhoan WHERE u.UserName = @TenDangNhap);
IF @MaHoiVien IS NULL THROW 50001, N'Không tìm thấy hội viên của tài khoản này.', 1;
IF EXISTS (SELECT 1 FROM BUOI_TAP b JOIN KE_HOACH_TAP_LUYEN k ON k.MaKeHoach = b.MaKeHoach
           WHERE k.MaHoiVien = @MaHoiVien AND b.GhiChu = N'Dữ liệu mẫu')
BEGIN
    PRINT N'Đã có dữ liệu mẫu buổi tập, chỉ nạp phần mới ở cuối file.';
    GOTO PhanMoi;
END;

BEGIN TRANSACTION;

-- 1. Chỉ số cơ thể: mỗi tuần một lần trong 4 tuần gần nhất, cân nặng tăng dần (mục tiêu Tăng cơ).
INSERT INTO CHI_SO_CO_THE (MaHoiVien, NgayDo, ChieuCaoCm, CanNangKg)
SELECT @MaHoiVien, DATEADD(DAY, -7 * v.Tuan, @HomNay), 172, v.CanNang
FROM (VALUES (4, 66.0), (3, 66.4), (2, 66.9), (1, 67.3), (0, 67.8)) v(Tuan, CanNang)
WHERE NOT EXISTS (SELECT 1 FROM CHI_SO_CO_THE c WHERE c.MaHoiVien = @MaHoiVien AND c.NgayDo = DATEADD(DAY, -7 * v.Tuan, @HomNay));

-- 2. Buổi đã qua của các kế hoạch đã áp dụng: cứ 6 buổi thì bỏ 1 (vắng), còn lại hoàn thành.
DECLARE @Buoi TABLE (MaBuoiTap int PRIMARY KEY, MaKeHoach int, NgayTap date, Thu int, Tuan int, HoanThanh bit);
INSERT INTO @Buoi
SELECT b.MaBuoiTap, b.MaKeHoach, b.NgayTap, (DATEPART(WEEKDAY, b.NgayTap) + @@DATEFIRST + 5) % 7 + 1,
       DATEDIFF(DAY, MIN(b.NgayTap) OVER (), b.NgayTap) / 7,
       CASE WHEN ROW_NUMBER() OVER (ORDER BY b.NgayTap) % 6 = 0 THEN 0 ELSE 1 END
FROM BUOI_TAP b JOIN KE_HOACH_TAP_LUYEN k ON k.MaKeHoach = b.MaKeHoach
WHERE k.MaHoiVien = @MaHoiVien AND k.TrangThai IN (N'DangApDung', N'DaKetThuc')
  AND b.NgayTap < @HomNay AND b.TrangThai = N'DaLenLich'
  AND NOT EXISTS (SELECT 1 FROM CHI_TIET_BUOI_TAP d WHERE d.MaBuoiTap = b.MaBuoiTap);

-- Mức tạ khởi đầu theo bài, tăng 1,25 kg mỗi tuần; bài trọng lượng cơ thể để Kg NULL. Bài không có trong bảng: 10 kg.
DECLARE @Ta TABLE (TenBaiTap nvarchar(200) PRIMARY KEY, Kg decimal(6,2) NULL, Reps int NULL);
INSERT INTO @Ta VALUES
    (N'Squat', 40, NULL), (N'Lunge', 8, NULL), (N'Romanian Deadlift', 30, NULL),
    (N'Dumbbell Bench Press', 14, NULL), (N'One-arm Dumbbell Row', 16, NULL),
    (N'Dumbbell Shoulder Press', 10, NULL), (N'Dumbbell Biceps Curl', 8, NULL),
    (N'Push-up', NULL, 15), (N'Pull-up', NULL, 7);

INSERT INTO CHI_TIET_BUOI_TAP (MaBuoiTap, MaBaiTap, HiepSo, SoLan, KhoiLuongKg, ThoiDiem)
SELECT b.MaBuoiTap, c.MaBaiTap, h.HiepSo,
       COALESCE(t.Reps, c.SoLan) + b.Tuan - (h.HiepSo - 1),
       CASE WHEN t.TenBaiTap IS NOT NULL AND t.Kg IS NULL THEN NULL ELSE COALESCE(t.Kg, 10) + 1.25 * b.Tuan END,
       -- 18:00 giờ Việt Nam = 11:00 UTC; mỗi hiệp cách nhau 3 phút.
       DATEADD(MINUTE, 3 * ((c.ThuTu - 1) * 5 + h.HiepSo - 1), DATEADD(HOUR, 11, CAST(b.NgayTap AS datetime2)))
FROM @Buoi b
JOIN CHI_TIET_KE_HOACH c ON c.MaKeHoach = b.MaKeHoach AND c.ThuTrongTuan = b.Thu
JOIN BAI_TAP e ON e.MaBaiTap = c.MaBaiTap
LEFT JOIN @Ta t ON t.TenBaiTap = e.TenBaiTap
CROSS APPLY (SELECT TOP (c.SoHiep) ROW_NUMBER() OVER (ORDER BY (SELECT 1)) HiepSo FROM sys.objects) h
WHERE b.HoanThanh = 1;

UPDATE s SET TrangThai = N'HoanThanh', GhiChu = N'Dữ liệu mẫu',
    ThoiLuongPhut = (SELECT COUNT(*) * 3 + 10 FROM CHI_TIET_BUOI_TAP d WHERE d.MaBuoiTap = s.MaBuoiTap)
FROM BUOI_TAP s JOIN @Buoi b ON b.MaBuoiTap = s.MaBuoiTap
WHERE b.HoanThanh = 1 AND EXISTS (SELECT 1 FROM CHI_TIET_BUOI_TAP d WHERE d.MaBuoiTap = s.MaBuoiTap);
-- Buổi vắng giữ DaLenLich, chỉ đánh dấu để lần chạy sau nhận ra.
UPDATE s SET GhiChu = N'Dữ liệu mẫu' FROM BUOI_TAP s JOIN @Buoi b ON b.MaBuoiTap = s.MaBuoiTap WHERE b.HoanThanh = 0;

-- 3. Check-in lúc 17:50 (giờ máy, như CheckInService) cho mỗi buổi hoàn thành chưa có check-in trong ngày.
INSERT INTO LICH_SU_CHECKIN (MaDangKy, ThoiGianVao, PhuongThuc, TrangThai, MaSuKien)
SELECT dk.MaDangKy, DATEADD(MINUTE, 17 * 60 + 50, CAST(b.NgayTap AS datetime2)),
       CASE WHEN DAY(b.NgayTap) % 3 = 0 THEN N'MaQR' ELSE N'KhuonMat' END, N'ThanhCong',
       REPLACE(CONVERT(nvarchar(36), NEWID()), N'-', N'')
FROM @Buoi b
CROSS APPLY (SELECT TOP 1 d.MaDangKy FROM DANG_KY_GOI_TAP d
             WHERE d.MaHoiVien = @MaHoiVien AND d.TrangThai = N'HieuLuc' AND b.NgayTap >= d.NgayBatDau AND b.NgayTap < d.NgayKetThuc
             ORDER BY d.NgayBatDau DESC) dk
WHERE b.HoanThanh = 1
  AND NOT EXISTS (SELECT 1 FROM LICH_SU_CHECKIN c JOIN DANG_KY_GOI_TAP d ON d.MaDangKy = c.MaDangKy
                  WHERE d.MaHoiVien = @MaHoiVien AND CAST(c.ThoiGianVao AS date) = b.NgayTap);

-- 4. Kết quả AI cho Squat và Push-up (2 bài có AI form check), hiệp 1 của mỗi buổi hoàn thành.
DECLARE @AI TABLE (MaPhanTich int PRIMARY KEY, MaBuoiTap int, MaBaiTap int);
INSERT INTO KET_QUA_PHAN_TICH_AI (MaBuoiTap, MaBaiTap, SoLanDemDuoc, SoLanDemTay, NhanXet, DoTinCay, NgayPhanTich, PhienBanMoHinh, Fps, ThietBi)
OUTPUT inserted.MaPhanTich, inserted.MaBuoiTap, inserted.MaBaiTap INTO @AI
SELECT d.MaBuoiTap, d.MaBaiTap,
       d.SoLan - CASE WHEN b.Tuan = 0 THEN 1 ELSE 0 END, d.SoLan,
       CASE e.TenBaiTap WHEN N'Squat' THEN N'Giữ thân thẳng hơn ở đáy, xuống đủ sâu ở các lần cuối.'
                        ELSE N'Giữ hông thẳng hàng vai, hạ ngực đủ thấp.' END,
       0.86 + 0.02 * b.Tuan, DATEADD(SECOND, 50, d.ThoiDiem), N'mediapipe-pose-lite + luat-1.0', 24.0, N'Dữ liệu mẫu'
FROM CHI_TIET_BUOI_TAP d
JOIN @Buoi b ON b.MaBuoiTap = d.MaBuoiTap
JOIN BAI_TAP e ON e.MaBaiTap = d.MaBaiTap
WHERE d.HiepSo = 1 AND e.TenBaiTap IN (N'Squat', N'Push-up');

-- Một dòng cho mỗi luật của bài (như app gửi), số lần lỗi giảm dần theo tuần.
INSERT INTO CHI_TIET_LOI_AI (MaPhanTich, MaLoi, SoLanLoi)
SELECT a.MaPhanTich, l.MaLoi, CASE WHEN l.Goc > b.Tuan THEN l.Goc - b.Tuan ELSE 0 END
FROM @AI a
JOIN @Buoi b ON b.MaBuoiTap = a.MaBuoiTap
JOIN BAI_TAP e ON e.MaBaiTap = a.MaBaiTap
JOIN (VALUES (N'Squat', 'SQ-DEPTH', 3), (N'Squat', 'SQ-TORSO', 2), (N'Squat', 'SQ-HEEL', 0), (N'Squat', 'SQ-TEMPO', 1), (N'Squat', 'SQ-FATIGUE', 1),
             (N'Push-up', 'PU-DEPTH', 3), (N'Push-up', 'PU-SAG', 2), (N'Push-up', 'PU-PIKE', 0), (N'Push-up', 'PU-TEMPO', 1), (N'Push-up', 'PU-FATIGUE', 1))
     l(TenBaiTap, MaLoi, Goc) ON l.TenBaiTap = e.TenBaiTap;

COMMIT;

SELECT (SELECT COUNT(*) FROM @Buoi WHERE HoanThanh = 1) AS BuoiHoanThanh,
       (SELECT COUNT(*) FROM @Buoi WHERE HoanThanh = 0) AS BuoiVang,
       (SELECT COUNT(*) FROM CHI_TIET_BUOI_TAP d JOIN @Buoi b ON b.MaBuoiTap = d.MaBuoiTap) AS SoHiep,
       (SELECT COUNT(*) FROM @AI) AS KetQuaAI,
       (SELECT COUNT(*) FROM CHI_SO_CO_THE WHERE MaHoiVien = @MaHoiVien) AS ChiSoCoThe;

-- Các phần thêm sau (từ 18/12/2026): mỗi phần tự kiểm tra trùng, chạy lại không nạp đôi.
PhanMoi:
-- 4. Một yêu cầu bảo lưu 1 ngày của Duy: chỉ tạo nếu có gói đã thanh toán từ 3 tháng, còn hiệu lực và chưa có yêu cầu chưa bị từ chối.
-- Không tạo nếu Duy chỉ có gói 1 tháng/vé ngày, gói đã hết hạn, đã có yêu cầu bảo lưu, hoặc đã gia hạn nối tiếp.
DECLARE @MaDangKyBaoLuu int;
SELECT TOP (1) @MaDangKyBaoLuu = d.MaDangKy
FROM DANG_KY_GOI_TAP d
JOIN GOI_TAP g ON g.MaGoiTap = d.MaGoiTap
WHERE d.MaHoiVien = @MaHoiVien AND d.TrangThai = N'HieuLuc'
  AND d.NgayBatDau <= @HomNay AND DATEADD(day, 1, @HomNay) <= CAST(d.NgayKetThuc AS date)
  AND g.ThoiHanThang >= 3
  AND EXISTS (SELECT 1 FROM THANH_TOAN t WHERE t.MaDangKy = d.MaDangKy AND t.TrangThai = N'ThanhCong')
  AND NOT EXISTS (SELECT 1 FROM BAO_LUU b WHERE b.MaDangKy = d.MaDangKy AND b.TrangThai <> N'TuChoi')
  AND NOT EXISTS (SELECT 1 FROM DANG_KY_GOI_TAP nextD WHERE nextD.MaHoiVien = d.MaHoiVien
                  AND nextD.MaDangKy <> d.MaDangKy AND nextD.TrangThai <> N'DaHuy' AND nextD.NgayBatDau > d.NgayKetThuc)
ORDER BY d.NgayKetThuc DESC, d.MaDangKy DESC;
IF @MaDangKyBaoLuu IS NOT NULL
    INSERT BAO_LUU (MaDangKy, NgayBatDau, SoNgay, LyDo, TrangThai, MaNguoiTao, NgayTao, MaHoiVienYeuCau)
    SELECT @MaDangKyBaoLuu, DATEADD(day, 1, @HomNay), 1, N'Dữ liệu mẫu: yêu cầu bảo lưu từ ứng dụng', N'ChoDuyet', NULL, SYSUTCDATETIME(), @MaHoiVien
    WHERE NOT EXISTS (SELECT 1 FROM BAO_LUU WHERE MaDangKy = @MaDangKyBaoLuu AND TrangThai <> N'TuChoi');
-- 5. Bài sửa từ AI: như hội viên bấm "Thêm vào buổi tập tới" cho lỗi SQ-TORSO (lỗi lặp nhiều nhất trong dữ liệu AI mẫu ở trên).
INSERT INTO BAI_THEM_BUOI_TAP (MaBuoiTap, MaBaiTap, SoHiep, SoLan, MaLoiNguon, NgayThem)
SELECT TOP 1 b.MaBuoiTap, s.MaBaiTapSua, s.SoHiep, s.SoLan, s.MaLoi, SYSUTCDATETIME()
FROM BUOI_TAP b
JOIN KE_HOACH_TAP_LUYEN k ON k.MaKeHoach = b.MaKeHoach AND k.TrangThai = N'DangApDung'
CROSS JOIN BAI_SUA_LOI s
WHERE k.MaHoiVien = @MaHoiVien AND b.TrangThai = N'DaLenLich' AND b.NgayTap >= @HomNay
  AND s.MaLoi = 'SQ-TORSO' AND s.ThuTu = 1
  AND NOT EXISTS (SELECT 1 FROM BAI_THEM_BUOI_TAP x JOIN BUOI_TAP y ON y.MaBuoiTap = x.MaBuoiTap
                  JOIN KE_HOACH_TAP_LUYEN z ON z.MaKeHoach = y.MaKeHoach WHERE z.MaHoiVien = @MaHoiVien)
ORDER BY b.NgayTap, b.MaBuoiTap;
SELECT x.MaBuoiTap, y.NgayTap, e.TenBaiTap, x.SoHiep, x.SoLan, x.MaLoiNguon AS BaiSuaChoLoi
FROM BAI_THEM_BUOI_TAP x JOIN BUOI_TAP y ON y.MaBuoiTap = x.MaBuoiTap
JOIN KE_HOACH_TAP_LUYEN z ON z.MaKeHoach = y.MaKeHoach JOIN BAI_TAP e ON e.MaBaiTap = x.MaBaiTap
WHERE z.MaHoiVien = @MaHoiVien;

-- 6. Cài đặt nghỉ ngơi và ba check-in phục hồi gần nhất của Duy.
INSERT INTO CAI_DAT_HOI_VIEN (MaHoiVien, GioNhacNghiNgoi, BatNhacNghiNgoi, BatDinhDuong)
SELECT @MaHoiVien, CAST('07:00' AS time), 1, 0
WHERE NOT EXISTS (SELECT 1 FROM CAI_DAT_HOI_VIEN WHERE MaHoiVien = @MaHoiVien);

;WITH NgayTapGanNhat AS (
    SELECT TOP (3) CAST(b.NgayTap AS date) AS Ngay
    FROM BUOI_TAP b
    JOIN KE_HOACH_TAP_LUYEN k ON k.MaKeHoach = b.MaKeHoach
    WHERE k.MaHoiVien = @MaHoiVien AND b.TrangThai = N'HoanThanh'
    GROUP BY CAST(b.NgayTap AS date)
    ORDER BY CAST(b.NgayTap AS date) DESC
), NgayCoThuTu AS (
    SELECT Ngay, ROW_NUMBER() OVER (ORDER BY Ngay DESC) AS ThuTu
    FROM NgayTapGanNhat
)
INSERT INTO CHECKIN_NGHI_NGOI (MaHoiVien, Ngay, GioNgu, NangLuong, DauCo, ThoiDiem)
SELECT @MaHoiVien, n.Ngay, v.GioNgu, v.NangLuong, v.DauCo, SYSUTCDATETIME()
FROM NgayCoThuTu n
JOIN (VALUES
    (1, CAST(7.5 AS decimal(3,1)), 4, 2),
    (2, CAST(5.5 AS decimal(3,1)), 2, 4),
    (3, CAST(6.5 AS decimal(3,1)), 3, 3)
) v(ThuTu, GioNgu, NangLuong, DauCo) ON v.ThuTu = n.ThuTu
WHERE NOT EXISTS (
    SELECT 1 FROM CHECKIN_NGHI_NGOI c
    WHERE c.MaHoiVien = @MaHoiVien AND c.Ngay = n.Ngay
);

-- 7. Đánh dấu hiệp đầu tiên của bài được ghi nhận đầu tiên trong buổi hoàn thành gần nhất.
;WITH BuoiGanNhat AS (
    SELECT TOP (1) b.MaBuoiTap
    FROM BUOI_TAP b
    JOIN KE_HOACH_TAP_LUYEN k ON k.MaKeHoach = b.MaKeHoach
    WHERE k.MaHoiVien = @MaHoiVien AND b.TrangThai = N'HoanThanh'
    ORDER BY b.NgayTap DESC, b.MaBuoiTap DESC
), HiepKhoiDong AS (
    SELECT TOP (1) d.MaChiTietBuoiTap
    FROM CHI_TIET_BUOI_TAP d
    JOIN BuoiGanNhat b ON b.MaBuoiTap = d.MaBuoiTap
    WHERE d.HiepSo = 1
    ORDER BY d.ThoiDiem, d.MaChiTietBuoiTap
)
UPDATE d SET LaKhoiDong = 1
FROM CHI_TIET_BUOI_TAP d
JOIN HiepKhoiDong h ON h.MaChiTietBuoiTap = d.MaChiTietBuoiTap
WHERE d.LaKhoiDong = 0;

-- 8. Chưa nạp hồ sơ và thực đơn dinh dưỡng của Duy vì ghi chú chưa có mục tiêu và ngân sách đã được xác nhận.
-- Dữ liệu thực phẩm/món ăn có nguồn được nạp riêng bằng database/FitGym_thuc_pham.sql; ứng dụng sinh thực đơn theo NutritionService.
