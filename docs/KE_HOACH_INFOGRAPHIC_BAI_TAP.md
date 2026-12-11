# Kế hoạch ECC: Thẻ Infographic Bài tập & Bộ ảnh 3D Cơ bắp (Song song Antigravity + Claude Code)

> **Mục tiêu:** Thay thế các đoạn văn mô tả dài bên dưới mô hình 3D chuyển động (`ExerciseFigure3D`) trong `ExerciseDetailPage` bằng **Thẻ Hướng dẫn Infographic trực quan (Flutter UI gốc)** kết hợp **ảnh minh họa 3D cơ bắp giải phẫu** (cơ chính phát sáng **đỏ**, cơ phụ phát sáng **cam**, nền studio tối, không mặc đồ — đồng bộ phong cách 2 ảnh Squat & Bench Press mẫu).

---

## 1. Kiến trúc nội dung (thay thế khối mô tả dưới `ExerciseFigure3D`)

Thứ tự hiển thị trong `ExerciseDetailPage` (`mobile/fit_gym_mobile/lib/features/member/exercises_page.dart`):
1. **Mô hình 3D chuyển động tương tác** (`ExerciseFigure3D` — giữ nguyên ở trên).
2. **Thẻ tóm tắt nhanh (3 badge ngang):**
   - `Nhóm cơ chính` (từ `guide.primary` / `exercise.muscleGroup`)
   - `Loại bài` (`Compound` / `Isolation` — suy luận hoặc cấu hình theo `guide.motion`)
   - `Dụng cụ` (`guide.equipment`)
3. **Thẻ ảnh 3D cơ bắp giải phẫu 2 pha (`Hero Muscle Visual` — Pha duỗi cơ & Pha co cơ):**
   - Hỗ trợ bộ 2 ảnh theo quy ước tên file:
     - `assets/exercise_visuals/<motion>_stretch.png` (**Pha duỗi cơ** / vị trí bắt đầu)
     - `assets/exercise_visuals/<motion>_contract.png` (**Pha co cơ** / đỉnh co cơ)
     - Tự động fallback sang `assets/exercise_visuals/<motion>.png` nếu bài mới chỉ có 1 ảnh; ẩn gọn nếu chưa có ảnh nào.
   - Hiển thị nút chuyển nhanh 2 pha (`Pha duỗi cơ` | `Pha co cơ`) hoặc xếp 2 thẻ cạnh nhau trên màn hình rộng; chạm vào ảnh để **phóng to toàn màn hình (`InteractiveViewer`)**.
   - Chú thích màu cơ ngay dưới ảnh: chấm **Đỏ** = Cơ chính (`guide.primary`), chấm **Cam** = Cơ phụ (`guide.secondary`).
4. **Các giai đoạn thực hiện (dạng thẻ bước đánh số `1 → 2 → 3 → 4`):**
   - Gom gọn `Chuẩn bị` (`guide.setup`) + `Các bước` (`guide.steps`) + `Tư thế cần giữ` (`guide.posture`) thành thẻ từng pha rõ ràng, dễ quét mắt hơn văn bản dài.
5. **Lỗi thường gặp (dạng thẻ cảnh báo có biểu tượng `✕` đỏ):**
   - Render `guide.mistakes` thành danh sách thẻ nổi bật lỗi sai + cách khắc phục ngay bên dưới.
6. **Mẹo kỹ thuật, Hít thở & Lưu ý an toàn (tách rõ ràng):**
   - Thẻ **Hít thở** nổi bật riêng (`Hít vào khi hạ / Thở ra khi đẩy-kéo` từ `guide.breathing`).
   - Khối **Mẹo kỹ thuật** (icon tick xanh): gom `Phát lực` (`guide.force`) và `Ghi chú` (`guide.notes`).
   - Khối **Lưu ý an toàn** (icon chấm than cam): render `guide.safety`.
7. **Bảng gợi ý Set & Rep theo 3 mục tiêu:**
   - Bảng chuẩn 3 dòng × 4 cột (`Mục tiêu · Hiệp · Số lần · Nghỉ`):
     - `Tăng sức mạnh (Strength)`: `3–5 hiệp · 4–6 reps · 2–3 phút` (hoặc bài Isolation/Core chỉnh phù hợp)
     - `Tăng cơ (Hypertrophy)`: `3–4 hiệp · 8–12 reps · 60–90 giây`
     - `Sức bền cơ (Endurance)`: `2–3 hiệp · 12–20 reps · 30–60 giây`
8. **Nút "Xem video hướng dẫn":**
   - Ưu tiên dùng `exercise.videoUrl` sẵn có từ CSDL (`exercises_page.dart:549`); chỉ fallback sang link YouTube trong `guide.refs` nếu `videoUrl` trống. Giữ nguyên khối nguồn tham khảo `guide.refs` ở cuối trang.

---

## 2. Phân chia công việc song song (Zero File Conflict)

| Thành viên | Sở hữu file (KHÔNG sửa chéo) | Nhiệm vụ cụ thể |
|---|---|---|
| **Antigravity** (khung trái) | `mobile/fit_gym_mobile/assets/exercise_visuals/*.png` (8 ảnh đợt 1) | 1. Dùng `image-generator` (Nano Banana) sinh bộ **8 ảnh 3D cơ bắp giải phẫu** (Squat, Barbell Bench Press, Dumbbell Biceps Curl, Lat Pulldown, Leg Extension, Leg Press, Seated Cable Row, Cable Triceps Pushdown) đúng cơ chính đỏ / cơ phụ cam, nền studio tối, không chữ/watermark.<br>2. Rà soát trực quan từng ảnh (loại ảnh sai giải phẫu/sai máy).<br>3. Sau khi Claude Code xong UI, chạy kiểm chứng thực tế trên **Windows desktop app** + **Web (`playwright-cli`)**, cập nhật `context.md` và `graphify update .`. |
| **Claude Code** (khung phải) | `mobile/fit_gym_mobile/lib/core/ui/exercise_infographic.dart` (tạo mới)<br>`mobile/fit_gym_mobile/lib/features/member/exercises_page.dart`<br>`mobile/fit_gym_mobile/pubspec.yaml`<br>`mobile/fit_gym_mobile/test/exercise_detail_guide_test.dart` | 1. Đăng ký thư mục `assets/exercise_visuals/` trong `pubspec.yaml` (dùng `Image.asset` có `errorBuilder` fallback gọn khi bài chưa có ảnh).<br>2. Xây dựng widget `ExerciseInfographicSection` theo hệ màu Fit_Gym (`FitColors`, `FitTypography`, bo góc, tương phản rõ, chuẩn mobile + desktop).<br>3. Thay thế khối text dài bên dưới `ExerciseFigure3D` trong `exercises_page.dart` bằng `ExerciseInfographicSection` (giữ nguyên toàn bộ `ExerciseFigure3D`, nguồn tham khảo `refs`, không làm vỡ nút/test cũ).<br>4. Cập nhật/thêm widget test trong `test/exercise_detail_guide_test.dart` và chạy `flutter analyze` + `flutter test`. |

---

## 3. Danh sách 8 bài đợt 1 (mapping theo `guide.motion`)

| STT | Tên bài tập | File ảnh đích | Cơ chính (Đỏ) | Cơ phụ (Cam) |
|---|---|---|---|---|
| 1 | Squat | `squat.png` | Đùi trước, Mông | Core, Đùi sau |
| 2 | Barbell Bench Press | `barbellBenchPress.png` | Ngực giữa | Tay sau, Vai trước |
| 3 | Dumbbell Biceps Curl | `bicepsCurl.png` | Tay trước (Biceps) | Cẳng tay (Brachialis) |
| 4 | Lat Pulldown | `latPulldown.png` | Xô (Lats) | Tay trước, Lưng giữa |
| 5 | Leg Extension | `legExtension.png` | Đùi trước (Quads) | — |
| 6 | Leg Press | `legPress.png` | Đùi trước, Mông | Đùi sau |
| 7 | Seated Cable Row | `seatedRow.png` | Lưng giữa, Xô | Tay trước, Vai sau |
| 8 | Cable Triceps Pushdown | `tricepsPushdown.png` | Tay sau (Triceps) | — |

---

## 4. Cổng nghiệm thu (Verification Gates)
- `flutter analyze`: **0 lỗi / 0 cảnh báo**.
- `flutter test`: toàn bộ suite **PASS** (bao gồm `exercise_detail_guide_test.dart`).
- Kiểm tra trực quan trên **app Windows đang chạy** (chụp màn hình `Leg Extension`, `Lat Pulldown`, `Squat`, `Barbell Bench Press`) + **Flutter Web (`playwright-cli`)** 0 lỗi console.
- Cập nhật mục 7 [context.md](file:///d:/flutter_projects/Fit_Gym/context.md) và chạy `graphify update .`.
