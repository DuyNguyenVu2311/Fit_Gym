# Yêu cầu thực hiện tuần 7 – Fit_Gym (23/11/2026 – 29/11/2026)

Đề bài cho Codex. Đọc `AGENTS.md` trước. Căn cứ: phiếu theo dõi tiến độ tuần 7 và mã nguồn hiện có (Api, Application, Infrastructure, Web, Flutter).

## 0. Nội dung tuần 7 theo phiếu tiến độ (không thêm, không bớt)
1. Hoàn thiện thống kê doanh thu và báo cáo quản lý.
2. Phát triển ứng dụng Flutter hỗ trợ hội viên: xem gói tập, thiết lập mục tiêu, theo dõi lịch tập.
3. Thử nghiệm chức năng đề xuất kế hoạch tập luyện và phân tích động tác bằng AI.

Giao diện app hội viên đã thiết kế sẵn (16 màn, iOS): xem `docs/IOS_DESIGN.md`. Làm theo thứ tự ưu tiên ở mục 7.

## 1. Hiện trạng (đã có, KHÔNG viết lại)
- **API hội viên** (`/api/member/...`, bearer token): `me`, `subscriptions`, `subscriptions/current`, `packages`, `renewals/quote`, `POST renewals`, `payments`, `payments/{id}/qr` (PNG), `check-ins`. Đăng nhập: `POST /api/auth/login`. Công khai: `/api/organization`, `/api/organization/logo`.
- **Web quản lý**: hội viên, tài khoản hội viên, gói tập, đăng ký/gia hạn, thanh toán, lịch sử check-in, kho (hàng hóa, phiếu), thiết bị (bảo trì), hồ sơ mục tiêu (`/Training/Profiles`, `EditProfile`), danh mục bài tập (`/Training/Exercises`), báo cáo vận hành (`/Reports`, chỉ Quản lý), tài khoản & nhân viên, thông tin đơn vị.
- **Báo cáo hiện có** (`ReportsController.Index`): chọn từ ngày – đến ngày; số giao dịch đã thanh toán, doanh thu (chỉ `ThanhCong`), số yêu cầu QR chờ, số lượt check-in thành công, doanh thu theo gói. Logic đang nằm trong controller.
- **Dịch vụ luyện tập**: `ITrainingFoundationService` (hồ sơ tập luyện, bài tập). Chưa có dịch vụ cho kế hoạch, buổi tập, phân tích AI.
- **Flutter**: `login_page`, `member_home_page`, `member_models`, `core/network/api_client.dart`, `core/theme/app_theme.dart`; màn gia hạn nằm trong tính năng member.
- **Chưa có**: API hội viên cho bài tập/hồ sơ/kế hoạch/buổi tập/AI/đổi mật khẩu; màn Web cho kế hoạch.

## 2. Ràng buộc chung
- Giữ phong cách code hiện có (xem `AGENTS.md`). Không đổi hợp đồng API đang chạy.
- Mã hội viên lấy từ token. Dữ liệu người khác → 404.
- Mỗi chức năng có test; chạy `dotnet build`, `dotnet test`, `flutter analyze`, `flutter test` và báo kết quả thật.
- Không thêm check-in khuôn mặt vào app. Không bịa số liệu kiểm thử AI.

## 3. Việc 1 – Thống kê doanh thu và báo cáo quản lý (Web, chỉ Quản lý)
Mở rộng `/Reports`, giữ các chỉ số cũ. Đưa truy vấn ra service (Application + Infrastructure) để kiểm thử được.
- **3.1 Doanh thu theo thời gian:** bảng và biểu đồ cột doanh thu theo ngày; chọn gộp theo ngày/tháng. Chỉ `ThanhCong`; ngày theo giờ Việt Nam (UTC+7).
- **3.2 Theo phương thức:** TienMat và QR (số giao dịch, tổng tiền).
- **3.3 Đăng ký:** số đăng ký mới và số gia hạn trong kỳ (phân biệt bằng `MaDangKyGoc`); số đăng ký sắp hết hạn trong 7 ngày tới và đã hết hạn (tính bằng `RegistrationValidity`).
- **3.4 Check-in:** số lượt vào theo ngày; tách theo `PhuongThuc`; số lượt thất bại.
- **3.5 Kho và thiết bị:** số mặt hàng dưới ngưỡng tồn (ngưỡng cấu hình, mặc định 5), số thiết bị đang bảo trì/ngừng sử dụng, tổng chi phí bảo trì trong kỳ.
- **3.6 Xuất CSV** (UTF-8 có BOM) cho bảng doanh thu và danh sách giao dịch trong kỳ.
- Kiểm tra: từ ngày ≤ đến ngày; tối đa 366 ngày; lỗi tiếng Việt.
- **Nghiệm thu:** tổng doanh thu theo ngày = tổng cả kỳ; QR chờ không vào doanh thu; Nhân viên vào `/Reports` bị từ chối.

## 4. Việc 2 – Flutter hỗ trợ hội viên (giao diện iOS)

### 4.1 API mới trong FitGym.Api (nhóm hội viên có sẵn, dùng lại `ResolveMemberAsync`)
| Phương thức | Đường dẫn | Chức năng | Dữ liệu |
|---|---|---|---|
| GET | `/api/member/training-profile` | Xem mục tiêu (chưa có → 204 hoặc object rỗng, thống nhất một kiểu) | `HoSoTapLuyen` |
| PUT | `/api/member/training-profile` | Lưu mục tiêu: mục tiêu, trình độ, số ngày/tuần (1–7), số phút/buổi (>0), điều kiện tập. Dùng lại `UpsertProfileAsync` với mã hội viên lấy từ token | `HoSoTapLuyen` |
| GET | `/api/member/exercises?search=` | Danh sách bài tập (tên, nhóm cơ, hỗ trợ AI) | `BaiTap` |
| GET | `/api/member/exercises/{id}` | Chi tiết bài tập (mô tả, link video) | `BaiTap` |
| GET | `/api/member/training-plans/current` | Kế hoạch đang áp dụng, chi tiết theo thứ trong tuần (bài, số hiệp, số lần, nghỉ giây). Chỉ kế hoạch đã duyệt | `KeHoachTapLuyen`, `ChiTietKeHoach` |
| GET | `/api/member/training-sessions?from=&to=` | Lịch buổi tập trong khoảng ngày (≤ 62 ngày) | `BuoiTap` |
| POST | `/api/member/training-sessions/{id}/complete` | Đánh dấu hoàn thành, idempotent (gọi lại không lỗi) | `BuoiTap` |
| GET | `/api/member/training-sessions/{id}/analyses` | Kết quả phân tích AI của buổi (chỉ xem) | `KetQuaPhanTichAI` |
| POST | `/api/auth/change-password` | Đổi mật khẩu: mật khẩu hiện tại + mới + nhập lại; theo chính sách Identity (có ký tự đặc biệt); sau khi đổi vô hiệu token cũ | Identity |
| GET | `/api/member/notifications` | Thông báo TÍNH TỪ dữ liệu có sẵn, không thêm bảng (xem 4.3) | tính toán |
- DTO riêng cho từng API, tên theo mẫu `MemberXxxDto`. Lỗi: 400 `{ message }` tiếng Việt, 401, 404.
- Thống kê tiến độ (màn "Tiến độ") tính từ `BuoiTap`: số buổi hoàn thành theo tuần/tháng, số buổi mục tiêu = `SoNgayTuan`. Có thể thêm `GET /api/member/progress?period=week|month`.

### 4.2 Màn hình Flutter ↔ API (chi tiết giao diện ở `IOS_DESIGN.md`)
| Màn | API dùng |
|---|---|
| Đăng nhập | `POST /api/auth/login` |
| Trang chủ | `subscriptions/current`, `training-sessions` (hôm nay) |
| Lịch tập | `training-sessions`, `training-plans/current` |
| Bài tập, Chi tiết bài tập | `exercises`, `exercises/{id}` |
| Buổi tập | `training-sessions/{id}/complete` (ghi nhận hoàn thành; đếm hiệp chỉ ở phía app, KHÔNG lưu kg) |
| Tiến độ | `progress` hoặc tính từ `training-sessions` |
| Tài khoản | `me` |
| Mục tiêu | `training-profile` (GET/PUT) |
| Gói tập và gia hạn | `subscriptions/current`, `packages`, `renewals/quote`, `POST renewals` |
| Thanh toán QR | `payments/{id}/qr` (ảnh PNG), `payments` (trạng thái) |
| Lịch sử | `payments`, `check-ins` |
| Phân tích động tác, Kết quả | xem Việc 3; `training-sessions/{id}/analyses` |
| Thông báo | `notifications` |
| Đổi mật khẩu | `POST /api/auth/change-password` |
- Phong cách: tối, nền #141415, nhấn cam #ff6a2b; thanh 5 tab dưới (Trang chủ, Lịch tập, Bài tập, Tiến độ, Tài khoản). Xem token ở `IOS_DESIGN.md`.
- Trạng thái đang tải, lỗi mạng, hết phiên (401 → về đăng nhập), danh sách rỗng. Không lưu mật khẩu; token lưu kho an toàn.
- Hội viên KHÔNG tự sửa kế hoạch và KHÔNG có màn "yêu cầu điều chỉnh" (đã bỏ khỏi phạm vi).

### 4.3 Thông báo tính từ dữ liệu có sẵn
Không tạo bảng. Mỗi lần gọi, máy chủ sinh danh sách từ:
- Gói sắp hết hạn (còn ≤ 7 ngày hoặc đã hết hạn): từ `RegistrationValidity` + `NgayKetThuc`.
- Thanh toán đang chờ xác nhận / đã xác nhận (30 ngày gần nhất): từ `ThanhToan`.
- Kế hoạch tập vừa được duyệt: từ `KeHoachTapLuyen.TrangThai` đổi sang áp dụng.
Trạng thái "đã đọc" chỉ lưu ở phía app (đơn giản) hoặc bỏ qua trong tuần này.

- **Nghiệm thu:** chạy trên iOS Simulator/thiết bị (nếu không có Mac thì Android emulator hoặc Flutter Web, ghi rõ trong báo cáo); đăng nhập tài khoản hội viên, xem gói, lưu mục tiêu (kiểm tra lại ở web `/Training/Profiles`), thấy lịch tập, xem bài tập, đổi mật khẩu.

## 5. Việc 3 – Đề xuất kế hoạch và phân tích động tác bằng AI (thử nghiệm)

### 5.1 Đề xuất kế hoạch tập luyện (làm trước, bắt buộc)
- `IPlanSuggestionService` (Application) + cài đặt (Infrastructure). Đầu vào: `HoSoTapLuyen` + thư viện `BaiTap`. Mặc định dùng LUẬT xác định (rule-based) để cho kết quả lặp lại được: chia nhóm cơ theo `SoNgayTuan`, số bài theo `SoPhutBuoi`, số hiệp/lần/nghỉ theo `TrinhDo` và mục tiêu.
- Lưu `KeHoachTapLuyen` (trạng thái "Đề xuất") + `ChiTietKeHoach`. Nhân viên (web) xem, chỉnh, duyệt → "Đang áp dụng". Hội viên chỉ thấy kế hoạch đã duyệt. Cần migration nếu thiếu bảng hoặc cột.
- Sinh các `BuoiTap` theo lịch từ ngày bắt đầu đến ngày kết thúc kế hoạch.
- Nếu `DieuKienTap` có nội dung: hiển thị cảnh báo cho nhân viên khi duyệt; không tự loại bài.
- Web: nút "Đề xuất kế hoạch" ở trang hồ sơ mục tiêu của hội viên; trang xem/duyệt/chỉnh kế hoạch (Quản lý và Nhân viên).
- **Nghiệm thu:** hồ sơ 3 ngày/tuần, 60 phút → đúng 3 ngày/tuần và tổng thời lượng ≤ 60 phút/buổi; cùng đầu vào cho cùng kết quả; hội viên chỉ thấy kế hoạch đã duyệt.

### 5.2 Phân tích động tác (thử nghiệm, phạm vi hẹp)
- Công nghệ theo đề cương: **MediaPipe Pose Landmarker**. Chọn 1–2 bài có `HoTroAI = true` (gợi ý: squat, hít đất).
- Phương án tích hợp (chọn một, ưu tiên cái chạy được và có bằng chứng): (a) dịch vụ Python/MediaPipe phía máy chủ nhận video ngắn, trả số lần đếm, độ tin cậy, nhận xét; (b) chạy ngoại tuyến rồi nhập kết quả. Chạy ngay trên điện thoại chỉ làm nếu gói Flutter ổn định; phải tra phiên bản/tương thích trước khi chọn.
- Lưu vào `KetQuaPhanTichAI`: `SoLanDemDuoc`, `NhanXet`, `DoTinCay`, `PhienBanMoHinh`, `NgayPhanTich`, gắn `BuoiTap` và `BaiTap`. KHÔNG lưu dữ liệu từng lần hay góc khớp (chưa có cột).
- Hiển thị: web (nhân viên) và app (hội viên) chỉ xem kết quả; ghi rõ "Kết quả thử nghiệm, chỉ để tham khảo".
- Đánh giá: 10–20 video mẫu mỗi bài, so số lần đếm tay với số lần AI đếm, tính tỉ lệ đúng, ghi các trường hợp sai (góc quay, ánh sáng). Số liệu thật, không bịa.
- Quyền riêng tư: video chỉ xử lý khi người dùng chủ động; xóa sau phân tích hoặc theo thời hạn cấu hình; camera chỉ bật khi bấm bắt đầu.
- **Nghiệm thu:** chạy trên bộ video mẫu và có bảng đúng/sai thực tế.

## 6. Kiểm thử cần có
- Báo cáo: doanh thu theo ngày; ranh giới ngày UTC+7; loại trừ QR chờ; Nhân viên bị từ chối.
- API mới: không token → 401; chỉ thấy dữ liệu của mình; giá trị hồ sơ không hợp lệ → 400; hoàn thành buổi tập gọi hai lần không lỗi; đổi mật khẩu sai mật khẩu cũ → 400, mật khẩu yếu → 400, token cũ hết hiệu lực.
- Kế hoạch: đúng số ngày/thời lượng, lặp lại được, hội viên không thấy kế hoạch chưa duyệt.
- Thêm script `.ps1` contract theo mẫu `mobile-api-contract.ps1`.

## 7. Thứ tự làm đề xuất
1. API đổi mật khẩu, `training-profile`, `exercises` (đã có dữ liệu sẵn).
2. Flutter: đăng nhập, trang chủ, gói tập/gia hạn/QR, lịch sử, mục tiêu, bài tập, đổi mật khẩu (ghép với API có sẵn và mới).
3. Báo cáo quản lý (Việc 1).
4. Kế hoạch: dịch vụ đề xuất, màn duyệt ở web, API kế hoạch/buổi tập, màn Lịch tập, Buổi tập, Tiến độ, Thông báo.
5. Phân tích AI thử nghiệm và bảng đánh giá.

## 8. Minh chứng cần cho báo cáo tuần 7
Ảnh chụp: báo cáo mở rộng; app chạy (gói tập, mục tiêu, lịch tập); web duyệt kế hoạch; kết quả thử nghiệm AI; kết quả `dotnet test` và `flutter test`. Mọi con số phải lấy từ lần chạy thật.

## 9. Cập nhật: phân tích động tác
Mục 5.2 được thay bằng `docs/AI_FORM_CHECK.md` (xử lý trên điện thoại, clip vẽ lại từ tọa độ khớp, luật sinh cơ học, đánh giá bằng video mẫu). Khi hai file khác nhau, theo `AI_FORM_CHECK.md`.
