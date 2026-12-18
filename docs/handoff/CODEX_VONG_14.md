# CODEX vòng 14 — bổ sung giá thật để bữa tối tạo được thực đơn

Người giao: Claude Code, 18/12/2026. Sau vòng 13, Claude chạy thật trên FitGymDev: `POST /api/member/nutrition/week` vẫn trả 400 vì món chỉ được dùng khi MỌI nguyên liệu có giá. Hiện bữa Sáng có 2 món đủ giá, Trưa 1 món, Tối 0 món.
Skill: ponytail lite. Không cần TDD (chỉ thêm dữ liệu).

## Việc
Thêm giá vào `database/FitGym_thuc_pham.sql` (cùng mẫu INSERT có kiểm trùng như 9 dòng giá đã có) cho các thực phẩm còn thiếu giá, ưu tiên theo thứ tự này để mỗi bữa có ít nhất 3 món đủ giá:
1. Bữa tối: khoai môn, rau ngót, giá đỗ xanh, bún, đậu phụ, cải xanh, su su, rau đay, ngô bắp tươi.
2. Bữa trưa: cải bắp, đậu xanh (hạt), cải thìa, bí xanh, giá đỗ tương, bánh phở.
3. Bữa sáng: khoai lang, cà chua, dưa chuột, bầu, lạc hạt.
Nguồn: trang sản phẩm Co.op Online, Bách Hóa Xanh, WinMart (hàng bán ở Việt Nam). Mỗi dòng: `NguonUrl` trang sản phẩm, `NgayGhiNhan` = ngày đọc, `KhoiLuongGram` đúng quy cách trên trang, `GiaVnd` đúng giá trên trang, `LaDuLieuMau = 0`. Không mở được trang hoặc trang không ghi khối lượng → không chèn, ghi vào REPORT. Không ước lượng giá. Nếu cần thêm nơi bán vào `NOI_BAN` thì thêm theo mẫu đã có.

## OWN
`database/FitGym_thuc_pham.sql`, phần REPORT của file này.

## NO-TOUCH
Mọi file khác.

## REPORT
`## REPORT` cuối file: bảng thực phẩm, giá, quy cách, URL; thực phẩm không tìm được.

## REPORT (Claude ghi, Codex ghi bảng nguồn trong chú thích cuối `database/FitGym_thuc_pham.sql`)
- 16 giá mới (Co.op Online, WinMart). Claude chạy SQL 2 lần trên FitGymDev: không lỗi, 25 thực phẩm có giá, 0 dòng thiếu URL. Đối chiếu ngẫu nhiên: đậu phụ WinMart 13.100 đ/400 g, bún Co.op 10.000 đ/500 g khớp trang.
- Chưa có giá: khoai môn, rau đay, giá đậu tương, ngô bắp tươi.
