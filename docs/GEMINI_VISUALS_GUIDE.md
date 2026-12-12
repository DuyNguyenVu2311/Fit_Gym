# Hướng dẫn tạo ảnh 2 pha (Phương án 1: 27 bài chuẩn) và clip Gemini Veo

Hiện trạng `mobile/fit_gym_mobile/assets/exercise_visuals/`: đã có **28 PNG** phủ đủ **27/27 bài** (riêng `legExtension` đã đủ 2 pha). Còn **26 PNG** pha thứ 2 cho 26 bài còn lại để đạt đủ **54 PNG = 27 bài × 2 pha**.

## 1. Quy ước chung khi tạo ảnh trên Gemini (Nano Banana)
- Tỷ lệ khung hình: `4:3`, chuẩn hóa về `960×720` PNG.
- Phong cách cố định: mô hình giải phẫu 3D không da, không quần áo, không tóc, cơ xám lạnh, nền `#141518`, cơ chính đỏ, cơ phụ cam, không chữ/watermark.

## 2. Quy trình nén clip chuyển động Veo sang WebP
```powershell
python tools/visuals/convert_to_webp.py tools/visuals/raw/<motion>.mp4 mobile/fit_gym_mobile/assets/exercise_motions/<motion>.webp --width 640 --fps 18 --quality 78 --max-seconds 4.2
```

## 3. Danh sách 26 ảnh pha thứ 2 còn thiếu (ưu tiên 5 bài mới ở đầu danh sách)

### 1. `deadlift_contract.png`: Conventional Deadlift (Pha co cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Conventional Deadlift at pha co cơ: standing tall upright lockout holding olympic barbell against front thighs, glutes and hamstrings engaged, shoulders back. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (gluteusMaximus, hamstrings, erectorSpinae). Warm glowing amber-orange on SECONDARY muscles (quadriceps, trapezius, adductorMagnus). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Thanh đòn, bánh tạ). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
```

### 2. `barbellRow_stretch.png`: Barbell Row (Pha duỗi cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Barbell Row at pha duỗi cơ: hinged forward 45 degrees with flat neutral spine, arms hanging straight down holding olympic barbell below knees. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (latissimusDorsi, rhomboidMajor, trapezius). Warm glowing amber-orange on SECONDARY muscles (bicepsBrachii, brachialis, erectorSpinae). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Thanh đòn, bánh tạ). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
```

### 3. `cableFly_stretch.png`: Cable Chest Fly (Pha duỗi cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Cable Chest Fly at pha duỗi cơ: standing staggered stance between dual cable towers with arms open wide at shoulder level gripping cable handles, chest stretched. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (pectoralisMajor). Warm glowing amber-orange on SECONDARY muscles (deltoid). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Máy kéo cáp đôi). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
```

### 4. `facePull_stretch.png`: Face Pull (Pha duỗi cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Face Pull at pha duỗi cơ: standing facing cable pulley at face height with arms extended straight forward holding rope attachment. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (deltoid, rhomboidMajor, trapezius). Warm glowing amber-orange on SECONDARY muscles (bicepsBrachii). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Máy kéo cáp, dây thừng). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
```

### 5. `overheadTriceps_stretch.png`: Cable Overhead Triceps Extension (Pha duỗi cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Cable Overhead Triceps Extension at pha duỗi cơ: facing away from low cable pulley in staggered stance, elbows bent deeply behind head holding rope attachment, triceps long head stretched. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (tricepsBrachii). No secondary orange highlight needed. All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Máy kéo cáp, dây thừng). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
```

### 11. `squat_contract.png`: Squat (Pha co cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Squat at pha co cơ: standing tall upright lockout with barbell across upper traps, glutes and quads engaged. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (gluteusMaximus, quadriceps). Warm glowing amber-orange on SECONDARY muscles (hamstrings, erectorSpinae). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Không cần dụng cụ). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
```

### 12. `lunge_contract.png`: Lunge (Pha co cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Lunge at pha co cơ: standing tall return position after pushing back from forward lunge, legs engaged. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (gluteusMaximus, quadriceps, hamstrings). Warm glowing amber-orange on SECONDARY muscles (gluteusMedius, obliques, transversusAbdominis). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Không cần dụng cụ). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
```

### 13. `pushUp_contract.png`: Push-up (Pha co cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Push-up at pha co cơ: top plank lockout position of push-up with arms extended straight, hands planted on dark gym mat. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (pectoralisMajor, deltoid, tricepsBrachii). Warm glowing amber-orange on SECONDARY muscles (rectusAbdominis, gluteusMaximus, quadriceps). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Không cần dụng cụ). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
```

### 14. `benchPress_stretch.png`: Dumbbell Bench Press (Pha duỗi cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Dumbbell Bench Press at pha duỗi cơ: bottom stretched position lying on flat black bench, two hex dumbbells lowered to chest level with elbows at 45 degrees. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (pectoralisMajor, deltoid, tricepsBrachii). No secondary orange highlight needed. All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Ghế phẳng, 2 tạ đơn). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
```

### 15. `row_stretch.png`: One-arm Dumbbell Row (Pha duỗi cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing One-arm Dumbbell Row at pha duỗi cơ: arm hanging straight down holding matte black hex dumbbell while opposite knee and hand brace flat on black gym bench. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (latissimusDorsi, rhomboidMajor, trapezius). Warm glowing amber-orange on SECONDARY muscles (bicepsBrachii, brachialis). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Ghế phẳng, 1 tạ đơn). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
```

### 16. `pullUp_stretch.png`: Pull-up (Pha duỗi cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Pull-up at pha duỗi cơ: dead hang stretched position holding overhead matte black pull-up bar with overhand grip, arms fully extended. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (latissimusDorsi). Warm glowing amber-orange on SECONDARY muscles (bicepsBrachii, brachialis, rhomboidMajor, trapezius). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Xà đơn). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
```

### 17. `shoulderPress_stretch.png`: Dumbbell Shoulder Press (Pha duỗi cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Dumbbell Shoulder Press at pha duỗi cơ: seated upright on black high-back bench holding two hex dumbbells at shoulder level, elbows bent 90 degrees. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (deltoid, tricepsBrachii). No secondary orange highlight needed. All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Ghế có tựa lưng, 2 tạ đơn). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
```

### 18. `romanianDeadlift_contract.png`: Romanian Deadlift (Pha co cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Romanian Deadlift at pha co cơ: standing tall top hip lockout holding olympic barbell against front thighs, glutes squeezed. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (gluteusMaximus, hamstrings). Warm glowing amber-orange on SECONDARY muscles (erectorSpinae, adductorMagnus). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Tạ đơn hoặc thanh đòn). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
```

### 19. `plank_stretch.png`: Plank (Pha duỗi cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Plank at pha duỗi cơ: three-quarter front-side forearm plank hold on dark gym mat, elbows under shoulders, body straight rigid line. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (rectusAbdominis, transversusAbdominis, erectorSpinae). No secondary orange highlight needed. All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Không cần dụng cụ). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
```

### 20. `bicepsCurl_stretch.png`: Dumbbell Biceps Curl (Pha duỗi cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Dumbbell Biceps Curl at pha duỗi cơ: standing upright holding two hex dumbbells at sides with palms facing forward, arms fully extended. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (bicepsBrachii). Warm glowing amber-orange on SECONDARY muscles (brachialis). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (2 tạ đơn). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
```

### 21. `barbellBenchPress_contract.png`: Barbell Bench Press (Pha co cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Barbell Bench Press at pha co cơ: lying on flat black bench pressing olympic barbell with black plates straight up to lockout. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (pectoralisMajor, deltoid, tricepsBrachii). No secondary orange highlight needed. All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Ghế phẳng, thanh đòn, giá đỡ). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
```

### 22. `inclinePress_stretch.png`: Incline Dumbbell Press (Pha duỗi cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Incline Dumbbell Press at pha duỗi cơ: lying on 35-degree incline black bench lowering two hex dumbbells to upper chest level. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (pectoralisMajor, deltoid). Warm glowing amber-orange on SECONDARY muscles (tricepsBrachii). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Ghế dốc 30–45°, 2 tạ đơn). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
```

### 23. `latPulldown_stretch.png`: Lat Pulldown (Pha duỗi cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Lat Pulldown at pha duỗi cơ: seated on black lat pulldown cable machine with arms extended upward holding wide curved lat bar, lats stretched. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (latissimusDorsi). Warm glowing amber-orange on SECONDARY muscles (bicepsBrachii, brachialis, rhomboidMajor, trapezius). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Máy kéo xô (cáp)). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
```

### 24. `seatedRow_stretch.png`: Seated Cable Row (Pha duỗi cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Seated Cable Row at pha duỗi cơ: seated on black cable row machine with arms extended forward holding V-grip handle, torso upright, lats stretched. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (latissimusDorsi, rhomboidMajor, trapezius). Warm glowing amber-orange on SECONDARY muscles (bicepsBrachii, brachialis). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Máy kéo cáp ngồi). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
```

### 25. `legPress_stretch.png`: Leg Press (Pha duỗi cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Leg Press at pha duỗi cơ: seated in 45-degree black sled leg press machine with knees bent deep toward chest, feet flat on platform. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (quadriceps, gluteusMaximus). Warm glowing amber-orange on SECONDARY muscles (hamstrings). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Máy đạp chân). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
```

### 26. `hipThrust_stretch.png`: Barbell Hip Thrust (Pha duỗi cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Barbell Hip Thrust at pha duỗi cơ: upper back resting perpendicular on flat black bench, padded olympic barbell across hips lowered down toward floor. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (gluteusMaximus). Warm glowing amber-orange on SECONDARY muscles (hamstrings, adductorMagnus, gluteusMedius). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Ghế, thanh đòn có đệm). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
```

### 27. `lyingLegCurl_stretch.png`: Lying Leg Curl (Pha duỗi cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Lying Leg Curl at pha duỗi cơ: lying face down on black lying leg curl machine with legs extended straight under padded ankle roller. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (hamstrings). Warm glowing amber-orange on SECONDARY muscles (gastrocnemius). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Máy cuốn đùi nằm). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
```

### 28. `calfRaise_stretch.png`: Standing Calf Raise (Pha duỗi cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Standing Calf Raise at pha duỗi cơ: standing on calf raise machine platform with heels dropped below platform edge stretching calves. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (gastrocnemius, soleus). No secondary orange highlight needed. All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Máy nâng bắp chân hoặc thanh đòn trên vai). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
```

### 29. `lateralRaise_stretch.png`: Dumbbell Lateral Raise (Pha duỗi cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Dumbbell Lateral Raise at pha duỗi cơ: standing upright holding two hex dumbbells slightly in front of thighs with slight elbow bend. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (deltoid). Warm glowing amber-orange on SECONDARY muscles (trapezius). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (2 tạ đơn). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
```

### 30. `tricepsPushdown_stretch.png`: Cable Triceps Pushdown (Pha duỗi cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Cable Triceps Pushdown at pha duỗi cơ: standing facing cable tower holding rope attachment with elbows bent 90 degrees tucked at sides. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (tricepsBrachii). No secondary orange highlight needed. All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Máy cáp, ròng rọc cao (V-bar hoặc dây thừng)). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
```

### 31. `hammerCurl_stretch.png`: Hammer Curl (Pha duỗi cơ)
```text
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Hammer Curl at pha duỗi cơ: standing upright holding two hex dumbbells at sides with neutral hammer grip (thumbs pointing forward), arms extended. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (brachialis, bicepsBrachii). No secondary orange highlight needed. All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (2 tạ đơn). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
```
