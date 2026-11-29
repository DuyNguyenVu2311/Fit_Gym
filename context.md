# context.md – Bối cảnh viết báo cáo đồ án Fit_Gym

Cập nhật: 29/11/2026 (cuối tuần 7). Nguồn: các file trong `BaoCao/`, `docs/`, `PROJECT_KNOWLEDGE_BASE.md`, mã nguồn nhánh `main` commit `e811c4d`, và buổi phỏng vấn với sinh viên ngày 29/11/2026.

---

## 1. Thông tin hành chính

| Mục | Giá trị |
|---|---|
| Tên đề tài (chính thức, theo phiếu tiến độ) | Xây dựng hệ thống quản lý phòng gym trên nền tảng web và di động, tích hợp trợ lý tập luyện cá nhân hóa và phân tích động tác bằng AI sử dụng ASP.NET Core và Flutter |
| Sinh viên | Nguyễn Vũ Duy, MSSV 2380600369, lớp 23DTHC6, Nhóm 23 (làm cá nhân) |
| Ngành / chuyên ngành | Công nghệ thông tin / Hệ thống thông tin ứng dụng |
| Trường / khoa | Trường Đại học Công nghệ TP. HCM (HUTECH), Khoa Công nghệ Thông tin |
| GVHD | ThS. Phan Đức Trí |
| Học kỳ | HK1, năm học 2026–2027 |
| Trang bìa | Mẫu `BaoCao/[3] Trang bia DACN.doc` |
| Repo | `DuyNguyenVu2311/Fit_Gym` |

Lưu ý: đề cương (`ĐỀ CƯƠNG ĐỀ TÀI ĐỒ ÁN CHUYÊN NGÀNH.docx`) ghi tên khác ("...phòng tập thể hình đa nền tảng..."). Dùng tên theo phiếu tiến độ ở bảng trên.

### 1.1. Mốc thời gian

| Mốc | Ngày |
|---|---|
| Duyệt bài toán và yêu cầu | 25/10/2026 |
| Duyệt mô hình dữ liệu và hệ thống | 08/11/2026 |
| Nghiệm thu MVP | 29/11/2026 |
| Tuần 8: Checkpoint 1, rà soát và chốt phạm vi | 30/11 – 06/12/2026 |
| Tuần 9: Checkpoint 2, hoàn thiện và kiểm thử, video demo 3–5 phút | 07/12 – 13/12/2026 |
| Tuần 10: Checkpoint 3, nghiệm thu, feature freeze, portfolio | 14/12 – 20/12/2026 |
| Nộp báo cáo online trên LMS | 21/12 – 27/12/2026 |
| Bảo vệ trước hội đồng | 28/12/2026 – 10/01/2027 |

### 1.2. Góp ý của GVHD
Chưa ghi nhận góp ý cụ thể nào. Phần nhận xét trong phiếu theo dõi đang trống. Khi có góp ý, ghi vào đây kèm ngày.

---

## 2. Tài liệu yêu cầu của giảng viên và trường (trong `BaoCao/`)

| File | Nội dung chính | Dùng cho |
|---|---|---|
| `YeuCau_DACN_HTTT(TaiLieuGoc).pdf` | Yêu cầu gốc của bộ môn: Mở đầu, Ch1–Ch4, Kết luận; CSDL đạt 3NF; liệt kê đủ RBTV; UML (Use case và Class bắt buộc); hoàn thiện ≥ 70% mới xét 6 điểm; tỉ lệ sao chép > 50% không cho ra báo cáo | Thang điểm, nội dung tối thiểu |
| `YEUCAUNOIDUNGDOAN(ThamKhao).pdf` | Chi tiết từng chương: khảo sát, User Story (MoSCoW), Context diagram, BPMN, Flowchart, ERD, DFD mức 0 và 1, RBTV, Use case, Class, Sequence, Activity, kiến trúc, UI/UX, backend, frontend, kiểm thử, triển khai, kết luận; 4 phụ lục bắt buộc | Khung nội dung quyển báo cáo |
| `KeHoach3TuanCuoi.pdf` | Kế hoạch tuần 8–10, cấu trúc báo cáo cuối (Mở đầu + 5 chương + Kết luận), 8–12 test case, kịch bản bảo vệ 10 phút, README, nguyên tắc dùng AI | Tuần 8–10, bảo vệ |
| `CÁC NỘI DUNG CẦN NGHIÊM TÚC BÁM SÁT.docx` | Mô hình BUSINESS → DATA → SYSTEM → INTELLIGENCE → VALUE; quy trình 8 bước; tiêu chí chấm; 4 mốc duyệt | Định hướng tổng thể |
| `RubricDoAn.pdf` | Rubric 9 tiêu chí (bảng ở mục 2.2) | Tự đánh giá |
| `YEUCAUBAOCAO(dukien).pdf` | Nội dung thuyết trình 10 phút | Slide và bảo vệ |
| `[4] Huong dan viet DACN.doc` | Quy định trình bày của khoa | Định dạng (mục 3) |
| `Phieu theo doi tien do DACN.doc` | Nội dung từng tuần 1–10, cần GVHD ký | Báo cáo tuần |
| `[3] Trang bia DACN.doc` | Mẫu trang bìa | Trang bìa |

### 2.1. Thứ tự ưu tiên của thầy
Làm đúng nghiệp vụ → đúng dữ liệu → đúng hệ thống → sản phẩm hoàn chỉnh → sau đó mới nâng cao bằng AI. Thầy viết rõ: không được đồng nhất đồ án HTTT với một website CRUD có gắn chatbot AI. Thầy kiểm soát chặt phần thiết kế dữ liệu. Sinh viên phải tự giải thích được 8 câu hỏi sau:
1. Thực thể lấy từ nghiệp vụ nào.
2. Vì sao cần bảng đó.
3. Chọn khóa chính, khóa ngoại dựa trên gì.
4. Bản số quan hệ.
5. Vì sao có bảng trung gian.
6. Phụ thuộc hàm và cách đảm bảo 3NF.
7. RBTV nào dùng PK/FK/UNIQUE/CHECK, RBTV nào cần logic giao dịch hoặc trigger.
8. Dữ liệu được truy vấn và tổng hợp ra sao.

### 2.2. Rubric chấm

| Tiêu chí | Tỉ lệ |
|---|---|
| Phân tích, mô hình hóa vấn đề | 10% |
| Đề xuất giải pháp | 10% |
| Bố cục, chất lượng báo cáo | 10% |
| Trình bày, thuyết trình | 10% |
| Mức độ hoàn thiện chức năng | 15% |
| Tính đúng và chất lượng kỹ thuật | 15% |
| Tính tiện dụng, khả năng ứng dụng | 10% |
| Áp dụng công nghệ/kỹ thuật mới | 10% |
| Làm việc với GVHD, tinh thần học tập | 10% |

Ngưỡng điểm (theo tài liệu gốc): hoàn thiện ≥ 70% xét đến 6 điểm; thể hiện khả năng phát triển xét đến 7; khả năng ứng dụng thực tiễn xét đến 8; có điểm mới về công nghệ, kỹ thuật hoặc tính năng so với sản phẩm trên thị trường xét đến 9.

### 2.3. Phụ lục bắt buộc (theo `YEUCAUNOIDUNGDOAN`)
1. Nhật ký làm việc và phân công: bảng thời gian, đầu việc, % đóng góp. Làm cá nhân thì một người 100%.
2. Hướng dẫn chạy nhanh: môi trường, câu lệnh, tài khoản demo.
3. Data dictionary: mô tả bảng, cột, kiểu dữ liệu.
4. Tài liệu khảo sát: mẫu form và câu hỏi phỏng vấn rút gọn.

---

## 3. Quy định trình bày (theo `[4] Huong dan viet DACN.doc`)

- Khổ A4, in một mặt. Phần chính 40–50 trang, không tính phụ lục. Phụ lục không dày hơn phần chính.
- Font Times New Roman 13. Tiêu đề chương cỡ 16, in đậm. Mục cỡ 14, in đậm. Tiểu mục cỡ 14, in nghiêng. Tiểu mục con cỡ 13, gạch chân. Không đánh số sâu hơn 4 cấp (ví dụ 4.1.2.3).
- Dãn dòng 1.5. Lề trên 2 cm, dưới 2.5 cm, trái 3 cm, phải 2 cm. Số trang đặt giữa, dưới trang.
- Chỉ dùng số tự nhiên, không dùng số La Mã. Mỗi nhóm tiểu mục phải có ít nhất 2 tiểu mục: có 2.1.1 thì phải có 2.1.2.
- Đánh số hình và bảng theo chương (Hình 3.4, Bảng 2.1). Tên bảng đặt trên bảng, tên hình đặt dưới hình. Trong bài phải nhắc đến số hình hoặc bảng.
- Chữ viết tắt: ghi đầy đủ ở lần đầu, chữ viết tắt để trong ngoặc. Viết tắt nhiều thì lập danh mục theo thứ tự A, B, C.
- Thứ tự phần đầu quyển: trang phụ bìa, lời cam đoan, mục lục, danh mục ký hiệu và chữ viết tắt, danh mục bảng, danh mục hình.
- Trích dẫn: chuẩn **IEEE** ([1], [2]) theo lựa chọn của sinh viên. Mỗi tài liệu trong danh mục phải được dẫn ít nhất một lần.
- Đạo văn: theo khoa, trên 20% nội dung sao chép thì 0 điểm (ngưỡng nghiêm hơn mức 50% của bộ môn, nên lấy 20% làm giới hạn).
- Xưng hô: "em".
- Văn phong: theo `docs/QUY_TAC_VIET.md`.

---

## 4. Cấu trúc quyển báo cáo cuối (đã chốt)

Theo `KeHoach3TuanCuoi.pdf`: Mở đầu + 5 chương + Kết luận. Báo cáo tuần 1–6 đánh số chương không theo cấu trúc này: tuần 2–3 là Chương 2, tuần 4 là Chương 3, tuần 5 là Chương 4, tuần 6 là Chương 5. Khi gộp thành quyển cuối, sắp xếp lại các chương theo bảng dưới.

| Phần | Nội dung bắt buộc | Lấy từ |
|---|---|---|
| Mở đầu | Lý do chọn đề tài, mục tiêu, đối tượng, phạm vi làm và không làm, cấu trúc báo cáo | Đề cương, báo cáo tuần 1 |
| Ch1. Phân tích yêu cầu hệ thống | Khảo sát (số mẫu, top 5 insight), AS-IS/TO-BE, actor, FR/NFR/BR, User Story + MoSCoW + acceptance criteria, Context diagram, BPMN (1–2 quy trình), Flowchart (≥ 2) | Tuần 2, khảo sát tuần 8 |
| Ch2. Mô hình dữ liệu | ERD, lược đồ quan hệ, PK/FK/bản số, 3NF (ví dụ trước/sau chuẩn hóa), DFD mức 0 và 1, danh mục RBTV + cách cài đặt (CHECK/UNIQUE/FK/transaction), đoạn DDL đã chạy | Tuần 3, tuần 4, migrations |
| Ch3. Phân tích và thiết kế hệ thống | Use case + đặc tả (pre/post, luồng chính, luồng thay thế, ngoại lệ), Class diagram (lý do chọn kiểu quan hệ), Sequence (≥ 2, có alt/opt), Activity (≥ 2, có swimlane), kiến trúc, so sánh ≥ 2 phương án công nghệ, bảng phiên bản | Tuần 2, tuần 4 |
| Ch4. Xây dựng hệ thống | UI/UX, backend (request/response API thật), frontend, tích hợp, ≥ 2 báo cáo thống kê, phần AI | Tuần 5, 6, 7 |
| Ch5. Kiểm thử và triển khai | Bảng test case + tỉ lệ pass, bug tiêu biểu và cách sửa, đánh giá AI, hướng dẫn cài đặt, rủi ro | Tuần 8–9 |
| Kết luận | So sánh kết quả với mục tiêu (có số liệu), hạn chế, kinh nghiệm, hướng phát triển | Tuần 10 |
| Tài liệu tham khảo | IEEE | |
| Phụ lục | 4 phụ lục bắt buộc (mục 2.3) | |

### 4.1. Báo cáo tuần
Mỗi tuần nộp một file Word riêng, theo nội dung của phiếu tiến độ tuần đó. Cách đánh số chương được tự trình bày lại, miễn khớp yêu cầu của thầy và trường. Song song, nội dung các tuần được gộp dần vào quyển chính theo bảng trên.

---

## 5. Bài toán và phạm vi (đã chốt)

### 5.1. Vấn đề
Phòng gym vừa và nhỏ ghi hội viên, gói tập, thanh toán, kho và thiết bị bằng sổ sách, Excel hoặc nhiều công cụ rời. Hậu quả: khó tra thời hạn gói, khó đối soát giao dịch, khó kiểm tra tồn kho và tình trạng máy. Phía hội viên mới tập không có huấn luyện viên riêng, không biết chọn bài, không tự kiểm tra được kỹ thuật động tác.

Chưa có khảo sát. Các nhận định về hiện trạng phòng gym hiện chỉ là giả định. Xem mục 9.

### 5.2. Bối cảnh mô phỏng
- Mỗi đơn vị gym có bản cài đặt và database SQL Server riêng (single-tenant), bắt đầu từ một cơ sở. Chưa hỗ trợ nhiều chi nhánh.
- Database dev có đơn vị "Fit_Gym Q9", địa chỉ "129 Tây Hòa", 21 hội viên và các giao dịch từ file `FitGym_Tuan6_30_du_lieu_mau.xlsx`. Toàn bộ là **dữ liệu giả định** để demo, không phải phòng gym thật. Khi dùng trong báo cáo phải ghi "dữ liệu mẫu".
- Giá gói ở bản dev (300.000đ / 850.000đ, vé ngày 30.000đ) là giá giả định.

### 5.3. Vai trò (đã chốt 3 vai trò)

| Vai trò | Kênh | Ghi chú |
|---|---|---|
| Quản lý (`QuanLy`) | Web | Gộp cả quyền của Chủ phòng gym. Đề cương và use case tuần 2 có 4 vai trò; báo cáo cuối phải giải thích việc gộp: phòng gym vừa và nhỏ thường do chủ trực tiếp quản lý, tách riêng vai trò chủ thì thêm phân quyền mà không thêm nghiệp vụ |
| Nhân viên (`NhanVien`) | Web | Việc quầy: check-in, đăng ký, bán hàng, chốt ca, hội viên, thiết bị (báo hỏng) |
| Hội viên (`HoiVien`) | App Flutter, Android | Không có vai trò nội bộ, không đăng nhập web được |

Định nghĩa vai trò trong code: `src/FitGym.Application/Security/FitGymRoles`.

### 5.4. Phân loại MoSCoW (đã chốt ngày 29/11/2026)

| Mức | Chức năng |
|---|---|
| Must | Đăng nhập, phân quyền; hội viên; gói tập; đăng ký và gia hạn; thanh toán tiền mặt và QR (nhân viên xác nhận tay); check-in tại quầy và bằng mã QR trong app; kho; thiết bị và bảo trì; báo cáo doanh thu và vận hành; app hội viên (gói, gia hạn, lịch sử, mục tiêu, bài tập, lịch tập, đổi mật khẩu); đề xuất kế hoạch tập rule-based; AI phân tích **Squat** (đếm lần + luật bắt lỗi + đánh giá bằng video) |
| Should | Chỉ số cơ thể (cân nặng, số đo) và TDEE: làm ở tuần 8, cần thêm bảng mới (mục 8.2); khuyến mãi, bảo lưu, chốt ca, nhật ký thao tác (đã có code) |
| Could | AI cho Push-up và Bicep curl (chỉ làm sau khi Squat đã đo xong) |
| Won't | Check-in bằng nhận diện khuôn mặt (giữ API cổng `/api/gate/*` và bảng sinh trắc học làm điểm tích hợp, đưa vào hướng phát triển); cổng thanh toán tự động (VietQR/PayOS webhook); điều khiển cửa ra vào; iOS; nhiều chi nhánh; refresh token trên mobile; tự huấn luyện mô hình AI; chẩn đoán y tế |

Đề cương có câu "chưa phát triển ứng dụng di động riêng biệt trên Android và iOS". Câu này mâu thuẫn với dự án. Báo cáo cuối sửa thành: có app Flutter cho Android; iOS nằm ngoài phạm vi.

---

## 6. Công nghệ (đã chốt)

| Thành phần | Công nghệ | Ghi chú |
|---|---|---|
| Backend | .NET 9, ASP.NET Core MVC (Razor, Bootstrap 5) cho web; ASP.NET Core Minimal API cho mobile | `src/FitGym.Web`, `src/FitGym.Api` |
| Kiến trúc | 4 project: Web, Api, Application (entity, interface, quy tắc), Infrastructure (EF Core, Identity, service) | Web và Api dùng chung tầng nghiệp vụ |
| CSDL | SQL Server Express, EF Core 9 (migrations) | `src/FitGym.Infrastructure/Persistence/Migrations` |
| Xác thực | ASP.NET Core Identity (`int` key); cookie cho web, bearer token cho API; kiểm tra SecurityStamp | |
| QR | QRCoder | Payload `FIT_GYM\|TT-{id}\|{amount}\|{code}` |
| Mobile | Flutter (Dart), `http`, `flutter_secure_storage`, `camera` | Chỉ Android |
| Pose AI | **MediaPipe Pose Landmarker** qua gói `mediapipe_vision` 0.5.0 (repo `google/flutter-mediapipe`), chạy trên điện thoại, 33 điểm khớp | Đã chốt 29/11/2026 |
| Đề xuất kế hoạch | Rule-based (luật theo mục tiêu, trình độ, số ngày/tuần, số phút/buổi) | `IPlanSuggestionService` |
| Công cụ | Visual Studio 2022, VS Code, SSMS, Postman, Git/GitHub, StarUML | |

### 6.1. So sánh thư viện pose (đưa vào Ch3, mục kiến trúc và lựa chọn công nghệ)
Số liệu lấy từ pub.dev ngày 29/11/2026.

| Tiêu chí | MediaPipe (`mediapipe_vision`) | ML Kit (`google_mlkit_pose_detection`) |
|---|---|---|
| Chi phí | Miễn phí, chạy trên máy | Miễn phí, chạy trên máy |
| Người duy trì | Google (`google/flutter-mediapipe`) | Cộng đồng (`flutter-ml`) |
| Phiên bản | 0.5.0 (26/11/2026) | 1.0.3 (13/11/2026) |
| Nền tảng | Android, Web | Android, iOS |
| Lượt thích / lượt tải 30 ngày | 5 / 2.353 | 82 / 37.480 |
| Mô hình | BlazePose, 33 điểm | BlazePose, 33 điểm |

Lý do chọn MediaPipe: dự án chỉ làm Android; đề cương ghi MediaPipe; code đã chạy camera và vẽ điểm khớp (`mobile/fit_gym_mobile/lib/features/pose/pose_camera_test_page.dart`). Rủi ro: gói mới, ít người dùng. Phương án dự phòng là ML Kit. Vì hai gói dùng cùng 33 điểm BlazePose, bộ luật đếm lần và bắt lỗi dùng lại được, chỉ phải viết lại phần đọc khung hình.

Báo cáo tuần 1 ghi "Google ML Kit Pose Detection". Báo cáo cuối dùng MediaPipe và đưa ML Kit vào bảng so sánh.

---

## 7. Hiện trạng mã nguồn (commit `e811c4d`, 29/11/2026)

Chi tiết schema và quy tắc: `PROJECT_KNOWLEDGE_BASE.md`. Mục này chỉ ghi phần cần cho báo cáo. Ngoài các mục ghi rõ là lấy từ README, mọi mục "đã có" dưới đây mới được xác nhận bằng đọc code. Kết quả chạy ngày 29/11/2026 (sau việc 8.2.1, chưa commit): `dotnet build` 0 lỗi; `dotnet test` không chạy test nào vì 10 project trong `tests/` là console app, phải chạy bằng `dotnet run --project tests/<tên>`. PASS: ApiFunctionalTests, TrainingFunctionalTests, RegistrationRulesTests, ReportsFunctionalTests, WarehouseFunctionalTests, WebWorkflowTests. Không chạy được do môi trường: EquipmentFunctionalTests và FunctionalTests (cần biến `FITGYM_TEST_CONNECTION`), OrganizationTests (cần database chưa cấu hình đơn vị). `flutter analyze` không lỗi, `flutter test` 19/19 PASS.

### 7.1. Web (`src/FitGym.Web/Features`)
Accounts, AuditLog, CheckIns, Equipment, Freezes, Members, Organization, Packages, Promotions, Registrations, Reports, Sales, Shared, Shifts, Training, Warehouse.
- Đăng ký tại quầy một trang (khách mới hoặc hội viên cũ, chọn gói, đồng ý sinh trắc học, tiền mặt/QR). Gia hạn nối tiếp thời hạn. Chống gửi trùng bằng `MaYeuCau`.
- Check-in theo hai cách: tại quầy (tìm tên hoặc SĐT, có lý do) và quét mã QR app (mã ký số, hạn 60 giây, dùng một lần).
- Bán hàng tại quầy, vé ngày, khuyến mãi theo %, bảo lưu (quản lý duyệt), chốt ca, nhật ký thao tác, buộc đổi mật khẩu sau khi đặt lại.
- Báo cáo `/Reports` (chỉ Quản lý): doanh thu theo nguồn (gói, vé ngày, bán hàng), lượt vào theo giờ, tỉ lệ gia hạn, xuất CSV. Logic nằm trong `IReportService` / `ReportService`.
- Training trên web chỉ còn danh mục bài tập. Hồ sơ mục tiêu và duyệt kế hoạch đã gỡ khỏi web.

### 7.2. API (`src/FitGym.Api`)
`/api/auth/login`, `/api/auth/change-password`; `/api/member/`: `me`, `subscriptions`, `subscriptions/current`, `packages`, `renewals/quote`, `POST renewals`, `payments`, `payments/{id}/qr`, `check-ins`, `check-in-code`, `training-profile` (GET/PUT), `exercises`, `exercises/{id}`, `training-plans/current`, `POST training-plans/suggest`, `POST training-plans/{id}/apply`, `training-sessions`, `training-sessions/{id}/complete`, `training-sessions/{id}/analyses` (GET), `progress`, `notifications`; `/api/organization`, `/api/organization/logo`; `/api/gate/access`, `/api/gate/entry` (khóa API); `/api/health`.

### 7.3. App Flutter (`mobile/fit_gym_mobile/lib/features`)
Đăng nhập, trang chủ, gia hạn, lịch sử, mục tiêu tập (`training_goals_page`), bài tập, lịch tập (`schedule_page`), đề xuất và áp dụng kế hoạch (`plan_preview_page`), tiến độ, thông báo, đổi mật khẩu. Màn thử camera pose mở từ màn đăng nhập. Thiết kế 18 màn hình ở `docs/design/` (bản thiết kế phong cách iOS, app thực tế chạy Android).

### 7.4. CSDL
22 bảng nghiệp vụ theo ERD đã duyệt ngày 08/11 cộng các bảng Identity. Migrations thêm sau ngày duyệt: `AddTrainingPlanApprovalTime`, `DayPassSchema`/`DayPassData`, `Promotions` (`KHUYEN_MAI`), `ShiftsAndAudit`, `Freezes` (`BAO_LUU`). Báo cáo cuối phải cập nhật ERD, RBTV và data dictionary cho các bảng này, và giải thích lý do thêm.

### 7.5. Kiểm thử
10 project trong `tests/` (ApiFunctionalTests, DataImporter, EquipmentFunctionalTests, FunctionalTests, OrganizationTests, RegistrationRulesTests, ReportsFunctionalTests, TrainingFunctionalTests, WarehouseFunctionalTests, WebWorkflowTests), 17 script `.ps1`, các test `.cjs` và `.mjs`. Báo cáo tuần 6 có 16 test case (TC01–TC16, Bảng 5.5).

---

## 8. Đối chiếu tuần 7 và việc còn thiếu

### 8.1. Phiếu tiến độ tuần 7 so với code

| Nội dung phiếu tuần 7 | Trạng thái | Bằng chứng / việc còn lại |
|---|---|---|
| Hoàn thiện thống kê doanh thu, báo cáo quản lý | Đã có | `ReportService`, `/Reports`, xuất CSV, `FitGym.ReportsFunctionalTests` |
| Flutter: xem gói tập | Đã có | `member_home_page`, `renewal_page` |
| Flutter: thiết lập mục tiêu | Đã có | `training_goals_page`, `PUT /api/member/training-profile` |
| Flutter: theo dõi lịch tập | Đã có | Hội viên tự đề xuất và áp dụng kế hoạch trong app (xong ngày 29/11/2026, sau hạn tuần 7), lịch tập có buổi từ đó |
| Thử nghiệm đề xuất kế hoạch | Đã có (làm xong ngày 29/11/2026) | `PlanSuggestionRules.Build`, `PlanSuggestionService.SuggestAsync/ApplyAsync`, `POST /api/member/training-plans/suggest` và `/{id}/apply`, `plan_preview_page.dart`; test: `FitGym.TrainingFunctionalTests`, `FitGym.ApiFunctionalTests`, `test/member_plan_test.dart` |
| Thử nghiệm phân tích động tác AI | Mới ở bước thử camera | `pose_camera_test_page` đo FPS và vẽ điểm khớp; chưa đếm lần, chưa có luật, chưa có `POST .../analyses`, chưa có số liệu đánh giá |

Khi viết báo cáo tuần 7: ghi đúng bảng trên. Phần chưa xong ghi "đang thực hiện, chuyển sang tuần 8" kèm lý do. Không ghi là đã hoàn thành.

### 8.2. Quyết định mới cần làm trong code (tuần 8)
1. **Kế hoạch tập (code xong 29/11/2026):** hội viên tự bấm "Đề xuất kế hoạch" ở màn Lịch tập, xem trước, bấm "Áp dụng kế hoạch". Không cần nhân viên duyệt. Code:
   - `POST /api/member/training-plans/suggest`: tạo kế hoạch `DeXuat` 4 tuần (28 ngày) từ hôm nay (giờ UTC+7), trả bản xem trước gồm bài tập và `DieuKienTap`. Mỗi hội viên giữ một bản đề xuất chưa áp dụng; đề xuất lại thì xóa bản cũ. Chưa có hồ sơ mục tiêu → 400.
   - `POST /api/member/training-plans/{id}/apply`: chỉ chủ kế hoạch (kế hoạch người khác → 404); áp dụng lần hai → 400. Kế hoạch `DangApDung` cũ chuyển `DaKetThuc`; các buổi `DaLenLich` của kế hoạch cũ từ ngày bắt đầu kế hoạch mới bị xóa, giữ buổi đã hoàn thành hoặc đã có kết quả AI. Sinh `BuoiTap` theo lịch. Cột `NgayDuyet` nay là thời điểm hội viên áp dụng.
   - `IPlanSuggestionService.ApproveAsync(id)` đổi thành `ApplyAsync(memberId, id)`. `EditAsync` (sửa kế hoạch của nhân viên) còn trong service nhưng không còn nơi gọi.
   - App: nút "Đề xuất kế hoạch" (chưa có kế hoạch) và "Đề xuất kế hoạch mới" ở `schedule_page.dart`; màn `plan_preview_page.dart` hiện bài theo thứ, cảnh báo nếu hồ sơ có điều kiện tập (không tự bỏ bài). Thông báo đổi thành "Kế hoạch tập mới đã được áp dụng."
   - Báo cáo còn phải sửa: use case, activity và đặc tả kế hoạch tập (đặc tả tuần 7 và `WEEK7_SPEC_3.md` mục 5.1 ghi nhân viên duyệt).
2. **AI Squat (Must):** làm theo `docs/AI_FORM_CHECK.md`: máy trạng thái đếm lần (đứng > 160°, xuống < 110°), 5 luật SQ-DEPTH, SQ-TORSO, SQ-HEEL, SQ-TEMPO, SQ-FATIGUE với ngưỡng đặt trong file cấu hình; clip vẽ lại từ tọa độ khớp, không có hình người; `POST /api/member/training-sessions/{id}/analyses`. Ngưỡng hiện là giá trị khởi đầu chưa được huấn luyện viên xác nhận.
3. **Đánh giá AI:** 10–20 video squat nghiêng, đếm tay làm chuẩn, tính tỉ lệ đếm đúng; với mỗi mã lỗi ghi số lần bắt đúng, bỏ sót, báo nhầm; ghi tên máy và FPS đo được. Chưa đo thì ghi `[CHƯA CÓ SỐ LIỆU]`.
4. **Chỉ số cơ thể + TDEE (Should):** thêm bảng mới (tên dự kiến `CHI_SO_CO_THE`: mã, mã hội viên, ngày đo, cân nặng, chiều cao, vòng eo, vòng ngực, vòng đùi...) và migration. TDEE tính bằng công thức Mifflin-St Jeor nhân hệ số vận động; trích nguồn công thức. Ghi rõ đây là ước tính tham khảo, không phải tư vấn dinh dưỡng. Cập nhật ERD, 3NF, RBTV.
5. **Ghi nhận buổi tập (đã chốt 29/11/2026: CÓ lưu mức tạ):** thay cho dòng "KHÔNG lưu kg" ở `WEEK7_SPEC_3.md` mục 4.2. Thêm bảng `CHI_TIET_BUOI_TAP` bằng migration: `MaChiTietBuoiTap` (PK), `MaBuoiTap` (FK → `BUOI_TAP`), `MaBaiTap` (FK → `BAI_TAP`), `HiepSo` (> 0), `SoLan` (≥ 0), `KhoiLuongKg` (decimal, ≥ 0, null với bài không dùng tạ). UNIQUE (`MaBuoiTap`, `MaBaiTap`, `HiepSo`). Chỉ hội viên sở hữu buổi tập được ghi (lấy mã hội viên từ token, buổi của người khác trả 404). Màn Tiến độ hiển thị mức tạ theo thời gian cho từng bài. Báo cáo phải cập nhật ERD, 3NF, RBTV và giải thích lý do tách bảng (một buổi có nhiều bài, mỗi bài có nhiều hiệp; để trong `BUOI_TAP` sẽ lặp nhóm, vi phạm 1NF).
6. **Push-up, Bicep curl (Could):** chỉ làm sau khi Squat đã có bảng đánh giá.

### 8.3. Việc phải làm cho báo cáo (không phải code)
- Khảo sát (mục 9).
- Context diagram, BPMN, Flowchart, DFD mức 0 và 1: chưa thấy trong báo cáo tuần 1–6.
- User Story có acceptance criteria và MoSCoW: chưa có.
- Sequence diagram (≥ 2): chưa có. Activity đã có 2 (Hình 3.8 và 3.9, tuần 4).
- Cập nhật use case tổng quát từ 4 vai trò về 3 vai trò, bỏ use case check-in khuôn mặt (chuyển sang Won't) và cập nhật use case kế hoạch tập.
- Bảng test case cuối (8–12 test case có ý nghĩa) với kết quả chạy thật.
- README tiếng Anh theo 11 mục trong `KeHoach3TuanCuoi.pdf`, video demo 3–5 phút, bản mô tả dự án cho CV.

---

## 9. Khảo sát (chưa làm, tuần 8)

Đã chốt: Google Form cho người tập, cộng phỏng vấn 1–2 nhân viên hoặc chủ phòng gym. Kết quả là số liệu thật, dùng cho Ch1 (top 5 insight) và phụ lục 4. Chưa có kết quả thì báo cáo ghi `[CHƯA CÓ SỐ LIỆU]`.

### 9.1. Câu hỏi gợi ý cho Google Form (người tập)
1. Bạn tập gym bao lâu rồi? (dưới 3 tháng / 3–12 tháng / trên 1 năm)
2. Bạn có thuê huấn luyện viên cá nhân không? Nếu không, vì sao?
3. Bạn chọn bài tập và lịch tập bằng cách nào? (tự tìm trên mạng / hỏi bạn bè / PT / ứng dụng)
4. Bạn từng không chắc mình tập đúng kỹ thuật chưa? Với những bài nào?
5. Bạn có ghi lại buổi tập hay chỉ số cơ thể không? Bằng cách nào?
6. Phòng gym của bạn kiểm tra hạn gói và check-in bằng cách nào?
7. Bạn từng gặp sự cố khi gia hạn hoặc thanh toán gói chưa? Cụ thể là gì?
8. Bạn có sẵn lòng cho app dùng camera để kiểm tra tư thế không, nếu không lưu hình ảnh?
9. Bạn muốn app hội viên có chức năng nào nhất? (xếp hạng)

### 9.2. Câu hỏi phỏng vấn nhân viên hoặc chủ phòng gym
1. Hiện phòng lưu hội viên, gói tập, thanh toán bằng công cụ gì?
2. Mỗi lần đăng ký hoặc gia hạn mất bao lâu? Gồm những bước nào?
3. Kiểm tra hội viên còn hạn khi vào cửa bằng cách nào? Từng có trường hợp người hết hạn vẫn vào tập chưa?
4. Đối soát tiền mặt và chuyển khoản cuối ngày thế nào? Từng bị lệch chưa?
5. Quản lý hàng bán (nước, whey) và tồn kho ra sao?
6. Theo dõi máy hỏng và lịch bảo trì thế nào?
7. Báo cáo nào chủ phòng cần xem hằng tuần hoặc hằng tháng?
8. Phòng có chính sách bảo lưu, khuyến mãi, vé ngày không? Quy định cụ thể?

Câu 8 dùng để xác minh các quy tắc đang có trong code (bảo lưu 7 hoặc 30 ngày, khuyến mãi lấy mức cao nhất, vé ngày 30.000đ). Hiện các quy tắc này là **giả định** và phải ghi rõ trong báo cáo cho đến khi có nguồn xác minh.

---

## 10. Quy tắc nghiệp vụ chính (để viết BR và RBTV)

Bản đầy đủ: `PROJECT_KNOWLEDGE_BASE.md` mục 5. Các quy tắc dưới đây đã có trong code.
- Ngày kết thúc gói = ngày bắt đầu + n tháng − 1 ngày. Nếu tháng đích không có ngày tương ứng thì lấy ngày cuối tháng (`RegistrationTerms`).
- Gia hạn: chỉ gia hạn từ đăng ký đã thanh toán. Gói cũ còn hạn thì gói mới bắt đầu sau ngày kết thúc cũ; hết hạn thì bắt đầu hôm nay. Có giao dịch đang chờ thanh toán thì không gia hạn được.
- Thanh toán gắn với đúng một nguồn: đăng ký hoặc phiếu kho (`CK_THANH_TOAN_Nguon`). Doanh thu chỉ tính giao dịch `ThanhCong`.
- Check-in khi: hội viên hoạt động, gói `HieuLuc`, đã thanh toán, ngày nằm trong thời hạn, không trong thời gian bảo lưu.
- Tồn kho = tổng nhập đã xác nhận − tổng xuất/bán đã xác nhận. Không xuất âm (transaction Serializable + `sp_getapplock`).
- Hội viên chỉ xem dữ liệu của mình: mã hội viên lấy từ token, dữ liệu của người khác trả 404.
- Mỗi hội viên có tối đa một hồ sơ tập luyện; số ngày/tuần từ 1 đến 7, số phút/buổi > 0.
- `KetQuaPhanTichAI.DoTinCay` nằm trong [0, 1]; `SoLanDemDuoc` ≥ 0.

---

## 11. Kịch bản bảo vệ 10 phút (theo `KeHoach3TuanCuoi.pdf`)

| Thời lượng | Nội dung | Gợi ý cho Fit_Gym |
|---|---|---|
| 1 phút | Vấn đề thực tế, mục tiêu | Số liệu khảo sát tuần 8 |
| 1 phút | Khảo sát, yêu cầu, phạm vi | Bảng MoSCoW mục 5.4 |
| 1,5 phút | Quy trình nghiệp vụ, dữ liệu, kiến trúc | BPMN đăng ký/gia hạn; 3–4 bảng lõi `HOI_VIEN`, `GOI_TAP`, `DANG_KY_GOI_TAP`, `THANH_TOAN`; sơ đồ kiến trúc |
| 4 phút | Demo | Luồng end-to-end: hội viên gia hạn trên app → QR chờ → nhân viên xác nhận trên web → gói hiệu lực → check-in bằng QR app → doanh thu cập nhật ở `/Reports`; sau đó demo AI Squat |
| 1 phút | Giải pháp kỹ thuật, kiểm thử | Chống gửi trùng, chặn xuất âm, tỉ lệ pass |
| 1 phút | Kết quả, hạn chế | Bảng đánh giá AI thật |
| 0,5 phút | Kết luận, hướng phát triển | Nhận diện khuôn mặt, cổng thanh toán, nhiều chi nhánh |

Không đọc slide, không giải thích lại lý thuyết ERD/UML/BPMN. Mỗi nội dung trả lời được: tại sao, như thế nào, hệ quả là gì.

---

## 12. Mục còn để mở

| Mục | Trạng thái |
|---|---|
| Góp ý của GVHD ở các mốc duyệt | Chưa ghi nhận |
| Lưu mức tạ trong buổi tập (mục 8.2.5) | Đã chốt: có lưu, bảng `CHI_TIET_BUOI_TAP` |
| Có ghi bản đồng ý dùng camera lên máy chủ không (`AI_FORM_CHECK.md` mục 3) | Cần chốt |
| Kết quả khảo sát | Chưa có |
| Số liệu đánh giá AI, FPS thiết bị thật | Chưa có |
| Kết quả chạy toàn bộ test ở commit hiện tại | Đã chạy 29/11/2026, xem mục 7; còn 3 project chưa chạy được do môi trường |
