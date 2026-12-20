-- Vòng 20: kiểm truy vết ca. Kết quả mong đợi: hai dòng đầu bằng 0, không có dòng thieu_view.
SET NOCOUNT ON;
SELECT 'thao_tac_trong_gio_ca_khong_co_lich' AS kiem, COUNT(*) AS so FROM dbo.vw_TruyVetCa WHERE KhongCoLich = 1
UNION ALL
SELECT 'ca_lech_tien_khong_ra_nguoi_truc', COUNT(*) FROM dbo.CA_LAM cl
WHERE cl.ChenhLech <> 0 AND NOT EXISTS (
  SELECT 1 FROM dbo.LICH_PHAN_CA l
  WHERE l.Ngay = CAST(DATEADD(second, -1, DATEADD(hour, 7, cl.DenLuc)) AS date)
    AND l.Ca = CASE WHEN DATEPART(hour, DATEADD(second, -1, DATEADD(hour, 7, cl.DenLuc))) BETWEEN 6 AND 13 THEN 'Sang' ELSE 'Chieu' END);
IF OBJECT_ID('dbo.vw_ChenhLechCa') IS NULL SELECT 'thieu_view_vw_ChenhLechCa' AS kiem;
