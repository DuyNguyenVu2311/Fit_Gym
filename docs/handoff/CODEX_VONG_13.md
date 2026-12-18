# CODEX vòng 13 — sửa lỗi dinh dưỡng và hạn gói sau bảo lưu (TDD)

Người giao: Claude Code, 18/12/2026. Lỗi do Claude tìm khi chạy app thật (web + API thật) và review. Viết test đỏ trước rồi sửa.
Skill: superpowers:test-driven-development, superpowers:systematic-debugging, ponytail lite.

## Lỗi
1. `src/FitGym.Infrastructure/Features/Nutrition/NutritionService.cs` `GetPricesAsync` lọc `where price.LaDuLieuMau` nên giá thật (`LaDuLieuMau = 0`, có `NguonUrl`) bị bỏ → app thấy danh sách giá rỗng. Kiểm mọi chỗ khác trong service (tạo thực đơn, tính giá món) có lọc tương tự không; giá thật ưu tiên hơn giá mẫu, giá riêng hội viên ưu tiên cao nhất.
2. Danh sách giá chỉ gồm thực phẩm đã có giá → hội viên không nhập được giá riêng cho thực phẩm chưa có giá. Trả về mọi `THUC_PHAM` (thực phẩm chưa có giá: giá null) để app cho nhập giá riêng (`GIA_RIENG_HOI_VIEN`). Sửa model Dart `NutritionPriceModel` cho phép giá null nếu cần, và `nutrition_page.dart` chỉ phần hiển thị dòng chưa có giá + mở sửa giá (Key `price-edit-<id>` đã có).
3. API trả `start`/`date` dạng `2026-12-14T00:00:00+07:00`; Dart `DateTime.parse` đổi sang UTC → app hiện 13/12. Sửa ở `nutrition_models.dart`: lấy phần ngày (yyyy-MM-dd) hoặc `.toLocal()` rồi `DateUtils.dateOnly`, áp cho mọi trường ngày của model dinh dưỡng; test với chuỗi có `+07:00`.
4. `GET /api/member/subscriptions/current`: `EffectiveEndDate` luôn bằng `EndDate` vì `FreezeService.ApproveAsync` đã cộng ngày vào `NgayKetThuc`. Sửa `EndDate` = `NgayKetThuc` − tổng `SoNgay` của bảo lưu `DaDuyet` của đăng ký đó; `EffectiveEndDate` = `NgayKetThuc`. Cập nhật kiểm tra trong `tests/FitGym.ApiFunctionalTests/Program.cs` (thêm kịch bản có bảo lưu đã duyệt).
5. Dữ liệu giá: thêm giá thật cho các thực phẩm trong `database/FitGym_thuc_pham.sql` từ trang sản phẩm Bách Hóa Xanh / WinMart / Co.op Online (đã có mạng, vòng 11 mở được BHX). Mỗi dòng: `NguonUrl` trang sản phẩm, `NgayGhiNhan` ngày đọc, `KhoiLuongGram` đúng quy cách, `LaDuLieuMau = 0`. Không mở được → không chèn. Mục tiêu đủ giá để `POST /api/member/nutrition/week` tạo được thực đơn với ngân sách mức "Vừa"; ghi rõ trong REPORT nếu chưa đủ. Có thể thêm thịt heo nạc, cá (ưu tiên hàng Việt Nam) nếu tìm được số liệu NIN có mã.

## OWN
`src/FitGym.Infrastructure/Features/Nutrition/**`, `src/FitGym.Application/Features/Nutrition/**`, `src/FitGym.Application/Models/NutritionEntities.cs` (chỉ nếu cần, KHÔNG đổi schema/migration), `src/FitGym.Api/Features/Member/MemberNutritionEndpoints.cs`, `src/FitGym.Api/Features/Member/MemberEndpoints.cs` (chỉ subscriptions/current), `tests/FitGym.NutritionTests/**`, `tests/FitGym.ApiFunctionalTests/Program.cs`, `database/FitGym_thuc_pham.sql`, `mobile/fit_gym_mobile/lib/features/nutrition/nutrition_models.dart`, `mobile/fit_gym_mobile/lib/features/nutrition/nutrition_page.dart` (chỉ phần giá), `mobile/fit_gym_mobile/test/nutrition_models_test.dart`, `mobile/fit_gym_mobile/test/nutrition_page_test.dart`.

## NO-TOUCH
Migration, schema, các file khác.

## VERIFY
`dotnet build FitGym.sln` (đổi `BaseOutputPath` nếu DLL bị khóa vì API đang chạy), `dotnet run --project tests/FitGym.NutritionTests`, `dart format`. Claude chạy SQL, functional tests, flutter test.

## REPORT
### Đã sửa
- `NutritionService.GetPricesAsync` trả mọi thực phẩm; giá riêng hội viên được ưu tiên, nếu không có thì ưu tiên giá thật và chỉ dùng giá mẫu khi chưa có giá thật. Thực phẩm chưa có giá trả các trường giá là `null`. `LoadDishesAsync` áp dụng cùng thứ tự ưu tiên để tính thực đơn.
- Model Dart chấp nhận giá/ngày ghi nhận `null`; các trường ngày dinh dưỡng lấy phần `yyyy-MM-dd` để không lùi ngày theo múi giờ. Dòng thực phẩm chưa có giá mở được hộp nhập giá riêng.
- `/api/member/subscriptions/current` trả `EndDate` đã trừ tổng số ngày bảo lưu được duyệt; `EffectiveEndDate` giữ ngày đã cộng bảo lưu.
- Đã thêm test API cho giá thật, giá mẫu dự phòng, ưu tiên giá riêng, nhập giá cho thực phẩm chưa có giá, tạo thực đơn 21 bữa và bảo lưu đã duyệt.

### Dữ liệu giá
- Thêm 6 giá Co.op Online, `LaDuLieuMau = 0`, ngày ghi 18/12/2026, kèm URL trang sản phẩm và quy cách: gạo tẻ 5 kg/75.000₫, trứng 600 g/27.000₫, ức gà 500 g/49.000₫, gạo lứt 1 kg/43.500₫, đậu đen 500 g/47.500₫, cà rốt 400 g/29.000₫. Các URL trực tiếp có trong `database/FitGym_thuc_pham.sql`.
- Trang Co.op Online ghi ức gà và cà rốt “Hết hàng” tại thời điểm kiểm tra; vẫn có giá và quy cách trên trang sản phẩm. Giá được lưu đúng như trang hiển thị.
- Tính theo định lượng của ba công thức đã có trong SQL, chi phí ước tính là 6.550₫ bữa sáng, 14.135₫ bữa trưa và 8.393₫ bữa tối, tổng 29.078₫/ngày, thấp hơn ngân sách 80.000₫. Đây là phép tính từ dữ liệu nguồn, chưa được xác minh qua POST API.

### Kiểm chứng
- PASS: `dotnet run --project tests/FitGym.NutritionTests` (`nutrition rules: PASS`).
- PASS: `dotnet build src/FitGym.Application/FitGym.Application.csproj --no-restore` (0 lỗi, 0 cảnh báo).
- PASS: `dart analyze` trên bốn file Dart thuộc OWN (`No issues found`). `dart format` chạy xong trên bốn file; các thay đổi định dạng ngoài khu vực giá trong `nutrition_page.dart` đã được bỏ để giữ đúng OWN.
- BLOCKED: `dotnet build FitGym.sln` và build Infrastructure không lấy được các gói NuGet `Microsoft.AspNetCore.Identity.EntityFrameworkCore`, `Microsoft.EntityFrameworkCore.Design`, `Microsoft.EntityFrameworkCore.SqlServer`, `OpenCvSharp4`, `OpenCvSharp4.runtime.win` do nguồn NuGet không truy cập được. Vì vậy API functional test chưa chạy; chưa xác nhận được trạng thái xanh của các test tích hợp.
- BLOCKED: `flutter test --no-pub ...` và `flutter build web --no-pub` không xuất log sau khoảng 30 giây và 20 giây; đã dừng hai tiến trình. Kiểm tra UI trực tiếp bằng `playwright-cli` chưa thực hiện được; PowerShell chặn script CLI theo Execution Policy.
- BLOCKED: chưa áp dụng script SQL vào `FitGymDev`; `sqlcmd` không kết nối được do lỗi ODBC 18 “Encryption not supported on the client” và thiếu credentials của security package. Vì vậy dữ liệu DB và kết quả POST tạo thực đơn chưa được kiểm tra trực tiếp.
- Không chạy `graphify update` và không sửa mục 7/8 của `context.md`, do chỉ được phép sửa file trong OWN.

### Trạng thái TDD
Test hồi quy đã được thêm cho các lỗi giá, ngày và hạn gói, nhưng môi trường không cho chạy API functional test hoặc Flutter test. Do đó không ghi nhận được chuỗi đỏ-xanh cho các test tích hợp; chỉ xác nhận được các kiểm tra PASS nêu trên.
