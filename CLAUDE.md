# CLAUDE.md – Fit_Gym

Đồ án chuyên ngành HTTT của Nguyễn Vũ Duy (MSSV 2380600369, lớp 23DTHC6), GVHD ThS. Phan Đức Trí, HUTECH, HK1 2026–2027.

## Đọc trước khi làm bất cứ việc gì liên quan đến báo cáo
1. `context.md`: toàn bộ bối cảnh để viết báo cáo (đề tài, yêu cầu của thầy và trường, quyết định đã chốt, tiến độ thật, việc còn thiếu).
2. `docs/QUY_TAC_VIET.md`: quy tắc viết bắt buộc (cấm văn phong rỗng, cấm bịa số liệu).
3. Tài liệu gốc của giảng viên nằm trong `BaoCao/`. Khi `context.md` và tài liệu gốc khác nhau, theo tài liệu gốc và sửa lại `context.md`.

## Quy tắc khi viết báo cáo
- Chỉ ghi chức năng có trong mã nguồn hiện tại. Mỗi khẳng định nêu được file, lớp hoặc endpoint.
- Chưa có số liệu thật (khảo sát, kiểm thử, đánh giá AI, FPS) thì ghi `[CHƯA CÓ SỐ LIỆU]`. Không ước lượng, không tự tạo.
- Dữ liệu trong database dev (Fit_Gym Q9, 129 Tây Hòa, hội viên tuần 6) là dữ liệu giả định để demo. Khi đưa vào báo cáo phải ghi "dữ liệu mẫu".
- Xưng "em". Trích dẫn IEEE. Định dạng theo mục 3 của `context.md`.
- Báo cáo nộp dạng Word (.docx).

## Quy tắc khi sửa code
- Đọc `PROJECT_KNOWLEDGE_BASE.md` để nắm kiến trúc, schema và quy tắc nghiệp vụ.
- Đặc tả đang áp dụng: `docs/WEEK7_SPEC_3.md`, `docs/AI_FORM_CHECK.md` (ưu tiên khi hai file khác nhau), thiết kế app `docs/IOS_DESIGN_3.md` và `docs/design/`.
- Sau khi đổi code, cập nhật mục 7 và 8 của `context.md` cho khớp.
