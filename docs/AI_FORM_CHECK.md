# Phân tích động tác bằng AI trong app hội viên

Đặc tả chức năng phân tích động tác bằng AI (xử lý trên điện thoại). Giao diện: màn "Đồng ý dùng camera", "Phân tích động tác", "Kết quả", "Xem lại động tác" (xem mục 9).

## 1. Yêu cầu của chủ dự án
1. Hội viên cho phép app dùng camera để theo dõi chuyển động.
2. Sau khi quay xong, app chiếu lại một clip hiển thị mô hình cơ bắp chuyển động. Clip KHÔNG chứa hình ảnh của người tập.
3. Trên sơ đồ cơ thể, nhóm cơ nào tham gia bài tập thì sáng màu nổi bật.
4. Khi tập sai, app hướng dẫn tập chính xác hơn. Cơ sở của hướng dẫn: xem mục 4.

## 2. Phạm vi tuần 7
- Làm trọn một bài: **Squat** (quay nghiêng người). Bài thứ hai (hít đất) chỉ làm khi bài một đã chạy và đo xong.
- Chế độ hiển thị: "Cơ bắp" và "Khung xương". Làm khung xương trước, thêm lớp cơ bắp sau.
- Đây là chức năng THỬ NGHIỆM. Mọi màn hình ghi "Kết quả thử nghiệm, chỉ để tham khảo".
- Không chẩn đoán y tế, không khuyên điều trị chấn thương.

## 3. Quyền riêng tư và đồng ý (bắt buộc)
- Camera chỉ bật sau khi hội viên bấm "Cho phép và bắt đầu" ở màn đồng ý, và tắt ngay khi dừng hoặc rời màn hình.
- Xử lý TRÊN ĐIỆN THOẠI. Không ghi video, không chụp ảnh, không gửi hình lên máy chủ. Khung hình thu nhỏ và tọa độ khớp chỉ nằm trong bộ nhớ tới khi rời màn kết quả.
- Clip xem lại được VẼ LẠI từ tọa độ khớp, nên không bao giờ chứa hình người. Đây cũng là cách đáp ứng yêu cầu số 2.
- Từ 24/12/2026 app không ghi tọa độ khớp ra tệp; đăng xuất xóa tệp của bản cũ. Máy chủ chỉ nhận bản tóm tắt (mục 7).
- Lưu thời điểm đồng ý trên máy (khóa `fitgym.ai.cameraConsentAt` trong `flutter_secure_storage`). **Đã chốt 30/11/2026: KHÔNG ghi bản đồng ý lên máy chủ**, vì không có hình ảnh nào rời máy; không thêm bảng. Nút "Thu hồi đồng ý dùng camera" và thao tác đăng xuất đều xóa thời điểm đồng ý.
- Từ chối quyền camera: hiển thị hướng dẫn mở Cài đặt, các chức năng khác vẫn dùng bình thường.

## 4. Hướng dẫn sửa lỗi dựa trên gì
Có ba cơ sở có thể dùng. Chọn A làm lõi, thêm B để trực quan, bỏ C trong tuần này.

| | Cơ sở | Ưu | Nhược |
|---|---|---|---|
| **A. Luật sinh cơ học (chọn)** | So góc khớp và vị trí tương đối từ tọa độ với ngưỡng cho từng bài | Giải thích được ("góc gối 112°, cần ≤ 100°"), lặp lại được, không cần dữ liệu huấn luyện, sửa ngưỡng không cần train lại | Ngưỡng phải được huấn luyện viên xác nhận; camera 2D có sai số theo góc quay |
| **B. Tư thế mẫu** | Vẽ chồng tư thế chuẩn hoặc đường mức cần đạt lên mô hình | Hội viên thấy ngay mình lệch ở đâu | Cần chuẩn hóa theo tỉ lệ cơ thể |
| **C. Mô hình học máy phân loại lỗi** | Huấn luyện từ video có gán nhãn | Bắt được lỗi khó mô tả bằng luật | Cần hàng trăm video gán nhãn; khó giải thích; không kịp tuần 7 |

Nguyên tắc nội dung hướng dẫn:
- Mỗi lỗi có: tên lỗi, số đo đã đo được, ngưỡng, câu hướng dẫn sửa (một hoặc hai câu), lần tập bị lỗi.
- Hiển thị tối đa 2 lỗi, xếp theo (số lần lặp lại × mức nghiêm trọng); lỗi thứ ba trở đi ghi chung một dòng "Còn gặp: …". Có một dòng ghi nhận phần làm tốt.
- Từ `luat-1.4` có hai mức (`DANH_MUC_LOI_AI.LaGoiY`): **lỗi** làm rớt lần tập, **gợi ý** thì lần tập vẫn đạt. Từ 2 lần có lỗi bất kỳ trở lên thì cả hiệp "Cần chỉnh". Lỗi chỉ gặp một lần vẫn nêu tên và số lần. Chỉ khen ở điểm mà mọi lần đều không lỗi, không gợi ý.
- Nếu `DieuKienTap` của hội viên có nội dung, hiện dòng nhắc hỏi nhân viên trước khi tập tiếp. Không tự đổi bài.
- Gợi ý bài bổ trợ lấy từ danh mục `BaiTap` (theo nhóm cơ), phần này làm sau cùng.

## 5. Luồng xử lý trên điện thoại
```
Camera (khung hình) → Pose landmarker (33 điểm khớp) → lọc nhiễu (trung bình trượt / One Euro)
→ tính góc và khoảng cách → máy trạng thái đếm lần tập → bộ luật kiểm tra từng lần
→ ghi: tọa độ từng khung + kết quả từng lần (lưu cục bộ) → bản tóm tắt gửi máy chủ
```
- Bỏ khung có độ tin cậy khớp (`visibility`) thấp; nếu thiếu khớp cần thiết quá 1 giây thì báo "Chưa thấy toàn thân, hãy lùi ra xa".
- Đếm lần tập bằng máy trạng thái có ngưỡng trễ (hysteresis): đứng (góc gối từ 150° trở lên, giữ ít nhất 150 ms) → xuống (< 140°) → đứng. Chỉ đếm khi đã thấy người đứng trước đó. Tránh đếm đúp khi góc dao động. Bản đầu dùng 110°; nâng lên 130° ngày 26/12/2026 (`luat-1.2`, migration `SquatCountAngle`) vì lần ngồi nông từ 110° trở lên không được đếm nên SQ-DEPTH không báo được. Góc đứng hạ từ 160° xuống 150° ngày 27/12/2026 (`luat-1.3`, migration `SquatRulesV13`) vì có người đứng thẳng mà máy chỉ đo được 151–158°, làm hai lần bị gộp thành một. Mốc xuống nâng từ 130° lên 140° ngày 28/12/2026 (`luat-1.4`, migration `SquatRulesV14`) vì 13 trong 246 lần làm đúng của clip thử không được đếm.
- Góc quay lấy trung vị 15 khung lúc đứng gần nhất, không lấy một khung ở đáy. Cả hiệp dùng chung một góc quay, là trung vị góc của các lần (sửa 28/12/2026): trước đó mỗi lần xét riêng nên clip quay ngang vẫn có lần bị nhắc chân hẹp, gối chụm. Số đo nào góc quay đó không thấy được thì bỏ ở mọi lần. Nếu mất dấu người quá 0,3 giây ở đầu lượt xuống thì lần đó không chấm nhịp, bảng ghi "--" và `CHI_TIET_LAN_TAP_AI.GiayXuong` để NULL. Góc vượt ngưỡng không quá 5° chỉ ghi "Sát ngưỡng", không tính lỗi, vì sai số đo góc của máy cỡ đó.
- Góc gối đo theo hai cách (sửa 28/12/2026, lớp `_SquatCounter`). Quay ngang: đo thẳng trên ảnh. Quay chéo hoặc chính diện: ảnh làm góc gối trông thẳng hơn thật, nên máy suy ra góc từ độ hạ thấp của hông và gối so với lúc đứng thẳng tại cùng chỗ đặt chân, tính trung bình hai chân; ngưỡng đứng và xuống của cách này thấp hơn 8°. Hai bộ đếm chạy song song trên mọi khung, hết hiệp mới chọn một bộ theo góc quay của cả hiệp.
- Công nghệ: đề cương ghi MediaPipe Pose Landmarker. Cách tích hợp vào Flutter phải được KIỂM TRA TRƯỚC khi chọn (phiên bản, hỗ trợ iOS/Android, tốc độ khung hình): (a) gói Flutter của cộng đồng bọc ML Kit Pose Detection hoặc MediaPipe, (b) kênh nền tảng (platform channel) gọi MediaPipe Tasks gốc. Chọn phương án chạy được trên thiết bị thật và ghi rõ lý do. Camera cần thiết bị thật, giả lập không dùng được.

## 6. Bộ luật khởi đầu cho Squat (nhìn nghiêng)
Tất cả ngưỡng dưới đây là GIÁ TRỊ KHỞI ĐẦU thường gặp trong hướng dẫn tập luyện, CHƯA được xác nhận. Phải để huấn luyện viên duyệt và hiệu chỉnh bằng video mẫu trước khi dùng. Đặt trong tệp cấu hình để sửa không cần build lại.

| Mã | Lỗi | Cách đo (từ tọa độ) | Ngưỡng khởi đầu | Câu hướng dẫn sửa |
|---|---|---|---|---|
| SQ-DEPTH | Xuống chưa đủ sâu | Góc hông–gối–cổ chân thấp nhất trong lần tập | > 120° là lỗi (SQL ghi 115, cộng biên 5°); trước `luat-1.4` là > 105° | Ngồi hông ra sau, xuống đến khi đùi gần song song với sàn. |
| SQ-DEPTH-MORE | Có thể xuống sâu hơn | Như SQ-DEPTH | Gợi ý: 105° đến 120° (SQL ghi 100) | Nếu gót vẫn chạm sàn và không đau, xuống thêm đến khi đùi gần song song với sàn. |
| SQ-TORSO | Thân người đổ về trước | Góc thân (vai–hông) so với phương thẳng đứng, lúc xuống thấp nhất | > 55° là lỗi (SQL ghi 50) | Ưỡn ngực, nhìn thẳng phía trước, siết bụng trước khi xuống. |
| SQ-HEEL | Gót chân nhấc lên | Độ cao gót so với mũi chân trong lúc ngồi thấp (phân vị 80 của các khung có góc gối dưới đáy cộng 25°), trừ đi giá trị đó lúc đứng, chia cho chiều dài chân | > 0,12 **và** ống chân ngả > 35° ở cùng lần đó (`MaLoiKem`) là lỗi. `luat-1.3`: chỉ lấy ở đáy, ngưỡng 0,15; `luat-1.1` so gót với mặt đất ban đầu | Dồn lực qua gót chân, giữ cả bàn chân chạm sàn. |
| SQ-TEMPO | Xuống quá nhanh | Thời gian từ đứng đến đáy | Gợi ý: < 0,8 giây | Xuống chậm hơn, kiểm soát nhịp trong khoảng 2 giây. |
| SQ-FATIGUE | Độ sâu giảm dần | Chênh lệch độ sâu lần cuối so với lần đầu | > 20° là lỗi của cả hiệp (SQL ghi 15) | Nghỉ lâu hơn hoặc giảm số lần mỗi hiệp. |
| SQ-KNEE-FORWARD | Đầu gối đẩy tới trước nhiều | Góc ngả của ống chân về phía mũi chân (phân vị 90 trong lần) | Gợi ý: > 35° (SQL ghi 30) | Đẩy hông ra sau trước khi gập gối, giữ trọng tâm ở giữa bàn chân. |

Ngưỡng của `luat-1.4` được chọn sau khi đã xem mọi clip thử, nên chưa có số liệu kiểm độc lập: `[CHƯA CÓ SỐ LIỆU]`.

Lỗi nhìn trực diện như đầu gối chụm vào trong cần quay chính diện. SQ-VALGUS và SQ-STANCE đã có luật nhưng chỉ là gợi ý. Màn kết quả ghi rõ góc quay đang dùng không kiểm được lỗi nào.

Khuôn một luật trong cấu hình:
```json
{ "ma": "SQ-DEPTH", "ten": "Xuống chưa đủ sâu", "bai": "Squat",
  "phepDo": "gocHongGoiCoChan", "lay": "min", "dat": { "toiDa": 100 },
  "mucDo": 2, "huongDan": "Ngồi hông ra sau, xuống đến khi đùi gần song song với sàn." }
```

## 7. Dữ liệu lưu
- **Trên điện thoại:** tệp tọa độ khớp theo từng khung (33 điểm × x, y, z, visibility) cộng kết quả từng lần. Dùng để vẽ lại clip. Có nút xóa. Mất khi đổi máy hoặc gỡ app (chấp nhận trong tuần 7).
- **Trên máy chủ:** dùng bảng `KetQuaPhanTichAI` đã có, KHÔNG cần migration:
  - `SoLanDemDuoc`: số lần đếm được.
  - `DoTinCay`: trung bình độ tin cậy khớp trong buổi (0–1).
  - `NhanXet`: tối đa 2 câu sửa lỗi, nối bằng dấu chấm. Ví dụ: "Xuống chưa đủ sâu ở lần 8 và 9. Thân người đổ về trước ở lần 9."
  - `PhienBanMoHinh`: ví dụ "mediapipe-pose-lite + luat-1.0".
  - `NgayPhanTich`, `MaBuoiTap`, `MaBaiTap`.
- API mới (nhóm hội viên, dùng lại `ResolveMemberAsync`): `POST /api/member/training-sessions/{id}/analyses` nhận 5 trường trên, kiểm tra bài thuộc buổi tập của hội viên đó, trả 400 nếu `DoTinCay` ngoài [0,1] hoặc `SoLanDemDuoc` < 0. `GET .../analyses` đã có trong `MemberPlanEndpoints`.
- Cập nhật 17/12/2026 (quy tắc mọi dữ liệu nghiệp vụ nằm trong SQL): migration `AiDetailsAndNoticeRead` thêm vào `KET_QUA_PHAN_TICH_AI` các cột `SoLanDemTay`, `Fps`, `ThietBi`, `MaHoiVien` (cho `MaBuoiTap` để trống), ràng buộc `CK_AI_ChuSoHuu` (có buổi tập hoặc có hội viên, đúng một trong hai), `CK_AI_SoLanDemTay`, `CK_AI_Fps`; bảng mới `CHI_TIET_LOI_AI` (`MaPhanTich`, `MaLoi`, `SoLanLoi`, khóa chính kép, xóa theo lần phân tích). Lần tập thử từ thư viện gửi `POST /api/member/analyses`. Tọa độ khớp vẫn chỉ nằm trên điện thoại.
- Cập nhật 28/12/2026 (`luat-1.4`): migration `AiRepFaults` thêm `DANH_MUC_LOI_AI.LaGoiY`, `DANH_MUC_LOI_AI.MaLoiKem` (khóa ngoại tới chính bảng này), `CHI_TIET_LAN_TAP_AI.GocOngChan` (CHECK 0 đến 90) và bảng `LOI_TUNG_LAN_AI` (`MaPhanTich`, `LanThu`, `MaLoi`) ghi lỗi và gợi ý của từng lần. API từ chối khi `Dat` hoặc `SoLanLoi` không khớp bảng này; `truy_van_kiem_chung.sql` có câu kiểm lại. Kết quả lưu trước đó giữ nguyên. `GET /api/member/analyses` trả thêm `modelVersion`; mở lại clip cũ thì app chấm theo luật đang dùng và ghi "Chấm lại theo luat-1.4".

## 8. Clip mô hình cơ bắp (không có ảnh người)
**Vẽ bằng `CustomPainter`** từ tọa độ khớp đã lưu, phát lại theo thời gian thực hoặc 0,5×.
- Thân người vẽ bằng các đoạn bo tròn nối các khớp (thân, cổ, đùi, cẳng chân, bàn chân, cánh tay), nền xám tối. Đầu là hình tròn.
- Chuẩn hóa: dịch tọa độ về giữa khung, co giãn theo chiều dài thân để mô hình luôn nằm gọn trong khung, bất kể người đứng xa hay gần.
- **Lớp cơ**: mỗi nhóm cơ là một hình (elip hoặc đa giác) gắn vào đoạn xương tương ứng, quay và co giãn theo đoạn đó. Màu: một màu nhấn duy nhất (cam #ff6a2b), độ đậm thể hiện vai trò.
- **Nhóm cơ chính** độ đậm 90%, **nhóm cơ phụ** độ đậm 40%, cơ không tham gia không tô. Có chú giải ở dưới.
- Bản đồ cơ theo bài (cấu hình, mở rộng được):

| Bài | Chính | Phụ |
|---|---|---|
| Squat | đùi trước (cơ tứ đầu), mông | đùi sau, cơ dựng sống lưng và cơ lõi, bắp chân |
| Hít đất | ngực, vai trước, cơ tam đầu | cơ răng trước, cơ bụng |

- Nối với danh mục: `BaiTap.NhomCoChinh` quyết định nhóm cơ chính; bản đồ cấu hình bổ sung nhóm phụ. Bài chưa có trong bản đồ thì chỉ hiện khung xương.
- Có thể điều độ đậm theo giai đoạn chuyển động (ví dụ đùi trước đậm dần khi gối gập sâu hơn). Nếu làm, ghi rõ trong giao diện: màu thể hiện cơ làm việc theo bài tập, KHÔNG đo từ điện cơ.
- Đánh dấu lỗi trên clip: thanh đánh dấu đỏ trên thanh thời gian ở các lần có lỗi; khi phát đến lần đó, vòng đỏ quanh khớp liên quan và nét đứt thể hiện mức cần đạt (ví dụ mức hông cần xuống tới).
- Điều khiển: phát/dừng, kéo thời gian, tốc độ 0,5× và 1×, chuyển "Cơ bắp / Khung xương".

## 8b. Đã code (30/11/2026, nhánh `ai-squat`)
- Lõi: `lib/features/ai/squat_analyzer.dart` (góc, đếm lần, 5 luật), ngưỡng, câu nhắc và bài sửa trong SQL (`CAU_HINH_AI_BAI_TAP`, `DANH_MUC_LOI_AI`, `BAI_SUA_LOI`), app lấy qua `GET /api/member/exercises/{id}/ai-rules`. Gót: độ nhấc so với chiều cao vai–gót lúc đứng. Nhịp xuống: từ lúc gối rời góc đứng (thấp hơn 5° so với góc đứng trong 1,5 giây trước đó) đến đáy. Trước 26/12/2026 app bấm giờ từ lúc gối đã gập tới 150° nên đo thiếu khoảng 0,5 giây.
- Camera: `pose_source.dart` (webcam Windows, MediaPipe Pose Landmarker Lite, CPU). Lưu cả tọa độ ảnh và tọa độ thế giới (3D).
- Mở từ màn ghi buổi tập: nút quét ở bài có `HoTroAI`. Lưu kết quả → `POST /api/member/training-sessions/{id}/analyses` (201), điền số lần vào hiệp chưa ✓.
- Xem lại: khung xương 3D xoay bằng kéo tay, lớp cơ (chính 90%, phụ 40%), 0,5×/1×, vạch đỏ ở đáy các lần lỗi, vòng đỏ quanh gối khi phát đến lần lỗi. Chưa vẽ nét đứt mức cần đạt.
- Xem lại (sửa 26/12/2026): khi có ảnh camera, chỉ phát clip, không vẽ khung xương. Clip chậm còn 0,5× trong 0,5 giây trước lỗi, dừng 2,5 giây ở khung lỗi, khoanh đỏ khớp và ghi tên lỗi kèm số đo (`fault_stops.dart`). Bộ đệm giữ cả hiệp: 30 ảnh/giây, RGB565, đầy 1800 ảnh (khoảng 60 giây) thì bỏ xen kẽ một nửa. Mô hình 3D chỉ còn dùng khi không có ảnh.
- Camera Android (26/12/2026): `camera_pixels.dart` đổi YUV sang BGRA và xoay đúng chiều; chưa chạy thử trên máy ảo hoặc máy thật.
- Đánh giá: từ 17/12/2026 mỗi lần lưu gửi lên máy chủ số lần app đếm, số lần tự đếm, số lần bắt từng mã lỗi (`CHI_TIET_LOI_AI`), độ tin cậy, FPS, tên máy. App không còn ghi `ai_eval.csv`; xuất bảng chấm điểm từ view `dbo.vw_DanhGiaAI` (`database/FitGym_views.sql`) rồi chạy `tools/ai_eval/cham_diem.py`. Số liệu báo cáo chỉ lấy từ view này.
- Chưa thử trên webcam thật tại thời điểm ghi.

## 9. Màn hình (đã thiết kế)
1. **Đồng ý dùng camera** (từ Chi tiết bài tập): ba cam kết (chỉ bật khi bấm; không lưu hình; thu hồi quyền được) và cách đặt máy (ngang hông, cách 2 đến 3 mét, đứng nghiêng, thấy toàn thân, đủ sáng). Nút "Cho phép và bắt đầu", "Để sau". Khoảng cách 2 đến 3 mét là gợi ý, cần thử trên thiết bị thật.
2. **Phân tích động tác**: khung xương trực tiếp, đếm lần, độ tin cậy. Nút "Dừng và xem kết quả".
3. **Kết quả**: số lần, độ tin cậy, nhóm "Cần sửa" (tối đa 2 thẻ: tên lỗi, số đo, cách sửa, lần bị lỗi), dòng phần làm tốt, nút "Xem lại bằng mô hình cơ bắp" và "Lưu vào buổi tập".
4. **Xem lại động tác**: mô hình cơ bắp, thanh thời gian có dấu lỗi, chú giải nhóm cơ, ghi chú "Mô hình minh họa, không phải ảnh của bạn".
Các số trong thiết kế (112°, 58°, 0,86, lần 8, 9) là dữ liệu mẫu.

## 10. Đánh giá bắt buộc (không bịa số liệu)
- Quay 10 đến 20 video squat nghiêng, có người quay đa dạng (chiều cao, trang phục, ánh sáng) và có cả lần tập sai chủ ý.
- Huấn luyện viên đếm lần và gán nhãn lỗi bằng tay làm chuẩn.
- Báo cáo: tỉ lệ đếm đúng số lần; với từng mã lỗi, số lần bắt đúng, bỏ sót, báo nhầm; các trường hợp sai và nguyên nhân (góc quay, thiếu sáng, khớp bị che).
- Chưa đo thì ghi `[CHƯA CÓ SỐ LIỆU]` trong báo cáo, không ước lượng.
- Chỉ đo được tốc độ khung hình trên thiết bị thật. Ghi rõ tên máy.

## 11. Giới hạn cần ghi vào báo cáo
- Thử ngày 26/12/2026 trên 3 clip Squat giấy phép mở của Wikimedia Commons, đếm tay bằng ảnh tách từ clip: quay chéo 4/4 lần; quay từ phía sau 2/2 lần; quay ngang người 6 lần, app đếm 7 vì tính cả lúc cúi nhặt tạ. Bàn chân bị che hoặc quay từ phía sau thì luật SQ-HEEL báo nhấc gót dù không thấy rõ gót. Đây là phép thử luồng tải video, không phải số liệu đánh giá chính thức.
- Một camera 2D không đo được độ sâu thật; kết quả phụ thuộc góc đặt máy. Squat nhìn nghiêng đo độ sâu tốt hơn nhìn chính diện.
- Quần áo rộng, ánh sáng yếu, vật che khuất làm sai khớp.
- Ngưỡng là quy ước tập luyện thông dụng, chưa phải chẩn đoán. Hội viên đau hoặc có chấn thương cần hỏi nhân viên.
- Màu cơ trên mô hình là minh họa theo bài tập, không phải đo hoạt động cơ.

## 12. Tiêu chí nghiệm thu
- Từ chối quyền camera: app không sập, có hướng dẫn.
- Quay hai hiệp squat: đếm đúng số lần ở ít nhất các video mẫu đã chọn; bảng đánh giá mục 10 hoàn chỉnh bằng số liệu thật.
- (Sửa 26/12/2026) Clip chỉ nằm trên máy của hội viên: `<thư mục app>/form_clips/<MaPhanTich>.mp4`, chỉ giữ khi hội viên bấm lưu, tự xóa sau 14 ngày; không lưu thì clip vừa quay bị xóa. Video hội viên tự tải lên: app giữ bản chép, không xóa bản gốc.
- Không có video hay ảnh nào gửi lên máy chủ (kiểm tra nhật ký mạng); SQL chỉ nhận số đo, lỗi và câu trả lời.
- Máy chủ nhận được đúng một bản `KetQuaPhanTichAI` cho mỗi lần phân tích; hội viên khác gọi cùng mã buổi nhận 404.
- Sửa một ngưỡng trong cấu hình làm đổi kết quả mà không cần sửa code.
