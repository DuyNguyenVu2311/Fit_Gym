-- Vòng 20 (D6, D7, D9, D12, D14): cập nhật CaPhuTrach, dữ liệu mẫu NHAN_SU & LICH_PHAN_CA (2 tuần),
-- và xóa PasswordHash của mọi tài khoản nhân sự (QuanLy / NhanVien).
-- KHÔNG đặt MaPinHash trong script SQL (D14: dùng dotnet run --project tools/FitGym.SampleData -- set-staff-pins).
-- Idempotent: chạy lại nhiều lần không lỗi.
-- Chạy: sqlcmd -S .\SQLEXPRESS -E -C -I -d FitGymDev -f 65001 -i database/FitGym_vong20_du_lieu.sql
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

BEGIN TRANSACTION;

DECLARE @emp1 int = (SELECT TOP (1) nv.MaNhanVien FROM dbo.NHAN_VIEN nv JOIN dbo.AspNetUsers u ON u.Id = nv.MaTaiKhoan WHERE u.UserName = N'Fit_Gym1');
DECLARE @emp2 int = (SELECT TOP (1) nv.MaNhanVien FROM dbo.NHAN_VIEN nv JOIN dbo.AspNetUsers u ON u.Id = nv.MaTaiKhoan WHERE u.UserName = N'Fit_Gym2');

IF @emp1 IS NULL OR @emp2 IS NULL
    THROW 50020, N'Thiếu tài khoản Fit_Gym1 hoặc Fit_Gym2 trong NHAN_VIEN.', 1;

-- 1. Gán ca phụ trách cho tài khoản ca (D6)
UPDATE dbo.NHAN_VIEN SET CaPhuTrach = 'Sang' WHERE MaNhanVien = @emp1;
UPDATE dbo.NHAN_VIEN SET CaPhuTrach = 'Chieu' WHERE MaNhanVien = @emp2;

-- 2. Dữ liệu mẫu NHAN_SU (4 nhân sự mẫu) và LICH_PHAN_CA (từ ngày có dữ liệu cũ nhất đến 13 ngày tới, giờ VN)
DECLARE @ns TABLE (HoTen nvarchar(200), SoDienThoai varchar(15));
INSERT INTO @ns (HoTen, SoDienThoai) VALUES
    (N'Trần Minh Khoa (dữ liệu mẫu)', '0901111001'),
    (N'Lê Thu Hà (dữ liệu mẫu)', '0901111002'),
    (N'Phạm Quốc Bảo (dữ liệu mẫu)', '0901111003'),
    (N'Nguyễn Ngọc Linh (dữ liệu mẫu)', '0901111004');

INSERT INTO dbo.NHAN_SU (HoTen, SoDienThoai, DangLam)
SELECT s.HoTen, s.SoDienThoai, 1
FROM @ns s
WHERE NOT EXISTS (SELECT 1 FROM dbo.NHAN_SU x WHERE x.SoDienThoai = s.SoDienThoai);

DECLARE @ns1 int = (SELECT MaNhanSu FROM dbo.NHAN_SU WHERE SoDienThoai = '0901111001');
DECLARE @ns2 int = (SELECT MaNhanSu FROM dbo.NHAN_SU WHERE SoDienThoai = '0901111002');
DECLARE @ns3 int = (SELECT MaNhanSu FROM dbo.NHAN_SU WHERE SoDienThoai = '0901111003');
DECLARE @ns4 int = (SELECT MaNhanSu FROM dbo.NHAN_SU WHERE SoDienThoai = '0901111004');

DECLARE @vnToday date = CAST(DATEADD(hour, 7, SYSUTCDATETIME()) AS date);
-- Lịch phủ từ ngày có ca/thao tác cũ nhất đến 13 ngày tới, để mọi chênh lệch cũ truy được người trực.
DECLARE @tu date = (SELECT MIN(x) FROM (VALUES
    (@vnToday),
    ((SELECT CAST(DATEADD(hour, 7, MIN(TuLuc)) AS date) FROM dbo.CA_LAM)),
    ((SELECT CAST(DATEADD(hour, 7, MIN(ThoiGian)) AS date) FROM dbo.NHAT_KY_THAO_TAC))) v(x));
DECLARE @ngay date = @tu;
WHILE @ngay <= DATEADD(day, 13, @vnToday)
BEGIN
    -- Xếp theo ngày cố định (ngày chẵn kể từ 02/01/2026: Khoa sáng, Hà chiều; ngày lẻ: Bảo sáng, Linh chiều).
    DECLARE @chan bit = CASE WHEN DATEDIFF(day, '2026-01-02', @ngay) % 2 = 0 THEN 1 ELSE 0 END;
    DECLARE @sangNs int = CASE WHEN @chan = 1 THEN @ns1 ELSE @ns3 END;
    DECLARE @chieuNs int = CASE WHEN @chan = 1 THEN @ns2 ELSE @ns4 END;

    IF NOT EXISTS (SELECT 1 FROM dbo.LICH_PHAN_CA WHERE Ngay = @ngay AND Ca = 'Sang')
        INSERT INTO dbo.LICH_PHAN_CA (Ngay, Ca, MaNhanSu) VALUES (@ngay, 'Sang', @sangNs);
    IF NOT EXISTS (SELECT 1 FROM dbo.LICH_PHAN_CA WHERE Ngay = @ngay AND Ca = 'Chieu')
        INSERT INTO dbo.LICH_PHAN_CA (Ngay, Ca, MaNhanSu) VALUES (@ngay, 'Chieu', @chieuNs);

    SET @ngay = DATEADD(day, 1, @ngay);
END

-- 3. (Đã chạy một lần ngày 20/12/2026: chuyển giao dịch của 2 tài khoản kiểm thử cũ sang Fit_Gym1/Fit_Gym2 theo ca, rồi xóa 2 tài khoản đó.)

-- 4. Xóa PasswordHash của toàn bộ tài khoản nhân sự (D9)
UPDATE u
SET u.PasswordHash = NULL,
    u.PhaiDoiMatKhau = 0
FROM dbo.AspNetUsers u
WHERE EXISTS (
    SELECT 1
    FROM dbo.AspNetUserRoles ur
    JOIN dbo.AspNetRoles r ON r.Id = ur.RoleId
    WHERE ur.UserId = u.Id AND r.Name IN (N'QuanLy', N'NhanVien')
);

COMMIT TRANSACTION;
GO
