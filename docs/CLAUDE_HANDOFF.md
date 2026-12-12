# CLAUDE_HANDOFF — Chuyển sang trình phát 3 pha (Compound) / 2 pha (Isolation) thống nhất & Bài thay thế

**Skill kích hoạt bắt buộc:**
- `ponytail` (`lite`)
- `quy-tac-viet-nghiem-ngat`
- `work-with-claude`
- Superpowers: `using-superpowers`, `test-driven-development`, `verification-before-completion`
- ECC: `terminal-ops`, `flutter-dart-code-review`, `python-testing`
- UI/UX: `unslop`, `ui-ux-pro-max`

## TASK

Người dùng đã chốt thay thế hoàn toàn phần clip/chuyển động 3D riêng bằng **1 khung `Cơ bắp khi tập` duy nhất** tự động chạy vòng lặp mượt qua 3 pha (cho 10 bài `Compound` trọng tâm) hoặc 2 pha (cho các bài `Isolation`), đồng thời thêm 1 dòng **Bài thay thế** trong thẻ `Mẹo & lưu ý` (giữ nguyên toàn bộ các phần khác của màn hình, giữ thuật ngữ gym tiếng Anh chuẩn khi dịch không sát nghĩa).

1. **Gỡ bỏ khung clip WebP riêng (`ExerciseMotionVisual`) và tài nguyên `exercise_motions/`:**
   - Trong `mobile/fit_gym_mobile/lib/core/ui/exercise_infographic.dart` và `mobile/fit_gym_mobile/lib/features/member/exercises_page.dart`: bỏ `ExerciseMotionVisual` (không còn 2 khung trùng lặp đầu trang; màn Chi tiết mở đầu bằng tên bài, phụ đề, 3 badge tóm tắt, rồi tới ngay thẻ `Cơ bắp khi tập` duy nhất).
   - Xóa `mobile/fit_gym_mobile/assets/exercise_motions/legExtension.webp` (và thư mục `assets/exercise_motions/` nếu trống), xóa khai báo `assets/exercise_motions/` khỏi `mobile/fit_gym_mobile/pubspec.yaml`.
   - Giữ nguyên toàn bộ các thẻ khác (`Các giai đoạn thực hiện`, `Lỗi thường gặp`, `Hít thở`, `Mẹo & lưu ý`, `Bảng Set/Rep`, `Cơ tham gia`, `Nguồn tham khảo`).

2. **Nâng cấp thẻ `Cơ bắp khi tập` thành trình phát 2–3 pha mượt tự động (`exercise_infographic.dart`):**
   - `musclePhaseImages(motion, assets)` đọc theo thứ tự tối đa 3 mốc (bỏ qua file chưa tồn tại để bài 1 pha, 2 pha, 3 pha đều chạy mượt không lỗi):
     1. `('Stretch (Duỗi)', '$_visualDir${motion}_stretch.png')`
     2. `('Mid-range (Giữa)', '$_visualDir${motion}_mid.png')`
     3. `('Contract (Co)', '$_visualDir${motion}_contract.png')`
     - Fallback nếu chưa có ảnh pha: `('', '$_visualDir$motion.png')`.
   - Khi `phases.length >= 2`:
     - Mặc định **tự động phát vòng lặp mượt** với `gaplessPlayback: true` và hiệu ứng chuyển opacity êm (`~350ms`), mỗi bước `~900ms`:
       - Nếu đủ 3 pha (`Stretch`, `Mid-range`, `Contract`): chu kỳ `Contract (Co) → Mid-range (Giữa) → Stretch (Duỗi) → Mid-range (Giữa) → Contract (Co)`.
       - Nếu có 2 pha: chuyển qua lại giữa 2 pha hiện có.
     - **Quan trọng về khả năng truy cập & test:** nếu `MediaQuery.disableAnimationsOf(context)` là `true` (hoặc có tùy chọn tắt tự chạy), khởi tạo ở trạng thái tạm dừng để tôn trọng người dùng giảm chuyển động và không làm treo `pumpAndSettle()` trong widget test.
     - Trên khung `4:3`: góc trên trái hiện nhãn trạng thái nhỏ (`Đang phát · Mid-range (Giữa)` hoặc `Đang dừng · Stretch (Duỗi)`), góc trên phải có nút **`Tạm dừng / Phát lại`** (vùng chạm `>= 44×44px`), góc dưới phải giữ nút phóng to toàn màn hình.
     - Phía dưới khung `4:3`: thanh nút chọn pha (`Stretch (Duỗi) | Mid-range (Giữa) | Contract (Co)` — chỉ hiện các pha thực tế bài có; vùng chạm `>= 44px`). Khi người dùng bấm chọn bất kỳ nút pha nào, tự động tạm dừng vòng lặp và chuyển thẳng tới đúng pha đó để quan sát kỹ cơ chính/cơ phụ.

3. **Thêm 1 dòng `Bài thay thế` gọn trong thẻ `Mẹo & lưu ý` (`exercise_infographic.dart`):**
   - Không tạo thẻ mới để giữ nguyên bố cục hiện tại.
   - Bổ sung map `exerciseAlternativesByMotion` (hoặc đọc nếu có) cho các bài dùng tạ đòn/máy/cáp, giữ nguyên thuật ngữ gym tiếng Anh chuẩn khi cần:
     - `squat`: `Bodyweight Squat, Dumbbell Goblet Squat, Leg Press`
     - `deadlift`: `Dumbbell Romanian Deadlift, Kettlebell Deadlift, Barbell Hip Thrust`
     - `barbellBenchPress`: `Dumbbell Bench Press, Push-up`
     - `barbellRow`: `One-arm Dumbbell Row, Seated Cable Row`
     - `romanianDeadlift`: `Dumbbell Romanian Deadlift, Lying Leg Curl`
     - `hipThrust`: `Dumbbell Hip Thrust, Glute Bridge`
     - `inclinePress`: `Incline Push-up, Cable Chest Fly`
     - `latPulldown`: `Pull-up, Band Assisted Pull-up`
     - `pullUp`: `Lat Pulldown, Inverted Row`
     - `seatedRow`: `One-arm Dumbbell Row, Barbell Row`
     - `legPress`: `Squat, Lunge`
     - `legExtension`: `Squat, Lunge`
     - `lyingLegCurl`: `Romanian Deadlift, Swiss Ball Leg Curl`
     - `calfRaise`: `Single-leg Bodyweight Calf Raise`
     - `cableFly`: `Dumbbell Fly, Push-up`
     - `facePull`: `Dumbbell Rear Delt Raise, Band Pull-Apart`
     - `tricepsPushdown`: `Close-grip Push-up, Dumbbell Triceps Kickback`
     - `overheadTriceps`: `Dumbbell Overhead Triceps Extension, Close-grip Push-up`
   - Hiển thị gọn 1 dòng nhãn **`Bài thay thế`** ngay trong thẻ `Mẹo & lưu ý` (chỉ hiện khi bài có danh sách thay thế).

4. **Cập nhật `tools/visuals/audit_assets.py` và `tools/visuals/test_audit_assets.py` theo mục tiêu mới (63 PNG, bỏ WebP):**
   - 10 bài `Compound` trọng tâm (`squat`, `deadlift`, `barbellBenchPress`, `latPulldown`, `pullUp`, `barbellRow`, `lunge`, `pushUp`, `legPress`, `romanianDeadlift`): kiểm đủ **3 pha** (`_stretch.png`, `_mid.png`, `_contract.png`).
   - 16 bài động còn lại: kiểm đủ **2 pha** (`_stretch.png`, `_contract.png`).
   - `plank`: giữ tĩnh **1 pha** (`_contract.png`).
   - Tổng mục tiêu: **63 PNG** (`10×3 + 16×2 + 1`); bỏ phần kiểm WebP `exercise_motions`.

5. **Cập nhật và chạy kiểm chứng đầy đủ:**
   - Cập nhật widget test trong `mobile/fit_gym_mobile/test/exercise_detail_guide_test.dart` (kiểm 3 pha `Stretch (Duỗi) / Mid-range (Giữa) / Contract (Co)`, bấm chọn pha sẽ dừng vòng lặp, bấm nút `Phát lại`/`Tạm dừng`, không còn `ExerciseMotionVisual`, kiểm dòng `Bài thay thế` trong thẻ `Mẹo & lưu ý`).
   - Cập nhật `tools/visuals/test_audit_assets.py`.
   - Chạy kiểm chứng toàn bộ: `audit_assets.py`, `tools/visuals unittest`, `flutter analyze`, `flutter test --no-pub`.

## OWN
- `mobile/fit_gym_mobile/lib/core/ui/exercise_infographic.dart`
- `mobile/fit_gym_mobile/lib/features/member/exercises_page.dart`
- `mobile/fit_gym_mobile/pubspec.yaml`
- `mobile/fit_gym_mobile/assets/exercise_motions/` (xóa `legExtension.webp`)
- `mobile/fit_gym_mobile/test/exercise_detail_guide_test.dart` (và test Flutter liên quan nếu bị ảnh hưởng bởi nhãn pha mới hoặc bỏ `ExerciseMotionVisual`)
- `tools/visuals/audit_assets.py`
- `tools/visuals/test_audit_assets.py`

## NO-TOUCH
- **KHÔNG** chạm `tools/visuals/align_phases.py`, `tools/visuals/test_align_phases.py`, `docs/GEMINI_VISUALS_GUIDE.md`, `mobile/fit_gym_mobile/assets/exercise_visuals/`, `context.md`, `graphify-out/`.
- **KHÔNG** chạy `git commit` hoặc `git push`.

## VERIFY
1. `.venv-ai-eval\Scripts\python.exe -m unittest discover -s tools/visuals -p "test_*.py"` → 100% OK.
2. `python tools/visuals/audit_assets.py` → exit 0, in rõ tiến độ `PNG 32/63 đạt chuẩn 960x720` (10 bài 3 pha + 16 bài 2 pha + Plank 1 pha).
3. `Set-Location mobile\fit_gym_mobile; flutter analyze` → `No issues found!`.
4. `Set-Location mobile\fit_gym_mobile; flutter test --no-pub` → 100% PASS (ghi rõ tổng số test).

## REPORT
Ghi kết quả vào cuối `docs/CLAUDE_HANDOFF.md` và in ra khung chat theo đúng mẫu `## CLAUDE_HANDOFF_REPORT`:

```markdown
## CLAUDE_HANDOFF_REPORT
- **Vòng việc**: Chuyển sang trình phát 3 pha (Compound) / 2 pha (Isolation) thống nhất & Bài thay thế
- **Skill đã dùng**: ...
- **File đã sửa / tạo / xóa**:
  - ...
- **Thay đổi hành vi chính (UI / API / CSDL)**:
  - ...
- **Kết quả chạy thật (VERIFY)**:
  - `tools/visuals unittest`: ...
  - `python tools/visuals/audit_assets.py`: ...
  - `flutter analyze`: ...
  - `flutter test --no-pub`: ...
- **Cần Antigravity kiểm tra tiếp**:
  - ...
- **Rủi ro / Chưa kiểm**:
  - ...
```
