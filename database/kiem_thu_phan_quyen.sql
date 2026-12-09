/*
  Kiểm thử database/phan_quyen.sql. Chạy SAU phan_quyen.sql và FitGym_views.sql, trên CSDL kiểm thử.
  Tạo 2 user không có login, thử từng thao tác bằng EXECUTE AS USER, in PASS/FAIL, rồi xóa 2 user.
  Mọi lệnh ghi dữ liệu nằm trong giao dịch và bị rollback.
*/
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
GO
IF DATABASE_PRINCIPAL_ID(N'kt_ungdung') IS NOT NULL DROP USER kt_ungdung;
IF DATABASE_PRINCIPAL_ID(N'kt_baocao') IS NOT NULL DROP USER kt_baocao;
CREATE USER kt_ungdung WITHOUT LOGIN;
CREATE USER kt_baocao WITHOUT LOGIN;
ALTER ROLE fitgym_ungdung ADD MEMBER kt_ungdung;
ALTER ROLE fitgym_baocao ADD MEMBER kt_baocao;
GO

CREATE TABLE #kq (Ma nvarchar(10), MoTa nvarchar(200), MongDoi nvarchar(10), ThucTe nvarchar(10));
GO

-- Vai trò ứng dụng
EXECUTE AS USER = N'kt_ungdung';
BEGIN TRY DECLARE @n int = (SELECT COUNT(*) FROM dbo.HOI_VIEN); INSERT #kq VALUES (N'PQ01', N'ứng dụng đọc HOI_VIEN', N'được', N'được'); END TRY
BEGIN CATCH INSERT #kq VALUES (N'PQ01', N'ứng dụng đọc HOI_VIEN', N'được', N'bị chặn'); END CATCH;
BEGIN TRY
  BEGIN TRAN; UPDATE dbo.GOI_TAP SET TenGoi = TenGoi WHERE 1 = 0; DELETE FROM dbo.DU_LIEU_KHUON_MAT WHERE 1 = 0; ROLLBACK;
  INSERT #kq VALUES (N'PQ02', N'ứng dụng ghi/xóa dữ liệu (rollback)', N'được', N'được');
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; INSERT #kq VALUES (N'PQ02', N'ứng dụng ghi/xóa dữ liệu (rollback)', N'được', N'bị chặn'); END CATCH;
BEGIN TRY
  BEGIN TRAN; DECLARE @r int; EXEC @r = sp_getapplock @Resource = 'FitGym.Stock', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 1000; ROLLBACK;
  INSERT #kq VALUES (N'PQ03', N'ứng dụng gọi sp_getapplock', N'được', CASE WHEN @r >= 0 THEN N'được' ELSE N'bị chặn' END);
END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; INSERT #kq VALUES (N'PQ03', N'ứng dụng gọi sp_getapplock', N'được', N'bị chặn'); END CATCH;
BEGIN TRY EXEC (N'CREATE TABLE dbo.KT_PHAN_QUYEN (Id int)'); INSERT #kq VALUES (N'PQ04', N'ứng dụng tạo bảng', N'bị chặn', N'được'); END TRY
BEGIN CATCH INSERT #kq VALUES (N'PQ04', N'ứng dụng tạo bảng', N'bị chặn', N'bị chặn'); END CATCH;
BEGIN TRY EXEC (N'ALTER TABLE dbo.GOI_TAP ADD KtCot int NULL'); INSERT #kq VALUES (N'PQ05', N'ứng dụng sửa cấu trúc bảng', N'bị chặn', N'được'); END TRY
BEGIN CATCH INSERT #kq VALUES (N'PQ05', N'ứng dụng sửa cấu trúc bảng', N'bị chặn', N'bị chặn'); END CATCH;
BEGIN TRY EXEC (N'DROP TABLE dbo.KHUYEN_MAI'); INSERT #kq VALUES (N'PQ06', N'ứng dụng xóa bảng', N'bị chặn', N'được'); END TRY
BEGIN CATCH INSERT #kq VALUES (N'PQ06', N'ứng dụng xóa bảng', N'bị chặn', N'bị chặn'); END CATCH;
REVERT;
GO

-- Vai trò báo cáo
EXECUTE AS USER = N'kt_baocao';
BEGIN TRY DECLARE @n int = (SELECT COUNT(*) FROM dbo.vw_DoanhThuTheoNgay) + (SELECT COUNT(*) FROM dbo.vw_TonKho) + (SELECT COUNT(*) FROM dbo.vw_TinhTrangDangKy);
  INSERT #kq VALUES (N'PQ07', N'báo cáo đọc 3 view', N'được', N'được'); END TRY
BEGIN CATCH INSERT #kq VALUES (N'PQ07', N'báo cáo đọc 3 view', N'được', N'bị chặn'); END CATCH;
BEGIN TRY SET @n = (SELECT COUNT(*) FROM dbo.DU_LIEU_KHUON_MAT); INSERT #kq VALUES (N'PQ08', N'báo cáo đọc DU_LIEU_KHUON_MAT', N'bị chặn', N'được'); END TRY
BEGIN CATCH INSERT #kq VALUES (N'PQ08', N'báo cáo đọc DU_LIEU_KHUON_MAT', N'bị chặn', N'bị chặn'); END CATCH;
BEGIN TRY SET @n = (SELECT COUNT(*) FROM dbo.AspNetUsers); INSERT #kq VALUES (N'PQ09', N'báo cáo đọc AspNetUsers', N'bị chặn', N'được'); END TRY
BEGIN CATCH INSERT #kq VALUES (N'PQ09', N'báo cáo đọc AspNetUsers', N'bị chặn', N'bị chặn'); END CATCH;
BEGIN TRY SET @n = (SELECT COUNT(*) FROM dbo.HOI_VIEN); INSERT #kq VALUES (N'PQ10', N'báo cáo đọc bảng HOI_VIEN', N'bị chặn', N'được'); END TRY
BEGIN CATCH INSERT #kq VALUES (N'PQ10', N'báo cáo đọc bảng HOI_VIEN', N'bị chặn', N'bị chặn'); END CATCH;
BEGIN TRY BEGIN TRAN; UPDATE dbo.GOI_TAP SET TenGoi = TenGoi WHERE 1 = 0; ROLLBACK; INSERT #kq VALUES (N'PQ11', N'báo cáo sửa GOI_TAP', N'bị chặn', N'được'); END TRY
BEGIN CATCH IF @@TRANCOUNT > 0 ROLLBACK; INSERT #kq VALUES (N'PQ11', N'báo cáo sửa GOI_TAP', N'bị chặn', N'bị chặn'); END CATCH;
REVERT;
GO

SELECT Ma, MoTa, MongDoi, ThucTe, CASE WHEN MongDoi = ThucTe THEN N'PASS' ELSE N'FAIL' END AS KetQua FROM #kq ORDER BY Ma;
SELECT SUM(CASE WHEN MongDoi = ThucTe THEN 1 ELSE 0 END) AS Dat, COUNT(*) AS Tong FROM #kq;
DROP TABLE #kq;
DROP USER kt_ungdung;
DROP USER kt_baocao;
GO
