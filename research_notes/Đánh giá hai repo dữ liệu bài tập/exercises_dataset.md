# hasaneyldrm/exercises-dataset: nội dung, nguồn gốc, giấy phép và khả năng dùng cho Fit_Gym

Ngày khảo sát: 2026-12-17. Đọc file qua GitHub API và raw.githubusercontent.com, không clone, không chạy code của repo. Mọi số đếm dưới đây do tôi tự đếm từ `data/exercises.json` (commit HEAD `7455efa`) bằng script Python đọc dữ liệu, trừ khi ghi nguồn khác.

## 1. Repo chứa gì: cây thư mục, định dạng, số bài, schema, bản ghi mẫu

### Takeaway
Repo gồm một file JSON 1.324 bài tập (17,4 MB, có hướng dẫn 10 ngôn ngữ, không có tiếng Việt), 1.324 ảnh JPG 180×180 và 1.324 GIF động 180×180, cùng 2 file HTML công cụ. Schema là kiểu ExerciseDB: `target` + `secondary_muscles` + `body_part` + `equipment`, từ vựng cơ ở mức thô ("pectorals", "delts", "upper back").

### Cited Findings
- Cây thư mục gốc: `.gitignore`, `LICENSE` (1.993 B), `NOTICE.md` (1.595 B), `README.md` (21.331 B), `data/exercises.json` (17.391.530 B), `data/exercises.schema.json` (5.143 B, JSON Schema Draft 2020-12), `images/` (1.324 file .jpg, tổng 8.875.057 B), `videos/` (1.324 file .gif, tổng 128.741.397 B), `index.html` (16.286.069 B, trình duyệt bài tập), `setup.html` (60.024 B, hướng dẫn tạo bảng SQL Server/PostgreSQL/MySQL/SQLite và sinh INSERT). Tổng 2.659 mục trong cây, không bị cắt. — [GitHub API tree](https://api.github.com/repos/hasaneyldrm/exercises-dataset/git/trees/HEAD?recursive=1)
- Tên file media theo mẫu `<id>-<media_id>`, ví dụ `images/0001-2gPfomN.jpg`, `videos/0001-2gPfomN.gif`. — [GitHub API tree](https://api.github.com/repos/hasaneyldrm/exercises-dataset/git/trees/HEAD?recursive=1)
- Số bản ghi: 1.324; id duy nhất, `media_id` duy nhất; id chạy từ "0001" đến "5201" (không liên tục). — [data/exercises.json](https://raw.githubusercontent.com/hasaneyldrm/exercises-dataset/HEAD/data/exercises.json)
- Các trường (có mặt ở cả 1.324 bản ghi): `id`, `name`, `category`, `body_part`, `equipment`, `instructions` (object theo mã ngôn ngữ), `instruction_steps` (mảng bước theo ngôn ngữ), `muscle_group`, `secondary_muscles`, `target`, `image`, `gif_url`, `media_id`, `created_at`, `attribution`. — [data/exercises.json](https://raw.githubusercontent.com/hasaneyldrm/exercises-dataset/HEAD/data/exercises.json); mô tả trường trong [README](https://github.com/hasaneyldrm/exercises-dataset/blob/main/README.md)
- Ngôn ngữ hướng dẫn: en, es, it, tr, ru, zh, hi, pl, ko, fr, đủ 1.324 bản ghi mỗi ngôn ngữ; không có `vi`. — [data/exercises.json](https://raw.githubusercontent.com/hasaneyldrm/exercises-dataset/HEAD/data/exercises.json)
- Có 2 PR thêm tiếng Việt (#53, #72), cả hai đang mở, chưa merge. — [PR #53](https://github.com/hasaneyldrm/exercises-dataset/pull/53), [PR #72](https://github.com/hasaneyldrm/exercises-dataset/pull/72)
- Bản ghi mẫu nguyên văn (id 0001, cắt bớt các ngôn ngữ khác ngoài en):
  ```json
  {"id": "0001", "name": "3/4 sit-up", "category": "waist", "body_part": "waist",
   "equipment": "body weight",
   "instructions": {"en": "Lie flat on your back with your knees bent and feet flat on the ground. Place your hands behind your head with your elbows pointing outwards. Engaging your abs, slowly lift your upper body off the ground, curling forward until your torso is at a 45-degree angle. Pause for a moment at the top, then slowly lower your upper body back down to the starting position. Repeat for the desired number of repetitions."},
   "muscle_group": "hip flexors", "secondary_muscles": ["hip flexors", "lower back"],
   "target": "abs", "image": "images/0001-2gPfomN.jpg", "gif_url": "videos/0001-2gPfomN.gif",
   "media_id": "2gPfomN", "created_at": "2026-03-18T12:31:32.854798+00:00",
   "attribution": "© Gym visual — https://gymvisual.com/"}
  ```
  — [data/exercises.json](https://raw.githubusercontent.com/hasaneyldrm/exercises-dataset/HEAD/data/exercises.json)
- Bản ghi khớp các bài trong Fit_Gym (trích trường chính):
  - `0025` barbell bench press: target `pectorals`, secondary `["triceps","shoulders"]`, equipment `barbell`; instruction_steps.en: "Lie flat on a bench with your feet flat on the ground and your back pressed against the bench." … (5 bước).
  - `0032` barbell deadlift: target `glutes`, secondary `["hamstrings","lower back"]`.
  - `0043` barbell full squat: target `glutes`, secondary `["quadriceps","hamstrings","calves","core"]`; còn có `1461` (back pov) và `1462` (side pov).
  - `0294` dumbbell biceps curl: target `biceps`, secondary `["forearms"]`; `0313` dumbbell hammer curl: target `biceps`, secondary `["forearms"]`.
  - `0027` barbell bent over row: target `upper back`, secondary `["biceps","forearms"]`; `0861` cable seated row: target `upper back`.
  - `0599` lever seated leg curl: target `hamstrings`, secondary `["calves"]`; `0585` lever leg extension: target `quads`.
  - `0085` barbell romanian deadlift và `1459` dumbbell romanian deadlift: target `glutes`, secondary `["hamstrings","lower back"]`.
  - `0334` dumbbell lateral raise: target `delts`, secondary `["traps"]`.
  - `0198` cable pulldown, `2330` cable lat pulldown full range of motion: target `lats`.
  - Không có bản ghi tên chứa "face pull" hay "barbell hip thrust" (chỉ có `3236` "resistance band hip thrusts on knees (female)").
  — [data/exercises.json](https://raw.githubusercontent.com/hasaneyldrm/exercises-dataset/HEAD/data/exercises.json)
- Thống kê body_part: upper arms 292, upper legs 227, back 203, waist 169, chest 163, shoulders 143, lower legs 59, lower arms 37, cardio 29, neck 2 (khớp bảng trong README). — [README](https://github.com/hasaneyldrm/exercises-dataset/blob/main/README.md)
- `setup.html` sinh câu `CREATE TABLE` cho SQL Server và file `.sql` chứa 1.324 câu INSERT ngay trong trình duyệt. — [README](https://github.com/hasaneyldrm/exercises-dataset/blob/main/README.md)

### Inferences
- Với Fit_Gym (27 bài đã tuyển chọn), repo chỉ có ích ở mức tra cứu: gần như mọi bài Compound/Isolation phổ biến đều có bản ghi, nhưng thiếu face pull và barbell hip thrust, và không có tiếng Việt.
- Trường `target` cho bench press là "pectorals", cho squat/deadlift/RDL là "glutes": mức chi tiết thấp hơn khóa cơ của dự án (pectoralisMajor, anteriorDeltoid…) và không có thông tin theo pha Stretch/Mid-range/Contract.

### Gaps
- Không đọc toàn văn `setup.html` và `index.html` (16 MB), chỉ dựa vào mô tả README.
- Không đối chiếu đủ 27 bài của Fit_Gym; chỉ thử khoảng 20 tên bài phổ biến.

## 2. Nguồn gốc dữ liệu và bản quyền phía thượng nguồn

### Takeaway
Dữ liệu và media trùng với ExerciseDB v1: GIF trong repo giống từng byte GIF trên `static.exercisedb.dev`, `media_id` trùng `exerciseId` của ExerciseDB v1. Media thuộc bản quyền Gym visual (Aliaksandr Makatserchyk). Lịch sử git đã bị làm phẳng nên không thấy quá trình thu thập.

### Cited Findings
- README ghi rõ media "© Gym visual" và repo "does not claim ownership of the underlying exercise content or media". — [README](https://github.com/hasaneyldrm/exercises-dataset/blob/main/README.md)
- API ExerciseDB v1 trả về bản ghi `exerciseId: "2gPfomN"`, `name: "3/4 sit-up"`, `gifUrl: "https://static.exercisedb.dev/media/2gPfomN.gif"`, `targetMuscles: ["abdominals"]`, `secondaryMuscles: ["hip flexors","erector spinae"]`, nghĩa là cùng media_id và tên với bản ghi 0001 của repo. Phần text hướng dẫn và nhãn cơ của ExerciseDB v1 hiện tại khác với repo. — [oss.exercisedb.dev/api/v1/exercises/2gPfomN](https://oss.exercisedb.dev/api/v1/exercises/2gPfomN)
- Tôi tải `https://static.exercisedb.dev/media/2gPfomN.gif` (92.828 B, GIF 180×180); git blob hash `0288a1c3fd7e904bda025d63d013d14ba9741e46` trùng hash của `videos/0001-2gPfomN.gif` trong repo. Tương tự `EIeI8Vf.gif` (bench press) và `videos/0025-EIeI8Vf.gif` cùng hash `74ec3cb38a82ed536e9c8398bcfa34d7ebd0d69c`. — [static.exercisedb.dev/media/2gPfomN.gif](https://static.exercisedb.dev/media/2gPfomN.gif), [GitHub API tree](https://api.github.com/repos/hasaneyldrm/exercises-dataset/git/trees/HEAD?recursive=1)
- Dạng id "0001" + tên "3/4 sit-up" + bodyPart "waist" + target "abs" cũng có trong bản ExerciseDB cũ được bán lại trên các chợ API (Zyla Labs liệt kê "3/4 sit-up", target abs, id 1). — [Zyla Labs Exercise Database API](https://zylalabs.com/api-marketplace/health+%26+fitness/exercise+database+api/392)
- Repo ExerciseDB hiện tại (exercisedb-api) ghi giấy phép AGPL-3.0 cho mã nguồn, quảng cáo 11.000+ bài, không có câu nào về quyền sở hữu media trên trang GitHub. — [ExerciseDB/exercisedb-api](https://github.com/ExerciseDB/exercisedb-api)
- Repo tạo ngày 2026-03-18 nhưng commit sớm nhất là `6990c56` ngày 2026-07-08 ("exercises-dataset: 1,324 multilingual gym exercises with media"); toàn bộ 12 commit nằm trong 2026-07-08 đến 2026-07-16. — [GitHub API commits](https://api.github.com/repos/hasaneyldrm/exercises-dataset/commits?per_page=100), [GitHub API repo](https://api.github.com/repos/hasaneyldrm/exercises-dataset)
- Điều khoản Gym visual: "All Media is protected by international copyright laws"; giấy phép thương mại N-CRFL "is granted ONLY for the non-watermarked Media you buy; all the other versions (small watermarked and non-watermarked thumbnails which are visible on the public site) are entirely copyrighted"; "None of our Media may be resold or redistributed by any means … without Aliaksandr Makatserchyk separate written consent"; media đã mua được dùng cho "Android or iOS mobile application (apps)"; bản watermark chỉ được dùng "solely for evaluating/comping". Điều khoản cũng cấm "the use of automated software or other crawling techniques … to retrieve Media". — [Gym visual Terms and Conditions](https://gymvisual.com/content/3-terms-and-conditions-of-use) (WebFetch bị 403; đọc được bằng curl với User-Agent trình duyệt)

### Inferences
- Khả năng cao: tác giả lấy danh mục và media từ ExerciseDB (v1/RapidAPI), rồi viết lại/dịch phần hướng dẫn. Bằng chứng mạnh nhất là GIF trùng từng byte; phần text thì không trùng với ExerciseDB v1 hiện tại nên không kết luận được text là bản sao hay viết lại.
- Tên bài, cách phân loại target/body_part là dữ kiện mô tả, ít rủi ro; phần rủi ro tập trung ở media.

### Gaps
- Không thấy văn bản "written permission" của Gym visual; chỉ có lời khẳng định trong LICENSE/NOTICE. Không xác minh được phạm vi giấy phép đó.
- Không tìm được điều khoản sử dụng (ToS) của ExerciseDB v1 về quyền với text/nhãn cơ (link `dub.sh/exercisedb-api-tos` chưa mở).
- Không biết lịch sử trước 2026-07-08 (README cũ có mục "Disclaimer" về mục đích giáo dục, phi thương mại được nhắc trong issue #3 nhưng tôi không đọc được bản cũ đó).

## 3. LICENSE: phạm vi thực tế với JSON và media

### Takeaway
MIT chỉ phủ code, cấu trúc dữ liệu và text hướng dẫn/bản dịch. Media (ảnh, GIF) bị loại trừ rõ ràng: thuộc Gym visual, phải giữ ghi công, giữ 180×180, và chính repo nói clone repo không cho bạn quyền dùng media. Chủ repo nhiều lần từ chối xác nhận quyền dùng media cho bên thứ ba.

### Cited Findings
- LICENSE: MIT (Copyright (c) 2026 Hasan Emir Yıldırım) kèm mục "MEDIA EXCEPTION": "The MIT license above covers ONLY the code, tooling, dataset structure, and instruction text/translations in this repository. It DOES NOT cover the exercise media in the `images/` and `videos/` directories. That media is © Gym visual … included here with the rights holder's written permission, at 180×180 resolution, and must retain the attribution … Cloning this repository does not grant you any license to the media; obtain your own from Gym visual." — [LICENSE](https://raw.githubusercontent.com/hasaneyldrm/exercises-dataset/HEAD/LICENSE)
- GitHub nhận diện license là "Other" (spdx NOASSERTION). — [GitHub API repo](https://api.github.com/repos/hasaneyldrm/exercises-dataset)
- NOTICE.md: "This repository does not grant you any rights to the media beyond what Gym visual's terms allow — cloning this repo is not a license"; phần dữ liệu (names, categories, body parts, equipment, targets, muscle groups, multilingual instructions) "is released under the MIT License". — [NOTICE.md](https://raw.githubusercontent.com/hasaneyldrm/exercises-dataset/HEAD/NOTICE.md)
- README vẫn mô tả bộ dữ liệu là "for educational and research purposes". — [README](https://github.com/hasaneyldrm/exercises-dataset/blob/main/README.md)
- Issue #96 (dùng GIF trong app Android): chủ repo trả lời "I can't confirm whether that permission extends to commercial use in third-party apps. It's best to contact Gym Visual directly". Issue đã đóng. — [Issue #96](https://github.com/hasaneyldrm/exercises-dataset/issues/96)
- Issue #70 (chạy pose estimation trên GIF, lưu 17 keypoint ra CSV để đánh giá form, phi thương mại): chủ repo trả lời "I'm not in a position to authorize this use … it would be best to contact Gym Visual directly". — [Issue #70](https://github.com/hasaneyldrm/exercises-dataset/issues/70)
- Issue #3 "Copyright issues ?": một người bình luận gọi cách đóng gói này là "copyright trap" vì đưa nguyên repo vào dự án có thể nhận thư luật sư. — [Issue #3](https://github.com/hasaneyldrm/exercises-dataset/issues/3)
- Issue #55 (độ phân giải thấp): người bình luận nhắc rằng upscale bằng AI cũng vi phạm giấy phép, bản phân giải cao phải mua ở gymvisual.com. — [Issue #55](https://github.com/hasaneyldrm/exercises-dataset/issues/55)
- Issue #97 (hỏi dùng phần text MIT cho app trả phí, không dùng media): đang mở, chưa có trả lời trong dữ liệu tôi lấy. — [Issue #97](https://github.com/hasaneyldrm/exercises-dataset/issues/97)

### Inferences
- Phần text (tên, target, secondary, equipment, hướng dẫn) dùng được theo MIT với điều kiện giữ thông báo bản quyền MIT. Lưu ý text có thể bắt nguồn từ ExerciseDB nên tính "sạch" của MIT ở phần text chưa chắc chắn tuyệt đối.
- Media: với đồ án sinh viên phi thương mại, nhúng GIF vào app vẫn là phân phối lại media của Gym visual ngoài repo gốc; giấy phép không cho phép rõ ràng. Cách an toàn: không đóng gói GIF/JPG vào app Fit_Gym; nếu muốn minh họa thì liên hệ Gym visual hoặc tự tạo ảnh (như dự án đang làm).
- Dùng GIF làm đầu vào cho AI form-check (rút keypoint, so khớp mẫu) đúng là trường hợp issue #70 hỏi và không được chủ repo xác nhận; điều khoản Gym visual cấm "disassemble, reverse engineer" với bản watermark và không nêu quyền phái sinh cho bản thumbnail. Không nên dùng.

### Gaps
- Không có văn bản pháp lý Việt Nam hay ý kiến luật sư; nhận định trên chỉ dựa vào câu chữ giấy phép.

## 4. Chất lượng dữ liệu

### Takeaway
Dữ liệu đầy đủ trường, không id trùng, nhưng từ vựng cơ không chuẩn hóa (traps/trapezius, delts/deltoids/shoulders, lats/latissimus dorsi), `muscle_group` chỉ là bản sao phần tử đầu của `secondary_muscles`, có tên trùng, có ít nhất một GIF gắn sai bài, và media chỉ 180×180.

### Cited Findings (tự đếm từ [data/exercises.json](https://raw.githubusercontent.com/hasaneyldrm/exercises-dataset/HEAD/data/exercises.json) trừ khi ghi khác)
- Không có id trùng, không có media_id trùng; `category` luôn bằng `body_part` (0 bản ghi khác nhau) nên một trong hai trường là thừa.
- `muscle_group` bằng `secondary_muscles[0]` ở cả 1.324/1.324 bản ghi, nên đây là trường suy ra, không có thông tin mới.
- 6 tên bài bị trùng (không phân biệt hoa thường): "barbell seated calf raise", "ez barbell spider curl", "lever chest press", "push-up (on stability ball)", "self assisted inverse leg curl", "smith reverse calf raises".
- Không bản ghi nào thiếu `instructions.en`, `.es`, `.fr`, không bản ghi nào có `secondary_muscles` rỗng.
- Số bước `instruction_steps.en`: 5 bước 503 bài, 6 bước 426, 7 bước 221, 4 bước 82, 8 bước 72, 9 bước 15, 11 bước 3, 10 bước 2.
- Biến thể trùng lặp kiểu "v. 2", "(back pov)", "(side pov)", "(male)/(female)", "(with arm blaster)" xuất hiện nhiều, ví dụ `0312` "dumbbell hammer curl v. 2", `1461`/`1462`.
- Equipment có 28 giá trị, gồm cặp gần nghĩa "band" (54) và "resistance band" (7), "barbell" (154) và "olympic barbell" (2), "roller" (8) và "wheel roller" (2).
- Issue #86: GIF của id 0603 "lever shoulder press" thực tế cho thấy landmine squat-to-press; issue đang mở. — [Issue #86](https://github.com/hasaneyldrm/exercises-dataset/issues/86)
- Issue #65 "0002 is not right" đang mở (chưa đọc chi tiết). — [Issue #65](https://github.com/hasaneyldrm/exercises-dataset/issues/65)
- Issue #60: `index.html` chèn text bài tập vào DOM bằng `innerHTML` không escape (một PR sửa #61 đã đóng). — [Issue #60](https://github.com/hasaneyldrm/exercises-dataset/issues/60)
- Kiểm tra HTTP 4 file media trên raw.githubusercontent.com: `videos/0025-EIeI8Vf.gif` 200 (124.389 B), `images/0025-EIeI8Vf.jpg` 200 (8.810 B), `videos/0032-ila4NZS.gif` 200 (83.236 B), `images/0001-2gPfomN.jpg` 200 (6.108 B). Đọc header: cả JPG và GIF đều 180×180; GIF 0025 và 0032 có khoảng 12 khung hình (đếm Graphic Control Extension). Media nằm trong repo nên đường dẫn là tương đối, không phụ thuộc host ngoài. — [raw videos/0025-EIeI8Vf.gif](https://raw.githubusercontent.com/hasaneyldrm/exercises-dataset/HEAD/videos/0025-EIeI8Vf.gif)
- Ngôn ngữ dữ liệu: tên bài, target, equipment chỉ có tiếng Anh, viết thường; chỉ phần hướng dẫn có bản dịch.

### Inferences
- 180×180 và khoảng 12 khung hình là quá thô để làm mẫu chuẩn cho AI form-check hoặc ảnh pha cơ Stretch/Mid-range/Contract trên màn hình điện thoại hiện đại.
- Nếu nhập vào SQL Server, cần bảng ánh xạ để gộp các nhãn cơ đồng nghĩa trước khi dùng làm khóa ngoại.

### Gaps
- Chỉ kiểm 4 file media; không quét hết 2.648 file. Không chạy kiểm tra chính tả toàn bộ text.

## 5. Mức độ hoạt động của repo

### Takeaway
Repo rất nổi (24.514 sao, 3.148 fork) nhưng chỉ 12 commit, 4 người đóng góp, commit cuối 2026-07-16; nhiều PR dịch thuật đang treo.

### Cited Findings
- stargazers 24.514, forks 3.148, open_issues_count 54 (gồm cả PR), topics: dataset, exercise-database, exercises, fitness, fitness-app, gym, json, logpress, react-native, workout; created_at 2026-03-18, pushed_at 2026-07-16T06:50:42Z. — [GitHub API repo](https://api.github.com/repos/hasaneyldrm/exercises-dataset)
- 12 commit; người đóng góp: hasaneyldrm 7, umutcakirai 3, sarisen 1, yazmorukyaz 1. — [GitHub API commits](https://api.github.com/repos/hasaneyldrm/exercises-dataset/commits?per_page=100), [GitHub API contributors](https://api.github.com/repos/hasaneyldrm/exercises-dataset/contributors)
- Issue/PR mới nhất #100 (2026-12-08, PR Uzbek) đang mở; PR #94 "Revert 'Add French (fr) exercise instructions'" đã đóng; tiếng Pháp vẫn có trong dữ liệu HEAD. — [GitHub API issues](https://api.github.com/repos/hasaneyldrm/exercises-dataset/issues?state=all&per_page=50)
- Repo là lớp dữ liệu của app LogPress của cùng tác giả. — [README](https://github.com/hasaneyldrm/exercises-dataset/blob/main/README.md)

### Inferences
- Số sao cao không phản ánh độ chín của dữ liệu; nhánh main không đổi từ tháng 7/2026, các lỗi dữ liệu báo cáo (như #86) chưa được sửa.

### Gaps
- Không xem lịch sử sao theo thời gian.

## 6. Hệ phân loại cơ (để so với khóa của Fit_Gym)

### Takeaway
`target` có 19 giá trị ở mức nhóm cơ; `secondary_muscles` có 40 giá trị, lẫn tên nhóm, tên cơ, vùng cơ thể. Không có tách đầu cơ (anterior/lateral deltoid, long/short head) như khóa của Fit_Gym.

### Cited Findings (tự đếm từ [data/exercises.json](https://raw.githubusercontent.com/hasaneyldrm/exercises-dataset/HEAD/data/exercises.json))
- `target` (19): abs 169, pectorals 158, biceps 151, glutes 144, delts 143, triceps 141, upper back 88, lats 81, calves 59, quads 44, forearms 37, cardiovascular system 29, hamstrings 28, spine 19, traps 15, adductors 6, serratus anterior 5, abductors 5, levator scapulae 2.
- `secondary_muscles` (40): shoulders 400, hamstrings 289, forearms 277, triceps 268, biceps 194, quadriceps 161, calves 147, glutes 136, core 94, chest 91, hip flexors 77, obliques 72, lower back 71, rhomboids 54, trapezius 47, upper back 37, traps 33, deltoids 28, rear deltoids 20, brachialis 14, back 11, ankles 11, feet 8, rotator cuff 6, latissimus dorsi 5, ankle stabilizers 4, soleus 4, wrists 3, upper chest 3, wrist flexors 2, wrist extensors 2, abdominals 2, sternocleidomastoid 2, hands 2, groin 1, grip muscles 1, lower abs 1, lats 1, inner thighs 1, shins 1.
- `muscle_group` (29 giá trị) là tập con của secondary (xem mục 4).
- `equipment` (28): body weight 325, dumbbell 294, cable 157, barbell 154, leverage machine 81, band 54, smith machine 48, kettlebell 41, weighted 36, stability ball 28, ez barbell 23, assisted 15, sled machine 15, medicine ball 13, rope 10, roller 8, resistance band 7, bosu ball 3, olympic barbell 2, wheel roller 2, upper body ergometer 1, skierg machine 1, hammer 1, stationary bike 1, tire 1, trap bar 1, elliptical machine 1, stepmill machine 1.

### Inferences
- Ánh xạ sang khóa Fit_Gym chỉ đi được một chiều thô: pectorals → pectoralisMajor; lats/latissimus dorsi → latissimusDorsi; delts/shoulders/deltoids → không xác định được anteriorDeltoid hay lateral/rear (chỉ "rear deltoids" 20 lần là rõ đầu cơ); brachioradialis không xuất hiện, chỉ có "forearms" và "brachialis". Dữ liệu này không thay được bảng cơ sinh học 27 bài hiện có, nhiều nhất dùng để đối chiếu chéo.
- Nhóm đồng nghĩa cần gộp nếu nhập: {traps, trapezius}, {delts, deltoids, shoulders}, {lats, latissimus dorsi}, {abs, abdominals}, {quads, quadriceps}, {chest, pectorals}.

### Gaps
- Không so khớp tự động với file khóa cơ của Fit_Gym (`tools/visuals/phase_targets.json`, `docs/exercise-guides/guides.json`) vì nằm ngoài phạm vi nhiệm vụ này.
