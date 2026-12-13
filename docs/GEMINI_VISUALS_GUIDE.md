# Prompt Gemini tạo ảnh pha cơ bắp (ảnh ghép nhiều pha)

Sinh tự động từ `tools/visuals/phase_targets.json` bằng `tools/visuals/make_prompts.py --all`. Không sửa tay file này; sửa checklist rồi sinh lại.

## Quy trình cho mỗi bài
1. Mở cuộc trò chuyện mới trên Gemini (tạo ảnh), không đính kèm ảnh.
2. Dán đúng khối prompt của bài. Mỗi lần tạo ra MỘT ảnh ghép: lưới 2x2 với 10 bài Compound trọng tâm (stretch, mid, contract, ô cuối lặp lại stretch), 2 ô với bài còn lại, 1 ô với Plank.
3. Tải ảnh về `Downloads` (tên mặc định `Gemini_Generated_Image_*.png`).
4. Cắt ô thành từng pha 960x720 vào thư mục chờ duyệt:
   `.venv-ai-eval\Scripts\python.exe tools/visuals/split_sheet.py <ảnh> <motion> --out tools/visuals/raw/staging`
5. Kiểm: đối chiếu từng ô với checklist (góc máy, bên tay, điểm tỳ, biên độ), chạy `tools/visuals/audit_assets.py` (kích thước, màu thân). Đạt mới chép vào `mobile/fit_gym_mobile/assets/exercise_visuals/`.

Lý do chọn ảnh ghép thay vì tạo từng pha: xem `docs/QUYET_DINH_ANH_PHA_CO_BAP.md`.

## Prompt 27 bài

### squat

```text
Create ONE 4:3 image laid out as a 2x2 grid of 4 equal 4:3 panels separated by thin solid black gaps. The bottom-right panel repeats panel 1 exactly.
Every panel shows the SAME mannequin, the SAME equipment and the SAME locked camera (identical position, angle, focal length, framing and mannequin size). Only the moving limbs change between panels.
Style lock (identical in every panel): photorealistic 3D anatomical render of a smooth matte neutral grey (#9A9A9A) muscular mannequin, smooth featureless modest mannequin pelvis with strictly zero genitalia, dark charcoal studio background #141518, matte black rubber floor mat, soft even top light, no glow, no bloom. Only the listed muscles are coloured: primary muscles matte crimson red #D32F2F, secondary muscles matte amber orange #F57C00, every other muscle stays grey. No text, no labels, no numbers, no arrows, no watermark.
Exercise: Barbell Back Squat. Equipment: one Olympic barbell with two black plates resting on the upper back (high-bar).
Camera: three-quarter view from the front-left at 45 degrees, camera at hip height, full body visible head to feet. The mannequin fills about 80% of the panel height.
Fixed in every panel: both feet flat on the mat, shoulder width, toes slightly out, same spot in every phase; barbell stays over mid-foot; heels never lift.
Primary muscles (crimson red): gluteus maximus, quadriceps femoris.
Secondary muscles (amber orange): biceps femoris, semitendinosus, semimembranosus, erector spinae.
Panel 1 (stretch), top-left: bottom position: knees flexed 90 to 115 degrees, hip crease level with or below the knee, torso leaning forward with a flat neutral spine, heels flat.
Panel 2 (mid), top-right: halfway position: knees flexed about halfway between the bottom and standing, thighs at roughly 45 degrees to the floor, same flat spine.
Panel 3 (contract), bottom-left: standing tall: hips and knees fully extended but not hyperextended, barbell still on the upper back, feet unchanged.
```

### lunge

```text
Create ONE 4:3 image laid out as a 2x2 grid of 4 equal 4:3 panels separated by thin solid black gaps. The bottom-right panel repeats panel 1 exactly.
Every panel shows the SAME mannequin, the SAME equipment and the SAME locked camera (identical position, angle, focal length, framing and mannequin size). Only the moving limbs change between panels.
Style lock (identical in every panel): photorealistic 3D anatomical render of a smooth matte neutral grey (#9A9A9A) muscular mannequin, smooth featureless modest mannequin pelvis with strictly zero genitalia, dark charcoal studio background #141518, matte black rubber floor mat, soft even top light, no glow, no bloom. Only the listed muscles are coloured: primary muscles matte crimson red #D32F2F, secondary muscles matte amber orange #F57C00, every other muscle stays grey. No text, no labels, no numbers, no arrows, no watermark.
Exercise: Bodyweight Forward Lunge. Equipment: no equipment, bodyweight only.
Camera: pure side view from the left (90 degrees), camera at hip height, full body visible. The mannequin fills about 80% of the panel height.
Fixed in every panel: left foot forward and right foot back in a long split stance, both feet stay on the same spots in every phase; torso upright; hands on hips.
Primary muscles (crimson red): gluteus maximus, quadriceps femoris, biceps femoris, semitendinosus, semimembranosus.
Secondary muscles (amber orange): gluteus medius, obliquus externus / internus, transversus abdominis.
Panel 1 (stretch), top-left: bottom of the lunge: front knee and back knee both bent to about 90 degrees, back knee just above the floor, front shin vertical, torso upright.
Panel 2 (mid), top-right: halfway up: both knees bent about halfway, hips halfway between the bottom and the top, split stance unchanged.
Panel 3 (contract), bottom-left: top of the split stance: both knees almost straight, standing tall with the feet still split front and back on the same spots.
```

### pushUp

```text
Create ONE 4:3 image laid out as a 2x2 grid of 4 equal 4:3 panels separated by thin solid black gaps. The bottom-right panel repeats panel 1 exactly.
Every panel shows the SAME mannequin, the SAME equipment and the SAME locked camera (identical position, angle, focal length, framing and mannequin size). Only the moving limbs change between panels.
Style lock (identical in every panel): photorealistic 3D anatomical render of a smooth matte neutral grey (#9A9A9A) muscular mannequin, smooth featureless modest mannequin pelvis with strictly zero genitalia, dark charcoal studio background #141518, matte black rubber floor mat, soft even top light, no glow, no bloom. Only the listed muscles are coloured: primary muscles matte crimson red #D32F2F, secondary muscles matte amber orange #F57C00, every other muscle stays grey. No text, no labels, no numbers, no arrows, no watermark.
Exercise: Push-up. Equipment: no equipment, exercise mat.
Camera: three-quarter view from the front-left at 30 degrees, camera 40 cm above the floor, whole body visible. The mannequin fills about 80% of the panel height.
Fixed in every panel: hands under the shoulders slightly wider than shoulder width, same spot in every phase; toes on the mat, same spot; body one straight line from head to heels, no sagging hips, no piked hips.
Primary muscles (crimson red): pectoralis major, deltoid (anterior deltoid (front head) only), triceps brachii.
Secondary muscles (amber orange): rectus abdominis, gluteus maximus, quadriceps femoris.
Where a muscle names a head, only that head is coloured; the parts not named stay grey.
Panel 1 (stretch), top-left: bottom position: elbows bent about 90 degrees and tucked about 45 degrees from the torso, chest 2 to 3 cm above the mat.
Panel 2 (mid), top-right: halfway up: elbows bent halfway, chest halfway between the mat and the top, body still a straight plank.
Panel 3 (contract), bottom-left: top position: elbows fully straight, shoulders over the hands, body a straight plank.
```

### benchPress

```text
Create ONE image: a horizontal sheet of 2 equal panels side by side, each panel 4:3, separated by a thin solid black vertical gap.
Every panel shows the SAME mannequin, the SAME equipment and the SAME locked camera (identical position, angle, focal length, framing and mannequin size). Only the moving limbs change between panels.
Style lock (identical in every panel): photorealistic 3D anatomical render of a smooth matte neutral grey (#9A9A9A) muscular mannequin, smooth featureless modest mannequin pelvis with strictly zero genitalia, dark charcoal studio background #141518, matte black rubber floor mat, soft even top light, no glow, no bloom. Only the listed muscles are coloured: primary muscles matte crimson red #D32F2F, secondary muscles matte amber orange #F57C00, every other muscle stays grey. No text, no labels, no numbers, no arrows, no watermark.
Exercise: Dumbbell Bench Press. Equipment: one flat bench and two hexagonal dumbbells.
Camera: three-quarter view from the lifter's left side at 45 degrees, camera slightly above bench height, whole body and bench visible. The mannequin fills about 80% of the panel height.
Fixed in every panel: back, head and hips flat on the bench in every phase; both feet flat on the floor, same spots.
Primary muscles (crimson red): pectoralis major, deltoid (anterior deltoid (front head) only), triceps brachii.
Where a muscle names a head, only that head is coloured; the parts not named stay grey.
Panel 1 (stretch), first from left: bottom position: dumbbells lowered wide beside the lower chest, elbows slightly below the bench surface, upper arms about 45 degrees from the torso.
Panel 2 (contract), second from left: top position: arms straight above the shoulders, dumbbells close together but not touching.
```

### row

```text
Create ONE image: a horizontal sheet of 2 equal panels side by side, each panel 4:3, separated by a thin solid black vertical gap.
Every panel shows the SAME mannequin, the SAME equipment and the SAME locked camera (identical position, angle, focal length, framing and mannequin size). Only the moving limbs change between panels.
Style lock (identical in every panel): photorealistic 3D anatomical render of a smooth matte neutral grey (#9A9A9A) muscular mannequin, smooth featureless modest mannequin pelvis with strictly zero genitalia, dark charcoal studio background #141518, matte black rubber floor mat, soft even top light, no glow, no bloom. Only the listed muscles are coloured: primary muscles matte crimson red #D32F2F, secondary muscles matte amber orange #F57C00, every other muscle stays grey. No text, no labels, no numbers, no arrows, no watermark.
Exercise: One-arm Dumbbell Row. Equipment: one flat bench and one hexagonal dumbbell in the right hand.
Camera: three-quarter rear view from the right side at 45 degrees so the working right arm faces the camera, whole body and bench visible. The mannequin fills about 80% of the panel height.
Fixed in every panel: left knee and the whole left shin resting flat along the bench top, left hand flat on the bench under the left shoulder, right foot flat on the floor, identical in every phase; the dumbbell is always in the RIGHT hand; torso flat and parallel to the floor like a tabletop, no twisting.
Primary muscles (crimson red): latissimus dorsi, rhomboid major, trapezius (middle and lower trapezius only).
Secondary muscles (amber orange): biceps brachii, brachialis.
Where a muscle names a head, only that head is coloured; the parts not named stay grey.
Only the right-side muscles are coloured; the matching muscles on the left side stay grey.
Panel 1 (stretch), first from left: bottom position: right elbow completely straight, right arm hanging vertically below the right shoulder, dumbbell a hand's width above the floor mat, well below the bench top, shoulder blade stretched forward.
Panel 2 (contract), second from left: top position: right elbow pulled up and back so it is level with or higher than the back, dumbbell beside the right hip, shoulder blade squeezed toward the spine.
```

### pullUp

```text
Create ONE 4:3 image laid out as a 2x2 grid of 4 equal 4:3 panels separated by thin solid black gaps. The bottom-right panel repeats panel 1 exactly.
Every panel shows the SAME mannequin, the SAME equipment and the SAME locked camera (identical position, angle, focal length, framing and mannequin size). Only the moving limbs change between panels.
Style lock (identical in every panel): photorealistic 3D anatomical render of a smooth matte neutral grey (#9A9A9A) muscular mannequin, smooth featureless modest mannequin pelvis with strictly zero genitalia, dark charcoal studio background #141518, matte black rubber floor mat, soft even top light, no glow, no bloom. Only the listed muscles are coloured: primary muscles matte crimson red #D32F2F, secondary muscles matte amber orange #F57C00, every other muscle stays grey. No text, no labels, no numbers, no arrows, no watermark.
Exercise: Pull-up. Equipment: one straight pull-up bar.
Camera: three-quarter rear view from behind-left at 30 degrees, whole body and the bar visible. The mannequin fills about 80% of the panel height.
Fixed in every panel: overhand grip slightly wider than shoulders, hands at the same spots on the bar in every phase; legs straight together, no swinging; feet never touch the floor.
Primary muscles (crimson red): latissimus dorsi.
Secondary muscles (amber orange): biceps brachii, brachialis, rhomboid major, trapezius (middle and lower trapezius only).
Where a muscle names a head, only that head is coloured; the parts not named stay grey.
Panel 1 (stretch), top-left: dead hang: arms fully straight overhead, body hanging vertically below the bar.
Panel 2 (mid), top-right: halfway: elbows bent halfway, head below the bar, body vertical.
Panel 3 (contract), bottom-left: top position: chin clearly above the bar, upper chest close to the bar, elbows pulled down beside the ribs.
```

### shoulderPress

```text
Create ONE image: a horizontal sheet of 2 equal panels side by side, each panel 4:3, separated by a thin solid black vertical gap.
Every panel shows the SAME mannequin, the SAME equipment and the SAME locked camera (identical position, angle, focal length, framing and mannequin size). Only the moving limbs change between panels.
Style lock (identical in every panel): photorealistic 3D anatomical render of a smooth matte neutral grey (#9A9A9A) muscular mannequin, smooth featureless modest mannequin pelvis with strictly zero genitalia, dark charcoal studio background #141518, matte black rubber floor mat, soft even top light, no glow, no bloom. Only the listed muscles are coloured: primary muscles matte crimson red #D32F2F, secondary muscles matte amber orange #F57C00, every other muscle stays grey. No text, no labels, no numbers, no arrows, no watermark.
Exercise: Seated Dumbbell Shoulder Press. Equipment: one upright bench with back support and two hexagonal dumbbells.
Camera: three-quarter view from the front-left at 30 degrees, whole body and bench visible. The mannequin fills about 80% of the panel height.
Fixed in every panel: back against the backrest in every phase; feet flat on the floor, same spots; elbows about 30 degrees forward of the body line (scapular plane).
Primary muscles (crimson red): deltoid (anterior and lateral deltoid; posterior deltoid stays grey), triceps brachii.
Where a muscle names a head, only that head is coloured; the parts not named stay grey.
Panel 1 (stretch), first from left: bottom position: dumbbells at ear and shoulder level, elbows bent about 90 degrees.
Panel 2 (contract), second from left: top position: elbows almost straight, dumbbells above the head.
```

### romanianDeadlift

```text
Create ONE 4:3 image laid out as a 2x2 grid of 4 equal 4:3 panels separated by thin solid black gaps. The bottom-right panel repeats panel 1 exactly.
Every panel shows the SAME mannequin, the SAME equipment and the SAME locked camera (identical position, angle, focal length, framing and mannequin size). Only the moving limbs change between panels.
Style lock (identical in every panel): photorealistic 3D anatomical render of a smooth matte neutral grey (#9A9A9A) muscular mannequin, smooth featureless modest mannequin pelvis with strictly zero genitalia, dark charcoal studio background #141518, matte black rubber floor mat, soft even top light, no glow, no bloom. Only the listed muscles are coloured: primary muscles matte crimson red #D32F2F, secondary muscles matte amber orange #F57C00, every other muscle stays grey. No text, no labels, no numbers, no arrows, no watermark.
Exercise: Romanian Deadlift. Equipment: one Olympic barbell with two black plates, held in both hands.
Camera: pure side view from the left (90 degrees), camera at hip height, full body visible. The mannequin fills about 80% of the panel height.
Fixed in every panel: feet hip width, same spot in every phase; knees soft and fixed at 15 to 20 degrees of bend; barbell slides in contact with the thighs and shins; flat neutral spine.
Primary muscles (crimson red): gluteus maximus, biceps femoris, semitendinosus, semimembranosus.
Secondary muscles (amber orange): erector spinae, adductor magnus.
Panel 1 (stretch), top-left: bottom position: hips pushed far back, torso hinged forward, barbell at mid-shin, knees still only 15 to 20 degrees bent.
Panel 2 (mid), top-right: halfway: barbell just below the knees, torso hinged halfway.
Panel 3 (contract), bottom-left: top position: standing tall with hips fully extended, barbell against the front of the thighs.
```

### plank

```text
Create ONE image: a horizontal sheet of 1 equal panels side by side, each panel 4:3, separated by a thin solid black vertical gap.
Every panel shows the SAME mannequin, the SAME equipment and the SAME locked camera (identical position, angle, focal length, framing and mannequin size). Only the moving limbs change between panels.
Style lock (identical in every panel): photorealistic 3D anatomical render of a smooth matte neutral grey (#9A9A9A) muscular mannequin, smooth featureless modest mannequin pelvis with strictly zero genitalia, dark charcoal studio background #141518, matte black rubber floor mat, soft even top light, no glow, no bloom. Only the listed muscles are coloured: primary muscles matte crimson red #D32F2F, secondary muscles matte amber orange #F57C00, every other muscle stays grey. No text, no labels, no numbers, no arrows, no watermark.
Exercise: Forearm Plank. Equipment: no equipment, exercise mat.
Camera: three-quarter view from the front-left at 30 degrees, camera 40 cm above the floor, whole body visible. The mannequin fills about 80% of the panel height.
Fixed in every panel: forearms on the mat, elbows directly under the shoulders.
Primary muscles (crimson red): rectus abdominis, transversus abdominis, erector spinae.
Panel 1 (contract), first from left: static hold: elbows bent 90 degrees under the shoulders, body one straight line from ears through shoulders, hips and ankles, slight posterior pelvic tilt.
```

### bicepsCurl

```text
Create ONE image: a horizontal sheet of 2 equal panels side by side, each panel 4:3, separated by a thin solid black vertical gap.
Every panel shows the SAME mannequin, the SAME equipment and the SAME locked camera (identical position, angle, focal length, framing and mannequin size). Only the moving limbs change between panels.
Style lock (identical in every panel): photorealistic 3D anatomical render of a smooth matte neutral grey (#9A9A9A) muscular mannequin, smooth featureless modest mannequin pelvis with strictly zero genitalia, dark charcoal studio background #141518, matte black rubber floor mat, soft even top light, no glow, no bloom. Only the listed muscles are coloured: primary muscles matte crimson red #D32F2F, secondary muscles matte amber orange #F57C00, every other muscle stays grey. No text, no labels, no numbers, no arrows, no watermark.
Exercise: Dumbbell Biceps Curl. Equipment: two hexagonal dumbbells, palms facing forward.
Camera: three-quarter view from the front-left at 30 degrees, full body visible. The mannequin fills about 80% of the panel height.
Fixed in every panel: standing tall, feet hip width, same spots; upper arms pinned to the sides of the torso in every phase.
Primary muscles (crimson red): biceps brachii.
Secondary muscles (amber orange): brachialis.
Panel 1 (stretch), first from left: bottom position: elbows almost straight at about 170 degrees, dumbbells beside the thighs, palms facing forward.
Panel 2 (contract), second from left: top position: elbows flexed to about 40 to 45 degrees, dumbbells near the shoulders, upper arms still vertical beside the torso.
```

### barbellBenchPress

```text
Create ONE 4:3 image laid out as a 2x2 grid of 4 equal 4:3 panels separated by thin solid black gaps. The bottom-right panel repeats panel 1 exactly.
Every panel shows the SAME mannequin, the SAME equipment and the SAME locked camera (identical position, angle, focal length, framing and mannequin size). Only the moving limbs change between panels.
Style lock (identical in every panel): photorealistic 3D anatomical render of a smooth matte neutral grey (#9A9A9A) muscular mannequin, smooth featureless modest mannequin pelvis with strictly zero genitalia, dark charcoal studio background #141518, matte black rubber floor mat, soft even top light, no glow, no bloom. Only the listed muscles are coloured: primary muscles matte crimson red #D32F2F, secondary muscles matte amber orange #F57C00, every other muscle stays grey. No text, no labels, no numbers, no arrows, no watermark.
Exercise: Barbell Bench Press. Equipment: one flat bench with a rack and one Olympic barbell with two black plates.
Camera: three-quarter view from the lifter's left side at 45 degrees, camera slightly above bench height, whole body, bench and rack visible. The mannequin fills about 80% of the panel height.
Fixed in every panel: back, head and hips flat on the bench in every phase; both feet flat on the floor; hands slightly wider than shoulders, same grip spots.
Primary muscles (crimson red): pectoralis major, deltoid (anterior deltoid (front head) only), triceps brachii.
Where a muscle names a head, only that head is coloured; the parts not named stay grey.
Panel 1 (stretch), top-left: bottom position: barbell lightly touching the mid to lower sternum (never the neck or face), forearms vertical, elbows about 45 degrees from the torso.
Panel 2 (mid), top-right: halfway: barbell halfway between the chest and lockout, elbows about 90 degrees.
Panel 3 (contract), bottom-left: top position: arms straight, barbell directly above the shoulders.
```

### inclinePress

```text
Create ONE image: a horizontal sheet of 2 equal panels side by side, each panel 4:3, separated by a thin solid black vertical gap.
Every panel shows the SAME mannequin, the SAME equipment and the SAME locked camera (identical position, angle, focal length, framing and mannequin size). Only the moving limbs change between panels.
Style lock (identical in every panel): photorealistic 3D anatomical render of a smooth matte neutral grey (#9A9A9A) muscular mannequin, smooth featureless modest mannequin pelvis with strictly zero genitalia, dark charcoal studio background #141518, matte black rubber floor mat, soft even top light, no glow, no bloom. Only the listed muscles are coloured: primary muscles matte crimson red #D32F2F, secondary muscles matte amber orange #F57C00, every other muscle stays grey. No text, no labels, no numbers, no arrows, no watermark.
Exercise: Incline Dumbbell Press. Equipment: one adjustable bench set to a 30 degree incline and two hexagonal dumbbells.
Camera: three-quarter view from the lifter's left side at 45 degrees, whole body and bench visible. The mannequin fills about 80% of the panel height.
Fixed in every panel: back and head on the 30 degree bench in every phase; feet flat on the floor.
Primary muscles (crimson red): pectoralis major, deltoid (anterior deltoid (front head) only).
Secondary muscles (amber orange): triceps brachii.
Where a muscle names a head, only that head is coloured; the parts not named stay grey.
Panel 1 (stretch), first from left: bottom position: dumbbells level with the upper chest, upper arms about 45 degrees from the torso.
Panel 2 (contract), second from left: top position: arms straight above the shoulders, dumbbells close together.
```

### latPulldown

```text
Create ONE 4:3 image laid out as a 2x2 grid of 4 equal 4:3 panels separated by thin solid black gaps. The bottom-right panel repeats panel 1 exactly.
Every panel shows the SAME mannequin, the SAME equipment and the SAME locked camera (identical position, angle, focal length, framing and mannequin size). Only the moving limbs change between panels.
Style lock (identical in every panel): photorealistic 3D anatomical render of a smooth matte neutral grey (#9A9A9A) muscular mannequin, smooth featureless modest mannequin pelvis with strictly zero genitalia, dark charcoal studio background #141518, matte black rubber floor mat, soft even top light, no glow, no bloom. Only the listed muscles are coloured: primary muscles matte crimson red #D32F2F, secondary muscles matte amber orange #F57C00, every other muscle stays grey. No text, no labels, no numbers, no arrows, no watermark.
Exercise: Lat Pulldown. Equipment: one lat pulldown machine with a wide curved bar and thigh pads.
Camera: left side view rotated 20 degrees toward the back, so the bar path in front of the face and the left side of the back are both visible, whole machine visible. The mannequin fills about 80% of the panel height.
Fixed in every panel: seated with thighs under the pads in every phase; torso leaning back only about 10 degrees; the bar always travels IN FRONT of the face, never behind the head.
Primary muscles (crimson red): latissimus dorsi.
Secondary muscles (amber orange): biceps brachii, brachialis, rhomboid major, trapezius (middle and lower trapezius only).
Where a muscle names a head, only that head is coloured; the parts not named stay grey.
Panel 1 (stretch), top-left: top position: arms fully straight overhead holding the bar, lats stretched.
Panel 2 (mid), top-right: halfway: bar at forehead level in front of the face, elbows bent halfway.
Panel 3 (contract), bottom-left: bottom position: bar at the upper chest in front of the collarbone, elbows down and back beside the ribs.
```

### seatedRow

```text
Create ONE image: a horizontal sheet of 2 equal panels side by side, each panel 4:3, separated by a thin solid black vertical gap.
Every panel shows the SAME mannequin, the SAME equipment and the SAME locked camera (identical position, angle, focal length, framing and mannequin size). Only the moving limbs change between panels.
Style lock (identical in every panel): photorealistic 3D anatomical render of a smooth matte neutral grey (#9A9A9A) muscular mannequin, smooth featureless modest mannequin pelvis with strictly zero genitalia, dark charcoal studio background #141518, matte black rubber floor mat, soft even top light, no glow, no bloom. Only the listed muscles are coloured: primary muscles matte crimson red #D32F2F, secondary muscles matte amber orange #F57C00, every other muscle stays grey. No text, no labels, no numbers, no arrows, no watermark.
Exercise: Seated Cable Row. Equipment: one seated cable row machine with a V-handle and foot plate.
Camera: pure side view from the left (90 degrees), whole body and machine visible. The mannequin fills about 80% of the panel height.
Fixed in every panel: feet on the foot plate, knees slightly bent, same in every phase; torso upright and nearly still.
Primary muscles (crimson red): latissimus dorsi, rhomboid major, trapezius (middle and lower trapezius only).
Secondary muscles (amber orange): biceps brachii, brachialis.
Where a muscle names a head, only that head is coloured; the parts not named stay grey.
Panel 1 (stretch), first from left: start position: arms fully straight forward holding the V-handle, torso upright, shoulder blades spread.
Panel 2 (contract), second from left: end position: V-handle pulled to the lower abdomen, elbows behind the torso, shoulder blades squeezed together.
```

### legPress

```text
Create ONE 4:3 image laid out as a 2x2 grid of 4 equal 4:3 panels separated by thin solid black gaps. The bottom-right panel repeats panel 1 exactly.
Every panel shows the SAME mannequin, the SAME equipment and the SAME locked camera (identical position, angle, focal length, framing and mannequin size). Only the moving limbs change between panels.
Style lock (identical in every panel): photorealistic 3D anatomical render of a smooth matte neutral grey (#9A9A9A) muscular mannequin, smooth featureless modest mannequin pelvis with strictly zero genitalia, dark charcoal studio background #141518, matte black rubber floor mat, soft even top light, no glow, no bloom. Only the listed muscles are coloured: primary muscles matte crimson red #D32F2F, secondary muscles matte amber orange #F57C00, every other muscle stays grey. No text, no labels, no numbers, no arrows, no watermark.
Exercise: 45-degree Leg Press. Equipment: one 45 degree sled leg press machine with plates.
Camera: pure side view from the left (90 degrees), whole body and machine visible. The mannequin fills about 80% of the panel height.
Fixed in every panel: back and hips pressed against the seat pad in every phase; feet mid-platform, same spot on the platform.
Primary muscles (crimson red): quadriceps femoris, gluteus maximus.
Secondary muscles (amber orange): biceps femoris, semitendinosus, semimembranosus.
Panel 1 (stretch), top-left: bottom position: knees flexed 90 to 105 degrees, hips still on the pad.
Panel 2 (mid), top-right: halfway: knees flexed about halfway, sled halfway along the rail.
Panel 3 (contract), bottom-left: top position: knees almost straight but not locked, sled pushed up the rail.
```

### hipThrust

```text
Create ONE image: a horizontal sheet of 2 equal panels side by side, each panel 4:3, separated by a thin solid black vertical gap.
Every panel shows the SAME mannequin, the SAME equipment and the SAME locked camera (identical position, angle, focal length, framing and mannequin size). Only the moving limbs change between panels.
Style lock (identical in every panel): photorealistic 3D anatomical render of a smooth matte neutral grey (#9A9A9A) muscular mannequin, smooth featureless modest mannequin pelvis with strictly zero genitalia, dark charcoal studio background #141518, matte black rubber floor mat, soft even top light, no glow, no bloom. Only the listed muscles are coloured: primary muscles matte crimson red #D32F2F, secondary muscles matte amber orange #F57C00, every other muscle stays grey. No text, no labels, no numbers, no arrows, no watermark.
Exercise: Barbell Hip Thrust. Equipment: one flat bench and one padded Olympic barbell with plates across the hips.
Camera: pure side view from the left (90 degrees), whole body and bench visible. The mannequin fills about 80% of the panel height.
Fixed in every panel: upper back on the bench edge in every phase; feet flat on the floor, same spots.
Primary muscles (crimson red): gluteus maximus.
Secondary muscles (amber orange): biceps femoris, semitendinosus, semimembranosus, adductor magnus, gluteus medius.
Panel 1 (stretch), first from left: bottom position: hips lowered toward the floor, hips flexed.
Panel 2 (contract), second from left: top position: hips fully extended to 0 degrees, torso and thighs one horizontal line like a tabletop, shins vertical.
```

### lyingLegCurl

```text
Create ONE image: a horizontal sheet of 2 equal panels side by side, each panel 4:3, separated by a thin solid black vertical gap.
Every panel shows the SAME mannequin, the SAME equipment and the SAME locked camera (identical position, angle, focal length, framing and mannequin size). Only the moving limbs change between panels.
Style lock (identical in every panel): photorealistic 3D anatomical render of a smooth matte neutral grey (#9A9A9A) muscular mannequin, smooth featureless modest mannequin pelvis with strictly zero genitalia, dark charcoal studio background #141518, matte black rubber floor mat, soft even top light, no glow, no bloom. Only the listed muscles are coloured: primary muscles matte crimson red #D32F2F, secondary muscles matte amber orange #F57C00, every other muscle stays grey. No text, no labels, no numbers, no arrows, no watermark.
Exercise: Lying Leg Curl. Equipment: one lying leg curl machine with an ankle roller pad.
Camera: pure side view from the left (90 degrees), whole body and machine visible. The mannequin fills about 80% of the panel height.
Fixed in every panel: the SAME machine in every phase; lying face down, chest and hips pressed flat on the pad in every phase, pelvis never lifts; hands on the handles.
Primary muscles (crimson red): biceps femoris, semitendinosus, semimembranosus.
Secondary muscles (amber orange): gastrocnemius.
Panel 1 (stretch), first from left: start position: knees almost straight, roller pad on the back of the ankles.
Panel 2 (contract), second from left: end position: knees flexed 110 to 120 degrees, roller pad curled toward the glutes, hips still flat on the pad.
```

### legExtension

```text
Create ONE image: a horizontal sheet of 2 equal panels side by side, each panel 4:3, separated by a thin solid black vertical gap.
Every panel shows the SAME mannequin, the SAME equipment and the SAME locked camera (identical position, angle, focal length, framing and mannequin size). Only the moving limbs change between panels.
Style lock (identical in every panel): photorealistic 3D anatomical render of a smooth matte neutral grey (#9A9A9A) muscular mannequin, smooth featureless modest mannequin pelvis with strictly zero genitalia, dark charcoal studio background #141518, matte black rubber floor mat, soft even top light, no glow, no bloom. Only the listed muscles are coloured: primary muscles matte crimson red #D32F2F, secondary muscles matte amber orange #F57C00, every other muscle stays grey. No text, no labels, no numbers, no arrows, no watermark.
Exercise: Leg Extension. Equipment: one leg extension machine with an ankle roller pad.
Camera: pure side view from the left (90 degrees), whole body and machine visible. The mannequin fills about 80% of the panel height.
Fixed in every panel: the SAME machine in every phase; back against the backrest, hips on the seat in every phase; knee joint aligned with the machine pivot.
Primary muscles (crimson red): quadriceps femoris.
Panel 1 (stretch), first from left: start position: knees flexed 90 degrees, roller pad on the front of the ankles.
Panel 2 (contract), second from left: end position: knees fully straight at 0 degrees of flexion, legs horizontal.
```

### calfRaise

```text
Create ONE image: a horizontal sheet of 2 equal panels side by side, each panel 4:3, separated by a thin solid black vertical gap.
Every panel shows the SAME mannequin, the SAME equipment and the SAME locked camera (identical position, angle, focal length, framing and mannequin size). Only the moving limbs change between panels.
Style lock (identical in every panel): photorealistic 3D anatomical render of a smooth matte neutral grey (#9A9A9A) muscular mannequin, smooth featureless modest mannequin pelvis with strictly zero genitalia, dark charcoal studio background #141518, matte black rubber floor mat, soft even top light, no glow, no bloom. Only the listed muscles are coloured: primary muscles matte crimson red #D32F2F, secondary muscles matte amber orange #F57C00, every other muscle stays grey. No text, no labels, no numbers, no arrows, no watermark.
Exercise: Standing Calf Raise. Equipment: one standing calf raise machine with shoulder pads and a step platform.
Camera: pure side view from the left (90 degrees), whole body and machine visible, feet clearly visible. The mannequin fills about 80% of the panel height.
Fixed in every panel: knees straight in every phase; balls of the feet on the step edge, same spot.
Primary muscles (crimson red): gastrocnemius, soleus.
Panel 1 (stretch), first from left: bottom position: heels dropped clearly below the step edge, calves stretched.
Panel 2 (contract), second from left: top position: up on the toes as high as possible, heels well above the step edge.
```

### lateralRaise

```text
Create ONE image: a horizontal sheet of 2 equal panels side by side, each panel 4:3, separated by a thin solid black vertical gap.
Every panel shows the SAME mannequin, the SAME equipment and the SAME locked camera (identical position, angle, focal length, framing and mannequin size). Only the moving limbs change between panels.
Style lock (identical in every panel): photorealistic 3D anatomical render of a smooth matte neutral grey (#9A9A9A) muscular mannequin, smooth featureless modest mannequin pelvis with strictly zero genitalia, dark charcoal studio background #141518, matte black rubber floor mat, soft even top light, no glow, no bloom. Only the listed muscles are coloured: primary muscles matte crimson red #D32F2F, secondary muscles matte amber orange #F57C00, every other muscle stays grey. No text, no labels, no numbers, no arrows, no watermark.
Exercise: Dumbbell Lateral Raise. Equipment: two hexagonal dumbbells.
Camera: front view rotated 20 degrees to the left, full body visible. The mannequin fills about 80% of the panel height.
Fixed in every panel: standing tall, feet hip width, same spots; elbows slightly bent and fixed; arms 30 degrees forward of the body line (scapular plane).
Primary muscles (crimson red): deltoid (lateral deltoid (middle head) only).
Secondary muscles (amber orange): trapezius (upper trapezius only).
Where a muscle names a head, only that head is coloured; the parts not named stay grey.
Panel 1 (stretch), first from left: bottom position: dumbbells beside the thighs.
Panel 2 (contract), second from left: top position: arms raised to shoulder height at 85 to 90 degrees, not above the shoulders.
```

### tricepsPushdown

```text
Create ONE image: a horizontal sheet of 2 equal panels side by side, each panel 4:3, separated by a thin solid black vertical gap.
Every panel shows the SAME mannequin, the SAME equipment and the SAME locked camera (identical position, angle, focal length, framing and mannequin size). Only the moving limbs change between panels.
Style lock (identical in every panel): photorealistic 3D anatomical render of a smooth matte neutral grey (#9A9A9A) muscular mannequin, smooth featureless modest mannequin pelvis with strictly zero genitalia, dark charcoal studio background #141518, matte black rubber floor mat, soft even top light, no glow, no bloom. Only the listed muscles are coloured: primary muscles matte crimson red #D32F2F, secondary muscles matte amber orange #F57C00, every other muscle stays grey. No text, no labels, no numbers, no arrows, no watermark.
Exercise: Cable Triceps Pushdown. Equipment: one high-pulley cable machine with a rope attachment.
Camera: pure side view from the left (90 degrees), whole body and cable machine visible. The mannequin fills about 80% of the panel height.
Fixed in every panel: elbows pinned to the sides of the ribs in every phase; standing tall, same foot spots.
Primary muscles (crimson red): triceps brachii.
Panel 1 (stretch), first from left: top position: elbows flexed 95 to 105 degrees, hands at chest height.
Panel 2 (contract), second from left: bottom position: elbows fully straight at 180 degrees, hands beside the thighs.
```

### hammerCurl

```text
Create ONE image: a horizontal sheet of 2 equal panels side by side, each panel 4:3, separated by a thin solid black vertical gap.
Every panel shows the SAME mannequin, the SAME equipment and the SAME locked camera (identical position, angle, focal length, framing and mannequin size). Only the moving limbs change between panels.
Style lock (identical in every panel): photorealistic 3D anatomical render of a smooth matte neutral grey (#9A9A9A) muscular mannequin, smooth featureless modest mannequin pelvis with strictly zero genitalia, dark charcoal studio background #141518, matte black rubber floor mat, soft even top light, no glow, no bloom. Only the listed muscles are coloured: primary muscles matte crimson red #D32F2F, secondary muscles matte amber orange #F57C00, every other muscle stays grey. No text, no labels, no numbers, no arrows, no watermark.
Exercise: Hammer Curl. Equipment: two hexagonal dumbbells, palms facing each other (neutral grip).
Camera: three-quarter view from the front-left at 30 degrees, full body visible. The mannequin fills about 80% of the panel height.
Fixed in every panel: standing tall, same foot spots; upper arms pinned to the torso; wrists straight.
Primary muscles (crimson red): brachialis, biceps brachii.
Panel 1 (stretch), first from left: bottom position: elbows almost straight, dumbbells beside the thighs, palms facing each other.
Panel 2 (contract), second from left: top position: elbows fully flexed, dumbbells near the shoulders, palms still facing each other.
```

### deadlift

```text
Create ONE 4:3 image laid out as a 2x2 grid of 4 equal 4:3 panels separated by thin solid black gaps. The bottom-right panel repeats panel 1 exactly.
Every panel shows the SAME mannequin, the SAME equipment and the SAME locked camera (identical position, angle, focal length, framing and mannequin size). Only the moving limbs change between panels.
Style lock (identical in every panel): photorealistic 3D anatomical render of a smooth matte neutral grey (#9A9A9A) muscular mannequin, smooth featureless modest mannequin pelvis with strictly zero genitalia, dark charcoal studio background #141518, matte black rubber floor mat, soft even top light, no glow, no bloom. Only the listed muscles are coloured: primary muscles matte crimson red #D32F2F, secondary muscles matte amber orange #F57C00, every other muscle stays grey. No text, no labels, no numbers, no arrows, no watermark.
Exercise: Conventional Deadlift. Equipment: one Olympic barbell with two black plates.
Camera: pure side view from the left (90 degrees), camera at hip height, full body visible. The mannequin fills about 80% of the panel height.
Fixed in every panel: feet hip width under the bar, same spot in every phase; both hands gripping the bar just outside the knees in every phase; barbell travels vertically against the shins and thighs; flat neutral spine.
Primary muscles (crimson red): gluteus maximus, biceps femoris, semitendinosus, semimembranosus, erector spinae.
Secondary muscles (amber orange): quadriceps femoris, trapezius (upper and middle trapezius), adductor magnus.
Where a muscle names a head, only that head is coloured; the parts not named stay grey.
Panel 1 (stretch), top-left: start position: barbell on the floor over mid-foot, hips higher than the knees, shins touching the bar, arms straight.
Panel 2 (mid), top-right: halfway: barbell just above the knees, hips and knees extending together.
Panel 3 (contract), bottom-left: lockout: standing tall with hips and knees extended, barbell against the upper thighs, no backward lean.
```

### barbellRow

```text
Create ONE 4:3 image laid out as a 2x2 grid of 4 equal 4:3 panels separated by thin solid black gaps. The bottom-right panel repeats panel 1 exactly.
Every panel shows the SAME mannequin, the SAME equipment and the SAME locked camera (identical position, angle, focal length, framing and mannequin size). Only the moving limbs change between panels.
Style lock (identical in every panel): photorealistic 3D anatomical render of a smooth matte neutral grey (#9A9A9A) muscular mannequin, smooth featureless modest mannequin pelvis with strictly zero genitalia, dark charcoal studio background #141518, matte black rubber floor mat, soft even top light, no glow, no bloom. Only the listed muscles are coloured: primary muscles matte crimson red #D32F2F, secondary muscles matte amber orange #F57C00, every other muscle stays grey. No text, no labels, no numbers, no arrows, no watermark.
Exercise: Barbell Bent-over Row. Equipment: one Olympic barbell with two black plates.
Camera: pure side view from the left (90 degrees), camera at hip height, full body visible. The mannequin fills about 80% of the panel height.
Fixed in every panel: feet hip width, same spot in every phase; torso hinged and fixed at 35 to 45 degrees in every phase; knees slightly bent and fixed.
Primary muscles (crimson red): latissimus dorsi, rhomboid major, trapezius (middle and lower trapezius only).
Secondary muscles (amber orange): biceps brachii, brachialis, erector spinae.
Where a muscle names a head, only that head is coloured; the parts not named stay grey.
Panel 1 (stretch), top-left: bottom position: arms fully straight, barbell hanging below the knees.
Panel 2 (mid), top-right: halfway: barbell pulled to just above the knees, elbows bent halfway.
Panel 3 (contract), bottom-left: top position: barbell touching the lower abdomen, elbows behind the torso, shoulder blades squeezed.
```

### cableFly

```text
Create ONE image: a horizontal sheet of 2 equal panels side by side, each panel 4:3, separated by a thin solid black vertical gap.
Every panel shows the SAME mannequin, the SAME equipment and the SAME locked camera (identical position, angle, focal length, framing and mannequin size). Only the moving limbs change between panels.
Style lock (identical in every panel): photorealistic 3D anatomical render of a smooth matte neutral grey (#9A9A9A) muscular mannequin, smooth featureless modest mannequin pelvis with strictly zero genitalia, dark charcoal studio background #141518, matte black rubber floor mat, soft even top light, no glow, no bloom. Only the listed muscles are coloured: primary muscles matte crimson red #D32F2F, secondary muscles matte amber orange #F57C00, every other muscle stays grey. No text, no labels, no numbers, no arrows, no watermark.
Exercise: Cable Chest Fly. Equipment: one dual cable crossover machine with single handles.
Camera: front view rotated 30 degrees to the left, whole body and both cable towers visible. The mannequin fills about 80% of the panel height.
Fixed in every panel: staggered stance, same foot spots in every phase; elbows slightly bent and fixed at 15 to 20 degrees.
Primary muscles (crimson red): pectoralis major.
Secondary muscles (amber orange): deltoid (anterior deltoid (front head) only).
Where a muscle names a head, only that head is coloured; the parts not named stay grey.
Panel 1 (stretch), first from left: open position: arms opened wide to the sides level with the chest, hands in line with the torso, not behind the shoulders.
Panel 2 (contract), second from left: closed position: hands brought together in front of the mid-chest.
```

### facePull

```text
Create ONE image: a horizontal sheet of 2 equal panels side by side, each panel 4:3, separated by a thin solid black vertical gap.
Every panel shows the SAME mannequin, the SAME equipment and the SAME locked camera (identical position, angle, focal length, framing and mannequin size). Only the moving limbs change between panels.
Style lock (identical in every panel): photorealistic 3D anatomical render of a smooth matte neutral grey (#9A9A9A) muscular mannequin, smooth featureless modest mannequin pelvis with strictly zero genitalia, dark charcoal studio background #141518, matte black rubber floor mat, soft even top light, no glow, no bloom. Only the listed muscles are coloured: primary muscles matte crimson red #D32F2F, secondary muscles matte amber orange #F57C00, every other muscle stays grey. No text, no labels, no numbers, no arrows, no watermark.
Exercise: Face Pull. Equipment: one cable tower with a rope attachment at face height.
Camera: three-quarter rear view from behind-left at 45 degrees, whole body and cable tower visible. The mannequin fills about 80% of the panel height.
Fixed in every panel: standing tall, same foot spots in every phase; elbows at or above shoulder height.
Primary muscles (crimson red): deltoid (posterior deltoid (rear head) only), rhomboid major, trapezius (middle and lower trapezius only).
Secondary muscles (amber orange): biceps brachii.
Where a muscle names a head, only that head is coloured; the parts not named stay grey.
Panel 1 (stretch), first from left: start position: arms straight forward toward the pulley at face height.
Panel 2 (contract), second from left: end position: rope pulled apart, hands beside the ears, elbows high at shoulder height, shoulders externally rotated.
```

### overheadTriceps

```text
Create ONE image: a horizontal sheet of 2 equal panels side by side, each panel 4:3, separated by a thin solid black vertical gap.
Every panel shows the SAME mannequin, the SAME equipment and the SAME locked camera (identical position, angle, focal length, framing and mannequin size). Only the moving limbs change between panels.
Style lock (identical in every panel): photorealistic 3D anatomical render of a smooth matte neutral grey (#9A9A9A) muscular mannequin, smooth featureless modest mannequin pelvis with strictly zero genitalia, dark charcoal studio background #141518, matte black rubber floor mat, soft even top light, no glow, no bloom. Only the listed muscles are coloured: primary muscles matte crimson red #D32F2F, secondary muscles matte amber orange #F57C00, every other muscle stays grey. No text, no labels, no numbers, no arrows, no watermark.
Exercise: Cable Overhead Triceps Extension. Equipment: one low cable tower with a rope attachment, lifter facing away from the machine.
Camera: pure side view from the left (90 degrees), whole body and cable tower visible. The mannequin fills about 80% of the panel height.
Fixed in every panel: staggered stance, same foot spots in every phase; upper arms locked overhead beside the head in every phase.
Primary muscles (crimson red): triceps brachii.
Panel 1 (stretch), first from left: start position: elbows deeply bent behind the head, hands behind the neck, long head of the triceps stretched.
Panel 2 (contract), second from left: end position: elbows fully straight, rope extended forward and up above the head.
```

