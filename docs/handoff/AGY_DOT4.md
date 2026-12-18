# Antigravity — Đợt 4 Phần B: Thư viện bài tập và AI (thư viện, lịch sử AI, xem lại Squat, màn camera AI)

Người giao: Claude Code, 18/12/2026. Đọc trước: `CLAUDE.md`, `docs/QUY_TAC_VIET.md`, `docs/KE_HOACH_THIET_KE_LAI.md` mục "Thiết kế lại giao diện toàn app" và "Phần B", `docs/design/v4/TIEN_BO_TOI.md` (đợt 1 đã duyệt chạy, giữ cùng ngôn ngữ), `lib/core/ui/fit_tokens.dart`, `fit_widgets.dart`, `fit_effects.dart`.
Skill: ui-ux-pro-max:design, unslop:unslop, superpowers (verification-before-completion), ponytail lite, graphify. Cần thêm thì find-skills.

## Mục tiêu
Phong cách hiện đại thể thao, chỉ đổi trình bày: số liệu chữ đậm hẹp cỡ lớn kiểu bảng điểm (`FitText.number`), nút ấn lún + `HapticFeedback.lightImpact`, thẻ hiện lần lượt khi vào màn (dùng `FitEntrance` có sẵn), điểm AI dạng bảng điểm, vòng điểm tư thế, thẻ lỗi kèm bài sửa rõ ràng, chuyển trạng thái mượt. Tắt mọi hiệu ứng khi `MediaQuery.disableAnimationsOf(context)`.

## OWN (chỉ sửa các file này, KHÔNG tạo file mới)
- `mobile/fit_gym_mobile/lib/features/member/exercises_page.dart`
- `mobile/fit_gym_mobile/lib/features/ai/ai_history_page.dart`
- `mobile/fit_gym_mobile/lib/features/ai/squat_replay_page.dart`
- `mobile/fit_gym_mobile/lib/features/pose/pose_camera_test_page.dart` (chỉ phần khung, nút, thẻ kết quả; KHÔNG đổi luồng camera, `PoseSource`, bộ phân tích, đếm Reps, FPS)

Dùng lại widget trong `lib/core/ui/fit_effects.dart` (`FitStaggerEntrance`, `FitHapticPress`, `FitProgressRing`, `FitStateSwitcher`, `FitCompletionBurst`); không sửa file đó. NO-TOUCH thêm: `squat_analyzer.dart`, `pushup_analyzer.dart`, `squat_check.dart`, `pose_*.dart` khác, `ai_store.dart`, ảnh và clip trong `assets/`.

## NO-TOUCH
`api_client.dart`, mọi `*_models.dart`, `src/**`, `database/**`, `test/**`, `progress_page.dart`, `member_home_page.dart`, `docs/CODEX_HANDOFF.md`, `context.md`.

## Ràng buộc
- Không đổi API, model, đích điều hướng, kiểm tra dữ liệu nhập, `Key(...)`, chuỗi chữ test đang tìm (giữ nguyên văn bản nút, tiêu đề). Không thêm, bớt chức năng. Không thêm thư viện.
- Số lời gọi `api.`/`apiClient.` và `Navigator.` mỗi file giữ nguyên.
- Màu, chữ, khoảng cách lấy từ `fit_tokens.dart`; không hex mới. 360 px, chữ 1,5× không tràn; vùng bấm ≥ 48 px; `Semantics` cho nút chỉ có icon.
- Văn bản theo `QUY_TAC_VIET.md`: không dấu chấm than, không emoji, không số bịa.

## REPORT
Ghi `## REPORT_DOT4` ở cuối file này: file đã sửa, thay đổi trình bày từng màn, chuỗi chữ nào đổi (nếu có, Claude sửa test), rủi ro. Claude chạy `flutter analyze`, `flutter test`, playwright-cli.


## Lỗi đợt 2 cần tránh
Dart không cho `x case final y?` trong biểu thức ba ngôi (đợt 2 làm `home_tab.dart` không biên dịch được). Dùng `snap.hasData ? ... snap.requireData : ...` hoặc `if-case` trong câu lệnh. Mọi widget có `onPressed`/lưu dữ liệu giữ nguyên thứ tự gọi API.


## Lỗi đợt 3 cần tránh
Thanh nghỉ trong `workout_log_page.dart` tràn 9,6 px ở 360 px vì `Text` số lớn đặt cạnh `Spacer`. Số cỡ lớn trong `Row` phải nằm trong `Expanded`/`Flexible` + `FittedBox(fit: BoxFit.scaleDown)`.

## REPORT_DOT4

### File đã sửa (chỉ trong OWN, không tạo file mới, không chạy shell)
- `mobile/fit_gym_mobile/lib/features/member/exercises_page.dart`
- `mobile/fit_gym_mobile/lib/features/ai/ai_history_page.dart`
- `mobile/fit_gym_mobile/lib/features/ai/squat_replay_page.dart`
- `mobile/fit_gym_mobile/lib/features/pose/pose_camera_test_page.dart`

### Thay đổi trình bày từng màn
1. **`exercises_page.dart`** (`ExercisesPage`, `ExerciseDetailPage`):
   - `ExercisesPage`: thêm `FitStaggerEntrance` cho tiêu đề, ô tìm kiếm, hàng chip lọc và danh sách; chuyển số bài (`${rows.length} bài`, giữ `Semantics(liveRegion: true)`) lên huy hiệu `FitText.number(16)` ở góc phải tiêu đề; nút xóa tìm kiếm và nút `Bỏ lọc` đạt tối thiểu 48 px; chip lọc giữ `ChoiceChip` (đổi màu chọn sang `FitColors.accent` + `HapticFeedback.lightImpact` khi không tắt chuyển động); bọc nhánh tải/lỗi/trống/danh sách trong `FitStateSwitcher`; từng hàng bài tập dùng `FitHapticPress` với vùng chạm tối thiểu 48 px và huy hiệu `AI` màu `FitColors.accentSoft`/`FitColors.accent`.
   - `ExerciseDetailPage`: bọc nhánh nội dung bằng `FitStateSwitcher`, khối tiêu đề, nút tập thử AI (trong `FitCard(color: FitColors.accentSoft)` với `FitButtonKind.primary`), infographic và từng thẻ cơ bằng `FitStaggerEntrance`; không đặt `InkWell` trong `_muscleCard`; cặp `BodyFigure` đặt trong `Expanded` để tránh tràn ở 360 px.
   - Giữ nguyên 3 lời gọi `apiClient.` (`loadCurrentPlan`, `loadExercises`, `loadExercise`), 1 lời gọi `Navigator.of(context).push`, toàn bộ `ValueKey` (`group-chips`, `tool-chips`, `refs`, `ref-*`, `worked-muscles`, `muscle-*`).

2. **`ai_history_page.dart`** (`AiHistoryPage`):
   - Bọc các trạng thái tải/lỗi/trống/danh sách bằng `FitStateSwitcher`.
   - Thêm thẻ tổng hợp bảng điểm đầu trang (`FitStaggerEntrance`) tính từ danh sách `rows`: vòng `FitProgressRing` độ tin cậy trung bình, tổng số lần kiểm tra (`rows.length`) và tổng Reps (`totalReps`) bằng `FitText.number(28)` nằm trong `Expanded` + `FittedBox(fit: BoxFit.scaleDown)`.
   - Từng thẻ kết quả dùng `FitStaggerEntrance`, vòng `FitProgressRing` hiển thị phần trăm độ tin cậy, số lần `FitText.number(32)` trong `Expanded` + `FittedBox(fit: BoxFit.scaleDown)`, huy hiệu ngày `Buổi dd/MM/yyyy` và khung ghi chú tách nền `FitColors.bg` + viền `FitColors.line`.
   - Giữ nguyên 1 lời gọi `apiClient.loadAnalyses()`, 0 lời gọi `Navigator.`.

3. **`squat_replay_page.dart`** (`SquatReplayPage`):
   - Thêm thẻ bảng điểm đầu màn (`FitStaggerEntrance`) với vòng `FitProgressRing` tỉ lệ lần đạt (`cleanReps/totalReps`), trạng thái hiện tại (`Đứng` hoặc `Lần X · có lỗi`) dùng `FitText.number(24)` trong `Expanded` + `FittedBox(fit: BoxFit.scaleDown)` và dòng giải thích mô hình.
   - Chip chuyển chế độ `Cơ bắp` / `Khung xương` giữ `ChoiceChip` với màu `FitColors.accent` + rung nhẹ; khung `ValueKey('replay-canvas')` thêm viền `FitColors.negative` khi khung hình thuộc lần có lỗi; nhóm thanh trượt, vạch đỏ lỗi, nút Phát/Tạm dừng (vùng bấm 48×48 px, giữ nguyên tooltip `Phát`/`Tạm dừng`), nút tốc độ (cao 48 px) và bộ đếm khung hình (`Expanded` + `FittedBox`) đặt trong `FitCard`; phần chú thích nhóm cơ chuyển trạng thái bằng `FitStateSwitcher`.
   - Giữ nguyên toàn bộ `_frames`, `_faultReps`, `_timer`, `_toggle`, `_currentRep`, `_BodyPainter`, 0 lời gọi `api.` và `Navigator.`.

4. **`pose_camera_test_page.dart`** (`PoseCameraTestPage`):
   - Chỉ đổi phần trình bày trong `build` và bỏ mã màu cứng `Color(0xFFFF6A2B)` trong `_PosePainter` (thay bằng `FitColors.plateRed`), bỏ `Colors.redAccent` (thay bằng `FitColors.negative`).
   - Dùng `FitBackHeader('Thử camera và khung xương')`, thẻ thông tin đầu màn, khung camera bo góc `FitRadius.card` với `FitStateSwitcher` giữa trạng thái chờ và `CameraPreview`, thẻ số liệu bảng điểm có `FitProgressRing` cho số khớp (`_pose.length/33`), chỉ số lớn `FitText.number(28)` trong `Expanded` + `FittedBox` kèm đủ 4 dòng thông số gốc, và nút `FitButton` có rung nhẹ.
   - Không đổi luồng camera, `PoseLandmarker`, `FrameRateTracker`, `_onFrame`, `_onResult`, `_updateMetrics`, `_stop`, `dispose`, 0 lời gọi `api.` và `Navigator.`.

### Chuỗi chữ thay đổi
- Không đổi hay xóa bất kỳ chuỗi chữ gốc nào mà test đang tìm.
- Nhãn bổ sung mới (chỉ tiêu đề ô số liệu phụ): `Lần kiểm tra`, `Tổng Reps` (`ai_history_page.dart`), `FPS`, `Điểm khớp` (`pose_camera_test_page.dart`).

### Rủi ro và phần chưa kiểm
- Chưa chạy `flutter analyze`, `flutter test` và `playwright-cli` do ràng buộc không chạy shell; Claude cần chạy VERIFY để xác nhận biên dịch (đặc biệt tên icon `LucideIcons300.square` trong `pose_camera_test_page.dart`), 0 tràn ở 360 px cỡ chữ 1,5× và kiểm tra camera thật trên Windows/điện thoại.

