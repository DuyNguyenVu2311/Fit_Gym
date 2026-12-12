# Bộ prompt Gemini Veo 6 khối cho 27 bài tập Fit_Gym

Khung prompt lấy từ `docs/HUONG_DAN_LAM_CLIP_AI_GEMINI.md` mục 2 và skill `gym-motion-clip`. Nhóm cơ đỏ/cam lấy nguyên trường `primary`/`secondary` trong `docs/exercise-guides/guides.json` (tên Latin). Đường đi dụng cụ, biên độ khớp và lỗi cấm lấy từ bảng mục 4 của `docs/PHAN_TICH_CO_SINH_HOC_27_BAI_TAP.md`.

## Quy ước nhịp trong khối TEMPO
- Mỗi clip đúng 1 lần lặp: giữ tư thế đầu `0,5s`, pha 1, giữ đỉnh `0,4s`, pha 2 trả đủ 100% biên độ về khung `0,0s`, ổn định `0,5s`.
- Thời lượng pha hạ và pha kéo/đẩy lấy từ cột `Ecc–Pause–Con–Top` của bảng mục 4. Khi tổng dưới `5,5s`, hai pha được kéo dài cùng tỉ lệ cho đủ `5,5s`.
- Giữ đỉnh/giữ đáy dùng `0,4s` cho mọi bài thay cho các mốc `0,5s`, `0,8s`, `1,0s` trong bảng. Lý do: `Lat Pulldown` giữ `0,8s` làm Gemini đứng im nửa sau clip (mục 5 của tài liệu phân tích).
- Bài mở đầu ở tư thế khóa (Lunge, Push-up, các bài đẩy ngực, Romanian Deadlift, Leg Press) đi pha hạ trước. Các bài còn lại mở đầu ở tư thế duỗi cơ và đi pha co trước. Plank là giữ tĩnh, không có lần lặp.

## Cách dùng trên Gemini (Video)
1. Mỗi bài mở 1 cuộc trò chuyện mới, bật `Video`, khung `Ngang`.
2. Bấm `+`, gắn đúng 1 ảnh PNG ghi ở dòng "Ảnh đính kèm" (thư mục `mobile/fit_gym_mobile/assets/exercise_visuals/`). Không gắn file `.md`.
3. Dán nguyên khối prompt tiếng Anh của bài đó rồi gửi.
4. Tải `.mp4` về `tools/visuals/raw/<motion>.mp4`. Duyệt ít nhất 8 khung trải đều 0–100% theo mục 4 của skill `gym-motion-clip` trước khi nén:
```powershell
python tools/visuals/convert_to_webp.py tools/visuals/raw/<motion>.mp4 mobile/fit_gym_mobile/assets/exercise_motions/<motion>.webp --width 640 --fps 24 --quality 80 --max-seconds 5.0
```
5. Kiểm tiến độ: `python tools/visuals/audit_assets.py`.

---

## [ĐÃ XONG] 2 bài đã có clip trong app
| Bài | File | Ghi chú |
|---|---|---|
| Leg Extension | `assets/exercise_motions/legExtension.webp` | Clip mẫu đầu tiên, 713 KB |
| Squat | `assets/exercise_motions/squat.webp` | Antigravity đã đưa vào app |

---

## 25 bài còn lại (thứ tự theo `guides.json`)

### 1. Lunge (`lunge.webp`)
- Ảnh đính kèm (`+`): `lunge_stretch.png` (chưa có ảnh `lunge_contract.png` đúng tư thế 0.0s; clip vẫn mở đầu theo khối TEMPO)
```text
[CAMERA & FRAME LOCK]
Static locked-off tripod camera, 50mm studio lens, zero pan, zero tilt, zero zoom, zero camera shake. Exact camera angle, framing and lighting matching the reference image, dark charcoal studio background (#141518), matte dark rubber gym floor, no studio light stands in frame. Seamless loop where the final frame returns smoothly to the exact starting pose.

[SUBJECT & ANATOMY LOCK]
Skinless matte cool-grey 3D anatomical male ecorche mannequin (no clothes, no hair, pale grey tendons) identical to the reference image. Vivid crimson-red highlight strictly locked on PRIMARY muscles (gluteus maximus, quadriceps femoris, hamstrings (biceps femoris, semitendinosus, semimembranosus)) and warm amber-orange highlight strictly locked on SECONDARY muscles (gluteus medius, external and internal obliques, transversus abdominis). All other muscles stay matte cool-grey with zero color bleed. Subtle muscle fiber contraction intensification at peak squeeze.

[BIOMECHANICAL TRAJECTORY & JOINT LOCK]
Exercise: Bodyweight Forward Lunge (stationary split squat rep).
- Anchor & posture: split stance on the mat, front foot flat, back foot on the ball of the foot, hands relaxed at the hips, torso upright, neutral spine, head still.
- Exact movement plane & path: center of mass lowers strictly vertically midway between both feet; feet never slide.
- Joint mechanics: front and back knees flex together to about 90 degrees, back knee hovering 2-3 cm above the mat, front knee tracking over the second toe, front heel flat.

[TEMPO & FLUID KINEMATICS]
Perform exactly ONE slow, textbook, fluid repetition with natural sinusoidal ease-in and ease-out velocity (zero jerky transitions, smooth continuous 24fps motion):
- 0.0s to 0.5s: stable starting posture (tall split stance with both knees almost straight).
- 0.5s to 3.1s: smooth controlled eccentric lowering of the hips straight down along the exact path.
- 3.1s to 3.5s: brief 0.4s hold at the bottom position with both knees at 90 degrees (do NOT freeze longer than 0.4s).
- 3.5s to 5.0s: continuous smooth concentric return, driving through the front heel straight up until both knees fully extend back to the exact 0.0s tall split stance, completing 100% of the range of motion without stopping early.
- 5.0s to 5.5s: settle cleanly into the exact 0.0s starting frame for a seamless loop.

[EQUIPMENT PHYSICS]
Only the dark rubber mat is present; it stays flat and still and both feet stay planted in place.

[STRICT NEGATIVES]
Zero camera movement, zero scene cuts, zero morphing into squat or step-up or any other exercise, zero front knee caving inward, zero front heel lifting, zero stride too short, zero torso pitching forward, zero equipment clipping through head or body, zero floating limbs, zero bent steel, zero extra fingers, zero text, zero labels, zero arrows, zero watermark.
```

### 2. Push-up (`pushUp.webp`)
- Ảnh đính kèm (`+`): `pushUp_stretch.png` (chưa có ảnh `pushUp_contract.png` đúng tư thế 0.0s; clip vẫn mở đầu theo khối TEMPO)
```text
[CAMERA & FRAME LOCK]
Static locked-off tripod camera, 50mm studio lens, zero pan, zero tilt, zero zoom, zero camera shake. Exact camera angle, framing and lighting matching the reference image, dark charcoal studio background (#141518), matte dark rubber gym floor, no studio light stands in frame. Seamless loop where the final frame returns smoothly to the exact starting pose.

[SUBJECT & ANATOMY LOCK]
Skinless matte cool-grey 3D anatomical male ecorche mannequin (no clothes, no hair, pale grey tendons) identical to the reference image. Vivid crimson-red highlight strictly locked on PRIMARY muscles (pectoralis major, deltoid, triceps brachii) and warm amber-orange highlight strictly locked on SECONDARY muscles (rectus abdominis, gluteus maximus, quadriceps femoris). All other muscles stay matte cool-grey with zero color bleed. Subtle muscle fiber contraction intensification at peak squeeze.

[BIOMECHANICAL TRAJECTORY & JOINT LOCK]
Exercise: Standard Push-up.
- Anchor & posture: hands slightly wider than shoulders directly under the shoulders, toes on the mat, one rigid straight line from ear to shoulder to hip to ankle, braced core.
- Exact movement plane & path: chest descends straight down between the hands and rises straight back up; the body moves as one rigid plank.
- Joint mechanics: elbows flex to about 90 degrees tucked 45 degrees from the torso, chest stopping 2-3 cm above the mat.

[TEMPO & FLUID KINEMATICS]
Perform exactly ONE slow, textbook, fluid repetition with natural sinusoidal ease-in and ease-out velocity (zero jerky transitions, smooth continuous 24fps motion):
- 0.0s to 0.5s: stable starting posture (high plank with both arms fully extended).
- 0.5s to 2.8s: smooth controlled eccentric lowering of the chest toward the mat along the exact path.
- 2.8s to 3.2s: brief 0.4s hold at the bottom position with the chest 2-3 cm above the mat (do NOT freeze longer than 0.4s).
- 3.2s to 5.0s: continuous smooth concentric return, pressing the mat away until both elbows fully extend back to the exact 0.0s high plank, completing 100% of the range of motion without stopping early.
- 5.0s to 5.5s: settle cleanly into the exact 0.0s starting frame for a seamless loop.

[EQUIPMENT PHYSICS]
Only the dark rubber mat is present; hands and toes stay fixed on it with zero sliding.

[STRICT NEGATIVES]
Zero camera movement, zero scene cuts, zero morphing into plank or burpee or any other exercise, zero sagging hips (lumbar sag), zero piking the hips up, zero elbows flared to 90 degrees, zero head dropping toward the mat, zero equipment clipping through head or body, zero floating limbs, zero bent steel, zero extra fingers, zero text, zero labels, zero arrows, zero watermark.
```

### 3. Dumbbell Bench Press (`benchPress.webp`)
- Ảnh đính kèm (`+`): `benchPress_contract.png`
```text
[CAMERA & FRAME LOCK]
Static locked-off tripod camera, 50mm studio lens, zero pan, zero tilt, zero zoom, zero camera shake. Exact camera angle, framing and lighting matching the reference image, dark charcoal studio background (#141518), matte dark rubber gym floor, no studio light stands in frame. Seamless loop where the final frame returns smoothly to the exact starting pose.

[SUBJECT & ANATOMY LOCK]
Skinless matte cool-grey 3D anatomical male ecorche mannequin (no clothes, no hair, pale grey tendons) identical to the reference image. Vivid crimson-red highlight strictly locked on PRIMARY muscles (pectoralis major, deltoid, triceps brachii); no secondary highlight. All other muscles stay matte cool-grey with zero color bleed. Subtle muscle fiber contraction intensification at peak squeeze.

[BIOMECHANICAL TRAJECTORY & JOINT LOCK]
Exercise: Flat Dumbbell Bench Press.
- Anchor & posture: lying on a flat bench with head, retracted shoulder blades and glutes on the pad, both feet flat on the floor, mild natural thoracic arch.
- Exact movement plane & path: both dumbbells lower wide to lower-chest level, then press up and slightly inward over the shoulder line without touching.
- Joint mechanics: elbows at 45 degrees to the torso, elbows descending slightly below bench level, forearms vertical under the dumbbells, wrists neutral.

[TEMPO & FLUID KINEMATICS]
Perform exactly ONE slow, textbook, fluid repetition with natural sinusoidal ease-in and ease-out velocity (zero jerky transitions, smooth continuous 24fps motion):
- 0.0s to 0.5s: stable starting posture (both dumbbells held at arm lockout over the shoulders).
- 0.5s to 3.1s: smooth controlled eccentric lowering of both dumbbells to lower-chest level along the exact path.
- 3.1s to 3.5s: brief 0.4s hold at the bottom stretch with elbows slightly below the bench (do NOT freeze longer than 0.4s).
- 3.5s to 5.0s: continuous smooth concentric return, pressing both dumbbells up until both elbows fully extend back to the exact 0.0s lockout over the shoulders, completing 100% of the range of motion without stopping early.
- 5.0s to 5.5s: settle cleanly into the exact 0.0s starting frame for a seamless loop.

[EQUIPMENT PHYSICS]
Matte black and brushed steel flat bench and two hex dumbbells stays completely rigid and anchored to the floor. The bench stays rigid and anchored; both dumbbells stay solid and move in mirror symmetry.

[STRICT NEGATIVES]
Zero camera movement, zero scene cuts, zero morphing into dumbbell fly or barbell bench press or any other exercise, zero elbows flared to 90 degrees, zero hips lifting off the bench, zero dumbbells clashing at the top, zero equipment clipping through head or body, zero floating limbs, zero bent steel, zero extra fingers, zero text, zero labels, zero arrows, zero watermark.
```

### 4. One-arm Dumbbell Row (`row.webp`)
- Ảnh đính kèm (`+`): `row_contract.png` (chưa có ảnh `row_stretch.png` đúng tư thế 0.0s; clip vẫn mở đầu theo khối TEMPO)
```text
[CAMERA & FRAME LOCK]
Static locked-off tripod camera, 50mm studio lens, zero pan, zero tilt, zero zoom, zero camera shake. Exact camera angle, framing and lighting matching the reference image, dark charcoal studio background (#141518), matte dark rubber gym floor, no studio light stands in frame. Seamless loop where the final frame returns smoothly to the exact starting pose.

[SUBJECT & ANATOMY LOCK]
Skinless matte cool-grey 3D anatomical male ecorche mannequin (no clothes, no hair, pale grey tendons) identical to the reference image. Vivid crimson-red highlight strictly locked on PRIMARY muscles (latissimus dorsi, rhomboid major, trapezius) and warm amber-orange highlight strictly locked on SECONDARY muscles (biceps brachii, brachialis). All other muscles stay matte cool-grey with zero color bleed. Subtle muscle fiber contraction intensification at peak squeeze.

[BIOMECHANICAL TRAJECTORY & JOINT LOCK]
Exercise: One-arm Dumbbell Row.
- Anchor & posture: same-side knee and hand on a flat bench, other foot flat on the floor, flat back close to parallel with the floor, neutral neck, hips square.
- Exact movement plane & path: the dumbbell travels in a slight arc from below the shoulder back toward the hip.
- Joint mechanics: shoulder extension with scapular retraction, elbow staying close to the torso and rising to back level or slightly higher.

[TEMPO & FLUID KINEMATICS]
Perform exactly ONE slow, textbook, fluid repetition with natural sinusoidal ease-in and ease-out velocity (zero jerky transitions, smooth continuous 24fps motion):
- 0.0s to 0.5s: stable starting posture (working arm hanging fully extended below the shoulder with the lat stretched).
- 0.5s to 2.0s: smooth controlled concentric row of the dumbbell toward the hip along the exact path.
- 2.0s to 2.4s: brief 0.4s hold at the top with the elbow at back level and the shoulder blade retracted (do NOT freeze longer than 0.4s).
- 2.4s to 5.0s: continuous smooth eccentric return, lowering the dumbbell until the elbow fully extends back to the exact 0.0s hanging stretch, completing 100% of the range of motion without stopping early.
- 5.0s to 5.5s: settle cleanly into the exact 0.0s starting frame for a seamless loop.

[EQUIPMENT PHYSICS]
Matte black and brushed steel flat bench and one hex dumbbell stays completely rigid and anchored to the floor. The bench stays rigid and anchored; the dumbbell stays solid in the hand with zero floating.

[STRICT NEGATIVES]
Zero camera movement, zero scene cuts, zero morphing into two-arm row or deadlift or any other exercise, zero twisting the torso to heave the weight, zero pulling straight up to the armpit instead of toward the hip, zero equipment clipping through head or body, zero floating limbs, zero bent steel, zero extra fingers, zero text, zero labels, zero arrows, zero watermark.
```

### 5. Pull-up (`pullUp.webp`)
- Ảnh đính kèm (`+`): `pullUp_contract.png` (chưa có ảnh `pullUp_stretch.png` đúng tư thế 0.0s; clip vẫn mở đầu theo khối TEMPO)
```text
[CAMERA & FRAME LOCK]
Static locked-off tripod camera, 50mm studio lens, zero pan, zero tilt, zero zoom, zero camera shake. Exact camera angle, framing and lighting matching the reference image, dark charcoal studio background (#141518), matte dark rubber gym floor, no studio light stands in frame. Seamless loop where the final frame returns smoothly to the exact starting pose.

[SUBJECT & ANATOMY LOCK]
Skinless matte cool-grey 3D anatomical male ecorche mannequin (no clothes, no hair, pale grey tendons) identical to the reference image. Vivid crimson-red highlight strictly locked on PRIMARY muscles (latissimus dorsi) and warm amber-orange highlight strictly locked on SECONDARY muscles (biceps brachii, brachialis, rhomboid major, trapezius). All other muscles stay matte cool-grey with zero color bleed. Subtle muscle fiber contraction intensification at peak squeeze.

[BIOMECHANICAL TRAJECTORY & JOINT LOCK]
Exercise: Overhand Pull-up.
- Anchor & posture: overhand grip slightly wider than the shoulders on a fixed straight bar, legs together and still slightly in front, braced core, neutral neck.
- Exact movement plane & path: the body rises vertically, bringing the upper chest toward the bar.
- Joint mechanics: shoulder adduction and depression with elbow flexion until the chin clears the bar.

[TEMPO & FLUID KINEMATICS]
Perform exactly ONE slow, textbook, fluid repetition with natural sinusoidal ease-in and ease-out velocity (zero jerky transitions, smooth continuous 24fps motion):
- 0.0s to 0.5s: stable starting posture (dead hang with both arms fully extended).
- 0.5s to 2.0s: smooth controlled concentric pull of the body up toward the bar along the exact path.
- 2.0s to 2.4s: brief 0.4s hold at the top with the chin above the bar (do NOT freeze longer than 0.4s).
- 2.4s to 5.0s: continuous smooth eccentric return, lowering the body until both elbows fully extend back to the exact 0.0s dead hang, completing 100% of the range of motion without stopping early.
- 5.0s to 5.5s: settle cleanly into the exact 0.0s starting frame for a seamless loop.

[EQUIPMENT PHYSICS]
Matte black and brushed steel pull-up bar stays completely rigid and anchored to the floor. The steel pull-up bar stays perfectly straight, rigid and fixed; the hands never slide along it.

[STRICT NEGATIVES]
Zero camera movement, zero scene cuts, zero morphing into muscle-up or lat pulldown or any other exercise, zero kipping or swinging the legs, zero stopping the descent before the arms fully extend, zero chin poking forward, zero equipment clipping through head or body, zero floating limbs, zero bent steel, zero extra fingers, zero text, zero labels, zero arrows, zero watermark.
```

### 6. Dumbbell Shoulder Press (`shoulderPress.webp`)
- Ảnh đính kèm (`+`): `shoulderPress_contract.png` (chưa có ảnh `shoulderPress_stretch.png` đúng tư thế 0.0s; clip vẫn mở đầu theo khối TEMPO)
```text
[CAMERA & FRAME LOCK]
Static locked-off tripod camera, 50mm studio lens, zero pan, zero tilt, zero zoom, zero camera shake. Exact camera angle, framing and lighting matching the reference image, dark charcoal studio background (#141518), matte dark rubber gym floor, no studio light stands in frame. Seamless loop where the final frame returns smoothly to the exact starting pose.

[SUBJECT & ANATOMY LOCK]
Skinless matte cool-grey 3D anatomical male ecorche mannequin (no clothes, no hair, pale grey tendons) identical to the reference image. Vivid crimson-red highlight strictly locked on PRIMARY muscles (deltoid, triceps brachii); no secondary highlight. All other muscles stay matte cool-grey with zero color bleed. Subtle muscle fiber contraction intensification at peak squeeze.

[BIOMECHANICAL TRAJECTORY & JOINT LOCK]
Exercise: Seated Dumbbell Shoulder Press.
- Anchor & posture: seated upright on a bench with back support, feet flat, neutral spine with no excessive lumbar arch, head still.
- Exact movement plane & path: both dumbbells press straight up overhead in the scapular plane, elbows about 30 degrees forward of the body line.
- Joint mechanics: shoulder flexion-abduction with elbow extension from dumbbells at ear level to near lockout overhead.

[TEMPO & FLUID KINEMATICS]
Perform exactly ONE slow, textbook, fluid repetition with natural sinusoidal ease-in and ease-out velocity (zero jerky transitions, smooth continuous 24fps motion):
- 0.0s to 0.5s: stable starting posture (both dumbbells at ear and shoulder level).
- 0.5s to 2.0s: smooth controlled concentric press of both dumbbells overhead along the exact path.
- 2.0s to 2.4s: brief 0.4s hold at near lockout overhead (do NOT freeze longer than 0.4s).
- 2.4s to 5.0s: continuous smooth eccentric return, lowering both dumbbells until they return to the exact 0.0s ear-level start, completing 100% of the range of motion without stopping early.
- 5.0s to 5.5s: settle cleanly into the exact 0.0s starting frame for a seamless loop.

[EQUIPMENT PHYSICS]
Matte black and brushed steel upright bench and two hex dumbbells stays completely rigid and anchored to the floor. The bench stays rigid and anchored; both dumbbells stay solid and move in mirror symmetry.

[STRICT NEGATIVES]
Zero camera movement, zero scene cuts, zero morphing into lateral raise or push press or any other exercise, zero excessive lower-back arch, zero elbows flared straight out to the sides at 0 degrees, zero dumbbells clashing overhead, zero equipment clipping through head or body, zero floating limbs, zero bent steel, zero extra fingers, zero text, zero labels, zero arrows, zero watermark.
```

### 7. Romanian Deadlift (`romanianDeadlift.webp`)
- Ảnh đính kèm (`+`): `romanianDeadlift_stretch.png` (chưa có ảnh `romanianDeadlift_contract.png` đúng tư thế 0.0s; clip vẫn mở đầu theo khối TEMPO)
```text
[CAMERA & FRAME LOCK]
Static locked-off tripod camera, 50mm studio lens, zero pan, zero tilt, zero zoom, zero camera shake. Exact camera angle, framing and lighting matching the reference image, dark charcoal studio background (#141518), matte dark rubber gym floor, no studio light stands in frame. Seamless loop where the final frame returns smoothly to the exact starting pose.

[SUBJECT & ANATOMY LOCK]
Skinless matte cool-grey 3D anatomical male ecorche mannequin (no clothes, no hair, pale grey tendons) identical to the reference image. Vivid crimson-red highlight strictly locked on PRIMARY muscles (gluteus maximus, hamstrings (biceps femoris, semitendinosus, semimembranosus)) and warm amber-orange highlight strictly locked on SECONDARY muscles (erector spinae, adductor magnus). All other muscles stay matte cool-grey with zero color bleed. Subtle muscle fiber contraction intensification at peak squeeze.

[BIOMECHANICAL TRAJECTORY & JOINT LOCK]
Exercise: Barbell Romanian Deadlift.
- Anchor & posture: standing hip-width, knees softly bent and fixed at 15-20 degrees, neutral spine, shoulders back, overhand grip just outside the thighs.
- Exact movement plane & path: the barbell slides close along the thighs and shins while the hips push straight back.
- Joint mechanics: pure hip hinge with the knee angle unchanged, descending to mid-shin until the hamstrings are fully stretched.

[TEMPO & FLUID KINEMATICS]
Perform exactly ONE slow, textbook, fluid repetition with natural sinusoidal ease-in and ease-out velocity (zero jerky transitions, smooth continuous 24fps motion):
- 0.0s to 0.5s: stable starting posture (standing tall holding the barbell at the thighs).
- 0.5s to 3.5s: smooth controlled eccentric hip hinge lowering the bar along the legs along the exact path.
- 3.5s to 3.9s: brief 0.4s hold at mid-shin with hamstrings fully stretched (do NOT freeze longer than 0.4s).
- 3.9s to 5.4s: continuous smooth concentric return, driving the hips forward to full hip extension back to the exact 0.0s standing posture, completing 100% of the range of motion without stopping early.
- 5.4s to 5.9s: settle cleanly into the exact 0.0s starting frame for a seamless loop.

[EQUIPMENT PHYSICS]
Matte black and brushed steel Olympic barbell with plates stays completely rigid and anchored to the floor. The barbell stays straight and level and keeps contact close to the legs with zero bending.

[STRICT NEGATIVES]
Zero camera movement, zero scene cuts, zero morphing into squat or conventional deadlift or any other exercise, zero rounded lower back, zero knees bending deep (turning into a squat), zero bar drifting away from the shins, zero equipment clipping through head or body, zero floating limbs, zero bent steel, zero extra fingers, zero text, zero labels, zero arrows, zero watermark.
```

### 8. Plank (`plank.webp`)
- Ảnh đính kèm (`+`): `plank_contract.png`
```text
[CAMERA & FRAME LOCK]
Static locked-off tripod camera, 50mm studio lens, zero pan, zero tilt, zero zoom, zero camera shake. Exact camera angle, framing and lighting matching the reference image, dark charcoal studio background (#141518), matte dark rubber gym floor, no studio light stands in frame. Seamless loop where the final frame returns smoothly to the exact starting pose.

[SUBJECT & ANATOMY LOCK]
Skinless matte cool-grey 3D anatomical male ecorche mannequin (no clothes, no hair, pale grey tendons) identical to the reference image. Vivid crimson-red highlight strictly locked on PRIMARY muscles (rectus abdominis, transversus abdominis, erector spinae); no secondary highlight. All other muscles stay matte cool-grey with zero color bleed. Subtle muscle fiber contraction intensification at peak squeeze.

[BIOMECHANICAL TRAJECTORY & JOINT LOCK]
Exercise: Forearm Plank (isometric hold).
- Anchor & posture: forearms on the mat with elbows at 90 degrees directly under the shoulders, toes on the mat, light posterior pelvic tilt.
- Exact movement plane & path: no travel: the body holds one straight line from ear to shoulder to hip to ankle.
- Joint mechanics: isometric hold; only subtle breathing movement of the ribcage.

[TEMPO & FLUID KINEMATICS]
Hold exactly ONE steady isometric position (no repetition):
- 0.0s to 6.0s: hold the forearm plank completely still with only subtle, slow ribcage breathing; core stays braced and the body line never changes.
- The final frame is identical to the 0.0s frame for a seamless loop (no rep, no travel).

[EQUIPMENT PHYSICS]
Only the dark rubber mat is present; forearms and toes stay fixed on it.

[STRICT NEGATIVES]
Zero camera movement, zero scene cuts, zero morphing into push-up or any other exercise, zero sagging lower back, zero hips piked high, zero shoulders collapsing between the shoulder blades, zero equipment clipping through head or body, zero floating limbs, zero bent steel, zero extra fingers, zero text, zero labels, zero arrows, zero watermark.
```

### 9. Dumbbell Biceps Curl (`bicepsCurl.webp`)
- Ảnh đính kèm (`+`): `bicepsCurl_contract.png` (chưa có ảnh `bicepsCurl_stretch.png` đúng tư thế 0.0s; clip vẫn mở đầu theo khối TEMPO)
```text
[CAMERA & FRAME LOCK]
Static locked-off tripod camera, 50mm studio lens, zero pan, zero tilt, zero zoom, zero camera shake. Exact camera angle, framing and lighting matching the reference image, dark charcoal studio background (#141518), matte dark rubber gym floor, no studio light stands in frame. Seamless loop where the final frame returns smoothly to the exact starting pose.

[SUBJECT & ANATOMY LOCK]
Skinless matte cool-grey 3D anatomical male ecorche mannequin (no clothes, no hair, pale grey tendons) identical to the reference image. Vivid crimson-red highlight strictly locked on PRIMARY muscles (biceps brachii) and warm amber-orange highlight strictly locked on SECONDARY muscles (brachialis). All other muscles stay matte cool-grey with zero color bleed. Subtle muscle fiber contraction intensification at peak squeeze.

[BIOMECHANICAL TRAJECTORY & JOINT LOCK]
Exercise: Standing Dumbbell Biceps Curl.
- Anchor & posture: standing tall, feet hip-width, upper arms pinned to the sides of the torso, palms facing forward (supinated), wrists neutral.
- Exact movement plane & path: the forearms sweep up in a circular arc while the upper arms stay fixed beside the torso.
- Joint mechanics: elbow flexion from about 170 degrees to a deep 40-45 degrees.

[TEMPO & FLUID KINEMATICS]
Perform exactly ONE slow, textbook, fluid repetition with natural sinusoidal ease-in and ease-out velocity (zero jerky transitions, smooth continuous 24fps motion):
- 0.0s to 0.5s: stable starting posture (arms hanging nearly straight at about 170 degrees).
- 0.5s to 2.0s: smooth controlled concentric curl of both dumbbells along the exact path.
- 2.0s to 2.4s: brief 0.4s hold at the top with elbows at 40-45 degrees (do NOT freeze longer than 0.4s).
- 2.4s to 5.0s: continuous smooth eccentric return, lowering both dumbbells until the elbows return to the exact 0.0s nearly straight 170-degree start, completing 100% of the range of motion without stopping early.
- 5.0s to 5.5s: settle cleanly into the exact 0.0s starting frame for a seamless loop.

[EQUIPMENT PHYSICS]
Matte black and brushed steel two hex dumbbells stays completely rigid and anchored to the floor. Both dumbbells stay solid and level in the hands with zero floating.

[STRICT NEGATIVES]
Zero camera movement, zero scene cuts, zero morphing into hammer curl or shoulder press or any other exercise, zero swinging the torso for momentum, zero elbows drifting forward, zero equipment clipping through head or body, zero floating limbs, zero bent steel, zero extra fingers, zero text, zero labels, zero arrows, zero watermark.
```

### 10. Barbell Bench Press (`barbellBenchPress.webp`)
- Ảnh đính kèm (`+`): `barbellBenchPress_stretch.png` (chưa có ảnh `barbellBenchPress_contract.png` đúng tư thế 0.0s; clip vẫn mở đầu theo khối TEMPO)
```text
[CAMERA & FRAME LOCK]
Static locked-off tripod camera, 50mm studio lens, zero pan, zero tilt, zero zoom, zero camera shake. Exact camera angle, framing and lighting matching the reference image, dark charcoal studio background (#141518), matte dark rubber gym floor, no studio light stands in frame. Seamless loop where the final frame returns smoothly to the exact starting pose.

[SUBJECT & ANATOMY LOCK]
Skinless matte cool-grey 3D anatomical male ecorche mannequin (no clothes, no hair, pale grey tendons) identical to the reference image. Vivid crimson-red highlight strictly locked on PRIMARY muscles (pectoralis major, deltoid, triceps brachii); no secondary highlight. All other muscles stay matte cool-grey with zero color bleed. Subtle muscle fiber contraction intensification at peak squeeze.

[BIOMECHANICAL TRAJECTORY & JOINT LOCK]
Exercise: Flat Barbell Bench Press.
- Anchor & posture: lying flat on the bench with head, retracted shoulder blades and glutes on the pad, both feet flat on the floor, mild natural thoracic arch.
- Exact movement plane & path: slight J-curve: from over the shoulders down to mid-lower sternum, then pressing up and slightly back over the shoulders.
- Joint mechanics: elbows tucked at 45 degrees, forearms vertical at the bottom, bar lightly touching the chest with no bounce.

[TEMPO & FLUID KINEMATICS]
Perform exactly ONE slow, textbook, fluid repetition with natural sinusoidal ease-in and ease-out velocity (zero jerky transitions, smooth continuous 24fps motion):
- 0.0s to 0.5s: stable starting posture (barbell at arm lockout directly over the shoulders).
- 0.5s to 3.1s: smooth controlled eccentric lowering of the bar to the lower chest along the exact path.
- 3.1s to 3.5s: brief 0.4s hold at a light touch on the lower chest (do NOT freeze longer than 0.4s).
- 3.5s to 5.0s: continuous smooth concentric return, pressing the bar up and slightly back until both elbows fully extend back to the exact 0.0s lockout over the shoulders, completing 100% of the range of motion without stopping early.
- 5.0s to 5.5s: settle cleanly into the exact 0.0s starting frame for a seamless loop.

[EQUIPMENT PHYSICS]
Matte black and brushed steel flat bench, barbell rack and Olympic barbell stays completely rigid and anchored to the floor. Bench and rack stay anchored; the barbell stays perfectly straight with zero bending or floating.

[STRICT NEGATIVES]
Zero camera movement, zero scene cuts, zero morphing into incline press or shoulder press or any other exercise, zero bouncing the bar off the chest, zero head or glutes lifting off the bench, zero elbows flared to 90 degrees, zero equipment clipping through head or body, zero floating limbs, zero bent steel, zero extra fingers, zero text, zero labels, zero arrows, zero watermark.
```

### 11. Incline Dumbbell Press (`inclinePress.webp`)
- Ảnh đính kèm (`+`): `inclinePress_contract.png`
```text
[CAMERA & FRAME LOCK]
Static locked-off tripod camera, 50mm studio lens, zero pan, zero tilt, zero zoom, zero camera shake. Exact camera angle, framing and lighting matching the reference image, dark charcoal studio background (#141518), matte dark rubber gym floor, no studio light stands in frame. Seamless loop where the final frame returns smoothly to the exact starting pose.

[SUBJECT & ANATOMY LOCK]
Skinless matte cool-grey 3D anatomical male ecorche mannequin (no clothes, no hair, pale grey tendons) identical to the reference image. Vivid crimson-red highlight strictly locked on PRIMARY muscles (pectoralis major, deltoid) and warm amber-orange highlight strictly locked on SECONDARY muscles (triceps brachii). All other muscles stay matte cool-grey with zero color bleed. Subtle muscle fiber contraction intensification at peak squeeze.

[BIOMECHANICAL TRAJECTORY & JOINT LOCK]
Exercise: Incline Dumbbell Press (30-degree bench).
- Anchor & posture: lying on a bench set to 30 degrees, shoulder blades retracted, lower back on the pad, feet flat on the floor.
- Exact movement plane & path: both dumbbells press vertically above the upper chest.
- Joint mechanics: dumbbells lower to upper-chest level with elbows at 45 degrees, then press to a soft lockout over the shoulders.

[TEMPO & FLUID KINEMATICS]
Perform exactly ONE slow, textbook, fluid repetition with natural sinusoidal ease-in and ease-out velocity (zero jerky transitions, smooth continuous 24fps motion):
- 0.0s to 0.5s: stable starting posture (both dumbbells at soft lockout above the upper chest).
- 0.5s to 3.1s: smooth controlled eccentric lowering of both dumbbells to upper-chest level along the exact path.
- 3.1s to 3.5s: brief 0.4s hold at the bottom at upper-chest level (do NOT freeze longer than 0.4s).
- 3.5s to 5.0s: continuous smooth concentric return, pressing both dumbbells up until both elbows extend back to the exact 0.0s soft lockout, completing 100% of the range of motion without stopping early.
- 5.0s to 5.5s: settle cleanly into the exact 0.0s starting frame for a seamless loop.

[EQUIPMENT PHYSICS]
Matte black and brushed steel 30-degree incline bench and two hex dumbbells stays completely rigid and anchored to the floor. The bench stays locked at 30 degrees and anchored; the dumbbells move in mirror symmetry.

[STRICT NEGATIVES]
Zero camera movement, zero scene cuts, zero morphing into flat bench press or shoulder press or any other exercise, zero bench set too steep at 45 degrees or more (turning into a shoulder press), zero lower back lifting off the pad, zero equipment clipping through head or body, zero floating limbs, zero bent steel, zero extra fingers, zero text, zero labels, zero arrows, zero watermark.
```

### 12. Lat Pulldown (`latPulldown.webp`)
- Ảnh đính kèm (`+`): `latPulldown_contract.png` (chưa có ảnh `latPulldown_stretch.png` đúng tư thế 0.0s; clip vẫn mở đầu theo khối TEMPO)
```text
[CAMERA & FRAME LOCK]
Static locked-off tripod camera, 50mm studio lens, zero pan, zero tilt, zero zoom, zero camera shake. Exact camera angle, framing and lighting matching the reference image, dark charcoal studio background (#141518), matte dark rubber gym floor, no studio light stands in frame. Seamless loop where the final frame returns smoothly to the exact starting pose.

[SUBJECT & ANATOMY LOCK]
Skinless matte cool-grey 3D anatomical male ecorche mannequin (no clothes, no hair, pale grey tendons) identical to the reference image. Vivid crimson-red highlight strictly locked on PRIMARY muscles (latissimus dorsi) and warm amber-orange highlight strictly locked on SECONDARY muscles (biceps brachii, brachialis, rhomboid major, trapezius). All other muscles stay matte cool-grey with zero color bleed. Subtle muscle fiber contraction intensification at peak squeeze.

[BIOMECHANICAL TRAJECTORY & JOINT LOCK]
Exercise: Wide-Grip Front Lat Pulldown.
- Anchor & posture: seated firmly, thighs locked under the knee pads, feet flat, torso upright with a slight 10-degree backward lean, chest lifted, neutral spine.
- Exact movement plane & path: the curved lat bar travels straight down IN FRONT OF THE FACE to upper-chest / clavicle level, never behind the neck.
- Joint mechanics: shoulder depression and adduction driving the elbows down and slightly inward toward the ribs; forearms stay vertical under the bar.

[TEMPO & FLUID KINEMATICS]
Perform exactly ONE slow, textbook, fluid repetition with natural sinusoidal ease-in and ease-out velocity (zero jerky transitions, smooth continuous 24fps motion):
- 0.0s to 0.5s: stable starting posture (arms extended overhead holding the wide bar with the lats stretched).
- 0.5s to 2.0s: smooth controlled concentric pull of the bar down in front of the chin along the exact path.
- 2.0s to 2.4s: brief 0.4s hold at the upper chest with the lats fully contracted (do NOT freeze longer than 0.4s).
- 2.4s to 5.0s: continuous smooth eccentric return, letting the bar travel straight back up until both elbows fully extend overhead back to the exact 0.0s stretched start, completing 100% of the range of motion without stopping early.
- 5.0s to 5.5s: settle cleanly into the exact 0.0s starting frame for a seamless loop.

[EQUIPMENT PHYSICS]
Matte black and brushed steel cable lat pulldown machine stays completely rigid and anchored to the floor. The steel cable stays straight and taut through the top pulley; the weight stack rises during the pull and lowers during the return in exact sync with the bar.

[STRICT NEGATIVES]
Zero camera movement, zero scene cuts, zero morphing into seated row or pull-up or any other exercise, zero pulling behind the neck, zero leaning back more than 30 degrees (turning into a row), zero cutting the return short, zero equipment clipping through head or body, zero floating limbs, zero bent steel, zero extra fingers, zero text, zero labels, zero arrows, zero watermark.
```

### 13. Seated Cable Row (`seatedRow.webp`)
- Ảnh đính kèm (`+`): `seatedRow_contract.png` (chưa có ảnh `seatedRow_stretch.png` đúng tư thế 0.0s; clip vẫn mở đầu theo khối TEMPO)
```text
[CAMERA & FRAME LOCK]
Static locked-off tripod camera, 50mm studio lens, zero pan, zero tilt, zero zoom, zero camera shake. Exact camera angle, framing and lighting matching the reference image, dark charcoal studio background (#141518), matte dark rubber gym floor, no studio light stands in frame. Seamless loop where the final frame returns smoothly to the exact starting pose.

[SUBJECT & ANATOMY LOCK]
Skinless matte cool-grey 3D anatomical male ecorche mannequin (no clothes, no hair, pale grey tendons) identical to the reference image. Vivid crimson-red highlight strictly locked on PRIMARY muscles (latissimus dorsi, rhomboid major, trapezius) and warm amber-orange highlight strictly locked on SECONDARY muscles (biceps brachii, brachialis). All other muscles stay matte cool-grey with zero color bleed. Subtle muscle fiber contraction intensification at peak squeeze.

[BIOMECHANICAL TRAJECTORY & JOINT LOCK]
Exercise: Seated Cable Row (V-handle).
- Anchor & posture: seated on the bench, feet on the platform with knees slightly bent, torso upright and nearly fixed, neutral spine.
- Exact movement plane & path: the V-handle travels horizontally toward the lower abdomen.
- Joint mechanics: from arms fully extended with the torso upright to both shoulder blades squeezed together, elbows sliding close to the ribs.

[TEMPO & FLUID KINEMATICS]
Perform exactly ONE slow, textbook, fluid repetition with natural sinusoidal ease-in and ease-out velocity (zero jerky transitions, smooth continuous 24fps motion):
- 0.0s to 0.5s: stable starting posture (arms fully extended forward holding the V-handle).
- 0.5s to 2.0s: smooth controlled concentric row of the handle to the lower abdomen along the exact path.
- 2.0s to 2.4s: brief 0.4s hold at the lower abdomen with shoulder blades squeezed (do NOT freeze longer than 0.4s).
- 2.4s to 5.0s: continuous smooth eccentric return, extending the arms until both elbows fully straighten back to the exact 0.0s start, completing 100% of the range of motion without stopping early.
- 5.0s to 5.5s: settle cleanly into the exact 0.0s starting frame for a seamless loop.

[EQUIPMENT PHYSICS]
Matte black and brushed steel seated cable row machine stays completely rigid and anchored to the floor. The steel cable stays straight and taut through the low pulley; the weight stack moves in exact sync with the handle.

[STRICT NEGATIVES]
Zero camera movement, zero scene cuts, zero morphing into lat pulldown or deadlift or any other exercise, zero leaning back to heave the weight, zero rounded lower back, zero shrugging the shoulders toward the ears, zero equipment clipping through head or body, zero floating limbs, zero bent steel, zero extra fingers, zero text, zero labels, zero arrows, zero watermark.
```

### 14. Leg Press (`legPress.webp`)
- Ảnh đính kèm (`+`): `legPress_contract.png`
```text
[CAMERA & FRAME LOCK]
Static locked-off tripod camera, 50mm studio lens, zero pan, zero tilt, zero zoom, zero camera shake. Exact camera angle, framing and lighting matching the reference image, dark charcoal studio background (#141518), matte dark rubber gym floor, no studio light stands in frame. Seamless loop where the final frame returns smoothly to the exact starting pose.

[SUBJECT & ANATOMY LOCK]
Skinless matte cool-grey 3D anatomical male ecorche mannequin (no clothes, no hair, pale grey tendons) identical to the reference image. Vivid crimson-red highlight strictly locked on PRIMARY muscles (quadriceps femoris, gluteus maximus) and warm amber-orange highlight strictly locked on SECONDARY muscles (hamstrings (biceps femoris, semitendinosus, semimembranosus)). All other muscles stay matte cool-grey with zero color bleed. Subtle muscle fiber contraction intensification at peak squeeze.

[BIOMECHANICAL TRAJECTORY & JOINT LOCK]
Exercise: 45-degree Leg Press.
- Anchor & posture: back and pelvis pressed into the seat pad, feet flat mid-platform about hip-width, hands on the side handles.
- Exact movement plane & path: the foot platform slides along its 45-degree rails with force spread evenly through the mid-foot.
- Joint mechanics: knees flex to about 90-105 degrees, stopping before the pelvis lifts, then extend without hard lockout.

[TEMPO & FLUID KINEMATICS]
Perform exactly ONE slow, textbook, fluid repetition with natural sinusoidal ease-in and ease-out velocity (zero jerky transitions, smooth continuous 24fps motion):
- 0.0s to 0.5s: stable starting posture (legs extended with knees soft, not locked).
- 0.5s to 3.1s: smooth controlled eccentric lowering of the platform along the exact path.
- 3.1s to 3.5s: brief 0.4s hold at knees at about 90-105 degrees (do NOT freeze longer than 0.4s).
- 3.5s to 5.0s: continuous smooth concentric return, pressing the platform until both knees extend back to the exact 0.0s soft-knee start, completing 100% of the range of motion without stopping early.
- 5.0s to 5.5s: settle cleanly into the exact 0.0s starting frame for a seamless loop.

[EQUIPMENT PHYSICS]
Matte black and brushed steel 45-degree leg press machine stays completely rigid and anchored to the floor. The sled stays on its rails; the frame stays rigid and anchored with zero wobble.

[STRICT NEGATIVES]
Zero camera movement, zero scene cuts, zero morphing into squat or leg extension or any other exercise, zero pelvis rolling off the back pad, zero knees snapping into hyperextension, zero equipment clipping through head or body, zero floating limbs, zero bent steel, zero extra fingers, zero text, zero labels, zero arrows, zero watermark.
```

### 15. Barbell Hip Thrust (`hipThrust.webp`)
- Ảnh đính kèm (`+`): `hipThrust_contract.png` (chưa có ảnh `hipThrust_stretch.png` đúng tư thế 0.0s; clip vẫn mở đầu theo khối TEMPO)
```text
[CAMERA & FRAME LOCK]
Static locked-off tripod camera, 50mm studio lens, zero pan, zero tilt, zero zoom, zero camera shake. Exact camera angle, framing and lighting matching the reference image, dark charcoal studio background (#141518), matte dark rubber gym floor, no studio light stands in frame. Seamless loop where the final frame returns smoothly to the exact starting pose.

[SUBJECT & ANATOMY LOCK]
Skinless matte cool-grey 3D anatomical male ecorche mannequin (no clothes, no hair, pale grey tendons) identical to the reference image. Vivid crimson-red highlight strictly locked on PRIMARY muscles (gluteus maximus) and warm amber-orange highlight strictly locked on SECONDARY muscles (hamstrings (biceps femoris, semitendinosus, semimembranosus), adductor magnus, gluteus medius). All other muscles stay matte cool-grey with zero color bleed. Subtle muscle fiber contraction intensification at peak squeeze.

[BIOMECHANICAL TRAJECTORY & JOINT LOCK]
Exercise: Barbell Hip Thrust.
- Anchor & posture: upper back across the bench edge, feet flat hip-width, padded barbell over the hip crease, chin tucked, ribs down.
- Exact movement plane & path: the hips drive straight up to a flat tabletop line from shoulders to knees.
- Joint mechanics: hip extension from a low flexed position to 0 degrees with shins vertical at the top.

[TEMPO & FLUID KINEMATICS]
Perform exactly ONE slow, textbook, fluid repetition with natural sinusoidal ease-in and ease-out velocity (zero jerky transitions, smooth continuous 24fps motion):
- 0.0s to 0.5s: stable starting posture (hips low with the barbell resting over the hip crease).
- 0.5s to 2.3s: smooth controlled concentric drive of the hips up to tabletop along the exact path.
- 2.3s to 2.7s: brief 0.4s hold at full hip extension with shins vertical (do NOT freeze longer than 0.4s).
- 2.7s to 5.0s: continuous smooth eccentric return, lowering the hips until they return to the exact 0.0s low start, completing 100% of the range of motion without stopping early.
- 5.0s to 5.5s: settle cleanly into the exact 0.0s starting frame for a seamless loop.

[EQUIPMENT PHYSICS]
Matte black and brushed steel bench and padded Olympic barbell stays completely rigid and anchored to the floor. The bench stays anchored; the barbell stays straight and level across the hips.

[STRICT NEGATIVES]
Zero camera movement, zero scene cuts, zero morphing into glute bridge on the floor or deadlift or any other exercise, zero arching the lower back instead of squeezing the glutes, zero feet placed too close or too far, zero equipment clipping through head or body, zero floating limbs, zero bent steel, zero extra fingers, zero text, zero labels, zero arrows, zero watermark.
```

### 16. Lying Leg Curl (`lyingLegCurl.webp`)
- Ảnh đính kèm (`+`): `lyingLegCurl_contract.png` (chưa có ảnh `lyingLegCurl_stretch.png` đúng tư thế 0.0s; clip vẫn mở đầu theo khối TEMPO)
```text
[CAMERA & FRAME LOCK]
Static locked-off tripod camera, 50mm studio lens, zero pan, zero tilt, zero zoom, zero camera shake. Exact camera angle, framing and lighting matching the reference image, dark charcoal studio background (#141518), matte dark rubber gym floor, no studio light stands in frame. Seamless loop where the final frame returns smoothly to the exact starting pose.

[SUBJECT & ANATOMY LOCK]
Skinless matte cool-grey 3D anatomical male ecorche mannequin (no clothes, no hair, pale grey tendons) identical to the reference image. Vivid crimson-red highlight strictly locked on PRIMARY muscles (hamstrings (biceps femoris, semitendinosus, semimembranosus)) and warm amber-orange highlight strictly locked on SECONDARY muscles (gastrocnemius). All other muscles stay matte cool-grey with zero color bleed. Subtle muscle fiber contraction intensification at peak squeeze.

[BIOMECHANICAL TRAJECTORY & JOINT LOCK]
Exercise: Lying Leg Curl.
- Anchor & posture: lying face down on the machine, pelvis pressed firmly into the pad, knees just off the pad edge, ankle roller above the heels.
- Exact movement plane & path: the ankle roller curls in a circular arc toward the glutes.
- Joint mechanics: knee flexion from nearly straight to a deep 110-120 degrees with the pelvis pinned.

[TEMPO & FLUID KINEMATICS]
Perform exactly ONE slow, textbook, fluid repetition with natural sinusoidal ease-in and ease-out velocity (zero jerky transitions, smooth continuous 24fps motion):
- 0.0s to 0.5s: stable starting posture (legs nearly straight).
- 0.5s to 2.0s: smooth controlled concentric curl of the roller toward the glutes along the exact path.
- 2.0s to 2.4s: brief 0.4s hold at knees at 110-120 degrees (do NOT freeze longer than 0.4s).
- 2.4s to 5.0s: continuous smooth eccentric return, lowering the roller until both knees extend back to the exact 0.0s nearly straight start, completing 100% of the range of motion without stopping early.
- 5.0s to 5.5s: settle cleanly into the exact 0.0s starting frame for a seamless loop.

[EQUIPMENT PHYSICS]
Matte black and brushed steel lying leg curl machine stays completely rigid and anchored to the floor. The machine frame stays rigid; the cable and weight stack move in exact sync with the roller.

[STRICT NEGATIVES]
Zero camera movement, zero scene cuts, zero morphing into leg extension or glute kickback or any other exercise, zero hips lifting off the pad during the curl, zero letting the roller drop fast, zero equipment clipping through head or body, zero floating limbs, zero bent steel, zero extra fingers, zero text, zero labels, zero arrows, zero watermark.
```

### 17. Standing Calf Raise (`calfRaise.webp`)
- Ảnh đính kèm (`+`): `calfRaise_contract.png` (chưa có ảnh `calfRaise_stretch.png` đúng tư thế 0.0s; clip vẫn mở đầu theo khối TEMPO)
```text
[CAMERA & FRAME LOCK]
Static locked-off tripod camera, 50mm studio lens, zero pan, zero tilt, zero zoom, zero camera shake. Exact camera angle, framing and lighting matching the reference image, dark charcoal studio background (#141518), matte dark rubber gym floor, no studio light stands in frame. Seamless loop where the final frame returns smoothly to the exact starting pose.

[SUBJECT & ANATOMY LOCK]
Skinless matte cool-grey 3D anatomical male ecorche mannequin (no clothes, no hair, pale grey tendons) identical to the reference image. Vivid crimson-red highlight strictly locked on PRIMARY muscles (gastrocnemius, soleus); no secondary highlight. All other muscles stay matte cool-grey with zero color bleed. Subtle muscle fiber contraction intensification at peak squeeze.

[BIOMECHANICAL TRAJECTORY & JOINT LOCK]
Exercise: Standing Machine Calf Raise.
- Anchor & posture: balls of the feet on the step edge, shoulders under the machine pads, knees straight and fixed for the whole rep, torso upright.
- Exact movement plane & path: the heels travel strictly vertically.
- Joint mechanics: ankle from deep dorsiflexion below the step edge to full plantarflexion on the toes.

[TEMPO & FLUID KINEMATICS]
Perform exactly ONE slow, textbook, fluid repetition with natural sinusoidal ease-in and ease-out velocity (zero jerky transitions, smooth continuous 24fps motion):
- 0.0s to 0.5s: stable starting posture (heels lowered below the step edge with the calves fully stretched).
- 0.5s to 2.0s: smooth controlled concentric rise onto the toes along the exact path.
- 2.0s to 2.4s: brief 0.4s hold at full height on the toes (do NOT freeze longer than 0.4s).
- 2.4s to 5.0s: continuous smooth eccentric return, lowering the heels until they return to the exact 0.0s deep stretch below the step edge, completing 100% of the range of motion without stopping early.
- 5.0s to 5.5s: settle cleanly into the exact 0.0s starting frame for a seamless loop.

[EQUIPMENT PHYSICS]
Matte black and brushed steel standing calf raise machine stays completely rigid and anchored to the floor. The machine frame stays rigid; the weight stack rises and lowers in exact sync with the shoulders.

[STRICT NEGATIVES]
Zero camera movement, zero scene cuts, zero morphing into squat or jump or any other exercise, zero bouncing quickly at the bottom (riding Achilles recoil), zero bending the knees, zero equipment clipping through head or body, zero floating limbs, zero bent steel, zero extra fingers, zero text, zero labels, zero arrows, zero watermark.
```

### 18. Dumbbell Lateral Raise (`lateralRaise.webp`)
- Ảnh đính kèm (`+`): `lateralRaise_contract.png` (chưa có ảnh `lateralRaise_stretch.png` đúng tư thế 0.0s; clip vẫn mở đầu theo khối TEMPO)
```text
[CAMERA & FRAME LOCK]
Static locked-off tripod camera, 50mm studio lens, zero pan, zero tilt, zero zoom, zero camera shake. Exact camera angle, framing and lighting matching the reference image, dark charcoal studio background (#141518), matte dark rubber gym floor, no studio light stands in frame. Seamless loop where the final frame returns smoothly to the exact starting pose.

[SUBJECT & ANATOMY LOCK]
Skinless matte cool-grey 3D anatomical male ecorche mannequin (no clothes, no hair, pale grey tendons) identical to the reference image. Vivid crimson-red highlight strictly locked on PRIMARY muscles (deltoid) and warm amber-orange highlight strictly locked on SECONDARY muscles (trapezius). All other muscles stay matte cool-grey with zero color bleed. Subtle muscle fiber contraction intensification at peak squeeze.

[BIOMECHANICAL TRAJECTORY & JOINT LOCK]
Exercise: Dumbbell Lateral Raise (scapular plane).
- Anchor & posture: standing tall, feet hip-width, slight fixed bend at the elbows, neutral spine, head still.
- Exact movement plane & path: both dumbbells rise out to the sides angled 30 degrees forward in the scapular plane.
- Joint mechanics: shoulder abduction from the sides of the thighs to shoulder height (85-90 degrees) with the elbow bend unchanged.

[TEMPO & FLUID KINEMATICS]
Perform exactly ONE slow, textbook, fluid repetition with natural sinusoidal ease-in and ease-out velocity (zero jerky transitions, smooth continuous 24fps motion):
- 0.0s to 0.5s: stable starting posture (dumbbells at the sides of the thighs).
- 0.5s to 2.0s: smooth controlled concentric raise of both dumbbells along the exact path.
- 2.0s to 2.4s: brief 0.4s hold at shoulder height (do NOT freeze longer than 0.4s).
- 2.4s to 5.0s: continuous smooth eccentric return, lowering both dumbbells until they return to the exact 0.0s position at the thighs, completing 100% of the range of motion without stopping early.
- 5.0s to 5.5s: settle cleanly into the exact 0.0s starting frame for a seamless loop.

[EQUIPMENT PHYSICS]
Matte black and brushed steel two hex dumbbells stays completely rigid and anchored to the floor. Both dumbbells stay solid and level and move in mirror symmetry.

[STRICT NEGATIVES]
Zero camera movement, zero scene cuts, zero morphing into front raise or shoulder press or any other exercise, zero raising above the shoulders and shrugging, zero rotating the thumbs sharply down, zero equipment clipping through head or body, zero floating limbs, zero bent steel, zero extra fingers, zero text, zero labels, zero arrows, zero watermark.
```

### 19. Cable Triceps Pushdown (`tricepsPushdown.webp`)
- Ảnh đính kèm (`+`): `tricepsPushdown_contract.png` (chưa có ảnh `tricepsPushdown_stretch.png` đúng tư thế 0.0s; clip vẫn mở đầu theo khối TEMPO)
```text
[CAMERA & FRAME LOCK]
Static locked-off tripod camera, 50mm studio lens, zero pan, zero tilt, zero zoom, zero camera shake. Exact camera angle, framing and lighting matching the reference image, dark charcoal studio background (#141518), matte dark rubber gym floor, no studio light stands in frame. Seamless loop where the final frame returns smoothly to the exact starting pose.

[SUBJECT & ANATOMY LOCK]
Skinless matte cool-grey 3D anatomical male ecorche mannequin (no clothes, no hair, pale grey tendons) identical to the reference image. Vivid crimson-red highlight strictly locked on PRIMARY muscles (triceps brachii); no secondary highlight. All other muscles stay matte cool-grey with zero color bleed. Subtle muscle fiber contraction intensification at peak squeeze.

[BIOMECHANICAL TRAJECTORY & JOINT LOCK]
Exercise: Cable Triceps Pushdown (rope).
- Anchor & posture: standing facing the high pulley, slight forward lean, elbows pinned to the sides of the ribs, wrists neutral.
- Exact movement plane & path: the rope travels straight down.
- Joint mechanics: elbow extension from about 95-105 degrees to full 180-degree extension while the upper arms stay still.

[TEMPO & FLUID KINEMATICS]
Perform exactly ONE slow, textbook, fluid repetition with natural sinusoidal ease-in and ease-out velocity (zero jerky transitions, smooth continuous 24fps motion):
- 0.0s to 0.5s: stable starting posture (elbows bent at about 100 degrees with the rope at chest level).
- 0.5s to 2.3s: smooth controlled concentric push of the rope straight down along the exact path.
- 2.3s to 2.7s: brief 0.4s hold at full elbow extension (do NOT freeze longer than 0.4s).
- 2.7s to 5.0s: continuous smooth eccentric return, letting the rope rise until the elbows bend back to the exact 0.0s 100-degree start, completing 100% of the range of motion without stopping early.
- 5.0s to 5.5s: settle cleanly into the exact 0.0s starting frame for a seamless loop.

[EQUIPMENT PHYSICS]
Matte black and brushed steel high-pulley cable station with rope stays completely rigid and anchored to the floor. The steel cable stays straight and taut through the high pulley; the weight stack moves in exact sync with the rope.

[STRICT NEGATIVES]
Zero camera movement, zero scene cuts, zero morphing into straight-arm pulldown or row or any other exercise, zero elbows drifting up and down, zero hunching the shoulders to push with body weight, zero equipment clipping through head or body, zero floating limbs, zero bent steel, zero extra fingers, zero text, zero labels, zero arrows, zero watermark.
```

### 20. Hammer Curl (`hammerCurl.webp`)
- Ảnh đính kèm (`+`): `hammerCurl_contract.png` (chưa có ảnh `hammerCurl_stretch.png` đúng tư thế 0.0s; clip vẫn mở đầu theo khối TEMPO)
```text
[CAMERA & FRAME LOCK]
Static locked-off tripod camera, 50mm studio lens, zero pan, zero tilt, zero zoom, zero camera shake. Exact camera angle, framing and lighting matching the reference image, dark charcoal studio background (#141518), matte dark rubber gym floor, no studio light stands in frame. Seamless loop where the final frame returns smoothly to the exact starting pose.

[SUBJECT & ANATOMY LOCK]
Skinless matte cool-grey 3D anatomical male ecorche mannequin (no clothes, no hair, pale grey tendons) identical to the reference image. Vivid crimson-red highlight strictly locked on PRIMARY muscles (brachialis, biceps brachii); no secondary highlight. All other muscles stay matte cool-grey with zero color bleed. Subtle muscle fiber contraction intensification at peak squeeze.

[BIOMECHANICAL TRAJECTORY & JOINT LOCK]
Exercise: Standing Dumbbell Hammer Curl.
- Anchor & posture: standing tall, upper arms fixed beside the torso, palms facing each other (neutral grip), wrists straight.
- Exact movement plane & path: the forearms sweep up in a circular arc with the neutral grip kept.
- Joint mechanics: elbow flexion from nearly straight to deeply bent while the upper arms stay still.

[TEMPO & FLUID KINEMATICS]
Perform exactly ONE slow, textbook, fluid repetition with natural sinusoidal ease-in and ease-out velocity (zero jerky transitions, smooth continuous 24fps motion):
- 0.0s to 0.5s: stable starting posture (arms hanging nearly straight).
- 0.5s to 2.0s: smooth controlled concentric curl of both dumbbells along the exact path.
- 2.0s to 2.4s: brief 0.4s hold at deep elbow flexion (do NOT freeze longer than 0.4s).
- 2.4s to 5.0s: continuous smooth eccentric return, lowering both dumbbells until the elbows return to the exact 0.0s nearly straight start, completing 100% of the range of motion without stopping early.
- 5.0s to 5.5s: settle cleanly into the exact 0.0s starting frame for a seamless loop.

[EQUIPMENT PHYSICS]
Matte black and brushed steel two hex dumbbells stays completely rigid and anchored to the floor. Both dumbbells stay solid and vertical in the hands with zero floating.

[STRICT NEGATIVES]
Zero camera movement, zero scene cuts, zero morphing into biceps curl or shoulder press or any other exercise, zero swinging the shoulders or back for momentum, zero bending the wrists, zero equipment clipping through head or body, zero floating limbs, zero bent steel, zero extra fingers, zero text, zero labels, zero arrows, zero watermark.
```

### 21. Conventional Deadlift (`deadlift.webp`)
- Ảnh đính kèm (`+`): `deadlift_stretch.png`
```text
[CAMERA & FRAME LOCK]
Static locked-off tripod camera, 50mm studio lens, zero pan, zero tilt, zero zoom, zero camera shake. Exact camera angle, framing and lighting matching the reference image, dark charcoal studio background (#141518), matte dark rubber gym floor, no studio light stands in frame. Seamless loop where the final frame returns smoothly to the exact starting pose.

[SUBJECT & ANATOMY LOCK]
Skinless matte cool-grey 3D anatomical male ecorche mannequin (no clothes, no hair, pale grey tendons) identical to the reference image. Vivid crimson-red highlight strictly locked on PRIMARY muscles (gluteus maximus, hamstrings (biceps femoris, semitendinosus, semimembranosus), erector spinae) and warm amber-orange highlight strictly locked on SECONDARY muscles (quadriceps femoris, trapezius, adductor magnus). All other muscles stay matte cool-grey with zero color bleed. Subtle muscle fiber contraction intensification at peak squeeze.

[BIOMECHANICAL TRAJECTORY & JOINT LOCK]
Exercise: Conventional Barbell Deadlift.
- Anchor & posture: feet hip-width, barbell over mid-foot, hips higher than knees, neutral spine, shoulders over the bar, arms straight.
- Exact movement plane & path: the barbell travels strictly vertically close along the shins and thighs from the floor to standing.
- Joint mechanics: hips and knees extend together to full lockout standing tall.

[TEMPO & FLUID KINEMATICS]
Perform exactly ONE slow, textbook, fluid repetition with natural sinusoidal ease-in and ease-out velocity (zero jerky transitions, smooth continuous 24fps motion):
- 0.0s to 0.5s: stable starting posture (setup at the floor with the bar over mid-foot).
- 0.5s to 2.3s: smooth controlled concentric pull of the bar from the floor to standing along the exact path.
- 2.3s to 2.7s: brief 0.4s hold at standing lockout (do NOT freeze longer than 0.4s).
- 2.7s to 5.0s: continuous smooth eccentric return, hinging the hips and bending the knees to lower the bar vertically back to the floor in the exact 0.0s setup, completing 100% of the range of motion without stopping early.
- 5.0s to 5.5s: settle cleanly into the exact 0.0s starting frame for a seamless loop.

[EQUIPMENT PHYSICS]
Matte black and brushed steel Olympic barbell with plates stays completely rigid and anchored to the floor. The barbell stays straight and level; the plates leave and return to the floor without bouncing.

[STRICT NEGATIVES]
Zero camera movement, zero scene cuts, zero morphing into Romanian deadlift or squat or any other exercise, zero rounded lower back, zero bar drifting away from the legs, zero leaning back excessively at lockout, zero equipment clipping through head or body, zero floating limbs, zero bent steel, zero extra fingers, zero text, zero labels, zero arrows, zero watermark.
```

### 22. Barbell Row (`barbellRow.webp`)
- Ảnh đính kèm (`+`): `barbellRow_contract.png` (chưa có ảnh `barbellRow_stretch.png` đúng tư thế 0.0s; clip vẫn mở đầu theo khối TEMPO)
```text
[CAMERA & FRAME LOCK]
Static locked-off tripod camera, 50mm studio lens, zero pan, zero tilt, zero zoom, zero camera shake. Exact camera angle, framing and lighting matching the reference image, dark charcoal studio background (#141518), matte dark rubber gym floor, no studio light stands in frame. Seamless loop where the final frame returns smoothly to the exact starting pose.

[SUBJECT & ANATOMY LOCK]
Skinless matte cool-grey 3D anatomical male ecorche mannequin (no clothes, no hair, pale grey tendons) identical to the reference image. Vivid crimson-red highlight strictly locked on PRIMARY muscles (latissimus dorsi, rhomboid major, trapezius) and warm amber-orange highlight strictly locked on SECONDARY muscles (biceps brachii, brachialis, erector spinae). All other muscles stay matte cool-grey with zero color bleed. Subtle muscle fiber contraction intensification at peak squeeze.

[BIOMECHANICAL TRAJECTORY & JOINT LOCK]
Exercise: Bent-over Barbell Row.
- Anchor & posture: torso hinged and fixed at 35-45 degrees, knees softly bent, neutral spine, overhand grip just outside the knees.
- Exact movement plane & path: the barbell travels toward the lower abdomen.
- Joint mechanics: from arms hanging straight below the knees to the bar lightly touching the lower abdomen with shoulder blades squeezed.

[TEMPO & FLUID KINEMATICS]
Perform exactly ONE slow, textbook, fluid repetition with natural sinusoidal ease-in and ease-out velocity (zero jerky transitions, smooth continuous 24fps motion):
- 0.0s to 0.5s: stable starting posture (arms hanging straight with the bar below the knees).
- 0.5s to 2.3s: smooth controlled concentric row of the bar to the lower abdomen along the exact path.
- 2.3s to 2.7s: brief 0.4s hold at the bar touching the lower abdomen (do NOT freeze longer than 0.4s).
- 2.7s to 5.0s: continuous smooth eccentric return, lowering the bar until both elbows fully extend back to the exact 0.0s hanging start, completing 100% of the range of motion without stopping early.
- 5.0s to 5.5s: settle cleanly into the exact 0.0s starting frame for a seamless loop.

[EQUIPMENT PHYSICS]
Matte black and brushed steel Olympic barbell with plates stays completely rigid and anchored to the floor. The barbell stays straight and level with zero bending or floating.

[STRICT NEGATIVES]
Zero camera movement, zero scene cuts, zero morphing into deadlift or upright row or any other exercise, zero torso rising upright into a shrug, zero jerking the hips for momentum, zero rounded lower back, zero equipment clipping through head or body, zero floating limbs, zero bent steel, zero extra fingers, zero text, zero labels, zero arrows, zero watermark.
```

### 23. Cable Chest Fly (`cableFly.webp`)
- Ảnh đính kèm (`+`): `cableFly_contract.png` (chưa có ảnh `cableFly_stretch.png` đúng tư thế 0.0s; clip vẫn mở đầu theo khối TEMPO)
```text
[CAMERA & FRAME LOCK]
Static locked-off tripod camera, 50mm studio lens, zero pan, zero tilt, zero zoom, zero camera shake. Exact camera angle, framing and lighting matching the reference image, dark charcoal studio background (#141518), matte dark rubber gym floor, no studio light stands in frame. Seamless loop where the final frame returns smoothly to the exact starting pose.

[SUBJECT & ANATOMY LOCK]
Skinless matte cool-grey 3D anatomical male ecorche mannequin (no clothes, no hair, pale grey tendons) identical to the reference image. Vivid crimson-red highlight strictly locked on PRIMARY muscles (pectoralis major) and warm amber-orange highlight strictly locked on SECONDARY muscles (deltoid). All other muscles stay matte cool-grey with zero color bleed. Subtle muscle fiber contraction intensification at peak squeeze.

[BIOMECHANICAL TRAJECTORY & JOINT LOCK]
Exercise: Standing Cable Chest Fly.
- Anchor & posture: standing centered between two cable stacks in a staggered stance, slight forward lean, elbows softly bent and fixed at 15-20 degrees.
- Exact movement plane & path: both hands sweep in a wide horizontal arc and meet in front of the mid-chest.
- Joint mechanics: horizontal shoulder adduction from arms open level with the torso (not behind the shoulders) to hands together, elbow angle unchanged.

[TEMPO & FLUID KINEMATICS]
Perform exactly ONE slow, textbook, fluid repetition with natural sinusoidal ease-in and ease-out velocity (zero jerky transitions, smooth continuous 24fps motion):
- 0.0s to 0.5s: stable starting posture (arms open wide level with the torso).
- 0.5s to 2.0s: smooth controlled concentric sweep of both handles together along the exact path.
- 2.0s to 2.4s: brief 0.4s hold at hands meeting in front of the mid-chest (do NOT freeze longer than 0.4s).
- 2.4s to 5.0s: continuous smooth eccentric return, opening both arms until they return to the exact 0.0s wide start, completing 100% of the range of motion without stopping early.
- 5.0s to 5.5s: settle cleanly into the exact 0.0s starting frame for a seamless loop.

[EQUIPMENT PHYSICS]
Matte black and brushed steel dual cable crossover station stays completely rigid and anchored to the floor. Both steel cables stay straight and taut through their pulleys; both weight stacks move in exact sync with the handles.

[STRICT NEGATIVES]
Zero camera movement, zero scene cuts, zero morphing into cable press or dumbbell fly on a bench or any other exercise, zero bending the elbows deeply into a press, zero leaning so far forward that balance is lost, zero equipment clipping through head or body, zero floating limbs, zero bent steel, zero extra fingers, zero text, zero labels, zero arrows, zero watermark.
```

### 24. Face Pull (`facePull.webp`)
- Ảnh đính kèm (`+`): `facePull_contract.png` (chưa có ảnh `facePull_stretch.png` đúng tư thế 0.0s; clip vẫn mở đầu theo khối TEMPO)
```text
[CAMERA & FRAME LOCK]
Static locked-off tripod camera, 50mm studio lens, zero pan, zero tilt, zero zoom, zero camera shake. Exact camera angle, framing and lighting matching the reference image, dark charcoal studio background (#141518), matte dark rubber gym floor, no studio light stands in frame. Seamless loop where the final frame returns smoothly to the exact starting pose.

[SUBJECT & ANATOMY LOCK]
Skinless matte cool-grey 3D anatomical male ecorche mannequin (no clothes, no hair, pale grey tendons) identical to the reference image. Vivid crimson-red highlight strictly locked on PRIMARY muscles (deltoid, rhomboid major, trapezius) and warm amber-orange highlight strictly locked on SECONDARY muscles (biceps brachii). All other muscles stay matte cool-grey with zero color bleed. Subtle muscle fiber contraction intensification at peak squeeze.

[BIOMECHANICAL TRAJECTORY & JOINT LOCK]
Exercise: Cable Face Pull (rope).
- Anchor & posture: standing facing a cable set at upper-chest height, staggered stance, neutral spine, torso still.
- Exact movement plane & path: the rope travels toward the face while both rope ends split apart and the shoulders rotate externally.
- Joint mechanics: from arms extended forward to both hands beside the ears with the elbows high at shoulder level.

[TEMPO & FLUID KINEMATICS]
Perform exactly ONE slow, textbook, fluid repetition with natural sinusoidal ease-in and ease-out velocity (zero jerky transitions, smooth continuous 24fps motion):
- 0.0s to 0.5s: stable starting posture (arms extended forward holding the rope).
- 0.5s to 2.0s: smooth controlled concentric pull of the rope toward the face along the exact path.
- 2.0s to 2.4s: brief 0.4s hold at hands beside the ears, elbows at shoulder height (do NOT freeze longer than 0.4s).
- 2.4s to 5.0s: continuous smooth eccentric return, extending the arms until both elbows fully straighten back to the exact 0.0s start, completing 100% of the range of motion without stopping early.
- 5.0s to 5.5s: settle cleanly into the exact 0.0s starting frame for a seamless loop.

[EQUIPMENT PHYSICS]
Matte black and brushed steel cable station with rope stays completely rigid and anchored to the floor. The steel cable stays straight and taut through the pulley; the weight stack moves in exact sync with the rope.

[STRICT NEGATIVES]
Zero camera movement, zero scene cuts, zero morphing into seated row or upright row or any other exercise, zero elbows dropping below the wrists (turning into a row), zero leaning back to jerk the rope, zero equipment clipping through head or body, zero floating limbs, zero bent steel, zero extra fingers, zero text, zero labels, zero arrows, zero watermark.
```

### 25. Cable Overhead Triceps Extension (`overheadTriceps.webp`)
- Ảnh đính kèm (`+`): `overheadTriceps_contract.png` (chưa có ảnh `overheadTriceps_stretch.png` đúng tư thế 0.0s; clip vẫn mở đầu theo khối TEMPO)
```text
[CAMERA & FRAME LOCK]
Static locked-off tripod camera, 50mm studio lens, zero pan, zero tilt, zero zoom, zero camera shake. Exact camera angle, framing and lighting matching the reference image, dark charcoal studio background (#141518), matte dark rubber gym floor, no studio light stands in frame. Seamless loop where the final frame returns smoothly to the exact starting pose.

[SUBJECT & ANATOMY LOCK]
Skinless matte cool-grey 3D anatomical male ecorche mannequin (no clothes, no hair, pale grey tendons) identical to the reference image. Vivid crimson-red highlight strictly locked on PRIMARY muscles (triceps brachii); no secondary highlight. All other muscles stay matte cool-grey with zero color bleed. Subtle muscle fiber contraction intensification at peak squeeze.

[BIOMECHANICAL TRAJECTORY & JOINT LOCK]
Exercise: Cable Overhead Triceps Extension (rope).
- Anchor & posture: facing away from the cable in a staggered stance, upper arms locked beside the head angled overhead, neutral spine, core braced.
- Exact movement plane & path: the forearms extend forward and up while the upper arms stay locked.
- Joint mechanics: elbow extension from deep flexion behind the head (long-head triceps fully stretched) to full extension.

[TEMPO & FLUID KINEMATICS]
Perform exactly ONE slow, textbook, fluid repetition with natural sinusoidal ease-in and ease-out velocity (zero jerky transitions, smooth continuous 24fps motion):
- 0.0s to 0.5s: stable starting posture (elbows deeply bent with the rope behind the head).
- 0.5s to 2.0s: smooth controlled concentric extension of both forearms along the exact path.
- 2.0s to 2.4s: brief 0.4s hold at full elbow extension (do NOT freeze longer than 0.4s).
- 2.4s to 5.0s: continuous smooth eccentric return, letting the rope travel back until the elbows bend back to the exact 0.0s deep stretch behind the head, completing 100% of the range of motion without stopping early.
- 5.0s to 5.5s: settle cleanly into the exact 0.0s starting frame for a seamless loop.

[EQUIPMENT PHYSICS]
Matte black and brushed steel cable station with rope stays completely rigid and anchored to the floor. The steel cable stays straight and taut through the pulley; the weight stack moves in exact sync with the rope.

[STRICT NEGATIVES]
Zero camera movement, zero scene cuts, zero morphing into pushdown or pullover or any other exercise, zero elbows flaring wide, zero arching the lower back while pulling the cable, zero equipment clipping through head or body, zero floating limbs, zero bent steel, zero extra fingers, zero text, zero labels, zero arrows, zero watermark.
```
