# CODEX vòng 15 — thực đơn tuần: xoay vòng món và khẩu phần theo kcal (TDD)

Người giao: Claude Code, 18/12/2026. Chạy thật trên FitGymDev (hội viên mẫu `hoivien_mau`, mục tiêu 2.531 kcal, đạm 108,5 g, ngân sách 80.000 đ/ngày): `POST /api/member/nutrition/week` trả 21 bữa nhưng
- 7 ngày giống hệt nhau (cùng 3 món), dù bữa Sáng có 4 món đủ giá, Trưa 3+, Tối 2+;
- mỗi ngày chỉ 1.084 kcal, đạm 76 g, chi 42.233 đ: thiếu 57% năng lượng trong khi ngân sách còn dư.
Nguyên nhân (`src/FitGym.Application/Features/Nutrition/NutritionRules.cs` `MenuPlanner`): `Rotate` với < 7 món chỉ đổi thứ tự duyệt, vẫn chọn tổ hợp điểm tốt nhất mỗi ngày; mỗi món luôn 1 khẩu phần.
Skill: superpowers:test-driven-development, ponytail lite.

## Việc
1. Test đỏ trước trong `tests/FitGym.NutritionTests` cho: (a) có ≥ 2 món mỗi bữa thì không có hai ngày liền kề trùng cả 3 món, và số món khác nhau trong tuần ≥ min(số món của bữa, 7) cho mỗi bữa khi ngân sách cho phép; (b) khẩu phần: kcal ngày nằm trong ±10% mục tiêu khi ngân sách đủ; tổng chi ngày (đã nhân khẩu phần) ≤ ngân sách; (c) ngân sách không đủ thì khẩu phần giảm đến mức vừa ngân sách và trả ghi chú; (d) khẩu phần trong [0,5; 3], bước 0,5.
2. `MenuPlanner`: phạt món đã dùng trong tuần (càng dùng nhiều càng phạt) khi chấm điểm; tính `SoPhan` mỗi bữa (cùng hệ số cho 3 bữa của ngày là đủ) để kcal sát mục tiêu, chi phí và đạm nhân theo hệ số. Giữ cảnh báo đạm/ngân sách tối thiểu hiện có (tính lại theo khẩu phần nếu cần).
3. CSDL: migration mới (đặt tên `MealPortion`) thêm `BUA_AN_GOI_Y.SoPhan decimal(3,1) NOT NULL DEFAULT 1` và CHECK `CK_BUA_AN_GOI_Y_SoPhan` (SoPhan BETWEEN 0.5 AND 3). Chỉ thêm, phần Up không DROP. Sinh migration bằng `dotnet ef migrations add` nếu chạy được; không áp vào DB (Claude áp). Thêm 2 phép thử (0,4 lỗi; 1,5 OK) vào `database/kiem_thu_rang_buoc.sql` theo mẫu CK có sẵn.
4. `NutritionService`: lưu `SoPhan`, trả `portion` trong `NutritionMealDto`, kcal/đạm/chi phí của bữa đã nhân khẩu phần. Cảnh báo an toàn (`warnings`) tính theo khẩu phần.
5. App: `nutrition_models.dart` đọc `portion` (mặc định 1 nếu thiếu); `nutrition_page.dart` chỉ thêm chữ khẩu phần cạnh tên món (ví dụ "1,5 phần") ở chỗ hiện món — không đổi bố cục khác. Test Dart cho parse và hiển thị.
6. Cập nhật `tests/FitGym.ApiFunctionalTests/Program.cs` nếu chi phí fixture đổi (fixture dishes nay có thể nhân khẩu phần: so sánh chi phí chia cho `portion`).

## OWN
`src/FitGym.Application/Features/Nutrition/**`, `src/FitGym.Infrastructure/Features/Nutrition/**`, `src/FitGym.Application/Models/NutritionEntities.cs`, cấu hình EF của `BuaAnGoiY` (file DbContext/configuration liên quan), `src/FitGym.Infrastructure/Persistence/Migrations/*MealPortion*` và model snapshot, `src/FitGym.Api/Features/Member/MemberNutritionEndpoints.cs`, `tests/FitGym.NutritionTests/**`, `tests/FitGym.ApiFunctionalTests/Program.cs`, `database/kiem_thu_rang_buoc.sql`, `mobile/fit_gym_mobile/lib/features/nutrition/**`, `mobile/fit_gym_mobile/test/nutrition_*`.

## NO-TOUCH
Mọi file khác, `database/FitGym_thuc_pham.sql`.

## VERIFY
`dotnet build FitGym.sln` (đổi `BaseOutputPath` nếu DLL bị khóa), `dotnet run --project tests/FitGym.NutritionTests`, `dart format`, `dart analyze` file đã sửa. Claude chạy migration, SQL, functional tests, flutter test.

## REPORT
Ghi `## REPORT` ở CUỐI FILE NÀY (không ghi vào file SQL): test đỏ → xanh, tên migration, thay đổi API.

## REPORT (Claude ghi: Codex hết hạn mức sử dụng trước khi ghi REPORT)
- Codex đã sửa `MenuPlanner`, `NutritionService`, DTO `Portion`, migration `20261218101227_MealPortion`, `kiem_thu_rang_buoc.sql` (2 phép NCK), app hiện "x phần", test .NET và Dart.
- Claude: sao lưu `FitGymDev_truoc_KhauPhan_1812.bak`, áp migration; sửa assert cũ "chưa có dữ liệu" trong TrainingFunctionalTests; hiện khẩu phần bằng `fitKg` (trước làm tròn 1,5 → 2); xếp bữa Sáng, Trưa, Tối (test RED → GREEN trong ApiFunctionalTests); làm tròn đạm 1 chữ số.
- Kiểm: NutritionTests, ApiFunctionalTests, TrainingFunctionalTests PASS; `flutter analyze` 0, `flutter test` 220/220; CK 107/108 (CK30b có từ trước), NCK 21/21; web `playwright-cli` 0 lỗi console, bấm "Đã ăn" lưu `DaAn` vào `BUA_AN_GOI_Y`.
