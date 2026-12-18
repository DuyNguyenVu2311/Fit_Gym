# Antigravity — Đợt 7: giao diện Dinh dưỡng

Người giao: Claude Code, 18/12/2026. Backend đã xong và đã kiểm (commit 7157245). Đọc trước: `CLAUDE.md`, `docs/QUY_TAC_VIET.md`, `docs/QUYET_DINH_THIET_KE_LAI.md` mục "Dinh dưỡng" (bắt buộc), `docs/design/v4/TIEN_BO_TOI.md`, `lib/features/nutrition/nutrition_models.dart`, các hàm `nutrition*` trong `lib/core/network/api_client.dart`, `lib/core/ui/fit_effects.dart`, `fit_widgets.dart`, `fit_tokens.dart`.
Skill: ui-ux-pro-max:design, unslop:unslop, superpowers, ponytail lite, graphify.

## Việc
Viết `NutritionPage({required ApiClient apiClient})` trong `lib/features/nutrition/nutrition_page.dart` (file đã có sẵn, thay toàn bộ nội dung):
1. Chưa có hồ sơ (`nutritionProfile()` trả rỗng/404 theo cách api_client xử lý) → các bước thiết lập: mục tiêu (4 lựa chọn theo đặc tả), hệ số vận động, ngân sách/ngày (gợi ý 3 mức lấy từ `NutritionBudgetTierModel` máy chủ trả, KHÔNG viết số cứng), câu hỏi an toàn (bệnh thận, mang thai, cho con bú, bệnh nền khác) → `saveNutritionProfile`.
2. Có hồ sơ: thẻ mục tiêu ngày (kcal, protein g) dạng bảng điểm từ `NutritionTargetModel`; thẻ ngân sách ngày/tuần và số tiết kiệm khi mua theo tuần nếu model có.
3. Thực đơn tuần: `nutritionWeek()`; chưa có tuần → nút tạo (`createNutritionWeek`). Mỗi ngày 4 bữa; mỗi bữa nút "Đã ăn"/"Ăn khác" → `updateNutritionMeal`.
4. Cảnh báo: `nutritionWarnings()` hiện thẻ màu cảnh báo theo mức, ghi nguồn ngưỡng.
5. Giá: danh sách `nutritionPrices()` (nơi bán, ngày, khuyến mãi, nhãn "Dữ liệu mẫu" khi cờ bật); sửa giá riêng → `saveNutritionPrice`.
6. Trạng thái rỗng khi chưa có thực phẩm/món (dữ liệu đang được nạp): "Chưa có dữ liệu thực phẩm" — không ẩn lỗi khác.
7. Người bị chặn theo quy tắc an toàn (máy chủ trả lỗi/cảnh báo): hiện nguyên văn thông báo máy chủ.

Nối vào app: trong `lib/features/home/member_home_page.dart` thay `_NutritionPlaceholderPage` bằng `NutritionPage(apiClient: widget.apiClient)` (xóa lớp giữ chỗ), đổi phụ đề mục "Dinh dưỡng" trong Cài đặt từ "Sắp có" thành mô tả trạng thái thật nếu có sẵn dữ liệu, không thì "Thực đơn theo mục tiêu và ngân sách".

## OWN (KHÔNG tạo file mới)
- `mobile/fit_gym_mobile/lib/features/nutrition/nutrition_page.dart`
- `mobile/fit_gym_mobile/lib/features/home/member_home_page.dart` (chỉ phần nối Dinh dưỡng)

## NO-TOUCH
`api_client.dart`, `nutrition_models.dart`, mọi `*_models.dart`, `src/**`, `database/**`, `test/**`, `fit_effects.dart`, trang khác.

## Ràng buộc
- Mọi số (kcal, protein, ngân sách, giá, ngưỡng) lấy từ máy chủ; không số cứng trong UI.
- Phong cách giống đợt 1–6: `FitText.number`, `FitStaggerEntrance`, `FitHapticPress`, `FitProgressRing`, `FitStateSwitcher`; tắt hiệu ứng khi `disableAnimations`.
- 360 px, chữ 1,5× không tràn (số lớn trong Row: `Flexible` + `FittedBox`); vùng bấm ≥ 48 px; `Semantics`.
- Dart không cho `x case ... ?` trong biểu thức ba ngôi.
- `Key`: `nutrition-goal-<mã>`, `nutrition-save-profile`, `nutrition-create-week`, `meal-eaten-<id>`, `meal-other-<id>`, `price-edit-<id>`.
- Văn bản theo `QUY_TAC_VIET.md`.

## REPORT
`## REPORT_DOT7` cuối file này: hàm API đã dùng, Key, chuỗi chính, rủi ro.

## REPORT_DOT7
- **File đã sửa (trong OWN):**
  - `mobile/fit_gym_mobile/lib/features/nutrition/nutrition_page.dart`: viết `NutritionPage({super.key, required ApiClient apiClient})` và sheet `_PriceEditSheet`.
  - `mobile/fit_gym_mobile/lib/features/home/member_home_page.dart`: xóa `_NutritionPlaceholderPage`, nối `NutritionPage(apiClient: widget.apiClient)`, đổi phụ đề mục "Dinh dưỡng" sang trạng thái từ `settings.nutritionOn` (`Đang bật` / `Chưa thiết lập`) hoặc `Thực đơn theo mục tiêu và ngân sách` khi chưa tải xong `settings`.
- **Hàm API đã dùng (`ApiClient`):**
  - `nutritionProfile()`, `saveNutritionProfile(NutritionProfileUpdateModel)`
  - `nutritionWeek()`, `createNutritionWeek(DateTime)`
  - `updateNutritionMeal(int, NutritionMealStatusUpdateModel)` (`'DaAn'`, `'AnKhac'`)
  - `nutritionWarnings()`
  - `nutritionPrices()`, `saveNutritionPrice(NutritionPriceUpdateModel)`
- **Key đã gắn:**
  - Mục tiêu: `nutrition-goal-giam-can`, `nutrition-goal-tang-can`, `nutrition-goal-duy-tri`, `nutrition-goal-tang-co-giam-mo`
  - Lưu hồ sơ: `nutrition-save-profile`
  - Tạo / tạo lại thực đơn tuần: `nutrition-create-week`
  - Trạng thái bữa ăn: `meal-eaten-<id>`, `meal-other-<id>`
  - Sửa giá riêng (gắn trên dòng đầu tiên của mỗi `foodId`): `price-edit-<foodId>`
- **Chuỗi giao diện chính:**
  - Tiêu đề màn: `Dinh dưỡng`; thiết lập: `Thiết lập dinh dưỡng`, `1. Mục tiêu`, `2. Hệ số vận động`, `3. Ngân sách mỗi ngày`, `4. Câu hỏi an toàn`, `Lưu hồ sơ dinh dưỡng`.
  - Màn chính: `Mục tiêu ngày`, `Ngân sách ăn uống`, `Cảnh báo an toàn`, `Thực đơn tuần`, `Tạo thực đơn tuần`, `Đã ăn`, `Ăn khác`, `Giá thực phẩm`, `Dữ liệu mẫu`, `Giá riêng`, `Sửa giá`, trạng thái rỗng `Chưa có dữ liệu thực phẩm`.
  - Cảnh báo / chặn an toàn: hiển thị nguyên văn `profile.recommendation`, `targets.notes`, `week.notes`, `alert.message` kèm `Nguồn ngưỡng: <source>` và `ApiException.message`.
- **Chưa kiểm và rủi ro:**
  - Chưa chạy `flutter analyze`, `flutter test --no-pub` và chưa chụp kiểm tra trực tiếp trên màn 360 px, chữ 1,5× (theo yêu cầu không chạy shell).
  - `NutritionProfileModel` và `NutritionWeekModel` hiện chưa có trường số tiết kiệm khi mua theo tuần, `NutritionPriceModel` chưa có trường cờ khuyến mãi, nên giao diện không tự bịa số hoặc nhãn cho hai mục này.
  - Danh sách hệ số vận động dùng 5 mốc Mifflin-St Jeor chuẩn (`1.2`, `1.375`, `1.55`, `1.725`, `1.9`) trong khoảng `1.2`–`1.9` máy chủ chấp nhận.
