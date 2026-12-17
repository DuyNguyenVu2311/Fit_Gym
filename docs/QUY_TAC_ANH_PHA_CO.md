# Quy tắc làm ảnh pha cơ (27 bài)

Rút ra từ cặp One-arm Row được duyệt ngày 15/12/2026 (`tools/visuals/raw/staging/hybrid_row/`). Quyết định gốc: `docs/QUYET_DINH_ANH_PHA_CO_BAP.md`. Prompt dán Gemini: `docs/PROMPT_DAN_GEMINI.md`. Nhóm cơ và góc máy từng bài: `tools/visuals/phase_targets.json`.

## 0. Số pha

Cả 27 bài đều 2 pha: `Stretch` và `Contract` (quyết định 17/12/2026). Không vẽ pha `Mid-range`. 13 ảnh `_mid.png` cũ nằm ở `tools/visuals/raw/staging/backup/mid_bo_1712/`. Không dùng ảnh hoặc GIF của bộ dữ liệu bài tập bên ngoài (hai repo GitHub đã đánh giá) làm ảnh tham chiếu khi vẽ.

## 1. Quy trình hai bước

1. **Khung dáng (ComfyUI, máy local):** vẽ khung xương OpenPose và ảnh đường viền Canny (ghế, tạ, tay làm việc) cho từng pha, tạo bằng SD 1.5 + ControlNet OpenPose (strength 1.0) + Canny (strength 0.8, end 0.8), cùng một seed cho mọi pha. Chạy 3 đến 4 seed, chọn cặp có đúng tay, đủ biên độ, cùng cảnh.
2. **Vẽ lại theo phong cách (Canva generate-image hoặc Gemini):** ảnh tham chiếu theo thứ tự: (1) ảnh mẫu phong cách `squat_stretch.png`, (2) khung dáng pha cần vẽ. Pha thứ hai trở đi thêm (3) ảnh pha đầu đã duyệt để giữ cùng người mẫu và cùng cảnh. Prompt nói rõ ảnh nào lấy phong cách, ảnh nào lấy dáng.
3. **Sửa một chi tiết:** dùng ảnh đã duyệt làm tham chiếu thứ hai, prompt "Redraw the second reference image exactly ... Only change: ...". Chỉ đổi một chi tiết mỗi lần.
4. Hậu kỳ: đưa về 960x720, `split_sheet.py` (nếu là ảnh ghép), `align_phases.py`, `audit_assets.py`.

## 2. Phong cách (theo ảnh Squat)

- Người mẫu giải phẫu xám, thấy từng bó cơ, không da, không quần áo, đầu trọc.
- Nền xám sáng trơn, không vân tường, không vignette. Ánh sáng mềm từ trên.
- Dụng cụ màu đen hoặc xám đậm, hình khối đơn giản.
- Không chữ, không nhãn, không mũi tên, không logo.

## 3. Tư thế và biên độ

- Đặt dáng bằng khung xương, không chỉ bằng chữ. Prompt chỉ mô tả lại dáng đã có trong khung.
- Bài một tay (Row, ...): tay làm việc là tay **thấy rõ động tác nhất** ở góc máy đã chọn (thường là tay gần camera), không bắt buộc trái hay phải. Mọi pha của bài giữ cùng một tay. Prompt ghi "the arm nearest the camera does the lift", "do not mirror, do not swap hands".
- Ở góc nhìn ngang, tay chống đặt lệch về phía đầu để không chồng lên tay làm việc.
- Pha `Stretch`: khớp chính duỗi hết tầm (Row: tay buông thẳng, tạ thấp hơn mặt ghế). Pha `Contract`: co hết tầm (Row: khuỷu cao hơn lưng, tạ cạnh sườn).
- Mọi pha của một bài: cùng người mẫu, cùng dụng cụ, cùng góc máy, cùng nền. Chỉ phần cơ thể đang chuyển động được đổi.

## 4. Dụng cụ đúng cách cầm

- Prompt ghi kiểu cầm: `Neutral grip` (lòng bàn tay hướng vào thân), pronated (úp), supinated (ngửa).
- Tạ đơn cầm `Neutral grip` (Row, Hammer Curl): tay cầm nằm dọc hướng đầu–chân, song song với thân. Nhìn ngang thấy tạ là một thanh ngắn có hai bánh tạ ở trước và sau bàn tay, không phải hình tròn nhìn từ đầu tạ. Khi kéo lên, tạ đi dọc cạnh sườn, không cấn vào thân.
- Câu prompt mẫu: "NEUTRAL grip, palm facing the body, the handle pointing front-to-back parallel to the torso. Seen from the side the dumbbell looks like a short horizontal bar with one plate in front of the hand and one behind it, never a round end-on disc. The dumbbell sits beside the ribs without pressing into the body."
- Không để dụng cụ thừa trong khung (tạ thứ hai, bánh tạ rời).

## 5. Màu cơ

- Cơ chính `#D32F2F`, cơ phụ `#F57C00`, cơ khác `#9A9A9A`, theo `phase_targets.json`.
- Hình cơ thể 2D trong app (`BodyFigure`, `mobile/fit_gym_mobile/lib/core/ui/body_figure.dart`) dùng cùng ba màu qua hằng `musclePrimary`, `muscleSecondary`, `muscleOther`; test `test/ui/fit_widgets_test.dart` giữ ba giá trị này khớp với ảnh pha.
- Một bài thường tác động nhiều cơ với mức khác nhau: cơ chịu lực nhiều nhất tô đỏ, cơ tham gia ít hơn tô cam. Khi chỉ một phần nhỏ của cơ lớn làm việc (một đầu delta, một bó cơ thang), chỉ tô phần đó (khóa `parts` trong `phase_targets.json`).
- Hammer Curl: brachialis và biceps brachii đỏ, brachioradialis cam (quyết định ngày 15/12/2026).
- Overhead Triceps Extension: ảnh vẽ ròng rọc cao; mô tả bài ghi rõ có thể dùng ròng rọc thấp tùy biến thể hợp cơ thể.
- Bài có nhiều biến thể (ròng rọc cao/thấp, kiểu cầm): ảnh vẽ một biến thể, mô tả bài nêu biến thể khác ở bước chuẩn bị đầu tiên.
- Tô theo hình bó cơ, không tô cả vùng. Ghi tên cơ tiếng Anh trong prompt (`latissimus dorsi`, `biceps brachii`, ...).
- Bài một tay: chỉ tô bên làm việc. Delta và cơ thang: chỉ tô bó được nêu.
- Ghi rõ vùng không được tô. Row: "the triceps and rear deltoid stay grey".
- Bài kéo (row, seatedRow, pullUp, latPulldown, barbellRow, facePull) và bicepsCurl: cơ cánh tay quay (`brachioradialis`, cẳng tay phía ngón cái, ngay dưới khuỷu) tô cam (quyết định ngày 15/12/2026, nguồn ở mục 5 `docs/PHAN_TICH_CO_SINH_HOC_27_BAI_TAP.md`). Nhìn từ sau, nhị đầu bị che: chỉ cần thấy cam ở cẳng tay sát khuỷu, không tô mặt sau cánh tay trên (vị trí tam đầu).
- Bài đẩy (pushUp, benchPress, barbellBenchPress, inclinePress): ngực đỏ, delta trước và tam đầu cam. shoulderPress: delta trước, delta giữa và tam đầu đỏ. Deadlift: cơ dựng sống đỏ; RDL và barbellRow: cơ dựng sống cam.
- Tô lại màu ảnh có sẵn: đính ảnh hiện tại vào Gemini, lệnh "redraw this exact scene (...) with new muscle colours for a fitness education chart", nêu từng cơ đỏ, cam và vùng giữ xám. Lệnh ngắn ít bị từ chối hơn lệnh dài.
- Thân xám trung tính, chỉ số R−B ≤ 10 khi chạy `audit_assets.py`.

## 6. Kiểm trước khi duyệt

1. Đúng tay phải ở mọi pha, không bị lật.
2. Đủ biên độ `Stretch` và `Contract`.
3. Cùng người mẫu, dụng cụ, góc máy, nền giữa các pha.
4. Dụng cụ đúng cách cầm, không cấn vào thân, không có dụng cụ thừa.
5. Màu đúng bó cơ, đúng bên, không loang sang cơ khác (cẳng tay chỉ tô khi danh sách có `brachioradialis`).
6. `audit_assets.py` đạt: 960x720, R−B ≤ 10.
7. Xem ảnh trên màn bài tập của app trước khi chốt.
8. Khóa khung (17/12/2026): khai báo `pha_goc` và `vung_dong` (khung ôm người tập và vật chuyển động, đệm ít nhất 12 px, không cắt qua chi đang cử động, cáp kéo tới chỗ chạm ròng rọc) trong `tools/visuals/phase_targets.json`, chạy `python -m tools.visuals.khoa_khung khoa <bài> <ảnh pha mới>`. Máy, ghế, sàn, chồng tạ của pha còn lại chép từ pha gốc. `python -m tools.visuals.khoa_khung kiem` phải ra ĐẠT: `ngoai` ≤ 2, `vien` ≤ 12, `dich` ≤ 1 px, `lech_net` ≤ 1 px. Số đo không thay mắt: xem ảnh nét hai màu và soi mép khung ở cỡ thật (cáp gãy, chi bị cắt). Dụng cụ phải giữ cỡ giữa hai pha khi không lại gần hoặc ra xa máy ảnh (đo đĩa tạ).
