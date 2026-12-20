# Plan v3 (ĐÃ DUYỆT 20/12/2026): Đăng nhập web nhân sự bằng mã 6 số + lịch phân ca

**Nguồn**: yêu cầu người dùng 20/12/2026 (4 vòng hỏi đáp với Claude)
**Độ phức tạp**: Lớn (CSDL + backend + giao diện + test)
**Người làm**: agy viết code và test; Claude chạy migration, script dữ liệu, kiểm lại và commit.

## Summary
Bỏ đăng nhập tên + mật khẩu trên web nhân sự. Người dùng chọn vai trò (Quản lý / Nhân viên) rồi gõ mã 6 số; mã quyết định vào tài khoản nào. Sai 5 lần trong 5 phút thì khóa máy đó + vai trò đó 5 phút, mọi lần đăng nhập ghi vào SQL. Thêm bảng nhân sự và lịch phân ca để truy vết người trực khi có sai phạm. Ứng dụng hội viên không đổi.

## Quyết định đã chốt (không hỏi lại)
| # | Nội dung |
|---|---|
| D1 | Mã: `admin` (Quản lý) = 231125; `Fit_Gym1` (Nhân viên, ca sáng 06:00–14:00) = 123456; `Fit_Gym2` (Nhân viên, ca chiều 14:00–22:00) = 234567. Đây là dữ liệu mẫu. |
| D2 | Mã lưu băm trong SQL. Không dùng mật khẩu Identity (chính sách 8 ký tự áp cho hội viên, không hạ). Băm HMAC-SHA256 với khóa bí mật `StaffPin:Pepper` trong cấu hình (user-secrets/biến môi trường; appsettings.Development chỉ để giá trị dev ghi rõ "chỉ dev") → cột `MaPinHash` có UNIQUE (lọc NOT NULL) để SQL tự chặn trùng mã. Mã phải đúng `^[0-9]{6}$`. |
| D3 | Khóa: đếm lần sai của (IP, vai trò) trong 5 phút gần nhất, chỉ tính các lần sai SAU lần đăng nhập đúng gần nhất của cặp đó. Đến lần sai thứ 5 → khóa đến (thời điểm lần sai thứ 5 + 5 phút). Trong lúc khóa: từ chối ngay, không kiểm mã, ghi kết quả `BiKhoa`, không kéo dài khóa. Bảng `NHAT_KY_DANG_NHAP`(Ma, ThoiDiem, DiaChiIp, VaiTro, KetQua CHECK IN ('ThanhCong','SaiMa','BiKhoa'), MaTaiKhoan NULL FK, NgoaiCa bit). IP lấy từ `HttpContext.Connection.RemoteIpAddress`; KHÔNG tin header `X-Forwarded-For` (giả được để né khóa). |
| D4 | Không chặn đăng nhập ngoài giờ ca; nhật ký ghi cờ "ngoài ca". Quản lý vào lúc nào cũng được. |
| D5 | Quản lý cấp/đổi mã cho mọi tài khoản trên web. Nhân viên không tự đổi. |
| D6 | Bảng `NHAN_SU` (người thật: họ tên, SĐT UNIQUE `^0[0-9]{9}$`, đang làm) + `LICH_PHAN_CA` (ngày, ca, người), UNIQUE(ngày, ca), CHECK ca IN ('Sang','Chieu'). Tài khoản ca gắn với ca qua `NHAN_VIEN.CaPhuTrach` ('Sang'/'Chieu', UNIQUE lọc NOT NULL). View `vw_TruyVetCa` nối nhật ký thao tác với lịch để ra người trực (chi tiết ở D12). |
| D7 | Tài khoản `qa.manager`, `qa.staff`: thanh toán (`NgayThanhToan`) và phiếu kho (`NgayLap`) chuyển sang Fit_Gym1 nếu giờ (giờ Việt Nam) trong [06:00, 14:00), ngược lại Fit_Gym2. Đăng ký gói (`NgayBatDau` chỉ có ngày, giờ = 00:00) đi theo người nhận thanh toán đầu tiên của chính đăng ký đó; không có thanh toán thì Fit_Gym1. Trước khi viết script phải xác định thời gian đang lưu là giờ VN hay UTC (xem code ghi `NgayThanhToan`), ghi kết luận vào REPORT. Sau đó xóa 2 tài khoản (AspNetUserRoles, AspNetUsers, NHAN_VIEN). Nhật ký thao tác cũ giữ nguyên. Claude chạy sau khi sao lưu. |
| D9 | **Đóng cửa sau bằng mật khẩu cũ:** `POST /api/auth/login` hiện không lọc vai trò, nên nhân sự vẫn đăng nhập API được bằng mật khẩu cũ. Sửa: API chỉ nhận vai trò HoiVien (nhân sự bị từ chối, thông báo chung); script dữ liệu đặt `PasswordHash = NULL` cho tài khoản QuanLy/NhanVien. Đây là ngoại lệ duy nhất được sửa trong `src/FitGym.Api` (chỉ hàm login). |
| D10 | Bỏ các thứ dựa trên mật khẩu nhân sự trên web: link "Quên mật khẩu" ở màn đăng nhập nhân sự, màn `Account/ChangePassword` của nhân sự (thay bằng "Đổi mã" do Quản lý làm). Không đụng luồng quên/đặt lại mật khẩu của hội viên (`MemberAccounts/ResetRequests`). |
| D11 | Giờ ca tính theo giờ Việt Nam (`TimeZoneInfo` "SE Asia Standard Time", có dự phòng "Asia/Ho_Chi_Minh"), không theo giờ máy chủ/UTC. Ca sáng [06:00, 14:00), ca chiều [14:00, 22:00), còn lại "Ngoài giờ ca". |
| D12 | `CA_LAM` (đã có: phiên ca thực tế + đối soát tiền mặt) giữ nguyên ý nghĩa; `LICH_PHAN_CA` là lịch dự kiến. `vw_TruyVetCa` trả: thời điểm, tài khoản, thao tác, ca suy từ GIỜ thao tác, người được xếp lịch cho ca đó (theo giờ, không theo tài khoản — người có mặt lúc đó mới là người chịu trách nhiệm), cờ `LechCa` (tài khoản ca sáng thao tác trong ca chiều hoặc ngược lại, ví dụ quên đăng xuất), cờ `NgoaiCa` (22:00–06:00), cờ `KhongCoLich`. Dữ liệu `CA_LAM` mẫu cũ (giờ 23–07, 07–15) giữ làm lịch sử, ghi chú trong báo cáo; dữ liệu mẫu mới theo giờ D11. |
| D13 | Pepper bắt buộc: thiếu `StaffPin:Pepper` thì web không khởi động (lỗi rõ ràng), không dùng giá trị mặc định ngầm. Giá trị dev do Claude đặt bằng `dotnet user-secrets`; test đặt qua biến môi trường `StaffPin__Pepper`. |
| D14 | **Mã chỉ băm được trong .NET:** SQL Server không có hàm HMAC và pepper không được nằm trong file .sql. Vì vậy script SQL KHÔNG đặt mã. Thêm lệnh vào `tools/FitGym.SampleData`: `set-staff-pins` (đặt 3 mã D1, idempotent) và `reset-pin <UserName> <6 số>` (khôi phục khi quên mã Quản lý; không có cửa sau trên web). Hai lệnh dùng chung hàm băm với web. |
| D15 | An toàn phiên: nhân sự không có "Ghi nhớ đăng nhập" (máy quầy dùng chung), cookie theo phiên. Form gửi mã (kể cả tự gửi bằng JS) phải kèm antiforgery token. Không bao giờ ghi mã hay hash ra log, nhật ký, thông báo lỗi. Đếm khóa có thể lệch 1 lần khi 2 request đồng thời: chấp nhận, ghi `shortcut:` trong code. |
| D16 | Không tự đăng xuất khi hết ca. Nhân viên chỉ đăng xuất sau khi chốt ca: bấm "Đăng xuất" khi tài khoản ca còn phiên `CA_LAM` chưa chốt thì chuyển sang màn chốt ca (`ShiftsController.Close`), chốt xong mới đăng xuất. Quản lý đăng xuất bình thường. Làm quá giờ ca vẫn cho thao tác, mọi thao tác ghi lịch sử như thường; `vw_TruyVetCa` đánh dấu `QuaCa` khi tài khoản ca thao tác sau giờ kết thúc ca của mình mà chưa chốt ca. Ghi cả sự kiện đăng xuất vào `NHAT_KY_DANG_NHAP` (thêm giá trị `DangXuat` vào CHECK KetQua). Trước khi làm, đọc `src/FitGym.Web/Features/Shifts/ShiftsController.cs` để dùng đúng luồng chốt ca có sẵn. |
| D8 | Màn đăng nhập (gõ bàn phím, không bàn phím ảo): 2 thẻ vai trò lớn, phím tắt 1/2, nhớ vai trò lần trước (localStorage chỉ lưu vai trò, không lưu mã); 6 ô chấm tự nhảy, Backspace lùi, Esc xóa, đủ 6 số tự gửi; đồng hồ + "Ca sáng · 06:00–14:00" / "Ca chiều · 14:00–22:00" / "Ngoài giờ ca"; sai thì ô rung nhẹ + "Mã không đúng, còn N lần"; khóa thì "Đăng nhập lại sau m:ss" đếm ngược theo thời điểm máy chủ trả về. Tôn trọng prefers-reduced-motion. |

## Patterns to Mirror
| Category | Source | Pattern |
|---|---|---|
| Đăng nhập | `src/FitGym.Web/Controllers/AccountController.cs:27-80` | Kiểm `model.Role` với `FitGymRoles.All`, `signInManager.SignInAsync`, `Url.IsLocalUrl(returnUrl)`; lỗi chung không lộ tài khoản nào tồn tại |
| Identity | `src/FitGym.Infrastructure/DependencyInjection.cs:34-48` | Đăng ký service Scoped; giữ nguyên chính sách mật khẩu hội viên |
| Nhật ký | `src/FitGym.Web/Features/Shared/AuditLog.cs:12` | `AuditTrail.WriteAsync(db, user, action, target, id, detail)` cho cấp/đổi mã, xếp lịch |
| Ràng buộc SQL | `src/FitGym.Infrastructure/Persistence/FitGymDbContext.cs` (HOI_VIEN SoDienThoai) | `HasCheckConstraint`, `HasIndex(...).IsUnique().HasFilter(...)` |
| Test web | `tests/FitGym.WebWorkflowTests/Program.cs:17-64` | Tạo user fixture trong DB, gọi HTTP, `Ensure(...)`, dọn fixture |
| Kiểm ràng buộc | `database/kiem_thu_rang_buoc.sql` | Mỗi ràng buộc 1 ca: mã ca, mô tả, kết quả mong đợi LOI/OK |

## Files to Change
| File | Action | Why |
|---|---|---|
| Entity (`AppUser`/`NhanVien`, mới `NhanSu`, `LichPhanCa`, `NhatKyDangNhap`) | UPDATE/CREATE | D2, D3, D6 |
| `src/FitGym.Infrastructure/Persistence/FitGymDbContext.cs` | UPDATE | Bảng, FK, CHECK, UNIQUE |
| `src/FitGym.Application/Security/StaffPin*.cs` | CREATE | Định dạng mã, băm HMAC, quy tắc khóa (hàm thuần) |
| `src/FitGym.Infrastructure/.../StaffPinService.cs` | CREATE | Tìm tài khoản theo (vai trò, hash), nhật ký đăng nhập, khóa, đặt/đổi mã |
| `src/FitGym.Web/Controllers/AccountController.cs` | UPDATE | Login nhận `Role` + `Pin`; bỏ tên + mật khẩu cho nhân sự |
| `src/FitGym.Web/Views/Account/Login.cshtml` + css/js | UPDATE | Giao diện D8 |
| `src/FitGym.Web/Features/Accounts/**` + Views | UPDATE/CREATE | Cấp/đổi mã; Nhân sự + Lịch phân ca |
| Migration `StaffPinAndShiftRoster` | Claude chạy | |
| `database/FitGym_vong20_du_lieu.sql` | CREATE | CaPhuTrach, 3–4 nhân sự mẫu, lịch 2 tuần (dữ liệu mẫu), D7, `PasswordHash = NULL` cho nhân sự (D9); idempotent; KHÔNG đặt mã (D14) |
| `tools/FitGym.SampleData/Program.cs` | UPDATE | Lệnh `set-staff-pins`, `reset-pin` (D14) |
| `src/FitGym.Api/Features/Member/MemberEndpoints.cs` | UPDATE (chỉ hàm login) | D9 |
| `database/FitGym_views.sql` | UPDATE | `vw_TruyVetCa` |
| `database/kiem_thu_rang_buoc.sql` | UPDATE | Mã không 6 số, trùng mã, trùng (ngày, ca), ca sai, SĐT nhân sự trùng/sai |
| `tests/FitGym.WebWorkflowTests/Program.cs` | UPDATE | Đăng nhập bằng mã; 5 ca ở Vòng 20A bước 1 |
| `tests/*.ps1` dùng `/Account/Login` | UPDATE | account-authorization-smoke, account-runtime-smoke, authentication-contract, member-package-runtime-smoke, registration-payment-runtime-smoke |
| Test hàm thuần StaffPin (project test phù hợp) | UPDATE | Định dạng, băm ổn định, biên khóa |

## Tasks

### Vòng 20A (agy, chỉ viết file + dotnet build) — CSDL + backend + test
Skill theo thứ tự: ponytail:ponytail (lite) → superpowers:test-driven-development → superpowers:systematic-debugging (khi vỡ) → ecc:security-review (cho D2, D3, D9) → superpowers:verification-before-completion.
1. RED: test hàm thuần (định dạng mã; khóa đúng ở lần thứ 5 trong 5 phút; hết khóa sau 5 phút; lần sai ngoài cửa sổ không tính) và test web: đúng mã vào đúng tài khoản; sai mã; khóa sau 5 lần; khóa thẻ Nhân viên không ảnh hưởng thẻ Quản lý; mã nhân viên ở thẻ Quản lý bị từ chối. Ghi thông báo FAIL thật.
2. Entity + DbContext + ràng buộc. Không tạo migration.
   Thêm test RED cho D9 (nhân sự gọi `/api/auth/login` bị từ chối, hội viên vẫn vào) và D3 biên (lần sai trong lúc khóa không kéo dài khóa; đăng nhập đúng xóa đếm).
3. StaffPinService + AccountController (GREEN). Lỗi chung "Mã không đúng" + số lần còn lại; khóa trả thời điểm hết khóa.
4. Màn Quản lý cấp/đổi mã (chỉ QuanLy, AuditTrail, trùng → "Mã đã được dùng").
5. Màn Nhân sự + Lịch phân ca (QuanLy): thêm/sửa người, xếp người theo ngày × ca.
6. Script dữ liệu + view + ca kiểm ràng buộc.
- Validate: `dotnet build FitGym.sln` 0 lỗi. Không chạy sqlcmd, dotnet ef, không đụng DB.

### Claude (giữa 20A và 20B)
Sao lưu FitGymDev → đặt pepper dev bằng user-secrets → migration, xem có `Drop*` (có thì dừng, báo người dùng) → `dotnet ef database update` → script dữ liệu 2 lần (`sqlcmd -I`) → `dotnet run --project tools/FitGym.SampleData -- set-staff-pins` 2 lần → kiem_thu_rang_buoc → Training/Api/Nutrition/WebWorkflow tests.

### Vòng 20B (agy) — giao diện D8
1. RED: test web kiểm HTML có 2 thẻ vai trò, 6 ô nhập, không còn ô tên/mật khẩu nhân sự.
2. Dựng Login.cshtml theo D8, cùng tông web hiện có (đọc `src/FitGym.Web/wwwroot/css` trước), chữ Việt ngắn.
- Skill: ponytail:ponytail → superpowers:test-driven-development → ui-ux-pro-max:design → unslop:unslop → design-taste-frontend → quy-tac-viet-nghiem-ngat → superpowers:verification-before-completion.
- Trợ năng: `inputmode="numeric"`, `autocomplete="one-time-code"`, nhãn cho trình đọc màn hình, không chỉ dùng màu để báo lỗi.

### Vòng 20C (agy) — playwright-cli
Claude bật web. Skill: playwright-cli, superpowers:verification-before-completion. Ảnh vào `BaoCao/MinhChung_Tuan10/lo1/`:
1. Quản lý 231125 → trang chủ có menu Quản lý.
2. Nhân viên 123456 → Fit_Gym1; 234567 → Fit_Gym2; 231125 ở thẻ Nhân viên → từ chối.
3. Sai 4 lần thấy "còn 1 lần"; lần 5 thấy đếm ngược; thẻ Quản lý cùng máy vẫn vào được.
4. Phím 1/2, Backspace, Esc, tự gửi; 1366×768 và 390×844; 0 lỗi console.
5. Quản lý đổi mã Fit_Gym2 → mã cũ hỏng, mã mới vào; đặt trùng → báo lỗi; đổi lại 234567.
6. Lịch: trùng (ngày, ca) bị chặn.
7. Đăng nhập API bằng mật khẩu cũ của Fit_Gym1 → bị từ chối (D9).
8. Fit_Gym1 còn ca chưa chốt bấm Đăng xuất → chuyển sang chốt ca; chốt xong mới ra màn đăng nhập (D16).

## Validation
```bash
dotnet build FitGym.sln
dotnet run --project tests/FitGym.TrainingFunctionalTests
dotnet build src/FitGym.Api && dotnet run --project tests/FitGym.ApiFunctionalTests
dotnet run --project tests/FitGym.WebWorkflowTests
sqlcmd -S '.\SQLEXPRESS' -E -C -I -d FitGymDev -f 65001 -i database/kiem_thu_rang_buoc.sql
cd mobile/fit_gym_mobile && flutter test --no-pub
```

## Risks
| Risk | Likelihood | Mitigation |
|---|---|---|
| Mã 6 số dễ đoán | Cao | Khóa D3 + nhật ký SQL; ghi giới hạn vào báo cáo |
| Nhiều máy chung IP qua router | Trung bình | Chấp nhận cho 1 cơ sở; ghi vào báo cáo |
| Test/smoke cũ dùng tên + mật khẩu bị vỡ | Cao | Sửa trong 20A, chạy đủ bộ test |
| Chuyển dữ liệu qa làm lệch báo cáo | Thấp | Chỉ đổi người thực hiện; sao lưu trước |
| Khóa HMAC lộ trong repo | Trung bình | Giá trị thật qua user-secrets/biến môi trường |
| App hội viên bị ảnh hưởng | Thấp | NO-TOUCH bên dưới; chạy lại flutter test + ApiFunctionalTests |
| Nhân sự vẫn vào API bằng mật khẩu cũ | Cao nếu không sửa | D9 |
| Giờ lưu là UTC làm lệch ca khi chuyển dữ liệu qa / tính ca | Trung bình | D7 xác định trước, D11 |
| Quên mã Quản lý → không ai vào được web | Thấp | D14 lệnh `reset-pin` |
| Quản lý biết mã của nhân viên (vì Quản lý cấp mã) nên có thể đăng nhập thay | Trung bình | Do thiết kế D5; nhật ký đăng nhập ghi IP + thời điểm; ghi giới hạn này vào báo cáo |
| Nhân viên ca sáng quên đăng xuất, ca chiều dùng tiếp | Trung bình | `vw_TruyVetCa` gán người theo giờ + cờ `LechCa`; đề xuất mở (chưa làm): tự đăng xuất nhân viên khi hết ca |

## NO-TOUCH
`mobile/**`, `src/FitGym.Api/Features/Member/**` (trừ hàm login theo D9), chính sách mật khẩu Identity, luồng mật khẩu hội viên, migration cũ, `context.md`.

## Acceptance
- [ ] Đăng nhập nhân sự chỉ bằng vai trò + mã 6 số; 3 mã D1 vào đúng tài khoản
- [ ] Khóa D3 đúng biên, truy vấn được bằng SQL
- [ ] Quản lý cấp/đổi mã; trùng mã bị SQL chặn
- [ ] NHAN_SU, LICH_PHAN_CA, vw_TruyVetCa đúng; qa đã chuyển dữ liệu và xóa
- [ ] Nhân sự không còn đăng nhập được bằng mật khẩu ở cả web lẫn API
- [ ] Toàn bộ test .NET + flutter + kiem_thu_rang_buoc đạt; ảnh playwright 0 lỗi console

## Thay đổi v2 so với v1 (Claude tự rà 20/12)
1. D9: v1 bỏ sót cửa sau — API `/api/auth/login` không lọc vai trò, nhân sự vẫn vào bằng mật khẩu cũ.
2. D7: v1 chia theo giờ tạo, nhưng `NgayBatDau` của đăng ký không có giờ (luôn 00:00) → mọi đăng ký rơi vào Fit_Gym2; giờ thanh toán qa nằm 03–12h, cần biết là giờ VN hay UTC.
3. D3: v1 chưa định nghĩa lần sai trong lúc khóa, đăng nhập đúng có xóa đếm không, và tin header IP giả được.
4. D10: v1 để lại link "Quên mật khẩu" và màn đổi mật khẩu nhân sự, vô nghĩa khi bỏ mật khẩu; test web hiện còn kiểm link này.
5. D11: v1 không nói múi giờ, máy chủ có thể chạy UTC làm sai ca.
6. D12: v1 trùng ý với bảng `CA_LAM` đã có và không xử lý dữ liệu mẫu giờ cũ.
7. D13: v1 chưa có cách khôi phục khi quên mã Quản lý, và chưa chặn chạy khi thiếu pepper.
8. Mỗi vòng ghi rõ skill theo thứ tự; thêm ecc:security-review cho phần bảo mật; thêm yêu cầu trợ năng ô nhập mã.

## Thay đổi v3 so với v2 (Claude tự rà lần 2, 20/12)
1. D14: v2 cho script SQL đặt mã, nhưng SQL Server không có HMAC và pepper không được nằm trong file .sql → chuyển việc đặt/khôi phục mã sang lệnh .NET trong `tools/FitGym.SampleData`.
2. D12: v2 gán người theo tài khoản; sai khi ca sáng quên đăng xuất → gán theo giờ thao tác, thêm cờ `LechCa`.
3. D15: v2 thiếu antiforgery cho form tự gửi, chưa cấm "Ghi nhớ đăng nhập" trên máy quầy chung, chưa cấm ghi mã ra log.
4. D13: nói rõ ai đặt pepper dev và test lấy pepper từ đâu.
5. Đã kiểm: cổng cửa (`/api/gate`) dùng khóa thiết bị `X-FitGym-Gate-Key`, không dùng đăng nhập nhân sự, nên D9 không làm hỏng cổng; ApiFunctionalTests không đăng nhập nhân sự.
6. Ghi rủi ro: Quản lý biết mã nhân viên (do D5) nên nhật ký không chống được Quản lý đăng nhập thay.

## Câu hỏi đã trả lời
- Tự đăng xuất khi hết ca: KHÔNG. Xem D16.
