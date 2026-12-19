-- Swarm 19: bổ sung số điện thoại hội viên và đổi UserName hội viên sang số điện thoại (W2 viết, Claude chạy). Phải chạy lại được nhiều lần.
-- Chạy TRƯỚC khi áp migration thêm CHECK/UNIQUE lên HOI_VIEN.SoDienThoai.
-- Giữ nguyên số của Nguyễn Vũ Duy (MaHoiVien 93, 0775571311) và Nguyễn Như Ngọc (MaHoiVien 162, 0912345678).
-- Không đổi tài khoản nhân viên/quản lý; giữ nguyên mật khẩu hiện có.
SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRANSACTION;

-- 1. Cắt khoảng trắng thừa ở đầu/cuối số điện thoại (không đụng bản ghi hệ thống).
UPDATE HOI_VIEN
SET SoDienThoai = LTRIM(RTRIM(SoDienThoai))
WHERE LaHeThong = 0
  AND SoDienThoai IS NOT NULL
  AND SoDienThoai <> LTRIM(RTRIM(SoDienThoai))
  AND MaHoiVien NOT IN (93, 162);

-- 2. Bổ sung số điện thoại dễ nhớ (không trùng số đã có) cho hội viên bị thiếu số.
DECLARE @candidates TABLE (Ord int IDENTITY(1,1), Phone nvarchar(15) PRIMARY KEY);
INSERT INTO @candidates (Phone)
VALUES (N'0123456789'), (N'0123455555'), (N'0123456666'), (N'0123457777'),
       (N'0123458888'), (N'0123459999'), (N'0123451111'), (N'0123452222'),
       (N'0123453333'), (N'0123454444');

DECLARE @missingId int, @pickedPhone nvarchar(15);
DECLARE missing_cur CURSOR LOCAL FAST_FORWARD FOR
    SELECT MaHoiVien
    FROM HOI_VIEN
    WHERE LaHeThong = 0
      AND MaHoiVien NOT IN (93, 162)
      AND (SoDienThoai IS NULL OR LTRIM(RTRIM(SoDienThoai)) = N'')
    ORDER BY MaHoiVien;

OPEN missing_cur;
FETCH NEXT FROM missing_cur INTO @missingId;
WHILE @@FETCH_STATUS = 0
BEGIN
    SELECT TOP (1) @pickedPhone = c.Phone
    FROM @candidates c
    WHERE NOT EXISTS (SELECT 1 FROM HOI_VIEN h WHERE h.SoDienThoai = c.Phone)
      AND NOT EXISTS (SELECT 1 FROM AspNetUsers u WHERE u.NormalizedUserName = UPPER(c.Phone))
    ORDER BY c.Ord;

    IF @pickedPhone IS NULL
        THROW 51001, N'Hết số điện thoại mẫu dễ nhớ để gán cho hội viên thiếu số.', 1;

    UPDATE HOI_VIEN SET SoDienThoai = @pickedPhone WHERE MaHoiVien = @missingId;
    PRINT CONCAT(N'Đã bổ sung số ', @pickedPhone, N' cho MaHoiVien = ', @missingId);

    SET @pickedPhone = NULL;
    FETCH NEXT FROM missing_cur INTO @missingId;
END
CLOSE missing_cur;
DEALLOCATE missing_cur;

-- 3. Kiểm tra dữ liệu không khớp định dạng Việt Nam hoặc bị trùng (chỉ liệt kê, không tự sửa).
SELECT MaHoiVien, HoTen, SoDienThoai
FROM HOI_VIEN
WHERE LaHeThong = 0
  AND (SoDienThoai IS NULL OR SoDienThoai NOT LIKE '0[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]');

SELECT SoDienThoai, COUNT(*) AS SoLuong
FROM HOI_VIEN
WHERE LaHeThong = 0
GROUP BY SoDienThoai
HAVING COUNT(*) > 1;

-- 4. Đổi UserName và NormalizedUserName của MỌI tài khoản hội viên sang SoDienThoai.
-- Tài khoản nhân viên/quản lý (có trong NHAN_VIEN hoặc có vai trò trong AspNetUserRoles) giữ nguyên.
UPDATE u
SET u.UserName = hv.SoDienThoai,
    u.NormalizedUserName = UPPER(hv.SoDienThoai)
FROM AspNetUsers u
INNER JOIN HOI_VIEN hv ON hv.MaTaiKhoan = u.Id
WHERE hv.LaHeThong = 0
  AND hv.SoDienThoai LIKE '0[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'
  AND NOT EXISTS (SELECT 1 FROM NHAN_VIEN nv WHERE nv.MaTaiKhoan = u.Id)
  AND NOT EXISTS (SELECT 1 FROM AspNetUserRoles ur WHERE ur.UserId = u.Id)
  AND (u.UserName <> hv.SoDienThoai OR u.NormalizedUserName <> UPPER(hv.SoDienThoai))
  AND NOT EXISTS (
      SELECT 1 FROM AspNetUsers other
      WHERE other.Id <> u.Id AND other.NormalizedUserName = UPPER(hv.SoDienThoai)
  );

-- 5. Kiểm chứng giữ nguyên số MaHoiVien 93 và 162 (nếu có trong CSDL).
IF EXISTS (SELECT 1 FROM HOI_VIEN WHERE MaHoiVien = 93 AND SoDienThoai <> N'0775571311')
    THROW 51002, N'Số điện thoại của MaHoiVien 93 bị lệch khỏi 0775571311.', 1;
IF EXISTS (SELECT 1 FROM HOI_VIEN WHERE MaHoiVien = 162 AND SoDienThoai <> N'0912345678')
    THROW 51003, N'Số điện thoại của MaHoiVien 162 bị lệch khỏi 0912345678.', 1;

COMMIT TRANSACTION;

SELECT
    (SELECT COUNT(*) FROM HOI_VIEN WHERE LaHeThong = 0) AS TongHoiVien,
    (SELECT COUNT(*) FROM HOI_VIEN WHERE LaHeThong = 0 AND SoDienThoai LIKE '0[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]') AS HoiVienHopLeSdt,
    (SELECT COUNT(*) FROM AspNetUsers u INNER JOIN HOI_VIEN hv ON hv.MaTaiKhoan = u.Id WHERE hv.LaHeThong = 0 AND u.UserName = hv.SoDienThoai) AS TaiKhoanHoiVienDungSdt;
GO

