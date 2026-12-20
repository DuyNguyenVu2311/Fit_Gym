SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRANSACTION;

INSERT INTO NOI_BAN (TenNoiBan, LoaiNoiBan, KhuVuc)
SELECT s.TenNoiBan, s.LoaiNoiBan, s.KhuVuc
FROM (VALUES
    (N'Bách Hóa Xanh', 'BachHoa', CAST(NULL AS nvarchar(100))),
    (N'WinMart', 'SieuThi', CAST(NULL AS nvarchar(100))),
    (N'Co.op Online', 'SieuThi', CAST(NULL AS nvarchar(100))),
    (N'Emart', 'SieuThi', CAST(NULL AS nvarchar(100))),
    (N'Kingfoodmart', 'SieuThi', CAST(NULL AS nvarchar(100))),
    (N'Chợ dân sinh TP.HCM', 'Cho', N'TP.HCM')
) s(TenNoiBan, LoaiNoiBan, KhuVuc)
WHERE NOT EXISTS (SELECT 1 FROM NOI_BAN n WHERE n.TenNoiBan = s.TenNoiBan);

INSERT INTO NGUONG_AN_TOAN (MaNguong, GiaTri, DonVi, MucCanhBao, DieuKienApDung, Nguon)
SELECT s.MaNguong, s.GiaTri, s.DonVi, s.MucCanhBao, s.DieuKienApDung, s.Nguon
FROM (VALUES
    ('EGGS_REMINDER', 1.0, N'egg/day', 'Reminder', 'Daily', N'AHA 2019'),
    ('EGGS_RED', 3.0, N'egg/day', 'Red', 'Daily', N'Quy ước đồ án, canh_bao_an_toan.md EGG_2'),
    ('EGGS_CONDITION_RED', 2.0, N'egg/day', 'Red', 'DailyCondition', N'Quy ước đồ án, canh_bao_an_toan.md EGG_3'),
    ('PROTEIN_RED', 3.0, N'g/kg', 'Red', 'ProteinPerKg', N'Quy ước đồ án, canh_bao_an_toan.md PRO_2'),
    ('KIDNEY_PROTEIN_RED', 1.3, N'g/kg', 'Red', 'KidneyProteinPerKg', N'KDIGO 2024'),
    ('SALT_RED', 5.0, N'g/day', 'Red', 'Daily', N'WHO'),
    ('SUGAR_RED', 10.0, N'% energy', 'Red', 'SugarPercentEnergy', N'WHO'),
    ('SAT_FAT_RED', 10.0, N'% energy', 'Red', 'SatFatPercentEnergy', N'WHO'),
    ('RED_MEAT_RED', 500.0, N'g/week', 'Reminder', 'WeeklyRedMeat', N'WCRF'),
    ('PROCESSED_MEAT', 0.0, N'g', 'Reminder', 'ProcessedMeat', N'WHO/IARC, WCRF'),
    ('MERCURY_FISH', 0.0, N'servings', 'Reminder', 'MercuryFish', N'FDA/EPA')
) s(MaNguong, GiaTri, DonVi, MucCanhBao, DieuKienApDung, Nguon)
WHERE NOT EXISTS (SELECT 1 FROM NGUONG_AN_TOAN n WHERE n.MaNguong = s.MaNguong);

-- Chưa nạp THUC_PHAM, GIA_THUC_PHAM, MON_AN hoặc CONG_THUC_MON: ghi chú hiện không có mã dòng NIN/USDA và thành phần dinh dưỡng để xác thực.

COMMIT TRANSACTION;
