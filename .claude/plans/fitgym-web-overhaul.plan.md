# Plan: Đại tu web Fit_Gym (giao diện + chức năng) — v2

**Complexity**: Large (2–4 tuần, 1 người)
**Trạng thái**: chờ thực hiện. Chốt qua 7 đợt hỏi ngày 29/11/2026, rà soát lại với code cùng ngày (v2)
**Gộp với**: `.claude/plans/fitgym-sales.plan.md` (Bán hàng + kho đơn giản — dùng nguyên chi tiết kỹ thuật ở đó cho Giai đoạn 2)

## Summary
Làm lại khung web theo vai trò (nhân viên chỉ thấy việc quầy), thêm chế độ tối, gộp Check-in vào một ô, rồi bổ sung tính năng tiền theo thứ tự: bán hàng + vé ngày 30k → đăng ký một trang + khuyến mãi → sổ thu + chốt ca + nhật ký → bảo lưu → báo cáo/thiết bị. Giữ .NET 9 MVC + EF Core SQL Server + `fitgym.css`. Mỗi giai đoạn tự chạy được, có migration riêng và test xanh trước khi sang giai đoạn sau.

## Thay đổi so với v1 (kết quả rà soát)
| # | Điểm chưa hợp lý ở v1 | Bằng chứng trong code | Sửa ở v2 |
|---|---|---|---|
| 1 | Vé ngày `NgayKetThuc = hôm nay + 1` để qua ràng buộc → dùng được **2 ngày** | `RegistrationValidity.Evaluate`: hết hạn khi `endDate < today` (ngày cuối tính là còn hạn); `CK_DANG_KY_ThoiHan` bắt `NgayKetThuc > NgayBatDau` | Đổi ràng buộc thành `>=`; vé ngày `NgayKetThuc = NgayBatDau` |
| 2 | Gói tháng dư 1 ngày (không nêu) | `RegistrationTerms.Calculate` = `start.AddMonths(n)` mà ngày cuối vẫn tính còn hạn → gói 1 tháng từ 01/12 dùng tới hết 01/01 | **Người dùng đã đồng ý (29/11/2026).** Đăng ký **mới** dùng `AddMonths(n).AddDays(-1)`; dữ liệu cũ giữ nguyên. Cập nhật `RegistrationRulesTests` |
| 3 | Kế hoạch "làm" gia hạn nối tiếp | Đã có: `RenewalStartAsync` dùng ở `RenewAsync`, `RenewOnlineAsync`, quote | Chỉ **tái dùng** cho trang đăng ký một trang, không viết lại |
| 4 | Ghi check-in vé ngày bằng `TaiQuay` | Hằng số thật là `CheckInMethods.Manual = "ThuCong"` | Dùng `CheckInMethods.Manual` |
| 5 | Vé ngày lọt vào app | `/api/member/packages` và quote/renewal lấy mọi gói đang bán | Loại `MaLoai = VeNgay` khỏi API app, gia hạn và đăng ký thường |
| 6 | Khuyến mãi làm app gia hạn **lỗi** | `RenewOnlineAsync` so `ExpectedTerms.Total` với giá server; app lấy giá từ `/renewals/quote` | Áp KM ở **một chỗ** (hàm tính terms dùng chung cho quote, web, app) — quote trả giá đã giảm nên app không cần đổi; thêm trường `originalTotal`, `promotionName` (tuỳ chọn, app cũ bỏ qua được) |
| 7 | Bảo lưu đè lên gói gia hạn nối tiếp | Gia hạn nối tiếp tạo đăng ký bắt đầu ngay sau hạn cũ; cộng ngày vào gói cũ sẽ chồng ngày | Chặn bảo lưu khi đã có đăng ký nối tiếp sau nó (báo "Hãy bảo lưu gói mới nhất") |
| 8 | Một migration lớn ngay từ đầu | — | Migration **theo giai đoạn**, giai đoạn nào xong là ship được |
| 9 | Chốt ca có "mở ca tự động" + unique index — thừa | `THANH_TOAN.MaNhanVien`, `NgayThanhToan` (UTC) đã đủ để tính | Ca = khoảng từ lần chốt trước của nhân viên (hoặc 00:00 hôm nay giờ VN) tới lúc chốt. Không có nút mở ca |
| 10 | Đặt lại mật khẩu chưa đá phiên cũ | `AccountSession` kiểm SecurityStamp | Reset → `UpdateSecurityStampAsync` (đăng xuất mọi phiên) + cờ phải đổi mật khẩu |
| 11 | Khách vãng lai dùng trạng thái mới `HeThong` → app/validation lạ | `MemberStatuses` chỉ có `HoatDong`/`NgungHoatDong`; check-in yêu cầu `HoatDong` | Giữ `HoatDong`, nhận diện bằng **mã cố định trong cấu hình** (seed, lưu `MaHoiVien` vào hằng số/`DON_VI_SU_DUNG`), loại ở truy vấn HV/báo cáo/tìm kiếm; không có tài khoản app |
| 12 | Cố định 4 gói nhưng DB đã có gói khác + đăng ký cũ | FK `DANG_KY_GOI_TAP → GOI_TAP` | Migration gán `MaLoai` theo `ThoiHanThang` (1/3/12); gói khác → `NgungBan`, giữ lịch sử |
| 13 | Xuất CSV chưa tính chèn công thức | — | Ô bắt đầu bằng `= + - @` thêm `'` phía trước; UTF-8 BOM |
| 14 | Lượt vào theo giờ lẫn giờ UTC | Check-in dùng `DateTime.Now` (giờ máy), thanh toán dùng `DateTime.UtcNow` | Báo cáo lượt theo giờ dùng `ThoiGianVao` như cũ; mọi tổng tiền theo ngày đổi khoảng ngày VN → UTC trước khi lọc |
| 15 | Tỷ lệ gia hạn định nghĩa mơ hồ | — | Mẫu = đăng ký tháng/năm hết hạn trong kỳ (trừ huỷ, vé ngày, Khách vãng lai); tử = trong đó có đăng ký **đã thanh toán** của cùng HV bắt đầu trong ≤ 7 ngày sau hạn |
| 16 | Phạm vi 23 việc / 4 tuần chưa có đường cắt | — | Thêm mức ưu tiên **Phải / Nên / Có thể** |
| 17 | Vé ngày QR "check-in khi xác nhận" mà nơi xác nhận là Sổ thu | — | Xác nhận thanh toán của đăng ký `VeNgay` gọi cùng hàm ghi lượt vào; chỉ 1 lượt/vé (kiểm đã có lượt chưa) |

## Quyết định đã chốt (nguồn: người dùng)
| Mục | Quyết định |
|---|---|
| Thiết bị | Máy tính bàn/laptop, chuột + bàn phím, máy quét USB |
| Phong cách | Giữ nền sáng/sidebar tối/nhấn cam đất; **thêm chế độ tối**: nút ở thanh trên, lần đầu theo hệ điều hành, nhớ trên trình duyệt |
| Menu | **Theo vai trò**. NhanVien: Check-in, Đăng ký, Bán hàng, Hội viên, Sổ thu, Chốt ca, Báo hỏng. QuanLy: thêm Tổng quan, Gói tập & KM, Bảo lưu, Hàng hóa & kho, Thiết bị, Bài tập, Báo cáo, Tài khoản, Nhật ký, Đơn vị |
| Trang đầu | NhanVien → Check-in; QuanLy → Tổng quan |
| Tổng quan | Số liệu hôm nay + biểu đồ 7/30 ngày. Bỏ khối "sắp hết hạn"/"vắng lâu" |
| Check-in | Một ô chung (`FG1.` → quét, còn lại → tìm). Hiện số ngày còn lại + gói. Nhiều lượt/ngày. Không âm thanh |
| Hồ sơ HV | Giữ trường hiện có |
| Lọc HV | Trạng thái gói + gói tập |
| Đăng ký | Một trang; gia hạn nối tiếp |
| Gói tập | Cố định 4 gói: Vé ngày 30.000đ, 1 tháng, 3 tháng, 1 năm. Quản lý chỉ sửa giá |
| Vé ngày | Không hồ sơ, không KM, tự ghi lượt vào |
| Khuyến mãi | % theo gói + khoảng ngày; tự áp (cả app); trùng → cao nhất |
| Bảo lưu | 0/7/30 ngày cho 1 tháng/3 tháng/1 năm, 1 lần/đăng ký; nhân viên tạo, quản lý duyệt |
| Thanh toán | Sổ thu chung; cả nhân viên xác nhận QR |
| Kho | Nhân viên chỉ bán; nhập/xuất/hàng hóa: quản lý |
| Thiết bị | Nhân viên báo hỏng; quản lý ghi bảo trì |
| Báo cáo | Doanh thu theo nguồn, lượt theo giờ, tỷ lệ gia hạn, xuất CSV |
| Tài khoản | Tạo/khoá, đặt lại mật khẩu, nhật ký thao tác tiền, chốt ca (đếm tiền mặt, lưu chênh lệch) |
| Ngoài phạm vi | Nhiều cơ sở, PT, cổng thanh toán tự động, ảnh HV, âm thanh, chặn 2 lượt/ngày, xlsx |

## Patterns to Mirror
| Category | Source | Pattern |
|---|---|---|
| Kết quả nghiệp vụ | `OperationResult` / `OperationResult<T>` | `Success()/Failure(msg)` → `TempData["Success"/"Error"]` |
| Ghi nghiệp vụ | `RegistrationService.cs` | Transaction `Serializable`; `THANH_TOAN.MaYeuCau` unique chống bấm trùng |
| Tính kỳ hạn | `RegistrationTerms.Calculate`, `RenewalStartAsync` | Một chỗ tính ngày + giá; KM và vé ngày cắm vào đây |
| Quyền | `FitGymRoles` | `[Authorize(Roles = QuanLy)]` / `AllCsv`; POST có `[ValidateAntiForgeryToken]` |
| Hợp lệ gói | `RegistrationValidity.Evaluate` | Dùng chung Check-in / Hội viên / app |
| Check-in | `CheckInsController` | `FindCandidatesAsync`, `RecordManualAsync`, `RecordQrAsync`, `data-submit-once` |
| Phiên | `AccountSession` | SecurityStamp + `TrangThai == HoatDong` |
| Giao diện | `fitgym.css`, `_Icons.cshtml`, `_PlanBar.cshtml` | Token trên `:root`, icon sprite, plan-bar |
| Test | `tests/FitGym.WebWorkflowTests`, `tests/*-contract.ps1` | Web cổng 5218 trên FitGymDev có marker + dọn dữ liệu |

## Giai đoạn & Tasks
Ưu tiên: **[P]** phải có · **[N]** nên có · **[C]** có thể cắt nếu trễ.

### Giai đoạn 1 — Khung (không migration)
1. **[P] Menu theo vai trò** — `_Layout.cshtml` dùng `User.IsInRole(FitGymRoles.QuanLy)`. Controller quản lý giữ `[Authorize(Roles=QuanLy)]` (ẩn menu không phải bảo mật). Rà mọi controller: `Reports`, `Packages`, `Goods`, `WarehouseDocuments`, `Accounts`, `Organization`, `Training` → QuanLy; `Equipment` → QuanLy trừ action báo hỏng.
2. **[P] Trang đầu theo vai trò** — `HomeController.Index`: NhanVien → `/CheckIns`. Sau login và `returnUrl` rỗng cũng theo vai trò.
3. **[P] Chế độ tối** — token tối dưới `:root[data-theme="dark"]` và `@media (prefers-color-scheme: dark) { :root:not([data-theme="light"]) }`; script inline đầu `<head>` (cả `_Layout` và trang login) đặt `data-theme` trước khi vẽ; nút trong topbar, `localStorage` bọc try/catch; `aria-label` + `aria-pressed`. Cam nhấn dùng sắc sáng hơn trên nền tối (≥ 4.5:1 với chữ), kiểm plan-bar, status-pill, biểu đồ, bảng, form, alert.
4. **[P] Check-in một ô** — một form POST `Lookup(q)`: `q` bắt đầu `CheckInCodes.Prefix` → luồng quét như `Scan`; còn lại → redirect GET `Index?q=` (giữ tìm). Giữ autofocus sau mỗi lượt, `data-submit-once`. Thông báo thành công: "Đã check-in {tên} · {gói} · Còn N ngày" với N = `(NgayKetThuc.Date - today).Days + 1`; ≤ 7 ngày thêm chữ "Sắp hết hạn". Ứng viên trong danh sách cũng hiện "Còn N ngày". Giữ nhật ký vào phòng.
5. **[P] Tổng quan** — 4 thẻ hôm nay (lượt vào; doanh thu gói, dòng phụ để chỗ cho vé ngày/hàng ở GĐ2; đăng ký mới; QR chờ xác nhận) + biểu đồ tab 7/30 ngày (lượt vào, doanh thu). Bỏ ExpiringSoon/Absent khỏi model + view. Giữ `data-dashboard-snapshot`, `data-dashboard-refresh` (sửa test JS nếu đổi DOM).
6. **[P] Lọc Hội viên** — `status` = DangTap / SapHetHan (Usable và ≤ 7 ngày) / HetHan / ChuaDangKy, `packageId`; tính bằng `RegistrationValidity` với đăng ký hiện hành (`PickCurrent` đã có).
- **Validate**: build; WebWorkflowTests thêm: nhân viên GET `/` → 302 `/CheckIns`; nhân viên GET `/Reports`, `/Packages`, `/Accounts` → 403; ô chung nhận mã FG1 thật và tên; playwright sáng/tối + reload giữ chế độ.

### Giai đoạn 2 — Bán hàng + vé ngày (migration `DayPassAndFixedPackages`)
7. **[P]** Toàn bộ `fitgym-sales.plan.md`. Điều chỉnh quyền: Nhập/Xuất/Hàng hóa → QuanLy; `/Sales` cả hai vai trò.
8. **[P] Migration**:
   - `GOI_TAP.ThoiHanNgay int NULL`, `GOI_TAP.MaLoai nvarchar(16) NULL` + unique filtered (`MaLoai IS NOT NULL`); `CK_GOI_TAP_ThoiHan` → `[ThoiHanThang] > 0 OR [ThoiHanNgay] > 0` (cho phép `ThoiHanThang = 0` với vé ngày).
   - `CK_DANG_KY_ThoiHan` → `[NgayKetThuc] >= [NgayBatDau]`.
   - Gán `MaLoai` Thang1/Thang3/Nam1 cho gói đang bán có `ThoiHanThang` 1/3/12 (mỗi loại lấy 1 gói, còn lại `NgungBan`); thêm gói "Vé ngày" (`ThoiHanNgay = 1`, 30.000đ, `VeNgay`).
   - Seed HV "Khách vãng lai" (`HoatDong`, không tài khoản), lưu id vào `DON_VI_SU_DUNG.MaKhachVangLai` (bảng 1 dòng sẵn có).
9. **[P] Kỳ hạn** — `RegistrationTerms.Calculate` nhận gói (tháng hoặc ngày): tháng → `AddMonths(n).AddDays(-1)`, ngày → `AddDays(n-1)`. Cập nhật `RegistrationRulesTests` + các test kỳ vọng ngày kết thúc cũ.
10. **[P] Vé ngày** — `IRegistrationService.SellDayPassAsync(employeeId, method, requestKey)` Serializable: đăng ký cho Khách vãng lai, gói VeNgay, hôm nay → hôm nay, `THANH_TOAN`. Tiền mặt → `ThanhCong` + `LICH_SU_CHECKIN` (`CheckInMethods.Manual`). QR → `ChoThanhToan`; khi xác nhận (ở Sổ thu hoặc chi tiết) → ghi lượt vào nếu chưa có. Nút "Vé ngày" ở Check-in và POS.
11. **[P] Loại vé ngày + Khách vãng lai** khỏi: `/api/member/packages`, quote/renewal, đăng ký thường, danh sách/tìm HV, ứng viên check-in, số "HV đang tập". Nhật ký vào phòng vẫn hiện "Khách vãng lai".
- **Validate**: WarehouseFunctionalTests theo plan bán hàng; test vé ngày: tiền mặt → 1 đăng ký + 1 thanh toán + 1 lượt; trùng `requestKey` không nhân đôi; hôm sau Expired; QR xác nhận 2 lần chỉ 1 lượt; API packages không có VeNgay; gói 1 tháng từ 01/12 hết hạn 31/12.

### Giai đoạn 3 — Đăng ký một trang + gói + khuyến mãi (migration `Promotions`)
12. **[P] Đăng ký một trang** — thay wizard `Registrations/Create*`: tìm HV hoặc tạo nhanh (họ tên, SĐT) → 3 gói → ngày bắt đầu (mặc định `RenewalStartAsync` nếu còn gói, ngược lại hôm nay) → tóm tắt giá gốc/KM/thành tiền (xem trước bằng GET, server tính) → phương thức → "Thu tiền". Giữ `ConfirmedTerms` chống đổi giá giữa chừng. `Renew` mở cùng trang với HV chọn sẵn.
13. **[P] Gói tập** — danh sách 4 gói, chỉ sửa giá (QuanLy). Bỏ tạo/ngừng gói; sửa contract test liên quan.
14. **[N] Khuyến mãi** — bảng `KHUYEN_MAI(MaKhuyenMai, TenKhuyenMai, MaGoiTap, PhanTramGiam 1–100, NgayBatDau, NgayKetThuc, TrangThai)`, `DANG_KY_GOI_TAP.GiaGoc NULL`, `MaKhuyenMai NULL`. Tab trong trang Gói tập. KM hiệu lực theo **ngày đăng ký** (hôm nay), không theo ngày bắt đầu gói. Áp trong hàm tính terms dùng chung → quote app, `RenewOnlineAsync`, web cùng giá. Làm tròn tiền về đơn vị đồng. Quote API thêm `originalTotal`, `promotionName` (tuỳ chọn).
- **Validate**: 2 KM trùng → cao nhất; KM hết hạn / gói khác không áp; vé ngày không áp; app quote = giá web; gia hạn khi còn hạn bắt đầu hạn cũ + 1; sửa giá không đổi đăng ký cũ.

### Giai đoạn 4 — Sổ thu + chốt ca + nhật ký + mật khẩu (migration `ShiftsAndAudit`)
15. **[P] Sổ thu chung** — `PaymentsController.Index`: gói / vé ngày / bán hàng; lọc ngày (giờ VN → UTC)/phương thức/trạng thái/nguồn; QR chờ ghim đầu, nút xác nhận cho cả hai vai trò (gói → luồng hiện có; đơn bán → `ConfirmSalePaymentAsync`; vé ngày → + ghi lượt).
16. **[N] Chốt ca** — bảng `CA_LAM(MaCa, MaNhanVien, TuLuc, DenLuc, TienMatHeThong, TienMatThucDem, ChenhLech, QrHeThong, GhiChu)`. `TuLuc` = `DenLuc` lần chốt trước của nhân viên, hoặc 00:00 hôm nay giờ VN. Tổng = `THANH_TOAN ThanhCong` có `MaNhanVien` = mình trong `[TuLuc, DenLuc)`. Ghi chú: QR tính theo người tạo thanh toán. Nhân viên chỉ thấy ca mình; QuanLy xem tất cả.
17. **[N] Nhật ký** — bảng `NHAT_KY_THAO_TAC(MaNhatKy, MaTaiKhoan, ThoiGian, HanhDong, DoiTuong, MaDoiTuong, ChiTiet)`; `IAuditLog.Add(...)` thêm vào cùng `SaveChanges`/transaction của thao tác. Ghi: xác nhận/huỷ thanh toán, huỷ đăng ký, bán/huỷ đơn, xuất kho, sửa giá gói/hàng, duyệt/từ chối bảo lưu, chốt ca, khoá/mở/đặt lại mật khẩu. Trang `/AuditLog` (QuanLy) lọc ngày/người/hành động.
18. **[N] Đặt lại mật khẩu** — QuanLy: sinh mật khẩu tạm (hiện 1 lần, không lưu log), `UpdateSecurityStampAsync`, đặt cờ `PhaiDoiMatKhau` trên user Identity; filter toàn cục chuyển user có cờ tới trang đổi mật khẩu. Không cho tự reset chính mình qua đây.
- **Validate**: chốt ca đúng tổng tiền mặt theo người + khung giờ, biên nửa đêm giờ VN; nhân viên không xem ca người khác; mỗi thao tác tiền đúng 1 dòng nhật ký; sau reset phiên cũ bị đăng xuất và phải đổi mật khẩu.

### Giai đoạn 5 — Bảo lưu (migration `Freezes`)
19. **[N]** Bảng `BAO_LUU(MaBaoLuu, MaDangKy, SoNgay, NgayBatDau, LyDo, TrangThai ChoDuyet/DaDuyet/TuChoi, MaNguoiTao, MaNguoiDuyet, NgayDuyet)`, unique filtered `MaDangKy` với trạng thái ≠ TuChoi (bị từ chối được gửi lại).
20. **[N]** `RequestAsync` (cả hai vai trò): gói 3 tháng ≤ 7, 1 năm ≤ 30, 1 tháng/vé ngày → từ chối; đăng ký đã thanh toán, `NgayBatDau` bảo lưu ∈ [hôm nay, `NgayKetThuc`]; **không có đăng ký nối tiếp sau nó**. `ApproveAsync`/`RejectAsync` (QuanLy, Serializable, kiểm lại điều kiện): duyệt → `NgayKetThuc += SoNgay`, ghi nhật ký.
21. **[N]** Chặn check-in trong `[NgayBatDau, NgayBatDau + SoNgay - 1]` của bảo lưu đã duyệt: thêm kết quả `Frozen` trong `CheckInService.ValidateEligibilityAsync` và `FindCandidatesAsync` ("Đang bảo lưu đến dd/MM"); app QR cũng bị chặn qua cùng hàm.
22. **[N]** Giao diện: nút "Bảo lưu" ở chi tiết đăng ký; `/Freezes` (QuanLy) chờ duyệt; số chờ duyệt trên Tổng quan.
- **Validate**: giới hạn ngày, 1 lần, có gói nối tiếp → chặn, duyệt cộng ngày, check-in bị chặn đúng khoảng, nhân viên không duyệt được.

### Giai đoạn 6 — Báo cáo, thiết bị, hoàn thiện (không migration)
23. **[N] Báo cáo** — doanh thu theo nguồn × phương thức × ngày/tháng; tỷ lệ gia hạn (định nghĩa ở mục 15 bảng trên); **[C]** lượt vào theo giờ 0–23. Giữ `data-revenue` (doanh thu gói) cho test cũ.
24. **[C] Xuất CSV** — một helper `CsvResult` (UTF-8 BOM, `;`/`,` theo cấu hình, chống chèn công thức) dùng cho Hội viên, Sổ thu, Báo cáo.
25. **[C] Thiết bị** — nhân viên "Báo hỏng" (mô tả) → trạng thái "Cần sửa" + dòng `LICH_SU_BAO_TRI` chi phí 0 ghi người báo; QuanLy ghi bảo trì, đổi trạng thái.
26. **[P] Tài liệu & contract** — `PROJECT_KNOWLEDGE_BASE.md` (vai trò, kỳ hạn mới, vé ngày, KM, bảo lưu, ca, nhật ký, sổ thu), `tests/*-contract.ps1`.
27. **[P] Rà soát cuối** — playwright-cli mọi luồng × 2 vai trò × sáng/tối, 1366×768 và 1920×1080.

Đường cắt nếu trễ: bỏ [C] trước, rồi bảo lưu (GĐ5), rồi nhật ký/mật khẩu. [P] là bản tối thiểu để bảo vệ đồ án.

## Files to Change (chính)
| File | Action | Why |
|---|---|---|
| `src/FitGym.Infrastructure/Persistence/FitGymDbContext.cs` + 4 migration (GĐ2–5) | UPDATE/CREATE | Ràng buộc, bảng, seed |
| `src/FitGym.Application/Models/GymEntities.cs` | UPDATE | Entity mới |
| `src/FitGym.Application/Features/Registrations/RegistrationTerms.cs` | UPDATE | Ngày cuối, vé ngày, KM |
| `src/FitGym.Application/Features/{Promotions,Freezes,Shifts,Audit}/I*.cs` | CREATE | Interface + hằng số |
| `src/FitGym.Infrastructure/Features/{Promotions,Freezes,Shifts,Audit}/*Service.cs` | CREATE | Nghiệp vụ |
| `src/FitGym.Infrastructure/Features/Registrations/RegistrationService.cs` | UPDATE | Vé ngày, KM, nhật ký |
| `src/FitGym.Infrastructure/Features/CheckIns/CheckInService.cs` | UPDATE | Chặn bảo lưu, lượt vé ngày |
| `src/FitGym.Infrastructure/Features/Warehouse/WarehouseService.cs` | UPDATE | Theo plan bán hàng |
| `src/FitGym.Infrastructure/Features/Reports/ReportService.cs` | UPDATE | Báo cáo mới |
| `src/FitGym.Api/Features/Member/MemberEndpoints.cs` | UPDATE | Loại vé ngày; quote có KM |
| `src/FitGym.Web/Views/Shared/_Layout.cshtml`, `Views/Account/Login.cshtml`, `wwwroot/css/fitgym.css`, `wwwroot/js/operations.js` | UPDATE | Menu vai trò, chế độ tối |
| `src/FitGym.Web/Features/CheckIns/*`, `Views/CheckIns/Index.cshtml` | UPDATE | Một ô, ngày còn lại, vé ngày |
| `src/FitGym.Web/Controllers/HomeController.cs`, `Views/Home/*` | UPDATE | Tổng quan, redirect |
| `src/FitGym.Web/Features/{Members,Registrations,Packages,Payments,Reports,Equipment,Accounts}/*` + Views | UPDATE | Theo giai đoạn |
| `src/FitGym.Web/Features/{Sales,Promotions,Freezes,Shifts,AuditLog}/*` + Views | CREATE | Trang mới |
| `tests/FitGym.*Tests`, `tests/*-contract.ps1`, `tests/*.test.cjs` | UPDATE/CREATE | Test mỗi giai đoạn |
| `PROJECT_KNOWLEDGE_BASE.md` | UPDATE | Tài liệu |

## Validation (mỗi giai đoạn)
```powershell
dotnet build FitGym.sln -p:RestoreFallbackFolders=""
dotnet ef database update --project src/FitGym.Infrastructure --startup-project src/FitGym.Web
dotnet run --project tests/FitGym.WebWorkflowTests -p:RestoreFallbackFolders=""
dotnet run --project tests/FitGym.ApiFunctionalTests -p:RestoreFallbackFolders=""
dotnet run --project tests/FitGym.WarehouseFunctionalTests -p:RestoreFallbackFolders=""
dotnet run --project tests/FitGym.ReportsFunctionalTests -p:RestoreFallbackFolders=""
dotnet run --project tests/FitGym.RegistrationRulesTests -p:RestoreFallbackFolders=""
Get-ChildItem tests\*-contract.ps1 | % { powershell -NoProfile -ExecutionPolicy Bypass -File $_.FullName }
Get-ChildItem tests\*.test.cjs | % { node $_.FullName }
```
Nhớ: đổi `.cshtml` phải build lại + khởi động lại preview. Sao lưu `FitGymDev` trước mỗi migration. Tài khoản test ở `.claude/test-admin.local.json` (không in mật khẩu). Chạy `flutter test` sau GĐ2–3 vì API app đổi.

## Risks
| Risk | Likelihood | Mitigation |
|---|---|---|
| Đổi ngày cuối gói làm lệch test/kỳ vọng cũ | High | Chỉ áp cho đăng ký mới; cập nhật test có chủ đích; ghi vào tài liệu |
| Khách vãng lai lẫn vào thống kê/tìm kiếm | Medium | Một hàm lọc dùng chung `ExcludeWalkIn()`; test |
| App gia hạn lệch giá khi có KM | Medium | Một hàm tính terms; test quote = giá ghi nhận |
| Bảo lưu chồng gói nối tiếp | Medium | Chặn khi có gói sau; kiểm lại lúc duyệt |
| Nhân viên vào trang quản lý qua URL | Low | `[Authorize(Roles=QuanLy)]` + test 403 |
| Chế độ tối thiếu tương phản / nháy | Medium | Script trong `<head>`; kiểm 4.5:1 |
| Lệch ngày do UTC (thanh toán) vs giờ máy (check-in) | Medium | Đổi khoảng ngày VN → UTC khi lọc tiền; test biên nửa đêm |
| Phạm vi lớn so với 4 tuần | High | Ưu tiên P/N/C, mỗi giai đoạn ship được |

## Acceptance
- [ ] Nhân viên vào thẳng Check-in, chỉ thấy menu quầy; URL quản lý trả 403
- [ ] Chế độ tối theo máy, nút chuyển nhớ lựa chọn, không nháy, cả trang login
- [ ] Check-in một ô xử lý mã `FG1.` lẫn tên/SĐT, hiện số ngày còn lại đúng (ngày cuối tính còn hạn)
- [ ] Bán hàng + vé ngày 30k dùng đúng 1 ngày, tiền mặt tự check-in, không xuất hiện trên app
- [ ] Đăng ký một trang, gia hạn nối tiếp, KM cao nhất tự áp và app quote cùng giá
- [ ] Sổ thu chung + xác nhận QR; chốt ca có chênh lệch; nhật ký thao tác tiền
- [ ] Bảo lưu nhân viên tạo / quản lý duyệt, chặn check-in đúng khoảng, không chồng gói nối tiếp
- [ ] Báo cáo doanh thu theo nguồn, tỷ lệ gia hạn (+ lượt theo giờ, CSV nếu kịp)
- [ ] Toàn bộ test + contract + flutter test xanh; playwright 2 vai trò × sáng/tối
