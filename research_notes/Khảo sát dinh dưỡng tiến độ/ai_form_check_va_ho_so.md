# AI đánh giá động tác (Squat, Push-up) và thiết kế tab "Tôi"

Phạm vi: bằng chứng cho (a) nút "Đánh giá động tác" trên màn hình bài tập (đúng/sai, sai ở đâu, kế hoạch cải thiện) dựa trên MediaPipe Pose Landmarker on-device và các mã lỗi rule-based hiện có (SQ-DEPTH, SQ-TORSO, SQ-HEEL, SQ-TEMPO, SQ-FATIGUE, PU-DEPTH, PU-SAG, PU-PIKE, PU-TEMPO, PU-FATIGUE); (b) thiết kế lại tab "Tôi". Ngày khảo sát: 17/12/2026. Ký hiệu [CHƯA XÁC MINH] = số liệu chỉ thấy ở blog/đồ án/preprint, chưa đọc được bản gốc.

## Câu hỏi 1: Ứng dụng thương mại và nghiên cứu phát hiện lỗi Squat và Push-up như thế nào (góc khớp, ngưỡng, vị trí camera, FPS, độ tin cậy, đếm rep)

### Takeaway
Không ứng dụng thương mại nào công bố ngưỡng góc cụ thể; nguồn công khai duy nhất về ngưỡng là đồ án/blog (chưa kiểm chứng). Điểm chung chắc chắn: camera một góc cố định, khoảng cách ~1,8 m, đếm rep bằng máy trạng thái UP/DOWN theo góc khớp, phản hồi bằng câu ngắn. Góc nhìn bên (sagittal) là điều kiện cần cho góc gối, hông, thân; góc trước (frontal) mới thấy được knee valgus.

### Cited Findings
**Ứng dụng thương mại**
- Tempo (Studio dùng cảm biến 3D Time-of-Flight; Tempo Move dùng camera iPhone) đưa cue trên màn hình trong buổi tập, không phải báo cáo sau set; cue xuất hiện ngắt quãng, dày hơn khi người dùng mới tập bài đó hoặc có dấu hiệu mệt; có thông báo khi người dùng đã sửa đúng; có thanh ROM meter thời gian thực — [Tempo Support: 3D Tempo Vision Form Feedback](https://support.tempo.fit/support/solutions/articles/151000154714-3d-tempo-vision-form-feedback)
- Tempo yêu cầu đứng cách ~6 feet (≈1,8 m), khoảng trống 6–8 feet, tránh nắng chiếu thẳng và gương lớn; cue công bố gồm "ngả lưng ra sau", "barbell lệch", "gối vượt mũi chân" — [Tempo Support](https://support.tempo.fit/support/solutions/articles/151000154714-3d-tempo-vision-form-feedback)
- Giới hạn Tempo tự công bố: đếm rep có thể đếm thừa hoặc sót, không hoàn tác rep đã đếm, chỉ đếm khi người dùng "cố gắng thực sự", không phải bài nào cũng có feedback — [Tempo Support](https://support.tempo.fit/support/solutions/articles/151000154714-3d-tempo-vision-form-feedback)
- Người review xác nhận đếm rep "đúng phần lớn thời gian nhưng thỉnh thoảng đếm thừa" — [Digital Trends review](https://www.digitaltrends.com/health-fitness/tempo-studio-review/); [Garage Gym Reviews](https://www.garagegymreviews.com/tempo-studio-review)
- Kemtai so chuyển động người dùng với chuyển động của trainer mẫu, lệch ở đâu thì hướng dẫn sửa ở đó (lời đồng sáng lập); không công bố số liệu độ chính xác — [The Next Web, 2021](https://thenextweb.com/news/ai-workout-routine-fitness-gym-computer-vision-gpt-3-kemtai-exercise-virtual-personal-trainer)
- Kemtai cho chỉnh mức độ dày của feedback — [Tom's Guide review](https://www.tomsguide.com/reviews/kemtai-app); khảo sát beta do chính công ty công bố: 82% thấy feedback giúp cải thiện (là cảm nhận người dùng, không phải độ chính xác) — [PR Newswire](https://prnewswire.com/news-releases/beta-testing-proves-successful-kemtai-moves-to-full-public-launch-of-its-ai-virtual-personal-trainer-web-app-301061564.html)
- Một reviewer Bustle thấy coaching AI ít giá trị với bài đã thuần thục — [Bustle](https://www.bustle.com/wellness/kemtai-fitness-app-ai-virtual-trainer-review)

**MediaPipe Pose Landmarker (tài liệu chính thức)**
- Ba ngưỡng `min_pose_detection_confidence`, `min_pose_presence_confidence`, `min_tracking_confidence`, mặc định đều 0,5; pipeline 2 model (phát hiện người, rồi định vị landmark) — [Google AI Edge: Pose landmark detection guide](https://developers.google.com/edge/mediapipe/solutions/vision/pose_landmarker)
- Chế độ live-stream trả kết quả bất đồng bộ qua listener; bản Python bỏ qua khung mới nếu task đang bận — [Pose Landmarker Python guide](https://developers.google.com/edge/mediapipe/solutions/vision/pose_landmarker/python)

**Ngưỡng góc trong đồ án/blog (heuristic, chưa kiểm chứng)**
- Push-up: góc thẳng người vai–hông–cổ chân 170–180° là đạt, <170° gắn cờ "võng hông"; góc khuỷu tính từ vai–khuỷu–cổ tay — [Substack: push-up form analysis using MediaPipe](https://niharpalem.substack.com/p/push-up-form-analysis-using-mediapipe) [CHƯA XÁC MINH]
- Đếm rep push-up: trạng thái UP khi góc khuỷu >160°, DOWN khi <90°, phải đi đủ UP→DOWN→UP mới tính 1 rep — [Labellerr blog](https://www.labellerr.com/blog/ai-powered-pushup-counter-form-corrector/) [CHƯA XÁC MINH]
- Squat: các dự án hobby dùng góc gối 90–110° và góc lưng 70–90°, không có kiểm chứng — [Substack: Squat Form Analysis Using MediaPipe](https://niharpalem.substack.com/p/squat-form-analysis-using-mediapipe) [CHƯA XÁC MINH]
- Bài báo Progress-Up (Achapero và cộng sự, WCTP 2025, DOI 10.2991/978-94-6239-638-8_12): app phản hồi push-up thời gian thực bằng heuristic góc, thử trên 5 mức progression; chính tác giả kết luận còn "thách thức về thiết kế và công nghệ khiến app chưa thực dụng"; phần tóm tắt không có số liệu — [Atlantis Press](https://www.atlantis-press.com/proceedings/wctp-25/126023784)

**Vị trí camera**
- NASM Overhead Squat Assessment chia góc nhìn: phía trước (anterior) để thấy bàn chân xoay ngoài, gối sụp vào trong; phía bên (lateral) để thấy ngả thân quá mức, tay rơi ra trước, lưng dưới ưỡn; quan sát khoảng 5 rep, mỗi lượt xem 1–2 điểm — [NASM: OSA step-by-step](https://www.nasm.org/resource-center/blog/training/how-to-perform-an-overhead-squat-assessment-osa)
- Preprint 2026 (Turner, Clark, Keshtmand): góc khớp 2D rất nhạy với méo phối cảnh; quay không đúng sagittal có thể cho quỹ đạo sai; Squat quay sagittal cho cấu trúc nhất quán — [arXiv 2608.24384](https://arxiv.org/pdf/2608.24384) (chỉ đọc được qua snippet tìm kiếm, PDF không trích được chữ)

### Inferences
- Squat cần 2 chế độ camera: bên (SQ-DEPTH, SQ-TORSO, SQ-HEEL) và trước (knee valgus, hiện app chưa có mã lỗi). Nếu chỉ một camera thì chọn góc bên, ghi rõ trong UI là không đánh giá được valgus. Push-up chỉ cần góc bên.
- Máy trạng thái có ngưỡng trễ (hysteresis, ví dụ UP >160°, DOWN <90° cho khuỷu) là cách đếm rep phổ biến; nên bỏ qua khung có visibility thấp thay vì nội suy.
- Mọi ngưỡng góc nên lưu thành dữ liệu cấu hình theo bài tập (bảng SQL) để chỉnh mà không sửa code, vì không có nguồn chuẩn nào cố định ngưỡng.

### Gaps
- Không tìm thấy tài liệu công khai của Onyx, Peloton Guide, Zenia, Exer, CueForm về ngưỡng góc hoặc FPS tối thiểu.
- Không có nguồn chính thức về FPS tối thiểu cho form check; không có benchmark MediaPipe Android/iOS trong kết quả tìm.
- Chưa đọc được toàn văn Progress-Up và arXiv 2608.24384 để lấy ngưỡng và số liệu.

## Câu hỏi 2: Trình bày phản hồi và chuyển lỗi thành kế hoạch cải thiện

### Takeaway
Mẫu phổ biến: cue ngắn thời gian thực trong set, thông báo khi đã sửa đúng, và (đề xuất) báo cáo sau set theo tần suất lỗi. Ánh xạ lỗi → bài sửa nên dựa trên NASM (lỗi → cơ overactive/underactive → inhibit, lengthen, activate, integrate) và chuỗi progression/regression của ACE/NASM.

### Cited Findings
**Cách trình bày**
- Tempo: cue trong set, ngắt quãng, báo khi sửa đúng, ROM meter — [Tempo Support](https://support.tempo.fit/support/solutions/articles/151000154714-3d-tempo-vision-form-feedback)
- FormCoach (2025): giới hạn câu sửa ≤15 từ, hiển thị trên màn hình và đọc bằng TTS; người dùng có thể nhập mục tiêu (ví dụ "chú ý gối") — [arXiv 2508.07501](https://arxiv.org/html/2508.07501v1)

**Ánh xạ lỗi Squat (NASM)**
- Gối sụp vào trong: overactive adductor và TFL, underactive gluteus medius → foam roll/kéo giãn adductor, TFL rồi kích hoạt glute medius — [NASM OSA](https://www.nasm.org/resource-center/blog/training/how-to-perform-an-overhead-squat-assessment-osa)
- Ngả thân quá mức (tương ứng SQ-TORSO): overactive bắp chân, hip flexor, lats; underactive core và cơ ổn định xương bả vai — [NASM OSA](https://www.nasm.org/resource-center/blog/training/how-to-perform-an-overhead-squat-assessment-osa)
- Bàn chân xoay ngoài: bắp chân overactive, liên quan hạn chế dorsiflexion cổ chân — [NASM OSA](https://www.nasm.org/resource-center/blog/training/how-to-perform-an-overhead-squat-assessment-osa)
- NASM dùng kê gót làm phép thử: nếu kê gót mà ngả thân cải thiện thì cổ chân là nguyên nhân chính — [NASM OSA](https://www.nasm.org/resource-center/blog/training/how-to-perform-an-overhead-squat-assessment-osa)
- Nguyên tắc: lengthen cơ overactive, activate cơ underactive; NASM nói OSA không phải công cụ chẩn đoán — [NASM OSA](https://www.nasm.org/resource-center/blog/training/how-to-perform-an-overhead-squat-assessment-osa); bảng tra: [NASM Overhead Squat Solutions Table (PDF)](https://nasm.org/docs/default-source/PDF/nasm_overhead_squat_solutions_table_cptpes(pdf-32k).pdf)
- Gót nhấc (SQ-HEEL) thường do hạn chế ROM cổ chân; kê gót bằng đĩa tạ để thử — [Garage Gym Reviews: proper squat form](https://www.garagegymreviews.com/proper-squat-form) (nguồn thứ cấp)
- Giữ gót chạm sàn, gối thẳng hướng đùi và bàn chân — [Human Kinetics: Squat Technique](https://us.humankinetics.com/blogs/strength-conditioning-fitness/squat-technique)
- Thiếu độ sâu (SQ-DEPTH): dùng box squat để tiến dần tới full ROM; goblet squat bắt đầu bằng gập hông — [Garage Gym Reviews](https://www.garagegymreviews.com/proper-squat-form) (nguồn thứ cấp)

**Ánh xạ lỗi Push-up (ACE/NASM)**
- Chuỗi progression ACE: plank → plank tư thế push-up → incline push-up (hạ dần độ dốc) → band-assisted → eccentric-only → push-up từ đáy → push-up chuẩn → có tạ — [ACE: Progressions and Regressions](https://www.acefitness.org/education-and-resources/professional/expert-articles/7076/progressions-and-regressions-what-do-they-look-like)
- Tăng rep đến 2 set × 10–12 rồi mới tăng set; high plank xây sức mạnh cổ tay, vai, lưng trên, core — [ACE: Perfecting the Push-up](https://www.acefitness.org/resources/pros/expert-articles/7265/perfecting-the-push-up-for-all-levels/?pageID=538)
- Cue chống võng/chổng hông: thân cứng, đầu thẳng cột sống, không để lưng dưới võng hay hông nhô — [ACE: Bent-knee push-up](https://www.acefitness.org/education-and-resources/lifestyle/exercise-library/13/bent-knee-push-up)
- NASM: võng hông là dấu hiệu core không gồng — [NASM: Modified Push-Up](https://www.nasm.org/resource-center/exercise-library/modified-push-up); [NASM: Incline Push-Up](https://www.nasm.org/resource-center/exercise-library/incline-push-up)
- Tranh cãi: có huấn luyện viên không dùng knee push-up vì bước nhảy lên push-up chuẩn quá lớn, ưu tiên incline — [Breaking Muscle](https://breakingmuscle.com/push-up-progressions-for-everyone/)

### Inferences
Bảng ánh xạ đề xuất (cần đưa vào SQL, ví dụ bảng lỗi → bài sửa):

| Mã lỗi | Câu cue | Bài sửa / regression | Căn cứ |
|---|---|---|---|
| SQ-DEPTH | "Xuống sâu hơn, đùi gần song song sàn" | Box squat hạ dần độ cao; goblet squat | Garage Gym Reviews |
| SQ-TORSO | "Giữ ngực cao, gồng bụng" | Goblet squat; kéo giãn hip flexor, bắp chân; plank | NASM OSA |
| SQ-HEEL | "Dồn lực xuống gót" | Kê gót tạm thời; mobility cổ chân, kéo giãn bắp chân | NASM OSA, Human Kinetics |
| (valgus, chưa có) | "Đẩy gối theo hướng mũi chân" | Glute bridge, clamshell/band walk; kéo giãn adductor | NASM OSA |
| SQ-TEMPO / PU-TEMPO | "Hạ chậm 2–3 giây" | Tempo work, eccentric chậm | (chưa có nguồn chuẩn cho số giây) |
| PU-DEPTH | "Hạ ngực sâu hơn" | Incline push-up; eccentric-only | ACE |
| PU-SAG | "Siết mông, gồng bụng" | Plank, high plank; incline push-up | ACE, NASM |
| PU-PIKE | "Hạ hông thẳng hàng vai–cổ chân" | High plank đúng tư thế | ACE bent-knee push-up |
| SQ-/PU-FATIGUE | "Dừng set, nghỉ" | Giảm rep/set buổi sau | (suy luận) |

- Báo cáo sau set: số rep đạt/không đạt, lỗi xuất hiện nhiều nhất (tần suất), 1 cue ưu tiên, 1–2 bài sửa; nếu lỗi lặp lại ở nhiều buổi thì đổi bài trong kế hoạch sang regression.
- Chỉ nêu 1 lỗi ưu tiên mỗi lần (giống Tempo cue ngắt quãng, FormCoach ≤15 từ) để tránh quá tải.

### Gaps
- Không đọc được bản gốc NSCA về tiêu chí squat (bài NSCA là video/paywall) — [NSCA Bridge: Optimizing Squat Technique](https://www.nsca.com/education/videos/bridge-series/bridge-optimizing-squat-technique).
- NASM OSA không ánh xạ "gót nhấc" thành cơ cụ thể trong bài đã đọc; cần mở bảng Solutions Table PDF.
- Chưa có nguồn chuẩn về tempo (số giây) và ngưỡng fatigue.

## Câu hỏi 3: Độ chính xác MediaPipe trong đánh giá động tác (2021–2026), giới hạn, cảnh báo an toàn

### Takeaway
MediaPipe đủ dùng để đếm rep và phát hiện lỗi thô, không đủ để đo góc chính xác: sai số góc gối khi squat có thể 8–25°. Phải ghi cảnh báo "không phải chẩn đoán y khoa" và cho biết khi camera không thấy rõ.

### Cited Findings
- Preprint JMIR 2026 (BlazePose Heavy, một camera, so với goniometer và Kinovea): tĩnh ICC=0,874, RMSE=15,49°, sai số phụ thuộc góc; stress test Squat ICC giảm còn 0,428, RMSE tăng từ 8,78° lên 25,43° — [JMIR preprint 102399](https://preprints.jmir.org/preprint/102399) (số từ snippet tìm kiếm, trang không tải được). Một snippet khác của cùng nghiên cứu ghi động tổng thể ICC=0,982, MAE=7,07°, đánh giá thấp hệ thống −5,12°, ICC riêng Squat 0,773 [0,23; 0,91] — [JMIR preprint 102399/submitted](https://preprints.jmir.org/preprint/102399/submitted). Hai bộ số khác nhau (có thể từ hai phân tích hoặc hai phiên bản); [CHƯA XÁC MINH] cho đến khi đọc bản gốc.
- Luận văn Chalmers: so MediaPipe với motion capture; chỉ số hướng thân và dịch chuyển chuẩn hóa ổn định hơn góc gập gối 2D — [Chalmers ODR](https://odr.chalmers.se/bitstreams/6e3607e0-8e8c-4f7f-b33e-c92bfab18210/download) (chưa đọc toàn văn)
- Đạp xe sagittal 2023: sai số MediaPipe 3–9°, tương quan với số hóa marker 0,25–0,96 — [Springer s11332-023-01075-7](https://link.springer.com/content/pdf/10.1007/s11332-023-01075-7.pdf)
- Không có nghiên cứu kiểm chứng riêng push-up bằng BlazePose so với motion capture trong kết quả tìm.
- FormCoach (VLM, 22 bài, Fit3D): mô hình tốt nhất GPT-4.1 chỉ đạt accuracy 58,2%; có tỷ lệ "hallucination" (báo lỗi không có) cao ở mọi model — [arXiv 2508.07501](https://arxiv.org/html/2508.07501v1). Lưu ý: bảng trích ra cho hallucination 74–97% với chú thích "thấp hơn là tốt", cách tính chưa rõ.
- Hạn chế nêu trong FormCoach: video đơn lẻ khó với che khuất, góc camera, lỗi tư thế tinh tế; đề xuất thêm 3D hoặc IMU — [arXiv 2508.07501](https://arxiv.org/html/2508.07501v1)
- Blog MediaPipe squat: góc camera, ánh sáng, che khuất, chất lượng video ảnh hưởng độ chính xác — [Substack squat](https://niharpalem.substack.com/p/squat-form-analysis-using-mediapipe)
- NASM: đánh giá động tác không phải công cụ chẩn đoán — [NASM OSA](https://www.nasm.org/resource-center/blog/training/how-to-perform-an-overhead-squat-assessment-osa)

### Inferences
- Không dùng LLM/VLM để phán đúng sai (accuracy ~58%); giữ rule-based trên landmark, LLM nếu có chỉ để diễn đạt kế hoạch từ mã lỗi đã xác định.
- Với sai số 8–25°, ngưỡng nên có biên (ví dụ chỉ báo SQ-DEPTH khi lệch rõ) và xác nhận lỗi qua nhiều rep (ví dụ ≥2/5 rep) trước khi đưa vào kế hoạch.
- Kết quả đánh giá nên kèm "độ tin cậy" (tỷ lệ khung đủ visibility); dưới ngưỡng thì báo "không đánh giá được, chỉnh camera" thay vì kết luận đúng/sai.
- Đồ án phải tự đo độ chính xác trên dữ liệu của mình; chưa có thì ghi [CHƯA CÓ SỐ LIỆU].

### Gaps
- Chưa đọc được toàn văn JMIR 102399, Chalmers, arXiv 2608.24384; số liệu ở trên lấy từ snippet.
- Không có số liệu độ chính xác công bố của Kemtai, Tempo hay app thương mại nào.

## Câu hỏi 4: Tab hồ sơ ("Tôi") của các app fitness hàng đầu

### Takeaway
Các app tách rõ: Hồ sơ chứa danh tính, mục tiêu, số đo cơ thể, thống kê tổng, lịch sử, cài đặt và quyền riêng tư; Progress/Summary chứa xu hướng và biểu đồ. Fitbod gom mục tiêu, thiết bị, tùy chọn vào hub "My Plan" riêng thay vì nhét vào hồ sơ.

### Cited Findings
- Hevy: Profile có Statistics (đồ thị cơ thể "7 ngày qua", bài tập chính), Measures (cân nặng, % mỡ, vòng đo, ảnh tiến độ riêng tư), Calendar (lịch sử theo năm); bánh răng → Privacy & Social → Private Profile; đơn vị đo toàn cục; Pro mở rộng lịch sử đồ thị — [Hevy: gym progress](https://www.hevyapp.com/features/gym-progress/); [Hevy: track body measurements](https://www.hevyapp.com/features/track-body-measurements/); [Hevy Help: Statistics](https://help.hevyapp.com/hc/en-us/categories/33072901533335-Statistics)
- Fitbod: hub "My Plan" gồm Goals, Training Profile, Training Format, Preferences; "Gym Profile" đổi thành Location trong Equipment & Locations; 6 mục tiêu (General Fitness, Strength Training, Muscle Tone, Bodybuilding, Powerlifting, Olympic Weightlifting); app không tự đổi mục tiêu; Preferences gồm đơn vị, cardio, stretching — [Fitbod Help: Feature Overview](https://help.fitbod.me/hc/en-us/sections/360012732693-Feature-Overview); [Fitbod: fitness goals](https://fitbod.me/blog/fitbods-fitness-goals/)
- MyFitnessPal: thông tin chia giữa "Goals" và "Profile" trong Settings; sửa được ngày sinh, giới tính, mức vận động, mục tiêu — [MFP Support](https://support.myfitnesspal.com/hc/en-us/articles/360032272452-How-do-I-change-my-original-profile-information); chính sách riêng tư liệt kê dữ liệu hồ sơ: tên, email, vị trí chung, ảnh, ngày sinh, giới tính, mức vận động, mục tiêu — [MFP Privacy Policy](https://www.myfitnesspal.com/privacy-policy)
- Apple Fitness: tab Summary gồm Activity, lịch sử workout, Trends (cần 180 ngày dữ liệu), Awards (PR, streak, cột mốc, xem cả award đang hướng tới); tab Sharing riêng — [App Store: Apple Fitness](https://apps.apple.com/us/app/id1208224953); [iPhone User Guide](https://support.apple.com/en-lamr/guide/iphone/iph4c34a8a95/16.0/ios)
- Strong: có trình theo dõi số đo cơ thể, đồ thị Volume và 1RM, sao lưu cloud, Apple Health; widget số đo trong Profile — [App Store: Strong](https://apps.apple.com/app/strong/id464254577); xuất CSV lịch sử và số đo từ Settings (nguồn đối thủ) — [Hevy compare Strong](https://www.hevyapp.com/compare/strong/)

### Inferences
Đề xuất cấu trúc tab "Tôi" cho Fit_Gym (dữ liệu nghiệp vụ lấy từ SQL):
1. Đầu trang: tên, ảnh, mã hội viên, chi nhánh.
2. Gói tập: gói hiện tại (1/3/12 tháng), ngày hết hạn, trạng thái bảo lưu, lịch sử thanh toán, lịch sử check-in. Đây là khác biệt so với app thương mại (họ chỉ có subscription app); với đồ án HTTT đây là phần nghiệp vụ chính.
3. Mục tiêu và thông số: mục tiêu (tăng cơ, giảm mỡ, ...), chiều cao, ngày sinh, giới tính, mức vận động; sửa ở đây, giống MFP/Fitbod.
4. Thành tích: streak, cột mốc (giống Awards của Apple) — có thể để ở Progress nếu muốn tab "Tôi" gọn.
5. Cài đặt: đơn vị, thông báo, quyền camera và đồng ý xử lý dữ liệu tư thế (on-device), quyền riêng tư, đăng xuất, xóa tài khoản.
- Thuộc Progress, không thuộc "Tôi": đồ thị cân nặng/số đo theo thời gian, volume, 1RM, lịch sử buổi tập, kết quả AI form check theo thời gian (Hevy và Apple đều tách xu hướng ra khỏi phần danh tính; Hevy để Measures trong Profile — là ngoại lệ, có thể chọn đặt nhập số đo ở "Tôi" nhưng biểu đồ ở Progress).

### Gaps
- Không tìm được tài liệu về tab hồ sơ của Nike Training Club, và Strong chỉ có thông tin từ App Store.
- Không có nguồn chính thức về danh sách mục tài khoản của Hevy (đổi email, xóa tài khoản).
