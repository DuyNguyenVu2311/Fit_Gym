/*
  Phân quyền tối thiểu cho CSDL Fit_Gym (tuần 9, bước 4.1).
  Chạy bằng tài khoản có quyền sysadmin hoặc db_owner, trên từng CSDL (FitGymDev, CSDL triển khai).

  Hai vai trò:
  - fitgym_ungdung: tài khoản mà FitGym.Web và FitGym.Api dùng để kết nối.
    Chỉ đọc/ghi dữ liệu trong schema dbo. Không tạo/sửa/xóa bảng: ứng dụng không tự chạy migration,
    migration chạy riêng bằng tài khoản quản trị (`dotnet ef database update`).
    `sp_getapplock` (khóa kho trong WarehouseService) dùng được với quyền public.
  - fitgym_baocao: tài khoản chỉ xem báo cáo (ví dụ người dùng Excel/Power BI).
    Chỉ đọc 3 view; không đọc được bảng gốc, kể cả DU_LIEU_KHUON_MAT và AspNetUsers.
    View thuộc dbo nên SQL Server cho đọc qua chuỗi sở hữu (ownership chaining) mà không cần quyền trên bảng.

  Gắn tài khoản thật (máy chủ hiện chỉ bật xác thực Windows):
    CREATE LOGIN [TEN_MAY\FitGymSvc] FROM WINDOWS;
    CREATE USER fitgym_svc FOR LOGIN [TEN_MAY\FitGymSvc];
    ALTER ROLE fitgym_ungdung ADD MEMBER fitgym_svc;
  rồi chạy web/API dưới tài khoản Windows đó (IIS Application Pool Identity hoặc dịch vụ Windows).
*/
SET NOCOUNT ON;
GO

IF DATABASE_PRINCIPAL_ID(N'fitgym_ungdung') IS NULL CREATE ROLE fitgym_ungdung;
GRANT SELECT, INSERT, UPDATE, DELETE ON SCHEMA::dbo TO fitgym_ungdung;
GO

IF DATABASE_PRINCIPAL_ID(N'fitgym_baocao') IS NULL CREATE ROLE fitgym_baocao;
IF OBJECT_ID(N'dbo.vw_DoanhThuTheoNgay', N'V') IS NOT NULL GRANT SELECT ON dbo.vw_DoanhThuTheoNgay TO fitgym_baocao;
IF OBJECT_ID(N'dbo.vw_TonKho', N'V') IS NOT NULL GRANT SELECT ON dbo.vw_TonKho TO fitgym_baocao;
IF OBJECT_ID(N'dbo.vw_TinhTrangDangKy', N'V') IS NOT NULL GRANT SELECT ON dbo.vw_TinhTrangDangKy TO fitgym_baocao;
-- Ghi rõ ý định: dù sau này có ai cấp thêm quyền đọc schema, vai trò báo cáo vẫn không đọc được dữ liệu sinh trắc và tài khoản.
DENY SELECT ON dbo.DU_LIEU_KHUON_MAT TO fitgym_baocao;
DENY SELECT ON dbo.AspNetUsers TO fitgym_baocao;
GO
