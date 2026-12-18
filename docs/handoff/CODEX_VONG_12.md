# CODEX vòng 12 — widget test cho màn Dinh dưỡng

Người giao: Claude Code, 18/12/2026. Màn: `mobile/fit_gym_mobile/lib/features/nutrition/nutrition_page.dart` (agy viết, xem `docs/handoff/AGY_DOT7.md` + REPORT_DOT7). Model: `nutrition_models.dart`; JSON thật theo `src/FitGym.Api/Features/Member/MemberNutritionEndpoints.cs`. Mẫu mock: `test/progress_page_test.dart`. Phản hồi có tiếng Việt phải dùng `http.Response.bytes(utf8.encode(...))`.
Skill: superpowers:test-driven-development, ponytail lite.

## TASK (chỉ test, không sửa lib)
File mới `mobile/fit_gym_mobile/test/nutrition_page_test.dart` (Claude đã tạo sẵn rỗng), tối thiểu:
1. Chưa có hồ sơ → hiện bước thiết lập; chọn mục tiêu, nhập ngân sách, bấm `nutrition-save-profile` → PUT `/api/member/nutrition/profile` đúng body (mục tiêu đúng chuỗi CHECK: Giảm cân/Tăng cân/Duy trì/Tăng cơ giảm mỡ).
2. Có hồ sơ → hiện kcal, protein từ máy chủ (không số cứng).
3. Chưa có tuần → bấm `nutrition-create-week` → POST `/week`.
4. Bấm `meal-eaten-<id>` → PUT `/meals/<id>` đúng trạng thái.
5. Cảnh báo từ `/warnings` hiện ra; lỗi máy chủ hiện nguyên văn `message`.
6. 360 px và chữ 1,5× không tràn.
Nếu test lộ lỗi thật trong lib: KHÔNG sửa lib, ghi REPORT.

## OWN
`mobile/fit_gym_mobile/test/nutrition_page_test.dart`, `docs/handoff/CODEX_VONG_12.md` (REPORT).

## VERIFY
`dart format`. Claude chạy flutter test.

## REPORT
- Thêm widget test cho 4 mục tiêu đúng chuỗi CHECK, body PUT, chỉ tiêu kcal/đạm từ API, POST tạo tuần, PUT trạng thái bữa ăn, cảnh báo/lỗi server và bố cục 360 px ở chữ thường, 1,5×.
- `dart format mobile/fit_gym_mobile/test/nutrition_page_test.dart`: đã định dạng 1 file.
- Chưa chạy `flutter test` theo mục VERIFY; chưa có kết quả để kết luận về lỗi phát sinh trong `lib/`.
