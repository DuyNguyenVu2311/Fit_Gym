# Hướng dẫn tạo ảnh 3 pha (Compound) & 2 pha (Isolation) khóa khung hình

Hiện trạng `mobile/fit_gym_mobile/assets/exercise_visuals/`: đã có **32 PNG** phủ đủ **27/27 bài** (5 bài đã đủ 2 pha là `legExtension`, `deadlift`, `barbellRow`, `cableFly`, `squat`).
Mục tiêu mới (thay thế hoàn toàn clip WebP/3D riêng): **63 PNG = 10 bài Compound × 3 pha (`_stretch`, `_mid`, `_contract`) + 16 bài Isolation × 2 pha + 1 bài Plank giữ tĩnh (`_contract`)**. Cần tạo thêm **10 ảnh `_mid.png`** + **22 ảnh pha 2 còn thiếu** = **31 PNG** (hoặc **32 PNG** nếu tạo `squat_mid.png` mới).

## 1. Quy trình Image-to-Image khóa cố định khung hình (bắt buộc)
Để 2–3 ảnh của cùng 1 bài không bị xê lệch khung, kích thước người hay vị trí thảm/bàn chân:
1. Mở cuộc trò chuyện mới trên Gemini (Nano Banana), chọn tỷ lệ **`4:3`**.
2. **Đính kèm (`+`) ảnh PNG gốc hiện có** của chính bài đó trong `mobile/fit_gym_mobile/assets/exercise_visuals/` (ví dụ gắn `squat_stretch.png` khi tạo `squat_mid.png` hoặc `squat_contract.png`).
3. Dán prompt khóa khung bên dưới (giữ nguyên camera, nền `#141518`, thảm, vị trí bàn chân, tỷ lệ cơ thể và `smooth featureless modest mannequin pelvis, zero genitalia`).
4. Sau khi tải về và chuẩn hóa `960×720` PNG, chạy script căn trục tự động để khóa chặt mép thảm và bàn chân trùng khít với ảnh gốc:
   ```powershell
   .venv-ai-eval\Scripts\python.exe tools/visuals/align_phases.py --all mobile/fit_gym_mobile/assets/exercise_visuals
   ```

## 2. Danh sách 10 ảnh pha giữa (`_mid.png`) cho 10 bài Compound trọng tâm

Khung prompt chung cho pha giữa (chỉ cần thay `[TEN_BAI]`, `[TU_THE_GIUA]`, `[CO_CHINH]`, `[CO_PHU]`):
```text
Edit ONLY the mannequin pose in the attached reference image to show [TEN_BAI] at the exact 50% mid-range transition ([TU_THE_GIUA]). Keep the EXACT same camera angle, focal length, framing, mannequin body scale, foot/bench anchor position on the matte dark rubber mat, dark charcoal studio background (#141518), lighting, and gym equipment position without shifting pixels. Keep smooth featureless modest mannequin pelvis with strictly zero genitalia. Crimson-red highlight on PRIMARY muscles ([CO_CHINH]), amber-orange on SECONDARY muscles ([CO_PHU]). NO text, NO labels, NO arrows, NO watermark.
```

1. `squat_mid.png` (gắn `squat_stretch.png`): 50% mid-descent/ascent (`knees flexed ~50-55 degrees, hips halfway between standing and parallel`).
2. `deadlift_mid.png` (gắn `deadlift_stretch.png`): barbell passing just above knee level, torso hinged ~25 degrees, flat neutral spine.
3. `barbellBenchPress_mid.png` (gắn `barbellBenchPress_stretch.png`): barbell halfway up above mid-chest, elbows at ~90 degrees tucked 45 degrees from torso.
4. `latPulldown_mid.png` (gắn `latPulldown_contract.png`): wide curved bar passing forehead/eye level IN FRONT OF FACE, elbows midway down.
5. `pullUp_mid.png` (gắn `pullUp_contract.png`): elbows bent ~90 degrees, top of head near bar level, body vertical.
6. `barbellRow_mid.png` (gắn `barbellRow_stretch.png`): torso fixed 45 degrees, barbell pulled halfway up toward lower abdomen.
7. `lunge_mid.png` (gắn `lunge_stretch.png`): both knees flexed ~45 degrees halfway between tall split stance and bottom lunge, feet fixed.
8. `pushUp_mid.png` (gắn `pushUp_stretch.png`): elbows flexed ~45-55 degrees halfway between floor and high plank, straight rigid torso.
9. `legPress_mid.png` (gắn `legPress_contract.png`): 45-degree sled halfway down with knees flexed ~50 degrees, pelvis flat on pad.
10. `romanianDeadlift_mid.png` (gắn `romanianDeadlift_stretch.png`): barbell sliding just above knees, torso hinged ~25-30 degrees, flat back.

## 3. Danh sách 22 ảnh pha thứ 2 còn thiếu (nên gắn ảnh pha hiện có để khóa khung)

### 4. `facePull_stretch.png`: Face Pull (Pha duỗi cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons, smooth featureless modest mannequin pelvis with zero genitalia) performing Face Pull at pha duỗi cơ: standing facing cable pulley at face height with arms extended straight forward holding rope attachment. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (deltoid, rhomboidMajor, trapezius). Warm glowing amber-orange on SECONDARY muscles (bicepsBrachii). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Máy kéo cáp, dây thừng). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO genitalia, NO sensitive anatomical details, NO watermark.
```

### 5. `overheadTriceps_stretch.png`: Cable Overhead Triceps Extension (Pha duỗi cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons, smooth featureless modest mannequin pelvis with zero genitalia) performing Cable Overhead Triceps Extension at pha duỗi cơ: facing away from low cable pulley in staggered stance, elbows bent deeply behind head holding rope attachment, triceps long head stretched. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (tricepsBrachii). No secondary orange highlight needed. All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Máy kéo cáp, dây thừng). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO genitalia, NO sensitive anatomical details, NO watermark.
```

### 12. `lunge_contract.png`: Lunge (Pha co cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons, smooth featureless modest mannequin pelvis with zero genitalia) performing Lunge at pha co cơ: standing tall return position after pushing back from forward lunge, legs engaged. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (gluteusMaximus, quadriceps, hamstrings). Warm glowing amber-orange on SECONDARY muscles (gluteusMedius, obliques, transversusAbdominis). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Không cần dụng cụ). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO genitalia, NO sensitive anatomical details, NO watermark.
```

### 13. `pushUp_contract.png`: Push-up (Pha co cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons, smooth featureless modest mannequin pelvis with zero genitalia) performing Push-up at pha co cơ: top plank lockout position of push-up with arms extended straight, hands planted on dark gym mat. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (pectoralisMajor, deltoid, tricepsBrachii). Warm glowing amber-orange on SECONDARY muscles (rectusAbdominis, gluteusMaximus, quadriceps). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Không cần dụng cụ). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO genitalia, NO sensitive anatomical details, NO watermark.
```

### 14. `benchPress_stretch.png`: Dumbbell Bench Press (Pha duỗi cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons, smooth featureless modest mannequin pelvis with zero genitalia) performing Dumbbell Bench Press at pha duỗi cơ: bottom stretched position lying on flat black bench, two hex dumbbells lowered to chest level with elbows at 45 degrees. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (pectoralisMajor, deltoid, tricepsBrachii). No secondary orange highlight needed. All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Ghế phẳng, 2 tạ đơn). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO genitalia, NO sensitive anatomical details, NO watermark.
```

### 15. `row_stretch.png`: One-arm Dumbbell Row (Pha duỗi cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons, smooth featureless modest mannequin pelvis with zero genitalia) performing One-arm Dumbbell Row at pha duỗi cơ: arm hanging straight down holding matte black hex dumbbell while opposite knee and hand brace flat on black gym bench. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (latissimusDorsi, rhomboidMajor, trapezius). Warm glowing amber-orange on SECONDARY muscles (bicepsBrachii, brachialis). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Ghế phẳng, 1 tạ đơn). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO genitalia, NO sensitive anatomical details, NO watermark.
```

### 16. `pullUp_stretch.png`: Pull-up (Pha duỗi cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons, smooth featureless modest mannequin pelvis with zero genitalia) performing Pull-up at pha duỗi cơ: dead hang stretched position holding overhead matte black pull-up bar with overhand grip, arms fully extended. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (latissimusDorsi). Warm glowing amber-orange on SECONDARY muscles (bicepsBrachii, brachialis, rhomboidMajor, trapezius). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Xà đơn). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO genitalia, NO sensitive anatomical details, NO watermark.
```

### 17. `shoulderPress_stretch.png`: Dumbbell Shoulder Press (Pha duỗi cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons, smooth featureless modest mannequin pelvis with zero genitalia) performing Dumbbell Shoulder Press at pha duỗi cơ: seated upright on black high-back bench holding two hex dumbbells at shoulder level, elbows bent 90 degrees. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (deltoid, tricepsBrachii). No secondary orange highlight needed. All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Ghế có tựa lưng, 2 tạ đơn). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO genitalia, NO sensitive anatomical details, NO watermark.
```

### 18. `romanianDeadlift_contract.png`: Romanian Deadlift (Pha co cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons, smooth featureless modest mannequin pelvis with zero genitalia) performing Romanian Deadlift at pha co cơ: standing tall top hip lockout holding olympic barbell against front thighs, glutes squeezed. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (gluteusMaximus, hamstrings). Warm glowing amber-orange on SECONDARY muscles (erectorSpinae, adductorMagnus). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Tạ đơn hoặc thanh đòn). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO genitalia, NO sensitive anatomical details, NO watermark.
```

### 19. `plank_stretch.png`: Plank (Pha duỗi cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons, smooth featureless modest mannequin pelvis with zero genitalia) performing Plank at pha duỗi cơ: three-quarter front-side forearm plank hold on dark gym mat, elbows under shoulders, body straight rigid line. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (rectusAbdominis, transversusAbdominis, erectorSpinae). No secondary orange highlight needed. All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Không cần dụng cụ). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO genitalia, NO sensitive anatomical details, NO watermark.
```

### 20. `bicepsCurl_stretch.png`: Dumbbell Biceps Curl (Pha duỗi cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons, smooth featureless modest mannequin pelvis with zero genitalia) performing Dumbbell Biceps Curl at pha duỗi cơ: standing upright holding two hex dumbbells at sides with palms facing forward, arms fully extended. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (bicepsBrachii). Warm glowing amber-orange on SECONDARY muscles (brachialis). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (2 tạ đơn). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO genitalia, NO sensitive anatomical details, NO watermark.
```

### 21. `barbellBenchPress_contract.png`: Barbell Bench Press (Pha co cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons, smooth featureless modest mannequin pelvis with zero genitalia) performing Barbell Bench Press at pha co cơ: lying on flat black bench pressing olympic barbell with black plates straight up to lockout. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (pectoralisMajor, deltoid, tricepsBrachii). No secondary orange highlight needed. All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Ghế phẳng, thanh đòn, giá đỡ). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO genitalia, NO sensitive anatomical details, NO watermark.
```

### 22. `inclinePress_stretch.png`: Incline Dumbbell Press (Pha duỗi cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons, smooth featureless modest mannequin pelvis with zero genitalia) performing Incline Dumbbell Press at pha duỗi cơ: lying on 35-degree incline black bench lowering two hex dumbbells to upper chest level. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (pectoralisMajor, deltoid). Warm glowing amber-orange on SECONDARY muscles (tricepsBrachii). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Ghế dốc 30–45°, 2 tạ đơn). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO genitalia, NO sensitive anatomical details, NO watermark.
```

### 23. `latPulldown_stretch.png`: Lat Pulldown (Pha duỗi cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons, smooth featureless modest mannequin pelvis with zero genitalia) performing Lat Pulldown at pha duỗi cơ: seated on black lat pulldown cable machine with arms extended upward holding wide curved lat bar, lats stretched. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (latissimusDorsi). Warm glowing amber-orange on SECONDARY muscles (bicepsBrachii, brachialis, rhomboidMajor, trapezius). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Máy kéo xô (cáp)). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO genitalia, NO sensitive anatomical details, NO watermark.
```

### 24. `seatedRow_stretch.png`: Seated Cable Row (Pha duỗi cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons, smooth featureless modest mannequin pelvis with zero genitalia) performing Seated Cable Row at pha duỗi cơ: seated on black cable row machine with arms extended forward holding V-grip handle, torso upright, lats stretched. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (latissimusDorsi, rhomboidMajor, trapezius). Warm glowing amber-orange on SECONDARY muscles (bicepsBrachii, brachialis). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Máy kéo cáp ngồi). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO genitalia, NO sensitive anatomical details, NO watermark.
```

### 25. `legPress_stretch.png`: Leg Press (Pha duỗi cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons, smooth featureless modest mannequin pelvis with zero genitalia) performing Leg Press at pha duỗi cơ: seated in 45-degree black sled leg press machine with knees bent deep toward chest, feet flat on platform. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (quadriceps, gluteusMaximus). Warm glowing amber-orange on SECONDARY muscles (hamstrings). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Máy đạp chân). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO genitalia, NO sensitive anatomical details, NO watermark.
```

### 26. `hipThrust_stretch.png`: Barbell Hip Thrust (Pha duỗi cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons, smooth featureless modest mannequin pelvis with zero genitalia) performing Barbell Hip Thrust at pha duỗi cơ: upper back resting perpendicular on flat black bench, padded olympic barbell across hips lowered down toward floor. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (gluteusMaximus). Warm glowing amber-orange on SECONDARY muscles (hamstrings, adductorMagnus, gluteusMedius). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Ghế, thanh đòn có đệm). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO genitalia, NO sensitive anatomical details, NO watermark.
```

### 27. `lyingLegCurl_stretch.png`: Lying Leg Curl (Pha duỗi cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons, smooth featureless modest mannequin pelvis with zero genitalia) performing Lying Leg Curl at pha duỗi cơ: lying face down on black lying leg curl machine with legs extended straight under padded ankle roller. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (hamstrings). Warm glowing amber-orange on SECONDARY muscles (gastrocnemius). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Máy cuốn đùi nằm). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO genitalia, NO sensitive anatomical details, NO watermark.
```

### 28. `calfRaise_stretch.png`: Standing Calf Raise (Pha duỗi cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons, smooth featureless modest mannequin pelvis with zero genitalia) performing Standing Calf Raise at pha duỗi cơ: standing on calf raise machine platform with heels dropped below platform edge stretching calves. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (gastrocnemius, soleus). No secondary orange highlight needed. All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Máy nâng bắp chân hoặc thanh đòn trên vai). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO genitalia, NO sensitive anatomical details, NO watermark.
```

### 29. `lateralRaise_stretch.png`: Dumbbell Lateral Raise (Pha duỗi cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons, smooth featureless modest mannequin pelvis with zero genitalia) performing Dumbbell Lateral Raise at pha duỗi cơ: standing upright holding two hex dumbbells slightly in front of thighs with slight elbow bend. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (deltoid). Warm glowing amber-orange on SECONDARY muscles (trapezius). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (2 tạ đơn). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO genitalia, NO sensitive anatomical details, NO watermark.
```

### 30. `tricepsPushdown_stretch.png`: Cable Triceps Pushdown (Pha duỗi cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons, smooth featureless modest mannequin pelvis with zero genitalia) performing Cable Triceps Pushdown at pha duỗi cơ: standing facing cable tower holding rope attachment with elbows bent 90 degrees tucked at sides. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (tricepsBrachii). No secondary orange highlight needed. All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Máy cáp, ròng rọc cao (V-bar hoặc dây thừng)). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO genitalia, NO sensitive anatomical details, NO watermark.
```

### 31. `hammerCurl_stretch.png`: Hammer Curl (Pha duỗi cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons, smooth featureless modest mannequin pelvis with zero genitalia) performing Hammer Curl at pha duỗi cơ: standing upright holding two hex dumbbells at sides with neutral hammer grip (thumbs pointing forward), arms extended. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (brachialis, bicepsBrachii). No secondary orange highlight needed. All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (2 tạ đơn). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO genitalia, NO sensitive anatomical details, NO watermark.
```
