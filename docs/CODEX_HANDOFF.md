# CODEX_HANDOFF — Vòng 9: Phần A backend (bảo lưu từ app, tiến độ theo kế hoạch)

Người giao: Claude Code. Ngày 18/12/2026. Vòng 7 (dinh dưỡng) đã xong; Claude đã áp migration và chạy kiểm tra (đạt).
Đặc tả bắt buộc: `docs/KE_HOACH_THIET_KE_LAI.md` mục "Phần A" (tab Tôi điểm 1–2, tab Tiến bộ điểm 1–3; hợp đồng JSON ghi ở đó, làm đúng tên trường).
Đọc: `CLAUDE.md`, `docs/QUY_TAC_VIET.md`, `src/FitGym.Application/Features/Freezes/IFreezeService.cs`, `src/FitGym.Infrastructure/Features/Freezes/FreezeService.cs` (dùng lại quy tắc, không viết lại), mẫu vòng 7 (`MemberNutritionEndpoints.cs`, migration `NutritionTables`).
Skill: ponytail lite, superpowers:test-driven-development, ecc:dotnet-patterns, ecc:csharp-testing, ecc:database-migrations.
Không commit, không push, không chạy migration lên CSDL (Claude sao lưu; migration có DROP index/FK do người dùng tự chạy).

## TASK
1. CSDL: `BAO_LUU.MaNguoiTao` cho NULL; thêm `MaHoiVienYeuCau` int NULL FK `HOI_VIEN` (Restrict); CHECK `CK_BAO_LUU_NguoiTao`: `(MaNguoiTao IS NULL AND MaHoiVienYeuCau IS NOT NULL) OR (MaNguoiTao IS NOT NULL AND MaHoiVienYeuCau IS NULL)`. Migration `MemberFreezeRequest` (EF sinh). Ghi trong REPORT các lệnh Drop có trong Up.
2. Service: thêm vào `IFreezeService`/`FreezeService` hàm cho hội viên tạo yêu cầu (dùng chung kiểm tra số ngày tối đa theo gói), thêm quy tắc: mỗi gói chỉ 1 yêu cầu `ChoDuyet`; ngày bắt đầu >= hôm nay và trong thời hạn gói; gói 1 tháng bị từ chối với thông báo tiếng Việt. `ListAsync`/web hiện người tạo là hội viên khi `MaNguoiTao` NULL (sửa chỗ đọc `NguoiTao`, không đổi giao diện web khác).
3. API (file mới `src/FitGym.Api/Features/Member/MemberFreezeEndpoints.cs` + đăng ký): `GET/POST /api/member/freezes`; `GET /api/member/subscriptions/current` thêm `effectiveEndDate`, `frozenUntil`, `maxFreezeDays`, `pendingFreeze`.
4. `GET /api/member/progress/plan` theo hợp đồng (tính từ `BUOI_TAP`, `KE_HOACH_TAP_LUYEN`, bảng check-in cửa hiện có; múi giờ UTC+7 như ProgressService).
5. Test trước: khối mới trong `tests/FitGym.TrainingFunctionalTests/Program.cs` (dọn dữ liệu), kịch bản API trong `tests/FitGym.ApiFunctionalTests/Program.cs`; kiểm thử ràng buộc `CK_BAO_LUU_NguoiTao` và FK mới trong `database/kiem_thu_rang_buoc.sql` (theo mẫu NCK/NFK, fixture điền đủ cột NOT NULL).
6. `database/du_lieu_mau_hoi_vien.sql` phần `PhanMoi:`: 1 yêu cầu bảo lưu `ChoDuyet` của Duy (idempotent) nếu gói của Duy cho phép; nếu không cho phép thì ghi lý do trong comment.
7. Dart: model + hàm API trong `lib/features/member/member_models.dart` hoặc file model mới `lib/features/member/freeze_models.dart`, `progress_models.dart` (thêm `PlanProgress`), `lib/core/network/api_client.dart`; test model.

## OWN
`src/FitGym.Application/**`, `src/FitGym.Infrastructure/**`, `src/FitGym.Api/Features/Member/MemberFreezeEndpoints.cs`, `src/FitGym.Api/Features/Member/MemberEndpoints.cs` (chỉ subscriptions/current), `src/FitGym.Api/Features/Member/MemberWorkoutEndpoints.cs` (chỉ progress/plan), `src/FitGym.Api/Program.cs` (đăng ký), `src/FitGym.Web/**` (chỉ chỗ hiện người tạo bảo lưu), `tests/FitGym.TrainingFunctionalTests/Program.cs`, `tests/FitGym.ApiFunctionalTests/Program.cs`, `database/kiem_thu_rang_buoc.sql`, `database/du_lieu_mau_hoi_vien.sql`, `mobile/fit_gym_mobile/lib/features/member/freeze_models.dart` (mới), `mobile/fit_gym_mobile/lib/features/member/progress_models.dart`, `mobile/fit_gym_mobile/lib/features/member/member_models.dart`, `mobile/fit_gym_mobile/lib/core/network/api_client.dart`, `mobile/fit_gym_mobile/test/freeze_models_test.dart` (mới), `mobile/fit_gym_mobile/test/progress_models_test.dart`.

## NO-TOUCH
Mọi file khác, đặc biệt `lib/features/**/*_page.dart`, `docs/CLAUDE_HANDOFF.md`, `context.md`, các test widget đang sửa ở vòng 8b.

## VERIFY
`dotnet build FitGym.sln` (dùng `--no-restore -p:RestorePackagesPath=C:\Users\Admin\.nuget\packages` như vòng 7), `dart format`. Phần cần CSDL và Flutter test: ghi rõ để Claude chạy.

## REPORT
Ghi `## CODEX_HANDOFF_REPORT` ở cuối file: file, bảng/ràng buộc, lệnh Drop trong migration, endpoint + JSON mẫu, kết quả VERIFY, rủi ro.

## CODEX_HANDOFF_REPORT

### Đã thực hiện

- `BAO_LUU`: `MaNguoiTao` cho phép NULL; thêm `MaHoiVienYeuCau` nullable, FK `FK_BAO_LUU_HOI_VIEN_MaHoiVienYeuCau` với `Restrict`, và CHECK `CK_BAO_LUU_NguoiTao` buộc đúng một trong hai cột người tạo có giá trị.
- Thêm migration `src/FitGym.Infrastructure/Persistence/Migrations/20261218074232_MemberFreezeRequest.cs` cùng Designer và cập nhật model snapshot. Migration Up có các lệnh Drop cần thiết:

  ```csharp
  DropForeignKey("FK_BAO_LUU_NHAN_VIEN_MaNguoiTao", table: "BAO_LUU");
  DropIndex("IX_BAO_LUU_MaNguoiTao", table: "BAO_LUU");
  ```

  Down dừng an toàn nếu vẫn còn yêu cầu do hội viên tạo. Chưa áp dụng migration lên CSDL.
- `IFreezeService`/`FreezeService`: thêm luồng hội viên tạo yêu cầu, xác minh gói thuộc hội viên, giới hạn ngày theo gói, chặn ngày quá khứ/ngoài thời hạn, chỉ nhận gói đã thanh toán còn hiệu lực, thông báo tiếng Việt cho gói 1 tháng, và hiển thị tên hội viên trong danh sách khi không có nhân viên tạo.
- API: thêm `src/FitGym.Api/Features/Member/MemberFreezeEndpoints.cs`, đăng ký route trong `Program.cs`, mở rộng subscriptions/current và thêm progress/plan. Các file test, SQL và Dart theo OWN cũng đã được cập nhật; dữ liệu mẫu cho Duy chỉ thêm yêu cầu nếu thỏa điều kiện, có chú thích lý do nếu không.

### Endpoint và JSON mẫu

`GET /api/member/freezes`:

```json
[{"id":31,"registrationId":12,"packageName":"Gói 3 tháng","start":"2026-12-20T00:00:00","days":7,"reason":"Lý do","status":"ChoDuyet","createdAt":"2026-12-18T15:00:00"}]
```

`POST /api/member/freezes` nhận `{"start":"2026-12-20","days":7,"reason":"Lý do"}`; trả `201 {"id":31}` hoặc `400 {"message":"..."}`.

`GET /api/member/subscriptions/current` giữ các trường hiện có và thêm `effectiveEndDate`, `frozenUntil`, `maxFreezeDays`, `pendingFreeze`, ví dụ:

```json
{"effectiveEndDate":"2027-03-18T00:00:00","frozenUntil":null,"maxFreezeDays":7,"pendingFreeze":true}
```

`GET /api/member/progress/plan`:

```json
{"planName":"Kế hoạch sức mạnh","weekIndex":2,"totalWeeks":8,"endDate":"2027-02-11T00:00:00","thisWeek":{"planned":3,"completed":1,"missed":1},"sessionsLeft":1,"last4Weeks":{"checkInDays":8,"trainedDays":6,"checkInWithoutTraining":3}}
```

### VERIFY

- `dotnet build FitGym.sln --no-restore -p:RestorePackagesPath=C:\Users\Admin\.nuget\packages -p:BaseOutputPath=C:\Users\Admin\AppData\Local\Temp\FitGymLoop9Build\`: đạt, 0 lỗi; còn 2 cảnh báo hiện có ở `FreezesController.Request` và tham số `packages` chưa dùng trong `SalesController`. Build không dùng output mặc định vì DLL trong thư mục API đang bị tiến trình khác khóa.
- Build riêng `FitGym.TrainingFunctionalTests` và `FitGym.ApiFunctionalTests`: đều đạt, 0 lỗi.
- `dart format` trên 6 file model/client/test: đạt; lần kiểm lại `--set-exit-if-changed` không làm thay đổi file.
- `git diff --check`: đạt; chỉ có cảnh báo chuẩn hóa LF/CRLF của Git.
- Chưa chạy functional tests, Flutter tests, script ràng buộc SQL hoặc migration trên CSDL. `graphify update .` không chạy được vì cấu hình đang trỏ tới Python 3.12 không tồn tại tại đường dẫn đã cấu hình.

### Rủi ro và phần còn lại

- Claude/người dùng cần sao lưu rồi áp migration; sau đó chạy `database/kiem_thu_rang_buoc.sql`, functional tests và Flutter model tests. Các phần này chưa được xác nhận trên CSDL thật.
- Migration không được chạy trong vòng này. Dữ liệu mẫu có thể không chèn yêu cầu nếu Duy không có gói đã thanh toán từ 3 tháng đang hiệu lực hoặc đã gia hạn nối tiếp.

### Tiếp theo sẽ làm gì

- **Claude/người dùng:** sao lưu CSDL, áp migration `MemberFreezeRequest`, rồi chạy script kiểm thử ràng buộc.
- **Claude:** chạy functional tests và Flutter model tests sau khi migration có trên CSDL kiểm thử; ghi nhận kết quả.
