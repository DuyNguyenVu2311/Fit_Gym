# CLAUDE HANDOFF — Xác minh toàn bộ test và chốt commit cục bộ đợt WebP + Push-up AI

> Phối hợp 50/50 theo skill `work-with-claude`, kích hoạt đúng bộ skill bên Claude Code:
> - **Superpowers**: `verification-before-completion`.
> - **ECC**: `terminal-ops`, `conventional-commit-review`.
> - **Chung**: `ponytail` (mức `lite`), `quy-tac-viet-nghiem-ngat`.
> - Antigravity (khung trái) đang cài `.venv-ai-eval` (`opencv-python`, `mediapipe`) cho `tools/ai_eval/eval_video.py`, đã cập nhật `.gitignore` (loại `tools/visuals/raw/`, `.venv-ai-eval/`, `tools/ai_eval/videos_*/`) và đóng gói skill `work-with-claude`.
> - Claude Code (khung phải) rà soát toàn bộ bộ test và chốt commit cục bộ sạch trên nhánh `week9-qa`. Không `git push`.

## TASK
1. Chạy xác minh đầy đủ toàn bộ bộ test trước khi commit:
   - `flutter analyze`
   - `flutter test --no-pub` (toàn bộ suite, dự kiến 185+ ca PASS)
   - `python -m unittest discover -s tools/ai_eval -v` (17/17 PASS)
   - `dotnet build FitGym.sln` (nếu `FitGym.Api` đang khóa DLL thì chỉ chạy `dotnet build src/FitGym.Infrastructure` và ghi chú trong REPORT)
2. Rà `git status` và `git diff` để xác nhận không có file tạm, file video thô `tools/visuals/raw/*`, `.venv-ai-eval/*` hay thông tin nhạy cảm nào bị stage.
3. Tạo các commit cục bộ sạch trên nhánh `week9-qa` theo đúng quy ước lịch sử repo (`git log --no-merges --format=%s -10`: tiếng Anh, câu mệnh lệnh viết hoa chữ đầu, không prefix kiểu `feat:`, không dấu chấm cuối), tách gọn thành 3 commit:
   - Commit 1 (WebP motion + 8 ảnh PNG mới + script nén): `pubspec.yaml`, `exercise_infographic.dart`, `exercises_page.dart`, `exercise_detail_guide_test.dart`, `assets/exercise_motions/*`, `assets/exercise_visuals/*`, `tools/visuals/convert_to_webp.py`, `.gitignore`.
   - Commit 2 (Push-up AI analyzer + migration + offline AI eval tools): `assets/ai/pushup_rules.json`, `lib/features/ai/*`, `test/pushup_check_test.dart`, `test/squat_check_test.dart`, `test/workout_log_test.dart`, `src/FitGym.Infrastructure/Persistence/Migrations/20261211130000_ExercisePushupAi*`, `database/FitGym_schema.sql`, `tools/ai_eval/*`.
   - Commit 3 (Tài liệu thiết kế & hướng dẫn Gemini + graphify): `docs/superpowers/specs/2026-12-11-visuals-and-ai-eval-design.md`, `docs/GEMINI_VISUALS_GUIDE.md`, `docs/CLAUDE_HANDOFF.md`, `graphify-out/*`.
4. **KHÔNG** chạy `git push`.

## OWN
- Chỉ thao tác `git add` và `git commit` cục bộ trên nhánh `week9-qa` cho các file đã hoàn thiện trong 3 nhóm trên.

## NO-TOUCH
- Không sửa mã nguồn hay xóa bất kỳ file nào (trừ khi test fail thì dừng và báo ngay).
- Không `git push`.

## VERIFY
- `flutter analyze` → `No issues found`
- `flutter test --no-pub` → toàn bộ PASS (185+ ca)
- `python -m unittest discover -s tools/ai_eval -v` → 17/17 PASS
- `git log -n 4 --oneline` và `git status -s` (working tree sạch sau 3 commit)

## REPORT (≤ 10 dòng, format `terminal-ops`)
- Kết quả thực tế của `flutter analyze`, `flutter test --no-pub`, `tools/ai_eval` unittest
- Danh sách 3 mã commit ngắn và tiêu đề commit vừa tạo trên `week9-qa`
- Trạng thái `git status -s` sau commit
- Rủi ro hoặc mục chưa kiểm (1 dòng)
