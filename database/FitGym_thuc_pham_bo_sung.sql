SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRANSACTION;

-- Các giá trị dinh dưỡng là trên 100 g phần ăn được theo USDA FoodData Central SR Legacy (bản phát hành 2018-04).
-- DuongTuDoGMoi100G = 0 cho toàn bộ dòng: USDA SR Legacy ghi tổng đường, không tách cột đường tự do (free sugars).
-- MuoiGMoi100G = 0 cho toàn bộ dòng: USDA SR Legacy ghi natri, không ghi muối; không quy đổi natri thành muối.
-- Chạy sau database/FitGym_dinh_duong.sql và database/FitGym_thuc_pham.sql.
-- Không đưa thịt chế biến (xúc xích, chả, đồ hộp) vào danh mục.

INSERT INTO THUC_PHAM
    (TenThucPham, NhomNOVA, KcalMoi100G, ProteinGMoi100G, ChatBeoGMoi100G,
     ChatBeoBaoHoaGMoi100G, DuongTuDoGMoi100G, MuoiGMoi100G,
     LaThitDo, LaThitCheBien, LaCaNhieuThuyNgan, Nguon)
SELECT s.TenThucPham, s.NhomNOVA, s.Kcal, s.Protein, s.ChatBeo, s.ChatBeoBaoHoa,
       s.DuongTuDo, s.Muoi, s.LaThitDo, s.LaThitCheBien, s.LaCaNhieuThuyNgan, s.Nguon
FROM (VALUES
    -- Đạm động vật (10 dòng)
    (N'Thịt heo nạc (thăn heo, sống)', 1, 109.00, 21.00, 2.17, 0.70, 0.00, 0.00, 1, 0, 0, N'USDA FDC 168249 (SR Legacy, NDB 10060)'),
    (N'Thịt bò thăn, sống', 1, 139.00, 21.90, 5.74, 1.96, 0.00, 0.00, 1, 0, 0, N'USDA FDC 171767 (SR Legacy, NDB 23372)'),
    (N'Đùi gà bỏ da, sống', 1, 121.00, 19.70, 4.12, 1.10, 0.00, 0.00, 0, 0, 0, N'USDA FDC 173627 (SR Legacy, NDB 05096)'),
    (N'Cá basa phi lê, sống', 1, 119.00, 15.20, 5.94, 1.31, 0.00, 0.00, 0, 0, 0, N'USDA FDC 175165 (SR Legacy, NDB 15234)'),
    (N'Cá rô phi, sống', 1, 96.00, 20.10, 1.70, 0.59, 0.00, 0.00, 0, 0, 0, N'USDA FDC 175176 (SR Legacy, NDB 15261)'),
    (N'Cá thu, sống', 1, 105.00, 20.30, 2.00, 0.36, 0.00, 0.00, 0, 0, 1, N'USDA FDC 175122 (SR Legacy, NDB 15049)'),
    (N'Tôm tươi, sống', 1, 85.00, 20.10, 0.51, 0.10, 0.00, 0.00, 0, 0, 0, N'USDA FDC 175179 (SR Legacy, NDB 15270)'),
    (N'Trứng vịt nguyên quả, sống', 1, 185.00, 12.80, 13.80, 3.68, 0.00, 0.00, 0, 0, 0, N'USDA FDC 172189 (SR Legacy, NDB 01138)'),
    (N'Cá hồi phi lê, sống', 1, 208.00, 20.40, 13.40, 3.05, 0.00, 0.00, 0, 0, 0, N'USDA FDC 175167 (SR Legacy, NDB 15236)'),
    (N'Mực tươi, sống', 1, 92.00, 15.60, 1.38, 0.36, 0.00, 0.00, 0, 0, 0, N'USDA FDC 174223 (SR Legacy, NDB 15175)'),
    -- Sữa (2 dòng)
    (N'Sữa tươi không đường', 1, 61.00, 3.15, 3.25, 1.86, 0.00, 0.00, 0, 0, 0, N'USDA FDC 171265 (SR Legacy, NDB 01077)'),
    (N'Sữa chua không đường', 1, 61.00, 3.47, 3.25, 2.10, 0.00, 0.00, 0, 0, 0, N'USDA FDC 171284 (SR Legacy, NDB 01116)'),
    -- Trái cây (8 dòng)
    (N'Chuối', 1, 89.00, 1.09, 0.33, 0.11, 0.00, 0.00, 0, 0, 0, N'USDA FDC 173944 (SR Legacy, NDB 09040)'),
    (N'Cam', 1, 47.00, 0.94, 0.12, 0.02, 0.00, 0.00, 0, 0, 0, N'USDA FDC 169097 (SR Legacy, NDB 09200)'),
    (N'Đu đủ', 1, 43.00, 0.47, 0.26, 0.08, 0.00, 0.00, 0, 0, 0, N'USDA FDC 169926 (SR Legacy, NDB 09226)'),
    (N'Dưa hấu', 1, 30.00, 0.61, 0.15, 0.02, 0.00, 0.00, 0, 0, 0, N'USDA FDC 167765 (SR Legacy, NDB 09326)'),
    (N'Ổi', 1, 68.00, 2.55, 0.95, 0.27, 0.00, 0.00, 0, 0, 0, N'USDA FDC 173044 (SR Legacy, NDB 09139)'),
    (N'Táo', 1, 52.00, 0.26, 0.17, 0.03, 0.00, 0.00, 0, 0, 0, N'USDA FDC 171688 (SR Legacy, NDB 09003)'),
    (N'Xoài', 1, 60.00, 0.82, 0.38, 0.09, 0.00, 0.00, 0, 0, 0, N'USDA FDC 169910 (SR Legacy, NDB 09176)'),
    (N'Dứa (thơm)', 1, 50.00, 0.54, 0.12, 0.01, 0.00, 0.00, 0, 0, 0, N'USDA FDC 169124 (SR Legacy, NDB 09266)')
) s(TenThucPham, NhomNOVA, Kcal, Protein, ChatBeo, ChatBeoBaoHoa, DuongTuDo, Muoi,
    LaThitDo, LaThitCheBien, LaCaNhieuThuyNgan, Nguon)
WHERE NOT EXISTS (
    SELECT 1 FROM THUC_PHAM t WHERE t.TenThucPham = s.TenThucPham
);

-- Giá đọc trực tiếp từ trang sản phẩm thật trên bachhoaxanh.com (MaNoiBan = 1) và winmart.vn (MaNoiBan = 2) ngày 20/12/2026.
-- Chỉ thêm dòng mới, không UPDATE hay DELETE dòng giá cũ.
-- Ghi chú quy cách: Trứng vịt hộp 10 quả ghi "từ 600g-700g" lấy mốc dưới 600 g; Thơm trái trung ghi "từ 800g trở lên" lấy 800 g;
-- Bắp mỹ combo 3 trái ghi "trái từ 300g trở lên" lấy 900 g; Sữa tươi túi 220 ml quy ước 220 g.
INSERT INTO GIA_THUC_PHAM
    (MaThucPham, MaNoiBan, GiaVnd, KhoiLuongGram, NgayGhiNhan,
     LaKhuyenMai, LaDuLieuMau, NguonUrl)
SELECT t.MaThucPham, n.MaNoiBan, s.GiaVnd, s.KhoiLuongGram, s.NgayGhiNhan,
       s.LaKhuyenMai, 0, s.NguonUrl
FROM (VALUES
    -- 20 thực phẩm mới
    (N'Thịt heo nạc (thăn heo, sống)', N'WinMart', 73436.00, 440.00, CAST('2026-12-20' AS date), 0,
     N'https://winmart.vn/products/meat-deli-nac-than-heo--s10617958'),
    (N'Thịt bò thăn, sống', N'WinMart', 199500.00, 500.00, CAST('2026-12-20' AS date), 0,
     N'https://winmart.vn/products/than-bo--s10053675'),
    (N'Đùi gà bỏ da, sống', N'Bách Hóa Xanh', 34541.00, 400.00, CAST('2026-12-20' AS date), 1,
     N'https://www.bachhoaxanh.com/thit-ga/ma-dui-ga-cat-san-1kg'),
    (N'Cá basa phi lê, sống', N'Bách Hóa Xanh', 33750.00, 250.00, CAST('2026-12-20' AS date), 0,
     N'https://www.bachhoaxanh.com/ca-tom-muc-ech/ca-basa-phi-le-1kg'),
    (N'Cá rô phi, sống', N'WinMart', 99000.00, 1000.00, CAST('2026-12-20' AS date), 0,
     N'https://winmart.vn/products/ca-ro-phi-lam-sach--s10053559'),
    (N'Cá thu, sống', N'Bách Hóa Xanh', 80000.00, 300.00, CAST('2026-12-20' AS date), 0,
     N'https://www.bachhoaxanh.com/ca-hai-san-dong-lanh/ca-thu-cat-khoanh-dong-lanh-tuan-nguyen-goi-300g'),
    (N'Tôm tươi, sống', N'Bách Hóa Xanh', 97000.00, 250.00, CAST('2026-12-20' AS date), 0,
     N'https://www.bachhoaxanh.com/ca-hai-san-dong-lanh/tom-the-pd-size-41-50-ao-ao-goi-250g'),
    (N'Trứng vịt nguyên quả, sống', N'Bách Hóa Xanh', 38000.00, 600.00, CAST('2026-12-20' AS date), 0,
     N'https://www.bachhoaxanh.com/trung/trung-vit-hop-10-qua'),
    (N'Cá hồi phi lê, sống', N'Bách Hóa Xanh', 139000.00, 200.00, CAST('2026-12-20' AS date), 0,
     N'https://www.bachhoaxanh.com/ca-hai-san-dong-lanh/ca-hoi-phi-le-sg-food-khay-200g'),
    (N'Mực tươi, sống', N'Bách Hóa Xanh', 109000.00, 300.00, CAST('2026-12-20' AS date), 0,
     N'https://www.bachhoaxanh.com/ca-hai-san-dong-lanh/muc-ong-nguyen-con-dong-lanh-ao-ao-goi-300g'),
    (N'Sữa tươi không đường', N'WinMart', 8200.00, 220.00, CAST('2026-12-20' AS date), 0,
     N'https://winmart.vn/products/vinamilk-sdd-khong-duong-f220ml--s10005402'),
    (N'Sữa chua không đường', N'Bách Hóa Xanh', 27000.00, 400.00, CAST('2026-12-20' AS date), 0,
     N'https://www.bachhoaxanh.com/sua-chua-an/loc-4-hu-sua-chua-khong-duong-vinamilk-len-men-tu-nhien-100g'),
    (N'Chuối', N'WinMart', 46900.00, 1000.00, CAST('2026-12-20' AS date), 0,
     N'https://winmart.vn/products/chuoi-dole--s10054875'),
    (N'Cam', N'Bách Hóa Xanh', 8250.00, 500.00, CAST('2026-12-20' AS date), 0,
     N'https://www.bachhoaxanh.com/trai-cay-tuoi-ngon/cam-sanh'),
    (N'Đu đủ', N'WinMart', 52500.00, 1500.00, CAST('2026-12-20' AS date), 0,
     N'https://winmart.vn/products/du-du-ruot-do--s10054816'),
    (N'Dưa hấu', N'WinMart', 49900.00, 1000.00, CAST('2026-12-20' AS date), 0,
     N'https://winmart.vn/products/dua-hau-tao--s10266634'),
    (N'Ổi', N'Bách Hóa Xanh', 14280.00, 1000.00, CAST('2026-12-20' AS date), 1,
     N'https://www.bachhoaxanh.com/trai-cay-tuoi-ngon/oi-dai-loan-hop-1-kg'),
    (N'Táo', N'WinMart', 139000.00, 1000.00, CAST('2026-12-20' AS date), 0,
     N'https://winmart.vn/products/tao-do-my--s10225636'),
    (N'Xoài', N'Bách Hóa Xanh', 33740.00, 700.00, CAST('2026-12-20' AS date), 0,
     N'https://www.bachhoaxanh.com/trai-cay-tuoi-ngon/xoai-cat-chu-1kg'),
    (N'Dứa (thơm)', N'Bách Hóa Xanh', 19000.00, 800.00, CAST('2026-12-20' AS date), 0,
     N'https://www.bachhoaxanh.com/cu/thom-trai-trung-trai-tu-700g-duoi-1kg'),
    -- Bổ sung giá cho thực phẩm cũ chưa có giá (2/5 tìm được trang sản phẩm thật; 3 món còn lại ghi trong REPORT)
    (N'Ngô bắp tươi', N'Bách Hóa Xanh', 28600.00, 900.00, CAST('2026-12-20' AS date), 0,
     N'https://www.bachhoaxanh.com/cu/bap-my-trai-tu-300g-tro-len-3-trai'),
    (N'Khoai môn', N'WinMart', 34900.00, 1000.00, CAST('2026-12-20' AS date), 0,
     N'https://winmart.vn/products/khoai-mon--s10053945'),
    -- Bổ sung giá trang sản phẩm cho 3 dòng rau trước đây trỏ trang danh mục /rau-sach
    (N'Rau muống', N'Bách Hóa Xanh', 5000.00, 400.00, CAST('2026-12-20' AS date), 1,
     N'https://www.bachhoaxanh.com/rau-sach/rau-muong-nuoc-400gr'),
    (N'Rau khoai lang', N'Bách Hóa Xanh', 5000.00, 400.00, CAST('2026-12-20' AS date), 1,
     N'https://www.bachhoaxanh.com/rau-sach/rau-lang-400gr'),
    (N'Rau mồng tơi', N'Bách Hóa Xanh', 5000.00, 400.00, CAST('2026-12-20' AS date), 1,
     N'https://www.bachhoaxanh.com/rau-sach/rau-mong-toi-500-g')
) s(TenThucPham, TenNoiBan, GiaVnd, KhoiLuongGram, NgayGhiNhan, LaKhuyenMai, NguonUrl)
JOIN THUC_PHAM t ON t.TenThucPham = s.TenThucPham
JOIN NOI_BAN n ON n.TenNoiBan = s.TenNoiBan
WHERE NOT EXISTS (
    SELECT 1 FROM GIA_THUC_PHAM g
    WHERE g.MaThucPham = t.MaThucPham
      AND g.MaNoiBan = n.MaNoiBan
      AND g.NgayGhiNhan = s.NgayGhiNhan
);

-- Công thức là quy ước đồ án; gram là khối lượng phần ăn được trước nấu.
-- LoaiBua: Sang, Trua, Toi; CachCheBien: Luoc, Hap, ApChao, Canh, NoiChienKhongDau, Song.
-- Mỗi bữa có ít nhất 1 món kèm trái cây hoặc sữa.
INSERT INTO MON_AN (TenMon, LoaiBua, CachCheBien)
SELECT s.TenMon, s.LoaiBua, s.CachCheBien
FROM (VALUES
    (N'Sữa chua không đường, chuối và lạc hạt', 'Sang', 'Song'),
    (N'Phở bò thăn và giá đậu xanh', 'Sang', 'Canh'),
    (N'Khoai lang, trứng vịt luộc và sữa tươi không đường', 'Sang', 'Luoc'),
    (N'Cơm gạo lứt, đùi gà áp chảo và cam', 'Sang', 'ApChao'),
    (N'Cơm gạo tẻ, cá basa hấp và cải xanh', 'Trua', 'Hap'),
    (N'Cơm gạo tẻ, thịt heo nạc luộc, bí xanh và ổi', 'Trua', 'Luoc'),
    (N'Cơm gạo lứt, tôm áp chảo, cải thìa và dưa hấu', 'Trua', 'ApChao'),
    (N'Cơm gạo tẻ, cá thu áp chảo, cà chua và dứa', 'Trua', 'ApChao'),
    (N'Cơm gạo tẻ, cá rô phi hấp, rau muống và đu đủ', 'Toi', 'Hap'),
    (N'Khoai lang, cá hồi nồi chiên không dầu, dưa chuột và táo', 'Toi', 'NoiChienKhongDau'),
    (N'Cơm gạo lứt, mực hấp, cải bắp và xoài', 'Toi', 'Hap'),
    (N'Cơm gạo tẻ, thịt bò thăn áp chảo, mồng tơi và sữa chua không đường', 'Toi', 'ApChao')
) s(TenMon, LoaiBua, CachCheBien)
WHERE NOT EXISTS (
    SELECT 1 FROM MON_AN m WHERE m.TenMon = s.TenMon AND m.LoaiBua = s.LoaiBua
);

INSERT INTO CONG_THUC_MON (MaMonAn, MaThucPham, SoGram, SoTrung, SoPhanCaNhieuThuyNgan)
SELECT m.MaMonAn, t.MaThucPham, r.SoGram, r.SoTrung, r.SoPhanCaNhieuThuyNgan
FROM (VALUES
    -- Sáng
    (N'Sữa chua không đường, chuối và lạc hạt', 'Sang', N'Sữa chua không đường', 200.00, CAST(NULL AS decimal(18,2)), CAST(NULL AS decimal(18,2))),
    (N'Sữa chua không đường, chuối và lạc hạt', 'Sang', N'Chuối', 120.00, NULL, NULL),
    (N'Sữa chua không đường, chuối và lạc hạt', 'Sang', N'Lạc hạt', 15.00, NULL, NULL),
    (N'Phở bò thăn và giá đậu xanh', 'Sang', N'Bánh phở', 160.00, NULL, NULL),
    (N'Phở bò thăn và giá đậu xanh', 'Sang', N'Thịt bò thăn, sống', 100.00, NULL, NULL),
    (N'Phở bò thăn và giá đậu xanh', 'Sang', N'Giá đậu xanh', 60.00, NULL, NULL),
    (N'Khoai lang, trứng vịt luộc và sữa tươi không đường', 'Sang', N'Khoai lang', 150.00, NULL, NULL),
    (N'Khoai lang, trứng vịt luộc và sữa tươi không đường', 'Sang', N'Trứng vịt nguyên quả, sống', 70.00, 1.00, NULL),
    (N'Khoai lang, trứng vịt luộc và sữa tươi không đường', 'Sang', N'Sữa tươi không đường', 220.00, NULL, NULL),
    (N'Cơm gạo lứt, đùi gà áp chảo và cam', 'Sang', N'Gạo lứt', 65.00, NULL, NULL),
    (N'Cơm gạo lứt, đùi gà áp chảo và cam', 'Sang', N'Đùi gà bỏ da, sống', 110.00, NULL, NULL),
    (N'Cơm gạo lứt, đùi gà áp chảo và cam', 'Sang', N'Cam', 150.00, NULL, NULL),
    -- Trưa
    (N'Cơm gạo tẻ, cá basa hấp và cải xanh', 'Trua', N'Gạo tẻ máy', 80.00, NULL, NULL),
    (N'Cơm gạo tẻ, cá basa hấp và cải xanh', 'Trua', N'Cá basa phi lê, sống', 130.00, NULL, NULL),
    (N'Cơm gạo tẻ, cá basa hấp và cải xanh', 'Trua', N'Cải xanh', 100.00, NULL, NULL),
    (N'Cơm gạo tẻ, thịt heo nạc luộc, bí xanh và ổi', 'Trua', N'Gạo tẻ máy', 80.00, NULL, NULL),
    (N'Cơm gạo tẻ, thịt heo nạc luộc, bí xanh và ổi', 'Trua', N'Thịt heo nạc (thăn heo, sống)', 120.00, NULL, NULL),
    (N'Cơm gạo tẻ, thịt heo nạc luộc, bí xanh và ổi', 'Trua', N'Bí đao (bí xanh)', 120.00, NULL, NULL),
    (N'Cơm gạo tẻ, thịt heo nạc luộc, bí xanh và ổi', 'Trua', N'Ổi', 100.00, NULL, NULL),
    (N'Cơm gạo lứt, tôm áp chảo, cải thìa và dưa hấu', 'Trua', N'Gạo lứt', 75.00, NULL, NULL),
    (N'Cơm gạo lứt, tôm áp chảo, cải thìa và dưa hấu', 'Trua', N'Tôm tươi, sống', 120.00, NULL, NULL),
    (N'Cơm gạo lứt, tôm áp chảo, cải thìa và dưa hấu', 'Trua', N'Cải thìa (cải trắng)', 100.00, NULL, NULL),
    (N'Cơm gạo lứt, tôm áp chảo, cải thìa và dưa hấu', 'Trua', N'Dưa hấu', 150.00, NULL, NULL),
    (N'Cơm gạo tẻ, cá thu áp chảo, cà chua và dứa', 'Trua', N'Gạo tẻ máy', 75.00, NULL, NULL),
    (N'Cơm gạo tẻ, cá thu áp chảo, cà chua và dứa', 'Trua', N'Cá thu, sống', 110.00, NULL, 1.00),
    (N'Cơm gạo tẻ, cá thu áp chảo, cà chua và dứa', 'Trua', N'Cà chua', 80.00, NULL, NULL),
    (N'Cơm gạo tẻ, cá thu áp chảo, cà chua và dứa', 'Trua', N'Dứa (thơm)', 80.00, NULL, NULL),
    -- Tối
    (N'Cơm gạo tẻ, cá rô phi hấp, rau muống và đu đủ', 'Toi', N'Gạo tẻ máy', 70.00, NULL, NULL),
    (N'Cơm gạo tẻ, cá rô phi hấp, rau muống và đu đủ', 'Toi', N'Cá rô phi, sống', 130.00, NULL, NULL),
    (N'Cơm gạo tẻ, cá rô phi hấp, rau muống và đu đủ', 'Toi', N'Rau muống', 100.00, NULL, NULL),
    (N'Cơm gạo tẻ, cá rô phi hấp, rau muống và đu đủ', 'Toi', N'Đu đủ', 120.00, NULL, NULL),
    (N'Khoai lang, cá hồi nồi chiên không dầu, dưa chuột và táo', 'Toi', N'Khoai lang', 160.00, NULL, NULL),
    (N'Khoai lang, cá hồi nồi chiên không dầu, dưa chuột và táo', 'Toi', N'Cá hồi phi lê, sống', 110.00, NULL, NULL),
    (N'Khoai lang, cá hồi nồi chiên không dầu, dưa chuột và táo', 'Toi', N'Dưa chuột', 100.00, NULL, NULL),
    (N'Khoai lang, cá hồi nồi chiên không dầu, dưa chuột và táo', 'Toi', N'Táo', 100.00, NULL, NULL),
    (N'Cơm gạo lứt, mực hấp, cải bắp và xoài', 'Toi', N'Gạo lứt', 70.00, NULL, NULL),
    (N'Cơm gạo lứt, mực hấp, cải bắp và xoài', 'Toi', N'Mực tươi, sống', 120.00, NULL, NULL),
    (N'Cơm gạo lứt, mực hấp, cải bắp và xoài', 'Toi', N'Cải bắp', 100.00, NULL, NULL),
    (N'Cơm gạo lứt, mực hấp, cải bắp và xoài', 'Toi', N'Xoài', 100.00, NULL, NULL),
    (N'Cơm gạo tẻ, thịt bò thăn áp chảo, mồng tơi và sữa chua không đường', 'Toi', N'Gạo tẻ máy', 65.00, NULL, NULL),
    (N'Cơm gạo tẻ, thịt bò thăn áp chảo, mồng tơi và sữa chua không đường', 'Toi', N'Thịt bò thăn, sống', 110.00, NULL, NULL),
    (N'Cơm gạo tẻ, thịt bò thăn áp chảo, mồng tơi và sữa chua không đường', 'Toi', N'Rau mồng tơi', 100.00, NULL, NULL),
    (N'Cơm gạo tẻ, thịt bò thăn áp chảo, mồng tơi và sữa chua không đường', 'Toi', N'Sữa chua không đường', 100.00, NULL, NULL)
) r(TenMon, LoaiBua, TenThucPham, SoGram, SoTrung, SoPhanCaNhieuThuyNgan)
JOIN MON_AN m ON m.TenMon = r.TenMon AND m.LoaiBua = r.LoaiBua
JOIN THUC_PHAM t ON t.TenThucPham = r.TenThucPham
WHERE NOT EXISTS (
    SELECT 1 FROM CONG_THUC_MON c
    WHERE c.MaMonAn = m.MaMonAn AND c.MaThucPham = t.MaThucPham
);

COMMIT TRANSACTION;

-- 1. Kiểm tra số thực phẩm theo nhóm (đạm động vật, sữa, trái cây)
SELECT
    CASE
        WHEN TenThucPham IN (
            N'Trứng gà nguyên quả, sống', N'Ức gà phi lê không da, sống',
            N'Thịt heo nạc (thăn heo, sống)', N'Thịt bò thăn, sống', N'Đùi gà bỏ da, sống',
            N'Cá basa phi lê, sống', N'Cá rô phi, sống', N'Cá thu, sống',
            N'Tôm tươi, sống', N'Trứng vịt nguyên quả, sống', N'Cá hồi phi lê, sống', N'Mực tươi, sống'
        ) THEN N'Đạm động vật'
        WHEN TenThucPham IN (N'Sữa tươi không đường', N'Sữa chua không đường') THEN N'Sữa'
        WHEN TenThucPham IN (N'Chuối', N'Cam', N'Đu đủ', N'Dưa hấu', N'Ổi', N'Táo', N'Xoài', N'Dứa (thơm)') THEN N'Trái cây'
        ELSE N'Nhóm khác'
    END AS NhomThucPham,
    COUNT(*) AS SoLuong
FROM THUC_PHAM
GROUP BY
    CASE
        WHEN TenThucPham IN (
            N'Trứng gà nguyên quả, sống', N'Ức gà phi lê không da, sống',
            N'Thịt heo nạc (thăn heo, sống)', N'Thịt bò thăn, sống', N'Đùi gà bỏ da, sống',
            N'Cá basa phi lê, sống', N'Cá rô phi, sống', N'Cá thu, sống',
            N'Tôm tươi, sống', N'Trứng vịt nguyên quả, sống', N'Cá hồi phi lê, sống', N'Mực tươi, sống'
        ) THEN N'Đạm động vật'
        WHEN TenThucPham IN (N'Sữa tươi không đường', N'Sữa chua không đường') THEN N'Sữa'
        WHEN TenThucPham IN (N'Chuối', N'Cam', N'Đu đủ', N'Dưa hấu', N'Ổi', N'Táo', N'Xoài', N'Dứa (thơm)') THEN N'Trái cây'
        ELSE N'Nhóm khác'
    END;

-- 2. Kiểm tra số thực phẩm chưa có giá (mong đợi 0 nếu đã có đủ nguồn giá; còn 3 món cũ chưa có trang sản phẩm trên BHX/WinMart)
SELECT COUNT(*) AS SoThucPhamChuaCoGia
FROM THUC_PHAM t
WHERE NOT EXISTS (
    SELECT 1 FROM GIA_THUC_PHAM g WHERE g.MaThucPham = t.MaThucPham
);

-- 3. Kiểm tra số dòng giá mới nhất mỗi thực phẩm còn trỏ trang danh mục (mong đợi 0)
WITH GiaMoiNhat AS (
    SELECT
        g.MaThucPham,
        g.NguonUrl,
        ROW_NUMBER() OVER (PARTITION BY g.MaThucPham ORDER BY g.NgayGhiNhan DESC, g.MaGia DESC) AS rn
    FROM GIA_THUC_PHAM g
)
SELECT COUNT(*) AS SoGiaMoiNhatLaTrangDanhMuc
FROM GiaMoiNhat
WHERE rn = 1
  AND (
      NguonUrl IS NULL
      OR NguonUrl LIKE N'%/rau-sach'
      OR NguonUrl LIKE N'%/tim-kiem%'
      OR NguonUrl LIKE N'%/search/%'
  );
