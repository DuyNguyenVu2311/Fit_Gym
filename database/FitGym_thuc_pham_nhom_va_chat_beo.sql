-- Phan loai 6 nhom thuc pham (NhomThucPham) cho toan bo THUC_PHAM
-- va bo sung 3 nguon chat beo lanh manh pho bien o Viet Nam (idempotent).
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET XACT_ABORT ON;

BEGIN TRANSACTION;

-- 1. Gan NhomThucPham cho toan bo thuc pham hien co
UPDATE THUC_PHAM SET NhomThucPham = 'ThitCa'
WHERE TenThucPham IN (
    N'Ức gà phi lê không da, sống',
    N'Thịt heo nạc (thăn heo, sống)',
    N'Thịt bò thăn, sống',
    N'Đùi gà bỏ da, sống',
    N'Cá basa phi lê, sống',
    N'Cá rô phi, sống',
    N'Cá thu, sống',
    N'Tôm tươi, sống',
    N'Cá hồi phi lê, sống',
    N'Mực tươi, sống',
    N'Cá nục, sống',
    N'Cá lóc, sống',
    N'Thịt nạc vai heo, sống',
    N'Thịt đùi heo nạc, sống',
    N'Gan heo, sống'
);

UPDATE THUC_PHAM SET NhomThucPham = 'TrungSuaDau'
WHERE TenThucPham IN (
    N'Trứng gà nguyên quả, sống',
    N'Trứng vịt nguyên quả, sống',
    N'Trứng cút nguyên quả, sống',
    N'Sữa tươi không đường',
    N'Sữa chua không đường',
    N'Sữa đậu nành không đường',
    N'Đậu phụ',
    N'Đậu hũ non',
    N'Đậu đen (hạt)',
    N'Đậu nành (hạt)',
    N'Đậu xanh (hạt)'
);

UPDATE THUC_PHAM SET NhomThucPham = 'TinhBot'
WHERE TenThucPham IN (
    N'Gạo tẻ máy',
    N'Gạo lứt',
    N'Ngô bắp tươi',
    N'Bánh phở',
    N'Bún',
    N'Khoai lang',
    N'Khoai môn'
);

UPDATE THUC_PHAM SET NhomThucPham = 'RauCu'
WHERE TenThucPham IN (
    N'Bầu',
    N'Bí đao (bí xanh)',
    N'Cà chua',
    N'Cà rốt',
    N'Cải bắp',
    N'Cải thìa (cải trắng)',
    N'Cải xanh',
    N'Dưa chuột',
    N'Giá đậu tương',
    N'Giá đậu xanh',
    N'Rau đay',
    N'Rau khoai lang',
    N'Rau mồng tơi',
    N'Rau muống',
    N'Rau ngót',
    N'Su su, quả'
);

UPDATE THUC_PHAM SET NhomThucPham = 'TraiCay'
WHERE TenThucPham IN (
    N'Chuối',
    N'Cam',
    N'Đu đủ',
    N'Dưa hấu',
    N'Ổi',
    N'Táo',
    N'Xoài',
    N'Dứa (thơm)'
);

UPDATE THUC_PHAM SET NhomThucPham = 'ChatBeoHat'
WHERE TenThucPham IN (
    N'Lạc hạt',
    N'Quả bơ',
    N'Dầu đậu nành',
    N'Hạt điều rang'
);

-- 2. Bo sung 3 nguon chat beo lanh manh pho bien o Viet Nam (USDA FoodData Central SR Legacy)
INSERT INTO THUC_PHAM (
    TenThucPham, NhomThucPham, NhomNOVA,
    KcalMoi100G, ProteinGMoi100G, CarbGMoi100G, ChatBeoGMoi100G, ChatBeoBaoHoaGMoi100G,
    ChatXoGMoi100G, KaliMgMoi100G, DuongTuDoGMoi100G, MuoiGMoi100G,
    LaThitDo, LaThitCheBien, LaCaNhieuThuyNgan, Nguon
)
SELECT v.TenThucPham, 'ChatBeoHat', v.NhomNOVA,
       v.Kcal, v.Protein, v.Carb, v.Fat, v.SatFat,
       v.Fiber, v.Kali, 0, v.Muoi,
       0, 0, 0, N'USDA FoodData Central SR Legacy'
FROM (VALUES
    (N'Quả bơ', 1, 160.00, 2.00, 8.53, 14.66, 2.13, 6.70, 485.00, 0.02),
    (N'Dầu đậu nành', 2, 884.00, 0.00, 0.00, 100.00, 15.65, 0.00, 0.00, 0.00),
    (N'Hạt điều rang', 1, 574.00, 15.31, 32.69, 46.35, 9.16, 3.00, 565.00, 0.04)
) v(TenThucPham, NhomNOVA, Kcal, Protein, Carb, Fat, SatFat, Fiber, Kali, Muoi)
WHERE NOT EXISTS (SELECT 1 FROM THUC_PHAM t WHERE t.TenThucPham = v.TenThucPham);

-- 3. Bo sung gia ban le Bach Hoa Xanh (2026-12-21, URL da kiem HTTP 200)
DECLARE @MaNoiBanBHX INT = (SELECT TOP 1 MaNoiBan FROM NOI_BAN WHERE TenNoiBan LIKE N'%Bách Hóa Xanh%' OR TenNoiBan LIKE N'%Bach Hoa Xanh%');
IF @MaNoiBanBHX IS NULL
BEGIN
    INSERT INTO NOI_BAN (TenNoiBan, LoaiNoiBan, KhuVuc) VALUES (N'Bách Hóa Xanh', 'BachHoa', N'TP.HCM');
    SET @MaNoiBanBHX = SCOPE_IDENTITY();
END

INSERT INTO GIA_THUC_PHAM (MaThucPham, MaNoiBan, GiaVnd, KhoiLuongGram, NgayGhiNhan, LaKhuyenMai, LaDuLieuMau, NguonUrl)
SELECT t.MaThucPham, @MaNoiBanBHX, p.GiaVnd, p.KhoiLuongGram, '2026-12-21', 0, 0, p.NguonUrl
FROM (VALUES
    (N'Quả bơ', 42000.00, 1000.00, N'https://www.bachhoaxanh.com/trai-cay-tuoi-ngon/bo-sap'),
    (N'Dầu đậu nành', 55000.00, 920.00, N'https://www.bachhoaxanh.com/dau-an/dau-dau-nanh'),
    (N'Hạt điều rang', 59000.00, 160.00, N'https://www.bachhoaxanh.com/cac-loai-hat-kho/hat-dieu')
) p(TenThucPham, GiaVnd, KhoiLuongGram, NguonUrl)
JOIN THUC_PHAM t ON t.TenThucPham = p.TenThucPham
WHERE NOT EXISTS (
    SELECT 1 FROM GIA_THUC_PHAM g
    WHERE g.MaThucPham = t.MaThucPham AND g.MaNoiBan = @MaNoiBanBHX AND g.NgayGhiNhan = '2026-12-21'
);

COMMIT TRANSACTION;

SELECT NhomThucPham, COUNT(*) AS SoLuong
FROM THUC_PHAM
GROUP BY NhomThucPham
ORDER BY SoLuong DESC;
