# Quyết định thiết kế lại app hội viên (chốt 17/12/2026)

Nguồn khảo sát: `reports/Khảo sát dinh dưỡng tiến độ.md`, ghi chú trong `research_notes/Khảo sát dinh dưỡng tiến độ/` và `research_notes/Dinh dưỡng ngân sách an toàn/`.
Số nào ghi "quy ước đồ án" là do nhóm đặt, chưa có nguồn chính thức; lưu trong bảng SQL để chỉnh được.

## Phạm vi
- Chỉ app hội viên Flutter. Web quản trị giữ nguyên.
- Chức năng giữ nguyên, chỉ đổi giao diện; riêng 4 phần đổi nghiệp vụ: AI form check, Tiến độ, Dinh dưỡng (mới), tab Tôi.
- Thứ tự nghiệp vụ: AI form check → Tiến độ → Dinh dưỡng. Giao diện làm song song.
- Mọi dữ liệu nghiệp vụ mới lưu trong SQL Server `FitGymDev` (bảng, khóa, CHECK, FK, UNIQUE, migration EF, script `.sql` trong `database/`).

## Phân công
| Bên | Việc | File sở hữu |
|---|---|---|
| Antigravity | Thiết kế giao diện bằng `ui-ux-pro-max`, `unslop`, `design-taste-frontend`, `find-skills`: bộ màu, chữ, hiệu ứng, màn đăng nhập, bố cục các màn | `mobile/fit_gym_mobile/lib/core/ui/fit_theme.dart`, `fit_tokens.dart`, `fit_widgets.dart` (+ file hiệu ứng mới trong `lib/core/ui/`), `lib/features/auth/login_page.dart`, `docs/design/`; các màn khác chỉ sửa sau khi Claude giao trong `CLAUDE_HANDOFF.md` |
| Claude Code | Duyệt thiết kế; nghiệp vụ, API .NET, SQL, migration, logic Flutter, test; ráp giao diện vào chức năng | Phần còn lại |

Mỗi vòng ghi `OWN`, `NO-TOUCH`, `VERIFY` trong `docs/CLAUDE_HANDOFF.md`. Một file chỉ thuộc một bên trong một vòng.

## Giao diện
- Bộ màu: 2 màu trầm + 1 màu nổi, hiện đại, hơi hướng tương lai. Không làm nhạt ảnh mô hình cơ (người xám, cơ đỏ/cam, nền xám), nên màu nổi tránh đỏ và cam. Không vẽ lại ảnh cơ.
- Hiệu ứng: chuyển cảnh giữa màn, phản hồi khi bấm nút, hiệu ứng khi hoàn thành (xong buổi tập, đạt kỷ lục, xong check-in). Tắt hoặc giảm khi máy bật giảm chuyển động. Không giật, không lỗi.
- Bộ màu và màn đăng nhập phải được người dùng duyệt (ảnh chụp) trước khi áp dụng toàn app.
- Đăng nhập: làm lại giao diện, nút hiện/ẩn mật khẩu, báo lỗi rõ (sai mật khẩu, tài khoản khóa, mất mạng). Nghiệp vụ đăng nhập giữ nguyên.
- Tab Tôi: bố cục gọn, ít chữ; gói tập, số ngày còn lại, gia hạn, bảo lưu, thanh toán, check-in xem được ngay; sửa mục tiêu và chỉ số cơ thể tại chỗ; gom cài đặt (camera và khuôn mặt, dinh dưỡng, thông báo, đổi mật khẩu) về một mục.

## AI form check (Squat, Push-up trước)
- Nút "AI đánh giá" ngay trong màn bài tập: kết luận đúng/sai, lỗi ở đâu (mã `SQ-*`, `PU-*`), số rep mắc lỗi, kế hoạch cải thiện kèm bài sửa (theo NASM, ACE).
- Bài sửa là gợi ý; hội viên bấm "Thêm vào buổi tập tới" thì mới vào kế hoạch.
- Đánh giá bằng luật trên điểm khớp MediaPipe, không dùng mô hình ngôn ngữ.
- Nâng độ chính xác: thử `pose_landmarker` full/heavy nếu FPS đủ; bỏ khung hình có điểm khớp mờ; làm mượt và dùng hai ngưỡng khi đếm rep; chỉ báo lỗi lặp ở 2 rep trở lên; không rõ thì báo "không đánh giá được".
- Ngưỡng góc, câu nhắc, bài sửa lưu trong SQL, nối với danh mục mã lỗi (FK từ `CHI_TIET_LOI_AI.MaLoi`).
- Squat chỉ quay góc bên ở bản này.
- Đo tỷ lệ đúng bằng bộ clip có nhãn do người dùng quay; chưa đo thì ghi `[CHƯA CÓ SỐ LIỆU]`.

## Tiến độ
- Mọi chỉ số tính từ bảng hiệp tập.
- PR theo loại (tạ nặng nhất, e1RM, volume hiệp, nhiều Reps nhất). e1RM theo Brzycki, chỉ hiệp ≤ 10 Reps, bỏ hiệp khởi động.
- Bài tay không (Push-up, Pull-up) theo dõi bằng Reps, không quy ra kg.
- Sets theo nhóm cơ mỗi tuần (hiệp gián tiếp tính 0,5, ghi là theo preprint).
- Kết quả AI theo thời gian (lỗi giảm dần).
- Cân nặng: đường xu hướng, không phán theo từng ngày.
- Mỗi chỉ số so với tuần trước và có một dòng "bước tiếp theo". Buổi lỡ không hiện như thất bại.
- Nghỉ ngơi: check-in nhanh trước buổi tập (giờ ngủ, mức năng lượng, đau cơ), ghi "hội viên tự khai". Thông báo cục bộ hỏi mỗi ngày, mặc định 7:00, hội viên đổi giờ được. Ngủ ít hoặc đau nhiều thì gợi ý giảm tải.

## Dinh dưỡng
- Chế độ dinh dưỡng là tùy chọn: hỏi khi bắt đầu dùng app; bật lại sau trong Cài đặt dinh dưỡng bằng cách đi lại các bước lúc bắt đầu.
- Mục tiêu: giảm cân, tăng cân, duy trì, tăng cơ giảm mỡ.
- Nhu cầu: Mifflin-St Jeor + hệ số vận động; giảm cân 0,5–1% cân nặng/tuần; tăng cơ dư 10–20%; protein 1,6–2,2 g/kg; điều chỉnh hằng tuần theo cân nặng xu hướng khi đủ dữ liệu.
- Ngân sách: hội viên tự nhập; app gợi ý 3 mức theo ngày và theo tuần (quy ước đồ án, theo khảo sát: tiết kiệm 50.000–70.000 đ/ngày khi tự nấu, vừa 80.000–130.000 đ, thoải mái trên 150.000 đ); hiện số tiết kiệm khi mua theo tuần; ngân sách quá thấp thì báo mức tối thiểu đủ đạm.
- Giá: siêu thị, cửa hàng tiện lợi, Bách Hóa Xanh, AEON và chuỗi khác; mỗi giá có nơi bán, ngày, cờ khuyến mãi, nhãn "dữ liệu mẫu". Hội viên tự sửa giá trong app (giá riêng của hội viên, lưu SQL). Web không quản lý giá.
- Thực phẩm: lấy từ Bảng thành phần thực phẩm Việt Nam (NIN 2007), ghi nguồn từng dòng; thiếu thì USDA FoodData Central. Đánh dấu nhóm NOVA để hạn chế đồ chế biến sẵn.
- Món ăn: món Việt healthy, dễ nấu (luộc, hấp, áp chảo ít dầu, canh, nồi chiên không dầu), xoay vòng để không lặp món trong tuần.
- Nhật ký: hội viên đánh dấu "Đã ăn" hoặc "Ăn khác" cho từng bữa gợi ý.
- Cảnh báo an toàn (ngưỡng lưu SQL): trứng (AHA 2019: tới 1 quả/ngày với người khỏe; quy ước đồ án cảnh báo đỏ từ 3 quả/ngày; hạ ngưỡng khi khai bệnh nền); protein trên 3,0 g/kg, người bệnh thận trên 1,3 g/kg (KDIGO 2024); muối dưới 5 g/ngày, đường tự do dưới 10% năng lượng, chất béo bão hòa dưới 10% (WHO); thịt đỏ 350–500 g chín/tuần, hạn chế thịt chế biến (WCRF, IARC); cá nhiều thủy ngân (FDA/EPA); không cho mục tiêu từ 800 kcal/ngày trở xuống (NIDDK); không tự tạo thực đơn giảm cân cho người dưới 18 tuổi, mang thai, cho con bú, có bệnh nền.
