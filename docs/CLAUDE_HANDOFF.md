# CLAUDE_HANDOFF — Bước 2: Kiểm chứng toàn bộ và chốt commit cục bộ nhánh `week9-qa`

**Skill kích hoạt bắt buộc:**
- `ponytail` (`lite`)
- `quy-tac-viet-nghiem-ngat`
- ECC: `terminal-ops`, `conventional-commit-review`
- Superpowers: `verification-before-completion`

## TASK

Thực hiện kiểm chứng đầy đủ sau đợt Phương án 1 (gỡ 3D `three_js`, đổi 5 bài tập, phủ 27/27 PNG cơ bắp) và tách thành **3 commit cục bộ sạch** trên nhánh `week9-qa` (tuyệt đối **KHÔNG** chạy `git push`):

1. Kiểm tra `.gitignore` cho `graphify-out/cache/`: nếu chưa bỏ qua thì chỉ stage các file kết quả `graphify-out/` đã được theo dõi (`GRAPH_REPORT.md`, `graph.json`, `graph.html`, `manifest.json`, `.graphify_*.json*`), **không** commit thư mục `graphify-out/cache/`.
2. Chạy toàn bộ bộ lệnh trong `## VERIFY` trước khi commit. Nếu có lệnh nào fail, báo rõ nguyên nhân và dừng trước khi commit.
3. Rà `git log --no-merges --format=%s -15` để giữ đúng quy ước thông điệp commit của repo (tiếng Anh mệnh lệnh viết hoa chữ đầu, không tiền tố `feat:`/`fix:`, không dấu chấm cuối) và tách thành 3 commit theo đúng thứ tự:
   - **Commit 1 (Gỡ 3D `three_js` và file chết):**
     `mobile/fit_gym_mobile/lib/`, `mobile/fit_gym_mobile/test/`, `mobile/fit_gym_mobile/integration_test/`, `mobile/fit_gym_mobile/test_driver/`, `mobile/fit_gym_mobile/assets/models/`, `mobile/fit_gym_mobile/pubspec.yaml`, `mobile/fit_gym_mobile/pubspec.lock`, `mobile/fit_gym_mobile/windows/flutter/generated_plugin_registrant.cc`, `mobile/fit_gym_mobile/windows/flutter/generated_plugins.cmake`.
   - **Commit 2 (Phương án 1: thay 5 bài tập trong DB, hướng dẫn và đủ 27/27 PNG cơ bắp):**
     `src/FitGym.Infrastructure/Persistence/Migrations/20261212090000_ExerciseSwapFive.cs`, `src/FitGym.Infrastructure/Persistence/Migrations/20261212090000_ExerciseSwapFive.Designer.cs`, `database/FitGym_schema.sql`, `docs/exercise-guides/guides.json`, toàn bộ thay đổi thêm/xóa trong `mobile/fit_gym_mobile/assets/exercise_visuals/`.
   - **Commit 3 (Báo cáo danh mục bài tập, hướng dẫn tạo ảnh/clip Gemini, minh chứng Playwright và cập nhật đồ thị):**
     `docs/BAO_CAO_DANH_MUC_BAI_TAP.md`, `docs/GEMINI_VEO_VIDEO_PROMPTS.md`, `docs/GEMINI_VISUALS_GUIDE.md`, `docs/HUONG_DAN_LAM_CLIP_AI_GEMINI.md`, `BaoCao/MinhChung_Tuan9/kiem_tra_infographic/pw_*.png`, các file đã theo dõi trong `graphify-out/`.
   - Lưu ý: `docs/CLAUDE_HANDOFF.md` giữ lại không cần commit hoặc commit ở Commit 3 sau khi ghi xong `## CLAUDE_HANDOFF_REPORT`.

## OWN
- Quyền chạy kiểm thử và tạo 3 commit cục bộ trên nhánh `week9-qa` cho các nhóm file liệt kê ở `## TASK`.
- Ghi `## CLAUDE_HANDOFF_REPORT` vào cuối `docs/CLAUDE_HANDOFF.md`.

## NO-TOUCH
- **KHÔNG** chạy `git push`, `git reset --hard`, `git checkout --`, hoặc sửa nội dung mã nguồn/tài liệu/ảnh (trừ trường hợp phát hiện lỗi cần báo lại trước).
- **KHÔNG** đụng `mobile/fit_gym_mobile/assets/exercise_motions/legExtension.webp` (đã commit trước đó; `latPulldown.webp` đã xóa).
- **KHÔNG** chạy các script `*-runtime-smoke.ps1` và `account-authorization-smoke.ps1` (gây ghi thêm dữ liệu vào DB).

## VERIFY
Chạy và ghi rõ kết quả từng lệnh:
1. `Set-Location mobile\fit_gym_mobile; flutter analyze` → `No issues found!`
2. `Set-Location mobile\fit_gym_mobile; flutter test --no-pub` → 100% PASS (ghi rõ số test, kỳ vọng `154/154`).
3. `dotnet test tests\FitGym.TrainingFunctionalTests --no-build` và `dotnet test tests\FitGym.ApiFunctionalTests --no-build` → PASS (nếu cần build vì vừa dọn thì chạy `dotnet build FitGym.sln` trước; lưu ý `FitGym.Api` đang chạy trên cổng 5202 nên ưu tiên `--no-build`).
4. 13 script contract `.ps1` trong `tests/` (loại trừ `*-runtime-smoke.ps1` và `account-authorization-smoke.ps1`) → 13/13 exit 0, PASS.
5. `python -m unittest discover -s tools/ai_eval -p "test_*.py"` → 17/17 OK.
6. Sau khi commit: `git log --oneline -5` và `git status --short`.

## REPORT
Ghi kết quả vào cuối file `docs/CLAUDE_HANDOFF.md` và in ra khung chat theo đúng mẫu sau để người dùng dán ngược về Antigravity:

```markdown
## CLAUDE_HANDOFF_REPORT
- **Vòng việc**: Bước 2 - Kiểm chứng và chốt 3 commit cục bộ nhánh week9-qa
- **Skill đã dùng**: ...
- **File đã sửa / tạo / xóa**:
  - ...
- **Thay đổi hành vi chính (UI / API / CSDL)**:
  - ...
- **Kết quả chạy thật (VERIFY)**:
  - `flutter analyze`: ...
  - `flutter test --no-pub`: ...
  - `.NET tests`: ...
  - `13 script contract .ps1`: ...
  - `tools/ai_eval unittest`: ...
  - `git log --oneline -5`: ...
- **Cần Antigravity kiểm tra tiếp**:
  - ...
- **Rủi ro / Chưa kiểm**:
  - ...
```

## CLAUDE_HANDOFF_REPORT
- **Vòng việc**: Bước 2 - Kiểm chứng và chốt 3 commit cục bộ nhánh week9-qa
- **Skill đã dùng**: ponytail (lite), quy-tac-viet-nghiem-ngat, terminal-ops, conventional-commit-review, verification-before-completion
- **File đã sửa / tạo / xóa**:
  - Không sửa mã nguồn, tài liệu hay ảnh. Chỉ `git add` / `git commit` và ghi mục này vào `docs/CLAUDE_HANDOFF.md`.
  - `8932186`: 20 file trong `mobile/fit_gym_mobile` (`lib/`, `test/`, `integration_test/`, `test_driver/`, `assets/models/`, `pubspec.*`, `windows/flutter/generated_plugin*`).
  - `2695523`: migration `20261212090000_ExerciseSwapFive` (2 file), `database/FitGym_schema.sql`, `docs/exercise-guides/guides.json`, `assets/exercise_visuals/` (thêm 10 PNG, xóa 2 PNG).
  - `20f5427`: 4 tài liệu trong `docs/`, 5 ảnh `BaoCao/MinhChung_Tuan9/kiem_tra_infographic/pw_*.png`, 8 file đã theo dõi trong `graphify-out/`.
- **Thay đổi hành vi chính (UI / API / CSDL)**:
  - Không có thay đổi mới trong vòng này; 3 commit chốt lại phần đã làm ở các vòng trước (gỡ mô hình 3D, thay 5 bài tập, đủ ảnh cơ).
  - `exercise_infographic.dart` (map 27 bài mới) và `exercise_detail_guide_test.dart` nằm ở commit `8932186` vì handoff xếp cả `lib/` và `test/` vào Commit 1.
  - Đủ ảnh cơ: 27/27 `motion` trong `guides.json` có ít nhất một file `<motion>_*.png` trong `assets/exercise_visuals/`.
- **Kết quả chạy thật (VERIFY)**:
  - `flutter analyze`: No issues found!
  - `flutter test --no-pub`: 154/154 PASS
  - `.NET tests`: hai project là console app (`OutputType Exe`), nên `dotnet test --no-build` thoát 0 mà không chạy kịch bản nào. Chạy bằng `dotnet run -c Release`: `FitGym.TrainingFunctionalTests` PASS (exit 0), `FitGym.ApiFunctionalTests` PASS (exit 0, có dọn fixture)
  - `13 script contract .ps1`: 13/13 exit 0
  - `tools/ai_eval unittest`: 17/17 OK
  - `git log --oneline -5`: `20f5427`, `2695523`, `8932186`, `b1e52c9`, `8dc6e5e`; `git status --short`: còn `M docs/CLAUDE_HANDOFF.md` và `?? graphify-out/cache/`
- **Cần Antigravity kiểm tra tiếp**:
  - Quyết định thêm `graphify-out/cache/` vào `.gitignore` (hiện chưa bỏ qua, chưa commit).
  - Có commit `docs/CLAUDE_HANDOFF.md` hay không.
- **Rủi ro / Chưa kiểm**:
  - Chưa `dotnet build FitGym.sln` bản Debug vì `FitGym.Api` đang chạy và khóa DLL; các bài test .NET chạy trên bản Release. Chưa push.
