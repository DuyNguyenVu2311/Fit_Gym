# openGym (DuarteSantos8/openGym): kiến trúc, tính năng, dữ liệu và giấy phép

Ghi chú: mọi số liệu lấy ngày 2026-12-17 qua api.github.com và raw.githubusercontent.com (nhánh `main`). Không clone, không chạy mã. R = `https://raw.githubusercontent.com/DuarteSantos8/openGym/main`.

## 1. Tech stack, cấu trúc thư mục, tính năng chính, mô hình dữ liệu

### Takeaway
openGym là app theo dõi tập gym tự host (React 19 + Vite PWA, bọc thành app iOS/Android bằng Capacitor, API Node `node:http` thuần, lưu một file JSON cho mỗi hồ sơ, không có CSDL quan hệ). Phạm vi rất rộng (kế hoạch tập, log set, progression 12 rule, 1RM, plate math, warm-up tự sinh, bản đồ cơ/recovery, đồng hồ, sync), nhưng mô hình dữ liệu là document JSON, khác hẳn hướng SQL Server 3NF của Fit_Gym.

### Cited Findings
- Mô tả repo: "Open-source gym & body-weight tracker, now in the App Store (iPhone + Apple Watch) and as an Android APK. Plan routines, log workouts, see which muscles are trained, import from Strong/Hevy/FitNotes." — [GitHub API repo](https://api.github.com/repos/DuarteSantos8/openGym)
- `frontend/` là React 19 + Vite (React Router, Zustand); `api/` là `node:http` thuần với 3 dependency (`@simplewebauthn/server`, `web-push`, `undici`); "Everything is stored as JSON under `./data`"; `web/` là nginx phục vụ frontend và proxy `/api`. — [README.md](https://github.com/DuarteSantos8/openGym/blob/main/README.md)
- Dữ liệu: `db.json` (hồ sơ + public passkey), `state-<uid>.json` (kế hoạch, workout, cân nặng, settings của mỗi user), `audit.log`, `secret`. — [README.md](https://github.com/DuarteSantos8/openGym/blob/main/README.md)
- Roadmap "Later: database storage": chuyển từ một file JSON mỗi hồ sơ sang CSDL (#191), "embedded by default", Postgres/SQLite là tuỳ chọn; gọi là "the one compatibility break". — [ROADMAP.md](https://github.com/DuarteSantos8/openGym/blob/main/ROADMAP.md)
- Dependency frontend (`frontend/package.json`, version 1.4.7): Capacitor 8 (app, filesystem, local-notifications, share, splash-screen, secure-storage), `@capacitor-mlkit/barcode-scanning`, `jsqr`, `lean-qr`, `leaflet`, `react` 19, `react-router-dom` 7, `zustand` 5. — [frontend/package.json](R/frontend/package.json)
- Ngôn ngữ theo byte (GitHub): JavaScript ~31,8 MB (phần lớn là `exercises-data.js` 1,19 MB và locale), Swift ~1,1 MB, TypeScript ~1,0 MB, Kotlin ~0,64 MB, Java ~0,62 MB, Monkey C (Garmin) ~0,26 MB, Python ~0,1 MB. — [GitHub API languages](https://api.github.com/repos/DuarteSantos8/openGym/languages)
- Thư mục gốc (đếm file trong cây git, 23.109 file): `catalogue/` 19.702, `frontend/` 2.592, `api/` 268, `fastlane/` 126, `website/` 96, `watch-zepp/` 66, `scripts/` 61, `docs/` 49, `mcp/` 33, `routines/` 23, `helm/` 16, `kubernetes/` 6. — [Git tree API](https://api.github.com/repos/DuarteSantos8/openGym/git/trees/HEAD?recursive=1)
- Tính năng Planning (README): routine theo thứ trong tuần hoặc rotation A/B/C; 4 starter plan (Push/Pull/Legs, Upper/Lower, Full Body, 5×5); body map nhỏ trên mỗi buổi; supersets, warm-up sets, drop sets, rest-pause, bài theo thời gian (plank, hang, carry), cardio theo thời gian/tốc độ, rest time theo bài, deload có kế hoạch; bài tự tạo với ảnh/GIF/video (xoá dữ liệu vị trí trước khi upload). — [README.md](https://github.com/DuarteSantos8/openGym/blob/main/README.md)
- Tính năng Training: buổi tập tự bắt đầu, tạ điền sẵn từ lần trước, rest timer giữa set, phát hiện PR khi đang tập; cột effort RIR hoặc RPE có màu và một câu giải thích mỗi mức; plate math cho barbell, EZ bar, trap bar, Smith từ số đĩa người dùng có; mỗi gym có bộ đĩa/tạ đơn/máy riêng; bài bodyweight không tính tải (thêm dip belt); reps theo từng bên; màn hình không tắt khi tập; bài dự phòng khi máy bị chiếm; volume chạy trực tiếp. — [README.md](https://github.com/DuarteSantos8/openGym/blob/main/README.md)
- Tính năng Progress: rule progression theo routine hoặc theo bài (linear, Greyskull LP, double, triple, thêm thời gian), "missed reps never add load, stalls trigger a deload"; 1RM ước tính có đường cong; Structural Balance (Poliquin, Thibaudeau, ATG); heatmap 1 năm; muscle map 3 chế độ (volume, đang phục hồi, chưa tập); biểu đồ cân nặng với đường mục tiêu; ảnh tiến độ before/after; sửa workout đã lưu và tính lại PR. — [README.md](https://github.com/DuarteSantos8/openGym/blob/main/README.md)
- Tài khoản/sync: passkey (Face ID/Touch ID), password tuỳ chọn, ghép thiết bị bằng mã một lần hoặc QR; hai thiết bị sửa cùng lúc được "merge field by field". Cơ chế: mỗi hồ sơ là một document có server revision; thiết bị gửi revision đã thấy, server từ chối nếu có ghi xen giữa và trả document hiện tại để thiết bị merge lại; mỗi thay đổi có timestamp riêng tới từng field; offline thì hiện banner, không bỏ dữ liệu chưa lên server. — [README.md](https://github.com/DuarteSantos8/openGym/blob/main/README.md)
- Import FitNotes, Strong, Hevy, Anneal, Apple Health; export JSON/CSV; in plan ra PDF; 27 ngôn ngữ giao diện; app iPhone/iPad/Android chạy độc lập hoặc nối server; Apple Watch, Wear OS (beta), Garmin, Zepp; AI coach tuỳ chọn (Anthropic/OpenAI/Gemini/Ollama), MCP server; Modules bật/tắt từng phần app. — [README.md](https://github.com/DuarteSantos8/openGym/blob/main/README.md)
- Có tính năng "gym check-in": lưu mã thẻ hội viên, hiển thị dạng QR/barcode trên điện thoại, nhập bằng ảnh hoặc quét camera (lean-qr MIT, jsQR Apache-2.0, ML Kit plugin Apache-2.0; barcode Code128/Code39/EAN/UPC do openGym tự viết trong `frontend/src/lib/barcode.js`). — [NOTICE.md](https://github.com/DuarteSantos8/openGym/blob/main/NOTICE.md)
- Có module Trainers/Gyms (tắt mặc định, `TRAINERS=on`): vai trò Owner/Admin, Gym lead, Trainer, Free trainer, Member; quyền theo từng quan hệ; hội viên tự cấp quyền theo danh mục (metrics, workouts, plans, bodyweight, measurements, photos, notes, nutrition) với mức Off/See/Suggest/Change directly; gym join code. — [docs/TRAINERS.md](https://github.com/DuarteSantos8/openGym/blob/main/docs/TRAINERS.md)
- Mô hình dữ liệu (TypeScript, `frontend/src/types/model.ts`):
  - `SetRow`: `w` (kg/lb, null nếu bodyweight), `r`, `sec`, `m` (mét), `done`, `phase` ('work' | 'warmup'), `type` ('straight' | 'dropset' | 'restpause'), `drops[]`, `clusters[]`, `rir`, `rpe`, `failure`, `sides {L,R}`, `min`, `speed`, `km`, `max` (AMRAP của pyramid), `edited`, `weightOrigin`.
  - `Entry` (một bài trong buổi): `id` (id catalogue), `sets[]`, `note`, `target`, `planned` (routine yêu cầu gì lúc dựng buổi), `rid`, `noProg`, `sg` (superset id).
  - `Workout`: `id`, `d` (ngày ISO), `start`, `end`, `name`, `bw` (cân nặng hôm đó), `routineIds[]`, `note`, `tz`, `entries[]`, `vol`, `prs[]` (bài lập kỷ lục), `excludeFromProgression`.
  - `RoutineSlot`: `id`, `sets`, `reps`, `repsMin`, `setsMax`, `sec`, `m`, `note`. `Routine`: `id`, `name`, `ex[]`, `folder`, `prog` (rule progression mặc định), `note`.
  - `State` (document hồ sơ): `unit`, `weekStart`, `workouts[]`, `routines[]`, `week` (thứ → routine ids), `dayPlan` (ghi đè theo ngày), `active`, `oneRmFormula`, `progDefault`, `restSec`, `barWeights`, `plates`, `dumbbells`, `stackWeights`, `exWeights`, `bodyweight[]`, `effort` ('rir'|'rpe'|'none'), `warmupEffort`, `volumeWarmups`, ...
  — [frontend/src/types/model.ts](https://github.com/DuarteSantos8/openGym/blob/main/frontend/src/types/model.ts)
- Nguyên tắc thiết kế progression: "Everything here is a pure function of the workout history. Nothing writes back into a finished workout ... the next prescription is *derived* from it every time"; set không tick hoặc thiếu reps = miss. — [frontend/src/lib/progression.ts](https://github.com/DuarteSantos8/openGym/blob/main/frontend/src/lib/progression.ts)

### Inferences
- Mô hình `Workout → Entry → SetRow` và `Routine → RoutineSlot` ánh xạ trực tiếp sang bảng quan hệ (PhienTap, ChiTietBaiTap, SetTap, KeHoach, KeHoachBaiTap). Fit_Gym có thể học tên/ý nghĩa field (phase warm-up/work, RIR/RPE, `planned` lưu snapshot mục tiêu lúc dựng buổi, `prs`) mà không chép mã: ý tưởng và cấu trúc dữ liệu chức năng không được bảo hộ như mã nguồn.
- Lưu JSON một file mỗi hồ sơ là điểm yếu theo chính roadmap của họ; với đồ án HTTT, SQL Server 3NF + ràng buộc toàn vẹn là lợi thế cần giữ, không nên bắt chước.
- Tính năng check-in của openGym chỉ là "ví thẻ" (lưu mã thẻ phòng gym khác để quẹt), không phải hệ thống quản lý check-in phía phòng gym như Fit_Gym. Không có quản lý gói tập, thanh toán, hội viên theo nghĩa nghiệp vụ.

### Gaps
- Không đọc `docs/ARCHITECTURE.md`, `api/openapi.yaml` đầy đủ; danh sách endpoint chi tiết chưa kiểm.
- Không mở bản demo (https://opengym.ch/demo/) để xem giao diện thật.

## 2. Dữ liệu bài tập: nguồn, số lượng, field, media, giấy phép

### Takeaway
Catalogue có 6.554 file JSON (id 0001 đến 6554; README nói "over 5,600"/"5,632 exercises", chênh lệch có thể do bản biến thể nữ `femaleVariant`, chưa kiểm). Text: 1.324 bài gốc từ ExerciseDB v1 qua hasaneyldrm/exercises-dataset (MIT), phần còn lại do openGym viết (AGPL). Ảnh/clip là của Gym visual, cấp phép riêng cho openGym, cấm dùng lại và cấm đưa vào AI.

### Cited Findings
- Cây git có 6.554 file `catalogue/exercises/<id>.json`, 6.554 `catalogue/media/still/<id>.webp`, 6.554 `catalogue/media/clip/<id>.mp4`, 25 file `catalogue/i18n/<lang>.json`. — [Git tree API](https://api.github.com/repos/DuarteSantos8/openGym/git/trees/HEAD?recursive=1)
- README: "a library of over 5,600 exercises with animated demos"; roadmap v1.4.0: "A new exercise database with 5,632 exercises". — [README.md](https://github.com/DuarteSantos8/openGym/blob/main/README.md)
- Field mỗi bài: `id`, `name` (chữ thường, thiết bị đứng trước), `bodyPart`, `equipment`, `target`, `secondaryMuscles[]`, `category`, `description` (1–2 câu), `instructions` (4–7 bước); tuỳ chọn `hold`, `side`, `assisted`, `track: "distance"`, `needs` (["bench"], ["pull-up bar"]), `machineKind` (bắt buộc với máy), `muscleMap` (trọng số 0–1), `femaleVariant`/`variantOf`, `textSource`. Từ vựng hợp lệ nằm trong `scripts/catalogue/validate.mjs`. Id "never changed, reused or deleted". — [catalogue/README.md](https://github.com/DuarteSantos8/openGym/blob/main/catalogue/README.md)
- Ví dụ `0001.json` "3/4 sit-up": bodyPart waist, equipment body weight, target abs, secondary hip flexors + lower back, category calisthenics, `femaleVariant: "2476"`, `textSource: "exercisedb"`. `6554.json` "glute ham sit up": `machineKind: "back-extension"`, `textSource: "opengym"`. — [catalogue/exercises/0001.json](https://github.com/DuarteSantos8/openGym/blob/main/catalogue/exercises/0001.json), [6554.json](https://github.com/DuarteSantos8/openGym/blob/main/catalogue/exercises/6554.json)
- Nguồn text: "Entries marked `"textSource": "exercisedb"` (the 1,324 exercises openGym shipped before v1.4.0) keep names, muscles and instructions that originate from ExerciseDB v1 by AscendAPI and reached openGym through hasaneyldrm/exercises-dataset, under the MIT licence ... Everything else in the catalogue (the newer exercises, every description, the muscle-map corrections and all translations) was written for openGym and is covered by openGym's AGPL." MIT copyright ghi "Copyright (c) 2026 Hasan Emir Yıldırım". — [NOTICE.md](https://github.com/DuarteSantos8/openGym/blob/main/NOTICE.md)
- Quy tắc đóng góp: "Write it yourself. Don't copy names, descriptions or steps from other apps, websites, books or datasets". — [catalogue/README.md](https://github.com/DuarteSantos8/openGym/blob/main/catalogue/README.md)
- Media: "The stills and animations are © Aliaksandr Makatserchyk, Gym visual, licensed for use in openGym only: 180 px in this repository and on self-hosted servers, larger only inside the app packages. A non-commercial fork may keep them unmodified with the notice; anything else needs your own licence from gymvisual.com." — [README.md](https://github.com/DuarteSantos8/openGym/blob/main/README.md)
- Nguyên văn thông báo: "NOTICE TO DEVELOPERS: The exercise animations included in this project are provided strictly for use within the openGym application. Third parties have no rights to reuse, extract, or integrate these media assets into independent apps, websites, or commercial products. To use these animations for your own software, you must obtain a license directly from gymvisual.com." — [NOTICE.md](https://github.com/DuarteSantos8/openGym/blob/main/NOTICE.md), [catalogue/media/NOTICE.md](https://github.com/DuarteSantos8/openGym/blob/main/catalogue/media/NOTICE.md)
- "There is no public API, CDN or downloadable media pack. Don't hotlink the files or copy them out of this repository or a running instance." và "The media may not be used to train, prompt or feed any AI system, or as a basis for generated images, animations or video." — [NOTICE.md](https://github.com/DuarteSantos8/openGym/blob/main/NOTICE.md)
- Bản dịch tên/hướng dẫn bài tập có 25 ngôn ngữ: `ar bn ca cs da de es fa fi fr hi hu it ja ko pl pt pt-BR ru sv th tr uk zh zh-TW` — không có tiếng Việt. Tuy vậy giao diện app có `frontend/src/locales/vi.js` (565 KB) và chuỗi watch `vi.lproj`. — [catalogue/README.md](https://github.com/DuarteSantos8/openGym/blob/main/catalogue/README.md); [Git tree API](https://api.github.com/repos/DuarteSantos8/openGym/git/trees/HEAD?recursive=1)
- Bản dịch pt-BR được ghi là tạo với hỗ trợ của OpenAI Codex và Claude Code. — [NOTICE.md](https://github.com/DuarteSantos8/openGym/blob/main/NOTICE.md)

### Inferences
- Phần duy nhất của catalogue an toàn để lấy là text của 1.324 bài `textSource: "exercisedb"` (MIT, cần giữ thông báo bản quyền MIT). Nhưng lấy thẳng từ hasaneyldrm/exercises-dataset (nguồn gốc) sạch hơn lấy qua openGym, vì bản trong openGym đã bị sửa và `description` + chỉnh muscle-map ở mọi entry là AGPL ("every description ... was written for openGym").
- Ảnh/clip Gym visual: không được dùng cho Fit_Gym dưới bất kỳ hình thức nào (kể cả làm tham chiếu cho Gemini/AI sinh ảnh pha cơ), vì thông báo cấm rõ "feed any AI system" và "basis for generated images". Fit_Gym đang sinh ảnh pha cơ bằng Gemini, nên điều này đặc biệt quan trọng.
- `vi.js` là bản dịch giao diện thuộc AGPL; có thể đọc để tham khảo thuật ngữ, không chép nguyên văn.
- Ý tưởng field `machineKind`, `needs`, `hold`, `side`, `assisted`, `track` là gợi ý tốt cho bảng BaiTap của Fit_Gym (lọc theo thiết bị phòng gym có, bài một bên, bài giữ thời gian). Đây là ý tưởng thiết kế dữ liệu, tự định nghĩa lại cột thì không vướng giấy phép.

### Gaps
- Chưa xác minh vì sao 6.554 id khác con số 5.632 (giả thuyết: biến thể nữ `femaleVariant`/`variantOf` làm tăng số file).
- Chưa đếm số entry `textSource: "exercisedb"` trực tiếp (dựa vào con số 1.324 trong NOTICE.md).
- Chưa đọc Terms & Conditions của gymvisual.com.

## 3. LICENSE và nghĩa vụ khi dùng lại

### Takeaway
Mã nguồn openGym là AGPL-3.0 (copyleft mạnh, áp cả khi chạy dịch vụ mạng). Có CLA cho phép tác giả cấp lại giấy phép thương mại. Thành phần bên thứ ba: MuscleMap (MIT), ExerciseDB text qua hasaneyldrm (MIT), lean-qr (MIT), jsQR và ML Kit plugin (Apache-2.0), Garmin SDK (đóng), media Gym visual (độc quyền). Với đồ án Fit_Gym: an toàn là học ý tưởng/thuật toán công khai và lấy dữ liệu MIT từ nguồn gốc; không an toàn là chép mã AGPL vào Flutter/.NET hay dùng media.

### Cited Findings
- License repo: `AGPL-3.0` (GNU Affero General Public License v3.0). — [GitHub API repo](https://api.github.com/repos/DuarteSantos8/openGym), [LICENSE](https://github.com/DuarteSantos8/openGym/blob/main/LICENSE)
- "You can self-host, use, modify and share it; if you run a modified version as a network service, you have to offer that version's source under the same license." — [README.md](https://github.com/DuarteSantos8/openGym/blob/main/README.md)
- Ngoại lệ App Store (AGPL §7): chỉ áp cho bản build do Duarte Santos phát hành, "does not extend to forks, modified versions or builds published by anyone else". — [NOTICE.md](https://github.com/DuarteSantos8/openGym/blob/main/NOTICE.md)
- CLA: người đóng góp cấp quyền cho maintainer cấp phép lại "under any terms, including ... proprietary or commercial licences"; mọi bản đã phát hành AGPL vẫn AGPL; luật Thuỵ Sĩ. — [CLA.md](https://github.com/DuarteSantos8/openGym/blob/main/CLA.md)
- Body diagram từ MuscleMap (Melih Colpan), MIT; QR `lean-qr` MIT; `jsQR` Apache-2.0; `@capacitor-mlkit/barcode-scanning` Apache-2.0; Garmin Connect IQ Mobile SDK "not open source" và không nằm trong repo. — [NOTICE.md](https://github.com/DuarteSantos8/openGym/blob/main/NOTICE.md)

### Inferences
- Nếu chép (hoặc dịch nguyên logic theo từng dòng sang Dart/C#) mã openGym vào Fit_Gym, Fit_Gym trở thành tác phẩm phái sinh AGPL: phải công bố toàn bộ mã nguồn Fit_Gym (cả API .NET nếu phục vụ qua mạng) dưới AGPL, giữ thông báo bản quyền. Với đồ án trường, điều này không bị cấm nhưng ràng buộc mọi hướng thương mại về sau (memory người dùng có hướng deploy domain riêng), và gây rủi ro đạo văn nếu không ghi nguồn.
- Công thức 1RM (Epley, Brzycki, ...), quy tắc double progression, Greyskull, Wendler 5/3/1 là kiến thức công khai trong sách/bài báo; tự viết lại từ nguồn gốc (và trích IEEE nguồn gốc) thì không vướng AGPL. Hằng số và trọng số ensemble riêng của openGym (ví dụ bảng WEIGHTS trong `onerm.ts`, `FATIGUE_SETS_PER_UNIT = 8`) là lựa chọn của tác giả; nếu dùng nên tự lập luận lại hoặc ghi rõ tham khảo openGym.
- An toàn: ý tưởng UX, tên field, quy trình nghiệp vụ; dữ liệu MIT (lấy từ hasaneyldrm/MuscleMap gốc, giữ license). Không an toàn: mã AGPL, `description`/bản dịch/chỉnh muscle-map của openGym (AGPL), media Gym visual (độc quyền, cấm AI).
- Đây là phân tích giấy phép đọc từ văn bản repo, không phải tư vấn pháp lý.

### Gaps
- Chưa đọc toàn văn LICENSE (34.523 byte; GitHub nhận dạng là AGPL-3.0 chuẩn).
- Chưa kiểm license riêng của repo MuscleMap gốc (dựa vào bản MIT được trích trong NOTICE.md).

## 4. Muscle map / body diagram

### Takeaway
Body map là SVG path chuyển từ MuscleMap (MIT, Swift), 4 view (nam/nữ × trước/sau), 21 vùng cơ, tách 3 đầu delt từ v1.4.5 và lats tách khỏi upper back; sub-group như "upper-abs", "front-deltoid" của MuscleMap bị bỏ. Trọng số cơ 0–1, cơ phụ tính 0,4 trong mô hình mệt mỏi.

### Cited Findings
- `body-paths.js`: "Converted from MuscleMap by Melih Colpan (MIT) ... Four views (male/female × front/back), each a viewBox plus one path list per body part"; head, hair, neck, hands, feet, knees, ankles chỉ là silhouette; "MuscleMap's sub-groups (upper-abs, lower-chest, outer-quad, front-deltoid …) are dropped: the exercise dataset resolves to whole muscles, so shading a sub-region would imply a precision the data does not have"; ~90 KB, import động; "Generated — do not hand-edit". — [frontend/src/lib/body-paths.js](https://github.com/DuarteSantos8/openGym/blob/main/frontend/src/lib/body-paths.js)
- NOTICE: path chuyển sang JSON module, "its sub-group shapes were dropped, and nothing else about the artwork was changed"; MIT "Copyright (c) 2026 Melih Colpan". Repo gốc: https://github.com/melihcolpan/MuscleMap. — [NOTICE.md](https://github.com/DuarteSantos8/openGym/blob/main/NOTICE.md)
- Danh sách cơ vẽ được (`MUSCLES`): trapezius, front-delts, side-delts, rear-delts, chest, lats, upper-back, serratus, biceps, triceps, forearm, abs, obliques, lower-back, gluteal, quadriceps, hamstring, adductors, hip-flexors, calves, tibialis (21 vùng). — [frontend/src/lib/muscles.ts](https://github.com/DuarteSantos8/openGym/blob/main/frontend/src/lib/muscles.ts)
- "Since 1.4.5 the shoulder is three heads (front, side, rear delts, #638) and the lats are their own muscle"; "shoulders" chung = `deltoids` chia trọng số `front-delts 1, side-delts 0.6, rear-delts 0.4`; có `MUSCLE_MODEL = 2` và bảng `LEGACY` để đọc dữ liệu cũ. — [frontend/src/lib/muscles.ts](https://github.com/DuarteSantos8/openGym/blob/main/frontend/src/lib/muscles.ts)
- Bảng `ALIAS` gom tên tự do của dataset: pectorals→chest, quads→quadriceps, "latissimus dorsi"→lats, rhomboids→upper-back, brachialis→biceps, soleus→calves, "rotator cuff"→rear-delts, abductors→gluteal; hands/feet/ankles→null (bỏ, không đoán). — [frontend/src/lib/muscles.ts](https://github.com/DuarteSantos8/openGym/blob/main/frontend/src/lib/muscles.ts)
- Recovery: "Fatigue stimulus in effective hard sets, not tonnage"; một buổi đầy đủ ~8 hard set = 1,0; "secondary movers count 0.4"; trần 12 set/buổi/cơ; cửa sổ acute 7 ngày, chronic 28 ngày; set xa failure vẫn tính tối thiểu 0,3. — [frontend/src/lib/recovery.ts](https://github.com/DuarteSantos8/openGym/blob/main/frontend/src/lib/recovery.ts)
- Muscle map có 3 chế độ: volume, đang phục hồi, chưa tập. — [README.md](https://github.com/DuarteSantos8/openGym/blob/main/README.md)

### Inferences
- Fit_Gym tô màu ảnh pha cơ đỏ = primary, cam = secondary và đã tách "working head" của delt/trap (commit 59bcf4e). openGym cũng tách 3 đầu delt nhưng ở mức body map SVG chứ không ở ảnh từng pha; độ chi tiết của Fit_Gym (theo pha Stretch/Mid-range/Contract) cao hơn, openGym rộng hơn (thống kê theo tuần).
- Nếu Fit_Gym muốn body map SVG (ví dụ màn "cơ đã tập tuần này"), nên lấy thẳng MuscleMap gốc (MIT) thay vì `body-paths.js` của openGym: file đó cũng giữ MIT theo NOTICE, nhưng nằm trong repo AGPL, lấy từ gốc thì nguồn rõ hơn. Trong Flutter có thể vẽ bằng `flutter_svg` hoặc `CustomPainter` với path data.
- Bảng ALIAS là ý tưởng hữu ích nếu Fit_Gym nhập dữ liệu ExerciseDB: chuẩn hoá tên cơ tự do về danh mục cơ cố định (một bảng tra trong SQL Server).

### Gaps
- Chưa kiểm repo MuscleMap gốc (số vùng, có sub-group delt nào dùng được cho Fit_Gym, phiên bản Flutter/SVG có sẵn không).

## 5. Ý tưởng UX/kỹ thuật đáng học (kèm file)

### Takeaway
Giá trị lớn nhất của openGym với Fit_Gym là ý tưởng nghiệp vụ tập luyện được viết thành pure function có test: progression tự giải thích lý do, 1RM nhiều công thức có trần reps, warm-up tự sinh theo đĩa thực có, plate math, mô hình mệt mỏi theo hard set. Học ý tưởng, tự cài lại trong .NET/Dart.

### Cited Findings
- Progression: 12 policy `off, linear, greyskull, double, steady, triple, undulating, density, ladder, time, wendler, accumulation`, mỗi policy có mô tả người dùng đọc được (ví dụ double: "Work up through a rep range at the same weight. Reach the top of the range in every set and the weight goes up, reps back to the bottom."); deload `DELOAD_FACTOR = 0.9`, `DELOAD_AFTER` linear 3 lần trượt, greyskull 1; `MAX_BW_SETS = 6` cho bài bodyweight; trọng lượng snap theo bước tạ (`snapWeight`, `addStep`). "The rule that applies is always visible in the app, together with the reason it picked this weight". — [frontend/src/lib/progression.ts](https://github.com/DuarteSantos8/openGym/blob/main/frontend/src/lib/progression.ts)
- 1RM: 7 công thức (Epley mặc định `w*(1+r/30)`, Brzycki `w*36/(37-r)`, Lombardi, O'Conner, Mayhew, Wathan, Lander) + ensemble có trọng số + bảng RIR %1RM (RTS, Mike Tuchscherer); `REP_CAP = 12` ("Refusing to guess beats printing a fantasy"), `WEIGHTED_REP_CAP = 15`. — [frontend/src/lib/onerm.ts](https://github.com/DuarteSantos8/openGym/blob/main/frontend/src/lib/onerm.ts)
- Warm-up tự sinh: chế độ `off | compounds | all`, slot `auto | own | none`; "a heavy squat gets the bar for ten and three climbing sets, a medium press two, a light curl one, a 6 kg raise none"; mỗi bậc làm tròn xuống theo đĩa/tạ đơn/stack máy của gym đang dùng; bậc nhớ % để tự co giãn khi tạ làm việc thay đổi. — [frontend/src/lib/warmup-ramp.js](https://github.com/DuarteSantos8/openGym/blob/main/frontend/src/lib/warmup-ramp.js)
- Plate math: tính đĩa mỗi bên từ inventory `S.plates` (số cặp mỗi loại, theo đơn vị), mặc định 6 cặp mỗi loại; chỉ là hiển thị, log vẫn lưu tổng tạ. — [frontend/src/lib/plates.ts](https://github.com/DuarteSantos8/openGym/blob/main/frontend/src/lib/plates.ts)
- Các module khác có trong `frontend/src/lib/`: `rest-alert.js`, `rest-next.js` (rest timer), `set-records.js` (PR), `deload-cycle.js`, `structuralBalance.js`, `pyramid.js`, `supersetFlow.js`, `exercise-substitutes.js`, `similar-exercises.js`, `calculators.js`, `tempo.js`, `form-insights.js`, `checkin-reminder.js`, `gym-reminder.js`, `strength-level.js`, `relative-strength.js`, `history/warmups.ts`. — [Git tree API](https://api.github.com/repos/DuarteSantos8/openGym/git/trees/HEAD?recursive=1)
- "The training logic (progression rules, 1RM, how a logged session is read back) lives in pure functions under `frontend/src/lib/` with tests beside them." — [README.md](https://github.com/DuarteSantos8/openGym/blob/main/README.md)
- Offline-first: app điện thoại chạy độc lập không cần server; sync theo revision + timestamp từng field; banner khi offline. — [README.md](https://github.com/DuarteSantos8/openGym/blob/main/README.md)

### Inferences
- Ưu tiên cho Fit_Gym (đồ án, ít thời gian): (1) double progression có giải thích lý do bằng tiếng Việt, tính từ lịch sử log (không lưu bộ đếm) — hợp với workout logs đã có; (2) 1RM Epley với trần 12 reps; (3) rest timer + PR tự phát hiện khi hoàn thành set; (4) bảng gợi ý bài thay thế khi máy bận. Các phần sync field-level, plate inventory theo gym, watch, AI coach là quá phạm vi đồ án.
- Nguyên tắc "log là sự thật, mục tiêu tiếp theo được suy ra" hợp với CSDL quan hệ: lưu SetTap thực tế, tính gợi ý bằng view/stored procedure hoặc service .NET, tránh cột đếm dễ lệch.
- openGym không có AI kiểm tra tư thế bằng pose estimation (có `form-insights.js` nhưng tên gợi ý phân tích dữ liệu log; chưa đọc nội dung). AI form check của Fit_Gym là điểm khác biệt.

### Gaps
- Chưa đọc `form-insights.js`, `set-records.js`, `rest-alert.js` để xác nhận chi tiết.
- Chưa kiểm số test và độ phủ test.

## 6. Hoạt động repo và độ trưởng thành

### Takeaway
Repo rất lớn và rất sôi động: 26.864 sao, 3.689 fork, tạo 2026-07-18, push gần nhất 2026-12-16, phát hành v1.4.7 ngày 2026-12-13. Gần như do một người viết (3.459 commit), phát triển chủ yếu bằng Claude Code theo lời tác giả.

### Cited Findings
- 26.864 stars, 3.689 forks, 419 open issues, tạo 2026-07-18T20:41:24Z, pushed 2026-12-16T17:25:53Z, homepage https://opengym.ch. — [GitHub API repo](https://api.github.com/repos/DuarteSantos8/openGym)
- Contributors (trang đầu, 30 người): DuarteSantos8 3.459 commit, cubetes 285, kurktchiev 114, gerrydoro 48, ... tài khoản `claude` 8. — [GitHub API contributors](https://api.github.com/repos/DuarteSantos8/openGym/contributors)
- Commit gần nhất: "Kubernetes example: images 1.4.7" (2026-12-13), "Release 1.4.7 (iOS build 88)" (2026-12-13). — [GitHub API commits](https://api.github.com/repos/DuarteSantos8/openGym/commits)
- "openGym is developed with Claude Code ... A large share of the code, tests and documentation is drafted in Claude Code sessions"; có `CLAUDE.md` trong repo. — [README.md](https://github.com/DuarteSantos8/openGym/blob/main/README.md)
- Phát hành khoảng 1–2 tuần một lần; v1.4.0 (10/2026) đến v1.4.6 (12/2026). — [README.md](https://github.com/DuarteSantos8/openGym/blob/main/README.md)

### Inferences
- Độ trưởng thành tính năng cao nhưng tuổi repo chỉ 5 tháng và nhịp thay đổi nhanh; mã và định dạng dữ liệu có thể đổi (roadmap đã báo trước một lần phá tương thích khi chuyển sang CSDL).
- Phù hợp làm tài liệu tham khảo/benchmark tính năng trong chương "khảo sát ứng dụng tương tự" của báo cáo (trích IEEE repo + ngày truy cập), không phù hợp làm nguồn mã.

### Gaps
- Không kiểm số download/release thực tế, số người dùng; không có số liệu đánh giá chất lượng độc lập.
