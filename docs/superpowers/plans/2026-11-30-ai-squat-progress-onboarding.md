# Kế hoạch: AI Squat (đợt 3), tab Tiến bộ (2D), bộ câu hỏi lần đầu (2E)

> Thực hiện inline theo superpowers:executing-plans, TDD (đỏ → xanh → commit). Chủ dự án duyệt ngày 30/11/2026.

**Đặc tả:** `docs/AI_FORM_CHECK.md` (AI), `docs/superpowers/specs/2026-11-30-app-overhaul-v2-design.md` mục 3, 6, 8 (2D, 2E), `docs/superpowers/specs/2026-11-30-app-redesign-design.md` mục 7.3 (bộ câu hỏi 11 bước).

## Quyết định đã chốt (30/11/2026)
- Thứ tự: đợt 3 (AI Squat) → 2D → 2E. Mỗi đợt một nhánh: `ai-squat` (tách từ `overhaul-wave2`), sau đó `progress-2d`, `onboarding-2e`.
- Thiết bị thử: webcam laptop Windows; màn thử camera đã chạy được. `PoseLandmarkerResult.poseWorldLandmarks` có sẵn trong `mediapipe_vision` 0.5.0.
- AI mở từ màn ghi buổi tập (hàng bài có `HoTroAI`); kết quả điền số lần vào hiệp đang mở và lưu `KetQuaPhanTichAI` vào buổi đó.
- Clip xem lại: khung xương 3D xoay bằng kéo tay, lớp cơ tô màu theo bài, vẽ bằng `CustomPainter`. Không có hình người.
- Đồng ý dùng camera chỉ lưu trên máy (`flutter_secure_storage`). Không thêm bảng.
- Ngưỡng luật trong `assets/ai/squat_rules.json`.
- Đánh giá: chủ dự án tự tập trước webcam, nhập số đếm tay; app ghi CSV mỗi lần phân tích. Chưa đo thì báo cáo ghi `[CHƯA CÓ SỐ LIỆU]`.

## Mẫu cần theo
| Loại | Nguồn |
|---|---|
| Endpoint hội viên, 404/400 | `src/FitGym.Api/Features/Member/MemberWorkoutEndpoints.cs` |
| Service sở hữu buổi | `src/FitGym.Infrastructure/Features/Training/WorkoutLogService.cs` (`OwnedSessions`) |
| Test backend | `tests/FitGym.TrainingFunctionalTests`, `tests/FitGym.ApiFunctionalTests` (console, `Ensure`) |
| Camera, pose | `lib/features/pose/pose_camera_test_page.dart` |
| Giao diện | `lib/core/ui/` |
| Test Flutter | `test/workout_log_test.dart` (`MockClient`, `pump` khi có đồng hồ) |

## Đợt 3: AI Squat (nhánh `ai-squat`)

### Task 3.1: Lõi phân tích Dart thuần
- Tạo `lib/features/ai/pose_frame.dart`, `squat_metrics.dart`, `rep_counter.dart`, `squat_rules.dart`, `squat_analyzer.dart`; asset `assets/ai/squat_rules.json`.
- Lọc: bỏ khung có visibility khớp cần dùng < ngưỡng; trung bình trượt góc; thiếu khớp > 1 giây → trạng thái "Chưa thấy toàn thân".
- Đếm: đứng (> 160°) → xuống (< 110°) → đứng = 1 lần.
- Luật: SQ-DEPTH (min góc gối ≤ 100), SQ-TORSO (góc thân tại đáy ≤ 50), SQ-HEEL (gót nhấc > 1,5% chiều dài thân), SQ-TEMPO (xuống < 0,8 giây), SQ-FATIGUE (độ sâu lần cuối kém lần đầu > 15°). Hiện tối đa 2 lỗi theo số lần × mức độ, một dòng phần làm tốt.
- Test: `test/squat_analyzer_test.dart` với chuỗi khung tự sinh (5 lần sâu; lần nông; xuống nhanh; độ sâu giảm; dao động quanh ngưỡng không đếm đúp; đổi ngưỡng JSON đổi kết quả).
- Commit "Count squats and check form rules from pose landmarks".

### Task 3.2: API lưu kết quả
- `POST /api/member/training-sessions/{id}/analyses` `{ exerciseId, reps, confidence, note, modelVersion }` → 201. Người khác 404; confidence ngoài [0,1], reps < 0, bài không `HoTroAI` → 400. Không migration.
- `ExerciseLog` và DTO thêm `SupportsAi`.
- Test: Training + Api console.
- Commit "Store squat analysis summaries for a session".

### Task 3.3: Màn hình
- Tách `PoseStream` (camera + landmarker + FPS) từ màn thử camera, màn thử dùng lại.
- `ai_consent_page.dart`, `squat_live_page.dart`, `squat_result_page.dart`, `squat_replay_page.dart` (3D, kéo xoay, 0,5×/1×, Cơ bắp/Khung xương, dấu lỗi trên thanh thời gian).
- Màn ghi buổi tập: nút camera ở bài `supportsAi`; lưu → POST analyses, điền số lần vào hiệp đầu tiên chưa ✓.
- Lưu trên máy: tọa độ khớp (JSON) và `ai_eval.csv` trong thư mục hỗ trợ của app (`path_provider`), có nút xóa.
- Test widget: từ chối đồng ý; kết quả hiện thẻ lỗi; lưu gửi đúng body và điền số lần; vừa 360 px.
- Commit "Check squat form from the workout logger".

### Task 3.4: Kiểm tra và tài liệu
- `flutter analyze`, `flutter test`, console tests; chạy trên webcam, chủ dự án thử.
- Cập nhật `context.md` 7–8, `PROJECT_KNOWLEDGE_BASE.md`, `docs/AI_FORM_CHECK.md` (quyết định đồng ý, 3D).
- Commit "Document AI squat check".

## Đợt 2D: tab Tiến bộ (nhánh `progress-2d`)
- API: `GET /api/member/progress/summary?weeks=8`, `GET /api/member/exercises/{id}/history`, `GET /api/member/muscle-activity?days=7` (< 48 giờ vừa tập, 48–96 giờ hồi phục, > 96 giờ sẵn sàng).
- App: viết lại `progress_page` (số buổi, cột khối lượng tuần, kỷ lục, `BodyFigure` hồi phục; biểu đồ tự vẽ); chi tiết bài có "Lịch sử của bạn" và biểu đồ mức tạ.
- Test console + widget. Câu hỏi chi tiết giao diện hỏi chủ dự án trước khi bắt đầu đợt.

## Đợt 2E: bộ câu hỏi, chỉ số cơ thể, TDEE (nhánh `onboarding-2e`)
- API: `GET/PUT /api/member/onboarding` (ghi `HO_SO_TAP_LUYEN` và `HOI_VIEN.GioiTinh`, `NgaySinh`), `GET/POST /api/member/body-metrics` (`CHI_SO_CO_THE`); TDEE Mifflin-St Jeor × hệ số vận động, ghi "ước tính tham khảo", trích nguồn.
- App: 11 bước, mỗi câu một màn; bước cuối xem trước và áp dụng kế hoạch; "Hồ sơ tập luyện" trong Tài khoản sửa từng dòng; thẻ mời ở Trang chủ.
- Test console + widget.

## Rủi ro
| Rủi ro | Mức | Xử lý |
|---|---|---|
| Webcam đặt thấp, khớp bị che, FPS thấp | Cao | Báo "Chưa thấy toàn thân", bỏ khung tin cậy thấp, ghi FPS vào CSV |
| Ngưỡng chưa được huấn luyện viên xác nhận | Chắc chắn | Nhãn "Kết quả thử nghiệm" trên mọi màn AI và trong báo cáo |
| Cỡ mẫu đánh giá nhỏ (một người) | Cao | Báo cáo ghi đúng cỡ mẫu, không suy rộng |
| Ảnh webcam bị lật | Thấp | Góc tính không phụ thuộc trái/phải; chỉ lật khi vẽ |
