# Bộ prompt Gemini Veo (Video động) chuẩn cấu trúc `Leg Extension` cho 26 bài còn lại

Cấu trúc chuẩn đã kiểm chứng thành công trên `Leg Extension` (`legExtension.webp`, 713 KB): khóa camera tripod cố định, khung thiết bị cứng không méo, cơ chính sáng đỏ đậm hơn ở đỉnh co cơ, nhịp 2 giây – giữ 0,5 giây – 2 giây, không tiếng, không chữ/watermark.

## Cách dùng nhanh trên Gemini Pro (Video)
1. Bấm `+` → gắn ảnh PNG tham chiếu ghi ở từng bài (thư mục `mobile/fit_gym_mobile/assets/exercise_visuals/`).
2. Giữ tỷ lệ **`Ngang`**, dán nguyên khung prompt tiếng Anh của bài đó → gửi.
3. Tải file `.mp4` về `tools/visuals/raw/<motion>.mp4` rồi chạy lệnh nén sang WebP (tự cắt 16:9 → 4:3 bỏ dấu ngôi sao góc phải):
```powershell
python tools/visuals/convert_to_webp.py tools/visuals/raw/<motion>.mp4 mobile/fit_gym_mobile/assets/exercise_motions/<motion>.webp --width 640 --fps 18 --quality 78 --max-seconds 4.2
```

---

## Nhóm 1: 21 bài đã có sẵn ảnh PNG (làm video ngay được)

### 1. Squat (`squat.webp`)
- Ảnh đính kèm (`+`): `squat_stretch.png`
```text
Static locked tripod camera, zero pan, zero zoom, exact camera angle matching the reference image. Dark charcoal studio background (#141518), skinless matte cool-grey 3D anatomical male mannequin standing upright on a dark rubber gym mat with a matte black olympic barbell resting across the upper back.
Smooth controlled exercise repetition: from standing upright, hips hinge back and knees bend smoothly lowering into a deep parallel squat with flat neutral spine and feet planted flat on the floor, pause 0.5 seconds at the bottom, then drive smoothly straight back up to standing lockout. The barbell travels in a strictly vertical path over midfoot.
Muscle highlight transition: primary muscles (quadriceps and gluteus maximus) glow brighter vivid crimson-red at peak contraction and dim slightly at the stretched position; secondary muscles (hamstrings and core/erector spinae) glow warm amber-orange; all other muscles remain matte cool-grey. Non-moving body parts and gym equipment frame stay completely rigid and still without morphing. Slow steady tempo (2 seconds concentric, 0.5 seconds hold, 2 seconds eccentric), seamless loop. Silent, no text, no labels, no arrows, no watermarks.
```

### 2. Lunge (`lunge.webp`)
- Ảnh đính kèm (`+`): `lunge_stretch.png`
```text
Static locked tripod camera, zero pan, zero zoom, exact camera angle matching the reference image. Dark charcoal studio background (#141518), skinless matte cool-grey 3D anatomical male mannequin standing upright on a dark rubber gym mat in a split lunge stance.
Smooth controlled exercise repetition: smoothly lower hips straight down until both front and back knees bend to 90 degrees with torso completely upright, pause 0.5 seconds at bottom, then drive through the front heel smoothly back up to standing split stance.
Muscle highlight transition: primary muscles (quadriceps and gluteus maximus) glow brighter vivid crimson-red at peak contraction and dim slightly at the stretched position; secondary muscles (hamstrings and core) glow warm amber-orange; all other muscles remain matte cool-grey. Non-moving body parts and gym equipment frame stay completely rigid and still without morphing. Slow steady tempo (2 seconds concentric, 0.5 seconds hold, 2 seconds eccentric), seamless loop. Silent, no text, no labels, no arrows, no watermarks.
```

### 3. Push-up (`pushUp.webp`)
- Ảnh đính kèm (`+`): `pushUp_stretch.png`
```text
Static locked tripod camera, zero pan, zero zoom, exact camera angle matching the reference image. Dark charcoal studio background (#141518), skinless matte cool-grey 3D anatomical male mannequin in a high plank push-up position on a dark rubber gym mat with hands slightly wider than shoulders and body in a rigid straight line.
Smooth controlled exercise repetition: from arms extended straight, smoothly bend elbows at 45 degrees from torso lowering chest just above the mat while keeping hips and spine completely straight, pause 0.5 seconds at bottom, then press smoothly back up to full lockout.
Muscle highlight transition: primary muscles (pectoralis major and triceps brachii) glow brighter vivid crimson-red at peak contraction and dim slightly at the stretched position; secondary muscles (anterior deltoids and rectus abdominis) glow warm amber-orange; all other muscles remain matte cool-grey. Non-moving body parts and gym equipment frame stay completely rigid and still without morphing. Slow steady tempo (2 seconds concentric, 0.5 seconds hold, 2 seconds eccentric), seamless loop. Silent, no text, no labels, no arrows, no watermarks.
```

### 4. Dumbbell Bench Press (`benchPress.webp`)
- Ảnh đính kèm (`+`): `benchPress_contract.png`
```text
Static locked tripod camera, zero pan, zero zoom, exact camera angle matching the reference image. Dark charcoal studio background (#141518), skinless matte cool-grey 3D anatomical male mannequin lying flat on a matte black gym bench with feet flat on the floor, holding two matte black hex dumbbells.
Smooth controlled exercise repetition: from dumbbells lowered beside mid-chest with elbows at 45 degrees, smoothly press both dumbbells upward to lockout above chest, pause 0.5 seconds at top, then lower smoothly back down. Bench and torso remain completely still.
Muscle highlight transition: primary muscles (pectoralis major across the chest) glow brighter vivid crimson-red at peak contraction and dim slightly at the stretched position; secondary muscles (anterior deltoids and triceps brachii) glow warm amber-orange; all other muscles remain matte cool-grey. Non-moving body parts and gym equipment frame stay completely rigid and still without morphing. Slow steady tempo (2 seconds concentric, 0.5 seconds hold, 2 seconds eccentric), seamless loop. Silent, no text, no labels, no arrows, no watermarks.
```

### 5. One-arm Dumbbell Row (`row.webp`)
- Ảnh đính kèm (`+`): `row_contract.png`
```text
Static locked tripod camera, zero pan, zero zoom, exact camera angle matching the reference image. Dark charcoal studio background (#141518), skinless matte cool-grey 3D anatomical male mannequin with one knee and same-side hand braced flat on a matte black gym bench, opposite foot planted on the floor, working arm holding a matte black hex dumbbell.
Smooth controlled exercise repetition: from working arm hanging straight down, smoothly row the dumbbell up toward the hip keeping elbow tucked close to torso and back flat, pause 0.5 seconds at peak contraction, then lower smoothly back down. Supporting arm, torso, legs, and bench stay completely still.
Muscle highlight transition: primary muscles (latissimus dorsi, rhomboids, and middle trapezius on the working side) glow brighter vivid crimson-red at peak contraction and dim slightly at the stretched position; secondary muscles (biceps brachii and brachialis) glow warm amber-orange; all other muscles remain matte cool-grey. Non-moving body parts and gym equipment frame stay completely rigid and still without morphing. Slow steady tempo (2 seconds concentric, 0.5 seconds hold, 2 seconds eccentric), seamless loop. Silent, no text, no labels, no arrows, no watermarks.
```

### 6. Pull-up (`pullUp.webp`)
- Ảnh đính kèm (`+`): `pullUp_contract.png`
```text
Static locked tripod camera, zero pan, zero zoom, exact camera angle matching the reference image. Dark charcoal studio background (#141518), skinless matte cool-grey 3D anatomical male mannequin hanging from a matte black overhead pull-up bar with overhand grip slightly wider than shoulders.
Smooth controlled exercise repetition: from a dead hang with arms fully extended, smoothly pull the body straight upward driving elbows down until chin clears the bar, pause 0.5 seconds at the top, then lower smoothly back down to full arm extension. The pull-up bar frame remains completely rigid and still.
Muscle highlight transition: primary muscles (latissimus dorsi across the back) glow brighter vivid crimson-red at peak contraction and dim slightly at the stretched position; secondary muscles (biceps brachii, rhomboids, and middle trapezius) glow warm amber-orange; all other muscles remain matte cool-grey. Non-moving body parts and gym equipment frame stay completely rigid and still without morphing. Slow steady tempo (2 seconds concentric, 0.5 seconds hold, 2 seconds eccentric), seamless loop. Silent, no text, no labels, no arrows, no watermarks.
```

### 7. Dumbbell Shoulder Press (`shoulderPress.webp`)
- Ảnh đính kèm (`+`): `shoulderPress_contract.png`
```text
Static locked tripod camera, zero pan, zero zoom, exact camera angle matching the reference image. Dark charcoal studio background (#141518), skinless matte cool-grey 3D anatomical male mannequin seated upright on a matte black high-back weight bench with feet planted flat, holding two matte black hex dumbbells at shoulder height.
Smooth controlled exercise repetition: from dumbbells at ear/shoulder height with elbows bent 90 degrees, smoothly press both dumbbells straight overhead to near-lockout, pause 0.5 seconds at top, then lower smoothly back to shoulder height. Back remains flat against the bench pad.
Muscle highlight transition: primary muscles (anterior and lateral deltoids and triceps brachii) glow brighter vivid crimson-red at peak contraction and dim slightly at the stretched position; all other muscles remain matte cool-grey. Non-moving body parts and gym equipment frame stay completely rigid and still without morphing. Slow steady tempo (2 seconds concentric, 0.5 seconds hold, 2 seconds eccentric), seamless loop. Silent, no text, no labels, no arrows, no watermarks.
```

### 8. Romanian Deadlift (`romanianDeadlift.webp`)
- Ảnh đính kèm (`+`): `romanianDeadlift_stretch.png`
```text
Static locked tripod camera, zero pan, zero zoom, exact camera angle matching the reference image. Dark charcoal studio background (#141518), skinless matte cool-grey 3D anatomical male mannequin standing upright on a dark rubber gym mat holding a matte black olympic barbell against the front thighs.
Smooth controlled exercise repetition: with knees slightly bent and spine completely neutral, smoothly hinge hips far backward sliding the barbell close down the thighs to mid-shin height, pause 0.5 seconds at deep hamstring stretch, then drive hips smoothly forward to upright lockout.
Muscle highlight transition: primary muscles (gluteus maximus and hamstrings) glow brighter vivid crimson-red at peak contraction and dim slightly at the stretched position; secondary muscles (erector spinae and adductor magnus) glow warm amber-orange; all other muscles remain matte cool-grey. Non-moving body parts and gym equipment frame stay completely rigid and still without morphing. Slow steady tempo (2 seconds concentric, 0.5 seconds hold, 2 seconds eccentric), seamless loop. Silent, no text, no labels, no arrows, no watermarks.
```

### 9. Plank (`plank.webp`)
- Ảnh đính kèm (`+`): `plank_contract.png`
```text
Static locked tripod camera, zero pan, zero zoom, exact camera angle matching the reference image. Dark charcoal studio background (#141518), skinless matte cool-grey 3D anatomical male mannequin holding a forearm plank on a dark rubber gym mat with elbows directly under shoulders and body forming a rigid straight line from head to heels.
Smooth controlled exercise repetition: maintain an isometric braced plank hold with subtle controlled breathing expansion of the ribcage and steady core tension while body stays completely aligned without hip sag or pike.
Muscle highlight transition: primary muscles (rectus abdominis, transversus abdominis, and erector spinae) glow brighter vivid crimson-red at peak contraction and dim slightly at the stretched position; all other muscles remain matte cool-grey. Non-moving body parts and gym equipment frame stay completely rigid and still without morphing. Slow steady tempo (2 seconds concentric, 0.5 seconds hold, 2 seconds eccentric), seamless loop. Silent, no text, no labels, no arrows, no watermarks.
```

### 10. Dumbbell Biceps Curl (`bicepsCurl.webp`)
- Ảnh đính kèm (`+`): `bicepsCurl_contract.png`
```text
Static locked tripod camera, zero pan, zero zoom, exact camera angle matching the reference image. Dark charcoal studio background (#141518), skinless matte cool-grey 3D anatomical male mannequin standing upright on a dark rubber gym mat with elbows tucked at sides, holding two matte black hex dumbbells with supinated palms facing forward.
Smooth controlled exercise repetition: from arms extended straight down at sides, smoothly curl both dumbbells upward toward shoulders keeping upper arms completely fixed and vertical, pause 0.5 seconds at peak contraction, then lower smoothly back to full extension. Torso and shoulders stay completely still.
Muscle highlight transition: primary muscles (biceps brachii on the front of both upper arms) glow brighter vivid crimson-red at peak contraction and dim slightly at the stretched position; secondary muscles (brachialis and forearm flexors) glow warm amber-orange; all other muscles remain matte cool-grey. Non-moving body parts and gym equipment frame stay completely rigid and still without morphing. Slow steady tempo (2 seconds concentric, 0.5 seconds hold, 2 seconds eccentric), seamless loop. Silent, no text, no labels, no arrows, no watermarks.
```

### 11. Barbell Bench Press (`barbellBenchPress.webp`)
- Ảnh đính kèm (`+`): `barbellBenchPress_stretch.png` (mở **Cuộc trò chuyện mới** để không bị lem cơ từ bài trước)
```text
Static locked tripod camera, zero pan, zero zoom, exact camera angle matching the reference image. Dark charcoal studio background (#141518), skinless matte cool-grey 3D anatomical male mannequin lying completely horizontal and flat on a matte black flat barbell bench press rack, head, upper back, and glutes pressed flat against the horizontal bench pad at all times, feet planted flat on the floor, gripping a matte black olympic barbell.
Smooth controlled exercise repetition: from the barbell resting just above mid-chest with elbows at 45 degrees, press the barbell smoothly straight upward to arm lockout directly over the chest, pause 0.5 seconds at the top, then lower the barbell smoothly straight back down to mid-chest. The torso stays 100% horizontal and flat on the bench (never sitting up or leaning back into an incline), and the bench and rack stay completely rigid and still.
Muscle highlight transition: primary muscles (pectoralis major across the chest) glow brighter vivid crimson-red during the press; secondary muscles (anterior deltoids and triceps brachii) glow warm amber-orange; legs, quadriceps, and all other muscles remain strictly matte cool-grey. Slow steady tempo (2 seconds up, 0.5 seconds hold, 2 seconds down), seamless loop. Silent, no text, no labels, no arrows, no watermarks.
```

### 12. Incline Dumbbell Press (`inclinePress.webp`)
- Ảnh đính kèm (`+`): `inclinePress_contract.png`
```text
Static locked tripod camera, zero pan, zero zoom, exact camera angle matching the reference image. Dark charcoal studio background (#141518), skinless matte cool-grey 3D anatomical male mannequin lying back on a matte black 35-degree incline gym bench with feet flat on the floor, holding two matte black hex dumbbells above the upper chest.
Smooth controlled exercise repetition: from dumbbells lowered beside upper chest with elbows at 45 degrees, smoothly press both dumbbells upward to near-lockout above the upper chest, pause 0.5 seconds at top, then lower smoothly back down. Bench and torso stay completely rigid.
Muscle highlight transition: primary muscles (upper pectoralis major and anterior deltoids) glow brighter vivid crimson-red at peak contraction and dim slightly at the stretched position; secondary muscles (triceps brachii) glow warm amber-orange; all other muscles remain matte cool-grey. Non-moving body parts and gym equipment frame stay completely rigid and still without morphing. Slow steady tempo (2 seconds concentric, 0.5 seconds hold, 2 seconds eccentric), seamless loop. Silent, no text, no labels, no arrows, no watermarks.
```

### 13. Lat Pulldown (`latPulldown.webp`)
- Ảnh đính kèm (`+`): `latPulldown_contract.png`
```text
Static locked tripod camera, zero pan, zero zoom, exact camera angle matching the reference image. Dark charcoal studio background (#141518), skinless matte cool-grey 3D anatomical male mannequin seated upright on a matte black lat pulldown cable machine with thighs locked under the roller pad, gripping the wide curved lat bar overhead.
Smooth controlled exercise repetition: from arms fully extended overhead, smoothly pull the curved lat bar down to the upper chest driving elbows down and back, pause 0.5 seconds at peak contraction, then control the bar smoothly back up to full overhead extension. The overhead cable stays taut and the rear weight stack rises and lowers cleanly in sync.
Muscle highlight transition: primary muscles (latissimus dorsi on both sides of the back) glow brighter vivid crimson-red at peak contraction and dim slightly at the stretched position; secondary muscles (biceps brachii, rhomboids, and middle trapezius) glow warm amber-orange; all other muscles remain matte cool-grey. Non-moving body parts and gym equipment frame stay completely rigid and still without morphing. Slow steady tempo (2 seconds concentric, 0.5 seconds hold, 2 seconds eccentric), seamless loop. Silent, no text, no labels, no arrows, no watermarks.
```

### 14. Seated Cable Row (`seatedRow.webp`)
- Ảnh đính kèm (`+`): `seatedRow_contract.png`
```text
Static locked tripod camera, zero pan, zero zoom, exact camera angle matching the reference image. Dark charcoal studio background (#141518), skinless matte cool-grey 3D anatomical male mannequin seated upright on a matte black seated cable row machine with feet braced on the footplates, holding the V-grip cable handle.
Smooth controlled exercise repetition: from arms extended forward with slight scapular stretch, smoothly pull the V-grip handle straight into the lower ribcage while retracting shoulder blades and keeping torso upright, pause 0.5 seconds at peak contraction, then extend arms smoothly back forward. The horizontal cable stays taut and the weight stack moves in sync.
Muscle highlight transition: primary muscles (latissimus dorsi, rhomboids, and middle trapezius) glow brighter vivid crimson-red at peak contraction and dim slightly at the stretched position; secondary muscles (biceps brachii and rear deltoids) glow warm amber-orange; all other muscles remain matte cool-grey. Non-moving body parts and gym equipment frame stay completely rigid and still without morphing. Slow steady tempo (2 seconds concentric, 0.5 seconds hold, 2 seconds eccentric), seamless loop. Silent, no text, no labels, no arrows, no watermarks.
```

### 15. Leg Press (`legPress.webp`)
- Ảnh đính kèm (`+`): `legPress_contract.png`
```text
Static locked tripod camera, zero pan, zero zoom, exact camera angle matching the reference image. Dark charcoal studio background (#141518), skinless matte cool-grey 3D anatomical male mannequin seated back on a matte black 45-degree sled leg press machine with feet flat on the sled platform and hands gripping the side handles.
Smooth controlled exercise repetition: from legs near-straight (soft knee lockout), smoothly lower the weighted sled platform until knees reach 90 degrees with lower back pressed flat against the pad, pause 0.5 seconds at the bottom, then press the sled smoothly back up along the steel guide rails.
Muscle highlight transition: primary muscles (quadriceps and gluteus maximus) glow brighter vivid crimson-red at peak contraction and dim slightly at the stretched position; secondary muscles (hamstrings) glow warm amber-orange; all other muscles remain matte cool-grey. Non-moving body parts and gym equipment frame stay completely rigid and still without morphing. Slow steady tempo (2 seconds concentric, 0.5 seconds hold, 2 seconds eccentric), seamless loop. Silent, no text, no labels, no arrows, no watermarks.
```

### 16. Barbell Hip Thrust (`hipThrust.webp`)
- Ảnh đính kèm (`+`): `hipThrust_contract.png`
```text
Static locked tripod camera, zero pan, zero zoom, exact camera angle matching the reference image. Dark charcoal studio background (#141518), skinless matte cool-grey 3D anatomical male mannequin with upper back resting perpendicular across a matte black flat gym bench, feet flat on the floor, and a padded matte black olympic barbell resting across the hip crease.
Smooth controlled exercise repetition: from hips lowered toward the floor, smoothly drive hips upward squeezing glutes until torso and thighs form a flat horizontal tabletop bridge with vertical shins, pause 0.5 seconds at top lockout, then lower hips smoothly back down. Bench stays completely rigid.
Muscle highlight transition: primary muscles (gluteus maximus) glow brighter vivid crimson-red at peak contraction and dim slightly at the stretched position; secondary muscles (hamstrings and gluteus medius) glow warm amber-orange; all other muscles remain matte cool-grey. Non-moving body parts and gym equipment frame stay completely rigid and still without morphing. Slow steady tempo (2 seconds concentric, 0.5 seconds hold, 2 seconds eccentric), seamless loop. Silent, no text, no labels, no arrows, no watermarks.
```

### 17. Lying Leg Curl (`lyingLegCurl.webp`)
- Ảnh đính kèm (`+`): `lyingLegCurl_contract.png`
```text
Static locked tripod camera, zero pan, zero zoom, exact camera angle matching the reference image. Dark charcoal studio background (#141518), skinless matte cool-grey 3D anatomical male mannequin lying face down (prone) on a matte black lying leg curl machine with hands gripping the front handles and the padded ankle roller behind both ankles.
Smooth controlled exercise repetition: from legs extended straight under the ankle roller, smoothly curl both heels upward toward the glutes pivoting the roller arm around the knee axis, pause 0.5 seconds at peak contraction, then lower smoothly back to straight legs. Hips stay pressed down on the bench and rear weight stack moves in sync.
Muscle highlight transition: primary muscles (hamstrings on the back of both thighs) glow brighter vivid crimson-red at peak contraction and dim slightly at the stretched position; secondary muscles (gastrocnemius calves) glow warm amber-orange; all other muscles remain matte cool-grey. Non-moving body parts and gym equipment frame stay completely rigid and still without morphing. Slow steady tempo (2 seconds concentric, 0.5 seconds hold, 2 seconds eccentric), seamless loop. Silent, no text, no labels, no arrows, no watermarks.
```

### 18. Standing Calf Raise (`calfRaise.webp`)
- Ảnh đính kèm (`+`): `calfRaise_contract.png`
```text
Static locked tripod camera, zero pan, zero zoom, exact camera angle matching the reference image. Dark charcoal studio background (#141518), skinless matte cool-grey 3D anatomical male mannequin standing upright on the foot block of a matte black standing calf raise machine with shoulder pads resting on shoulders.
Smooth controlled exercise repetition: from heels dropped low below the block edge stretching calves, smoothly press up through balls of both feet rising high onto tiptoes, pause 0.5 seconds at peak contraction, then lower heels smoothly back down. Machine frame and upper body move strictly vertically.
Muscle highlight transition: primary muscles (gastrocnemius and soleus calves) glow brighter vivid crimson-red at peak contraction and dim slightly at the stretched position; all other muscles remain matte cool-grey. Non-moving body parts and gym equipment frame stay completely rigid and still without morphing. Slow steady tempo (2 seconds concentric, 0.5 seconds hold, 2 seconds eccentric), seamless loop. Silent, no text, no labels, no arrows, no watermarks.
```

### 19. Dumbbell Lateral Raise (`lateralRaise.webp`)
- Ảnh đính kèm (`+`): `lateralRaise_contract.png`
```text
Static locked tripod camera, zero pan, zero zoom, exact camera angle matching the reference image. Dark charcoal studio background (#141518), skinless matte cool-grey 3D anatomical male mannequin standing upright on a dark rubber gym mat holding two matte black hex dumbbells at sides.
Smooth controlled exercise repetition: with slight fixed bend in elbows, smoothly raise both arms out to the sides up to shoulder height forming a T-shape, pause 0.5 seconds at top, then lower dumbbells smoothly back down to sides. Torso stays completely still without swinging.
Muscle highlight transition: primary muscles (lateral and anterior deltoids) glow brighter vivid crimson-red at peak contraction and dim slightly at the stretched position; secondary muscles (upper trapezius) glow warm amber-orange; all other muscles remain matte cool-grey. Non-moving body parts and gym equipment frame stay completely rigid and still without morphing. Slow steady tempo (2 seconds concentric, 0.5 seconds hold, 2 seconds eccentric), seamless loop. Silent, no text, no labels, no arrows, no watermarks.
```

### 20. Cable Triceps Pushdown (`tricepsPushdown.webp`)
- Ảnh đính kèm (`+`): `tricepsPushdown_contract.png`
```text
Static locked tripod camera, zero pan, zero zoom, exact camera angle matching the reference image. Dark charcoal studio background (#141518), skinless matte cool-grey 3D anatomical male mannequin standing upright facing a matte black cable tower with elbows pinned tightly to sides, gripping a black rope attachment at chest height.
Smooth controlled exercise repetition: from elbows bent at 90 degrees, smoothly press the rope downward and slightly apart until arms reach full straight lockout, pause 0.5 seconds at peak contraction, then control the rope smoothly back up to 90 degrees. Upper arms stay completely locked at sides while the cable and weight stack move in sync.
Muscle highlight transition: primary muscles (triceps brachii on the back of both upper arms) glow brighter vivid crimson-red at peak contraction and dim slightly at the stretched position; all other muscles remain matte cool-grey. Non-moving body parts and gym equipment frame stay completely rigid and still without morphing. Slow steady tempo (2 seconds concentric, 0.5 seconds hold, 2 seconds eccentric), seamless loop. Silent, no text, no labels, no arrows, no watermarks.
```

### 21. Hammer Curl (`hammerCurl.webp`)
- Ảnh đính kèm (`+`): `hammerCurl_contract.png`
```text
Static locked tripod camera, zero pan, zero zoom, exact camera angle matching the reference image. Dark charcoal studio background (#141518), skinless matte cool-grey 3D anatomical male mannequin standing upright on a dark rubber gym mat with elbows pinned at sides holding two matte black hex dumbbells in a strict neutral hammer grip (thumbs pointing up).
Smooth controlled exercise repetition: from arms extended at sides, smoothly curl both dumbbells up toward shoulders maintaining neutral hammer grip and stationary upper arms, pause 0.5 seconds at peak contraction, then lower smoothly back down.
Muscle highlight transition: primary muscles (brachialis, brachioradialis, and biceps brachii) glow brighter vivid crimson-red at peak contraction and dim slightly at the stretched position; all other muscles remain matte cool-grey. Non-moving body parts and gym equipment frame stay completely rigid and still without morphing. Slow steady tempo (2 seconds concentric, 0.5 seconds hold, 2 seconds eccentric), seamless loop. Silent, no text, no labels, no arrows, no watermarks.
```

---

## Nhóm 2: 5 bài mới thêm ở Phương án 1 (đính kèm ảnh PNG sau khi tạo từ `GEMINI_VISUALS_GUIDE.md`)

### 22. Conventional Deadlift (`deadlift.webp`)
- Ảnh đính kèm (`+`): `deadlift_stretch.png (cần tạo ảnh PNG trước)`
```text
Static locked tripod camera, zero pan, zero zoom, exact camera angle matching the reference image. Dark charcoal studio background (#141518), skinless matte cool-grey 3D anatomical male mannequin standing on a dark rubber gym mat with a matte black olympic barbell over midfoot, hinged into deadlift setup with flat neutral spine.
Smooth controlled exercise repetition: drive feet into floor and extend hips and knees smoothly pulling the barbell straight up close along shins and thighs to upright standing lockout, pause 0.5 seconds at top, then hinge hips back and lower barbell smoothly back to the floor.
Muscle highlight transition: primary muscles (gluteus maximus, hamstrings, and erector spinae) glow brighter vivid crimson-red at peak contraction and dim slightly at the stretched position; secondary muscles (quadriceps and trapezius) glow warm amber-orange; all other muscles remain matte cool-grey. Non-moving body parts and gym equipment frame stay completely rigid and still without morphing. Slow steady tempo (2 seconds concentric, 0.5 seconds hold, 2 seconds eccentric), seamless loop. Silent, no text, no labels, no arrows, no watermarks.
```

### 23. Barbell Row (`barbellRow.webp`)
- Ảnh đính kèm (`+`): `barbellRow_stretch.png (cần tạo ảnh PNG trước)`
```text
Static locked tripod camera, zero pan, zero zoom, exact camera angle matching the reference image. Dark charcoal studio background (#141518), skinless matte cool-grey 3D anatomical male mannequin hinged forward at 45 degrees with flat neutral spine and slightly bent knees, holding a matte black olympic barbell with arms hanging straight down.
Smooth controlled exercise repetition: keeping torso angle completely locked and still, smoothly row the barbell straight up into the lower abdomen driving elbows back and squeezing shoulder blades, pause 0.5 seconds at top, then lower smoothly back to full arm extension.
Muscle highlight transition: primary muscles (latissimus dorsi, rhomboids, and middle trapezius) glow brighter vivid crimson-red at peak contraction and dim slightly at the stretched position; secondary muscles (biceps brachii and erector spinae) glow warm amber-orange; all other muscles remain matte cool-grey. Non-moving body parts and gym equipment frame stay completely rigid and still without morphing. Slow steady tempo (2 seconds concentric, 0.5 seconds hold, 2 seconds eccentric), seamless loop. Silent, no text, no labels, no arrows, no watermarks.
```

### 24. Cable Chest Fly (`cableFly.webp`)
- Ảnh đính kèm (`+`): `cableFly_stretch.png (cần tạo ảnh PNG trước)`
```text
Static locked tripod camera, zero pan, zero zoom, exact camera angle matching the reference image. Dark charcoal studio background (#141518), skinless matte cool-grey 3D anatomical male mannequin standing in a staggered stance centered between matte black dual cable towers gripping both cable handles with arms open wide at shoulder height.
Smooth controlled exercise repetition: keeping a fixed slight bend in elbows, smoothly sweep both arms together in a wide arc in front of mid-chest until hands nearly meet, pause 0.5 seconds squeezing pecs, then open arms smoothly back to shoulder line. Cables stay taut and both weight stacks move in sync.
Muscle highlight transition: primary muscles (pectoralis major across the chest) glow brighter vivid crimson-red at peak contraction and dim slightly at the stretched position; secondary muscles (anterior deltoids) glow warm amber-orange; all other muscles remain matte cool-grey. Non-moving body parts and gym equipment frame stay completely rigid and still without morphing. Slow steady tempo (2 seconds concentric, 0.5 seconds hold, 2 seconds eccentric), seamless loop. Silent, no text, no labels, no arrows, no watermarks.
```

### 25. Face Pull (`facePull.webp`)
- Ảnh đính kèm (`+`): `facePull_stretch.png (cần tạo ảnh PNG trước)`
```text
Static locked tripod camera, zero pan, zero zoom, exact camera angle matching the reference image. Dark charcoal studio background (#141518), skinless matte cool-grey 3D anatomical male mannequin standing upright facing a matte black cable tower with pulley at face height, holding a black rope attachment with arms extended forward.
Smooth controlled exercise repetition: smoothly pull the rope straight toward the face while pulling the two rope ends apart beside both ears, raising elbows to shoulder height and externally rotating shoulders, pause 0.5 seconds at peak contraction, then extend arms smoothly back forward.
Muscle highlight transition: primary muscles (posterior deltoids, rhomboids, and middle trapezius) glow brighter vivid crimson-red at peak contraction and dim slightly at the stretched position; secondary muscles (biceps brachii) glow warm amber-orange; all other muscles remain matte cool-grey. Non-moving body parts and gym equipment frame stay completely rigid and still without morphing. Slow steady tempo (2 seconds concentric, 0.5 seconds hold, 2 seconds eccentric), seamless loop. Silent, no text, no labels, no arrows, no watermarks.
```

### 26. Cable Overhead Triceps Extension (`overheadTriceps.webp`)
- Ảnh đính kèm (`+`): `overheadTriceps_stretch.png (cần tạo ảnh PNG trước)`
```text
Static locked tripod camera, zero pan, zero zoom, exact camera angle matching the reference image. Dark charcoal studio background (#141518), skinless matte cool-grey 3D anatomical male mannequin standing in a staggered stance facing away from a matte black low cable pulley, gripping a black rope attachment behind the head with elbows pointed forward.
Smooth controlled exercise repetition: keeping upper arms fixed beside the head, smoothly extend both forearms overhead and slightly forward pushing the rope to near-lockout, pause 0.5 seconds at peak contraction, then bend elbows smoothly letting the rope lower deep behind the head. Cable stays taut.
Muscle highlight transition: primary muscles (triceps brachii (especially long head)) glow brighter vivid crimson-red at peak contraction and dim slightly at the stretched position; all other muscles remain matte cool-grey. Non-moving body parts and gym equipment frame stay completely rigid and still without morphing. Slow steady tempo (2 seconds concentric, 0.5 seconds hold, 2 seconds eccentric), seamless loop. Silent, no text, no labels, no arrows, no watermarks.
```
