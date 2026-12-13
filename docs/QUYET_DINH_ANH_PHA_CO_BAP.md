# Quyết định khi làm lại ảnh pha cơ bắp (13/12/2026, nhánh `week9-qa`)

Bạn giao cho tôi tự chọn ở các điểm cần duyệt. Mỗi mục dưới đây ghi lựa chọn, lý do và căn cứ. Muốn đổi mục nào, nói số mục.

| # | Điểm cần chọn | Đã chọn | Lý do và căn cứ |
|---|---|---|---|
| Q1 | Cách tạo ảnh | Một ảnh ghép chứa đủ 2–3 pha, rồi cắt bằng `tools/visuals/split_sheet.py` | Cách cũ (tạo pha đầu rồi sửa tư thế) cho ra ảnh đổi máy tập, đổi góc máy, đổi tay: Leg Extension và Lying Leg Curl mỗi pha một máy, One-arm Row đổi tay. Khi mọi pha nằm trong một ảnh, mô hình vẽ cùng một người, cùng máy, cùng góc. Độ nét sau khi cắt sẽ đo ở ảnh thử Row; nếu mỗi ô dưới 640 px chiều ngang thì quay lại cách cũ cho bài đó |
| Q2 | Squat: tạ đòn hay không tạ | Giữ squat tạ đòn, sửa dữ liệu hướng dẫn | Danh mục ghi `DungCu = Barbell`, bảng mục 4 của `PHAN_TICH_CO_SINH_HOC_27_BAI_TAP.md` mô tả thanh đòn, 3 ảnh Squat có thanh đòn; chỉ `HuongDan` lấy từ trang ACE "Bodyweight Squat". Sửa 1 chỗ dữ liệu ít hơn đổi danh mục và ảnh. Đã làm: migration `20261213100000_ExerciseGuideSquatBarbell`, `guides.json`, `FitGym_schema.sql`, `FitGym_danh_muc.sql`, thêm nguồn [61] NSCA (Back Squat) |
| Q3 | Đợt 3 (Hammer Curl, Lateral Raise, Incline Press, Plank) | Làm cùng hôm nay, sau đợt 1 và 2 | Bạn muốn xong trong ngày và muốn đồng bộ màu toàn bộ. Prompt đợt 3 đã có sẵn trong `docs/GEMINI_VISUALS_GUIDE.md` |
| Q4 | Góc máy | Mỗi bài một góc cố định, ghi trong `phase_targets.json` | Một góc chung cho 27 bài làm khuất biên độ: nhìn chính diện không thấy độ gập hông của Romanian Deadlift. Bài gập hông, đạp chân, duỗi gối dùng góc nghiêng 90°; bài một tay dùng góc 3/4 phía tay làm việc |
| Q5 | Bên tay của One-arm Row | Tay phải, gối và tay trái tỳ ghế | Ảnh hiện có pha duỗi dùng tay phải; giữ tay phải để chỉ phải sửa pha co |
| Q6 | Kiểm tự động | Chỉ tự động kiểm kích thước và màu thân; khung hình và biên độ kiểm bằng mắt theo checklist | Đo trên 63 ảnh cũ: chỉ số màu (trung vị R−B) tách đúng ảnh thân nâu `barbellBenchPress_stretch` (14, các ảnh khác −9 đến 7). Chiều cao và tâm người lẫn giữa đổi tư thế và đổi camera (Push-up chênh 0,17 chỉ vì người hạ xuống). MediaPipe đo góc gối trên người mẫu sai (`squat_stretch` ra 150° và 101°) |
| Q7 | Tạo ảnh ở đâu | Bạn tạo trên tab Gemini đã đăng nhập, tôi làm các bước sau | Cửa sổ Chrome do công cụ tự động mở không đăng nhập được Google; khi chưa đăng nhập Gemini trả lời không tạo được ảnh. Phiên này không có extension Claude in Chrome để điều khiển Chrome của bạn |
| Q8 | Thứ tự | Đợt 1 là 9 bài trong lịch tập của tài khoản `Duy` (trừ Plank) và Lying Leg Curl | Lịch tập lấy từ `GET /api/member/training-plans/current`; đây là các bài bạn đã chê thiếu biên độ |

## Ghi chú về checklist
- Số độ trong `phase_targets.json` chỉ lấy từ bảng mục 4. 8 bài bảng không có số độ (One-arm Row, Pull-up, Seated Row, Calf Raise, Hammer Curl, Deadlift, Face Pull, Overhead Triceps) chỉ có mô tả chữ.
- Tên bài khác không xuất hiện trong prompt của một bài (quy tắc của skill `gym-motion-clip`), có test `test_make_prompts.py`.
