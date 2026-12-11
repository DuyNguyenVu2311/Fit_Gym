# Nhật ký phiên làm việc với Claude Code, đêm 10/12 sang 11/12/2026

Nhánh `week9-qa`, commit gốc `053c96f`. Mọi thay đổi trong phiên **chưa commit**.

## 1. Cập nhật Claude Code (không thành công)

- Lệnh: `npm install -g @anthropic-ai/claude-code`.
- Kết quả: lỗi `EBUSY` (mã thoát 14). File `claude.exe` trong `C:\Users\Admin\AppData\Roaming\npm\node_modules\@anthropic-ai\claude-code\...` bị khóa vì phiên Claude Code đang chạy chính file đó.
- Cách làm: thoát hết Claude Code, mở PowerShell riêng, chạy lại lệnh trên, kiểm tra bằng `claude --version`.
- Chưa kiểm tra thư mục tạm `.claude-code-*` mà npm có thể để lại trong `node_modules\@anthropic-ai\`.

## 2. Rà soát trạng thái dự án trước khi làm tiếp

Nguồn đã đọc: `git status`, `git diff`, `git diff --cached`, `docs/KE_HOACH_INFOGRAPHIC_BAI_TAP.md`, `AGENTS.md`, `context.md` mục 7. Thư mục `.antigravity` không tồn tại. Việc phối hợp với Antigravity ghi trong `AGENTS.md` và kế hoạch infographic.

Phần việc đang dở tìm thấy (làm từ 10/12, trước phiên này):

| Nhóm việc | File chính | Trạng thái khi rà |
|---|---|---|
| Chỉ hội viên đăng nhập app: QuanLy/NhanVien hoặc tài khoản không có `HOI_VIEN` bị trả 403 ở `/api/auth/login`, bị từ chối ở `/api/auth/refresh` | `src/FitGym.Api/Features/Member/MemberEndpoints.cs` (`IsMemberOnlyAsync`), `lib/core/network/api_client.dart`, `tests/FitGym.ApiFunctionalTests/Program.cs` | Xong, theo `context.md` test PASS |
| Hình người 3D dùng `three_js` và mô hình `human-muscle-rig.lite.glb` (CC BY 4.0, ghi công trong `main.dart` qua `LicenseRegistry`) | `lib/core/ui/figure_real.dart`, `figure3d.dart`, `exercise_motions.dart`, `assets/models/` | Xong, còn 1 cảnh báo analyze |
| Thẻ infographic bài tập: 3 badge, ảnh cơ bắp 2 pha, các bước, lỗi thường gặp, hít thở, bảng hiệp/lần | `lib/core/ui/exercise_infographic.dart`, `exercises_page.dart:648` | Đã gắn vào màn chi tiết bài tập |
| Hướng dẫn bài tập trong CSDL | Migration `20261209183705_ExerciseGuideLegExtension`, `20261210035759_ExerciseGuideHammerCurlGrip`; `database/FitGym_schema.sql` (19 migration); `docs/exercise-guides/guides.json` | Chưa commit |
| Báo cáo tuần 8 | `BaoCao/BÁO CÁO TUẦN 8.docx` sửa; file "5 NỘI DUNG GVHD" bị xóa; thêm "5 NỘI DUNG" và "8.1" | Chưa commit |

Vấn đề phát hiện khi rà:

1. `flutter analyze` còn 1 cảnh báo `unused_field`: hằng `_prop` ở `figure3d.dart:914`.
2. `pubspec.yaml` khai `- assets/exercise_visuals/` hai lần (dòng 94 và 95).
3. 4 ảnh trùng từng byte với bản tách pha (đối chiếu bằng `md5sum`):

   | File thừa | Trùng với | md5 |
   |---|---|---|
   | `squat.png` | `squat_stretch.png` | `2e3f74bd…` |
   | `barbellBenchPress.png` | `barbellBenchPress_stretch.png` | `8662a9f1…` |
   | `latPulldown.png` | `latPulldown_contract.png` | `6a1ad9ef…` |
   | `legExtension.png` | `legExtension_contract.png` | `cd4d3a5e…` |

   Hàm `musclePhaseImages` (`exercise_infographic.dart:36`) chỉ dùng `<motion>.png` khi bài không có ảnh `_stretch` hoặc `_contract`. Cả 4 bài đều có ảnh pha, nên 4 file trên không bao giờ được tải.
4. `context.md` ghi `flutter test` 172/173, có 1 case trong `exercise_detail_guide_test.dart` chưa qua.

## 3. Thay đổi đã làm trong phiên

| # | Thay đổi | File |
|---|---|---|
| 1 | Xóa dòng `static const _prop = Color(0xFF6B665D);`. Màu thiết bị nay lấy từ `_kindColor` theo `PropKind`. Đã tìm bằng grep: không chỗ nào khác dùng `_prop`. | `mobile/fit_gym_mobile/lib/core/ui/figure3d.dart` |
| 2 | Xóa dòng `- assets/exercise_visuals/` thứ hai | `mobile/fit_gym_mobile/pubspec.yaml` (chỉ bản trong thư mục làm việc, không đụng phần đã `git add`) |
| 3 | Xóa 4 ảnh trùng ở bảng mục 2, giảm khoảng 4,6 MB asset. Còn lại 5 ảnh: `barbellBenchPress_stretch.png`, `latPulldown_contract.png`, `legExtension_contract.png`, `legExtension_stretch.png`, `squat_stretch.png` | `mobile/fit_gym_mobile/assets/exercise_visuals/` |
| 4 | Thêm một gạch đầu dòng "Dọn trước khi commit (11/12/2026)" ghi các thay đổi và kết quả chạy thật | `context.md` mục 7.5 |
| 5 | Tạo thư mục minh chứng, lưu 1 ảnh chụp màn hình | `BaoCao/MinhChung_Tuan9/kiem_tra_infographic/legExtension_pha_co.png` |
| 6 | Tạo file này | `docs/NHAT_KY_PHIEN_11_12_2026.md` |

## 4. Kiểm chứng (lệnh đã chạy và kết quả thật)

| Lệnh | Kết quả |
|---|---|
| `flutter analyze` (trước khi xóa `_prop`) | 1 issue: `unused_field` ở `figure3d.dart:914` |
| `flutter analyze` (sau khi xóa `_prop`) | No issues found |
| `flutter test test/exercise_detail_guide_test.dart` | 6/6 PASS |
| `flutter pub get` (sau khi sửa pubspec) | Không lỗi |
| `flutter analyze` (sau toàn bộ thay đổi) | No issues found |
| `flutter test` (toàn bộ) | 173/173 PASS |
| `flutter build web` | Built `build\web`, không lỗi |

Kiểm tra giao diện bằng `playwright-cli` trên bản web:

- Môi trường: API chạy bằng `dotnet run --project src/FitGym.Api --launch-profile http` (cổng 5202, CORS `AllowAnyOrigin` ở `src/FitGym.Api/Program.cs`). Bản web phục vụ bằng `python -m http.server 8090` trong `build/web`.
- Tài khoản: `hoivien_mau`, dữ liệu mẫu do `tools/FitGym.SampleData` tạo trên DB dev.
- Các bước và kết quả:
  1. Đăng nhập thành công, thấy 5 tab: Hôm nay, Tập luyện, Tiến bộ, Thư viện, Tôi.
  2. Thư viện có 27 bài. Mở "Leg Extension": badge "Cơ chính: Đùi trước" và "Isolation", nút "Pha duỗi cơ" và "Pha co cơ".
  3. Bấm "Pha co cơ": `legExtension_stretch.png` và `legExtension_contract.png` đều trả 200. Ảnh chụp lưu ở mục 3, dòng 5.
  4. Tìm "Lat", mở "Lat Pulldown": chỉ hiện nhãn "Pha co cơ", `latPulldown_contract.png` trả 200. Như vậy việc xóa `latPulldown.png` không ảnh hưởng.
  5. Console: 0 lỗi, 0 cảnh báo.
- Sau khi kiểm tra đã đóng trình duyệt. Hai server nền (API 5202, web 8090) dừng khi phiên Claude Code khởi động lại.

## 5. Việc chưa làm và rủi ro

- Chưa commit. Thay đổi nằm lẫn với phần đã `git add` từ trước (các file có trạng thái `MM`: `pubspec.yaml`, `figure3d.dart`, `exercise_motions.dart`, `PROJECT_KNOWLEDGE_BASE.md`, 2 file `windows/flutter/generated_*`). Trước khi commit cần `git add` lại để phần đã add và chưa add khớp nhau.
- Bản đã `git add` của `pubspec.yaml` vẫn ghi chú mô hình cũ `male_base_mesh.glb`. Bản trong thư mục làm việc đã đổi sang `human-muscle-rig.lite.glb`.
- 4 ảnh đã xóa chưa từng được git theo dõi, không khôi phục được từ git. Nội dung giống hệt vẫn còn trong các file `_stretch`/`_contract` cùng tên bài.
- Chưa kiểm tra trên giao diện: Squat, Barbell Bench Press, app Windows. Theo `docs/KE_HOACH_INFOGRAPHIC_BAI_TAP.md` mục 2, kiểm tra trên Windows là phần của Antigravity.
- Còn thiếu ảnh cơ bắp cho 4 bài trong đợt 1: Dumbbell Biceps Curl, Leg Press, Seated Cable Row, Cable Triceps Pushdown (phần của Antigravity).
- Chưa chạy lại test .NET, script `.ps1`, `.cjs` trong phiên này. Thay đổi của phiên không chạm code .NET.
- Chưa chạy `graphify update .` như `AGENTS.md` yêu cầu khi sửa nhiều file mã nguồn.
- Rà soát cuối do chính người sửa làm, không có reviewer độc lập.
