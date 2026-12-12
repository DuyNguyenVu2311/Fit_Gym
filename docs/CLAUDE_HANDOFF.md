# CLAUDE_HANDOFF — Đợt tổng lực: 6 quyết định QA + hạ tầng 27 bài (54 PNG + 27 clip AI)

**Skill kích hoạt bắt buộc:**
- `ponytail` (`lite`)
- `quy-tac-viet-nghiem-ngat`
- `work-with-claude`
- `gym-motion-clip` (`C:\Users\Admin\.gemini\config\skills\gym-motion-clip\SKILL.md`)
- Superpowers: `using-superpowers`, `test-driven-development`, `verification-before-completion`
- ECC: `terminal-ops`, `flutter-dart-code-review`, `python-testing`
- UI/UX: `unslop`, `ui-ux-pro-max`

## TASK

Chủ dự án đã chốt toàn bộ **6 quyết định QA** (qua `/grill-me`) gộp cùng đợt hoàn thiện 27 bài. Antigravity đang chạy song song việc cập nhật `squat_rules.json` / `pushup_rules.json` (`setupHint`, `retryHint`) và sinh 26 PNG pha thứ 2. Claude Code thực hiện gọn 6 hạng mục sau (Zero File Conflict):

1. **Mục 1 — Hướng dẫn đặt máy AI theo từng bài (`mobile/fit_gym_mobile/lib/features/ai/squat_check.dart` + parser config liên quan):**
   - Hợp đồng JSON (Antigravity sẽ ghi vào `assets/ai/squat_rules.json` và `assets/ai/pushup_rules.json`):
     - Khóa mới ở gốc JSON: `"setupHint": "..."`, `"retryHint": "..."` (có fallback mặc định an toàn nếu JSON chưa có khóa để test không vỡ khi chạy song song).
   - Thay chuỗi viết cứng ở `squat_check.dart:185` (màn chuẩn bị đặt máy) và `squat_check.dart:494` (màn kết quả 0 lần) bằng `setupHint` và `retryHint` đọc từ file config của bài đang mở (`Squat` hoặc `Push-up`).

2. **Mục 2 (Phương án A) — Cảnh báo kế hoạch hụt bài ở Tab `Tập luyện` (`mobile/fit_gym_mobile/lib/features/member/schedule_page.dart`):**
   - Khi kế hoạch `DangApDung` có buổi tập bị hụt bài (ví dụ số bài thực tế < 4 ở buổi >= 45 phút hoặc phát hiện buổi ít bài bất thường do danh mục bài tập vừa cập nhật), hiển thị 1 thẻ thông báo gọn (`unslop`, `quy-tac-viet-nghiem-ngat`) kèm nút **"Đề xuất kế hoạch mới"** gọi lại luồng đề xuất kế hoạch sẵn có. Không sửa ngầm CSDL bằng migration.

3. **Mục 3, 4, 5, 6 — Tinh chỉnh màn Chi tiết bài tập (`mobile/fit_gym_mobile/lib/core/ui/exercise_infographic.dart` & `exercises_page.dart`):**
   - **Mục 3 + 4 (Ô `"Dụng cụ"`):** ô badge `"Dụng cụ"` ở hàng 3 badge đầu trang nhận nhãn ngắn đồng bộ từ `equipmentLabels` (`onboarding_models.dart:29`, ví dụ `"Cáp kéo"`, `"Thanh đòn"`, `"Tạ đơn"`, `"Máy tập"`, `"Tay không"`) và bỏ giới hạn `maxLines: 2` (dùng `softWrap: true`); chuỗi chi tiết đầy đủ từ `guide.equipment` (`"Máy kéo cáp, dây thừng"`) giữ ở dòng phụ đề dưới tên bài và mục `Chuẩn bị`.
   - **Mục 5 (`Compound` / `Isolation` / `Core` & `Face Pull`):** giữ nguyên nhãn tiếng Anh chuyên ngành `Compound`, `Isolation`, `Core` theo `AGENTS.md`; chuyển `'facePull'` ra khỏi tập `_isolation` (`exercise_infographic.dart:25`) để xếp loại **`Compound`** (đa khớp vai + khuỷu, nguồn NSCA).
   - **Mục 6 (`ExerciseMotionVisual` + Ảnh 2 pha):** giữ cả clip WebP trên đầu và thẻ ảnh 2 pha bên dưới; thêm `gaplessPlayback: true` trên `Image.asset`, gắn 1 nhãn góc nhỏ gọn (`Chuyển động minh họa`) ở góc trên trái khung clip (không che chủ thể), bổ sung `Semantics` tiếng Việt; bảo đảm nút chuyển `Pha duỗi cơ | Pha co cơ` có vùng chạm tối thiểu `44×44px` và độ tương phản `>= 4.5:1` (`ui-ux-pro-max`).

4. **Mục 7 + Mô hình cơ trên Tab `Hôm nay` (`mobile/fit_gym_mobile/lib/features/member/plan_preview_page.dart`, `home_tab.dart`, `progress_page.dart`):**
   - **Hồ sơ `"Chỉ tay không"`:** ở `plan_preview_page.dart`, nếu hồ sơ có danh sách dụng cụ trống (`Chỉ tay không`), hiển thị 1 dòng lưu ý trung thực rằng thư viện 27 bài hiện ưu tiên thiết bị phòng gym (chỉ có 2 bài hoàn toàn tay không là `Push-up` và `Plank`).
   - **Tab `Hôm nay` (`home_tab.dart`) & Sơ đồ hồi phục chi tiết (dùng chung widget với `progress_page.dart`):**
     - Trên thẻ buổi tập hôm nay ở `home_tab.dart`, hiển thị rõ **các nhóm cơ mục tiêu của buổi hôm nay** (từ danh sách bài của buổi) và thêm 1 nút gọn **"Xem hồi phục nhóm cơ"**.
     - Khi bấm mở bottom sheet (dùng lại dữ liệu từ API `GET /api/member/progress/muscles`, không đổi DB/API), hiện sơ đồ cơ 2 mặt trước–sau phân màu theo **ngưỡng thời gian chuyên ngành** đồng bộ với `progress_page.dart`:
       - `< 48 giờ` (`VuaTap`): **`Cần nghỉ ngơi (vừa chịu tải)`** (`#A82A09`)
       - `48–96 giờ` (`DangHoiPhuc`): **`Đang hồi phục`** (`#D9603A`)
       - `> 96 giờ` (`SanSang`): **`Sẵn sàng tập`** (`#E9997B`)
       - `ChuaTap`: **`Chưa ghi nhận`** (`#D9D3C7`)
     - Giữ nguyên câu ghi chú trung thực ở đáy sơ đồ: ước tính theo thời gian từ hiệp gần nhất, không đo độ mỏi sinh học thật.

5. **Công cụ kiểm toán tiến độ 54 PNG + 27 WebP (`tools/visuals/audit_assets.py` + `tools/visuals/test_audit_assets.py`):**
   - Đọc `docs/exercise-guides/guides.json`, kiểm tra `assets/exercise_visuals/` (mục tiêu `54/54` PNG `960×720`) và `assets/exercise_motions/` (mục tiêu `27/27` WebP `4:3`, cảnh báo file > `1.800 KB`), hỗ trợ cờ `--json`, có unit test `unittest`.

6. **Cập nhật 25 prompt clip Veo 6 khối chuẩn cơ sinh học trong `docs/GEMINI_VEO_VIDEO_PROMPTS.md`:**
   - Đọc `C:\Users\Admin\.gemini\config\skills\gym-motion-clip\SKILL.md`, `docs/PHAN_TICH_CO_SINH_HOC_27_BAI_TAP.md` (Mục 4), `docs/HUONG_DAN_LAM_CLIP_AI_GEMINI.md`, `docs/exercise-guides/guides.json`.
   - Đánh dấu `[ĐÃ XONG]` cho `Leg Extension` và `Squat`; viết đầy đủ **25 bài còn lại** theo đúng khung 6 khối (giữ đỉnh ngắn `0.3s–0.4s`, bắt buộc trả đủ 100% ROM về khung `0.0s`, kèm tên file PNG tham chiếu phía trên mỗi bài).

## OWN
- `mobile/fit_gym_mobile/lib/features/ai/squat_check.dart` (và file rule-loader nếu tách)
- `mobile/fit_gym_mobile/lib/core/ui/exercise_infographic.dart`
- `mobile/fit_gym_mobile/lib/features/member/exercises_page.dart`
- `mobile/fit_gym_mobile/lib/features/member/schedule_page.dart`
- `mobile/fit_gym_mobile/lib/features/member/plan_preview_page.dart`
- `mobile/fit_gym_mobile/lib/features/member/progress_page.dart`
- `mobile/fit_gym_mobile/lib/features/home/home_tab.dart`
- `mobile/fit_gym_mobile/test/exercise_detail_guide_test.dart`, `mobile/fit_gym_mobile/test/pushup_check_test.dart`, `mobile/fit_gym_mobile/test/progress_recovery_test.dart` (tạo mới), các test Flutter liên quan
- `tools/visuals/audit_assets.py`, `tools/visuals/test_audit_assets.py`
- `docs/GEMINI_VEO_VIDEO_PROMPTS.md`

## NO-TOUCH
- **KHÔNG** chạm `mobile/fit_gym_mobile/assets/ai/squat_rules.json` và `pushup_rules.json` (Antigravity cập nhật).
- **KHÔNG** chạm `mobile/fit_gym_mobile/assets/exercise_visuals/`, `mobile/fit_gym_mobile/assets/exercise_motions/`, `tools/visuals/convert_to_webp.py`, `docs/exercise-guides/guides.json`, `docs/PHAN_TICH_CO_SINH_HOC_27_BAI_TAP.md`, `context.md`, `graphify-out/`.
- **KHÔNG** chạy `git commit`, `git push`, hoặc gọi `POST /api/member/training-plans/suggest` lên `FitGymDev`.

## VERIFY
1. `python tools/visuals/audit_assets.py` → exit 0, in rõ tiến độ PNG/54 và WebP/27.
2. `python -m unittest discover -s tools/visuals -p "test_*.py"` → 100% OK.
3. `Set-Location mobile\fit_gym_mobile; flutter analyze` → `No issues found!`.
4. `Set-Location mobile\fit_gym_mobile; flutter test --no-pub` → 100% PASS (ghi rõ tổng số test mới).

## REPORT
Ghi kết quả vào cuối file `docs/CLAUDE_HANDOFF.md` và in ra khung chat theo đúng mẫu `## CLAUDE_HANDOFF_REPORT`:

```markdown
## CLAUDE_HANDOFF_REPORT
- **Vòng việc**: Đợt tổng lực 6 quyết định QA + hạ tầng 27 bài
- **Skill đã dùng**: ...
- **File đã sửa / tạo / xóa**:
  - ...
- **Thay đổi hành vi chính (UI / API / CSDL)**:
  - ...
- **Kết quả chạy thật (VERIFY)**:
  - `python tools/visuals/audit_assets.py`: ...
  - `tools/visuals unittest`: ...
  - `flutter analyze`: ...
  - `flutter test --no-pub`: ...
- **Cần Antigravity kiểm tra tiếp**:
  - ...
- **Rủi ro / Chưa kiểm**:
  - ...
```
