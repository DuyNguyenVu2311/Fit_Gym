# Hướng dẫn quay video 1 lần để chấm AI Squat tự động (Vòng 1 và Vòng 2)

Thay vì phải tập trực tiếp 34 hiệp trước webcam trong app, bạn chỉ cần quay video bằng điện thoại **một lần**, đặt vào thư mục `tools/ai_eval/videos_squat/`, rồi để script tự động trích xuất 33 khớp BlazePose và chấm toàn bộ chỉ số `MAE`, `Precision`, `Recall`, `F1`, `FPS` cho báo cáo đồ án.

## 1. Chuẩn bị quay video
- Đặt điện thoại ngang hông (cao khoảng 85–100 cm), cách người **2–3 m**, đứng nghiêng `90°` so với ống kính, thấy trọn từ đỉnh đầu đến bàn chân, đủ sáng.
- Mỗi hiệp quay thành **1 file `.mp4`** đặt tên theo thứ tự (`hiep_01.mp4` ... `hiep_17.mp4`) trong `tools/ai_eval/videos_squat/`.
- Bảng 17 hiệp theo đúng [KICH_BAN.md](KICH_BAN.md) (mỗi hiệp giữ đồng nhất 1 kiểu để script chấm được lỗi):
  - `hiep_01` – `hiep_03`: 5 lần Squat chuẩn (xuống ~2 giây, đùi gần song song sàn, lưng giữ thẳng, gót chạm sàn).
  - `hiep_04` – `hiep_05`: 5 lần xuống nông (khoảng 2/3 biên độ của lần đủ sâu; nông hơn nữa thì không được đếm) để kiểm `SQ-DEPTH`.
  - `hiep_06` – `hiep_07`: 5 lần đủ sâu nhưng gập thân đổ về trước nhiều để kiểm `SQ-TORSO`.
  - `hiep_08` – `hiep_09`: 5 lần nhón gót khi xuống để kiểm `SQ-HEEL`.
  - `hiep_10` – `hiep_11`: 5 lần thả người xuống nhanh (< 0,8 giây) để kiểm `SQ-TEMPO`.
  - `hiep_12`: 10 lần liên tiếp, 2 lần đầu sâu, các lần sau nông dần để kiểm `SQ-FATIGUE`.
  - `hiep_13` – `hiep_16`: lần lượt 5 lần chuẩn trong 4 điều kiện (thiếu sáng, quần áo rộng, lệch góc 45°, lùi xa 4 m).
  - `hiep_17`: 5 lần chuẩn xen 3 lần nhún nhẹ (số lần đúng phải là 5).

## 2. Chạy chấm tự động Vòng 1 → Hiệu chỉnh → Vòng 2
Mở PowerShell tại gốc dự án `d:\flutter_projects\Fit_Gym`:

```powershell
# 1. Chấm toàn bộ video với ngưỡng khởi đầu (luat-1.0)
.\.venv-ai-eval\Scripts\python.exe tools/ai_eval/eval_video.py --bai squat --videos-dir tools/ai_eval/videos_squat --out tools/ai_eval/ai_eval_vong1.csv --summary

# 2. Sao nhan_tay_mau.csv thành nhan_tay.csv và điền số lần thật quan sát trong video, rồi tính chỉ số Vòng 1
.\.venv-ai-eval\Scripts\python.exe tools/ai_eval/cham_diem.py tools/ai_eval/ai_eval_vong1.csv tools/ai_eval/nhan_tay.csv --vong 1 --bai squat

# 3. Sau khi chỉnh ngưỡng trong bảng DANH_MUC_LOI_AI (SQL) và chép lại tools/ai_eval/luat/squat_rules.json (luat-1.3), chạy lại Vòng 2 xuất báo cáo
.\.venv-ai-eval\Scripts\python.exe tools/ai_eval/eval_video.py --bai squat --videos-dir tools/ai_eval/videos_squat --out tools/ai_eval/ai_eval_vong2.csv --summary
.\.venv-ai-eval\Scripts\python.exe tools/ai_eval/cham_diem.py tools/ai_eval/ai_eval_vong2.csv tools/ai_eval/nhan_tay.csv --vong 2 --bai squat --out BaoCao/MinhChung_Tuan9/09_ket_qua_AI.md
```

## 3. Đo FPS thực tế và lưu `KET_QUA_PHAN_TICH_AI` trên app Windows
Sau khi xong bước video, mở app Windows (`fit_gym_mobile.exe`) → đăng nhập tài khoản `Duy` → tab `Hôm nay` hoặc `Tập luyện` → bài `Squat` → thực hiện **1 hiệp 5 lần** trực tiếp trước webcam của máy để ghi nhận `FPS` thật và kiểm tra bản ghi lưu lên bảng `KET_QUA_PHAN_TICH_AI`.
