# Thiết kế: Bộ ảnh 27 bài × 2 pha, chuyển động WebP từ Gemini Veo và đánh giá AI (Squat + Push-up)

Ngày chốt: 11/12/2026 (nhánh `week9-qa`).

## 1. Mục tiêu
1. Hoàn thiện bộ ảnh 3D cơ bắp giải phẫu đủ **2 pha** (`_stretch.png` và `_contract.png`) cho toàn bộ **27 bài tập** (`mobile/fit_gym_mobile/assets/exercise_visuals/`, 54 ảnh chuẩn `960×720`, nền `#141518`, cơ chính đỏ, cơ phụ cam, không chữ/watermark). Hiện có 12 ảnh (11/27 bài), cần bổ sung 42 ảnh.
2. Thử nghiệm (spike) thay mô hình 3D `three_js` bằng **clip chuyển động WebP động lặp mượt** tạo từ **Gemini Veo** (bắt đầu từ bài `Leg Extension` có sẵn 2 ảnh đầu–cuối). Nếu đạt chất lượng và dung lượng hợp lý, nhân rộng sang các bài còn lại; bài chưa có `.webp` tự lùi về `ExerciseFigure3D`.
3. Hoàn thiện đánh giá AI cho **2 bài: `Squat` và `Push-up`** theo quy trình kết hợp (chấm offline trên video quay sẵn để hiệu chỉnh ngưỡng → xác nhận trực tiếp trên app Windows qua webcam), có trích dẫn chuẩn IEEE từ **WHO (2020)** cho khuyến nghị tần suất/khối lượng vận động và **NSCA / ACSM / ACE / Myer et al. (2014) / Schoenfeld (2010) / Cogley et al. (2005) / Gouvali & Boudolos (2005)** cho quy ước góc khớp và mã lỗi.

## 2. Phương án kỹ thuật đã chọn
- **Định dạng chuyển động trong app**: chọn **WebP động** (`assets/exercise_motions/<motion>.webp`) phát trực tiếp bằng `Image.asset` của Flutter trên Windows, Web và Android (không thêm plugin video native, tránh lệch codec giữa nền tảng). Nhược điểm: dung lượng lớn hơn MP4, kiểm soát bằng cách xuất ở `640×480` hoặc `720×540`, 15–20 fps, nén lossy chất lượng 75–80 (mục tiêu ≤ 1,5 MB/bài).
- **Lõi phân tích `Push-up`**: giữ cùng kiến trúc Dart thuần với `SquatAnalyzer`, đặt ngưỡng trong `assets/ai/pushup_rules.json` (có trường `version` để theo dõi vòng hiệu chỉnh). 5 mã lỗi:
  - `PU-DEPTH`: khuỷu tay ở đáy không gập đủ sâu (góc khuỷu thấp nhất > 100°, tham chiếu ACE/NSCA: ngực gần sát sàn, khuỷu khoảng 90°).
  - `PU-SAG`: hông võng xuống khỏi đường thẳng vai–hông–cổ chân (góc thân người < 160° theo chiều võng).
  - `PU-PIKE`: mông đẩy cao khỏi đường thẳng vai–hông–cổ chân (góc thân người < 160° theo chiều gập lên).
  - `PU-TEMPO`: hạ người quá nhanh (< 0,7 giây).
  - `PU-FATIGUE`: độ sâu giảm rõ từ nửa đầu sang nửa cuối hiệp (chấm theo hiệp).
- **Quy trình đánh giá AI kết hợp**:
  - Bước 1: quay video 1 lần (`Squat` 17 hiệp, `Push-up` 15 hiệp) + gán nhãn tay vào `nhan_tay.csv`.
  - Bước 2: chạy `tools/ai_eval/eval_video.py` (MediaPipe Pose offline) + `cham_diem.py` (tính số đếm đúng, MAE, Precision, Recall, F1) để hiệu chỉnh ngưỡng (vòng 1).
  - Bước 3: chạy xác nhận qua webcam trên app Windows (vòng 2), đối chiếu `KET_QUA_PHAN_TICH_AI`, xuất `BaoCao/MinhChung_Tuan9/09_ket_qua_AI.md`.

## 3. Phân công 50/50 theo thế mạnh (Zero File Conflict)
- **Antigravity (đa phương tiện, Python/MediaPipe pipeline, Playwright/Windows QA)**:
  - `docs/GEMINI_VISUALS_GUIDE.md` (42 prompt ảnh 2 pha + hướng dẫn Veo).
  - `tools/visuals/convert_to_webp.py` (chuyển MP4 Veo → WebP động ping-pong lặp mượt).
  - Sinh bổ sung ảnh PNG trong `assets/exercise_visuals/` khi hết hạn mức 429, kiểm định trực quan 960×720.
  - `tools/ai_eval/eval_video.py`, mở rộng `tools/ai_eval/cham_diem.py`, viết `tools/ai_eval/KICH_BAN_PUSHUP.md` và `tools/ai_eval/NGUON_THAM_CHIEU.md`.
  - Kiểm chứng cuối trên Flutter Web (`playwright-cli`) + Windows app, cập nhật `context.md` và `graphify update .`.
- **Claude Code (Flutter/Dart kiến trúc, thuật toán góc khớp, EF Core migration, test suite)**:
  - `mobile/fit_gym_mobile/pubspec.yaml` (đăng ký `assets/exercise_motions/`).
  - `mobile/fit_gym_mobile/lib/core/ui/exercise_infographic.dart` + `exercises_page.dart`: widget `ExerciseMotionVisual` ưu tiên phát `<motion>.webp`, fallback `ExerciseFigure3D`.
  - `mobile/fit_gym_mobile/assets/ai/pushup_rules.json`, `lib/features/ai/pushup_analyzer.dart`, mở rộng `squat_check.dart` (hỗ trợ cả `Squat` và `Push-up`), nối nút AI trong `workout_log_page.dart` / `exercises_page.dart`.
  - Migration bật `HoTroAI = 1` cho `Push-up` trong `BAI_TAP` + cập nhật `database/FitGym_schema.sql`.
  - Test: `test/pushup_check_test.dart`, cập nhật `test/exercise_detail_guide_test.dart`, chạy `flutter analyze`, `flutter test --no-pub`, `dotnet build FitGym.sln`.
