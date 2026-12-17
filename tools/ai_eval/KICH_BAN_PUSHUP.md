# Kịch bản đánh giá AI Push-up (2 vòng: chấm video offline + xác nhận webcam)

Mục đích: đo độ chính xác đếm lần và 5 mã lỗi của `PushupAnalyzer` (ngưỡng trong bảng `DANH_MUC_LOI_AI`, bản chép `tools/ai_eval/luat/pushup_rules.json`) bằng số liệu thật để đưa vào mục đánh giá AI trong báo cáo đồ án. Kết quả ghi là "thử nghiệm", kèm tên thiết bị, FPS đo được và người gán nhãn.

## 1. Chuẩn bị góc quay

1. Đặt máy quay/webcam ngang sàn hoặc cao khoảng 30–50 cm, cách người tập 2–2,5 m, góc quay **nghiêng ngang 90°** thấy trọn thân từ đầu, vai, khuỷu tay, hông đến cổ chân.
2. Ánh sáng đều, nền tương phản với trang phục (tránh áo quá rộng che khớp hông và khuỷu tay).
3. Quay video điện thoại song song ở vòng 1 để chạy chấm offline (`eval_video.py`) và gán nhãn tay (`nhan_tay_pushup.csv`), sau đó chạy vòng 2 trực tiếp qua webcam trên app Windows.

## 2. Danh sách 15 hiệp mỗi vòng

Mỗi hiệp chỉ làm một kiểu đồng nhất (tất cả đúng chuẩn hoặc tất cả cùng mắc một lỗi) để `cham_diem.py` tính chính xác bắt đúng (TP), bỏ sót (FN) và báo nhầm (FP).

| Hiệp | Cách thực hiện | Mã lỗi mục tiêu |
|---|---|---|
| 1 – 3 | Đúng chuẩn: thân thẳng vai–hông–cổ chân, hạ khoảng 1,5–2 giây đến khi khuỷu tay ≤ 90° (ngực gần chạm sàn), đẩy thẳng tay, 5 lần | Không lỗi |
| 4 – 5 | Xuống nông (chỉ gập khuỷu khoảng một phần ba, > 110°), 5 lần | `PU-DEPTH` |
| 6 – 7 | Đủ sâu nhưng thả võng thắt lưng/hông xuống dưới đường thẳng thân, 5 lần | `PU-SAG` |
| 8 – 9 | Đủ sâu nhưng đẩy mông cao lên hình chữ V ngược, 5 lần | `PU-PIKE` |
| 10 – 11 | Thả người rơi nhanh xuống sàn (< 0,7 giây), 5 lần | `PU-TEMPO` |
| 12 | 8–10 lần, các lần đầu xuống sâu đủ 90°, các lần cuối nông dần rõ rệt | `PU-FATIGUE` (chấm theo hiệp) |
| 13 | Đúng chuẩn trong điều kiện ánh sáng yếu hơn bình thường, 5 lần | Không lỗi (thử ánh sáng) |
| 14 | Đúng chuẩn, xoay góc quay lệch khoảng 45°, 5 lần | Không lỗi (thử góc camera) |
| 15 | 5 lần đủ sâu xen 3 lần nhún nhẹ khuỷu tay | Đếm lần: chuẩn là 5 |

## 3. Gán nhãn tay (`nhan_tay_pushup.csv`)

Xem lại video và ghi đúng số lần quan sát được (không ghi theo ý định kịch bản):
- `soLanDemTay`: số lần chống đẩy đủ biên độ (không tính nhún nhẹ).
- `PU-DEPTH`, `PU-SAG`, `PU-PIKE`, `PU-TEMPO`: số lần mắc từng lỗi (`0` đến `soLanDemTay`).
- `PU-FATIGUE`: `1` nếu độ sâu giảm rõ từ đầu đến cuối hiệp, ngược lại `0`.
- `ghiChu`: che khớp, mất khung hình, ánh sáng yếu.

## 4. Hai vòng đánh giá

- **Vòng 1 (hiệu chỉnh trên video offline)**: chạy `eval_video.py` + `cham_diem.py` để tính số đếm đúng, MAE, Precision, Recall, F1 cho từng mã lỗi. Nếu có mã lỗi bỏ sót hoặc báo nhầm nhiều, cập nhật ngưỡng trong bảng `DANH_MUC_LOI_AI` (SQL), chép lại `tools/ai_eval/luat/pushup_rules.json`, tăng `PhienBanLuat` (ví dụ `luat-1.1`) và ghi rõ lý do đổi.
- **Vòng 2 (xác nhận trên app Windows)**: chạy 15 hiệp trực tiếp qua webcam từ một buổi tập trong app, đối chiếu số dòng `KET_QUA_PHAN_TICH_AI` và xuất bảng kết quả chính thức vào `BaoCao/MinhChung_Tuan9/09_ket_qua_AI.md`.
