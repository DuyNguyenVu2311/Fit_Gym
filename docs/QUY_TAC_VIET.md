# Bộ quy tắc viết – Fit_Gym

Áp dụng cho MỌI văn bản trong dự án: báo cáo tuần, báo cáo đồ án, chú thích code, README, thông báo lỗi, nhãn giao diện, mô tả commit.
Hiệu lực: BẮT BUỘC. Văn bản vi phạm bất kỳ điều cấm nào dưới đây phải được viết lại trước khi giao.

Nguồn: tổng hợp từ hướng dẫn "Signs of AI writing" của cộng đồng Wikipedia, qua bài của TechCrunch và The Decoder. Các mẫu này là tín hiệu, không phải bằng chứng văn bản do AI viết. Quy tắc dưới đây cấm chúng vì chúng làm văn bản rỗng và khó kiểm chứng, bất kể ai viết.

## Nguyên tắc gốc
**Mỗi câu phải mang một thông tin kiểm chứng được.** Con số, tên, ngày, đường dẫn, kết quả chạy, hành vi của code. Câu không chứa thông tin như vậy thì xóa.

## A. Cấm phóng đại tầm quan trọng
- **A1.** Cấm khẳng định một thứ "quan trọng", "then chốt", "cốt lõi", "bước ngoặt", "nền tảng vững chắc" mà không nêu hậu quả đo được nếu thiếu nó.
- **A2.** Cấm các cụm: "đóng vai trò quan trọng/then chốt", "là minh chứng cho", "nhấn mạnh tầm quan trọng của", "góp phần quan trọng", "mang ý nghĩa to lớn", "một thời khắc/dấu mốc", "một phong trào rộng lớn hơn", "ngày càng quan trọng".
- **A3.** Cấm gán ý nghĩa biểu tượng cho sự vật kỹ thuật ("thể hiện tinh thần…", "tượng trưng cho…").
- Viết thay: nêu sự việc và hậu quả. Sai: "Module xác thực đóng vai trò then chốt trong hệ thống." Đúng: "Module xác thực chặn mọi gọi `/api/member/*` không có token (trả 401)."

## B. Cấm mệnh đề đuôi mơ hồ
- **B1.** Cấm thêm vế cuối câu để làm ra vẻ quan trọng: "…nhấn mạnh ý nghĩa của…", "…phản ánh sự phù hợp liên tục của…", "…cho thấy tầm quan trọng của…", "…góp phần nâng cao…", "…tạo nền tảng cho…".
- **B2.** Cấm cụm "nhằm mục đích" khi không nêu mục đích cụ thể. Mục đích phải là một việc làm được, kiểm tra được.
- Viết thay: kết câu ở thông tin cuối cùng. Sai: "Hệ thống tính ngày hết hạn tự động, góp phần nâng cao trải nghiệm hội viên." Đúng: "Hệ thống tính ngày hết hạn bằng `RegistrationValidity.Evaluate`, không lưu trạng thái vào cơ sở dữ liệu."

## C. Cấm ngôn ngữ quảng cáo
- **C1.** Cấm tính từ khen: "hiện đại", "tối ưu", "toàn diện", "đột phá", "linh hoạt", "mạnh mẽ", "thông minh", "tiện lợi", "trực quan", "mượt mà", "liền mạch", "vượt trội", "chuyên nghiệp", "đẳng cấp", "ấn tượng".
- **C2.** Cấm miêu tả giao diện hoặc cảnh vật theo giọng quảng cáo. Mô tả giao diện bằng thành phần cụ thể: màn nào, nút nào, dữ liệu nào.
- **C3.** Cấm mô tả lợi ích chung chung ("mang lại giá trị", "nâng cao hiệu quả", "tiết kiệm thời gian") nếu không kèm số đo thật hoặc cách đo.
- Ngoại lệ duy nhất cho C1: trích nguyên văn từ nguồn có ghi nguồn.

## D. Cấm độn độ nổi bật
- **D1.** Cấm liệt kê bằng chứng "được nhắc đến" hay "được công nhận" để làm chủ thể trông đáng chú ý. Mỗi nguồn trích phải phục vụ một khẳng định cụ thể ngay trong câu.
- **D2.** Cấm trích dẫn nguồn không dùng. Mỗi mục trong danh mục tài liệu tham khảo phải được dẫn ở ít nhất một chỗ trong bài.
- **D3.** Cấm viết "theo các nghiên cứu", "nhiều chuyên gia cho rằng" mà không nêu tên nguồn.

## E. Cấm cấu trúc câu máy móc
- **E1. Quy tắc ba:** cấm liệt kê đúng ba mục chỉ vì thói quen. Số mục phải bằng số mục có thật trong dữ liệu. Nếu có hai thì viết hai, có năm thì viết năm.
- **E2. Đối lập phủ định:** cấm mẫu "không chỉ… mà còn…", "không đơn thuần là… mà là…", "không phải… mà là…" khi dùng để tô điểm. Nói thẳng điều đúng.
- **E3.** Cấm mở bài bằng câu bối cảnh chung ("Trong bối cảnh công nghệ phát triển…", "Ngày nay…"). Vào việc ngay ở câu đầu.
- **E4.** Cấm câu kết tổng kết lặp lại điều vừa nói ("Tóm lại…", "Nhìn chung…", "Có thể thấy rằng…"). Kết đoạn bằng thông tin cuối cùng hoặc dừng.
- **E5.** Mỗi đoạn tối đa một ý chính. Câu dài hơn 35 từ phải tách.

## F. Cấm dấu hiệu bề mặt
- **F1.** Cấm dùng dấu gạch ngang dài (—) và gạch ngang vừa (–) làm dấu ngắt ý trong câu. Dùng dấu phẩy, dấu chấm hoặc dấu hai chấm. Gạch ngang chỉ được dùng cho khoảng giá trị ("23/11 – 29/11") và tên tiêu đề kỹ thuật cố định.
- **F2.** Cấm dùng emoji, ký hiệu trang trí, dấu chấm than trong văn bản và giao diện.
- **F3.** Cấm lạm dụng in đậm. Chỉ in đậm tên mục, thuật ngữ lần đầu hoặc cảnh báo thật sự.
- **F4.** Cấm từ đệm không mang nghĩa: "một cách", "thực sự", "rất", "vô cùng", "đặc biệt là", "nói chung", "về cơ bản".
- **F5.** Cấm các từ sáo đã bị gắn với văn bản AI: "khám phá", "đi sâu vào", "xuyên suốt", "đa chiều", "bức tranh toàn cảnh", "hệ sinh thái" (trừ khi nói về hệ sinh thái Flutter/.NET thật), "hành trình", "kiến tạo", "nâng tầm", "khai phá".

## G. Quy tắc dữ liệu (cấm bịa)
- **G1.** Cấm viết số liệu, kết quả test, ảnh chụp, tỉ lệ đúng/sai, thời gian chạy khi chưa có lần chạy thật. Chưa có thì ghi `[CHƯA CÓ SỐ LIỆU]`.
- **G2.** Cấm khẳng định "đã hoàn thành", "hoạt động ổn định", "đạt yêu cầu" khi chưa có bằng chứng đi kèm (lệnh đã chạy và kết quả).
- **G3.** Mọi khẳng định về code phải khớp mã nguồn hiện tại: nêu được tên file, lớp hoặc endpoint.
- **G4.** Dữ liệu mẫu trong thiết kế phải ghi rõ "dữ liệu mẫu". Cấm đưa vào báo cáo như dữ liệu thật.
- **G5.** Phần AI chỉ viết là "thử nghiệm" và nêu giới hạn đã quan sát. Cấm cam kết độ chính xác khi chưa đo.

## H. Nhãn giao diện và thông báo lỗi
- **H1.** Nhãn ngắn, viết thường kiểu câu (sentence case), không kết thúc bằng dấu chấm. Chỉ đoạn nhiều câu mới có dấu chấm cuối.
- **H2.** Thông báo lỗi nêu việc gì sai và cách sửa, không xin lỗi dài, không dấu chấm than. Ví dụ: "Mật khẩu cần ít nhất 8 ký tự, gồm chữ hoa, chữ thường, số và ký tự đặc biệt".
- **H3.** Không câu chào kiểu "Chào mừng bạn quay lại!". Tiêu đề màn hình là tên ngữ cảnh.
- **H4.** Một khái niệm dùng một tên duy nhất trong toàn bộ dự án (ví dụ "gia hạn", không xen kẽ "tái đăng ký").

## Kiểm tra trước khi giao (làm đủ, theo thứ tự)
1. Tìm bằng công cụ các cụm cấm ở A2, B1, C1, F4, F5 và các ký tự `—`, `–` trong câu, emoji, dấu `!`. Còn kết quả thì sửa.
2. Với mỗi câu, tự hỏi: câu này chứa thông tin kiểm chứng được nào? Không có thì xóa.
3. Đếm các danh sách đúng ba mục và các câu "không chỉ… mà còn…". Mỗi chỗ phải có lý do từ dữ liệu.
4. Đối chiếu mọi con số và tên file với mã nguồn hoặc kết quả chạy thật.
5. Đọc to một đoạn bất kỳ. Đoạn nào có thể dán vào báo cáo của dự án khác mà vẫn đúng thì viết lại cho cụ thể hơn.

## Khi vi phạm
Sửa ngay, không giải thích dài. Nếu quy tắc xung đột với yêu cầu của giảng viên hoặc biểu mẫu bắt buộc, theo yêu cầu đó và ghi chú lý do ở cuối câu trả lời.
