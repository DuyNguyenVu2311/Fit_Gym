# CODEX vòng 11 — dữ liệu thực phẩm, món ăn, giá (kết hợp NIN + USDA FDC)

Người giao: Claude Code, 18/12/2026. Người dùng chọn: kết hợp NIN (Bảng thành phần thực phẩm Việt Nam, Viện Dinh dưỡng) và USDA FoodData Central.
Đọc: `CLAUDE.md`, `docs/QUY_TAC_VIET.md`, `database/FitGym_dinh_duong.sql` (mẫu idempotent), schema bảng `THUC_PHAM`, `MON_AN`, `CONG_THUC_MON`, `GIA_THUC_PHAM`, `NOI_BAN` trong `src/FitGym.Application/Models/NutritionEntities.cs` + `FitGymDbContext.cs` (CHECK), ghi chú: `research_notes/Dinh dưỡng ngân sách an toàn/*.md`, `research_notes/Khảo sát dinh dưỡng tiến độ/gia_thuc_pham_bo_sung.md`.
Skill: ponytail lite, superpowers:verification-before-completion.

## Quy tắc nguồn (bắt buộc, không ngoại lệ)
- Không bịa, không ước lượng số. Dòng nào không mở được nguồn để đọc số thì BỎ dòng đó.
- Thực phẩm Việt (rau muống, cá basa, đậu phụ, bún, gạo tẻ...) ưu tiên NIN: `Nguon` = `NIN 2007, mã <mã thực phẩm>, tr. <trang>` hoặc URL trang NIN đã đọc. Không mở được NIN → dùng FDC nếu có thực phẩm tương đương.
- FDC: dùng API `https://api.nal.usda.gov/fdc/v1/food/<fdcId>?api_key=DEMO_KEY` hoặc trang `fdc.nal.usda.gov/food-details/<fdcId>`; `Nguon` = `USDA FDC <fdcId> (<dataType>)`. Ưu tiên Foundation/SR Legacy.
- Đường tự do, muối không có trong nguồn: để NULL nếu cột cho phép, nếu NOT NULL thì ghi 0 KÈM chú thích SQL nói rõ nguồn không có số liệu; ghi danh sách vào REPORT.
- Giá: chỉ lấy từ trang sản phẩm của 6 nơi bán trong `NOI_BAN` mà bạn mở được, ghi `NguonUrl`, `NgayGhiNhan` = ngày đọc, `LaDuLieuMau = 0`. Không mở được web → dùng giá trong ghi chú research (đã có URL + ngày), ghi đúng URL/ngày gốc. Không có nguồn → không chèn giá.
- Món ăn và định lượng gram: là "quy ước đồ án" (ghi trong `CachCheBien` hoặc chú thích SQL), chỉ ghép từ thực phẩm đã chèn. 12–20 món phủ 4 bữa, ưu tiên rẻ, ít chế biến (NOVA 1–3), đủ protein.

## Ưu tiên của người dùng (18/12, bổ sung)
Ưu tiên hàng có ở Việt Nam: chọn thực phẩm bán phổ biến ở chợ, Bách Hóa Xanh, WinMart, Co.op (gạo, bún, rau muống, cải, đậu phụ, trứng, cá basa, cá nục, ức gà, thịt heo nạc, sữa đậu nành...). FDC chỉ để bù số liệu cho thực phẩm Việt khi NIN không có, không đưa thực phẩm ngoại ít bán ở VN.

## TASK
1. File mới `database/FitGym_thuc_pham.sql` (idempotent, `WHERE NOT EXISTS`, UTF-8, `N'...'`): 30–50 thực phẩm phổ biến, rẻ ở VN; món + công thức; giá có nguồn.
2. Cập nhật `database/du_lieu_mau_hoi_vien.sql` (phần PhanMoi) nếu cần để Duy có hồ sơ dinh dưỡng và một tuần thực đơn dùng các món này (gọi đúng luật nghiệp vụ hiện có, không chèn tay số tính toán).
3. Thêm kiểm tra vào `tests/FitGym.NutritionTests` nếu có hàm tính calo/giá món dùng dữ liệu (không bắt buộc).

## OWN
`database/FitGym_thuc_pham.sql` (mới), `database/du_lieu_mau_hoi_vien.sql`, `tests/FitGym.NutritionTests/**`, `docs/handoff/CODEX_VONG_11.md` (REPORT).

## NO-TOUCH
`src/**`, `mobile/**`, các file khác.

## VERIFY
Claude chạy file SQL 2 lần trên `FitGymDev` (sandbox của bạn không vào được SQL Server) — viết cẩn thận theo CHECK hiện có. Chạy `dotnet run --project tests/FitGym.NutritionTests` nếu được.

## REPORT
- Đã thêm `database/FitGym_thuc_pham.sql`: 30 thực phẩm (28 NIN 2007, 2 USDA FDC SR Legacy), 3 giá, 16 món ăn, 52 dòng công thức. File dùng `WHERE NOT EXISTS`, transaction và không nạp dữ liệu tính sẵn.
- Nguồn NIN 2007: mã 1004, 1005, 1007, 1013, 1020, 2008, 2010, 3004, 3007, 3010, 3017, 3025, 4001, 4002, 4005, 4007, 4010, 4015, 4016, 4027, 4035, 4036, 4070, 4076, 4080, 4083, 4086, 4098. Nguồn USDA: FDC 171287 (NDB 01123, trứng nguyên quả sống), FDC 171077 (NDB 05062, ức gà sống).
- Placeholder 0 theo ghi chú SQL: `DuongTuDoGMoi100G` và `MuoiGMoi100G` cho cả 30 dòng vì nguồn không có đường tự do/muối; không quy đổi natri thành muối. `ChatBeoGMoi100G` để 0 cho Bún (NIN 1020), Bí đao (4002), Rau mồng tơi (4080), Rau ngót (4086) do nguồn ghi thiếu. `ChatBeoBaoHoaGMoi100G` để 0 cho Bánh phở (1013), Bún (1020), Khoai môn (2010), Bí đao (4002), Rau mồng tơi (4080), Rau ngót (4086) do nguồn ghi thiếu. Không có giá trị NULL.
- Giá ghi ngày 17/12/2026 từ danh mục Bách Hóa Xanh: rau muống, rau khoai lang, rau mồng tơi; mỗi loại 5.000 đ/400 g, có khuyến mãi, `LaDuLieuMau=0`. URL danh mục nằm trong từng dòng giá. Không thêm các mặt hàng khác vì chưa xác minh được quy cách khớp thực phẩm.
- Không thêm thực đơn một tuần/hồ sơ của Duy: ghi chú chưa có mục tiêu và ngân sách được xác nhận. Đã sửa chú thích phần 8 của `database/du_lieu_mau_hoi_vien.sql`; không ghi tay kết quả NutritionService.
- Giới hạn schema: CHECK hiện chỉ cho phép ba loại bữa `Sang/Trua/Toi`, nên 16 món được chia trong ba loại này; không thể tạo bữa phụ thứ tư trong phạm vi `NO-TOUCH`.
- Kiểm chứng: `dotnet run --project tests/FitGym.NutritionTests` → `nutrition rules: PASS`. Chưa chạy file SQL hai lần trên `FitGymDev`; môi trường này chưa xác minh kết nối SQL Server. Thực phẩm bỏ vì không mở/đọc được số liệu nguồn trong phạm vi đã chọn: cá basa, cá nục, thịt heo nạc, chuối, đu đủ, ổi và các giá chưa có trang khớp quy cách.
