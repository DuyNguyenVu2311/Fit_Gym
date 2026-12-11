# Hướng dẫn tạo đủ 42 ảnh 2 pha (Nano Banana) và clip chuyển động (Gemini Veo)

Mục tiêu: hoàn thiện đủ 27 bài × 2 pha (54 PNG chuẩn 960×720) trong mobile/fit_gym_mobile/assets/exercise_visuals/ và tạo clip chuyển động WebP trong mobile/fit_gym_mobile/assets/exercise_motions/.

## 1. Quy ước chung khi tạo ảnh trên Gemini (Nano Banana)
- Tỷ lệ khung hình: 4:3 (sau khi tải về dùng script resize về đúng 960×720).
- Phong cách cố định: mô hình giải phẫu 3D không da, không quần áo, không tóc, cơ màu xám lạnh, gân màu xám nhạt, nền studio tối #141518, ánh sáng viền nhẹ, không chữ, không mũi tên, không watermark.
- Cơ chính phát sáng **đỏ rực** (vivid crimson-red), cơ phụ phát sáng **cam** (warm amber-orange).
- Đặt đúng tên file theo cột **File đích** rồi lưu vào mobile/fit_gym_mobile/assets/exercise_visuals/.

## 2. Quy trình tạo clip chuyển động WebP từ 2 ảnh bằng Gemini Veo
1. Mở Gemini Pro → chọn chế độ **Video** (Ngang) → bấm + gắn <motion>_stretch.png (và <motion>_contract.png nếu giao diện hỗ trợ 2 ảnh).
2. Dùng khung prompt Veo chuẩn (thay tên bài, thiết bị và nhóm cơ tương ứng):
`	ext
Static locked tripod camera, zero pan, zero zoom, exact camera angle matching the reference image. Dark charcoal studio background (#141518), skinless matte cool-grey 3D anatomical male mannequin performing [EXERCISE_NAME] with [EQUIPMENT]. Smooth controlled repetition from stretched starting position to peak contraction (2 seconds), brief 0.5-second pause, and smooth controlled return (2 seconds) for a seamless loop. Primary muscles ([PRIMARY_MUSCLES]) glow brighter vivid crimson-red at peak contraction; secondary muscles ([SECONDARY_MUSCLES]) glow warm amber-orange; all other muscles remain matte cool-grey. Rigid equipment and body proportions without morphing. Silent, no text, no labels, no arrows, no watermarks.
`
3. Tải file .mp4 về 	ools/visuals/raw/<motion>.mp4 rồi chạy:
`powershell
python tools/visuals/convert_to_webp.py tools/visuals/raw/<motion>.mp4 mobile/fit_gym_mobile/assets/exercise_motions/<motion>.webp --width 640 --fps 18 --quality 78
`

## 3. Danh sách 42 ảnh còn thiếu (dán thẳng vào Gemini tạo ảnh)

### 1. squat_contract.png: Squat (Pha co cơ)
`	ext
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Squat at pha co cơ: standing tall upright lockout with barbell across upper traps, glutes and quads engaged. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (gluteusMaximus, quadriceps). Warm glowing amber-orange on SECONDARY muscles (hamstrings, erectorSpinae). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Không cần dụng cụ). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
`

### 2. lunge_contract.png: Lunge (Pha co cơ)
`	ext
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Lunge at pha co cơ: standing tall return position after pushing back from forward lunge, legs engaged. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (gluteusMaximus, quadriceps, hamstrings). Warm glowing amber-orange on SECONDARY muscles (gluteusMedius, obliques, transversusAbdominis). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Không cần dụng cụ). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
`

### 3. pushUp_contract.png: Push-up (Pha co cơ)
`	ext
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Push-up at pha co cơ: top plank lockout position of push-up with arms extended straight, hands planted on dark gym mat. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (pectoralisMajor, deltoid, tricepsBrachii). Warm glowing amber-orange on SECONDARY muscles (rectusAbdominis, gluteusMaximus, quadriceps). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Không cần dụng cụ). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
`

### 4. benchPress_stretch.png: Dumbbell Bench Press (Pha duỗi cơ)
`	ext
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Dumbbell Bench Press at pha duỗi cơ: bottom stretched position lying on flat black bench, two hex dumbbells lowered to chest level with elbows at 45 degrees. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (pectoralisMajor, deltoid, tricepsBrachii). No secondary orange highlight needed. All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Ghế phẳng, 2 tạ đơn). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
`

### 5. row_stretch.png: One-arm Dumbbell Row (Pha duỗi cơ)
`	ext
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing One-arm Dumbbell Row at pha duỗi cơ: arm hanging straight down holding matte black hex dumbbell while opposite knee and hand brace flat on black gym bench. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (latissimusDorsi, rhomboidMajor, trapezius). Warm glowing amber-orange on SECONDARY muscles (bicepsBrachii, brachialis). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Ghế phẳng, 1 tạ đơn). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
`

### 6. row_contract.png: One-arm Dumbbell Row (Pha co cơ)
`	ext
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing One-arm Dumbbell Row at pha co cơ: top pulled peak contraction on flat black gym bench, elbow tucked back pulling hex dumbbell toward hip. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (latissimusDorsi, rhomboidMajor, trapezius). Warm glowing amber-orange on SECONDARY muscles (bicepsBrachii, brachialis). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Ghế phẳng, 1 tạ đơn). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
`

### 7. pullUp_stretch.png: Pull-up (Pha duỗi cơ)
`	ext
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Pull-up at pha duỗi cơ: dead hang stretched position holding overhead matte black pull-up bar with overhand grip, arms fully extended. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (latissimusDorsi). Warm glowing amber-orange on SECONDARY muscles (bicepsBrachii, brachialis, rhomboidMajor, trapezius). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Xà đơn). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
`

### 8. pullUp_contract.png: Pull-up (Pha co cơ)
`	ext
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Pull-up at pha co cơ: top peak contraction hanging from overhead pull-up bar with chin above bar and elbows driven down. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (latissimusDorsi). Warm glowing amber-orange on SECONDARY muscles (bicepsBrachii, brachialis, rhomboidMajor, trapezius). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Xà đơn). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
`

### 9. shoulderPress_stretch.png: Dumbbell Shoulder Press (Pha duỗi cơ)
`	ext
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Dumbbell Shoulder Press at pha duỗi cơ: seated upright on black high-back bench holding two hex dumbbells at shoulder level, elbows bent 90 degrees. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (deltoid, tricepsBrachii). No secondary orange highlight needed. All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Ghế có tựa lưng, 2 tạ đơn). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
`

### 10. shoulderPress_contract.png: Dumbbell Shoulder Press (Pha co cơ)
`	ext
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Dumbbell Shoulder Press at pha co cơ: seated upright on black high-back bench pressing two hex dumbbells overhead to near-straight lockout. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (deltoid, tricepsBrachii). No secondary orange highlight needed. All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Ghế có tựa lưng, 2 tạ đơn). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
`

### 11. romanianDeadlift_stretch.png: Romanian Deadlift (Pha duỗi cơ)
`	ext
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Romanian Deadlift at pha duỗi cơ: bottom hip-hinge stretch holding olympic barbell with black plates at mid-shin height, hips pushed far back, spine neutral. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (gluteusMaximus, hamstrings). Warm glowing amber-orange on SECONDARY muscles (erectorSpinae, adductorMagnus). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Tạ đơn hoặc thanh đòn). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
`

### 12. romanianDeadlift_contract.png: Romanian Deadlift (Pha co cơ)
`	ext
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Romanian Deadlift at pha co cơ: standing tall top hip lockout holding olympic barbell against front thighs, glutes squeezed. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (gluteusMaximus, hamstrings). Warm glowing amber-orange on SECONDARY muscles (erectorSpinae, adductorMagnus). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Tạ đơn hoặc thanh đòn). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
`

### 13. plank_stretch.png: Plank (Pha duỗi cơ)
`	ext
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Plank at pha duỗi cơ: three-quarter front-side forearm plank hold on dark gym mat, elbows under shoulders, body straight rigid line. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (rectusAbdominis, transversusAbdominis, erectorSpinae). No secondary orange highlight needed. All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Không cần dụng cụ). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
`

### 14. plank_contract.png: Plank (Pha co cơ)
`	ext
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Plank at pha co cơ: three-quarter side-rear forearm plank hold on dark gym mat showing braced core and neutral spine. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (rectusAbdominis, transversusAbdominis, erectorSpinae). No secondary orange highlight needed. All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Không cần dụng cụ). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
`

### 15. bicepsCurl_stretch.png: Dumbbell Biceps Curl (Pha duỗi cơ)
`	ext
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Dumbbell Biceps Curl at pha duỗi cơ: standing upright holding two hex dumbbells at sides with palms facing forward, arms fully extended. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (bicepsBrachii). Warm glowing amber-orange on SECONDARY muscles (brachialis). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (2 tạ đơn). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
`

### 16. barbellBenchPress_contract.png: Barbell Bench Press (Pha co cơ)
`	ext
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Barbell Bench Press at pha co cơ: lying on flat black bench pressing olympic barbell with black plates straight up to lockout. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (pectoralisMajor, deltoid, tricepsBrachii). No secondary orange highlight needed. All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Ghế phẳng, thanh đòn, giá đỡ). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
`

### 17. inclinePress_stretch.png: Incline Dumbbell Press (Pha duỗi cơ)
`	ext
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Incline Dumbbell Press at pha duỗi cơ: lying on 35-degree incline black bench lowering two hex dumbbells to upper chest level. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (pectoralisMajor, deltoid). Warm glowing amber-orange on SECONDARY muscles (tricepsBrachii). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Ghế dốc 30–45°, 2 tạ đơn). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
`

### 18. inclinePress_contract.png: Incline Dumbbell Press (Pha co cơ)
`	ext
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Incline Dumbbell Press at pha co cơ: lying on 35-degree incline black bench pressing two hex dumbbells up to lockout above upper chest. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (pectoralisMajor, deltoid). Warm glowing amber-orange on SECONDARY muscles (tricepsBrachii). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Ghế dốc 30–45°, 2 tạ đơn). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
`

### 19. latPulldown_stretch.png: Lat Pulldown (Pha duỗi cơ)
`	ext
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Lat Pulldown at pha duỗi cơ: seated on black lat pulldown cable machine with arms extended upward holding wide curved lat bar, lats stretched. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (latissimusDorsi). Warm glowing amber-orange on SECONDARY muscles (bicepsBrachii, brachialis, rhomboidMajor, trapezius). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Máy kéo xô (cáp)). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
`

### 20. seatedRow_stretch.png: Seated Cable Row (Pha duỗi cơ)
`	ext
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Seated Cable Row at pha duỗi cơ: seated on black cable row machine with arms extended forward holding V-grip handle, torso upright, lats stretched. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (latissimusDorsi, rhomboidMajor, trapezius). Warm glowing amber-orange on SECONDARY muscles (bicepsBrachii, brachialis). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Máy kéo cáp ngồi). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
`

### 21. legPress_stretch.png: Leg Press (Pha duỗi cơ)
`	ext
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Leg Press at pha duỗi cơ: seated in 45-degree black sled leg press machine with knees bent deep toward chest, feet flat on platform. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (quadriceps, gluteusMaximus). Warm glowing amber-orange on SECONDARY muscles (hamstrings). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Máy đạp chân). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
`

### 22. gobletSquat_stretch.png: Goblet Squat (Pha duỗi cơ)
`	ext
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Goblet Squat at pha duỗi cơ: deep bottom goblet squat holding one heavy black hex dumbbell vertically at chest, elbows tucked inside knees. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (quadriceps, gluteusMaximus). Warm glowing amber-orange on SECONDARY muscles (hamstrings, erectorSpinae). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (1 tạ đơn). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
`

### 23. gobletSquat_contract.png: Goblet Squat (Pha co cơ)
`	ext
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Goblet Squat at pha co cơ: standing tall top position holding one heavy black hex dumbbell vertically at chest. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (quadriceps, gluteusMaximus). Warm glowing amber-orange on SECONDARY muscles (hamstrings, erectorSpinae). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (1 tạ đơn). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
`

### 24. hipThrust_stretch.png: Barbell Hip Thrust (Pha duỗi cơ)
`	ext
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Barbell Hip Thrust at pha duỗi cơ: upper back resting on flat black bench, padded olympic barbell across hips lowered down toward floor. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (gluteusMaximus). Warm glowing amber-orange on SECONDARY muscles (hamstrings, adductorMagnus, gluteusMedius). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Ghế, thanh đòn có đệm). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
`

### 25. hipThrust_contract.png: Barbell Hip Thrust (Pha co cơ)
`	ext
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Barbell Hip Thrust at pha co cơ: upper back resting on flat black bench, padded olympic barbell across hips thrust fully upward to horizontal glute lockout. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (gluteusMaximus). Warm glowing amber-orange on SECONDARY muscles (hamstrings, adductorMagnus, gluteusMedius). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Ghế, thanh đòn có đệm). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
`

### 26. gluteBridge_stretch.png: Glute Bridge (Pha duỗi cơ)
`	ext
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Glute Bridge at pha duỗi cơ: lying supine on dark gym mat with knees bent and feet flat, hips lowered just above mat. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (gluteusMaximus). Warm glowing amber-orange on SECONDARY muscles (hamstrings, rectusAbdominis, transversusAbdominis). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Không cần dụng cụ). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
`

### 27. gluteBridge_contract.png: Glute Bridge (Pha co cơ)
`	ext
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Glute Bridge at pha co cơ: lying supine on dark gym mat with hips thrust fully upward forming straight line from shoulders to knees. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (gluteusMaximus). Warm glowing amber-orange on SECONDARY muscles (hamstrings, rectusAbdominis, transversusAbdominis). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Không cần dụng cụ). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
`

### 28. lyingLegCurl_stretch.png: Lying Leg Curl (Pha duỗi cơ)
`	ext
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Lying Leg Curl at pha duỗi cơ: lying face down on black lying leg curl machine with legs extended straight under padded ankle roller. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (hamstrings). Warm glowing amber-orange on SECONDARY muscles (gastrocnemius). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Máy cuốn đùi nằm). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
`

### 29. lyingLegCurl_contract.png: Lying Leg Curl (Pha co cơ)
`	ext
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Lying Leg Curl at pha co cơ: lying face down on black lying leg curl machine curling heels all the way up toward glutes against ankle roller. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (hamstrings). Warm glowing amber-orange on SECONDARY muscles (gastrocnemius). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Máy cuốn đùi nằm). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
`

### 30. calfRaise_stretch.png: Standing Calf Raise (Pha duỗi cơ)
`	ext
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Standing Calf Raise at pha duỗi cơ: standing on calf raise machine platform with heels dropped below platform edge stretching calves. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (gastrocnemius, soleus). No secondary orange highlight needed. All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Máy nâng bắp chân hoặc thanh đòn trên vai). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
`

### 31. calfRaise_contract.png: Standing Calf Raise (Pha co cơ)
`	ext
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Standing Calf Raise at pha co cơ: standing on calf raise machine platform raised high on tiptoes at peak calf contraction. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (gastrocnemius, soleus). No secondary orange highlight needed. All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Máy nâng bắp chân hoặc thanh đòn trên vai). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
`

### 32. singleLegCalfRaise_stretch.png: Single-leg Calf Raise (Pha duỗi cơ)
`	ext
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Single-leg Calf Raise at pha duỗi cơ: standing on one foot on low step holding vertical support rail with one hand, heel dropped low. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (gastrocnemius, soleus). No secondary orange highlight needed. All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Không cần dụng cụ (tường hoặc tay vịn)). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
`

### 33. singleLegCalfRaise_contract.png: Single-leg Calf Raise (Pha co cơ)
`	ext
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Single-leg Calf Raise at pha co cơ: standing on one foot on low step holding vertical support rail, heel raised high onto tiptoe. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (gastrocnemius, soleus). No secondary orange highlight needed. All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Không cần dụng cụ (tường hoặc tay vịn)). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
`

### 34. lateralRaise_stretch.png: Dumbbell Lateral Raise (Pha duỗi cơ)
`	ext
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Dumbbell Lateral Raise at pha duỗi cơ: standing upright holding two hex dumbbells slightly in front of thighs with slight elbow bend. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (deltoid). Warm glowing amber-orange on SECONDARY muscles (trapezius). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (2 tạ đơn). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
`

### 35. lateralRaise_contract.png: Dumbbell Lateral Raise (Pha co cơ)
`	ext
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Dumbbell Lateral Raise at pha co cơ: standing upright raising two hex dumbbells out to sides up to shoulder height in T-shape. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (deltoid). Warm glowing amber-orange on SECONDARY muscles (trapezius). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (2 tạ đơn). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
`

### 36. tricepsPushdown_stretch.png: Cable Triceps Pushdown (Pha duỗi cơ)
`	ext
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Cable Triceps Pushdown at pha duỗi cơ: standing facing cable tower holding rope attachment with elbows bent 90 degrees tucked at sides. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (tricepsBrachii). No secondary orange highlight needed. All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Máy cáp, ròng rọc cao (V-bar hoặc dây thừng)). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
`

### 37. benchDip_stretch.png: Bench Dip (Pha duỗi cơ)
`	ext
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Bench Dip at pha duỗi cơ: hands gripping edge of flat black gym bench behind back, elbows bent lowered deep near floor. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (tricepsBrachii). Warm glowing amber-orange on SECONDARY muscles (pectoralisMajor, deltoid). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Ghế phẳng). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
`

### 38. benchDip_contract.png: Bench Dip (Pha co cơ)
`	ext
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Bench Dip at pha co cơ: hands gripping edge of flat black gym bench behind back, arms extended straight supporting body at top. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (tricepsBrachii). Warm glowing amber-orange on SECONDARY muscles (pectoralisMajor, deltoid). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Ghế phẳng). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
`

### 39. hammerCurl_stretch.png: Hammer Curl (Pha duỗi cơ)
`	ext
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Hammer Curl at pha duỗi cơ: standing upright holding two hex dumbbells at sides with neutral hammer grip (thumbs pointing forward), arms extended. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (brachialis, bicepsBrachii). No secondary orange highlight needed. All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (2 tạ đơn). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
`

### 40. hammerCurl_contract.png: Hammer Curl (Pha co cơ)
`	ext
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Hammer Curl at pha co cơ: standing upright curling two hex dumbbells up with neutral hammer grip (thumbs pointing up). Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (brachialis, bicepsBrachii). No secondary orange highlight needed. All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (2 tạ đơn). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
`

### 41. deadBug_stretch.png: Dead Bug (Pha duỗi cơ)
`	ext
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Dead Bug at pha duỗi cơ: lying supine on dark gym mat with arms pointing straight up and knees bent 90 degrees in tabletop. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (transversusAbdominis, rectusAbdominis). Warm glowing amber-orange on SECONDARY muscles (obliques). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Không cần dụng cụ). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
`

### 42. deadBug_contract.png: Dead Bug (Pha co cơ)
`	ext
3D anatomical ecorche male mannequin (NO clothes, NO hair, matte cool-grey muscle fibers, pale grey tendons) performing Dead Bug at pha co cơ: lying supine on dark gym mat extending opposite arm overhead and opposite leg straight out just above floor, core braced. Dark charcoal studio background (#141518) with dark rubber gym mat floor and soft studio rim lighting. Vivid glowing crimson-red on PRIMARY muscles (transversusAbdominis, rectusAbdominis). Warm glowing amber-orange on SECONDARY muscles (obliques). All other muscles remain matte cool-grey. Realistic matte black and brushed steel equipment (Không cần dụng cụ). Centered 4:3 composition (960x720). NO text, NO labels, NO arrows, NO logos, NO watermark.
`
