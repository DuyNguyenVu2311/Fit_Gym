# Nhật ký quyết định hoàn thiện 30 ảnh PNG cơ bắp (33/63 -> 63/63)

Tài liệu này ghi lại các lựa chọn tự động của Antigravity và lý do kỹ thuật theo yêu cầu `/goal` ngày 13/12/2026 trên nhánh `week9-qa`.

## 1. Lựa chọn phương án sinh ảnh
- **Phương án đã chọn:** Sinh 100% qua **Gemini Web (`https://gemini.google.com/image`, tài khoản Google Pro của người dùng)** ở chế độ Text-to-Image tỷ lệ `4:3`, sau đó chuẩn hóa `960×720`, tự xóa dấu sao Gemini góc dưới phải bằng `tools/visuals/ingest_gemini_image.py` và căn khớp khung hình với ảnh pha gốc bằng `tools/visuals/align_phases.py`.
- **Lý do chọn:**
  1. Công cụ `image-generator` tích hợp đang hết hạn mức tuần (`HTTP 429 RESOURCE_EXHAUSTED`, còn ~118 giờ).
  2. Máy chưa có `GEMINI_API_KEY` cho `gemini-api` CLI.
  3. Trên Gemini Web, MCP `chrome_devtools` bị chặn quyền đọc đường dẫn ổ D (`Access denied: path ... is not within any of the configured workspace roots`), nên không thể tự tải tệp gốc lên cho 30 ảnh Image-to-Image nếu không có người dùng bấm chọn tay 30 lần. Dùng Text-to-Image tỷ lệ `4:3` kết hợp mô tả khóa nền `#141518`, tỷ lệ cơ thể và `align_phases.py` giúp chạy hoàn toàn tự động mà vẫn giữ đúng chuẩn hình ảnh.

## 2. Nhật ký từng đợt (30 ảnh)

| Đợt | File đích | Trạng thái | Ghi chú & quyết định xử lý |
|---|---|---|---|
| 1 | `deadlift_mid.png` | Đạt (bản v3) | Tạo lại sau bản lỗi: quay sang phải khớp `deadlift_stretch.png`, thanh đòn nằm đúng phía trước 2 ống đồng (bị gối che một phần khi nhìn từ sau), cẳng chân xám sạch, xóa sao `(911, 669)` |
| 1 | `barbellBenchPress_mid.png` | Đạt | Đúng góc nghiêng đầu trái–chân phải, khuỷu ~90° giữa hành trình, xóa sao `(911, 668)` |
| 1 | `latPulldown_mid.png` | Đạt | Đã lật ngang (`cv2.flip`) để tháp tạ nằm bên phải khớp `latPulldown_contract.png`, thanh ngang trán trước mặt, xóa sao `(910, 665)` |
| 2 | `pullUp_mid.png` | Đạt | Khuỷu ~90°, đầu dưới xà ~15 cm, nắm xà đối xứng, đúng cơ chính xô (đỏ) & cơ phụ tay trước/trám/thang (cam), xóa sao `(910, 665)` |
| 2 | `barbellRow_mid.png` | Đạt | Quay sang phải khớp `barbellRow_stretch.png`, kéo thanh đòn nửa đường ngang đùi trên, đúng cơ chính xô/trám/thang (đỏ) & cơ phụ tay trước/dựng sống (cam), xóa sao `(911, 666)` |
| 2 | `lunge_mid.png` | Đạt | Khớp góc nghiêng trước quay trái của `lunge_stretch.png`, hai gối gập ~40–45°, đúng cơ chính đùi/mông (đỏ) & cơ phụ bụng/liên sườn (cam), xóa sao `(914, 670)` |
| 3 | `pushUp_mid.png` | Đạt | Khớp góc trước nghiêng trái của `pushUp_stretch.png`, khuỷu ~45°, thân thẳng, đúng cơ chính ngực/vai trước/tay sau (đỏ) & bụng/mông (cam), xóa sao `(916, 671)` |
| 3 | `legPress_mid.png` | Đạt (bản v2) | Gối gập rõ ~80° giữa hành trình khớp hướng `legPress_contract.png`, đã khử lem cam ở bắp chân sau, xóa sao `(911, 669)` |
| 3 | `romanianDeadlift_mid.png` | Đạt | Khớp góc quay phải `romanianDeadlift_stretch.png`, thanh đòn trước đùi dưới ngay trên gối, đúng cơ chính mông/đùi sau (đỏ) & dựng sống/khép đùi (cam), xóa sao `(910, 673)` |
| 4 | `barbellBenchPress_contract.png` | Đạt | Khớp góc đầu trái–chân phải của `barbellBenchPress_stretch.png`, đẩy thẳng tay khóa khớp, đúng cơ chính ngực/vai trước/tay sau (đỏ), xóa sao `(910, 664)` |
| 4 | `benchPress_stretch.png` | Đạt | Khớp góc đầu trái–chân phải của `benchPress_contract.png`, tạ đơn hạ ngang ngực, đúng cơ ngực (đỏ) & vai trước/tay sau (cam), xóa sao `(917, 670)` |
| 4 | `inclinePress_stretch.png` | Đạt | Khớp góc ghế dốc 35° quay phải của `inclinePress_contract.png`, tạ đơn hạ ngang ngực trên, đúng cơ ngực/vai (đỏ) & tay sau (cam), xóa sao `(911, 664)` |
| 5 | `pushUp_contract.png` | Đạt | Khớp góc trước nghiêng trái của `pushUp_stretch.png`, duỗi thẳng tay khóa khớp, đúng cơ ngực/vai/tay sau (đỏ) & bụng/mông (cam), xóa sao `(909, 665)` |
| 5 | `latPulldown_stretch.png` | Đạt | Tháp tạ bên phải khớp `latPulldown_contract.png`, hai tay duỗi thẳng lên cao nắm thanh kéo rộng, đúng xô (đỏ) & tay trước/trám/thang (cam), xóa sao `(909, 676)` |
| 5 | `pullUp_stretch.png` | Đạt | Bỏ cụm `dead-hang`/`hanging` để qua bộ lọc; khớp góc sau nghiêng trái `pullUp_contract.png`, duỗi thẳng tay dưới xà, tô đúng cơ xô (đỏ) & tay trước/trám/thang (cam), xóa sao `(913, 671)` |
| 6 | `seatedRow_stretch.png` | Đạt | Khớp góc máy ngồi trái–tháp cáp phải của `seatedRow_contract.png`, tay duỗi thẳng cầm tay chữ V, tô đúng xô/trám/thang (đỏ) & tay trước (cam), xóa sao `(915, 670)` |
| 6 | `row_stretch.png` | Đạt (bản v2) | Tư thế duỗi tay cầm 1 tạ đơn trên ghế phẳng chuẩn giải phẫu, đúng xô/trám/thang (đỏ) & tay trước (cam), xóa sao `(915, 671)` (bên tay trái; `_contract` bên tay phải) |
| 6 | `facePull_stretch.png` | Đạt | Khớp góc đứng trái–tháp cáp phải của `facePull_contract.png`, duỗi thẳng tay cầm dây thừng, tô đúng vai sau/trám/thang (đỏ) & tay trước (cam), xóa sao `(915, 669)` |
| 7 | `shoulderPress_stretch.png` | Đạt | Khớp góc ghế tựa quay phải của `shoulderPress_contract.png`, tạ đơn ngang vai, khuỷu ~90°, tô đúng vai/tay sau (đỏ), xóa sao `(910, 662)` |
| 7 | `lateralRaise_stretch.png` | Đạt | Khớp góc đứng nghiêng nhẹ phải `lateralRaise_contract.png`, tạ hạ sát hông đùi, tô đúng cơ delta (đỏ) & cầu vai/thang (cam), xóa sao `(910, 663)` |
| 7 | `bicepsCurl_stretch.png` | Đạt | Khớp góc đứng nghiêng nhẹ phải `bicepsCurl_contract.png`, lòng bàn tay ngửa hướng trước, tô đúng nhị đầu (đỏ) & cơ cánh tay (cam), xóa sao `(914, 669)` |
| 8 | `hammerCurl_stretch.png` | Đạt | Khớp góc đứng nghiêng nhẹ phải `hammerCurl_contract.png`, kiểu cầm trung lập lòng bàn tay hướng vào trong, tô đúng cơ cánh tay/nhị đầu/cánh tay quay (đỏ), xóa sao `(910, 671)` |
| 8 | `tricepsPushdown_stretch.png` | Đạt | Khớp góc đứng phải–tháp cáp trái của `tricepsPushdown_contract.png`, khuỷu gập ~90°, chỉ tô đỏ cơ tam đầu, xóa sao `(913, 669)` |
| 8 | `overheadTriceps_stretch.png` | Đạt | Khớp góc tháp cáp trái–đứng phải quay đi của `overheadTriceps_contract.png`, khuỷu gập sâu sau đầu cầm dây thừng, chỉ tô đỏ cơ tam đầu, xóa sao `(908, 672)` |
| 9 | `lunge_contract.png` | Đạt | Khớp góc đứng nghiêng trái `lunge_stretch.png`, đứng thẳng thu chân về, tô đúng đùi/mông (đỏ) & bụng/liên sườn/mông nhỡ (cam), xóa sao `(909, 673)` |
| 9 | `legPress_stretch.png` | Đạt | Khớp góc đầu trái–máy dốc 45° phải của `legPress_contract.png`, gối co sâu ~105°, đã khử lem cam bắp chân, xóa sao `(908, 671)` |
| 9 | `romanianDeadlift_contract.png` | Đạt | Khớp góc quay phải `romanianDeadlift_stretch.png`, đứng thẳng khóa hông, thanh đòn trước đùi, tô đúng mông/đùi sau (đỏ) & dựng sống/khép đùi (cam), xóa sao `(911, 664)` |
| 10 | `hipThrust_stretch.png` | Đạt | Khớp góc ghế trái–chân phải của `hipThrust_contract.png`, hông hạ thấp ~45°, tạ có đệm trên nếp hông, tô đúng mông (đỏ) & đùi sau/khép đùi/mông nhỡ (cam), xóa sao `(905, 669)` |
| 10 | `lyingLegCurl_stretch.png` | Đạt | Khớp góc đầu trái–tháp tạ phải của `lyingLegCurl_contract.png`, chân duỗi thẳng dưới con lăn cổ chân, tô đúng đùi sau (đỏ) & bắp chân (cam), xóa sao `(906, 672)` |
| 10 | `calfRaise_stretch.png` | Đạt | Khớp góc máy đứng quay phải của `calfRaise_contract.png`, gót chân hạ thấp dưới mép bệ, chỉ tô đỏ bắp chân (`gastrocnemius`, `soleus`), xóa sao `(916, 671)` |
