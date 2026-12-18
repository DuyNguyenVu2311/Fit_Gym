# Vòng 16: thực đơn tuần ưu tiên đủ kcal hơn đổi món

Quyết định của người dùng (18/12/2026): "kcalo cần ưu tiên hơn" so với đổi món.

## OWN
- src/FitGym.Application/Features/Nutrition/NutritionRules.cs (chỉ `MenuPlanner.PlanWeek`)
- tests/FitGym.NutritionTests/ (thêm test)
- tests/FitGym.ApiFunctionalTests/Program.cs, tests/FitGym.TrainingFunctionalTests/Program.cs (chỉ khi assert cũ hỏng vì thứ tự chọn món)
- Cuối file này: mục REPORT

## NO-TOUCH
- NutritionTargets (công thức kcal giữ nguyên), SQL, migration, API DTO, Flutter, context.md, git (không commit, không push)

## Việc
Hiện `PlanWeek` chọn theo thứ tự: ít lặp món trong tuần → không trùng ngày trước → điểm kcal/đạm. Kết quả thật: có ngày chỉ 1365/2531 kcal.
Đổi thành:
1. Một tổ hợp (món + khẩu phần, không vượt ngân sách) là "đạt" khi |kcal − mục tiêu| ≤ 10% mục tiêu.
2. Có tổ hợp đạt: trong các tổ hợp đạt mới xét ít lặp món → không trùng ngày trước → điểm hiện có.
3. Không có tổ hợp đạt: chọn tổ hợp có điểm nhỏ nhất (gần kcal nhất), bỏ qua tiêu chí đổi món.
4. Giữ nguyên ngân sách, khẩu phần 0,5–3, các ghi chú hiện có.

## TDD
- RED trước: test trong FitGym.NutritionTests với bộ món mà món ít lặp cho kcal thấp xa mục tiêu, món lặp cho kcal đạt; mong đợi mỗi ngày nằm trong ±10% khi ngân sách đủ. Chạy, thấy FAIL.
- GREEN: sửa tối thiểu.

## VERIFY (dừng API đang chạy trước, build API trước ApiFunctionalTests)
- dotnet build FitGym.sln
- dotnet test tests/FitGym.NutritionTests
- dotnet build src/FitGym.Api ; dotnet run --project tests/FitGym.ApiFunctionalTests
- dotnet run --project tests/FitGym.TrainingFunctionalTests

## REPORT
- File đã sửa:
  - `tests/FitGym.NutritionTests/Program.cs`: thêm khối test `kcalPriorityDishes` / `kcalPriorityMenu` sau khu vực `limitedPortions` (món `a_*` 200 kcal / 60.000đ và `b_*` 650 kcal / 20.000đ mỗi bữa, mục tiêu 1800 kcal, đạm 60, ngân sách 200.000đ; kiểm tra cả 7 ngày có tổng `Kcal * Portion` trong `1620..1980`).
  - `src/FitGym.Application/Features/Nutrition/NutritionRules.cs`: trong `MenuPlanner.PlanWeek`, thêm `bestOnTarget` và `onTarget = Math.Abs(kcal - kcalTarget) <= kcalTarget * 0.1m`; ưu tiên `onTarget` trước, cùng đạt thì giữ thứ tự `reuse -> repeatsPrevious -> score`, cùng không đạt thì chỉ so `score`.
- RED/GREEN: chưa chạy VERIFY vì không có shell. Theo phân tích tay: với logic cũ, ngày 1 chọn `a_sang/a_trua/a_toi` (reuse = 0, tối đa 1 phần = 600 kcal do 1,5 phần tốn 270.000đ > 200.000đ) nên FAIL; với logic mới, cả 7 ngày chọn `b_sang/b_trua/b_toi` (1 phần = 1950 kcal, nằm trong ±10% của 1800 kcal) nên PASS.
- Kết quả VERIFY: chưa chạy VERIFY vì không có shell (các lệnh `dotnet build FitGym.sln`, `dotnet test tests/FitGym.NutritionTests`, `dotnet build src/FitGym.Api ; dotnet run --project tests/FitGym.ApiFunctionalTests`, `dotnet run --project tests/FitGym.TrainingFunctionalTests` chưa được thực thi).
- Rủi ro: chưa biên dịch/chạy thực tế nên chưa xác nhận lỗi cú pháp hay ảnh hưởng tới các assert phụ thuộc thứ tự chọn món trong `FitGym.ApiFunctionalTests` và `FitGym.TrainingFunctionalTests`.
