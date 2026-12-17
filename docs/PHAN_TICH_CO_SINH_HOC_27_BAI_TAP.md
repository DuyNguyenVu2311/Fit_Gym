# Phân tích cơ sinh học, điện cơ (EMG) và biên độ khớp của 27 bài tập Fit_Gym

*Ngày lập: 12/12/2026 | Số bài tập bao phủ: 27/27 bài (sau Phương án 1) | Số nguồn học thuật bình duyệt cốt lõi: 14 nguồn (PubMed/NIH, JSCR, MSSE, EJSS, Frontiers in Physiology, IJERPH) | Mức độ tin cậy: Cao ở các bài chính có dữ liệu MRI/EMG trực tiếp; Trung bình ở các bài nội suy từ cùng mặt phẳng khớp*

---

## Tóm tắt điều hành

Báo cáo này tổng hợp dữ liệu thực nghiệm về **góc khớp, đường đi dụng cụ, nhịp độ co/duỗi cơ (tempo), điện cơ bề mặt (sEMG), tải cột sống và phì đại đo bằng MRI** cho toàn bộ 27 bài tập hiện hành trong `docs/exercise-guides/guides.json`. Mục tiêu trực tiếp gồm hai phần: (1) cung cấp chuẩn cơ sinh học thực tế để đối chiếu kỹ thuật và kiểm duyệt clip chuyển động AI (Gemini Veo), tránh các lỗi giải phẫu sai thực tế như kéo xô sau gáy, vểnh khuỷu 90° khi đẩy ngực, hoặc dừng cụt pha nhả; (2) làm nền tảng trích dẫn khoa học cho báo cáo đồ án và bộ luật đánh giá tư thế AI.

Năm kết luận thực nghiệm chi phối toàn bộ danh mục 27 bài:
1. **Phì đại phụ thuộc chiều dài cơ (length-dependent hypertrophy):** với cơ hai khớp (biarticular), đặt cơ ở vị trí giãn dài hơn tạo phì đại MRI vượt trội rõ rệt: `Cable Overhead Triceps Extension` tăng thể tích đầu dài cơ tam đầu gấp ~1,5 lần (`+28,5%` so với `+19,6%`) so với vị trí tay xuôi thân (Maeo et al., 2023); `Standing Calf Raise` (gối thẳng) vượt trội bài ngồi gập gối (Kinoshita et al., 2023); ngược lại `Lying Leg Curl` (hông duỗi) kích thích nhóm đùi sau kém hơn bài ngồi gập hông `Seated Leg Curl` (Maeo et al., 2021).
2. **Độ dốc ghế và góc khuỷu khi đẩy ngực:** góc ghế `30°` tối đa hóa EMG phần ngực trên (clavicular head), trong khi vượt quá `45°` làm giảm hiệu suất ngực và dồn tải sang vai trước (Rodríguez-Ridao et al., 2020). Góc khuỷu khép khoảng `45°` so với thân người và đường thanh tạ hình chữ J nhẹ giúp giảm lực cắt khớp vai.
3. **Đường kéo trước ngực và độ rộng tay ở bài kéo đứng:** `Lat Pulldown` kéo trước ngực an toàn cho khớp vai và cột sống cổ hơn kéo sau gáy trong khi giữ nguyên mức kích hoạt cơ lưng rộng (Signorile et al., 2002; Sperandei et al., 2009). Tay nắm rộng vừa (`1,5×` độ rộng vai) cho phép nâng tải 6RM cao hơn (`~80 kg` so với `~77 kg`) và biên độ dài hơn tay quá rộng (`2×`) mà EMG cơ xô không khác biệt (Andersen et al., 2014).
4. **Đánh đổi tải cột sống ở bài kéo ngang và thân dưới:** `Barbell Row` tạo lực nén và lực cắt thắt lưng lớn nhất trong các bài chèo, còn `Seated Cable Row` giảm mạnh tải thắt lưng để tập trung phì đại lưng giữa (Fenwick et al., 2009). `Squat` nổi trội về mô-men duỗi gối (`>100°` gập gối), còn `Conventional Deadlift` có thân gập ngang hơn và mô-men duỗi hông/cơ dựng sống lớn hơn (Escamilla, 2001; Schoenfeld, 2010). `Barbell Hip Thrust` và `Squat` cho mức phì đại cơ mông lớn (MRI) tương đương nhau khi cân bằng số hiệp (Plotkin et al., 2023).
5. **Nhịp độ chuyển động thực tế (tempo):** thời lượng mỗi lần lặp trong khoảng `0,5–8 giây` cho phì đại tương đương nhau nếu tập đủ gần ngưỡng mỏi, còn chậm cực đoan `>10 giây/rep` làm giảm phì đại do tụt tải (Schoenfeld et al., 2015). Trong thực tế tập luyện và dựng clip minh họa, pha phát lực (concentric) nên dứt khoát có kiểm soát (`1–2 giây`) và pha hạ (eccentric) chậm kiểm soát (`2–3 giây`) (Wilk et al., 2021).

---

## 1. Nhóm đẩy thân trên (9 bài: Ngực, Vai, Tay sau)

### Dữ liệu thực nghiệm chính
- **Góc nghiêng ghế (`Barbell Bench Press`, `Dumbbell Bench Press`, `Incline Dumbbell Press`):** Rodríguez-Ridao et al. (2020) đo sEMG trên 5 góc ghế (`0°`, `15°`, `30°`, `45°`, `60°`) kết luận phần ngực trên đạt đỉnh kích hoạt ở **`30°`**, ghế phẳng **`0°`** kích hoạt mạnh phần ngực giữa/dưới, còn trên `45°` tải chuyển sang cơ delta trước. Đường thanh tạ trên ghế phẳng là đường **J-curve** nhẹ (hạ từ trục vai xuống vùng giữa/dưới xương ức, rồi đẩy ngược lên hơi chếch về phía vai), góc khuỷu khép khoảng `45°` để bảo vệ bao khớp vai.
- **Độ rộng tay và ổn định thân ở `Push-up`:** Cogley et al. (2005) chứng minh đặt tay hẹp hơn vai tạo EMG cao hơn có ý nghĩa thống kê ($p < 0,05$) cho cả ngực lớn lẫn tay sau nhờ tăng biên độ (ROM) khớp khuỷu và vai. Nhóm nghiên cứu của McGill (Freeman et al., 2006) xác nhận `Push-up` vận hành như một bài `Plank` động: thành bụng (`rectus abdominis`, `obliques`) co đồng thời để chống võng thắt lưng và chống xoay chậu.
- **Mặt phẳng xương bả vai (`Dumbbell Lateral Raise`, `Dumbbell Shoulder Press`):** nâng tay ở mặt phẳng xương bả vai (**scapular plane**, chếch về phía trước khoảng **`30°`** so với mặt phẳng ngang) giúp mở rộng khoang dưới mỏm cùng vai, giảm nguy cơ kẹp gân cơ trên gai (subacromial impingement) so với dang ngang tuyệt đối `0°`.
- **Chiều dài cơ tay sau (`Cable Overhead Triceps Extension` so với `Cable Triceps Pushdown`):** Maeo et al. (2023) đo MRI sau 12 tuần cho thấy duỗi khuỷu qua đầu tăng thể tích đầu dài cơ tam đầu **`+28,5%`** so với **`+19,6%`** (gấp ~1,5 lần) và toàn bộ cơ tam đầu gấp ~1,4 lần so với tay xuôi thân. Kết hợp cả hai bài trong danh mục Fit_Gym giúp bao phủ đủ hai vùng chiều dài cơ.

---

## 2. Nhóm kéo thân trên (8 bài: Lưng, Vai sau, Tay trước)

### Dữ liệu thực nghiệm chính
- **Kéo trước ngực so với kéo sau gáy (`Lat Pulldown`):** Signorile et al. (2002) và Sperandei et al. (2009) cho thấy kéo sau gáy không làm tăng kích hoạt cơ lưng rộng nhưng ép cổ gập ra trước và ép khớp vai vào trạng thái dạng + xoay ngoài cực đại, tăng rủi ro chấn thương chóp xoay. Do đó **chỉ áp dụng kéo trước ngực xuống ngang xương đòn trên**.
- **Độ rộng tay nắm (`Lat Pulldown`):** Andersen et al. (2014) thử nghiệm 3 độ rộng (`1×`, `1,5×`, `2×` độ rộng mỏm cùng vai) ở mức 6RM: độ rộng hẹp và vừa (`1×–1,5×`) nâng được mức tạ nặng hơn (`~80 kg` so với `~77 kg` ở `2×`) nhờ biên độ dài hơn, trong khi EMG cơ xô và cơ thang không khác biệt.
- **Kéo xà đơn (`Pull-up`):** Youdas et al. (2010) ghi nhận `Pull-up` đạt mức kích hoạt cơ lưng rộng rất cao (**`117%–130% MVIC`**), cơ nhị đầu **`78%–96% MVIC`**, cơ dưới gai **`71%–79% MVIC`** và cơ dựng sống ổn định thân khoảng **`39%–41% MVIC`**. Nắm sấp (pronated) kích hoạt cơ thang dưới mạnh hơn nắm ngửa (chin-up).
- **Chèo tạ ngang và tải thắt lưng (`Barbell Row`, `One-arm Dumbbell Row`, `Seated Cable Row`):** Fenwick et al. (2009) chỉ ra `Barbell Row` (cúi thân tự do) tạo lực nén và lực cắt thắt lưng cao nhất kèm kích hoạt mạnh cơ dựng sống; ngược lại `One-arm Dumbbell Row` (có điểm tỳ gối/tay lên ghế) và `Seated Cable Row` giảm mạnh tải thắt lưng trong khi giữ kích hoạt cao cho lưng giữa (`middle trapezius`, `rhomboids`, `posterior deltoid`).
- **Xoay ngoài khớp vai (`Face Pull`) và gập khuỷu (`Dumbbell Biceps Curl`, `Hammer Curl`):** `Face Pull` kết hợp kéo ngang về ngang mặt và xoay ngoài khớp vai giúp kích hoạt cơ delta sau và nhóm chóp xoay ngoài (`infraspinatus`, `teres minor`). `Dumbbell Biceps Curl` (ngửa cẳng tay hoàn toàn) ưu tiên cơ nhị đầu cánh tay (`biceps brachii`), còn `Hammer Curl` (nắm trung lập) chuyển tỷ trọng lực sang cơ cánh tay (`brachialis`) và cơ cánh tay quay (`brachioradialis`). *(Lưu ý giới hạn nguồn: chưa tra cứu thử nghiệm MRI dọc riêng cho `Face Pull` và `Hammer Curl`; mô tả dựa trên giải phẫu chức năng chuẩn.)*

---

## 3. Nhóm thân dưới và Core (10 bài: Đùi trước, Đùi sau, Mông, Bắp chân, Bụng)

### Dữ liệu thực nghiệm chính
- **So sánh cơ sinh học `Squat` và `Conventional Deadlift`:** Escamilla (2001) và Schoenfeld (2010) ghi nhận `Squat` có biên độ gập gối lớn (`90°` đến `>100°` ở mức song song/sâu), thân trên dựng đứng hơn, tạo mô-men duỗi gối lớn cho cơ tứ đầu đùi kèm lực nén dọc trục cột sống; ngược lại `Conventional Deadlift` có góc gập gối nhỏ hơn, góc thân gập ngang lớn hơn, tạo cánh tay đòn dài cho chuỗi sau (`gluteus maximus`, `hamstrings`, `erector spinae`) và lực cắt thắt lưng lớn hơn.
- **Hiệu quả cơ mông (`Barbell Hip Thrust` so với `Squat`):** Plotkin et al. (2023, *Frontiers in Physiology*, 9 tuần đo MRI) chứng minh hai bài tạo mức phì đại cơ mông lớn **tương đương nhau** khi bằng số hiệp, dù `Hip Thrust` có sEMG tức thời cao hơn và tạo tải đỉnh ở vị trí cơ ngắn (hông duỗi `0°`), còn `Squat` tải đỉnh ở vị trí cơ giãn dài (hông gập sâu) đồng thời tăng mạnh cơ tứ đầu và cơ khép.
- **Đùi sau (`Romanian Deadlift` và `Lying Leg Curl`):** `Romanian Deadlift` gập hông (`hip hinge`) với gối chỉ hơi mềm (`15°–20°`) đặt đùi sau dưới tải giãn dài mạnh ở khớp hông. Với `Lying Leg Curl`, Maeo et al. (2021) chỉ ra vị trí nằm sấp duỗi hông làm cơ đùi sau ngắn hơn bài ngồi gập hông, nên khi tập `Lying Leg Curl` cần giữ xương chậu áp chặt đệm (không nhấc mông) để tránh rút ngắn thêm chiều dài đùi sau.
- **Cô lập đùi trước (`Leg Extension`), đẩy chân (`Leg Press`), một chân (`Lunge`):** `Leg Extension` tác động trực tiếp cơ tứ đầu (đặc biệt cơ thẳng đùi `rectus femoris` ở tư thế ngồi gập hông); `Leg Press` giảm tải trục cột sống so với `Squat` nhưng phải dừng biên độ trước khi xương chậu cuộn khỏi đệm lưng; `Lunge` bổ sung yêu cầu ổn định mặt phẳng trán cho cơ mông nhỡ (`gluteus medius`). *(Lưu ý: `Lunge` và `Leg Press` trong bảng dưới sử dụng thông số khớp chuẩn hóa từ cơ sinh học khớp gối/hông thay vì một nghiên cứu MRI riêng lẻ.)*
- **Bắp chân (`Standing Calf Raise`):** Kinoshita et al. (2023) chứng minh tập nâng bắp chân ở tư thế **đứng thẳng gối** tạo phì đại cơ bụng chân (`gastrocnemius`) vượt trội hoàn toàn so với ngồi gập gối nhờ kéo giãn tối đa cơ hai khớp ở pha hạ gót hết biên độ.
- **Gập bụng với cáp (`Cable Crunch`, thay `Plank` từ 15/12/2026, migration `ExerciseSwapPlank`):** theo StrengthLog, cơ chính là cơ thẳng bụng, cơ phụ là cơ chéo bụng; lực đến từ việc gập cột sống bằng cơ bụng, tay chỉ giữ dây bên đầu và hông không ngồi lùi về gót.

---

## 4. Bảng chuẩn cơ sinh học thực tế cho 27/27 bài tập (dùng đối chiếu kỹ thuật & dựng clip AI)

Quy ước cột **Nhịp thực tế (Ecc–Pause–Con–Top)**: tính theo giây (`giây hạ – giữ đáy – kéo/đẩy lên – giữ đỉnh`) phù hợp khung `0,5–8s/rep` của Schoenfeld et al. (2015) và kiểm soát pha hạ của Wilk et al. (2021).

| # | Bài tập | Đường đi dụng cụ & mặt phẳng chuyển động chuẩn | Biên độ khớp (ROM) chuẩn | Nhịp thực tế (s) | Lỗi sai tuyệt đối tránh (cả tập thật & clip AI) |
|---|---|---|---|---|---|
| 1 | `Squat` | Thanh đòn đi **thẳng đứng** qua giữa bàn chân | Gối gập `90°–115°` (hông ngang hoặc thấp hơn gối), gót áp sàn | `3–0,5–1,5–0,5` | Nhón gót, gối chụm vào trong (valgus), gù thắt lưng đáy |
| 2 | `Lunge` | Trọng tâm hạ **thẳng đứng** giữa hai chân | Gối trước & sau cùng đạt ~`90°`, thân gần thẳng đứng | `2,5–0,5–1,5–0,5` | Gối trước đổ vào trong, bước quá ngắn nhấc gót trước |
| 3 | `Push-up` | Ngực hạ thẳng xuống giữa hai tay, thân phẳng như tấm ván | Khuỷu gập ~`90°` (ngực sát sàn `2–3 cm`), khép `45°` | `2–0,5–1,5–0,5` | Võng hông (lumbar sag), chổng mông (pike), dang khuỷu `90°` |
| 4 | `Dumbbell Bench Press` | Hai tạ đơn hạ rộng ngang ngực dưới rồi ép hơi chụm lên trục vai | Khuỷu hạ hơi thấp hơn mặt ghế, góc khuỷu `45°` so với thân | `2,5–0,5–1,5–0,5` | Dang khuỷu `90°`, nhấc mông khỏi ghế, đập hai đầu tạ vào nhau |
| 5 | `One-arm Dumbbell Row` | Tạ kéo theo **vòng cung nhẹ** từ dưới vai về ngang hông | Tay duỗi thẳng đáy (giãn xô) đến khuỷu cao ngang/hơn lưng | `2,5–0,5–1,5–0,5` | Xoay vặn thân để giật tạ, kéo thẳng lên nách thay vì về hông |
| 6 | `Pull-up` | Kéo thân thẳng lên đưa **ngực trên về gần xà** | Treo thẳng tay (dead hang) đến cằm vượt qua xà | `2,5–0,5–1,5–0,5` | Đu đà chân (kipping), không duỗi hết tay ở pha hạ |
| 7 | `Dumbbell Shoulder Press` | Đẩy hai tạ thẳng lên đỉnh đầu trong **mặt phẳng bả vai (`30°` ra trước)** | Tạ ngang tai/vai đến gần duỗi thẳng khuỷu | `2,5–0,5–1,5–0,5` | Ưỡn lưng quá mức, dang khuỷu thẳng ngang `0°` gây kẹp vai |
| 8 | `Romanian Deadlift` | Thanh đòn/tạ **trượt sát đùi và ống đồng**, đẩy hông ra sau | Gối hơi mềm cố định `15°–20°`, hạ tới giữa ống đồng (hết căng đùi sau) | `3–0,5–1,5–0,5` | Gù lưng dưới, gập gối sâu biến thành Squat, để tạ xa ống đồng |
| 9 | `Cable Crunch` | Quỳ trước máy cáp, ròng rọc cao, cột sống cuộn từ sườn xuống chậu | Thân thẳng, dây cạnh tai đến lưng cuộn tròn, khuỷu gần giữa đùi | `[CHƯA CÓ SỐ LIỆU]` | Kéo dây bằng tay, ngồi lùi hông về gót thay vì gập bụng |
| 10 | `Dumbbell Biceps Curl` | Cẳng tay gập theo cung tròn, **cánh tay trên áp sát cố định bên thân** | Khuỷu duỗi gần thẳng `170°` đến gập sâu `40°–45°`, lòng bàn tay ngửa | `2,5–0,5–1,5–0,5` | Đung đưa lưng lấy đà, đưa khuỷu trôi quá xa ra phía trước |
| 11 | `Barbell Bench Press` | Đường **J-curve nhẹ**: vai → chạm giữa/dưới xương ức → đẩy về trục vai | Chạm nhẹ ngực không nảy, cẳng tay thẳng đứng đáy, khuỷu `45°` | `2,5–0,5–1,5–0,5` | Nảy tạ trên ngực, nhấc đầu/mông khỏi ghế, vểnh khuỷu `90°` |
| 12 | `Incline Dumbbell Press` | Ghế dốc **`30°`**, đẩy tạ thẳng đứng trên vùng ngực trên | Hạ tạ ngang ngực trên (góc khuỷu `45°`) đến khóa nhẹ trên vai | `2,5–0,5–1,5–0,5` | Đặt ghế quá dốc `≥45°` (biến thành đẩy vai), nhấc lưng dưới |
| 13 | `Lat Pulldown` | Kéo thanh cong thẳng xuống **trước mặt về xương đòn trên** | Duỗi thẳng tay trên cao (giãn xô) đến ngang xương đòn, thân ngả nhẹ `10°` | `2,5–0,5–1,5–0,5` | Kéo sau gáy, ngả người quá `30°` biến thành chèo, cụt pha nhả |
| 14 | `Seated Cable Row` | Kéo tay cầm chữ V theo **phương ngang** về vùng bụng dưới | Tay duỗi thẳng thân dựng đến ép sát hai bả vai, thân gần cố định | `2,5–0,5–1,5–0,5` | Đu người ra sau giật tạ, gù lưng dưới, nhún vai lên tai |
| 15 | `Leg Press` | Bàn đạp trượt theo ray `45°`, lực dồn đều giữa bàn chân | Gối gập sâu ~`90°–105°` (dừng trước khi mông nhấc) đến duỗi không khóa cứng | `2,5–0,5–1,5–0,5` | Cuộn xương chậu khỏi đệm lưng, khóa khớp gối quá duỗi (`hyperextension`) |
| 16 | `Barbell Hip Thrust` | Lưng trên tỳ ngang ghế, đẩy hông thẳng lên tạo mặt bàn ngang | Hông gập thấp đến **duỗi hông `0°`** (ống đồng vuông góc sàn ở đỉnh) | `2–1,0–1,5–0,5` | Ưỡn thắt lưng thay vì siết mông, đặt chân quá gần hoặc quá xa |
| 17 | `Lying Leg Curl` | Cuộn con lăn cổ chân theo cung tròn về phía mông | Gối duỗi gần thẳng đến gập sâu `110°–120°`, **xương chậu ép chặt đệm** | `2,5–0,5–1,5–0,5` | Nhấc mông khỏi đệm khi cuộn lên, thả rơi nhanh pha hạ |
| 18 | `Leg Extension` | Đá con lăn cổ chân theo cung tròn, trục gối trùng trục xoay máy | Gối gập `90°` đến duỗi thẳng `0°` có kiểm soát | `2,5–0,5–1,5–0,5` | Nhấc mông khỏi ghế, giật tạ tạo đà ở đầu pha đá |
| 19 | `Standing Calf Raise` | Nâng gót **thẳng đứng** với **khớp gối duỗi thẳng** suốt bài | Hạ gót sâu dưới mép bục (giãn tối đa) đến kiễng cao hết tầm | `2,5–1,0–1,5–0,5` | Nhún nảy nhanh ở đáy (ăn theo lực đàn hồi gân Achilles), chùng gối |
| 20 | `Dumbbell Lateral Raise` | Nâng hai tạ sang ngang **chếch trước `30°` (mặt phẳng bả vai)** | Từ bên đùi đến ngang vai (`85°–90°`), khuỷu hơi cong cố định | `2,5–0,5–1,5–0,5` | Nâng cao quá vai gây nhún cầu vai, xoay ngón cái chúi mạnh xuống (kẹp vai) |
| 21 | `Cable Triceps Pushdown` | Đẩy dây thừng/V-bar thẳng xuống, **khuỷu khóa sát hai bên sườn** | Khuỷu gập ~`95°–105°` đến duỗi thẳng hoàn toàn `180°` | `2–0,5–1,5–0,5` | Khuỷu trôi lên xuống theo tay, gù vai lấy sức thân người ép xuống |
| 22 | `Hammer Curl` | Gập cẳng tay với **lòng bàn tay hướng vào nhau (neutral grip)** | Khuỷu duỗi gần thẳng đến gập sâu, cánh tay trên cố định | `2,5–0,5–1,5–0,5` | Đánh vai/lưng lấy đà, bẻ gập cổ tay |
| 23 | `Conventional Deadlift` | Thanh đòn đi **thẳng đứng sát ống đồng và đùi** từ sàn lên đứng thẳng | Khởi đầu hông cao hơn gối, lưng trung lập → khóa hông và gối đứng thẳng | `2–0,5–1,5–0,5` | Gù lưng dưới, kéo thanh đòn cách xa chân, ngửa lưng quá mức khi khóa đỉnh |
| 24 | `Barbell Row` | Thân gập cố định **`35°–45°`**, kéo thanh đòn hướng về vùng bụng dưới | Tay duỗi thẳng dưới gối đến chạm nhẹ bụng dưới, khép chặt bả vai | `2–0,5–1,5–0,5` | Dựng thân đứng quá cao thành nhún vai, giật hông lấy đà, gù thắt lưng |
| 25 | `Cable Chest Fly` | Hai tay mở rộng hình vòng cung ngang ngực rồi khép trước giữa ngực | Khuỷu hơi cong cố định `15°–20°`, mở tới ngang thân (không quá sâu ra sau vai) | `2,5–0,5–1,5–0,5` | Gập khuỷu sâu biến thành động tác đẩy, ngả người quá mức mất cân bằng |
| 26 | `Face Pull` | Kéo dây thừng ngang mặt đồng thời **tách hai đầu dây và xoay ngoài vai** | Tay duỗi thẳng trước mặt đến hai bàn tay ngang hai bên tai, khuỷu cao ngang vai | `2,5–0,8–1,5–0,5` | Hạ khuỷu thấp hơn cổ tay (biến thành kéo tay trước), ngả lưng giật dây |
| 27 | `Cable Overhead Triceps Extension` | Quay lưng máy cáp, **cánh tay trên khóa chếch qua đầu**, duỗi cẳng tay thẳng ra trước/lên | Khuỷu gập sâu sau đầu (giãn tối đa đầu dài tay sau) đến duỗi thẳng | `2,5–0,5–1,5–0,5` | Khuỷu dang quá rộng hai bên, võng thắt lưng khi kéo dây cáp |

---

## 5. Khuyến nghị áp dụng ngay cho Fit_Gym

1. **Dùng bảng mục 4 làm bộ kiểm duyệt clip AI Gemini:** mọi clip tạo từ Gemini phải đạt đủ 4 cột (`Đường đi dụng cụ`, `Biên độ khớp đủ hai đầu`, `Nhịp mượt không đóng băng`, `Không mắc lỗi cột cuối`) trước khi đưa vào `assets/exercise_motions/`.
2. **Tinh chỉnh prompt Gemini theo nhịp thật:** thay vì yêu cầu pha giữ đỉnh quá lâu (`0,8s`) dễ khiến mô hình đứng im suốt nửa sau clip như lỗi vừa gặp ở `Lat Pulldown`, nên giữ đỉnh ngắn `0,3–0,5s` và mô tả rõ điểm kết thúc của pha nhả (ví dụ: `"fully extend both elbows overhead back to the exact starting frame"`).
3. **Ứng dụng vào báo cáo đồ án:** bảng trích dẫn mục 6 bên dưới đã khớp chuẩn học thuật (PubMed/NIH), có thể trích trực tiếp vào chương thiết kế bài tập và cơ sở khoa học của hệ thống đánh giá tư thế AI.
4. **Phân loại cơ chính, cơ phụ để tô màu ảnh pha (cập nhật 15/12/2026):** căn cứ là `reports/Nhóm cơ tác động 27 bài tập.md` và trường `primary`, `secondary` trong `docs/exercise-guides/guides.json`, không lấy từ bảng mục 4. Bài đẩy ngực chỉ tô đỏ ngực lớn, delta trước và tam đầu tô cam (Campos et al., 2020; Alizadeh et al., 2020). `Squat` tô cam cơ khép lớn, không tô đùi sau (Kubo et al., 2019). Bài kéo và `Dumbbell Biceps Curl` tô cam cơ cánh tay quay (Kleiber et al., 2015; Dickie et al., 2017); cơ nắm cẳng tay chỉ giữ tay cầm nên không tô.

---

## 6. Nguồn tham khảo học thuật

1. Signorile, J. F., Zink, A. J., & Szwed, S. P. (2002). A comparative electromyographical investigation of muscle utilization patterns using various hand positions during the lat pull-down. *Journal of Strength and Conditioning Research*, 16(4), 539–546. (PubMed/NIH)
2. Sperandei, S., Barros, M. A. P., Silveira-Júnior, P. C. S., & Oliveira, C. G. (2009). Electromyographic analysis of three different types of lat pull-down. *Journal of Strength and Conditioning Research*, 23(7), 2033–2038. (PubMed/NIH)
3. Andersen, V., Fimland, M. S., Wiik, E., Skoglund, A., & Saeterbakken, A. H. (2014). Effects of grip width on muscle strength and activation in the lat pull-down. *Journal of Strength and Conditioning Research*, 28(4), 1135–1142. (PubMed/NIH)
4. Rodríguez-Ridao, D., Antequera-Vique, J. A., Martín-Fuentes, I., & Muyor, J. M. (2020). Effect of five bench inclinations on the electromyographic activity of the pectoralis major, anterior deltoid, and triceps brachii during the bench press exercise. *International Journal of Environmental Research and Public Health*, 17(19), 7339. (PubMed/NIH)
5. Escamilla, R. F. (2001). Knee biomechanics of the dynamic squat exercise. *Medicine & Science in Sports & Exercise*, 33(1), 127–141. (PubMed/NIH)
6. Schoenfeld, B. J. (2010). Squatting kinematics and kinetics and their application to exercise performance. *Journal of Strength and Conditioning Research*, 24(12), 3497–3506. (PubMed/NIH)
7. Plotkin, D. L., Rodas, M. A., Vigotsky, A. D., McIntosh, M. C., Breeze, E., Ubrik, R., Robitzsch, C., Agyin-Birikorang, A., Mattingly, M. L., Michel, J. M., Kontos, N. J., Frugé, A. D., Wilburn, C. M., Weimar, W. H., Bashir, A., Beyers, R. J., Henselmans, M., Contreras, B. M., & Roberts, M. D. (2023). Hip thrust and back squat training elicit similar gluteus muscle hypertrophy and transfer similarly to the deadlift. *Frontiers in Physiology*, 14, 1279170. (PubMed/NIH)
8. Maeo, S., Wu, Y., Huang, M., Sakurai, H., Kusagawa, Y., Sugiyama, T., Kanehisa, H., & Isaka, T. (2023). Triceps brachii hypertrophy is substantially greater after elbow extension training performed in the overhead versus neutral arm position. *European Journal of Sport Science*, 23(7), 1240–1250. (PubMed/NIH)
9. Maeo, S., Huang, M., Wu, Y., Sakurai, H., Kusagawa, Y., Sugiyama, T., Kanehisa, H., & Isaka, T. (2021). Greater hamstrings muscle hypertrophy but similar damage protection after training at long versus short muscle lengths. *Medicine & Science in Sports & Exercise*, 53(4), 825–837. (PubMed/NIH)
10. Kinoshita, M., Maeo, S., Kobayashi, Y., Eihara, Y., Ono, M., Sato, M., Sugiyama, T., Kanehisa, H., & Isaka, T. (2023). Triceps surae muscle hypertrophy is greater after standing versus seated calf-raise training. *Frontiers in Physiology*, 14, 1272106. (PubMed/NIH)
11. Fenwick, C. M., Brown, S. H., & McGill, S. M. (2009). Comparison of different rowing exercises: trunk muscle activation and lumbar spine motion, load, and stiffness. *Journal of Strength and Conditioning Research*, 23(2), 350–358. (PubMed/NIH)
12. Youdas, J. W., Amundson, C. L., Cicero, K. S., Hahn, J. J., Harezlak, D. T., & Hollman, J. H. (2010). Surface electromyographic activation patterns and elbow joint motion during a pull-up, chin-up, or perfect-pullup rotational exercise. *Journal of Strength and Conditioning Research*, 24(12), 3404–3414. (PubMed/NIH)
13. Cogley, R. M., Archambault, T. A., Fibeger, J. F., Koverman, M. M., Youdas, J. W., & Hollman, J. H. (2005). Comparison of muscle activation using various hand positions during the push-up exercise. *Journal of Strength and Conditioning Research*, 19(3), 628–633. (PubMed/NIH)
14. Freeman, S., Karpowicz, A., Gray, J., & McGill, S. (2006). Quantifying muscle patterns and spine load during various forms of the push-up. *Medicine & Science in Sports & Exercise*, 38(3), 570–577. (PubMed/NIH)
15. Schoenfeld, B. J., Ogborn, D. I., & Krieger, J. W. (2015). Effect of repetition duration during resistance training on muscle hypertrophy: a systematic review and meta-analysis. *Sports Medicine*, 45(4), 577–585. (PubMed/NIH)
16. Wilk, M., Zajac, A., & Tufano, J. J. (2021). The influence of movement tempo during resistance training on muscular strength and hypertrophy responses: a review. *Sports Medicine*, 51(8), 1629–1650. (PubMed/NIH)

---

## 7. Phương pháp nghiên cứu

- Thực hiện 8 truy vấn học thuật đa nguồn qua `search_web` ưu tiên PubMed/NIH và các tạp chí khoa học thể thao bình duyệt (`JSCR`, `MSSE`, `EJSS`, `Sports Medicine`, `Frontiers in Physiology`, `IJERPH`).
- Đối chiếu trực tiếp với danh mục 27 bài hiện hành trong `docs/exercise-guides/guides.json` sau khi áp dụng Phương án 1.
- Tách bạch rõ phần có bằng chứng MRI/EMG trực tiếp với các bài nội suy từ mặt phẳng khớp giải phẫu (`Face Pull`, `Hammer Curl`, `Lunge`, `Leg Press`).
