SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRANSACTION;

-- Các giá trị dinh dưỡng là trên 100 g phần ăn được theo NIN 2007 hoặc USDA SR Legacy.
-- ChatBeoGMoi100G = 0 do NIN ghi dấu "-" ở Bún (1020), Bí đao (4002), Rau mồng tơi (4080), Rau ngót (4086).
-- ChatBeoBaoHoaGMoi100G = 0 do NIN không có số ở Bánh phở (1013), Bún (1020), Khoai môn (2010),
-- Bí đao (4002), Rau mồng tơi (4080), Rau ngót (4086). Các số 0 này là chỗ trống theo quy tắc schema.
-- DuongTuDoGMoi100G = 0 cho toàn bộ dòng: nguồn không có cột đường tự do.
-- MuoiGMoi100G = 0 cho toàn bộ dòng: NIN/USDA ghi natri, không ghi muối; không quy đổi natri thành muối.
-- Chạy sau database/FitGym_dinh_duong.sql để NOI_BAN đã có Bách Hóa Xanh.

INSERT INTO THUC_PHAM
    (TenThucPham, NhomNOVA, KcalMoi100G, ProteinGMoi100G, ChatBeoGMoi100G,
     ChatBeoBaoHoaGMoi100G, DuongTuDoGMoi100G, MuoiGMoi100G,
     LaThitDo, LaThitCheBien, LaCaNhieuThuyNgan, Nguon)
SELECT s.TenThucPham, s.NhomNOVA, s.Kcal, s.Protein, s.ChatBeo, s.ChatBeoBaoHoa,
       s.DuongTuDo, s.Muoi, s.LaThitDo, s.LaThitCheBien, s.LaCaNhieuThuyNgan, s.Nguon
FROM (VALUES
    (N'Gạo tẻ máy', 1, 344.00, 7.90, 1.00, 0.16, 0.00, 0.00, 0, 0, 0, N'NIN 2007, mã 1004, tr. 4'),
    (N'Gạo lứt', 1, 345.00, 7.50, 2.70, 0.54, 0.00, 0.00, 0, 0, 0, N'NIN 2007, mã 1005, tr. 5'),
    (N'Ngô bắp tươi', 1, 196.00, 4.10, 2.30, 0.28, 0.00, 0.00, 0, 0, 0, N'NIN 2007, mã 1007, tr. 7'),
    (N'Bánh phở', 3, 143.00, 3.20, 0.40, 0.00, 0.00, 0.00, 0, 0, 0, N'NIN 2007, mã 1013, tr. 13'),
    (N'Bún', 3, 110.00, 1.70, 0.00, 0.00, 0.00, 0.00, 0, 0, 0, N'NIN 2007, mã 1020, tr. 20'),
    (N'Khoai lang', 1, 119.00, 0.80, 0.20, 0.02, 0.00, 0.00, 0, 0, 0, N'NIN 2007, mã 2008, tr. 31'),
    (N'Khoai môn', 1, 109.00, 1.50, 0.20, 0.00, 0.00, 0.00, 0, 0, 0, N'NIN 2007, mã 2010, tr. 33'),
    (N'Đậu đen (hạt)', 1, 325.00, 24.20, 1.70, 0.37, 0.00, 0.00, 0, 0, 0, N'NIN 2007, mã 3004, tr. 53'),
    (N'Đậu nành (hạt)', 1, 400.00, 34.00, 18.40, 2.88, 0.00, 0.00, 0, 0, 0, N'NIN 2007, mã 3007, tr. 56'),
    (N'Đậu xanh (hạt)', 1, 328.00, 23.40, 2.40, 0.35, 0.00, 0.00, 0, 0, 0, N'NIN 2007, mã 3010, tr. 59'),
    (N'Lạc hạt', 1, 573.00, 27.50, 44.50, 6.83, 0.00, 0.00, 0, 0, 0, N'NIN 2007, mã 3017, tr. 66'),
    (N'Đậu phụ', 3, 95.00, 10.90, 5.40, 0.69, 0.00, 0.00, 0, 0, 0, N'NIN 2007, mã 3025, tr. 74'),
    (N'Bầu', 1, 14.00, 0.60, 0.02, 0.00, 0.00, 0.00, 0, 0, 0, N'NIN 2007, mã 4001, tr. 83'),
    (N'Bí đao (bí xanh)', 1, 12.00, 0.60, 0.00, 0.00, 0.00, 0.00, 0, 0, 0, N'NIN 2007, mã 4002, tr. 84'),
    (N'Cà chua', 1, 20.00, 0.60, 0.20, 0.05, 0.00, 0.00, 0, 0, 0, N'NIN 2007, mã 4005, tr. 87'),
    (N'Cà rốt', 1, 39.00, 1.50, 0.20, 0.04, 0.00, 0.00, 0, 0, 0, N'NIN 2007, mã 4007, tr. 89'),
    (N'Cải bắp', 1, 29.00, 1.80, 0.10, 0.02, 0.00, 0.00, 0, 0, 0, N'NIN 2007, mã 4010, tr. 92'),
    (N'Cải thìa (cải trắng)', 1, 17.00, 1.40, 0.20, 0.03, 0.00, 0.00, 0, 0, 0, N'NIN 2007, mã 4015, tr. 97'),
    (N'Cải xanh', 1, 16.00, 1.70, 0.20, 0.01, 0.00, 0.00, 0, 0, 0, N'NIN 2007, mã 4016, tr. 98'),
    (N'Dưa chuột', 1, 16.00, 0.80, 0.10, 0.03, 0.00, 0.00, 0, 0, 0, N'NIN 2007, mã 4027, tr. 109'),
    (N'Giá đậu tương', 1, 79.00, 7.70, 1.80, 0.93, 0.00, 0.00, 0, 0, 0, N'NIN 2007, mã 4035, tr. 117'),
    (N'Giá đậu xanh', 1, 44.00, 5.50, 0.20, 0.05, 0.00, 0.00, 0, 0, 0, N'NIN 2007, mã 4036, tr. 118'),
    (N'Rau đay', 1, 25.00, 2.80, 0.30, 0.04, 0.00, 0.00, 0, 0, 0, N'NIN 2007, mã 4070, tr. 152'),
    (N'Rau khoai lang', 1, 23.00, 2.60, 0.30, 0.07, 0.00, 0.00, 0, 0, 0, N'NIN 2007, mã 4076, tr. 158'),
    (N'Rau mồng tơi', 1, 14.00, 2.00, 0.00, 0.00, 0.00, 0.00, 0, 0, 0, N'NIN 2007, mã 4080, tr. 162'),
    (N'Rau muống', 1, 25.00, 3.20, 0.40, 0.06, 0.00, 0.00, 0, 0, 0, N'NIN 2007, mã 4083, tr. 165'),
    (N'Rau ngót', 1, 35.00, 5.30, 0.00, 0.00, 0.00, 0.00, 0, 0, 0, N'NIN 2007, mã 4086, tr. 168'),
    (N'Su su, quả', 1, 19.00, 0.80, 0.10, 0.03, 0.00, 0.00, 0, 0, 0, N'NIN 2007, mã 4098, tr. 180'),
    (N'Trứng gà nguyên quả, sống', 1, 143.00, 12.56, 9.51, 3.13, 0.00, 0.00, 0, 0, 0, N'USDA FDC 171287 (SR Legacy, NDB 01123)'),
    (N'Ức gà phi lê không da, sống', 1, 120.00, 22.50, 2.62, 0.56, 0.00, 0.00, 0, 0, 0, N'USDA FDC 171077 (SR Legacy, NDB 05062)')
) s(TenThucPham, NhomNOVA, Kcal, Protein, ChatBeo, ChatBeoBaoHoa, DuongTuDo, Muoi,
    LaThitDo, LaThitCheBien, LaCaNhieuThuyNgan, Nguon)
WHERE NOT EXISTS (
    SELECT 1 FROM THUC_PHAM t WHERE t.TenThucPham = s.TenThucPham
);

-- Chín giá có quy cách và giá đọc trực tiếp trên trang sản phẩm ngày 17-18/12/2026.
-- Giá giảm được ghi LaKhuyenMai = 1; không suy tính giá theo kg.
INSERT INTO GIA_THUC_PHAM
    (MaThucPham, MaNoiBan, GiaVnd, KhoiLuongGram, NgayGhiNhan,
     LaKhuyenMai, LaDuLieuMau, NguonUrl)
SELECT t.MaThucPham, n.MaNoiBan, s.GiaVnd, s.KhoiLuongGram, s.NgayGhiNhan,
       s.LaKhuyenMai, 0, s.NguonUrl
FROM (VALUES
    (N'Rau muống', N'Bách Hóa Xanh', 5000.00, 400.00, CAST('2026-12-17' AS date), 1,
     N'https://www.bachhoaxanh.com/rau-sach'),
    (N'Rau khoai lang', N'Bách Hóa Xanh', 5000.00, 400.00, CAST('2026-12-17' AS date), 1,
     N'https://www.bachhoaxanh.com/rau-sach'),
    (N'Rau mồng tơi', N'Bách Hóa Xanh', 5000.00, 400.00, CAST('2026-12-17' AS date), 1,
     N'https://www.bachhoaxanh.com/rau-sach'),
    (N'Gạo tẻ máy', N'Co.op Online', 75000.00, 5000.00, CAST('2026-12-18' AS date), 1,
     N'https://cooponline.vn/gao-thong-dung-coop-happy-5kg--s260802409'),
    (N'Trứng gà nguyên quả, sống', N'Co.op Online', 27000.00, 600.00, CAST('2026-12-18' AS date), 1,
     N'https://cooponline.vn/trung-ga-vi-10-trung-x-60g-ntx--s250103390'),
    (N'Ức gà phi lê không da, sống', N'Co.op Online', 49000.00, 500.00, CAST('2026-12-18' AS date), 0,
     N'https://cooponline.vn/uc-ga-khong-da-ba-huan-500g--s250100874'),
    (N'Gạo lứt', N'Co.op Online', 43500.00, 1000.00, CAST('2026-12-18' AS date), 0,
     N'https://cooponline.vn/gao-luc-do-1kg--s250104233'),
    (N'Đậu đen (hạt)', N'Co.op Online', 47500.00, 500.00, CAST('2026-12-18' AS date), 0,
     N'https://cooponline.vn/dau-den-xanh-long-500g--s250104392'),
    (N'Cà rốt', N'Co.op Online', 29000.00, 400.00, CAST('2026-12-18' AS date), 0,
     N'https://cooponline.vn/ca-rot-nho-400g-f--s250516326'),
    (N'Bún', N'Co.op Online', 10000.00, 500.00, CAST('2026-12-18' AS date), 0,
     N'https://cooponline.vn/bun-tuoi-500g-sau-thanh--s250104311'),
    (N'Giá đậu xanh', N'Co.op Online', 13000.00, 300.00, CAST('2026-12-18' AS date), 0,
     N'https://cooponline.vn/gia-dau-xanh-300g--s250109469'),
    (N'Đậu phụ', N'WinMart', 13100.00, 400.00, CAST('2026-12-18' AS date), 0,
     N'https://winmart.vn/products/lang-mo-dau-phu-tuoi-hop-400g--s10006085'),
    (N'Cải xanh', N'Co.op Online', 16900.00, 300.00, CAST('2026-12-18' AS date), 0,
     N'https://cooponline.vn/cai-xanh-da-lat-coop-select-300g-tnx--s250100791'),
    (N'Su su, quả', N'Co.op Online', 27900.00, 1000.00, CAST('2026-12-18' AS date), 0,
     N'https://cooponline.vn/su-su-kg--s250105954'),
    (N'Rau ngót', N'WinMart', 15900.00, 300.00, CAST('2026-12-18' AS date), 0,
     N'https://winmart.vn/products/wineco-rau-ngot-l1-300gr--s10281843'),
    (N'Cải bắp', N'Co.op Online', 19300.00, 1000.00, CAST('2026-12-18' AS date), 0,
     N'https://cooponline.vn/bap-cai-trang-coop-select-kg-tnx--s250100546'),
    (N'Đậu xanh (hạt)', N'Co.op Online', 37200.00, 500.00, CAST('2026-12-18' AS date), 0,
     N'https://cooponline.vn/dau-xanh-hat-500g--s250104636'),
    (N'Cải thìa (cải trắng)', N'Co.op Online', 16900.00, 300.00, CAST('2026-12-18' AS date), 0,
     N'https://cooponline.vn/cai-thia-co-op-select-300g-jv--s251104363'),
    (N'Bánh phở', N'Co.op Online', 11500.00, 500.00, CAST('2026-12-18' AS date), 0,
     N'https://cooponline.vn/banh-pho-tuoi-soi-to-ba-khanh-500g--s250100896'),
    (N'Khoai lang', N'Co.op Online', 32900.00, 800.00, CAST('2026-12-18' AS date), 0,
     N'https://cooponline.vn/khoai-lang-coop-select-800g--s250515608'),
    (N'Cà chua', N'Co.op Online', 32900.00, 1000.00, CAST('2026-12-18' AS date), 0,
     N'https://cooponline.vn/ca-chua-beef-coop-select-kg-viet-farm--s250515658'),
    (N'Dưa chuột', N'Co.op Online', 24900.00, 1000.00, CAST('2026-12-18' AS date), 0,
     N'https://cooponline.vn/dua-leo-coop-select-kg--s250100678'),
    (N'Bầu', N'Co.op Online', 18900.00, 1000.00, CAST('2026-12-18' AS date), 0,
     N'https://cooponline.vn/bau-coop-select-kg--s250100667'),
    (N'Bí đao (bí xanh)', N'Co.op Online', 22500.00, 1000.00, CAST('2026-12-18' AS date), 0,
     N'https://cooponline.vn/bi-dao-coop-select-kg--s250100669'),
    (N'Lạc hạt', N'WinMart', 54500.00, 500.00, CAST('2026-12-18' AS date), 0,
     N'https://winmart.vn/products/thu-dung-hat-lac-nhan-500g--s10010435')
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
-- CSDL hiện chỉ cho phép LoaiBua Sang/Trua/Toi và CachCheBien theo CHECK constraint.
INSERT INTO MON_AN (TenMon, LoaiBua, CachCheBien)
SELECT s.TenMon, s.LoaiBua, s.CachCheBien
FROM (VALUES
    (N'Cơm gạo tẻ, trứng luộc và rau muống', 'Sang', 'Luoc'),
    (N'Khoai lang, ức gà và cải xanh', 'Sang', 'ApChao'),
    (N'Bún đậu phụ và giá đậu xanh', 'Sang', 'Luoc'),
    (N'Cháo gạo lứt với đậu đen', 'Sang', 'Luoc'),
    (N'Đậu phụ hấp bầu và cà chua', 'Sang', 'Hap'),
    (N'Đậu phụ áp chảo, dưa chuột và cà chua', 'Sang', 'ApChao'),
    (N'Cơm gạo tẻ, ức gà và rau khoai lang', 'Trua', 'ApChao'),
    (N'Bánh phở, đậu phụ và cải thìa', 'Trua', 'Canh'),
    (N'Canh bí xanh, đậu phụ, giá đậu tương và cơm', 'Trua', 'Canh'),
    (N'Cơm gạo lứt, trứng và cải bắp', 'Trua', 'Luoc'),
    (N'Cơm gạo tẻ, đậu xanh và cà rốt', 'Trua', 'Canh'),
    (N'Canh khoai môn, ức gà và mồng tơi', 'Toi', 'Canh'),
    (N'Bún, trứng, giá đậu xanh và rau muống', 'Toi', 'Luoc'),
    (N'Canh su su, cà rốt, đậu phụ và cải xanh', 'Toi', 'Canh'),
    (N'Cơm gạo tẻ, đậu đen và rau ngót', 'Toi', 'Canh'),
    (N'Ngô luộc, đậu phụ và rau đay', 'Toi', 'Luoc')
) s(TenMon, LoaiBua, CachCheBien)
WHERE NOT EXISTS (
    SELECT 1 FROM MON_AN m WHERE m.TenMon = s.TenMon AND m.LoaiBua = s.LoaiBua
);

INSERT INTO CONG_THUC_MON (MaMonAn, MaThucPham, SoGram, SoTrung, SoPhanCaNhieuThuyNgan)
SELECT m.MaMonAn, t.MaThucPham, r.SoGram, NULL, NULL
FROM (VALUES
    (N'Cơm gạo tẻ, trứng luộc và rau muống', 'Sang', N'Gạo tẻ máy', 70.00),
    (N'Cơm gạo tẻ, trứng luộc và rau muống', 'Sang', N'Trứng gà nguyên quả, sống', 100.00),
    (N'Cơm gạo tẻ, trứng luộc và rau muống', 'Sang', N'Rau muống', 80.00),
    (N'Khoai lang, ức gà và cải xanh', 'Sang', N'Khoai lang', 180.00),
    (N'Khoai lang, ức gà và cải xanh', 'Sang', N'Ức gà phi lê không da, sống', 100.00),
    (N'Khoai lang, ức gà và cải xanh', 'Sang', N'Cải xanh', 60.00),
    (N'Bún đậu phụ và giá đậu xanh', 'Sang', N'Bún', 150.00),
    (N'Bún đậu phụ và giá đậu xanh', 'Sang', N'Đậu phụ', 120.00),
    (N'Bún đậu phụ và giá đậu xanh', 'Sang', N'Giá đậu xanh', 60.00),
    (N'Cháo gạo lứt với đậu đen', 'Sang', N'Gạo lứt', 55.00),
    (N'Cháo gạo lứt với đậu đen', 'Sang', N'Đậu đen (hạt)', 25.00),
    (N'Cháo gạo lứt với đậu đen', 'Sang', N'Cà rốt', 50.00),
    (N'Đậu phụ hấp bầu và cà chua', 'Sang', N'Đậu phụ', 150.00),
    (N'Đậu phụ hấp bầu và cà chua', 'Sang', N'Bầu', 120.00),
    (N'Đậu phụ hấp bầu và cà chua', 'Sang', N'Cà chua', 50.00),
    (N'Đậu phụ áp chảo, dưa chuột và cà chua', 'Sang', N'Đậu phụ', 130.00),
    (N'Đậu phụ áp chảo, dưa chuột và cà chua', 'Sang', N'Dưa chuột', 100.00),
    (N'Đậu phụ áp chảo, dưa chuột và cà chua', 'Sang', N'Cà chua', 50.00),
    (N'Đậu phụ áp chảo, dưa chuột và cà chua', 'Sang', N'Lạc hạt', 10.00),
    (N'Cơm gạo tẻ, ức gà và rau khoai lang', 'Trua', N'Gạo tẻ máy', 75.00),
    (N'Cơm gạo tẻ, ức gà và rau khoai lang', 'Trua', N'Ức gà phi lê không da, sống', 120.00),
    (N'Cơm gạo tẻ, ức gà và rau khoai lang', 'Trua', N'Rau khoai lang', 100.00),
    (N'Bánh phở, đậu phụ và cải thìa', 'Trua', N'Bánh phở', 150.00),
    (N'Bánh phở, đậu phụ và cải thìa', 'Trua', N'Đậu phụ', 100.00),
    (N'Bánh phở, đậu phụ và cải thìa', 'Trua', N'Cải thìa (cải trắng)', 80.00),
    (N'Canh bí xanh, đậu phụ, giá đậu tương và cơm', 'Trua', N'Bí đao (bí xanh)', 150.00),
    (N'Canh bí xanh, đậu phụ, giá đậu tương và cơm', 'Trua', N'Đậu phụ', 100.00),
    (N'Canh bí xanh, đậu phụ, giá đậu tương và cơm', 'Trua', N'Giá đậu tương', 50.00),
    (N'Canh bí xanh, đậu phụ, giá đậu tương và cơm', 'Trua', N'Gạo tẻ máy', 60.00),
    (N'Cơm gạo lứt, trứng và cải bắp', 'Trua', N'Gạo lứt', 70.00),
    (N'Cơm gạo lứt, trứng và cải bắp', 'Trua', N'Trứng gà nguyên quả, sống', 100.00),
    (N'Cơm gạo lứt, trứng và cải bắp', 'Trua', N'Cải bắp', 100.00),
    (N'Cơm gạo tẻ, đậu xanh và cà rốt', 'Trua', N'Gạo tẻ máy', 70.00),
    (N'Cơm gạo tẻ, đậu xanh và cà rốt', 'Trua', N'Đậu xanh (hạt)', 25.00),
    (N'Cơm gạo tẻ, đậu xanh và cà rốt', 'Trua', N'Cà rốt', 80.00),
    (N'Canh khoai môn, ức gà và mồng tơi', 'Toi', N'Khoai môn', 120.00),
    (N'Canh khoai môn, ức gà và mồng tơi', 'Toi', N'Ức gà phi lê không da, sống', 120.00),
    (N'Canh khoai môn, ức gà và mồng tơi', 'Toi', N'Rau mồng tơi', 100.00),
    (N'Bún, trứng, giá đậu xanh và rau muống', 'Toi', N'Bún', 130.00),
    (N'Bún, trứng, giá đậu xanh và rau muống', 'Toi', N'Trứng gà nguyên quả, sống', 50.00),
    (N'Bún, trứng, giá đậu xanh và rau muống', 'Toi', N'Giá đậu xanh', 50.00),
    (N'Bún, trứng, giá đậu xanh và rau muống', 'Toi', N'Rau muống', 50.00),
    (N'Canh su su, cà rốt, đậu phụ và cải xanh', 'Toi', N'Su su, quả', 100.00),
    (N'Canh su su, cà rốt, đậu phụ và cải xanh', 'Toi', N'Cà rốt', 50.00),
    (N'Canh su su, cà rốt, đậu phụ và cải xanh', 'Toi', N'Đậu phụ', 100.00),
    (N'Canh su su, cà rốt, đậu phụ và cải xanh', 'Toi', N'Cải xanh', 50.00),
    (N'Cơm gạo tẻ, đậu đen và rau ngót', 'Toi', N'Gạo tẻ máy', 60.00),
    (N'Cơm gạo tẻ, đậu đen và rau ngót', 'Toi', N'Đậu đen (hạt)', 25.00),
    (N'Cơm gạo tẻ, đậu đen và rau ngót', 'Toi', N'Rau ngót', 80.00),
    (N'Ngô luộc, đậu phụ và rau đay', 'Toi', N'Ngô bắp tươi', 120.00),
    (N'Ngô luộc, đậu phụ và rau đay', 'Toi', N'Đậu phụ', 100.00),
    (N'Ngô luộc, đậu phụ và rau đay', 'Toi', N'Rau đay', 80.00)
) r(TenMon, LoaiBua, TenThucPham, SoGram)
JOIN MON_AN m ON m.TenMon = r.TenMon AND m.LoaiBua = r.LoaiBua
JOIN THUC_PHAM t ON t.TenThucPham = r.TenThucPham
WHERE NOT EXISTS (
    SELECT 1 FROM CONG_THUC_MON c
    WHERE c.MaMonAn = m.MaMonAn AND c.MaThucPham = t.MaThucPham
);

COMMIT TRANSACTION;

/*
## REPORT

Ngày ghi nhận: 18/12/2026. `LaDuLieuMau = 0` cho toàn bộ giá mới. Các trang được ghi nhận không hiển thị khuyến mại sản phẩm nên `LaKhuyenMai = 0`. Sản phẩm bán theo đơn vị Kg được lưu theo đúng đơn vị bán 1 Kg (1000 g).

| Thực phẩm | Nơi bán | Giá (VND) | Quy cách | Nguồn |
|---|---|---:|---:|---|
| Bún | Co.op Online | 10.000 | 500 g | [Trang sản phẩm](https://cooponline.vn/bun-tuoi-500g-sau-thanh--s250104311) |
| Giá đậu xanh | Co.op Online | 13.000 | 300 g | [Trang sản phẩm](https://cooponline.vn/gia-dau-xanh-300g--s250109469) |
| Đậu phụ | WinMart | 13.100 | 400 g | [Trang sản phẩm](https://winmart.vn/products/lang-mo-dau-phu-tuoi-hop-400g--s10006085) |
| Cải xanh | Co.op Online | 16.900 | 300 g | [Trang sản phẩm](https://cooponline.vn/cai-xanh-da-lat-coop-select-300g-tnx--s250100791) |
| Su su, quả | Co.op Online | 27.900 | 1 kg | [Trang sản phẩm](https://cooponline.vn/su-su-kg--s250105954) |
| Rau ngót | WinMart | 15.900 | 300 g | [Trang sản phẩm](https://winmart.vn/products/wineco-rau-ngot-l1-300gr--s10281843) |
| Cải bắp | Co.op Online | 19.300 | 1 kg | [Trang sản phẩm](https://cooponline.vn/bap-cai-trang-coop-select-kg-tnx--s250100546) |
| Đậu xanh (hạt) | Co.op Online | 37.200 | 500 g | [Trang sản phẩm](https://cooponline.vn/dau-xanh-hat-500g--s250104636) |
| Cải thìa (cải trắng) | Co.op Online | 16.900 | 300 g | [Trang sản phẩm](https://cooponline.vn/cai-thia-co-op-select-300g-jv--s251104363) |
| Bánh phở | Co.op Online | 11.500 | 500 g | [Trang sản phẩm](https://cooponline.vn/banh-pho-tuoi-soi-to-ba-khanh-500g--s250100896) |
| Khoai lang | Co.op Online | 32.900 | 800 g | [Trang sản phẩm](https://cooponline.vn/khoai-lang-coop-select-800g--s250515608) |
| Cà chua | Co.op Online | 32.900 | 1 kg | [Trang sản phẩm](https://cooponline.vn/ca-chua-beef-coop-select-kg-viet-farm--s250515658) |
| Dưa chuột | Co.op Online | 24.900 | 1 kg | [Trang sản phẩm](https://cooponline.vn/dua-leo-coop-select-kg--s250100678) |
| Bầu | Co.op Online | 18.900 | 1 kg | [Trang sản phẩm](https://cooponline.vn/bau-coop-select-kg--s250100667) |
| Bí đao (bí xanh) | Co.op Online | 22.500 | 1 kg | [Trang sản phẩm](https://cooponline.vn/bi-dao-coop-select-kg--s250100669) |
| Lạc hạt | WinMart | 54.500 | 500 g | [Trang sản phẩm](https://winmart.vn/products/thu-dung-hat-lac-nhan-500g--s10010435) |

Chưa thêm giá: **Khoai môn** (trang Co.op Online và Bách Hóa Xanh không mở được; trang WinMart không nêu khối lượng), **Rau đay** (không tìm thấy trang sản phẩm đủ giá và quy cách), **Giá đậu tương** (không tìm thấy sản phẩm đúng loại, không dùng giá đỗ xanh thay thế), **Ngô bắp tươi** (không tìm thấy trang sản phẩm mở được đúng loại bắp tươi còn nguyên trái; sản phẩm hạt hoặc đông lạnh không được dùng thay thế).

Một số trang hiển thị “Hết hàng” nhưng vẫn có giá và quy cách; giá đã được ghi như đang hiển thị trên trang tại thời điểm tra cứu.
*/
