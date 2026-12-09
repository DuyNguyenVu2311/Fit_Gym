# Câu hỏi chờ bạn quyết (tuần 9)

Mỗi câu có đề xuất của tôi; bạn chỉ cần trả lời "theo đề xuất" hoặc ghi lựa chọn khác. Chưa có câu trả lời thì tôi chưa sửa.

## A. Cơ sở dữ liệu (chi tiết ở `04_rang_buoc_va_chuan_hoa.md`, mục 4–5)

1. **`THANH_TOAN.SoTien` cho phép 0?** Thiết kế tuần 3 ghi > 0, CSDL đang là ≥ 0 (test CK30b). Đề xuất: đổi thành > 0 nếu không có trường hợp thu 0 đồng (khuyến mãi 100%?). Nếu có khuyến mãi 100% thì giữ ≥ 0 và sửa lại thiết kế.
2. **Đăng ký gói tại quầy chưa chặn trùng thời gian** (`RegistrationService.cs:115-139`; dữ liệu mẫu: hội viên 93 có đăng ký 106 và 258 chồng nhau). Đề xuất: chặn khi khoảng [NgayBatDau, NgayKetThuc] chồng với đăng ký đang hiệu lực; muốn mua tiếp thì dùng "gia hạn".
3. **CHECK miền giá trị cho 17 cột trạng thái** (hiện chỉ kiểm ở code, dữ liệu hiện tại đều hợp lệ). Đề xuất: thêm CHECK IN (...) bằng một migration.
4. **`HO_SO_TAP_LUYEN.DungCu` và `NhomCoUuTien` lưu danh sách ngăn cách dấu phẩy** (vi phạm 1NF). Đề xuất: giữ nguyên và ghi là ngoại lệ có lý do trong báo cáo (chỉ đọc/ghi cả cụm, không truy vấn theo từng phần tử). Tách bảng thì phải sửa API + app.
5. **`CA_LAM.ChenhLech` là phụ thuộc bắc cầu.** Đề xuất: đổi thành cột tính toán PERSISTED.

Các mục "sửa ngay" (FK `BAO_LUU.MaNguoiDuyet`, sửa `CK_GOI_TAP_ThoiHan`, 2 UNIQUE) tôi sẽ làm ở giai đoạn 4 kèm test, trừ khi bạn muốn khác.

## B. Đánh giá AI Squat

6. Bạn cần làm hai vòng theo `tools/ai_eval/KICH_BAN.md` (17 hiệp/vòng, quay video song song để gán nhãn). Có huấn luyện viên gán nhãn không, hay bạn tự gán?

## C. Câu hỏi còn từ trước

7. Mất chữ trên chip lọc, phân trang, quên mật khẩu, chính sách dữ liệu khuôn mặt, khung oval: vẫn giữ như danh sách cũ, chờ bạn chọn thứ tự.
8. ERD: `08_ERD_mau.md` là bản nháp từ CSDL thật (28 bảng, 34 quan hệ). Bạn muốn vẽ cả 6 bảng Identity phụ hay chỉ `AspNetUsers`?
