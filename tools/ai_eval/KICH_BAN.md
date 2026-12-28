# Kịch bản đánh giá AI Squat (bước 2.1 – 2.5)

Mục đích: có số liệu thật cho mục 10 của `docs/AI_FORM_CHECK.md`. Kết quả chỉ ghi là "thử nghiệm", kèm tên máy.

## Vì sao mỗi hiệp phải làm đồng nhất

App ghi `ai_eval.csv` mỗi lần bấm "Lưu vào buổi tập" (`squat_check.dart:80`). Mỗi dòng ứng với một hiệp và chỉ chứa SỐ lần bị bắt của từng mã lỗi, không ghi đó là những lần nào. Vì vậy mỗi hiệp chỉ làm một kiểu: mọi lần đều đúng, hoặc mọi lần cùng mắc một lỗi. Khi đó `cham_diem.py` tính được chính xác số lần bắt đúng, bỏ sót và báo nhầm. Hiệp làm lẫn lộn vẫn được tính vào phần đếm lần, nhưng mã lỗi bị lẫn sẽ ghi là "không chấm".

## Chuẩn bị

1. Đặt webcam ngang hông, cách 2 – 3 m, người đứng nghiêng, khung hình thấy toàn thân.
2. Mở app hội viên (Windows) → Buổi tập → bài Squat → nút quét AI. Phải mở từ buổi tập để kết quả được gửi lên `KET_QUA_PHAN_TICH_AI`.
3. Nhờ người thứ hai quay video điện thoại cùng lúc. Video dùng để gán nhãn và xem lại, không đưa vào app, không nộp kèm báo cáo.
4. Vị trí `ai_eval.csv` trên Windows: `%APPDATA%\com.example\fit_gym_mobile\ai_eval.csv` (thư mục hỗ trợ của app). Nếu không thấy, tìm file `ai_eval.csv` trong `%APPDATA%`.

## 17 hiệp mỗi vòng

| Hiệp | Cách làm | Mã lỗi nhắm tới |
|---|---|---|
| 1 – 3 | Đúng chuẩn: xuống khoảng 2 giây, đùi gần song song sàn, lưng thẳng, cả bàn chân chạm sàn, 5 lần | không lỗi |
| 4 – 5 | Chỉ xuống khoảng hai phần ba so với lần đủ sâu, 5 lần | SQ-DEPTH (góc gối thấp nhất trên 100°, dưới 130° để được đếm) |
| 6 – 7 | Đủ sâu nhưng gập người về trước nhiều, 5 lần | SQ-TORSO (thân nghiêng > 50°) |
| 8 – 9 | Nhón gót khi xuống, 5 lần | SQ-HEEL |
| 10 – 11 | Thả người xuống nhanh (dưới 1 giây), 5 lần | SQ-TEMPO (< 0,8 giây) |
| 12 | 10 lần, lần đầu sâu, mỗi lần nông dần, lần cuối không nông hơn hiệp 4 | SQ-FATIGUE (chấm theo hiệp) |
| 13 | Đúng chuẩn, tắt bớt đèn | không lỗi; thử điều kiện ánh sáng |
| 14 | Đúng chuẩn, mặc áo quần rộng | không lỗi; thử khớp bị che |
| 15 | Đúng chuẩn, xoay người lệch khoảng 45° so với camera | không lỗi; thử góc quay |
| 16 | Đúng chuẩn, lùi xa khoảng 4 m | không lỗi; thử khoảng cách |
| 17 | 5 lần đủ sâu xen 3 lần nhún nhẹ (gối chỉ gập ít, chưa tới một phần ba) | đếm lần: đúng là 5 |

Sau mỗi hiệp: nhập "Số lần bạn tự đếm" ở màn kết quả rồi bấm "Lưu vào buổi tập". Lưu đúng một lần cho mỗi hiệp. Nếu lỡ lưu thừa, ghi lại để xóa dòng tương ứng trong `ai_eval.csv` trước khi chấm.

## Gán nhãn (`nhan_tay.csv`)

Sao `nhan_tay_mau.csv` thành `nhan_tay.csv`. Xem lại video và điền theo điều thật sự quan sát được, không theo ý định của kịch bản. Ví dụ hiệp 6 có lần không gập người đủ nhiều thì ghi đúng số lần đã gập.

- `soLanDemTay`: số lần squat đủ (không tính nhún nhẹ). Phải bằng số đã nhập trong app, script sẽ báo lỗi nếu lệch.
- `SQ-DEPTH`, `SQ-TORSO`, `SQ-HEEL`, `SQ-TEMPO`: số lần mắc lỗi đó (0 … `soLanDemTay`).
- `SQ-FATIGUE`: 1 nếu độ sâu giảm rõ từ lần đầu đến lần cuối, ngược lại 0.
- `ghiChu`: mất khớp, ra khỏi khung, ánh sáng, …

Nếu được, nhờ huấn luyện viên xem video và gán nhãn. Nếu không, ghi rõ trong báo cáo người gán nhãn là ai.

## Hai vòng

- **Vòng 1** (hiệu chỉnh): chạy 17 hiệp, chấm bằng `python cham_diem.py ai_eval.csv nhan_tay.csv --vong 1`. Xem mã lỗi nào báo nhầm hoặc bỏ sót nhiều, sửa ngưỡng trong bảng `DANH_MUC_LOI_AI` (SQL), đổi `PhienBanLuat` trong `CAU_HINH_AI_BAI_TAP`, chép lại `tools/ai_eval/luat/squat_rules.json` (TrainingFunctionalTests báo khi lệch) (ví dụ `luat-1.3`; bản đang dùng là `luat-1.2`). Ghi lại thay đổi nào, vì sao.
- **Vòng 2** (chính thức): chạy lại 17 hiệp với ngưỡng mới, chấm bằng `--vong 2 --out ../../BaoCao/MinhChung_Tuan9/09_ket_qua_AI.md`. Chỉ đưa số của vòng 2 vào báo cáo, ghi dạng số đếm (ví dụ 4/5), không quy ra phần trăm khi mẫu nhỏ.
- Đối chiếu máy chủ: số dòng `KET_QUA_PHAN_TICH_AI` mới phải bằng số dòng trong `ai_eval.csv` của vòng đó, và `SoLanDemDuoc` khớp `soLanApp`.

## Chạy test của script chấm

```
cd tools/ai_eval
python -m unittest -v
```
