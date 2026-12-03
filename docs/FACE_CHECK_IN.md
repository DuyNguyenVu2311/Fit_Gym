# Check-in bằng khuôn mặt

Đặc tả chức năng vào cửa bằng khuôn mặt. Chủ dự án quyết định ngày 02/12/2026. Code trên nhánh `face-check-in`.

## 1. Bối cảnh và quyết định
- Phòng tập chưa có máy quét khuôn mặt. Trong đồ án, một thiết bị chạy app ở chế độ **"Máy quét cửa"** đóng vai máy quét đặt ở cửa. Khi triển khai cho doanh nghiệp, thiết bị chuyên dụng gọi cùng API `POST /api/gate/face`.
- MoSCoW đổi check-in khuôn mặt từ Won't sang Should. Điều khiển khóa cửa thật vẫn là Won't: "mở cửa" là ghi lượt vào và hiện "Mời vào".
- Đồng ý sinh trắc học chuyển từ quầy đăng ký sang lúc hội viên đăng ký khuôn mặt trong app. Quầy không hỏi nữa.

## 2. Luồng
1. **Tài khoản mới, lần đăng nhập đầu:** màn đồng ý → nháy mắt → app chụp 3 ảnh → `POST /api/member/face` → bộ câu hỏi 12 bước. Nút "Tôi không đồng ý" đi thẳng tới bộ câu hỏi; hội viên vào cửa bằng mã QR.
2. **Hội viên cũ:** tab Tôi → Khuôn mặt vào cửa → đăng ký, đăng ký lại hoặc xóa.
3. **Ở cửa:** màn đăng nhập → ⋯ → Máy quét cửa. Thiết bị chờ đúng một khuôn mặt nháy mắt, chụp một ảnh, gửi `POST /api/gate/face` kèm header `X-FitGym-Gate-Key`. Server nhận dạng, tìm gói dùng được hôm nay (bỏ qua gói bảo lưu, dùng chung quy tắc với mã QR), gọi `EvaluateGateAccessAsync`, rồi ghi lượt vào `KhuonMat` bằng `RecordGateEntryAsync`.

## 3. Nhận dạng
| Thành phần | Chi tiết |
|---|---|
| Phát hiện mặt và 5 điểm mốc | YuNet `face_detection_yunet_2023mar.onnx`, MIT License, opencv/opencv_zoo |
| Vector đặc trưng | SFace `face_recognition_sface_2021dec.onnx`, Apache License 2.0, opencv/opencv_zoo; ảnh căn chỉnh 112×112 theo 5 điểm mốc, vector 128 chiều đã chuẩn hóa |
| Thư viện | OpenCvSharp4 4.14 (chạy SFace qua DNN vì bản này không có `FaceRecognizerSF`) |
| So khớp | Cosine với từng vector đang hoạt động (1:N), chấp nhận khi ≥ `Face:MatchThreshold` = 0,363 (mặc định của OpenCV cho SFace) |
| Đăng ký | Đúng 3 ảnh, mỗi ảnh đúng một khuôn mặt, mọi cặp ảnh phải khớp nhau; lưu vector trung bình |
| Chống ảnh giả | Trên thiết bị: MediaPipe Face Landmarker, blendshape `eyeBlinkLeft/Right`; phải mở → nhắm → mở mắt mới chụp |
| Mô hình | Tải bằng `scripts/get-face-models.ps1` (kiểm tra SHA-256), không đưa lên Git |

## 4. Dữ liệu và quyền riêng tư
- Ảnh chỉ nằm trong bộ nhớ khi xử lý; không ghi file, không lưu DB.
- `DU_LIEU_KHUON_MAT`: một dòng mỗi hội viên, `VectorKhuonMat` 512 byte (128 số float32), `PhienBanMoHinh` = `opencv-yunet-2023mar+sface-2021dec`. Vector của phiên bản mô hình khác không tham gia so khớp.
- `DONG_Y_SINH_TRAC_HOC`: ghi khi đăng ký khuôn mặt, `PhienBanNoiDung` = `FITGYM-FACE-CONSENT-001`.
- Xóa dữ liệu khuôn mặt: xóa dòng vector và ghi `NgayRutLai`. Từ lần quét sau, hội viên không còn được nhận dạng.
- Hội viên ngừng hoạt động không được nhận dạng.
- Từ chối đăng ký khuôn mặt không ảnh hưởng tới gói tập; hội viên vào bằng mã QR hoặc check-in tại quầy.

## 5. Kiểm thử đã có
- `tests/FitGym.FaceTests`: đăng ký (thiếu ảnh, không có mặt, nhiều mặt, ảnh hai người khác nhau), nhận dạng 1:N, bỏ qua vector cũ, đăng ký lại không tạo đồng ý thứ hai, rút đồng ý, hội viên ngừng hoạt động. Có phần chạy mô hình thật trên ảnh trong thư mục `FITGYM_FACE_SAMPLES` (không commit).
- `tests/FitGym.ApiFunctionalTests`: kiểm tra đầu vào, thiết bị không có khóa bị từ chối, nhận đúng người, từ chối người lạ, xóa xong không còn nhận ra.
- `test/face_test.dart`: nhận biết nháy mắt, màn đồng ý, chụp và gửi 3 ảnh, lỗi từ server, xóa dữ liệu, máy quét cửa.
- Ảnh mẫu công khai của OpenCV với mô hình thật: cùng người 0,866; khác người 0,128. Đây là ảnh mẫu, không phải số đo của hệ thống.
- Thử thật ngày 02/12/2026: chủ dự án đăng ký và quét bằng webcam laptop, lượt vào số 1483 được ghi `KhuonMat`. Mới là một lần thử.

## 6. Đánh giá còn phải làm
Bảng đánh giá: [CHƯA CÓ SỐ LIỆU]. Cách đo đã thống nhất:
| Lượt thử | Số lần | Kết quả mong đợi |
|---|---|---|
| Mặt chủ dự án, ánh sáng bình thường | 20 | Mời vào |
| Mặt chủ dự án, đeo kính hoặc thiếu sáng | 5 | Mời vào |
| Ảnh chân dung trên màn hình điện thoại | 5 | Không gửi ảnh (không nháy mắt) |
| Người khác | 5 | Không nhận ra khuôn mặt |

## 7. Giới hạn (ghi vào báo cáo)
- Nháy mắt chỉ chặn ảnh tĩnh; video phát lại có thể vượt qua. Máy quét thương mại dùng camera hồng ngoại hoặc cảm biến độ sâu.
- Ngưỡng 0,363 chưa hiệu chỉnh trên dữ liệu của phòng tập; mẫu đo chỉ có một người.
- Vector chưa được mã hóa khi lưu trong DB.
- So khớp tuyến tính trên mọi hội viên, phù hợp một cơ sở vài trăm hội viên.
- Gói `OpenCvSharp4.runtime.win` chỉ chạy trên Windows; triển khai Linux cần gói runtime khác.
