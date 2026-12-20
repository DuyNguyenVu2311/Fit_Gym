# Báo cáo nghiên cứu và tối ưu danh mục 27 bài tập Fit_Gym theo dữ liệu thực tế

Ngày lập: 12/12/2026 | Số nguồn tham chiếu: 8 nguồn công khai (StrengthLog, Jefit, ACE/Porcari EMG, Maeo et al. 2021, Maeo et al. 2023, nghiên cứu cơ sinh học vai và lõi).

---

## 1. Nguồn gốc 27 bài tập hiện có trong Fit_Gym

Danh mục 27 bài tập hiện tại trong `BAI_TAP` và `docs/exercise-guides/guides.json` được hình thành qua 2 đợt:
1. **10 bài gốc** (`database/FitGym_danh_muc.sql`, chuẩn hóa tên tiếng Anh ở migration `OverhaulWorkoutLogging` ngày 30/11/2026): `Squat`, `Lunge`, `Push-up`, `Dumbbell Bench Press`, `One-arm Dumbbell Row`, `Pull-up`, `Dumbbell Shoulder Press`, `Romanian Deadlift`, `Plank`, `Dumbbell Biceps Curl`.
2. **17 bài mở rộng** (migration `20261206074734_ExerciseCatalogData` ngày 06/12/2026): bổ sung để phủ đủ 10 nhóm cơ cố định trong `muscle_groups.dart` và đủ 4 mức dụng cụ (tay không, tạ đơn, tạ đòn, máy tập), lấy hướng dẫn kỹ thuật từ ACE Exercise Library, OpenStax Anatomy & Physiology 2e và Motra.

Cập nhật 15/12/2026: `Plank` đã bị bỏ khỏi danh mục và thay bằng `Cable Crunch` (migration `20261214180000_ExerciseSwapPlank`); nhánh đo bằng giây (`LoaiDoLuong`, `ThoiGianGiay`) bị xóa ở migration `20261214190557_DropTimedMeasure`. Phần dưới giữ nguyên nội dung phân tích tại thời điểm viết.

Cập nhật 15/12/2026 (phân loại cơ): 12 bài được xếp lại cơ chính, cơ phụ theo `reports/Nhóm cơ tác động 27 bài tập.md` (migration `20261215120000_ExerciseMuscleResearch`, nguồn [63]–[68] trong `guides.json`). 4 bài đẩy ngực (`Push-up`, `Dumbbell Bench Press`, `Barbell Bench Press`, `Incline Dumbbell Press`) chỉ giữ ngực lớn là cơ chính, delta và tam đầu chuyển sang cơ phụ. `Squat` bỏ đùi sau và thêm cơ khép lớn vào cơ phụ. 6 bài kéo (`One-arm Dumbbell Row`, `Pull-up`, `Lat Pulldown`, `Seated Cable Row`, `Barbell Row`, `Face Pull`) và `Dumbbell Biceps Curl` thêm cơ cánh tay quay vào cơ phụ; `Face Pull` thêm cả cơ cánh tay trước.

Danh mục này ban đầu được chọn theo tiêu chí phủ đều nhóm cơ và dụng cụ, chưa đối chiếu với dữ liệu tần suất tập thực tế của hội viên tại phòng gym.

---

## 2. Dữ liệu thực tế từ nền tảng ghi chép tập luyện và nghiên cứu cơ sinh học

### 2.1. Tần suất tập thực tế (StrengthLog & Jefit)
- **StrengthLog** (tổng hợp từ hàng triệu hiệp tập của hàng trăm nghìn người dùng) công bố tỉ lệ phần trăm tổng số hiệp được ghi nhận toàn cầu [1]:
  - Top 10: `Bench Press` (**9,7%**), `Squat` (**7,0%**), `Deadlift` (**5,0%**), `Lat Pulldown` (**3,8%**), `Overhead Press` (**3,4%**), `Barbell Row` (**3,2%**), `Dumbbell Lateral Raise` (**2,7%**), `Leg Extension` (**2,5%**), `Leg Press` (**2,2%**), `Barbell Curl` (**2,1%**).
  - Top 11–20: `Tricep Pushdown (Bar)` (**2,0%**), `Incline Dumbbell Press` (**1,9%**), `Dumbbell Curl` (**1,7%**), `Pull-Up` (**1,7%**), `Cable Close Grip Seated Row` (**1,6%**), `Tricep Pushdown (Rope)` (**1,5%**), `Lying Leg Curl` (**1,3%**), `Dumbbell Row` (**1,3%**), `Dumbbell Shoulder Press` (**1,3%**), `Romanian Deadlift` (**1,3%**).
  - Phân bố theo giới tính trên StrengthLog [2]:
    - `Hip Thrust`: **2,0%** tổng số hiệp ở nữ (hạng #10 nữ; nữ tập nhiều hơn nam **830%**).
    - `Bulgarian Split Squat`: **1,4%** ở nữ (hạng #18 nữ).
    - `Cable Chest Fly`: **1,2%** ở nam (hạng #19 nam; **1,1%** chung cả hai giới).
    - `Face Pull`: **1,0%** ở cả nam và nữ (đứng hạng **#25** ở cả hai giới).
- **Jefit** (hơn 10 triệu người dùng) ghi nhận Top 3 bài được chọn nhiều nhất là `Barbell Bench Press`, `Barbell Bicep Curl`, `Wide-Grip Cable Lat Pulldown`; theo từng nhóm cơ dẫn đầu là `Barbell Bench Press` (ngực), `Lat Pulldown` (lưng), `Dumbbell Lateral Raise` (vai), `Barbell Squat` và `Leg Press` (chân) [3].

### 2.2. Hiệu quả tăng cơ và an toàn theo nghiên cứu MRI / EMG
- **ACE-sponsored EMG Research** (TS. John P. Porcari, ĐH Wisconsin–La Crosse) [4]:
  - Ngực: `Barbell Bench Press`, `Pec Deck` và `Bent-forward Cable Crossover` đạt mức kích hoạt EMG cao nhất và tương đương nhau về mặt thống kê.
  - Lưng: `Pull-up` và `Bent-over Row` kích hoạt đồng thời nhiều lớp cơ lưng trên hiệu quả nhất.
  - Vai sau: `Seated Rear Lateral Raise` / bài kéo vai sau tách biệt đầu vai sau (hiện Fit_Gym chưa có bài cô lập vai sau).
  - Bụng: `Bicycle Crunch` và `Captain's Chair / Hanging Leg Raise` dẫn đầu về kích hoạt cơ thẳng bụng và cơ chéo bụng.
- **Maeo et al. (2021)** — MRI đùi sau (n = 20, 12 tuần, thiết kế đối chứng hai chân cùng người) [5]: `Seated Leg Curl` (gập hông, đùi sau được kéo giãn) tăng tổng thể tích cơ đùi sau **+14%**, vượt rõ so với `Lying Leg Curl` (**+9%**).
- **Maeo et al. (2023)** — MRI cơ tam đầu cánh tay (n = 21, 12 tuần, đối chứng hai tay cùng người) [6]: `Cable Overhead Triceps Extension` tăng tổng thể tích tay sau **+19,9%** (đầu dài **+28,5%**) so với `Cable Triceps Pushdown` (**+13,9%**, đầu dài **+19,6%**) dù mức tạ tuyệt đối nhẹ hơn 34–39%.
- **Cơ sinh học `Bench Dip`** [7]: tư thế duỗi khớp vai quá mức ra sau thân kết hợp xoay trong dễ gây trượt chỏm xương cánh tay ra trước (*anterior humeral glide*) và chèn ép khớp vai (*shoulder impingement*), đặc biệt ở người mới tập.

---

## 3. Đối chiếu 27 bài hiện tại của Fit_Gym

### 3.1. Nhóm giữ lại (22 bài cốt lõi và cần thiết)
- **15 bài nằm thẳng trong Top 20 StrengthLog (tổng > 37% toàn bộ số hiệp tập trên thị trường)**: `Barbell Bench Press`, `Squat`, `Lat Pulldown`, `Dumbbell Lateral Raise`, `Leg Extension`, `Leg Press`, `Cable Triceps Pushdown`, `Incline Dumbbell Press`, `Dumbbell Biceps Curl`, `Pull-up`, `Seated Cable Row`, `Lying Leg Curl`, `One-arm Dumbbell Row`, `Dumbbell Shoulder Press`, `Romanian Deadlift`.
- **1 bài thuộc Top 10 của hội viên nữ**: `Barbell Hip Thrust` (hạng #10 nữ, 2,0%).
- **6 bài giữ để đảm bảo bài tay không, AI kiểm tra tư thế và phủ nhóm cơ phụ**: `Push-up` (đã tích hợp AI `PushupAnalyzer`), `Dumbbell Bench Press`, `Hammer Curl`, `Lunge`, `Plank`, `Standing Calf Raise`.

### 3.2. Nhóm đề xuất XÓA hoặc THAY THẾ (5 bài)

| STT | Bài hiện tại | Lý do đề xuất xóa / thay dựa trên số liệu và cơ sinh học | Bài thay thế đề xuất |
|---|---|---|---|
| 1 | `Bench Dip` | Nguy cơ chèn ép khớp vai do duỗi vai quá mức và trượt chỏm xương cánh tay ra trước [7]; không nằm trong Top 25 StrengthLog. | `Cable Overhead Triceps Extension` (MRI tăng cơ tay sau +19,9%, đầu dài +28,5% [6]) |
| 2 | `Single-leg Calf Raise` | Trùng nhóm cơ trực tiếp với `Standing Calf Raise` đã có; ít được ghi nhận tại phòng gym. | `Conventional Deadlift` (#3 toàn cầu StrengthLog, 5,0% tổng hiệp [1]) |
| 3 | `Glute Bridge` | Trùng công năng với `Barbell Hip Thrust` (hạng #10 nữ [2]); khó tăng tiến tạ ở phòng gym. | `Barbell Row` (#6 toàn cầu StrengthLog, 3,2% tổng hiệp [1]; Top EMG lưng [4]) |
| 4 | `Goblet Squat` | Trùng nhóm đùi trước với `Squat`, `Leg Press`, `Lunge`; giới hạn mức tạ khi hội viên tiến bộ. | `Bulgarian Split Squat` (hạng #18 nữ StrengthLog, 1,4% [2]) hoặc `Cable Chest Fly` (1,1% chung, #19 nam [2]) |
| 5 | `Dead Bug` | Bài ổn định lõi sâu thiên về phục hồi/khởi động, ít được ghi nhận theo mức tạ; EMG cơ thẳng bụng thấp hơn các bài gập bụng có kháng lực [8]. | `Face Pull` (hạng #25 cả nam và nữ StrengthLog, 1,0% [2], lấp khoảng trống vai sau) hoặc `Cable Crunch` (tăng tiến được tạ, EMG thẳng bụng cao [8]) |

### 3.3. Gợi ý 2 phương án chốt danh mục

- **Phương án 1 (Thay 5 đổi 5, giữ đúng 27 bài)**:
  - Xóa: `Bench Dip`, `Single-leg Calf Raise`, `Glute Bridge`, `Goblet Squat`, `Dead Bug`.
  - Thêm: `Conventional Deadlift` (#3), `Barbell Row` (#6), `Cable Chest Fly` (#19 nam, Top EMG ngực), `Face Pull` (#25 cả 2 giới, vai sau), `Cable Overhead Triceps Extension` (MRI +19,9% tay sau).
  - Kết quả: giữ nguyên 27 bài (không phình số lượng), phủ đủ 100% Top 10 StrengthLog trừ `Barbell Curl` (đã có `Dumbbell Biceps Curl` và `Hammer Curl`), bổ sung nhóm vai sau đang trống và bỏ bài rủi ro khớp vai (`Bench Dip`).
- **Phương án 2 (Giữ 27 bài đã có + chỉ thêm 4 bài thiếu quan trọng nhất → 31 bài)**:
  - Không xóa bài nào (giữ nguyên toàn bộ 28 ảnh PNG đã sinh và dữ liệu kế hoạch mẫu đã test), chỉ thêm 4 bài lớn còn thiếu: `Conventional Deadlift`, `Barbell Row`, `Cable Chest Fly`, `Face Pull`.
  - Ưu điểm: không làm hỏng dữ liệu mẫu hay migration cũ; nhược điểm: cần sinh thêm hướng dẫn và ảnh cho 4 bài mới.

---

## 4. Nguồn tham khảo

1. StrengthLog, "The Most Popular Exercises (Based on Millions of Logged Workouts)," StrengthLog Statistics. [Online]. Available: https://www.strengthlog.com/
2. StrengthLog & The Barbell, "Exercise Popularity by Gender: Men vs. Women Logged Sets (Hip Thrust, Bulgarian Split Squat, Cable Fly, Face Pull)." [Online]. Available: https://www.strengthlog.com/
3. Jefit, "Most Popular & Most Logged Exercises Across 10M+ Users." [Online]. Available: https://www.jefit.com/
4. J. P. Porcari et al., "ACE-Sponsored Research: EMG Studies on Chest, Back, Shoulders, Biceps, Triceps, Glutes, and Abs," American Council on Exercise (ACE) / University of Wisconsin–La Crosse. [Online]. Available: https://www.acefitness.org/
5. S. Maeo et al., "Greater Hamstrings Muscle Hypertrophy but Similar Damage Protection after Training at Long versus Short Muscle Lengths," *Medicine & Science in Sports & Exercise*, vol. 53, no. 4, pp. 825–837, Apr. 2021. (PubMed / NIH).
6. S. Maeo et al., "Triceps brachii hypertrophy is substantially greater after elbow extension training performed in the overhead versus neutral arm position," *European Journal of Sport Science*, vol. 23, no. 7, pp. 1240–1250, Jul. 2023.
7. Biomechanical review of bench dips and anterior humeral glide / subacromial impingement (PubMed / NIH & clinical shoulder mechanics).
8. Core EMG comparison: Cable Crunch, Hanging Leg Raise, and Anti-Extension exercises (ACE & EMG literature).

## 5. Phương pháp và giới hạn
- Thực hiện 6 truy vấn tìm kiếm đa nguồn (thống kê ứng dụng ghi tập luyện StrengthLog, Jefit; nghiên cứu EMG ACE/Porcari; nghiên cứu MRI Maeo 2021, 2023; cơ sinh học khớp vai và cơ lõi).
- Giới hạn: số liệu StrengthLog và Jefit chủ yếu phản ánh người tập quốc tế (Âu–Mỹ), chưa có bộ số liệu mở riêng cho hội viên phòng gym Việt Nam; tuy nhiên nhóm bài nền tảng phòng gym (Bench Press, Squat, Deadlift, Lat Pulldown, Row, Hip Thrust, Cable Fly, Face Pull) tương đồng cao giữa các phòng gym thương mại.
