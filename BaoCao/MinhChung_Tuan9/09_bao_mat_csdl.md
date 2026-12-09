# Rà bảo mật cơ sở dữ liệu (bước 4.1), 09/12/2026

Máy chủ: SQL Server 17.0.1000.7 Express Edition, thể hiện `.\SQLEXPRESS`, chỉ bật xác thực Windows (`SERVERPROPERTY('IsIntegratedSecurityOnly') = 1`). Số liệu đếm lấy từ `FitGymDev` (dữ liệu mẫu).

## 1. Tài khoản kết nối của ứng dụng

| Mục | Hiện trạng | Đánh giá |
| --- | --- | --- |
| Chuỗi kết nối | `appsettings.Development.json` của Web và API dùng `Trusted_Connection=True`, không chứa mật khẩu. `appsettings.json` không có chuỗi kết nối; môi trường khác đặt qua biến `ConnectionStrings__FitGym` | Đạt |
| Tài khoản Windows chạy web/API khi phát triển | Thuộc vai trò `sysadmin` (`IS_SRVROLEMEMBER('sysadmin') = 1`), vào CSDL với tư cách `dbo` | Quá quyền: lỗi ở ứng dụng có thể xóa bảng hoặc đọc mọi CSDL trên máy chủ |
| Ứng dụng có tự chạy migration khi khởi động | Không (không có `Migrate`/`EnsureCreated` trong `src`) | Tài khoản kết nối chỉ cần quyền đọc/ghi dữ liệu |
| Người dùng `guest` trong `FitGymDev` | Không có quyền `CONNECT`; `public` không có quyền trên `DU_LIEU_KHUON_MAT` | Đạt |
| Login SQL khác trên máy chủ (`GiamDoc`, `KeToan`, `NhanVien`, `login_banhang`, `login_quanly`) | Của đồ án khác, không có user trong `FitGymDev`; máy chủ chỉ nhận xác thực Windows nên các login này không đăng nhập được | Không ảnh hưởng Fit_Gym |

Đề xuất đã viết thành script `database/phan_quyen.sql`, gồm hai vai trò:
- `fitgym_ungdung`: `SELECT, INSERT, UPDATE, DELETE` trên schema `dbo`, không có quyền tạo, sửa hay xóa bảng. Migration chạy riêng bằng tài khoản quản trị.
- `fitgym_baocao`: chỉ đọc 3 view `vw_DoanhThuTheoNgay`, `vw_TonKho`, `vw_TinhTrangDangKy`. Có `DENY SELECT` trên `DU_LIEU_KHUON_MAT` và `AspNetUsers`.

Kết quả kiểm thử `database/kiem_thu_phan_quyen.sql` trên `FitGymScriptCheck`: 11/11 PASS (file `09_kiem_thu_phan_quyen.txt`). Script dùng user không có login và `EXECUTE AS USER`, không cần đổi chế độ xác thực máy chủ.

Chưa làm: chạy web/API thật dưới một tài khoản Windows thuộc `fitgym_ungdung`. Khi phát triển, máy vẫn dùng tài khoản quản trị.

## 2. Mật khẩu

- Mật khẩu chỉ nằm ở cột `AspNetUsers.PasswordHash`. Không có cột nào khác tên chứa `MatKhau`, `Password`, `Token`, `Secret` ngoài `PasswordHash` và cờ `PhaiDoiMatKhau`.
- 12/12 tài khoản trong `FitGymDev` có chuỗi băm bắt đầu `AQAAAAIAAYag`. Giải mã phần đầu: định dạng ASP.NET Identity phiên bản 3, PBKDF2 với HMAC-SHA512, 100.000 vòng lặp, muối 16 byte. Không tài khoản nào có `PasswordHash` rỗng.
- Quy tắc mật khẩu (`src/FitGym.Infrastructure/DependencyInjection.cs:35-41`): tối thiểu 8 ký tự, có chữ hoa, chữ thường, chữ số, ký tự đặc biệt; khóa 15 phút sau 5 lần sai.
- Tài khoản nhân viên mới tạo và tài khoản được đặt lại mật khẩu phải đổi mật khẩu ở lần đăng nhập đầu (`PhaiDoiMatKhau`, sửa L11).

## 3. Dữ liệu khuôn mặt `DU_LIEU_KHUON_MAT`

- Bảng lưu vector đặc trưng (`VectorKhuonMat varbinary(max)`), không lưu ảnh. `FitGymDev` có 18 dòng (dữ liệu mẫu).
- Đường đọc trong mã nguồn:
  - `FaceService.IdentifyAsync` (`src/FitGym.Infrastructure/Features/CheckIns/FaceService.cs:85`) đọc vector để so khớp. Chỉ gọi được qua `/api/gate/face`, có bộ lọc yêu cầu header `X-FitGym-Gate-Key` khớp `Gate:ApiKey` (so sánh băm SHA-256 bằng `FixedTimeEquals`, trả 503 nếu khóa chưa cấu hình hoặc ngắn hơn 32 ký tự; `GateEndpoints.cs:19-31`). Chỉ so với hội viên đang hoạt động còn đồng ý sinh trắc (`NgayRutLai IS NULL`).
  - `/api/member/face` (GET, POST, DELETE) nằm trong nhóm `RequireAuthorization()` (`MemberEndpoints.cs:24`). GET chỉ trả trạng thái (`Enrolled`, `ConsentActive`, `EnrolledAt`), không trả vector.
  - Các chỗ còn lại chỉ kiểm tra có hay không (`AnyAsync`) hoặc xóa (`ExecuteDeleteAsync` khi rút đồng ý hoặc hủy hồ sơ nháp).
- Ở mức CSDL: hiện ai có quyền `sysadmin`/`db_owner` đều đọc được. Với script đề xuất, vai trò báo cáo bị chặn (PQ08), vai trò ứng dụng đọc được vì cần để so khớp.
- Giới hạn: vector không được mã hóa trong CSDL. Bản Express không có Transparent Data Encryption. Tệp sao lưu `.bak` cũng chứa vector, nên phải giữ ở thư mục chỉ quản trị viên đọc được.

## 4. Lịch sử git

- Quét 93 commit (`git log --all -p -G`) với các mẫu: `Password=`, `Pwd=`, `User Id=`, `ApiKey`, `PRIVATE KEY`, `AKIA...`, `sk-...`, `ghp_...`, `FITGYM_GATE_KEY=`, `BOOTSTRAP_ADMIN_PASSWORD=`.
- Kết quả: không có chuỗi kết nối chứa mật khẩu, khóa API hay khóa riêng. Các dòng khớp đều là tên biến (`Password=$Password` trong script `.ps1`), chỗ đọc cấu hình (`configuration["Gate:ApiKey"]`) hoặc hướng dẫn có giá trị giữ chỗ (`<random key, 32+ characters>`).
- Tệp nhạy cảm từng được commit: không có `.env`, `.pfx`, `.pem`, `.key`, `.bak`, `appsettings.Production*`. Hai tệp `09_face.png` trong `docs/design` là ảnh chụp màn hình giao diện, không có khuôn mặt người. Thư mục mô hình nhận diện `src/FitGym.Api/models/` nằm trong `.gitignore`.
- Lưu ý: các file minh chứng tuần 9 (`danh_sach_loi.md`) ghi mật khẩu của tài khoản kiểm thử `qa9_*` trên CSDL kiểm thử cục bộ. Không dùng các mật khẩu này cho môi trường thật.

## 5. SQL viết tay trong mã nguồn

10 chỗ, ngoài thư mục `Migrations`:
- 9 chỗ `FromSqlInterpolated`: `CheckInService.cs` dòng 125, 231, 265; `RegistrationService.cs` dòng 99, 174, 241, 418; `MemberAccountService.cs:29`. Giá trị nối vào chuỗi (`{key}`, `{memberId}`, mã yêu cầu thanh toán) được EF Core chuyển thành tham số `@p0`, không ghép chuỗi. Các câu này dùng `WITH (UPDLOCK, HOLDLOCK)` để khóa dòng, xem `07_giao_dich_dong_thoi.md`.
- 1 chỗ `ExecuteSqlRawAsync` (`WarehouseService.cs:323`): chuỗi hằng `EXEC sp_getapplock @Resource = 'FitGym.Stock' ...`, không có dữ liệu người dùng.
- Không có `FromSqlRaw`, `SqlQueryRaw` hay `SqlCommand` ghép chuỗi.

## 6. Việc còn lại

| Việc | Trạng thái |
| --- | --- |
| Chạy web/API dưới tài khoản thuộc `fitgym_ungdung` thay cho tài khoản `sysadmin` | Chưa làm, cần một tài khoản Windows riêng |
| Mã hóa vector khuôn mặt hoặc tệp sao lưu | Không làm được trên Express; ghi vào giới hạn của đồ án |
| Cài `phan_quyen.sql` vào `FitGymDev` | Chưa cài, mới kiểm thử trên `FitGymScriptCheck` |
