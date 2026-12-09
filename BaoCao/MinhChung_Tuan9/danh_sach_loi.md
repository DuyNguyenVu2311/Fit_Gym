# Danh sách lỗi tuần 9 (bước 3.4)

Cập nhật 09/12/2026. Trạng thái: **đã sửa** (có lệnh kiểm chứng), **chờ quyết** (xem `CAU_HOI_CHO_BAN.md`), **chưa sửa**.

| # | Nơi phát hiện | Lỗi | Trạng thái | Kiểm chứng |
|---|---|---|---|---|
| L01 | `tests/FitGym.TrainingFunctionalTests/Program.cs:314` | Biến `full` khai báo hai lần (dòng 96 và 314), project không biên dịch được (lỗi CS0128) từ commit `bcc9168` | Đã sửa: đổi biến dòng 314 thành `complete` | `dotnet run --project tests/FitGym.TrainingFunctionalTests`: PASS |
| L02 | `tests/FitGym.EquipmentFunctionalTests/Program.cs:10` | Lấy nhân viên test bằng `SingleAsync`, nhưng `account-authorization-smoke` chạy hai lần đã tạo 2 bản ghi trên `FitGymTest` (mã 3 và 7), nên test báo "Sequence contains more than one element" | Đã sửa: lấy bản mới nhất (cùng cách đã sửa FunctionalTests ngày 04/12) | PASS trên `FitGymTest` |
| L03 | CSDL `FitGymTest` | Chỉ có 12/16 migration (thiếu từ `AddExerciseGuide`) | Đã cập nhật bằng `dotnet ef database update` | `__EFMigrationsHistory` có 16 dòng |
| L04 | `BAO_LUU.MaNguoiDuyet` | Không có khóa ngoại tới `NHAN_VIEN` | Đã sửa: migration `Week9Constraints` thêm `FK_BAO_LUU_NHAN_VIEN_MaNguoiDuyet` | `04_rang_buoc_va_chuan_hoa.md` mục 4 |
| L05 | `CK_GOI_TAP_ThoiHan` | `ThoiHanThang = 0` và `ThoiHanNgay` NULL vẫn qua CHECK (kết quả UNKNOWN) | Đã sửa: CHECK mới `[ThoiHanThang] > 0 OR ISNULL([ThoiHanNgay], 0) > 0` (migration `Week9Constraints`) | `03_kiem_thu_rang_buoc.txt` CK18b |
| L06 | `CHI_TIET_PHIEU_KHO`, `CHI_TIET_KE_HOACH` | Thiếu UNIQUE (MaPhieu, MaHangHoa) và (MaKeHoach, ThuTrongTuan, ThuTu) | Đã sửa: hai UNIQUE index trong migration `Week9Constraints`; `PlanSuggestionService.EditAsync` đưa các dòng giữ lại về `ThuTu` âm tạm rồi ghi thứ tự mới trong một giao dịch, để đổi chỗ hai bài không vi phạm UNIQUE (test đổi chỗ thêm vào `TrainingFunctionalTests`) | `04_rang_buoc_va_chuan_hoa.md` mục 4 |
| L07 | `THANH_TOAN.SoTien` | CSDL cho ≥ 0, thiết kế ghi > 0 | Chờ quyết | CK30b |
| L08 | `RegistrationService.cs:115-139` | Đăng ký tại quầy không chặn trùng thời gian (dữ liệu mẫu: hội viên 93) | Chờ quyết | `04_rang_buoc_va_chuan_hoa.md` mục 4 |
| L09 | `WarehouseService.cs:322` | `sp_getapplock 'FitGym.Stock'` khóa cả kho, hai quầy bán hai món khác nhau vẫn chờ nhau | Ghi nhận, không sửa (một cơ sở) | `07_giao_dich_dong_thoi.md` mục 4 |
| L10 | `tests/FitGym.EquipmentFunctionalTests`, `FunctionalTests` | Phụ thuộc dữ liệu do script smoke `.ps1` tạo trước; không chạy được trên CSDL mới hoặc bản sao `FitGymDev` | Ghi nhận; chạy trên `FitGymTest` | Lượt chạy mục dưới |
| L11 | `AccountAdministrationService.cs:89-95` | Tạo tài khoản nhân viên với "Mật khẩu tạm thời" (`AccountViewModels.cs:30`) nhưng không bật `PhaiDoiMatKhau`; nhân viên đăng nhập lần đầu không bị buộc đổi, quản lý biết mật khẩu lâu dài. Chỉ luồng đặt lại mật khẩu (dòng 185) bật cờ | Đã sửa: `CreateAsync` gán `PhaiDoiMatKhau = true`; `WebWorkflowTests` kiểm tra nhân viên mới mở `/CheckIns` bị chuyển tới `/Account/ChangePassword` (đỏ trước khi sửa, PASS sau khi sửa) | Ảnh 03, 04; `AspNetUsers.PhaiDoiMatKhau = 0` cho `qa9_nhanvien` |
| L12 | `mobile/fit_gym_mobile/lib/features/home/home_tab.dart:382` | App tính ngày còn lại thiếu +1: cùng đăng ký 09/12/2026 – 08/01/2027, web ghi "Còn 31 ngày" (`CheckInsController.cs:102`, tính cả ngày hết hạn như `RegistrationValidity`), app ghi 30. Ngày cuối gói app sẽ hiện 0 dù còn vào tập được | Đã sửa: cộng 1 ở `home_tab.dart:382` và `subscriptions_page.dart:147`; ngưỡng "Sắp hết hạn" giữ `left <= 7` như `ExpiringDays` của web. Test `home_tab_test.dart` (hết hạn sau 80 ngày phải hiện 81) đỏ trước khi sửa | Ảnh 09 và 21 |
| L13 | App Flutter, bề rộng 360 px | Nút "Bỏ qua" ở bộ câu hỏi xuống hai dòng; nhãn "Ngày hết hạn" ở thẻ gói bị cắt thành "Ngày hết h..." | Đã sửa: nhãn `_cardStat` và chữ "Bỏ qua" co lại bằng `FittedBox(scaleDown)`, nút "Bỏ qua" giảm padding ngang còn 4 px. Hai test kiểm tra chữ nằm trọn một dòng (đỏ trước khi sửa) | Ảnh 19 và 21 |

## Lượt chạy toàn bộ 09/12/2026 (nhánh `week9-qa`)

- `flutter analyze`: không lỗi. `flutter test`: 140/140.
- Test chấm điểm AI `tools/ai_eval`: 12/12.
- 10 project test .NET đều PASS, nhưng chạy trên 3 CSDL khác nhau:
  - FaceTests, OrganizationTests, RegistrationRulesTests, ReportsFunctionalTests, WarehouseFunctionalTests: chạy trên `FitGymScriptCheck` (schema dựng từ script, chỉ có danh mục).
  - ApiFunctionalTests, TrainingFunctionalTests, WebWorkflowTests: chạy trên `FitGymTestRun` (phục hồi từ bản sao lưu `FitGymDev` đầu tuần 9).
  - EquipmentFunctionalTests, FunctionalTests: chạy trên `FitGymTest`.
- Không chạy lần này: các script `.ps1` (contract, smoke), các test `.cjs`, luồng Playwright đầu-cuối (bước 3.1), app trên máy ảo Android (bước 3.3).

## Lượt chạy sau giai đoạn 4, 09/12/2026

- `flutter analyze`: không lỗi. `flutter test`: 141/141 (thêm 1 test nhãn thẻ gói ở 360 px; test bộ câu hỏi thêm kiểm tra "Bỏ qua"; `account_screens_test.dart` sửa kỳ vọng "Còn 28 ngày" thành "Còn 29 ngày" theo cách đếm mới).
- `tools/ai_eval`: 12/12.
- 10 project test .NET đều PASS:
  - ApiFunctionalTests, FaceTests, RegistrationRulesTests, ReportsFunctionalTests, TrainingFunctionalTests, WarehouseFunctionalTests, WebWorkflowTests: `FitGymTestRun`.
  - EquipmentFunctionalTests, FunctionalTests: `FitGymTest` (biến `FITGYM_TEST_CONNECTION`).
  - OrganizationTests: `FitGymScriptCheck` qua `FITGYM_TEST_CONNECTION`, tự rollback.
- Chưa chạy: các script `.ps1`, gồm `registration-payment-runtime-smoke.ps1` đã thêm bước đổi mật khẩu lần đầu.

## Rà phân quyền web/API (bước 3.2, đọc mã)

- Mọi controller trong `src/FitGym.Web` có `[Authorize]`. Chỉ mở cho khách: `Login` (GET, POST), `AccessDenied`, `ForgotPassword` trong `AccountController`, logo (`OrganizationController.Logo`).
- Chỉ Quản lý: Accounts, AuditLog, Organization, Packages, Promotions, Reports, Training, Goods, WarehouseDocuments; các thao tác sửa ở Equipment, Freezes (duyệt), MemberAccounts (tạo tài khoản), `SalesController.Cancel` (dòng 126, hủy đơn khách có thể đã chuyển tiền).
- Cả hai vai trò: Home, CheckIns, Members, Registrations, Sales, Shifts, xem Equipment/Freezes.
- API: `/api/auth/login`, `/api/auth/refresh`, `/api/organization`, `/api/organization/logo` cho khách; còn lại cần token. `/api/gate/*` dùng khóa `X-FitGym-Gate-Key` so sánh băm SHA-256 thời gian hằng, khóa cấu hình thiếu hoặc ngắn hơn 32 ký tự trả 503.
- Kiểm bằng chạy thật mới có: Nhân viên vào `/Reports` bị chặn (`WebWorkflowTests` dòng 99–100). Các trang chỉ-Quản-lý khác chưa có test chạy với tài khoản Nhân viên: `[CHƯA CÓ SỐ LIỆU]`.

## Chạy đầu-cuối bằng Playwright (bước 3.1, 3.2, 3.3), 09/12/2026

Môi trường: web `http://127.0.0.1:5057` và API `http://127.0.0.1:5202` chạy trên `FitGymTestRun` (bản sao dữ liệu mẫu); app hội viên là bản Flutter web build với `FITGYM_API_URL=http://127.0.0.1:5202`, khung 360 × 732 (`playwright-cli open --mobile`). Công cụ: `playwright-cli` 0.1.25. Ảnh ở `anh_giai_doan3/`, dữ liệu trong ảnh là dữ liệu mẫu.

| Bước | Vai | Kết quả | Ảnh |
|---|---|---|---|
| Đăng nhập quản lý, tạo tài khoản nhân viên `qa9_nhanvien` | Quản lý | Tạo được | 01–03 |
| Nhân viên đăng nhập bằng mật khẩu tạm | Nhân viên | Vào thẳng trang Check-in, không bị buộc đổi mật khẩu (L11) | 04 |
| Đăng ký khách mới "QA9 Hội viên Một", Gói 1 tháng, chuyển khoản QR | Nhân viên | DK-002283 "Chờ thanh toán", có mã QR 300.000 VND | 05–06 |
| Xác nhận đã nhận tiền | Nhân viên | "Đã thanh toán", 09/12/2026 – 08/01/2027, còn 31 ngày | 07 |
| Cấp tài khoản app `qa9_hoivien1` | Nhân viên | Tạo được | 08 |
| Lấy mã vào cửa qua API (`/api/member/check-in-code`), nhân viên nhập ở Check-in | Hội viên → Nhân viên | "Đã check-in QA9 Hội viên Một lúc 17:40 · Gói 1 tháng · Còn 31 ngày"; nhật ký ghi cách vào "Mã QR" | 09 |
| Gói 1 tháng không có mục bảo lưu | Nhân viên | Đúng quy tắc `IFreezeService.MaxDays` (gói dưới 3 tháng: 0 ngày) | 10 |
| Khách "QA9 Hội viên Hai", Gói 3 tháng tiền mặt, yêu cầu bảo lưu 5 ngày | Nhân viên | "Đã gửi yêu cầu bảo lưu, chờ quản lý duyệt." Giá 765.000 VND (khuyến mãi mẫu 10%) | 11 |
| Duyệt bảo lưu | Quản lý | "Đã duyệt bảo lưu, ngày hết hạn đã được lùi."; CSDL: `DaDuyet`, `MaNguoiDuyet` 626, ngày hết hạn 13/03/2027 | 12 |
| Tìm hội viên đang bảo lưu ở Check-in | Nhân viên | Hiện "Gói đang bảo lưu đến 13/12/2026", không có nút check-in | 13 |
| Báo cáo ngày 09/12 | Quản lý | Doanh thu gói 1.065.000 VND, 2 giao dịch, 1 lượt vào; khớp truy vấn SQL trực tiếp | 14 |
| Nhân viên mở 12 trang chỉ-Quản-lý (Accounts, AuditLog, Organization, Packages, Promotions, Reports, Training/Exercises, Goods, WarehouseDocuments, Packages/Create, Equipment/Create, Accounts/ResetPassword, MemberAccounts/ResetPassword) | Nhân viên | Cả 12 chuyển tới `/Account/AccessDenied`; menu nhân viên chỉ có Check-in, Chốt ca, Đăng ký, Hội viên, Bán hàng, Thiết bị | 15 |
| App: đăng nhập, từ chối khuôn mặt, bộ câu hỏi 12 bước | Hội viên | Qua được, ước tính 2.342 kcal/ngày | 16–20 |
| App: trang chủ, mã vào cửa | Hội viên | Gói 1 tháng đang hiệu lực, 1 lượt vào, mã QR đổi sau 56 giây; ngày còn lại 30 (L12) | 21–22 |

Ghi chú: `/Training` trả 404 vì controller không có action Index (không phải lỗi quyền). Ô ngày trên web hiện "12/09/2026" vì trình duyệt test dùng locale en-US; đó là ô ngày gốc của trình duyệt.
Chưa làm: app trên máy ảo Android `FitGymCameraApi35` (bước 3.3 phần Android), check-in bằng khuôn mặt, hội viên đang bảo lưu xin mã trong app (đã có kiểm trong `ApiFunctionalTests`).

## Kiểm tra giao diện sau giai đoạn 4, 09/12/2026

Web `FitGym.Web` và API trên `FitGymTestRun` (dữ liệu mẫu), app Flutter build web, khung 360 × 732. Ảnh ở `anh_giai_doan4/`.

| Kiểm tra | Kết quả | Ảnh |
| --- | --- | --- |
| Quản lý tạo nhân viên `qa9_nhanvien2` với mật khẩu tạm | Tạo được; `AspNetUsers.PhaiDoiMatKhau = 1` | 01 |
| Nhân viên mới đăng nhập rồi mở `/CheckIns` | Bị chuyển tới `/Account/ChangePassword` | 02 |
| Đổi mật khẩu xong mở `/CheckIns` | Vào được; `PhaiDoiMatKhau = 0` | 03 |
| App trang chủ, hội viên `qa9_hoivien1`, đăng ký 09/12/2026 – 08/01/2027 | "31 Ngày còn lại", khớp web; nhãn "Ngày hết hạn" hiện đủ | 04 |
| App, tài khoản mới cấp cho hội viên 1606 (`qa9_hoivien2`), khảo sát bước 9/12 | "Bỏ qua" nằm trên một dòng | 05 |
| Câu giới thiệu màn đổi mật khẩu | "Mật khẩu hiện tại do quản lý cấp. Hãy chọn mật khẩu mới trước khi làm việc" | 06 |
| Quản lý mở Báo cáo, Đăng ký & gia hạn, Bảo lưu, Danh mục bài tập | Cả 4 trang hiển thị dữ liệu, không lỗi | 07–10 |

Dữ liệu tạo thêm trong `FitGymTestRun` khi kiểm tra: tài khoản `qa9_nhanvien2` (mật khẩu đã đổi thành `Moi2@FitGym2026`), tài khoản app `qa9_hoivien2` / `Hv2@FitGym2026` cho hội viên 1606 (khảo sát dừng ở bước 9, chưa lưu hồ sơ tập).

