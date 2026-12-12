# Hướng dẫn tạo clip chuyển động AI bằng Gemini (chuẩn cơ sinh học Gym)

Tài liệu này quy định quy trình tạo clip chuyển động bài tập cho app Fit_Gym bằng Gemini (qua giao diện Gemini Desktop/Web hoặc qua `gemini-api` CLI), tập trung vào hai mục tiêu: **chuyển động mượt không giật khung** và **đúng cơ sinh học thực tế** (đường đi thanh tạ, trục khớp, độ căng dây cáp, nhịp chồng tạ, nhóm cơ tô màu).

---

## 1. Năm nguyên tắc bắt buộc để clip mượt và đúng kỹ thuật

1. **Mỗi bài tập mở đúng 1 cuộc trò chuyện mới:** không dùng lại cuộc trò chuyện đã tạo bài trước để tránh lỗi Gemini trộn động tác hoặc biến hình ở nửa sau clip.
2. **Đính kèm duy nhất 1 ảnh PNG gốc (`960×720`)** từ `mobile/fit_gym_mobile/assets/exercise_visuals/` làm khung tham chiếu khóa góc máy, thiết bị và màu cơ.
3. **Chỉ yêu cầu đúng 1 lần lặp (1 rep) chậm có kiểm soát với giữ đỉnh ngắn (`0,3–0,4s`):** chu kỳ `5,5–7,0 giây` (tránh giữ đỉnh lâu `≥0,8s` vì thực nghiệm cho thấy Gemini dễ bị đứng im suốt nửa sau clip và không trả tay về hết biên độ). Bắt buộc mô tả rõ pha trả về phải duỗi/gập trọn biên độ về đúng tư thế `0,0s`.
4. **Khóa cứng 3 yếu tố vật lý trong prompt:**
   - **Khóa trục khớp & điểm tỳ:** ghi rõ bộ phận nào đứng yên (bàn chân áp sàn, đùi khóa dưới đệm, lưng trung lập, cổ tay thẳng) và chỉ khớp mục tiêu được chuyển động.
   - **Khóa đường đi dụng cụ:** ghi rõ thanh tạ/dây cáp đi trong mặt phẳng nào (ví dụ `Lat Pulldown` kéo **trước xương đòn trên**, tuyệt đối không kéo sau gáy).
   - **Khóa đồng bộ vật lý thiết bị:** dây cáp luôn căng thẳng qua ròng rọc, chồng tạ đi lên khi kéo và hạ xuống khi thả đồng bộ theo tay cầm.
5. **Kiểm duyệt đủ 6 khung hình từ `0%` đến `100%` thời lượng** trước khi đưa vào `assets/exercise_motions/`. Không duyệt chỉ bằng vài giây đầu.

---

## 2. Khung Prompt chuẩn 6 khối (chép dán và điền các mục trong `[...]`)

```text
[CAMERA & FRAME LOCK]
Static locked-off tripod camera, 50mm studio lens, zero pan, zero tilt, zero zoom, zero camera shake. Exact framing, lighting, dark charcoal studio background (#141518), and matte dark rubber gym floor matching the reference image. Seamless loop where the final frame returns smoothly to the exact starting pose.

[SUBJECT & ANATOMY LOCK]
Skinless matte cool-grey 3D anatomical male ecorche mannequin (no clothes, no hair, pale grey tendons, smooth featureless modest mannequin pelvis with zero genitalia) identical to the reference image. Vivid crimson-red highlight strictly locked on PRIMARY muscles ([PRIMARY_MUSCLES]) and warm amber-orange highlight strictly locked on SECONDARY muscles ([SECONDARY_MUSCLES]). Subtle muscle fiber contraction intensification at peak squeeze; zero color bleed to non-target muscles.

[BIOMECHANICAL TRAJECTORY & JOINT LOCK]
Exercise: [EXERCISE_NAME].
- Anchor & posture: [FIXED_ANCHORS_AND_SPINE_ALIGNMENT].
- Exact movement plane & bar/handle path: [EXACT_TRAJECTORY_AND_AVOID_ERRORS].
- Joint mechanics: [PRIMARY_JOINT_ACTION_AND_ROM].

[TEMPO & FLUID KINEMATICS]
Perform exactly ONE slow, textbook, fluid repetition with natural sinusoidal ease-in and ease-out velocity (zero jerky transitions, smooth continuous 24fps motion):
- 0.0s to 0.4s: stable starting posture ([START_POSITION]).
- 0.4s to 2.6s: smooth controlled [PHASE_1_ACTION] along the exact biomechanical path.
- 2.6s to 3.0s: brief 0.4s isometric squeeze at [PEAK_POSITION] with peak contraction on primary muscles (do NOT freeze longer than 0.4s).
- 3.0s to 5.8s: continuous smooth eccentric return ([PHASE_2_ACTION]) completing 100% full ROM all the way back to the exact 0.0s starting posture without stopping early.
- 5.8s to 6.2s: settle cleanly into the exact 0.0s starting frame for a seamless loop.

[EQUIPMENT PHYSICS]
Matte black and brushed steel [EQUIPMENT_NAME] stays completely rigid and anchored to the floor. [CABLE_WEIGHT_OR_BAR_PHYSICS].

[STRICT NEGATIVES]
Zero camera movement, zero scene cuts, zero morphing into another exercise, zero bar/handle clipping through head or body, zero floating limbs, zero bent steel bars, zero extra fingers, zero text, zero labels, zero arrows, zero watermark.
```

---

## 3. Ba mẫu prompt hoàn chỉnh áp dụng đúng khung 6 khối

### Mẫu A: `Lat Pulldown` (đã khóa kéo trước ngực, chống kéo sau gáy)
Ảnh đính kèm: `mobile/fit_gym_mobile/assets/exercise_visuals/latPulldown_contract.png`

```text
[CAMERA & FRAME LOCK]
Static locked-off tripod camera, 50mm studio lens, zero pan, zero tilt, zero zoom, zero camera shake. Exact rear three-quarter angle, dark charcoal studio background (#141518), and dark rubber floor matching the reference image. Seamless loop returning cleanly to the exact starting pose.

[SUBJECT & ANATOMY LOCK]
Skinless matte cool-grey 3D anatomical male ecorche mannequin identical to the reference image. Vivid crimson-red highlight locked strictly on latissimus dorsi; warm amber-orange highlight locked on biceps brachii, brachialis, rhomboids, and mid-trapezius. All other muscles stay matte cool-grey with zero color bleed.

[BIOMECHANICAL TRAJECTORY & JOINT LOCK]
Exercise: Wide-Grip Front Lat Pulldown.
- Anchor & posture: seated firmly on bench, thighs locked under knee pads, feet flat on floor, torso upright with a slight 10-degree backward lean, chest lifted, neutral spine, head still.
- Exact movement plane & bar path: pull the curved lat bar straight down IN FRONT OF THE FACE to upper chest / clavicle level (strictly front pulldown, NEVER behind the neck or head).
- Joint mechanics: shoulder depression and adduction driving elbows straight down and slightly inward toward the ribs; forearms remain vertical beneath the bar.

[TEMPO & FLUID KINEMATICS]
Perform exactly ONE slow, fluid, textbook repetition with sinusoidal ease-in and ease-out:
- 0.0s to 0.5s: top stretched starting position, arms extended overhead holding wide lat bar, shoulders elevated slightly.
- 0.5s to 3.0s: depress shoulder blades and pull the bar smoothly down in front of the chin to upper chest level.
- 3.0s to 3.8s: controlled 0.8s isometric squeeze at upper chest with latissimus dorsi fully contracted.
- 3.8s to 6.8s: slow controlled eccentric extension letting the bar travel straight back up overhead until lats are fully stretched.
- 6.8s to 7.5s: settle smoothly into exact top starting pose.

[EQUIPMENT PHYSICS]
Matte black cable lat pulldown machine anchored firmly to floor. Steel cable stays straight and taut through the top pulley; weight stack plates rise smoothly during the pull and descend smoothly during the return in exact sync with the bar.

[STRICT NEGATIVES]
Zero camera movement, zero morphing into bench press or seated row, NEVER pull bar behind neck, zero bar clipping through head, zero bending bar, zero text, zero arrows, zero watermark.
```

### Mẫu B: `Squat` (Back Squat chuẩn chiều sâu song song)
Ảnh đính kèm: `mobile/fit_gym_mobile/assets/exercise_visuals/squat_stretch.png`

```text
[CAMERA & FRAME LOCK]
Static locked-off tripod camera, 50mm studio lens, zero pan, zero tilt, zero zoom. Exact front-side three-quarter angle, dark charcoal studio background (#141518), and dark rubber floor matching the reference image. Seamless loop returning cleanly to standing start.

[SUBJECT & ANATOMY LOCK]
Skinless matte cool-grey 3D anatomical male ecorche mannequin identical to the reference image. Vivid crimson-red highlight locked strictly on gluteus maximus and quadriceps; warm amber-orange highlight locked on hamstrings and erector spinae. Zero color bleed.

[BIOMECHANICAL TRAJECTORY & JOINT LOCK]
Exercise: Barbell Back Squat.
- Anchor & posture: feet shoulder-width apart, toes angled 15 degrees outward, entire foot (heel, midfoot, toes) planted flat on floor throughout the rep, barbell resting stably across upper trapezius, neutral braced spine.
- Exact movement plane & bar path: barbell moves strictly along a vertical plumb line over midfoot from top to bottom and back up.
- Joint mechanics: simultaneous hip hinge and knee flexion tracking knees directly over second toes (no knee valgus), descending until hip crease reaches just below top of knees (parallel depth), then driving vertically to full hip and knee lockout.

[TEMPO & FLUID KINEMATICS]
Perform exactly ONE slow, fluid, textbook repetition with sinusoidal ease-in and ease-out:
- 0.0s to 0.5s: upright standing lockout with barbell across upper back.
- 0.5s to 3.3s: controlled eccentric descent pushing hips back and bending knees to parallel depth with heels flat.
- 3.3s to 3.9s: brief controlled pause at bottom position with neutral lumbar spine (no butt wink).
- 3.9s to 6.6s: smooth powerful concentric ascent driving chest and hips up together at the same rate to standing lockout.
- 6.6s to 7.5s: settle smoothly into exact starting stance.

[EQUIPMENT PHYSICS]
Rigid straight brushed-steel Olympic barbell with matte black plates stays completely straight and level horizontally throughout the entire vertical path.

[STRICT NEGATIVES]
Zero camera movement, zero heel lift, zero knee cave inward, zero rounded lower back, zero morphing into another exercise, zero text, zero arrows, zero watermark.
```

### Mẫu C: `Barbell Bench Press` (khóa lưng trên ghế, tránh trôi thân người)
Ảnh đính kèm: `mobile/fit_gym_mobile/assets/exercise_visuals/barbellBenchPress_stretch.png`

```text
[CAMERA & FRAME LOCK]
Static locked-off tripod camera, 50mm studio lens, zero pan, zero tilt, zero zoom. Exact elevated side three-quarter angle, dark charcoal studio background (#141518), and dark rubber floor matching the reference image. Seamless loop returning cleanly to top lockout.

[SUBJECT & ANATOMY LOCK]
Skinless matte cool-grey 3D anatomical male ecorche mannequin identical to the reference image. Vivid crimson-red highlight strictly on pectoralis major, anterior deltoid, and triceps brachii. All lower-body muscles (quads, hamstrings, glutes) remain strictly matte cool-grey with ZERO red or orange highlight.

[BIOMECHANICAL TRAJECTORY & JOINT LOCK]
Exercise: Flat Barbell Bench Press.
- Anchor & posture: lying flat on matte black bench with five points of contact locked (head, retracted shoulder blades, glutes firmly on bench pad; both feet planted flat on floor). Mild natural thoracic arch.
- Exact movement plane & bar path: slight diagonal J-curve path, lowering the barbell from over shoulders down to mid-lower sternum (nipple line), then pressing smoothly up and slightly back over the shoulders.
- Joint mechanics: elbows tucked at 45 degrees relative to torso (not flared 90 degrees), wrists neutral directly over elbows, forearms vertical at bottom position.

[TEMPO & FLUID KINEMATICS]
Perform exactly ONE slow, fluid, textbook repetition with sinusoidal ease-in and ease-out:
- 0.0s to 0.5s: top starting position holding Olympic barbell at arm lockout directly over shoulders.
- 0.5s to 3.2s: slow controlled eccentric lowering of the bar to lightly touch lower chest with elbows at 45 degrees.
- 3.2s to 3.8s: brief controlled pause on chest without bouncing.
- 3.8s to 6.5s: smooth concentric press driving bar up and slightly back to top lockout.
- 6.5s to 7.5s: settle cleanly at exact starting lockout.

[EQUIPMENT PHYSICS]
Matte black flat bench and upright barbell rack stay completely anchored to the floor. Rigid straight Olympic barbell with matte black plates moves smoothly with zero bending or floating.

[STRICT NEGATIVES]
Zero camera movement, zero floating torso off bench, zero red highlight on legs or quads, zero bar passing through chest, zero morphing into incline or shoulder press, zero text, zero arrows, zero watermark.
```

---

## 4. Hai cách chạy thực tế

### Cách 1: Chạy trực tiếp trên Gemini Desktop / Web (khuyên dùng nếu đang dùng gói Gemini Pro sẵn có)
1. Bấm **Cuộc trò chuyện mới** (`New chat`).
2. Chọn chế độ **Video** (khung ngang `Ngang`).
3. Bấm dấu `+` đính kèm đúng 1 ảnh PNG trong `mobile/fit_gym_mobile/assets/exercise_visuals/`.
4. Dán prompt 6 khối tương ứng và gửi.
5. Tải file `.mp4` lưu vào `tools/visuals/raw/<motion>.mp4` (hoặc gửi trực tiếp vào Antigravity để kiểm duyệt đủ khung `0–100%`).

### Cách 2: Chạy tự động qua dòng lệnh `gemini-api` CLI (khi có `GEMINI_API_KEY`)
Theo tài liệu skill `gemini-api-cli`:
1. Kiểm tra xác thực:
   ```powershell
   gemini-api whoami
   ```
2. Gọi tạo video từ ảnh tham chiếu với model `gemini-omni-1.2-flash` (chạy nền `--async` rồi tải về `--resume`):
   ```powershell
   $vidId = gemini-api video -m gemini-omni-1.2-flash `
     -i mobile/fit_gym_mobile/assets/exercise_visuals/latPulldown_contract.png `
     --aspect-ratio 4:3 --resolution 720p --async --stdin < prompt_latpulldown.txt

   gemini-api video --resume $vidId --out tools/visuals/raw/latPulldown.mp4
   ```

---

## 5. Bước nén sang WebP mượt cho app Flutter (chỉ chạy sau khi duyệt đạt)

Sau khi kiểm duyệt đủ 6 khung hình từ đầu đến cuối xác nhận **không biến hình, đúng cơ sinh học, không cắt xuyên cơ thể**, nén sang WebP ở `24 fps` (mượt hơn mức `18 fps` cũ) và cắt bỏ viền góc phải chứa dấu sao Gemini:

```powershell
python tools/visuals/convert_to_webp.py tools/visuals/raw/<motion>.mp4 mobile/fit_gym_mobile/assets/exercise_motions/<motion>.webp --width 640 --fps 24 --quality 80 --max-seconds 5.0
```

File `.webp` đặt đúng tên `<motion>.webp` trong `mobile/fit_gym_mobile/assets/exercise_motions/` sẽ được widget `ExerciseMotionVisual` tự động nhận ở lần build Flutter tiếp theo mà không cần sửa code.
