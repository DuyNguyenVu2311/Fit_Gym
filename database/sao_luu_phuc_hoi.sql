-- Sao lưu và phục hồi CSDL FitGym (SQL Server Express).
-- Chạy: sqlcmd -S .\SQLEXPRESS -E -C -v TenCSDL="FitGymDev" TepBak="D:\SaoLuu\FitGymDev.bak" -i database/sao_luu_phuc_hoi.sql
-- Thư mục chứa TepBak phải tồn tại và tài khoản dịch vụ SQL Server được ghi vào đó.

-- 1. Sao lưu toàn bộ. COPY_ONLY để không làm lệch chuỗi sao lưu định kỳ nếu có; CHECKSUM để phát hiện trang hỏng.
BACKUP DATABASE [$(TenCSDL)] TO DISK = N'$(TepBak)' WITH INIT, COPY_ONLY, CHECKSUM;

-- 2. Kiểm tra tệp sao lưu đọc lại được.
RESTORE VERIFYONLY FROM DISK = N'$(TepBak)' WITH CHECKSUM;
GO

-- 3. Phục hồi (bỏ chú thích khi cần). Ghi đè CSDL cùng tên; nếu phục hồi sang tên khác,
--    dùng RESTORE FILELISTONLY để xem tên logic rồi thêm MOVE ... TO ... cho tệp .mdf và .ldf.
-- ALTER DATABASE [$(TenCSDL)] SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
-- RESTORE DATABASE [$(TenCSDL)] FROM DISK = N'$(TepBak)' WITH REPLACE, CHECKSUM;
-- ALTER DATABASE [$(TenCSDL)] SET MULTI_USER;
