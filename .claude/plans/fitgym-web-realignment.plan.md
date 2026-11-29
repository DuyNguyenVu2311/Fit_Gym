# Plan: Đưa web Fit_Gym về đúng vận hành thực tế của phòng gym

**Nguồn**: hợp nhất 4 vòng thảo luận ngày 28/11/2026 (bản 1: lỗ hổng vận hành · bản 2: gỡ AI khỏi web · bản 3: chưa có cổng · bản 4: giữ khuôn mặt để trống + ý tưởng QR)
**Độ khó**: Medium (Đợt A–C) · Large (Đợt D, làm sau)
**Trạng thái**: chờ duyệt — chưa sửa code

## Summary
Web nhân viên tập trung vào việc lễ tân và quản lý làm hằng ngày. Phần AI, đề xuất và duyệt giáo án rời khỏi web, chỉ còn trong app; dữ liệu, service và API được giữ nguyên. Check-in có đủ 3 cách như các hệ thống trên thị trường: khuôn mặt (giữ chỗ, chưa có máy), mã QR trong app (làm phần lõi ngay), và tại quầy (cách chính hiện nay). Sửa lỗ hổng QR treo chặn gia hạn, rồi tới các tính năng thị trường còn thiếu.

## Đối chiếu các vòng → quyết định cuối
| Hạng mục | Bản 1 | Bản 2 | Bản 3–4 | **Chốt** |
|---|---|---|---|---|
| AI phân tích động tác | Giữ, ghi "thử nghiệm" | Bỏ khỏi web | — | **Không có trên web** (vốn chưa có UI web); chỉ ở app |
| Đề xuất / duyệt giáo án, hồ sơ mục tiêu | Giữ | Gỡ khỏi web | — | **Gỡ khỏi web**, giữ service + API |
| Danh mục bài tập | Giữ | Giữ | — | **Giữ** trên web (nội dung cho app) |
| Bước đồng ý khuôn mặt khi đăng ký | Ẩn khi chưa có thiết bị | Gỡ | **Giữ, để trống** | **Giữ nguyên** |
| Khung "Nhận diện thất bại" trên Tổng quan | Giữ | Gỡ | **Giữ** | **Giữ nguyên** |
| Gate API + bảng khuôn mặt | Giữ | Giữ | Giữ | **Giữ nguyên** |
| Check-in tại quầy | Thêm (lý do bắt buộc) | Thêm | Cách chính, 1 lần bấm | **Thêm**, lý do mặc định "Check-in tại quầy" |
| Check-in bằng mã QR từ app | — | — | Ý tưởng | **Làm phần lõi**: API cấp mã + ô quét trên web |
| Hủy đăng ký chờ thanh toán | Thêm | Thêm | Thêm | **Thêm** |
| Bán hàng, bảo lưu, giảm giá, gói theo buổi | Đợt sau | Đợt sau | Đợt sau | **Đợt D** (cần migration) |
| Trạng thái máy quét | — | — | Để ở Thông tin đơn vị | **Hiện "Chưa kết nối" ở /Organization**, không đặt trên Tổng quan |

## Patterns to Mirror
| Category | Source | Pattern |
|---|---|---|
| Kết quả nghiệp vụ | `src/FitGym.Infrastructure/Features/CheckIns/CheckInService.cs:84` | `OperationResult<int>` + thông báo tiếng Việt, không throw |
| Controller | `src/FitGym.Web/Features/Members/MembersController.cs` | Feature folder, `[Authorize(Roles = FitGymRoles.AllCsv)]`, `[ValidateAntiForgeryToken]`, `TempData["Success"/"Error"]`, PRG redirect |
| Vé ký số ngắn hạn | `src/FitGym.Api/Features/Gate/GateEndpoints.cs:48` | `IDataProtectionProvider.CreateProtector(...)`, payload JSON có `ExpiresUtc` |
| Chống dùng lại | `src/FitGym.Infrastructure/Persistence/FitGymDbContext.cs:113` | Unique filtered index `LICH_SU_CHECKIN.MaSuKien` |
| Endpoint hội viên | `src/FitGym.Api/Features/Member/MemberPlanEndpoints.cs` | `MemberEndpoints.ResolveMemberAsync(principal, db, ct)` rồi `Results.Ok/NotFound` |
| Giao dịch | `src/FitGym.Infrastructure/Features/Registrations/RegistrationService.cs` | Transaction `Serializable` khi đổi trạng thái tiền |
| Test | `tests/FitGym.WebWorkflowTests/Program.cs`, `tests/*.ps1` | Console test trên DB dev có marker + tự dọn; contract `.ps1` dạng `Assert-Contains` |

## Files to Change
| File | Action | Why |
|---|---|---|
| `src/FitGym.Web/Features/Training/TrainingController.cs` | UPDATE | Xóa `Profiles`, `EditProfile`×2, `SuggestPlan`, `Plans`, `Plan`×2, `ApprovePlan` |
| `src/FitGym.Web/Features/Training/TrainingViewModels.cs` | UPDATE | Xóa view model chỉ dùng cho các action trên |
| `src/FitGym.Web/Views/Training/{Profiles,EditProfile,Plans,Plan}.cshtml` | DELETE | Gỡ UI giáo án khỏi web |
| `src/FitGym.Web/Views/Training/Exercises.cshtml` | UPDATE | Bỏ nút "Hồ sơ mục tiêu" |
| `src/FitGym.Web/Views/Shared/_Layout.cshtml` | UPDATE | Bỏ mục "Hồ sơ mục tiêu"; đổi "Lượt vào phòng" → "Check-in" |
| `src/FitGym.Web/Features/CheckIns/CheckInsController.cs` | UPDATE | Thêm tìm ứng viên, `[HttpPost] Counter`, `[HttpPost] Scan` |
| `src/FitGym.Web/Features/CheckIns/CheckInViewModels.cs` | UPDATE | Ứng viên + lý do chặn + kết quả quét |
| `src/FitGym.Web/Views/CheckIns/Index.cshtml` | UPDATE | Ô quét mã + tìm & bấm check-in ở trên, nhật ký bên dưới |
| `src/FitGym.Application/Features/CheckIns/ICheckInService.cs` | UPDATE | `CheckInMethods.QrCode = "MaQR"`; `RecordQrAsync(registrationId, eventId)` |
| `src/FitGym.Infrastructure/Features/CheckIns/CheckInService.cs` | UPDATE | `RecordQrAsync` dùng chung kiểm tra điều kiện, ghi `MaSuKien` chống quét lại |
| `src/FitGym.Application/Features/CheckIns/CheckInCode.cs` | CREATE | Định dạng mã: tiền tố `FG1.` + chuỗi ký số `{RegistrationId, Nonce, ExpiresUtc}` |
| `src/FitGym.Infrastructure/Features/CheckIns/CheckInCodeService.cs` | CREATE | Cấp và giải mã bằng `IDataProtectionProvider` (purpose `FitGym.CheckInCode.v1`), hạn 60 giây |
| `src/FitGym.Infrastructure/DependencyInjection.cs` | UPDATE | Đăng ký `ICheckInCodeService` |
| `src/FitGym.Api/Features/Member/MemberEndpoints.cs` | UPDATE | `GET /api/member/check-in-code` |
| `src/FitGym.Api/Features/Member/MemberPlanEndpoints.cs` | UPDATE | *(chỉ khi chọn phương án A cho giáo án)* `POST /api/member/training-plans/suggest` |
| `src/FitGym.Web/Views/Home/Index.cshtml`, `_OperationsSnapshot.cshtml` | UPDATE | Nút "Check-in tại quầy"; nút check-in nhanh ở danh sách Vắng lâu; nhãn "Tại quầy", "Mã QR" |
| `src/FitGym.Application/Features/Registrations/IRegistrationService.cs` | UPDATE | `CancelPendingAsync(id, employeeId, reason)` |
| `src/FitGym.Infrastructure/Features/Registrations/RegistrationService.cs` | UPDATE | Hủy: chỉ khi `ChoThanhToan` và chưa có thanh toán `ThanhCong` → đăng ký `DaHuy`, thanh toán `ThatBai` |
| `src/FitGym.Web/Features/Registrations/RegistrationsController.cs` + `Views/Registrations/Details.cshtml` | UPDATE | Nút "Hủy yêu cầu" (Quản lý) + ô lý do |
| `src/FitGym.Web/Views/Organization/Index.cshtml` | UPDATE | Mục "Thiết bị check-in": máy quét khuôn mặt · Chưa kết nối; máy quét mã · dùng máy quét USB tại quầy |
| `tests/checkin-contract.ps1` | UPDATE | Bỏ 2 dòng cấm check-in tay; thêm kiểm tra anti-forgery + `RecordManualAsync` + `RecordQrAsync` |
| `tests/training-foundation-contract.ps1` | UPDATE | Chỉ còn yêu cầu file Danh mục bài tập |
| `tests/FitGym.WebWorkflowTests/Program.cs` | UPDATE | Bỏ route `/Training/Profiles` (dòng 319) và luồng giáo án web (360–389); thêm check-in tại quầy, quét mã, hủy đăng ký chờ |
| `tests/FitGym.ApiFunctionalTests/Program.cs` | UPDATE | Test `GET /api/member/check-in-code`: mã hết hạn, sai chữ ký, quét lại đều bị từ chối |
| `tests/dashboard-refresh.test.cjs` | UPDATE | Sửa lỗi có từ trước (chuỗi "giữ nguyên") |
| `PROJECT_KNOWLEDGE_BASE.md`, `README.md` | UPDATE | Đúng hiện trạng; bỏ email cá nhân |

## Tasks

### Đợt A — Gỡ giáo án khỏi web
#### A1: Gỡ action và view giáo án, hồ sơ mục tiêu
- **Action**: xóa 8 action và 4 view liệt kê ở trên, bỏ mục menu. Giữ `ITrainingFoundationService`, `IPlanSuggestionService` và toàn bộ API.
- **Mirror**: không thêm gì mới; giữ `[Authorize]` của các action bài tập.
- **Validate**: `dotnet build`, `tests/training-foundation-contract.ps1`, `/Training/Profiles` trả về 404.

#### A2: Nguồn tạo giáo án cho app (chọn 1)
- **Phương án A (khuyên dùng)**: `POST /api/member/training-plans/suggest`, gọi `PlanSuggestionRules.Build` với hồ sơ hội viên tự nhập qua `PUT /training-profile`, giáo án có hiệu lực ngay. Màn hình app làm sau.
- **Phương án B**: chưa làm gì. Từ lúc gỡ đến khi app xong, không có giáo án mới.
- **Validate**: `FitGym.ApiFunctionalTests` thêm ca hồ sơ thiếu, ca tạo thành công, ca không tạo trùng giáo án đang áp dụng.

### Đợt B — Check-in (3 cách)
#### B1: Check-in tại quầy (cách chính hiện nay)
- **Action**: đặt ô tìm theo tên hoặc số điện thoại lên đầu trang Check-in. Hội viên đủ điều kiện có nút **Check-in**, lý do mặc định "Check-in tại quầy" (đổi được). Người không đủ điều kiện vẫn hiện, kèm lý do (hết hạn, chờ thanh toán, hồ sơ ngừng) và nút Gia hạn. Ghi bằng `RecordManualAsync`.
- **Mirror**: `MembersController.SetStatus` (POST + anti-forgery + TempData + redirect).
- **Validate**: WebWorkflowTests: check-in thành công; gói hết hạn bị từ chối; hội viên ngừng hoạt động bị từ chối.

#### B2: Check-in bằng mã QR
- **Action**:
  1. `CheckInCodeService.Issue(registrationId)` tạo mã `FG1.<chuỗi ký số>` hạn 60 giây, nonce ngẫu nhiên. `Validate(code)` kiểm chữ ký và hạn.
  2. API `GET /api/member/check-in-code`: tìm đăng ký còn hiệu lực của hội viên, trả `{ code, expiresAt }`. Không có gói hợp lệ thì trả 404 kèm lý do.
  3. Web: ô **Quét mã** luôn được focus. Máy quét USB gõ mã và Enter → `Scan` → `RecordQrAsync(registrationId, eventId = nonce)`. Unique index `MaSuKien` chặn quét lại.
  4. Nhãn phương thức "Mã QR" ở nhật ký, Tổng quan và hồ sơ hội viên.
- **Mirror**: `GateEndpoints` (protector + `ExpiresUtc`), `RecordGateEntryAsync` (idempotent theo `MaSuKien`).
- **Validate**: ApiFunctionalTests (mã hợp lệ, hết hạn, sửa 1 ký tự, quét lần 2); WebWorkflowTests (POST `Scan` ghi đúng 1 dòng `MaQR`).

#### B3: Khuôn mặt và cổng: giữ chỗ
- **Action**: không đổi logic. `/Organization` hiện mục "Máy quét khuôn mặt · Chưa kết nối". **Không** thêm khung thiết bị lên Tổng quan (`WebWorkflowTests:106` cấm).
- **Validate**: WebWorkflowTests dòng 106 vẫn qua.

#### B4: Tổng quan
- **Action**: nút "Check-in tại quầy"; nút check-in nhanh ở danh sách Vắng lâu; nhãn phương thức mới.

### Đợt C — Lỗ hổng vận hành, test, tài liệu
#### C1: Hủy đăng ký chờ thanh toán
- **Action**: Quản lý nhập lý do rồi hủy. Chặn hủy nếu đã có thanh toán `ThanhCong`. Đăng ký chuyển `DaHuy`, thanh toán chuyển `ThatBai`, trong transaction `Serializable`. Sau khi hủy, hội viên gia hạn lại được.
- **Validate**: WebWorkflowTests: hủy rồi gia hạn thành công; hủy gói đã thanh toán bị từ chối; nhân viên thường không thấy nút.

#### C2: Sửa `dashboard-refresh.test.cjs` lỗi có từ trước.

#### C3: Cập nhật `PROJECT_KNOWLEDGE_BASE.md` và `README.md`
- **Action**: 3 cách check-in, giáo án chỉ trong app, hủy đăng ký chờ; bỏ email cá nhân.

### Đợt D — Tính năng thị trường (cần migration, lập kế hoạch riêng khi tới lượt)
| # | Tính năng | Ghi chú |
|---|---|---|
| D1 | Bán hàng tại quầy | Phiếu xuất xác nhận ngay + `THANH_TOAN.MaPhieuKho`; báo cáo tách doanh thu gói và hàng |
| D2 | Bảo lưu gói | Bảng `BAO_LUU_GOI`; cộng ngày kết thúc; chặn check-in trong thời gian bảo lưu; app hiện trạng thái |
| D3 | Giảm giá khi đăng ký | Số tiền giảm + lý do; chỉ Quản lý |
| D4 | Gói theo số buổi (PT, vé lượt) | `GOI_TAP` thêm loại gói + số buổi; check-in trừ buổi |

## Validation
```powershell
dotnet build FitGym.sln
Get-ChildItem tests\*-contract.ps1 | ForEach-Object { powershell -NoProfile -ExecutionPolicy Bypass -File $_.FullName }
dotnet run --project tests/FitGym.WebWorkflowTests -p:RestoreFallbackFolders=""
dotnet run --project tests/FitGym.ApiFunctionalTests -p:RestoreFallbackFolders=""
dotnet run --project tests/FitGym.TrainingFunctionalTests -p:RestoreFallbackFolders=""
node tests/dashboard-refresh.test.cjs; node tests/registration-flow.test.cjs; node tests/registration-browser-events.test.cjs
```
Thêm: mở trình duyệt thử check-in tại quầy, dán một mã QR lấy từ API, và hủy một đăng ký chờ.

## Risks
| Risk | Likelihood | Mitigation |
|---|---|---|
| Gỡ giáo án web thì app không có giáo án mới | Cao nếu chọn B | Chọn phương án A ở A2 |
| Web và API không đọc được khóa ký của nhau khi triển khai trên 2 máy hoặc 2 tài khoản | Trung bình | Dev cùng máy thì dùng chung key ring; khi triển khai cấu hình `PersistKeysToFileSystem` chung thư mục. Ghi vào README |
| Mã QR bị chụp màn hình và dùng lại | Thấp | Hạn 60 giây + nonce một lần (`MaSuKien` unique) |
| Sửa `checkin-contract.ps1` đi ngược quyết định cũ | Thấp | Bạn đã đồng ý; thay bằng kiểm tra mới chặt hơn |
| Hủy nhầm đăng ký | Thấp | Chỉ Quản lý; bắt buộc lý do; chỉ áp dụng cho đăng ký chưa thu tiền |

## Acceptance
- [ ] Web không còn trang hoặc menu giáo án, hồ sơ mục tiêu; Danh mục bài tập vẫn hoạt động
- [ ] Lễ tân check-in tại quầy bằng 1 lần bấm; người không đủ điều kiện thấy rõ lý do
- [ ] Quét mã QR từ API ghi đúng 1 lượt `MaQR`; mã hết hạn hoặc bị dùng lại bị từ chối
- [ ] Bước đồng ý khuôn mặt, Gate API và khung "Nhận diện thất bại" giữ nguyên
- [ ] Quản lý hủy được đăng ký chờ thanh toán, sau đó gia hạn bình thường
- [ ] Toàn bộ lệnh ở mục Validation qua
- [ ] Tài liệu khớp code, không còn email cá nhân

## Còn chờ quyết định
1. A2: phương án **A** (thêm API tạo giáo án cho app) hay **B** (để sau)?
2. Duyệt kế hoạch để bắt đầu từ Đợt A.
