# Fit_Gym baseline: bài tập, cơ, media, ghi buổi tập, AI form check (để so với 2 repo ngoài)

Nguồn: chỉ file cục bộ trong `d:/flutter_projects/Fit_Gym` (nhánh `week9-qa`, trạng thái làm việc ngày 17/12/2026, nhiều file chưa commit). Đường dẫn ghi tương đối từ gốc repo. Số liệu đếm bằng script đọc file, không ước lượng.

## 1. Danh mục bài tập: số bài, tên/khóa, trường dữ liệu, taxonomy cơ, dụng cụ

### Takeaway
Fit_Gym có danh mục nhỏ nhưng sâu: 27 bài, mỗi bài có hướng dẫn tiếng Việt dạng JSON có trích nguồn (68 nguồn IEEE), cơ chính/cơ phụ theo 20 khóa cơ giải phẫu, gộp về 10 nhóm cơ cố định. CSDL lưu bài ở một bảng `BAI_TAP` với nhóm cơ là chuỗi, không có bảng nhóm cơ hoặc bảng liên kết bài–cơ.

### Cited Findings
- `docs/exercise-guides/guides.json` có 4 khóa gốc: `refs` (68 nguồn), `muscles` (20 cơ), `safety` (3 câu), `exercises` (27 bài) — [guides.json](docs/exercise-guides/guides.json)
- 27 bài (tên tiếng Anh, khóa `motion`): Squat `squat`, Lunge `lunge`, Push-up `pushUp`, Dumbbell Bench Press `benchPress`, One-arm Dumbbell Row `row`, Pull-up `pullUp`, Dumbbell Shoulder Press `shoulderPress`, Romanian Deadlift `romanianDeadlift`, Cable Crunch `cableCrunch`, Dumbbell Biceps Curl `bicepsCurl`, Barbell Bench Press `barbellBenchPress`, Incline Dumbbell Press `inclinePress`, Lat Pulldown `latPulldown`, Seated Cable Row `seatedRow`, Leg Press `legPress`, Barbell Hip Thrust `hipThrust`, Lying Leg Curl `lyingLegCurl`, Leg Extension `legExtension`, Standing Calf Raise `calfRaise`, Dumbbell Lateral Raise `lateralRaise`, Cable Triceps Pushdown `tricepsPushdown`, Hammer Curl `hammerCurl`, Conventional Deadlift `deadlift`, Barbell Row `barbellRow`, Cable Chest Fly `cableFly`, Face Pull `facePull`, Cable Overhead Triceps Extension `overheadTriceps` — [guides.json](docs/exercise-guides/guides.json); cùng 27 khóa trong [phase_targets.json](tools/visuals/phase_targets.json)
- Trường của mỗi bài trong guide: `motion`, `equipment` (chuỗi tiếng Việt, ví dụ "Thanh đòn, giá đỡ"), `primary`, `secondary`, `setup[]`, `steps[]`, `posture[]` (có điểm `at`: spine, knee, heel...), `force`, `breathing`, `phases[]` (tên pha + cơ co/cơ giãn), `mistakes[]` (lỗi + cách sửa), `notes[]`; mỗi câu có `src` trỏ số nguồn — [guides.json, bài Squat](docs/exercise-guides/guides.json)
- Mỗi cơ trong `muscles` có `name` (tiếng Việt), `latin`, `group`, `origin`, `insertion`, `action`, `src` (ví dụ quadriceps lấy từ OpenStax [1]) — [guides.json](docs/exercise-guides/guides.json)
- 20 khóa cơ: pectoralisMajor, deltoid, latissimusDorsi, trapezius, rhomboidMajor, bicepsBrachii, brachialis, tricepsBrachii, rectusAbdominis, transversusAbdominis, obliques, erectorSpinae, gluteusMaximus, gluteusMedius, quadriceps, hamstrings, adductorMagnus, gastrocnemius, soleus, brachioradialis — [guides.json](docs/exercise-guides/guides.json)
- 10 nhóm cơ cố định của hệ thống: Ngực, Lưng, Vai, Tay trước, Tay sau, Bụng, Mông, Đùi trước, Đùi sau, Bắp chân; bảng `GuideMuscles` ánh xạ 20 khóa cơ về 10 nhóm (adductorMagnus xếp vào Đùi sau vì không có nhóm đùi trong) — [MuscleGroups.cs:6-36](src/FitGym.Application/Features/Training/MuscleGroups.cs)
- Không có nhóm cẳng tay, cổ, đùi trong, cơ răng trước, hip flexor riêng trong danh sách nhóm — [MuscleGroups.cs:6](src/FitGym.Application/Features/Training/MuscleGroups.cs)
- Mã dụng cụ: `Dumbbell`, `Barbell`, `Machine`, `Cable`, `PullUpBar` (NULL = không dụng cụ) — [IOnboardingService.cs:5-8](src/FitGym.Application/Features/Training/IOnboardingService.cs)
- Bảng `BAI_TAP` gốc: MaBaiTap, TenBaiTap, NhomCoChinh (nvarchar, 1 nhóm), MoTa, LinkVideo, HoTroAI — [FitGym_schema.sql:66-74](database/FitGym_schema.sql); thêm sau: CoTa, DungCu nvarchar(30), LaBaiChinh, LoaiDoLuong (đã bỏ hiệu lực theo context 8.2l), HuongDan nvarchar(max) chứa JSON guide — [FitGym_schema.sql:1254-1278, 1368](database/FitGym_schema.sql)
- Không có bảng NHOM_CO hay bảng nối bài–cơ; danh sách cơ chính/phụ nằm trong JSON `HuongDan` — [FitGym_schema.sql, grep "NHOM_CO" không có CREATE TABLE](database/FitGym_schema.sql)
- Lịch sử danh mục: migration thêm 17 bài ngày 06/12/2026, sau đó xóa Goblet Squat, Glute Bridge, Single-leg Calf Raise, Bench Dip, Dead Bug (dòng 1905) và Plank (dòng 2048) — [FitGym_schema.sql:1474-1602, 1905, 2048](database/FitGym_schema.sql); [context.md mục 8.2j, 8.2l](context.md)
- `database/FitGym_danh_muc.sql` chèn 2 gói và 9 bài gốc có HuongDan; 18 bài còn lại nằm trong migration — [FitGym_danh_muc.sql:1-4](database/FitGym_danh_muc.sql)
- `tools/visuals/phase_targets.json`: với mỗi bài có `name`, `camera`, `equipment` (tiếng Anh, dùng cho prompt ảnh), `side`, `fixed[]`, `pose` (stretch/mid/contract mô tả góc khớp), `primary`, `secondary`, `source` (degrees hoặc text) — [phase_targets.json](tools/visuals/phase_targets.json)
- Nguồn của guide: OpenStax Anatomy & Physiology 2e [1], ACE Exercise Library từng bài, ACSM, Wikipedia (Gastrocnemius, Soleus), Motra (Leg Extension) — [guides.json refs](docs/exercise-guides/guides.json); [context.md mục 8.2j, 8.2k](context.md)
- Nhân viên/quản lý sửa bài tập qua web (`TrainingFoundationService`, gán `HoTroAI` từ request) — [TrainingFoundationService.cs:178](src/FitGym.Infrastructure/Features/Training/TrainingFoundationService.cs)
- API app: `GET /api/member/exercises`, `GET /api/member/exercises/{id}` — [MemberTrainingEndpoints.cs:18-19](src/FitGym.Api/Features/Member/MemberTrainingEndpoints.cs)
- Thư viện trên app có ô tìm kiếm và bộ lọc — [exercises_page.dart:31-80](mobile/fit_gym_mobile/lib/features/member/exercises_page.dart)

### Inferences
- Danh mục 27 bài chỉ phủ bài tạ/máy phổ biến; không có bài giãn cơ, cardio, kettlebell, band, bodyweight nâng cao. Một bộ dữ liệu ngoài có hàng trăm/hàng nghìn bài sẽ "mới" về độ rộng, nhưng Fit_Gym mạnh hơn về độ sâu (pha cơ, lỗi thường gặp, trích nguồn từng câu).
- Muốn nhập dữ liệu ngoài phải ánh xạ taxonomy cơ của repo ngoài về 20 khóa cơ và 10 nhóm cố định, và ánh xạ dụng cụ về 5 mã; nhóm cơ không có trong 10 nhóm (cẳng tay, cổ, đùi trong) sẽ mất hoặc phải thêm nhóm (đổi `MuscleGroups.All`, hình body map, kiểm thử).
- Thêm bài vào CSDL kéo theo việc của báo cáo (ERD, từ điển dữ liệu, RBTV) và yêu cầu 3NF; JSON trong `HuongDan` hiện đã là điểm yếu 1NF có thể bị hỏi.

### Gaps
- Không đếm số dòng BAI_TAP thật trong `FitGymDev` (không chạy SQL, theo yêu cầu chỉ đọc). Số 27 lấy từ guides.json, phase_targets.json và context.md ("Thư viện 27 bài").

## 2. Media: ảnh pha cơ, clip, cách tạo, giấy phép

### Takeaway
App có 64 ảnh PNG 960x720 (48 MB) cho 27 bài: 10 bài 3 pha, 17 bài 2 pha, tạo bằng Gemini Web theo checklist riêng. Hiện không có GIF/video nào được đóng gói; cột `LinkVideo` có nhưng dữ liệu danh mục để NULL. Mô hình 3D (CC0) và gói three_js (MIT) đã bị gỡ.

### Cited Findings
- `mobile/fit_gym_mobile/assets/exercise_visuals/` có 64 file PNG, tổng 48 MB; tên `<motion>_stretch|mid|contract.png` — [thư mục assets](mobile/fit_gym_mobile/assets/exercise_visuals)
- 3 pha (stretch, mid, contract): squat, lunge, pushUp, pullUp, romanianDeadlift, latPulldown, legPress, deadlift, barbellRow, barbellBenchPress; 17 bài còn lại 2 pha (stretch, contract) — [đếm theo tên file](mobile/fit_gym_mobile/assets/exercise_visuals)
- Kích thước 960x720 (đo `squat_mid.png`); `audit_assets.py` ghi "PNG 64/64 đạt chuẩn 960x720" — [context.md dòng 277-280](context.md)
- App đọc ảnh theo đường `assets/exercise_visuals/${motion}_stretch.png` / `_contract.png`, nhãn "Stretch (Duỗi)", "Contract (Co)" — [exercise_infographic.dart:15, 44-46](mobile/fit_gym_mobile/lib/core/ui/exercise_infographic.dart)
- Ảnh tạo bằng Gemini Web (người dùng đăng nhập, Claude điều khiển qua MCP chrome-user), mỗi bài một ảnh ghép nhiều pha rồi cắt bằng `tools/visuals/split_sheet.py`; màu đỏ = cơ chính, cam = cơ phụ, xám = cơ khác — [QUYET_DINH_ANH_PHA_CO_BAP.md Q1, Q7, Q12](docs/QUYET_DINH_ANH_PHA_CO_BAP.md); [QUY_TAC_ANH_PHA_CO.md:3-8](docs/QUY_TAC_ANH_PHA_CO.md)
- Màu trên app: `musclePrimary #D32F2F`, `muscleSecondary #F57C00`, `muscleOther #9A9A9A` — [context.md dòng 279](context.md)
- Không có file .gif/.mp4/.webp trong `mobile/fit_gym_mobile/assets` và không có `video_player` trong `lib`/`pubspec.yaml` — [tìm bằng find/grep](mobile/fit_gym_mobile/pubspec.yaml)
- Có kế hoạch clip Gemini Veo cho 27 bài (`squat.webp`, `legExtension.webp` ghi "đã duyệt"), nhưng file không có trong repo hiện tại — [GEMINI_VEO_VIDEO_PROMPTS.md:1-15](docs/GEMINI_VEO_VIDEO_PROMPTS.md)
- Commit `8932186` "Remove the rotating 3D figure and its three_js stack and show the motion clip only when one ships" — [git log](mobile/fit_gym_mobile/lib)
- Trước đó dùng `three_js` 0.3.0 (MIT) và `male_base_mesh.glb` (CC0, github.com/BoQsc/Godot-3D-Male-Base-Mesh): đây là tiền lệ dùng tài sản bên thứ ba có ghi giấy phép trong context — [context.md dòng 457](context.md)
- `LinkVideo` nvarchar(1000) NULL; 9 bài trong `FitGym_danh_muc.sql` đều chèn `LinkVideo` = NULL; app có nút mở video bằng `url_launcher` khi có link — [FitGym_schema.sql:71](database/FitGym_schema.sql); [FitGym_danh_muc.sql](database/FitGym_danh_muc.sql); [exercises_page.dart:553](mobile/fit_gym_mobile/lib/features/member/exercises_page.dart)
- Hình cơ thể 2D tự vẽ `body_figure.dart` tô theo nhóm cơ — [lib/core/ui/body_figure.dart](mobile/fit_gym_mobile/lib/core/ui/body_figure.dart)

### Inferences
- Media ngoài (GIF/ảnh) sẽ mới ở chỗ có chuyển động thật, nhưng khác phong cách (nền, màu cơ đỏ/cam/xám) và phải kiểm giấy phép từng file. 64 ảnh đã nặng 48 MB; thêm hàng trăm GIF vào bundle app sẽ làm app phình, nên nếu dùng thì nên phục vụ qua URL (cột `LinkVideo` đã có) thay vì đóng gói.
- Ảnh Gemini của dự án do AI tạo: điều khoản Google và việc ghi nguồn "ảnh do AI tạo" là vấn đề riêng cần ghi trong báo cáo, không liên quan repo ngoài.

### Gaps
- Không tìm thấy file ghi giấy phép riêng cho bộ ảnh Gemini trong `docs/QUY_TAC_ANH_PHA_CO.md` (grep "licen", "bản quyền", "giấy phép" không có kết quả).

## 3. Chức năng tập luyện: kế hoạch, ghi buổi tập, sets/reps, tiến bộ, nghỉ, 1RM/PR, progressive overload

### Takeaway
Đã có: đề xuất kế hoạch rule-based, ghi hiệp (reps, kg), so với lần trước, đồng hồ nghỉ, tổng kết buổi, tiến bộ theo tuần, kỷ lục theo 1RM ước tính Epley, lịch sử từng bài, bản đồ hồi phục nhóm cơ, chỉ số cơ thể/TDEE. Chưa có: tự tăng tạ/progressive overload, RPE/RIR, superset, kế hoạch dạng chương trình mẫu (template) dùng chung, cardio/thời gian.

### Cited Findings
- Đề xuất kế hoạch: `PlanSuggestionRules` chia lịch theo số buổi/tuần (1–3 Toàn thân, 4 Thân trên/Thân dưới, 5 Trên/Dưới + Đẩy/Kéo, 6 Đẩy/Kéo/Chân), lọc theo dụng cụ hồ sơ, bài chính (`LaBaiChinh`) trước — [IPlanSuggestionService.cs:60-130](src/FitGym.Application/Features/Training/IPlanSuggestionService.cs)
- Sets/reps/nghỉ theo mục tiêu: Tăng cơ bài chính 3×8 nghỉ 120 s, phụ 3×12/75 s; Giảm mỡ 3×10/60 s và 3×12/45 s; Tăng sức bền 2×15/30 s; số bài theo phút (≤30: 3, ≤45: 4, ≤60: 5, còn lại 6); trích Garber et al., ACSM 2011, ghi "chưa được huấn luyện viên xác nhận" — [IPlanSuggestionService.cs:40-58](src/FitGym.Application/Features/Training/IPlanSuggestionService.cs)
- Bảng kế hoạch: `KE_HOACH_TAP_LUYEN`, `CHI_TIET_KE_HOACH` (ThuTrongTuan, ThuTu, SoHiep, SoLan, NghiGiay) — [FitGym_schema.sql:296-416](database/FitGym_schema.sql)
- Ghi buổi tập: `BUOI_TAP` và `CHI_TIET_BUOI_TAP` (HiepSo, SoLan, ThoiGianGiay, KhoiLuongKg, ThoiDiem) — [FitGym_schema.sql:376-388, 1304-1320](database/FitGym_schema.sql)
- API ghi buổi: `GET .../training-sessions/{id}/log`, `PUT .../sets`, `DELETE .../sets/{exerciseId}/{setNumber}`, `POST .../finish`, `GET /api/member/progress/summary`, `GET /api/member/exercises/{id}/history`, `GET /api/member/muscle-activity` — [MemberWorkoutEndpoints.cs:28-36](src/FitGym.Api/Features/Member/MemberWorkoutEndpoints.cs)
- Chỉ ghi được buổi trong 7 ngày gần nhất (UTC+7) — [IWorkoutLogService.cs:5-12](src/FitGym.Application/Features/Training/IWorkoutLogService.cs)
- `ExerciseLog` mang `PlannedSets`, `PlannedReps`, `RestSeconds`, `Sets`, `Previous` (hiệp lần trước) — [IWorkoutLogService.cs:17-27](src/FitGym.Application/Features/Training/IWorkoutLogService.cs)
- Đồng hồ nghỉ: `_restTimer`, `_startRest(x.restSeconds)`, nút bỏ qua nghỉ; hiển thị "nghỉ N giây"; giá trị lần trước điền sẵn — [workout_log_page.dart:55, 111-113, 163-188, 424, 576-583](mobile/fit_gym_mobile/lib/features/workout/workout_log_page.dart)
- Tổng kết buổi: số hiệp, khối lượng (kg), phút, danh sách kỷ lục mới — [IWorkoutLogService.cs:31](src/FitGym.Application/Features/Training/IWorkoutLogService.cs); [workout_summary_page.dart](mobile/fit_gym_mobile/lib/features/workout/workout_summary_page.dart)
- 1RM: Epley `kg × (1 + reps/30)`, làm tròn 0,1 kg, chỉ tính khi 1–10 reps; kỷ lục = hiệp có 1RM ước tính cao nhất — [WorkoutLogService.cs:189-193, 239-241](src/FitGym.Infrastructure/Features/Training/WorkoutLogService.cs)
- Tiến bộ theo tuần: số buổi, VolumeKg, Reps (bodyweight) — [IWorkoutLogService.cs:37-40](src/FitGym.Application/Features/Training/IWorkoutLogService.cs); màn [progress_page.dart](mobile/fit_gym_mobile/lib/features/member/progress_page.dart)
- Bản đồ hồi phục: trạng thái VuaTap (< 48 h), DangHoiPhuc (48–96 h), SanSang (> 96 h), ChuaTap, tính cả cơ chính và cơ phụ từ guide — [IWorkoutLogService.cs:42-45](src/FitGym.Application/Features/Training/IWorkoutLogService.cs)
- Chỉ số cơ thể `CHI_SO_CO_THE` và TDEE Mifflin-St Jeor — [FitGym_schema.sql:1286-1296](database/FitGym_schema.sql); [IOnboardingService.cs:18-29](src/FitGym.Application/Features/Training/IOnboardingService.cs)
- Không tìm thấy logic progressive overload/tự gợi ý tăng tạ/deload (grep "overload", "deload", "nextWeight", "suggestWeight", "tăng tạ" trong `src` và `lib` không có kết quả) — [grep src, mobile/fit_gym_mobile/lib](src)

### Inferences
- Một repo app tập luyện ngoài (như openGym) có thể mang ý tưởng mới ở: gợi ý tăng tạ theo lần trước, RPE, chương trình mẫu, cardio, superset. Các ý tưởng này là logic, không cần chép code; có thể làm lại bằng rule trong `PlanRuleSettings`/`WorkoutLogService`.
- Fit_Gym đã có phần ghi buổi tập khá đủ, nên giá trị "mới" của repo ngoài về logging thấp, trừ khi có tính năng chưa có ở trên.

### Gaps
- Chưa kiểm tra giao diện thật của từng màn (chỉ đọc mã).

## 4. AI form check

### Takeaway
AI chạy trên điện thoại bằng MediaPipe Pose Landmarker (33 điểm), luật sinh cơ học đọc từ JSON, cho 2 bài: Squat và Push-up. Máy chủ chỉ nhận bản tóm tắt. Chưa có số liệu đánh giá độ chính xác.

### Cited Findings
- Cơ sở hướng dẫn: chọn "A. Luật sinh cơ học" (so góc khớp với ngưỡng), bỏ "C. học máy phân loại lỗi" vì cần hàng trăm video gán nhãn — [AI_FORM_CHECK.md mục 4](docs/AI_FORM_CHECK.md)
- Luồng: camera → Pose landmarker 33 điểm → lọc nhiễu → góc → máy trạng thái đếm lần (đứng > 160°, xuống < 110°) → luật → lưu cục bộ → tóm tắt gửi máy chủ — [AI_FORM_CHECK.md mục 5](docs/AI_FORM_CHECK.md)
- Luật Squat SQ-DEPTH, SQ-TORSO, SQ-HEEL, SQ-TEMPO, SQ-FATIGUE, ngưỡng "chưa được xác nhận" — [AI_FORM_CHECK.md mục 6](docs/AI_FORM_CHECK.md); [squat_rules.json](mobile/fit_gym_mobile/assets/ai/squat_rules.json)
- Push-up có `pushup_rules.json` (ngưỡng theo NSCA, ACE, Cogley et al. 2005, chưa hiệu chỉnh) và `PushupAnalyzer`; chọn analyzer theo tên bài — [pushup_rules.json](mobile/fit_gym_mobile/assets/ai/pushup_rules.json); [squat_check.dart:30-37](mobile/fit_gym_mobile/lib/features/ai/squat_check.dart); migration đặt `HoTroAI = 1` cho Push-up — [FitGym_schema.sql:1864](database/FitGym_schema.sql)
- Mô hình: `pose_landmarker_lite.task` và `face_landmarker.task` tải từ Hugging Face litert-community, gói `mediapipe_vision` 0.5.0 — [assets/mediapipe/manifest.json](mobile/fit_gym_mobile/assets/mediapipe/manifest.json); [context.md mục 6](context.md)
- Lưu kết quả `KET_QUA_PHAN_TICH_AI` (SoLanDemDuoc, NhanXet, DoTinCay, PhienBanMoHinh); `AnalysisInput` không chứa ảnh hay landmark — [FitGym_schema.sql:476-490](database/FitGym_schema.sql); [IWorkoutLogService.cs:33-35](src/FitGym.Application/Features/Training/IWorkoutLogService.cs)
- Đánh giá AI Squat: bộ công cụ `tools/ai_eval/` có, "Chưa chạy với webcam: [CHƯA CÓ SỐ LIỆU]" — [context.md mục 8.2k](context.md)
- "Tự huấn luyện mô hình AI" nằm ở mức Won't — [context.md mục 5.4](context.md)

### Inferences
- Dữ liệu ảnh/GIF/văn bản hướng dẫn của repo ngoài không dùng được trực tiếp cho AI form check (cần tọa độ khớp hoặc video có nhãn). Nếu repo ngoài có góc khớp/ngưỡng theo bài thì có thể tham khảo làm luật mới, nhưng phải có nguồn gốc khoa học mới đưa vào báo cáo.

### Gaps
- Không đọc hết `squat_rules.json`/`pushup_rules.json` (chỉ phần đầu).

## 5. Ràng buộc khi tái sử dụng dữ liệu/mã ngoài

### Takeaway
Quy tắc của dự án đòi mỗi khẳng định có nguồn, cấm bịa số liệu, trích IEEE, đạo văn > 20% là 0 điểm, giao diện tiếng Việt, ưu tiên CSDL/3NF. Dự án không có file LICENSE. Dữ liệu ngoài nhập vào phải dịch sang tiếng Việt, ghi nguồn và giấy phép, và không được đẩy lùi phần CSDL.

### Cited Findings
- Thứ tự ưu tiên của thầy: nghiệp vụ → dữ liệu → hệ thống → sản phẩm → mới đến AI; "không được đồng nhất đồ án HTTT với một website CRUD có gắn chatbot AI"; sinh viên phải tự giải thích 8 câu hỏi về thiết kế dữ liệu (thực thể, khóa, bản số, bảng trung gian, 3NF, RBTV...) — [context.md mục 2.1](context.md)
- Rubric có "Áp dụng công nghệ/kỹ thuật mới" 10%; "có điểm mới về công nghệ, kỹ thuật hoặc tính năng so với sản phẩm trên thị trường xét đến 9" — [context.md mục 2.2](context.md)
- Bộ môn: tỉ lệ sao chép > 50% không cho ra báo cáo; khoa: > 20% nội dung sao chép là 0 điểm (dự án lấy 20% làm giới hạn) — [context.md mục 2, mục 3](context.md)
- Trích dẫn IEEE; mỗi tài liệu trong danh mục phải được dẫn ít nhất một lần — [context.md mục 3](context.md); [QUY_TAC_VIET.md D2, D3](docs/QUY_TAC_VIET.md)
- G1: cấm viết số liệu khi chưa có lần chạy thật, ghi `[CHƯA CÓ SỐ LIỆU]`; G3: mọi khẳng định về code phải khớp mã nguồn hiện tại — [QUY_TAC_VIET.md mục G](docs/QUY_TAC_VIET.md); [CLAUDE.md](CLAUDE.md)
- Giao diện, nhóm cơ, mục tiêu, trình độ đều bằng tiếng Việt (ví dụ "Mới bắt đầu", "Tăng cơ", "Ngực") — [IOnboardingService.cs:10-16](src/FitGym.Application/Features/Training/IOnboardingService.cs); [MuscleGroups.cs:6](src/FitGym.Application/Features/Training/MuscleGroups.cs)
- Phạm vi: Android, single-tenant SQL Server; iOS, tự huấn luyện mô hình AI là Won't — [context.md mục 5.2, 5.4](context.md)
- Không có file `LICENSE` ở gốc repo (ls LICENSE* không có kết quả) — [gốc repo](README.md)
- Tiền lệ: tài sản bên thứ ba được ghi rõ giấy phép (three_js MIT, mô hình CC0) — [context.md dòng 457](context.md)
- Đổi code phải cập nhật context.md mục 7, 8, chạy `flutter analyze`, `flutter test --no-pub`, kiểm asset HTTP 200 bằng playwright-cli — [CLAUDE.md](CLAUDE.md)

### Inferences
- Dữ liệu có giấy phép không rõ hoặc không cho dùng thương mại/phái sinh vẫn có thể rủi ro cho đồ án (dù phi thương mại) vì báo cáo phải ghi nguồn và giấy phép; dữ liệu "scrape" từ trang thương mại (ví dụ ảnh/GIF của bên thứ ba) là rủi ro cao nhất.
- Nhập hàng trăm bài tập mô tả bằng tiếng Anh sẽ trái với giao diện tiếng Việt và quy tắc "mỗi câu có nguồn" của guide; cách an toàn là chỉ lấy tên bài, nhóm cơ, dụng cụ làm danh mục tham khảo, giữ 27 bài có guide làm lõi.
- Điểm "mới so với thị trường" của Fit_Gym hiện nằm ở AI form check trên máy, ảnh pha cơ có nguồn, bản đồ hồi phục; repo ngoài khó tăng điểm ở tiêu chí này nếu chỉ thêm dữ liệu.

### Gaps
- Chưa đọc tài liệu gốc trong `BaoCao/` (PDF/DOC) về quy định dùng mã hoặc dữ liệu bên thứ ba; chỉ có bản tóm tắt trong `context.md` mục 2. `KeHoach3TuanCuoi.pdf` có "nguyên tắc dùng AI" theo context nhưng nội dung chưa đọc.
- Không đọc `graphify-out/GRAPH_REPORT.md` chi tiết (5143 nút, 10094 cạnh, 305 cộng đồng); không cần cho phạm vi này.
