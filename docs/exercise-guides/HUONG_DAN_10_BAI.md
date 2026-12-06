# Nội dung hướng dẫn 10 bài tập (giai đoạn 1, chờ duyệt)

Tài liệu này là nội dung sẽ nạp vào cột `BAI_TAP.HuongDan` ở giai đoạn 2. Mỗi câu có số nguồn ở cuối, danh sách nguồn ở mục cuối (IEEE).

Cách soạn:
- Kỹ thuật, tư thế, phát lực, hít thở và lỗi thường gặp lấy từ thư viện bài tập của ACE [2]–[12]. Câu chữ là lời viết lại bằng tiếng Việt, không dịch nguyên văn.
- Nguyên ủy và chức năng cơ lấy từ giáo trình OpenStax [1]. Bám tận nào OpenStax không ghi thì lấy từ bài Wikipedia tương ứng [15]–[28] (các bài này trích Gray's Anatomy 1918).
- "Co" và "giãn" của từng cơ trong mỗi pha được suy ra từ chức năng cơ trong [1]: cơ làm khớp chuyển động theo đúng chức năng của nó thì ngắn lại (co), chuyển động ngược lại thì dài ra (giãn có kiểm soát).
- Chỗ nào nguồn không nói thì ghi rõ "nguồn không nêu". Không tự thêm số giây, số độ.

Mức độ chính xác: đã đối chiếu tài liệu, **chưa được huấn luyện viên hay chuyên gia y khoa kiểm định**. Cần một người có chuyên môn đọc lại trước khi đưa cho hội viên thật.

Bài tập lấy theo bảng `BAI_TAP` trong database dev (dữ liệu mẫu).

---

## A. Bảng cơ: nguyên ủy, bám tận, chức năng

| # | Cơ | Nguyên ủy (điểm bám gốc) | Bám tận (điểm bám ngọn) | Chức năng chính |
|---|---|---|---|---|
| M1 | Cơ ngực lớn (pectoralis major) | Xương đòn, xương ức, sụn sườn 1–6 (hoặc 1–7), cân cơ chéo bụng ngoài [1] | Mép ngoài rãnh gian củ xương cánh tay [15] | Đưa cánh tay ra trước và khép hai khuỷu lại gần nhau [1] |
| M2 | Cơ delta (deltoid) | 1/3 ngoài xương đòn, mỏm cùng vai, gai vai [1], [16] | Lồi củ delta xương cánh tay [16] | Nâng (dạng) cánh tay; phần trước gập vai, phần sau duỗi vai [1] |
| M3 | Cơ lưng rộng, "lưng xô" (latissimus dorsi) | Gai đốt sống ngực T7–T12, các đốt dưới, xương sườn 9–12, mào chậu [1] | Đáy rãnh gian củ xương cánh tay [17] | Kéo khuỷu ra sau và xuống, khép cánh tay vào thân [1] |
| M4 | Cơ thang (trapezius) | Xương chẩm, cột sống cổ–ngực [1] | 1/3 ngoài xương đòn, mỏm cùng vai, gai vai [1] | Nhún vai, kéo hai bả vai lại gần nhau, hạ bả vai [1] |
| M5 | Cơ trám lớn (rhomboid major) | Gai đốt sống T2–T5 [1] | Bờ trong xương bả vai [1] | Kéo bả vai vào trong, giữ vững bả vai [1] |
| M6 | Cơ răng cưa trước (serratus anterior) | Mặt ngoài xương sườn 1–8 (hoặc 1–9) [1] | Mặt trước bờ trong xương bả vai [1] | Đẩy bả vai ra trước, đưa tay từ bên thân ra trước [1] |
| M7 | Cơ nhị đầu cánh tay (biceps brachii) | Mỏm quạ và củ trên ổ chảo xương bả vai [1] | Lồi củ xương quay và cân cơ nhị đầu [18] | Gập khuỷu, ngửa cẳng tay, phụ gập vai [1] |
| M8 | Cơ cánh tay (brachialis) | Mặt trước đầu dưới xương cánh tay [1] | Mỏm vẹt và lồi củ xương trụ [20] | Gập khuỷu, tăng lực khi gập [1] |
| M9 | Cơ tam đầu cánh tay (triceps brachii) | Củ dưới ổ chảo xương bả vai, mặt sau thân xương cánh tay [1] | Mỏm khuỷu xương trụ [19] | Duỗi khuỷu [1] |
| M10 | Cơ thẳng bụng (rectus abdominis) | Mào mu và khớp mu [1] | Xương ức, sụn sườn 5–7 [1] | Gập thân (cột sống) [1] |
| M11 | Cơ ngang bụng (transversus abdominis) | Xương chậu, sụn sườn 5–10 [1] (Wikipedia ghi sụn sườn 7–12 [28], hai nguồn khác nhau) | Xương ức, đường trắng giữa bụng, xương mu [1] | Ép ổ bụng [1] |
| M12 | Cơ chéo bụng ngoài và trong (obliques) | Xương sườn 5–12, xương chậu [1] | Xương sườn 7–10, đường trắng, xương chậu [1] | Xoay thân, nghiêng thân sang bên [1] |
| M13 | Cơ dựng sống (erector spinae) | Gai đốt sống T9–T12, dốc trong mào chậu mặt sau [21] | Gai đốt sống T1–T2 và các đốt sống cổ [21] | Duỗi cột sống, kiểm soát gập và xoay, giữ đường cong thắt lưng [1] |
| M14 | Cơ mông lớn (gluteus maximus) | Mặt sau xương chậu, xương cùng, xương cụt [1] | Lồi củ mông xương đùi và dải chậu chày [22] | Duỗi hông, đưa đùi ra sau [1] |
| M15 | Cơ mông nhỡ (gluteus medius) | Mặt ngoài xương chậu [1] | Mấu chuyển lớn xương đùi [23] | Dạng đùi (đưa đùi sang bên) [1] |
| M16 | Cơ tứ đầu đùi (quadriceps): thẳng đùi, rộng ngoài, rộng trong, rộng giữa | Thẳng đùi: gai chậu trước dưới và bờ trên ổ cối. Rộng ngoài: mấu chuyển lớn, đường gian mấu, đường ráp. Rộng trong: đường ráp, đường gian mấu. Rộng giữa: đầu trên thân xương đùi [1] | Gân chung bám vào xương bánh chè, rồi tiếp bằng dây chằng bánh chè xuống lồi củ xương chày [1] | Duỗi gối; thẳng đùi phụ gập hông [1] |
| M17 | Nhóm cơ đùi sau (hamstrings): nhị đầu đùi, bán gân, bán màng | Ụ ngồi; nhị đầu đùi có thêm đầu ở đường ráp và đầu dưới xương đùi [1] | Nhị đầu đùi: chỏm xương mác [24]. Bán gân: mặt trong đầu trên xương chày [25]. Bán màng: lồi cầu trong xương chày [26] | Gập gối, duỗi hông [1] |
| M18 | Cơ khép lớn (adductor magnus) | Ngành ngồi, ngành mu, ụ ngồi [1] | Đường ráp và củ cơ khép xương đùi [27] | Khép đùi, phụ duỗi hông [1] |
| M19 | Cơ bụng chân (gastrocnemius) | Lồi cầu trong và ngoài xương đùi [1] | Xương gót, qua gân gót (Achilles) [1] | Gấp gan bàn chân (kiễng gót), phụ gập gối [1] |
| M20 | Cơ dép (soleus) | Đầu trên xương chày, xương mác, màng gian cốt [1] | Xương gót, qua gân gót [1] | Gấp gan bàn chân, giữ tư thế khi đi [1] |

---

## B. Hít thở: nguyên tắc chung

- Hít vào ở pha hạ hoặc trả tạ về, thở ra khi dùng sức [2].
- Không nín thở trong lúc nâng tạ. Hít vào rồi nín thở trong khi đẩy (nghiệm pháp Valsalva) có thể làm huyết áp tăng rất cao, gây chóng mặt hoặc ngất [13]. Một nghiên cứu với bài đạp đùi nặng ghi nhận huyết áp thấp hơn rõ khi thở ra thay vì nín thở [14].
- Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng [13].

Bài nào trang ACE không ghi cách thở thì áp dụng nguyên tắc trên, và có ghi chú "theo nguyên tắc chung".

---

## C. Từng bài

### 1. Squat (bodyweight squat)

- **Dụng cụ:** không cần [2]
- **Cơ chính:** M14 cơ mông lớn, M16 tứ đầu đùi [2]
- **Cơ phụ và giữ ổn định:** M17 đùi sau, M13 dựng sống [2]

**Chuẩn bị**
1. Đứng hai chân rộng hơn hông một chút, mũi chân hơi xoay ra ngoài, tay để hai bên [2].
2. Kéo hai bả vai xuống và ra sau [2].

**Các bước**
1. Gồng chặt bụng, ngực mở, đầu hơi ngẩng, dồn trọng lượng về phía gót [2].
2. Đẩy hông ra sau rồi hạ xuống, để gối tiến ra trước từ từ, kiểm soát cẳng chân không đổ về trước quá mức [2].
3. Hạ tới khi đùi song song với sàn hoặc gần song song. Dừng sớm hơn nếu gót bắt đầu nhấc lên hoặc lưng bắt đầu cong [2].
4. Đứng lên: đạp chân xuống sàn bằng gót, duỗi hông và gối cùng lúc, hông và thân đi lên cùng nhau [2].

**Tư thế cần giữ** (chú thích trên sơ đồ)
- ① Lưng phẳng, ngực mở trong suốt động tác [2]
- ② Gối thẳng hướng ngón chân thứ hai, không đổ vào trong hay bẻ ra ngoài [2]
- ③ Gót luôn chạm sàn [2]
- ④ Ở điểm thấp nhất, nhìn ngang thì cẳng chân và thân trên gần song song nhau [2]

**Phát lực:** đạp sàn qua gót, hông và thân lên cùng tốc độ [2].

**Hít thở:** hít vào khi hạ xuống, thở ra khi đứng lên [2].

**Co và giãn** (suy từ chức năng cơ [1])
- Pha xuống: cơ mông lớn và tứ đầu đùi dài ra, tức giãn có kiểm soát.
- Pha lên: hai cơ này ngắn lại (co) để duỗi hông và gối.

**Lỗi thường gặp**
- Lưng cong khi xuống sâu. Sửa: chỉ xuống tới độ sâu còn giữ được lưng phẳng [2].
- Gót nhấc lên. Sửa: dồn trọng lượng về gót, giảm độ sâu [2].
- Gối đổ vào trong. Sửa: giữ gối hướng theo ngón chân thứ hai [2].

### 2. Lunge (forward lunge)

- **Dụng cụ:** không cần [3]
- **Cơ chính:** M14 cơ mông lớn, M16 tứ đầu đùi, M17 đùi sau [3]
- **Giữ ổn định:** M15 mông nhỡ, M12 cơ chéo bụng, M11 ngang bụng [3]

**Chuẩn bị**
1. Đứng hai chân sát nhau [3].
2. Kéo bả vai xuống và ra sau nhưng không ưỡn thắt lưng, gồng bụng giữ cột sống cứng [3].

**Các bước**
1. Nhấc một chân lên, đứng thăng bằng trên chân kia một nhịp [3].
2. Bước chân ra trước, gót chạm sàn trước, rồi dồn trọng lượng sang chân trước [3].
3. Hạ hông thẳng xuống sàn, không đẩy hông về trước. Hạ tới độ sâu thoải mái hoặc tới khi đùi trước song song với sàn, cẳng chân hơi nghiêng về trước. Thân có thể hơi gập ở hông nhưng lưng vẫn phẳng [3].
4. Đạp mạnh chân trước để trở về tư thế đứng [3].

**Tư thế cần giữ**
- ① Thân không nghiêng hay lắc sang hai bên [3]
- ② Chân đứng yên tại chỗ, không xê dịch [3]
- ③ Lưng phẳng [3]

**Phát lực:** đạp chân trước để về, lực từ tứ đầu đùi và cơ mông [3].

**Hít thở:** trang ACE không ghi. Theo nguyên tắc chung: hít vào khi hạ xuống, thở ra khi đạp về [2].

**Co và giãn** (suy từ [1]): ở chân trước, cơ mông lớn và tứ đầu đùi giãn khi hạ, co khi đạp lên.

**Lỗi thường gặp**
- Đẩy hông về trước làm gối vượt xa. Sửa: nghĩ tới việc hạ hông thẳng xuống [3].
- Lắc người sang bên. Sửa: tập đứng một chân cho vững trước [3].

### 3. Push-up (chống đẩy)

- **Dụng cụ:** không cần [4]
- **Cơ chính:** M1 cơ ngực lớn, M2 cơ delta (phần trước và giữa), M9 tam đầu [4]
- **Giữ ổn định:** M10 cơ thẳng bụng, M14 cơ mông lớn, M16 tứ đầu đùi (gồng để giữ thân thẳng) [4]

**Chuẩn bị**
1. Quỳ trên thảm, cúi người đặt hai lòng bàn tay xuống sàn rộng bằng vai, ngón tay hướng ra trước hoặc hơi xoay vào [4].
2. Dồn người tới khi vai nằm ngay trên bàn tay [4].
3. Duỗi thẳng người, hông và gối không gập. Gồng bụng, mông và đùi. Đầu thẳng hàng với cột sống. Hai chân khép, mũi chân chống sàn [4].

**Các bước**
1. Hạ người xuống với thân cứng như tấm ván, tới khi ngực hoặc cằm chạm sàn [4].
2. Đẩy người lên, như đang đẩy mặt sàn ra xa, tới khi khuỷu duỗi hẳn [4].

**Tư thế cần giữ**
- ① Thắt lưng không võng xuống [4]
- ② Hông không nhô lên [4]
- ③ Đầu thẳng hàng với cột sống, không cúi hay ngẩng [4]

**Phát lực:** "đẩy sàn ra xa". Dồn lực qua gót bàn tay và mép ngoài lòng bàn tay để vai vững hơn [4].

**Biến thể:** để bàn tay hướng thẳng ra trước, khuỷu khép sát thân. Cách này dồn tải sang tam đầu và có thể giảm áp lực lên vai [4].

**Hít thở:** trang ACE không ghi. Theo nguyên tắc chung: hít vào khi hạ xuống, thở ra khi đẩy lên [2].

**Co và giãn** (suy từ [1])
- Pha xuống: ngực lớn, delta trước và tam đầu giãn.
- Pha lên: ba cơ này co để đưa cánh tay ra trước và duỗi khuỷu.

**Lỗi thường gặp**
- Võng lưng. Sửa: gồng bụng và mông suốt hiệp [4].
- Nhô hông. Sửa: giữ người thẳng một đường từ đầu tới gót [4].

### 4. Dumbbell Bench Press (đẩy tạ đơn trên ghế phẳng)

- **Dụng cụ:** ghế phẳng, 2 tạ đơn [5]
- **Cơ chính:** M1 cơ ngực lớn, M2 cơ delta (trước, giữa), M9 tam đầu [5]

**Chuẩn bị**
1. Cầm hai tạ, nằm ngửa trên ghế phẳng, hai bàn chân đặt chắc trên sàn [5].
2. Kéo bả vai xuống và ra sau, ép vào ghế. Đầu, vai, mông chạm ghế, chân chạm sàn suốt bài [5].
3. Nắm tạ lòng bàn tay hướng về phía chân, ngón cái quấn quanh tay cầm. Đẩy tạ lên tới khi khuỷu duỗi hẳn, tạ ngang hoặc hơi thấp hơn tầm mắt, cổ tay thẳng [5].
4. Cần người hỗ trợ khi tạ nặng [5].

**Các bước**
1. Hạ tạ có kiểm soát về giữa ngực, hơi mở ra về phía nách, chạm ngực nhẹ, không nảy [5].
2. Đẩy tạ lên tới khi khuỷu duỗi hẳn [5].
3. Hết hiệp thì ra hiệu cho người hỗ trợ đỡ tạ [5].

**Tư thế cần giữ**
- ① Thắt lưng không ưỡn cong khỏi ghế [5]
- ② Cổ tay thẳng hàng với cẳng tay [5]
- ③ Đầu, vai, mông luôn chạm ghế, chân chạm sàn [5]

**Phát lực:** đẩy thẳng lên từ ngực. Khép khuỷu gần thân thì dồn nhiều vào tam đầu, mở khuỷu thì dồn nhiều vào ngực [5].

**Hít thở:** hít vào khi hạ tạ, thở ra khi đẩy lên [5].

**Co và giãn** (suy từ [1]): ngực lớn và tam đầu giãn khi hạ, co khi đẩy.

**Lỗi thường gặp**
- Nảy tạ khỏi ngực. Sửa: chạm nhẹ rồi mới đẩy [5].
- Ưỡn lưng để đẩy. Sửa: giảm tạ, giữ mông chạm ghế [5].
- Gập cổ tay. Sửa: giữ cổ tay thẳng [5].

### 5. One-arm Dumbbell Row (kéo tạ đơn một tay)

- **Dụng cụ:** ghế phẳng, 1 tạ đơn [6]
- **Vùng cơ ACE ghi:** lưng [6]
- **Cơ tham gia** (ACE không liệt kê tên cơ; danh sách dưới suy từ chức năng cơ [1]): M3 lưng rộng (kéo cánh tay ra sau), M5 trám lớn và M4 cơ thang (kéo bả vai vào trong), M7 nhị đầu và M8 cơ cánh tay (gập khuỷu)

**Chuẩn bị**
1. Tay phải cầm tạ. Gối trái và tay trái chống lên ghế, tay trái ngay dưới vai, gối trái ngay dưới hông [6].
2. Gồng bụng. Lưng phẳng, đầu thẳng hàng với cột sống [6].
3. Kéo bả vai xuống và ra sau nhưng không ưỡn thắt lưng, giữ nguyên tư thế đó [6].
4. Thả tay phải duỗi thẳng xuống sàn, không xoay thân, không xệ vai [6].

**Các bước**
1. Kéo tạ lên bằng cách gập khuỷu, đưa cánh tay ra sau, tay sát thân. Dừng ở điểm cao nhất có thể mà thân chưa phải xoay [6].
2. Hạ tạ chậm về vị trí đầu, vẫn giữ lưng phẳng và bả vai không trượt ra [6].
3. Làm xong một bên rồi đổi tay.

**Tư thế cần giữ**
- ① Lưng phẳng [6]
- ② Thân không xoay khi kéo [6]
- ③ Bả vai giữ ở tư thế kéo về sau [6]

**Phát lực:** đưa khuỷu ra sau, không giật bằng cổ tay [6]. Có thể nhìn gương để kiểm tra lưng, vai và độ xoay thân [6].

**Hít thở:** thở ra khi kéo lên, hít vào khi hạ xuống [6].

**Co và giãn** (suy từ [1]): lưng rộng, trám lớn và nhị đầu co khi kéo lên, giãn khi hạ.

**Lỗi thường gặp**
- Xoay thân để kéo cao hơn. Sửa: dừng ở điểm cao nhất mà thân vẫn yên [6].
- Lưng cong. Sửa: gồng bụng, giữ lưng phẳng [6].

### 6. Pull-up (kéo xà)

- **Dụng cụ:** xà đơn [7]
- **Cơ chính:** M3 lưng rộng [7]
- **Cơ phụ** (suy từ chức năng [1]): M7 nhị đầu, M8 cơ cánh tay (gập khuỷu), M5 trám lớn và M4 cơ thang (giữ bả vai)

**Chuẩn bị**
1. Đứng dưới xà, nắm xà lòng bàn tay hướng ra trước, ngón cái quấn quanh xà [7].
2. Bắt chéo hai chân, gồng bụng, đầu thẳng hàng với thân, cổ tay thẳng [7].
3. Kéo bả vai ra sau và xuống, giữ nguyên tư thế đó suốt bài [7].

**Các bước**
1. Kéo người lên bằng cách gập khuỷu và kéo khuỷu xuống về phía hông [7].
2. Lên tới khi cằm ngang xà, dừng một nhịp [7].
3. Hạ chậm tới khi tay duỗi thẳng hẳn [7].

**Tư thế cần giữ**
- ① Thân thẳng đứng, không đu người [7]
- ② Bả vai kéo xuống và ra sau suốt động tác [7]
- ③ Cổ tay thẳng [7]

**Phát lực:** nghĩ tới việc kéo khuỷu xuống sàn, khuỷu ở vị trí khoảng 3 giờ và 9 giờ [7].

**Hít thở:** thở ra chậm khi kéo lên [7]. Pha hạ ACE không ghi; theo nguyên tắc chung là hít vào [2].

**Co và giãn** (suy từ [1]): lưng rộng và nhị đầu co khi kéo lên, giãn khi hạ.

**Lỗi thường gặp**
- Đu người lấy đà. Sửa: bắt chéo chân, gồng bụng [7].
- Thả rơi khi hạ. Sửa: hạ chậm [7].

### 7. Dumbbell Shoulder Press (đẩy tạ đơn qua đầu, ngồi)

- **Dụng cụ:** ghế có tựa lưng, 2 tạ đơn [8]
- **Cơ chính:** M2 cơ delta (trước, giữa, sau), M9 tam đầu [8]

**Chuẩn bị**
1. Ngồi tựa lưng sao cho đầu, vai, mông chạm ghế, bàn chân đặt chắc trên sàn. Gồng bụng [8].
2. Đưa tạ lên ngang vai, lòng bàn tay hướng ra trước, hai tay rộng bằng hoặc hơn vai một chút, cổ tay thẳng [8].
3. Kéo bả vai xuống và ra sau, giữ suốt bài [8].

**Các bước**
1. Đẩy tạ lên qua đầu tới khi khuỷu duỗi hẳn. Khuỷu có thể hơi hướng ra trước cho thoải mái [8].
2. Hạ tạ có kiểm soát về ngang vai. Chủ động kéo tạ xuống bằng cơ lưng, không để tạ rơi theo trọng lực [8].

**Tư thế cần giữ**
- ① Thắt lưng không ưỡn [8]
- ② Cổ tay thẳng [8]
- ③ Đầu, vai, mông luôn chạm ghế [8]

**Phát lực:** đẩy thẳng lên, thân giữ cứng [8].

**Hít thở:** thở ra khi đẩy lên, hít vào khi hạ xuống [8].

**Co và giãn** (suy từ [1]): delta và tam đầu co khi đẩy, giãn khi hạ.

**Lỗi thường gặp**
- Ưỡn lưng để đẩy tạ nặng. Sửa: giảm tạ, giữ lưng chạm ghế [8].
- Thả tạ rơi. Sửa: hạ chậm, chủ động kéo xuống [8].

### 8. Romanian Deadlift

- **Dụng cụ:** trang ACE dùng thanh đòn [9]. Database mô tả bài với tạ đơn. Cách thực hiện giống nhau: tạ đi sát chân.
- **Cơ chính:** M14 cơ mông lớn, M17 đùi sau [9]
- **Giữ ổn định** (suy từ [1]): M13 dựng sống giữ lưng thẳng, M18 cơ khép lớn phụ duỗi hông

**Chuẩn bị**
1. Cầm tạ bằng hai tay, tạ đặt trước đùi [9].
2. Gối hơi chùng, lưng thẳng [9].

**Các bước**
1. Đẩy hông ra sau, hạ tạ dọc theo chân xuống phía sàn tới khi thấy căng dọc mặt sau đùi [9].
2. Đạp gót xuống sàn, kéo gối về sau để đứng thẳng lên, tạ vẫn sát người [9].

**Tư thế cần giữ**
- ① Lưng thẳng suốt động tác [9]
- ② Gối giữ độ chùng cố định, không gập thêm [9]
- ③ Tạ đi sát chân [9]

**Phát lực:** đạp gót xuống sàn và kéo gối ra sau [9].

**Hít thở:** trang ACE không ghi. Theo nguyên tắc chung: hít vào khi hạ, thở ra khi đứng lên [2]. Không nín thở [13].

**Co và giãn** (suy từ [1])
- Pha hạ: cơ mông lớn và đùi sau giãn dài. Đây là lúc thấy căng sau đùi.
- Pha lên: hai nhóm cơ này co để duỗi hông.

**Lỗi thường gặp**
- Cong lưng khi hạ. Sửa: chỉ hạ tới khi thấy căng sau đùi [9].
- Tạ rời xa chân. Sửa: giữ tạ sát đùi và ống chân [9].

### 9. Plank (front plank)

- **Dụng cụ:** không cần [10]
- **Cơ chính:** M10 cơ thẳng bụng, M11 ngang bụng, M13 dựng sống [10]

**Chuẩn bị**
1. Nằm sấp trên thảm, khuỷu sát thân và ngay dưới vai, lòng bàn tay úp, tay hướng ra trước [10].
2. Gồng đùi để duỗi thẳng chân, mũi chân chống sàn. Gồng bụng cho thân cứng lại [10].

**Các bước**
1. Nâng cả thân lên khỏi sàn, thân và chân giữ cứng [10].
2. Giữ tư thế theo thời gian đặt ra (từ 5 giây trở lên) [10].
3. Hạ người xuống sàn, vẫn giữ thân cứng và gối thẳng, rồi thả lỏng [10].

**Tư thế cần giữ**
- ① Thắt lưng không võng [10]
- ② Hông không nhô cao [10]
- ③ Gối thẳng [10]
- ④ Không nhún vai, vai ngay trên khuỷu [10]

**Phát lực:** bài giữ tĩnh. Lực đến từ việc gồng bụng, gồng đùi và giữ vai vững [10].

**Hít thở:** tiếp tục thở đều trong lúc giữ, không nín thở [10].

**Co và giãn:** cơ bụng và dựng sống co tĩnh (gồng mà không đổi chiều dài) để giữ thân thẳng. Không có pha giãn. Hoạt cảnh sẽ hiện cơ sáng đều thay vì co giãn.

**Lỗi thường gặp**
- Võng lưng. Sửa: gồng bụng và mông [10].
- Nhún vai. Sửa: đẩy sàn ra xa bằng cẳng tay, vai ngay trên khuỷu [10].
- **An toàn:** đau thắt lưng thì dừng ngay và hỏi bác sĩ [10].

### 10. Dumbbell Biceps Curl (cuốn tạ đơn)

- **Dụng cụ:** 2 tạ đơn. ACE có bản ngồi [11]; database mô tả bản đứng. Phần dùng chung lấy từ [11], phần riêng cho tư thế đứng lấy từ [12].
- **Cơ chính:** M7 nhị đầu [11]
- **Cơ phụ:** M8 cơ cánh tay [1]

**Chuẩn bị**
1. Bản ngồi: ngồi tựa lưng, đầu, vai, mông chạm ghế, bàn chân đặt phẳng trên sàn [11]. Bản đứng: đứng thẳng, khuỷu sát hai bên thân [12].
2. Nắm tạ lòng bàn tay ngửa ra trước, tay buông sát thân [11].
3. Kéo bả vai xuống và ra sau [11].

**Các bước**
1. Gập hai khuỷu cùng lúc, đưa tạ lên về phía ngực [11].
2. Hạ chậm về vị trí ban đầu [11], [12].

**Tư thế cần giữ**
- ① Khuỷu không đưa ra trước, ghim sát thân [11], [12]
- ② Không ưỡn lưng, ngực giữ yên [11], [12]
- ③ Cổ tay thẳng hàng với cẳng tay [11]
- ④ Không nhún vai [11]

**Phát lực:** chỉ dùng cánh tay, thân không đánh đà [12].

**Hít thở:** thở ra khi cuốn lên, hít vào khi hạ xuống [11].

**Co và giãn** (suy từ [1]): nhị đầu và cơ cánh tay co khi cuốn lên, giãn khi hạ.

**Lỗi thường gặp**
- Đánh đà bằng lưng. Sửa: giữ ngực yên, giảm tạ [12].
- Khuỷu trôi ra trước. Sửa: ghim khuỷu sát thân [11].

---

## D. Lưu ý an toàn (hiện ở mọi bài)

- Dừng tập nếu đau khớp hoặc đau thắt lưng [10].
- Người có bệnh tim mạch hoặc huyết áp cao: hỏi bác sĩ trước khi tập nặng, và không nín thở khi nâng tạ [13].
- Nội dung chỉ để tham khảo, không thay thế tư vấn y khoa.

---

## E. Tài liệu tham khảo (IEEE)

[1] J. G. Betts *et al.*, *Anatomy and Physiology 2e*. Houston, TX, USA: OpenStax, 2022, sec. 11.3–11.6. [Online]. Available: https://openstax.org/books/anatomy-and-physiology-2e/pages/11-5-muscles-of-the-pectoral-girdle-and-upper-limbs (truy cập 05/12/2026). Mục 11.3: .../11-3-axial-muscles-of-the-head-neck-and-back; mục 11.4: .../11-4-axial-muscles-of-the-abdominal-wall-and-thorax; mục 11.6: .../11-6-appendicular-muscles-of-the-pelvic-girdle-and-lower-limbs.

[2] American Council on Exercise, "Bodyweight Squat," *ACE Exercise Library*. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/135/bodyweight-squat/ (truy cập 05/12/2026).

[3] American Council on Exercise, "Forward Lunge," *ACE Exercise Library*. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/94/forward-lunge/ (truy cập 05/12/2026).

[4] American Council on Exercise, "Push-up," *ACE Exercise Library*. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/41/push-up/ (truy cập 05/12/2026).

[5] American Council on Exercise, "Chest Press," *ACE Exercise Library*. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/19/chest-press/ (truy cập 05/12/2026).

[6] American Council on Exercise, "Single-arm Row," *ACE Exercise Library*. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/126/single-arm-row/ (truy cập 05/12/2026).

[7] American Council on Exercise, "Pull-ups," *ACE Exercise Library*. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/191/pull-ups/ (truy cập 05/12/2026).

[8] American Council on Exercise, "Seated Overhead Press," *ACE Exercise Library*. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/45/seated-overhead-press/ (truy cập 05/12/2026).

[9] American Council on Exercise, "Romanian Deadlift," *ACE Exercise Library*. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/317/romanian-deadlift/ (truy cập 05/12/2026).

[10] American Council on Exercise, "Front Plank," *ACE Exercise Library*. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/32/front-plank/ (truy cập 05/12/2026).

[11] American Council on Exercise, "Seated Biceps Curl," *ACE Exercise Library*. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/44/seated-biceps-curl/ (truy cập 05/12/2026).

[12] American Council on Exercise, "Bicep Curl," *ACE Exercise Library*. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/70/bicep-curl/ (truy cập 05/12/2026).

[13] A. Zaleski, "Exercise for the prevention and treatment of hypertension," American College of Sports Medicine. [Online]. Available: https://acsm.org/exercise-for-the-prevention-and-treatment-of-hypertension/ (truy cập 05/12/2026).

[14] J. A. Narloch and M. E. Brandstater, "Influence of breathing technique on arterial blood pressure during heavy weight lifting," *Arch. Phys. Med. Rehabil.*, vol. 76, no. 5, pp. 457–462, 1995. PMID: 7741618.

[15] "Pectoralis major," *Wikipedia*. [Online]. Available: https://en.wikipedia.org/wiki/Pectoralis_major (truy cập 05/12/2026).

[16] "Deltoid muscle," *Wikipedia*. [Online]. Available: https://en.wikipedia.org/wiki/Deltoid_muscle (truy cập 05/12/2026).

[17] "Latissimus dorsi muscle," *Wikipedia*. [Online]. Available: https://en.wikipedia.org/wiki/Latissimus_dorsi_muscle (truy cập 05/12/2026).

[18] "Biceps," *Wikipedia*. [Online]. Available: https://en.wikipedia.org/wiki/Biceps (truy cập 05/12/2026).

[19] "Triceps," *Wikipedia*. [Online]. Available: https://en.wikipedia.org/wiki/Triceps (truy cập 05/12/2026).

[20] "Brachialis muscle," *Wikipedia*. [Online]. Available: https://en.wikipedia.org/wiki/Brachialis_muscle (truy cập 05/12/2026).

[21] "Erector spinae muscles," *Wikipedia*. [Online]. Available: https://en.wikipedia.org/wiki/Erector_spinae_muscles (truy cập 05/12/2026).

[22] "Gluteus maximus," *Wikipedia*. [Online]. Available: https://en.wikipedia.org/wiki/Gluteus_maximus (truy cập 05/12/2026).

[23] "Gluteus medius," *Wikipedia*. [Online]. Available: https://en.wikipedia.org/wiki/Gluteus_medius (truy cập 05/12/2026).

[24] "Biceps femoris muscle," *Wikipedia*. [Online]. Available: https://en.wikipedia.org/wiki/Biceps_femoris_muscle (truy cập 05/12/2026).

[25] "Semitendinosus muscle," *Wikipedia*. [Online]. Available: https://en.wikipedia.org/wiki/Semitendinosus_muscle (truy cập 05/12/2026).

[26] "Semimembranosus muscle," *Wikipedia*. [Online]. Available: https://en.wikipedia.org/wiki/Semimembranosus_muscle (truy cập 05/12/2026).

[27] "Adductor magnus muscle," *Wikipedia*. [Online]. Available: https://en.wikipedia.org/wiki/Adductor_magnus_muscle (truy cập 05/12/2026).

[28] "Transverse abdominal muscle," *Wikipedia*. [Online]. Available: https://en.wikipedia.org/wiki/Transverse_abdominal_muscle (truy cập 05/12/2026).

---

## F. Điểm cần người duyệt quyết định

1. **Bám tận của 13 cơ lấy từ Wikipedia** vì OpenStax không ghi. Nếu giảng viên không chấp nhận Wikipedia làm nguồn, cần đối chiếu lại với sách giải phẫu in. NCBI StatPearls và Bartleby (Gray's Anatomy) không truy cập tự động được.
2. **Cơ ngang bụng:** OpenStax ghi nguyên ủy ở sụn sườn 5–10, Wikipedia ghi 7–12. Tài liệu này đang theo OpenStax.
3. **Bài Row và Pull-up:** ACE không liệt kê tên cơ phụ. Danh sách cơ phụ ở hai bài này em suy từ chức năng cơ trong [1].
4. **Nhịp tập (số giây):** ACE chỉ ghi "chậm, có kiểm soát", không ghi số giây, nên tài liệu không đưa số giây vào.
5. **Romanian Deadlift và Biceps Curl:** dụng cụ hoặc tư thế trên ACE khác với mô tả trong database (thanh đòn so với tạ đơn, ngồi so với đứng). Đã ghi chú ở từng bài.
