SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRANSACTION;

-- 1. Ràng buộc CHECK cho 3 cột mới (Carb, Chất xơ, Kali >= 0)
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'CK_THUC_PHAM_ViChat')
BEGIN
    ALTER TABLE THUC_PHAM
    ADD CONSTRAINT CK_THUC_PHAM_ViChat
        CHECK ([CarbGMoi100G] >= 0 AND [ChatXoGMoi100G] >= 0 AND [KaliMgMoi100G] >= 0);
END;

-- 2. Cập nhật Carb (g), Chất xơ (g), Kali (mg) trên 100g phần ăn được cho 50 thực phẩm hiện có
-- Nguồn: Bảng thành phần thực phẩm Việt Nam (Viện Dinh dưỡng Quốc gia 2007) và USDA FoodData Central SR Legacy (2018-04).
UPDATE t
SET t.CarbGMoi100G = v.Carb,
    t.ChatXoGMoi100G = v.Xo,
    t.KaliMgMoi100G = v.Kali
FROM THUC_PHAM t
JOIN (VALUES
    (N'Gạo tẻ máy', 75.90, 0.40, 115.0),
    (N'Gạo lứt', 72.80, 3.50, 223.0),
    (N'Ngô bắp tươi', 39.60, 2.70, 270.0),
    (N'Bánh phở', 32.10, 0.40, 26.0),
    (N'Bún', 25.70, 0.20, 15.0),
    (N'Khoai lang', 28.50, 3.00, 337.0),
    (N'Khoai môn', 25.50, 4.10, 591.0),
    (N'Đậu đen (hạt)', 53.30, 15.50, 1483.0),
    (N'Đậu nành (hạt)', 24.60, 9.30, 1797.0),
    (N'Đậu xanh (hạt)', 53.10, 16.30, 1246.0),
    (N'Lạc hạt', 15.50, 8.50, 705.0),
    (N'Đậu phụ', 0.70, 0.40, 121.0),
    (N'Bầu', 2.90, 1.00, 150.0),
    (N'Bí đao (bí xanh)', 2.40, 0.80, 111.0),
    (N'Cà chua', 4.20, 1.20, 237.0),
    (N'Cà rốt', 8.00, 2.80, 320.0),
    (N'Cải bắp', 5.40, 2.50, 170.0),
    (N'Cải thìa (cải trắng)', 3.10, 1.00, 252.0),
    (N'Cải xanh', 1.90, 2.00, 354.0),
    (N'Dưa chuột', 3.00, 0.50, 147.0),
    (N'Giá đậu xanh', 5.30, 1.80, 149.0),
    (N'Giá đậu tương', 9.60, 1.10, 484.0),
    (N'Rau muống', 2.10, 2.10, 312.0),
    (N'Rau đay', 4.30, 2.50, 439.0),
    (N'Rau mồng tơi', 1.40, 2.10, 510.0),
    (N'Rau ngót', 3.40, 2.50, 457.0),
    (N'Rau khoai lang', 2.80, 2.40, 508.0),
    (N'Su su, quả', 3.70, 1.70, 125.0),
    (N'Trứng gà nguyên quả, sống', 0.72, 0.00, 138.0),
    (N'Ức gà phi lê không da, sống', 0.00, 0.00, 334.0),
    (N'Thịt heo nạc (thăn heo, sống)', 0.00, 0.00, 389.0),
    (N'Thịt bò thăn, sống', 0.00, 0.00, 344.0),
    (N'Đùi gà bỏ da, sống', 0.00, 0.00, 242.0),
    (N'Cá basa phi lê, sống', 0.00, 0.00, 310.0),
    (N'Cá rô phi, sống', 0.00, 0.00, 302.0),
    (N'Cá thu, sống', 0.00, 0.00, 314.0),
    (N'Tôm tươi, sống', 0.20, 0.00, 259.0),
    (N'Trứng vịt nguyên quả, sống', 1.45, 0.00, 222.0),
    (N'Cá hồi phi lê, sống', 0.00, 0.00, 363.0),
    (N'Mực tươi, sống', 3.08, 0.00, 246.0),
    (N'Sữa tươi không đường', 4.80, 0.00, 132.0),
    (N'Sữa chua không đường', 4.66, 0.00, 155.0),
    (N'Chuối', 22.84, 2.60, 358.0),
    (N'Cam', 11.75, 2.40, 181.0),
    (N'Đu đủ', 10.82, 1.70, 182.0),
    (N'Dưa hấu', 7.55, 0.40, 112.0),
    (N'Ổi', 14.32, 5.40, 417.0),
    (N'Táo', 13.81, 2.40, 107.0),
    (N'Xoài', 14.98, 1.60, 168.0),
    (N'Dứa (thơm)', 13.12, 1.40, 109.0)
) v(TenThucPham, Carb, Xo, Kali) ON v.TenThucPham = t.TenThucPham;

-- 3. Bổ sung 8 thực phẩm giàu đạm rẻ, dễ mua, dễ nấu ở Việt Nam
INSERT INTO THUC_PHAM
    (TenThucPham, NhomNOVA, KcalMoi100G, ProteinGMoi100G, CarbGMoi100G, ChatBeoGMoi100G,
     ChatBeoBaoHoaGMoi100G, ChatXoGMoi100G, KaliMgMoi100G, DuongTuDoGMoi100G, MuoiGMoi100G,
     LaThitDo, LaThitCheBien, LaCaNhieuThuyNgan, Nguon)
SELECT s.TenThucPham, s.NhomNOVA, s.Kcal, s.Protein, s.Carb, s.ChatBeo,
       s.ChatBeoBaoHoa, s.Xo, s.Kali, 0.00, 0.00,
       s.LaThitDo, 0, 0, s.Nguon
FROM (VALUES
    (N'Cá nục, sống', 1, 111.00, 20.20, 0.00, 3.30, 0.90, 0.00, 360.0, 0, N'Viện Dinh dưỡng VN 2007 (Cá nục)'),
    (N'Cá lóc, sống', 1, 97.00, 18.20, 0.00, 2.70, 0.70, 0.00, 320.0, 0, N'Viện Dinh dưỡng VN 2007 (Cá quả/cá lóc)'),
    (N'Đậu hũ non', 1, 55.00, 5.30, 2.00, 2.70, 0.40, 0.30, 110.0, 0, N'USDA FDC 172448 (SR Legacy, Tofu soft)'),
    (N'Sữa đậu nành không đường', 1, 33.00, 3.27, 1.67, 1.61, 0.21, 0.40, 118.0, 0, N'USDA FDC 175215 (SR Legacy, Soymilk unsweetened)'),
    (N'Thịt nạc vai heo, sống', 1, 143.00, 20.50, 0.00, 6.20, 2.15, 0.00, 362.0, 1, N'USDA FDC 168260 (SR Legacy, Pork shoulder lean)'),
    (N'Thịt đùi heo nạc, sống', 1, 136.00, 20.90, 0.00, 5.10, 1.75, 0.00, 369.0, 1, N'USDA FDC 167820 (SR Legacy, Pork leg lean)'),
    (N'Trứng cút nguyên quả, sống', 1, 158.00, 13.05, 0.41, 11.09, 3.56, 0.00, 132.0, 0, N'USDA FDC 172191 (SR Legacy, Egg quail)'),
    (N'Gan heo, sống', 1, 134.00, 21.39, 2.47, 3.65, 1.17, 0.00, 273.0, 1, N'USDA FDC 167862 (SR Legacy, Pork liver raw)')
) s(TenThucPham, NhomNOVA, Kcal, Protein, Carb, ChatBeo, ChatBeoBaoHoa, Xo, Kali, LaThitDo, Nguon)
WHERE NOT EXISTS (SELECT 1 FROM THUC_PHAM t WHERE t.TenThucPham = s.TenThucPham);

-- 4. Giá bán lẻ thật ghi nhận ngày 21/12/2026 trên Bách Hóa Xanh
INSERT INTO GIA_THUC_PHAM
    (MaThucPham, MaNoiBan, GiaVnd, KhoiLuongGram, NgayGhiNhan, LaKhuyenMai, LaDuLieuMau, NguonUrl)
SELECT t.MaThucPham, n.MaNoiBan, s.GiaVnd, s.KhoiLuongGram, CAST('2026-12-21' AS date), 0, 0, s.NguonUrl
FROM (VALUES
    (N'Cá nục, sống', N'Bách Hóa Xanh', 55000.00, 500.00, N'https://www.bachhoaxanh.com/ca-hai-san/ca-nuc-lam-sach-tui-500g'),
    (N'Cá lóc, sống', N'Bách Hóa Xanh', 45000.00, 300.00, N'https://www.bachhoaxanh.com/ca-hai-san/ca-loc-lam-sach-vi-300g'),
    (N'Đậu hũ non', N'Bách Hóa Xanh', 13000.00, 280.00, N'https://www.bachhoaxanh.com/dau-hu-tau-hu/dau-hu-non-vi-nguyen-hop-280g'),
    (N'Sữa đậu nành không đường', N'Bách Hóa Xanh', 29000.00, 1080.00, N'https://www.bachhoaxanh.com/sua-tu-hat/loc-6-hop-sua-dau-nanh-khong-duong-fami-180ml'),
    (N'Thịt nạc vai heo, sống', N'Bách Hóa Xanh', 49000.00, 300.00, N'https://www.bachhoaxanh.com/thit-heo/thit-nac-vai-heo-khay-300g'),
    (N'Thịt đùi heo nạc, sống', N'Bách Hóa Xanh', 35700.00, 300.00, N'https://www.bachhoaxanh.com/thit-heo/thit-dui-heo-cp-khay-300g'),
    (N'Trứng cút nguyên quả, sống', N'Bách Hóa Xanh', 25000.00, 300.00, N'https://www.bachhoaxanh.com/trung/trung-cut-hop-30-qua'),
    (N'Gan heo, sống', N'Bách Hóa Xanh', 24000.00, 300.00, N'https://www.bachhoaxanh.com/thit-heo/gan-heo-khay-300g')
) s(TenThucPham, TenNoiBan, GiaVnd, KhoiLuongGram, NguonUrl)
JOIN THUC_PHAM t ON t.TenThucPham = s.TenThucPham
JOIN NOI_BAN n ON n.TenNoiBan = s.TenNoiBan
WHERE NOT EXISTS (
    SELECT 1 FROM GIA_THUC_PHAM g
    WHERE g.MaThucPham = t.MaThucPham AND g.MaNoiBan = n.MaNoiBan AND g.NgayGhiNhan = CAST('2026-12-21' AS date)
);

-- 5. Bổ sung 8 món ăn giàu đạm rẻ, dễ nấu ở Việt Nam
INSERT INTO MON_AN (TenMon, LoaiBua, CachCheBien)
SELECT s.TenMon, s.LoaiBua, s.CachCheBien
FROM (VALUES
    (N'Khoai lang, trứng cút luộc và sữa đậu nành không đường', 'Sang', 'Luoc'),
    (N'Bánh phở, thịt đùi heo luộc và giá đậu xanh', 'Sang', 'Luoc'),
    (N'Cơm gạo tẻ, cá nục hấp cà chua và rau muống', 'Trua', 'Hap'),
    (N'Cơm gạo tẻ, thịt đùi heo luộc, bí xanh và chuối', 'Trua', 'Luoc'),
    (N'Cơm gạo lứt, thịt nạc vai áp chảo và cải xanh', 'Trua', 'ApChao'),
    (N'Cơm gạo tẻ, cá lóc hấp bầu và đu đủ', 'Toi', 'Hap'),
    (N'Cơm gạo lứt, đậu hũ non hấp thịt nạc vai và rau ngót', 'Toi', 'Hap'),
    (N'Cơm gạo tẻ, gan heo xào cải thìa và cam', 'Toi', 'ApChao')
) s(TenMon, LoaiBua, CachCheBien)
WHERE NOT EXISTS (SELECT 1 FROM MON_AN m WHERE m.TenMon = s.TenMon AND m.LoaiBua = s.LoaiBua);

INSERT INTO CONG_THUC_MON (MaMonAn, MaThucPham, SoGram, SoTrung, SoPhanCaNhieuThuyNgan)
SELECT m.MaMonAn, t.MaThucPham, r.SoGram, r.SoTrung, NULL
FROM (VALUES
    (N'Khoai lang, trứng cút luộc và sữa đậu nành không đường', 'Sang', N'Khoai lang', 160.00, NULL),
    (N'Khoai lang, trứng cút luộc và sữa đậu nành không đường', 'Sang', N'Trứng cút nguyên quả, sống', 80.00, NULL),
    (N'Khoai lang, trứng cút luộc và sữa đậu nành không đường', 'Sang', N'Sữa đậu nành không đường', 200.00, NULL),
    (N'Bánh phở, thịt đùi heo luộc và giá đậu xanh', 'Sang', N'Bánh phở', 150.00, NULL),
    (N'Bánh phở, thịt đùi heo luộc và giá đậu xanh', 'Sang', N'Thịt đùi heo nạc, sống', 110.00, NULL),
    (N'Bánh phở, thịt đùi heo luộc và giá đậu xanh', 'Sang', N'Giá đậu xanh', 80.00, NULL),
    (N'Cơm gạo tẻ, cá nục hấp cà chua và rau muống', 'Trua', N'Gạo tẻ máy', 85.00, NULL),
    (N'Cơm gạo tẻ, cá nục hấp cà chua và rau muống', 'Trua', N'Cá nục, sống', 130.00, NULL),
    (N'Cơm gạo tẻ, cá nục hấp cà chua và rau muống', 'Trua', N'Cà chua', 80.00, NULL),
    (N'Cơm gạo tẻ, cá nục hấp cà chua và rau muống', 'Trua', N'Rau muống', 100.00, NULL),
    (N'Cơm gạo tẻ, thịt đùi heo luộc, bí xanh và chuối', 'Trua', N'Gạo tẻ máy', 85.00, NULL),
    (N'Cơm gạo tẻ, thịt đùi heo luộc, bí xanh và chuối', 'Trua', N'Thịt đùi heo nạc, sống', 120.00, NULL),
    (N'Cơm gạo tẻ, thịt đùi heo luộc, bí xanh và chuối', 'Trua', N'Bí đao (bí xanh)', 120.00, NULL),
    (N'Cơm gạo tẻ, thịt đùi heo luộc, bí xanh và chuối', 'Trua', N'Chuối', 100.00, NULL),
    (N'Cơm gạo lứt, thịt nạc vai áp chảo và cải xanh', 'Trua', N'Gạo lứt', 80.00, NULL),
    (N'Cơm gạo lứt, thịt nạc vai áp chảo và cải xanh', 'Trua', N'Thịt nạc vai heo, sống', 120.00, NULL),
    (N'Cơm gạo lứt, thịt nạc vai áp chảo và cải xanh', 'Trua', N'Cải xanh', 100.00, NULL),
    (N'Cơm gạo tẻ, cá lóc hấp bầu và đu đủ', 'Toi', N'Gạo tẻ máy', 75.00, NULL),
    (N'Cơm gạo tẻ, cá lóc hấp bầu và đu đủ', 'Toi', N'Cá lóc, sống', 130.00, NULL),
    (N'Cơm gạo tẻ, cá lóc hấp bầu và đu đủ', 'Toi', N'Bầu', 120.00, NULL),
    (N'Cơm gạo tẻ, cá lóc hấp bầu và đu đủ', 'Toi', N'Đu đủ', 120.00, NULL),
    (N'Cơm gạo lứt, đậu hũ non hấp thịt nạc vai và rau ngót', 'Toi', N'Gạo lứt', 75.00, NULL),
    (N'Cơm gạo lứt, đậu hũ non hấp thịt nạc vai và rau ngót', 'Toi', N'Đậu hũ non', 140.00, NULL),
    (N'Cơm gạo lứt, đậu hũ non hấp thịt nạc vai và rau ngót', 'Toi', N'Thịt nạc vai heo, sống', 90.00, NULL),
    (N'Cơm gạo lứt, đậu hũ non hấp thịt nạc vai và rau ngót', 'Toi', N'Rau ngót', 100.00, NULL),
    (N'Cơm gạo tẻ, gan heo xào cải thìa và cam', 'Toi', N'Gạo tẻ máy', 75.00, NULL),
    (N'Cơm gạo tẻ, gan heo xào cải thìa và cam', 'Toi', N'Gan heo, sống', 110.00, NULL),
    (N'Cơm gạo tẻ, gan heo xào cải thìa và cam', 'Toi', N'Cải thìa (cải trắng)', 100.00, NULL),
    (N'Cơm gạo tẻ, gan heo xào cải thìa và cam', 'Toi', N'Cam', 100.00, NULL)
) r(TenMon, LoaiBua, TenThucPham, SoGram, SoTrung)
JOIN MON_AN m ON m.TenMon = r.TenMon AND m.LoaiBua = r.LoaiBua
JOIN THUC_PHAM t ON t.TenThucPham = r.TenThucPham
WHERE NOT EXISTS (
    SELECT 1 FROM CONG_THUC_MON c WHERE c.MaMonAn = m.MaMonAn AND c.MaThucPham = t.MaThucPham
);

COMMIT TRANSACTION;

SELECT 'THUC_PHAM' AS Bang, COUNT(*) AS SoDong FROM THUC_PHAM
UNION ALL SELECT 'MON_AN', COUNT(*) FROM MON_AN
UNION ALL SELECT 'CONG_THUC_MON', COUNT(*) FROM CONG_THUC_MON;
