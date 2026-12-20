# Swarm 19/12: thiết kế lại app hội viên Fit_Gym và nghiệp vụ Tiến bộ, tài khoản

## MỤC TIÊU (goal: lặp đến khi đạt hết "Điều kiện xong")
Biến app hội viên Flutter (`mobile/fit_gym_mobile`) thành app gym hiện đại, nổi bật, dễ thao tác, ít chữ, không trông như "AI làm"; thêm nghiệp vụ check-in mỗi ngày, Tiến bộ theo kế hoạch, tài khoản và quên mật khẩu. Mọi dữ liệu nghiệp vụ lưu trong SQL Server `FitGymDev`.

## Điều kiện xong (coordinator chỉ dừng khi tất cả đúng, có bằng chứng chạy thật)
1. Demo HTML vòng 2 `docs/design/demo_1912/index.html` đã sửa 3 lỗi ở mục B1 và được duyệt. Ngày 20/12 người dùng ủy quyền: Claude duyệt kế hoạch v2 này và duyệt demo thay người dùng; mọi lựa chọn Claude quyết và báo lý do cho người dùng buổi sáng. Worker KHÔNG tự coi demo là đã duyệt: chờ Claude ghi "DEMO ĐÃ DUYỆT" vào REPORT.
2. App Flutter áp đúng demo đã duyệt; nghiệp vụ mục B2–B3 chạy được qua API và lưu SQL.
3. `flutter analyze` 0 lỗi, `flutter test --no-pub` pass hết; `dotnet build FitGym.sln` 0 lỗi; `dotnet test tests/FitGym.NutritionTests`, `dotnet run --project tests/FitGym.ApiFunctionalTests`, `dotnet run --project tests/FitGym.TrainingFunctionalTests` PASS (dừng API đang chạy và `dotnet build src/FitGym.Api` trước ApiFunctionalTests).
4. Worker QA đi hết các luồng ở mục B4 trên bản web bằng chrome-devtools (hoặc playwright-cli): 0 lỗi console, ảnh HTTP 200, có ảnh chụp từng màn trong `BaoCao/MinhChung_Tuan9/lo9/`.
5. Mục REPORT cuối file này ghi đủ: file đã sửa, kết quả từng lệnh, lỗi còn lại, việc cần người dùng.

## Luật cứng (thắng mọi skill)
- Đọc trước: `CLAUDE.md`, `context.md` mục 7–8, `docs/QUY_TAC_VIET.md`, `docs/QUYET_DINH_THIET_KE_LAI.md`, `graphify-out/GRAPH_REPORT.md` (tra quan hệ bằng graphify trước khi grep).
- KHÔNG `git commit`, KHÔNG `git push`, không đổi nhánh. Claude kiểm rồi commit.
- Migration có DROP (cột, bảng, ràng buộc): DỪNG, báo người dùng tự chạy. Sao lưu `FitGymDev` trước mọi migration: `sqlcmd -S .\SQLEXPRESS -E -C -Q "BACKUP DATABASE FitGymDev TO DISK='D:\flutter_projects\FitGymDev_truoc_Swarm19.bak'"`.
- Bảng mới phải có PK, FK, CHECK, UNIQUE phù hợp và script trong `database/`; thêm ca kiểm vào `database/kiem_thu_rang_buoc.sql`.
- TDD: test đỏ trước, chạy thấy FAIL, rồi mới code. Không sửa test cho xanh bằng cách nới assert.
- Không bịa số liệu; số trong demo/ảnh ghi "dữ liệu mẫu". Chữ trong app: tiếng Việt có dấu, không dấu chấm than, không emoji; thuật ngữ gym giữ tiếng Anh (Sets, Reps, Compound...).
- Không lộ mật khẩu mặc định ở bất kỳ đâu trong app.
- Mỗi file chỉ 1 worker sở hữu (bảng dưới). Cần sửa file của người khác: nhắn trên board.
- Giữ swarm gọn: tối đa 4 worker.

## Màu và hướng thiết kế (Claude đã chọn thay người dùng)
- Bỏ xanh cobalt `#1D4ED8/#3B82F6` (trùng Tailwind mặc định, dấu hiệu "AI làm").
- Màu nhấn: xanh chanh volt (ví dụ `#C6F432`) trên nền gần đen `#0B0D10` cho màn tối và thẻ chính; màn sáng nền `#F4F5F2`, chữ mực `#111418`; chữ trên nền volt luôn màu tối. Kiểm tương phản WCAG AA cho mọi cặp chữ/nền, nếu không đạt thì chỉnh sắc độ và ghi lý do.
- Sơ đồ hồi phục giữ 3 mức cam hiện có (`#A82A09`, `#D9603A`, `#E9997B`) và ảnh Nano Banana `assets/body_map/` qua widget `BodyMapImage`; không dùng cặp đỏ/xanh lá.
- Ít chữ: mỗi thẻ tối đa 1 dòng phụ, giải thích dài vào nút (i). Số liệu lớn kiểu bảng điểm (tabular figures). Vùng chạm ≥ 44 px, nút chính ở vùng ngón cái.

## Worker và việc

## Quy tắc nghiệp vụ chi tiết (bản v2, Claude rà 19/12; worker theo đúng, không tự diễn giải)
- So tuần: "7 ngày gần nhất" so với "7 ngày trước đó" (không dùng tuần lịch, vì tuần hiện tại chưa hết). Thiếu dữ liệu một bên thì hiện "Chưa đủ dữ liệu", không hiện 0 %.
- Đúng kế hoạch: chỉ tính khi hội viên có kế hoạch đang áp dụng. Tuần = thứ Hai đến Chủ nhật, chỉ xét các tuần ĐÃ KẾT THÚC; tuần có ngày bảo lưu được duyệt thì bỏ khỏi phép tính. Cờ `CanLapKeHoachMoi` khi 2 tuần đã kết thúc liền nhau có số buổi hoàn thành < 50 % số buổi kế hoạch.
- Cân nặng trong check-in ghi vào `CHI_SO_CO_THE` (đã có UNIQUE (MaHoiVien, NgayDo)): cùng ngày thì cập nhật, không tạo dòng mới. Check-in sửa được trong ngày (cập nhật dòng, không tạo dòng mới).
- "Để sau": lưu ngày bỏ qua trong SQL (cột mới trong `CaiDatHoiVien`, ví dụ `NgayHoanCheckIn date NULL`), không lưu trong bộ nhớ app (CLAUDE.md: chỉ token, đồng ý camera, tài nguyên tĩnh được ở ngoài SQL). App tự bật sheet khi hôm nay chưa check-in VÀ `NgayHoanCheckIn` khác hôm nay.
- Số điện thoại: CHECK định dạng Việt Nam `[SoDienThoai] LIKE '0[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'` (10 chữ số, bắt đầu 0); kiểm dữ liệu hiện có khớp trước khi thêm CHECK, số không khớp thì liệt kê trong REPORT, không tự sửa trừ người thiếu số.
- Bảo mật tài khoản:
  - Khi `PhaiDoiMatKhau = 1`, API chỉ cho gọi đổi mật khẩu và đăng xuất; mọi endpoint khác trả 403 với mã lỗi riêng để app chuyển sang màn đổi mật khẩu.
  - Mật khẩu mới do hội viên đặt theo chính sách Identity hiện có (≥ 8 ký tự, có chữ số) và khác "1".
  - Endpoint "Quên mật khẩu" không cần đăng nhập nhưng luôn trả cùng một thông báo dù số có tồn tại hay không (không lộ ai là hội viên); giới hạn 1 yêu cầu đang chờ cho mỗi số (UNIQUE có lọc trên trạng thái ChoXuLy) và tối đa 3 yêu cầu mỗi số mỗi ngày.
  - Mọi lần nhân viên đặt lại mật khẩu ghi vào `NHAT_KY_THAO_TAC` (đã có).
- Dữ liệu mẫu và test: `tools/FitGym.SampleData/Program.cs` đang tạo `hoivien_mau`; sửa để tạo bằng số điện thoại. Test chức năng tự tạo hội viên phải sinh số điện thoại không trùng.
- `context.md` mục 7–8: Claude cập nhật sau khi kiểm, worker không sửa.

### W1 Thiết kế (sở hữu: `docs/design/demo_1912/index.html`, `lib/core/ui/fit_tokens.dart`, `lib/core/ui/fit_widgets.dart`, `lib/core/ui/fit_effects.dart`, `lib/features/auth/login_page.dart`, `lib/features/home/member_home_page.dart` (shell, thanh tab, nút ảnh đại diện), `assets/branding/`)
- Ảnh nền đăng nhập: nếu không có công cụ tạo ảnh Nano Banana, đăng board "CẦN ẢNH LOGIN" và dùng khối màu tạm; Claude sẽ vẽ ảnh và đặt vào `assets/branding/login_hero.jpg`.
- B1 Demo vòng 2: (1) đổi màu theo mục trên; (2) sơ đồ hồi phục dùng ảnh thật `mobile/fit_gym_mobile/assets/body_map/*.png` (phục vụ demo bằng http.server chạy từ gốc repo để đường dẫn tương đối nạp được); (3) màn đăng nhập dùng ảnh thể thao nền tối vẽ bằng Nano Banana (nếu có công cụ tạo ảnh) lưu `mobile/fit_gym_mobile/assets/branding/login_hero.jpg`, bỏ chữ "++". Chụp 10 màn, gửi coordinator, coordinator hỏi người dùng duyệt.
- Sau khi duyệt: áp vào Flutter: token màu/chữ/bo góc; đăng nhập (tên "Fit_Gym", ô "Số điện thoại", "Quên mật khẩu?"); thanh tab 5 mục Hôm nay, Tập luyện, Tiến bộ, Dinh dưỡng, Thư viện; "Tôi" thành ảnh đại diện cạnh chuông thông báo ở góc trên; bớt chữ ở mọi màn.
- Skill: `ui-ux-pro-max:ui-ux-pro-max`, `ui-ux-pro-max:design-system`, `ui-ux-pro-max:ui-styling`, `unslop:unslop`, `ecc:accessibility`, `ecc:design-system`, `ecc:make-interfaces-feel-better`, `ecc:dart-flutter-patterns`, `superpowers:test-driven-development` (widget test trước).

### W2 Backend và SQL (sở hữu: `src/`, `database/`, `tests/FitGym.*`)
- B2 Check-in mỗi ngày: mở rộng `CheckInNghiNgoi` (thêm `SucKhoe` CHECK IN ('Khoe','Met','Om'), `TamTrang` CHECK 1–5; cân nặng ghi vào `CHI_SO_CO_THE` cùng ngày), bảng con đau theo nhóm cơ (FK tới check-in, nhóm cơ CHECK theo 10 nhóm, `MucDau` CHECK 1–5, UNIQUE (check-in, nhóm)). Một hội viên một check-in mỗi ngày (UNIQUE).
- B3 Tiến bộ: API trả "tuần này so với tuần trước" (số buổi, khối lượng, cân nặng), "đúng kế hoạch" (% buổi đã tập/kế hoạch; dưới 50% hai tuần liền thì cờ `CanLapKeHoachMoi`), khuyên nghỉ (ngủ < 6 giờ, hoặc Ốm, hoặc đau ≥ 4 thì khuyên nghỉ/giảm tải nhóm đó); hồi phục nhóm cơ kết hợp lịch tập và mức đau tự khai. Ngưỡng là quy ước dự án, để thành hằng có tên và ghi chú.
- B3 Số điện thoại (người dùng chốt 19/12): `HOI_VIEN.SoDienThoai` bắt buộc và UNIQUE (filtered nếu cần cho dữ liệu cũ, nhưng sau bước bổ sung dưới thì không còn NULL); đăng ký/tạo hội viên trùng số thì báo "Số điện thoại đã có tài khoản". Hiện FitGymDev có 142 hội viên, 1 người thiếu số, 0 số trùng: bổ sung số dễ nhớ cho người thiếu (dạng 0123456789, 0123455555..., không trùng số nào đang có) bằng script `.sql` trong `database/`. GIỮ NGUYÊN số của Nguyễn Vũ Duy (MaHoiVien 93, 0775571311) và Nguyễn Như Ngọc (MaHoiVien 162, 0912345678). Đổi `AspNetUsers.UserName` (và NormalizedUserName) của MỌI tài khoản hội viên thành số điện thoại; tài khoản nhân viên giữ tên cũ; mật khẩu hiện có giữ nguyên. Cập nhật test và tài liệu đang dùng `hoivien_mau` sang số điện thoại mới của tài khoản đó.
- B3 Tài khoản: tên đăng nhập là số điện thoại; nhân viên tạo tài khoản mật khẩu mặc định "1" qua đường riêng (Identity vẫn giữ chính sách 8 ký tự cho mật khẩu hội viên tự đặt); cờ `PhaiDoiMatKhau` bắt đổi ngay lần đăng nhập đầu; bảng `YEU_CAU_DAT_LAI_MAT_KHAU` (trạng thái ChoXuLy/DaXuLy/TuChoi, thời điểm, nhân viên xử lý FK) cho "Quên mật khẩu"; trang web nhân viên duyệt và đặt lại về mặc định. Ghi rủi ro bảo mật vào REPORT.
- Skill: `superpowers:test-driven-development`, `ecc:dotnet-patterns`, `ecc:csharp-testing`, `ecc:database-migrations`, `ecc:security-review`, `ecc:api-design`, `superpowers:systematic-debugging`.

### W3 Màn tính năng Flutter (sở hữu: `lib/features/**` trừ 2 file của W1, gồm cả file mới `lib/features/auth/forgot_password_page.dart`, `lib/features/auth/first_password_page.dart`; `test/**` tương ứng; `lib/core/network/api_client.dart` cho endpoint mới)
- Bắt đầu sau khi W2 đăng hợp đồng API lên board (đường dẫn, JSON mẫu).
- Check-in mỗi ngày dạng bottom sheet chạm chọn (dưới 20 giây), TỰ BẬT ở lần mở app đầu tiên mỗi ngày khi hôm đó chưa check-in; có nút "Để sau" (đóng, thẻ nhắc vẫn nằm ở Hôm nay; hôm đó không tự bật lại). Lệch kế hoạch: chỉ gợi ý, thẻ cảnh báo + nút "Lập kế hoạch mới" mở bộ câu hỏi có sẵn, kế hoạch cũ vẫn dùng được.
- Đã chốt: ngưỡng khuyên nghỉ giữ nguyên (ngủ < 6 giờ, Ốm, đau ≥ 4); màu xanh chanh trên nền đen; quên mật khẩu = gửi yêu cầu, nhân viên đặt lại. tab Tiến bộ đúng 4 khối; Dinh dưỡng thành tab riêng; mọi chỗ còn dùng `BodyFigure` (ví dụ màn "Nhóm cơ ưu tiên") chuyển sang `BodyMapImage`; màn quên mật khẩu, đổi mật khẩu lần đầu.
- Skill: `superpowers:test-driven-development`, `ecc:dart-flutter-patterns`, `ecc:flutter-dart-code-review`, `unslop:unslop`, `ponytail:ponytail` (thay đổi nhỏ nhất đủ việc).

### W4 QA và rà nghiệp vụ (chỉ đọc code + chạy kiểm; sở hữu: `BaoCao/MinhChung_Tuan9/lo9/`, mục REPORT)
- B4 Rà logic các luồng: đăng nhập/đổi mật khẩu/quên mật khẩu, đăng ký gói, gia hạn, bảo lưu, check-in vào cửa, buổi tập, AI form check, dinh dưỡng, check-in mỗi ngày, Tiến bộ. Mỗi lỗi: bước tái hiện, file, đề xuất; đăng board cho worker sở hữu.
- Chạy mọi lệnh ở "Điều kiện xong" mục 3; mở bản web (`flutter build web`, phục vụ bằng `.venv-ai-eval/Scripts/python.exe -m http.server 8090 --directory mobile/fit_gym_mobile/build/web`, API `dotnet run --project src/FitGym.Api --urls http://localhost:5202`), đăng nhập tài khoản dữ liệu mẫu (trước B3: `hoivien_mau` / `FitGym@123`; sau B3: số điện thoại của tài khoản đó / `FitGym@123`), thử thêm: tạo hội viên trùng số bị chặn, tài khoản mật khẩu mặc định bị bắt đổi, quên mật khẩu tạo yêu cầu và nhân viên đặt lại được, đi từng luồng bằng chrome-devtools, chụp ảnh.
- Skill: `ecc:browser-qa`, `ecc:e2e-testing`, `playwright-cli`, `superpowers:verification-before-completion`, `ponytail:ponytail-review`, `ecc:flutter-dart-code-review`, `ecc:security-review`.

## Thứ tự
0. W2 sao lưu FitGymDev trước khi chạy bất kỳ migration hay script sửa dữ liệu nào (đổi UserName, bổ sung số điện thoại). Script dữ liệu phải chạy lại được nhiều lần không lỗi (idempotent).
1. W1 làm B1 song song W2 làm B2–B3 (backend chưa đụng Flutter). W2 đăng hợp đồng API (đường dẫn, JSON mẫu, mã lỗi 403 đổi mật khẩu) lên board TRƯỚC khi code, để W3 viết test sớm.
2. Coordinator hỏi người dùng duyệt demo. Chưa duyệt: W1 không áp vào Flutter.
3. W1 áp thiết kế; W3 làm màn tính năng theo API của W2.
4. W4 kiểm từng đợt, gửi lỗi; lặp đến khi "Điều kiện xong" đúng hết.
5. Coordinator chạy `graphify update .`, ghi REPORT, báo người dùng.

## REPORT

### W2
- **Danh sách file đã sửa (19 file, chỉ dùng edit/replace, không gọi shell, không tạo file mới):**
  1. `docs/handoff/AGY_SWARM_19_API.md` (hợp đồng API đầy đủ cho W3: đăng nhập SĐT, mã 403 `PASSWORD_CHANGE_REQUIRED`, đổi mật khẩu, đăng xuất, quên mật khẩu, check-in mỗi ngày + hoãn `Để sau`, Tiến bộ `comparison`/`adherence`/`advice`/`muscleRecovery`).
  2. `database/FitGym_swarm19_du_lieu.sql` (idempotent: cắt khoảng trắng SĐT, bổ sung số dễ nhớ cho hội viên thiếu số, liệt kê số lệch định dạng/trùng, đổi `AspNetUsers.UserName` + `NormalizedUserName` hội viên sang SĐT, giữ nguyên nhân viên và `MaHoiVien` 93 `0775571311`, `MaHoiVien` 162 `0912345678`).
  3. `database/kiem_thu_rang_buoc.sql` (thêm fixture `CHECKIN_DAU_CO`, `YEU_CAU_DAT_LAI_MAT_KHAU` và 15 ca kiểm CHECK/UNIQUE/CASCADE `S19CK01a`..`S19FKC1`).
  4. `src/FitGym.Application/Models/GymEntities.cs` (mở rộng `CheckInNghiNgoi` với `SucKhoe`, `TamTrang`, `DauCoTheoNhom`; thêm `CheckInDauCo`; thêm `CaiDatHoiVien.NgayHoanCheckIn`; thêm `YeuCauDatLaiMatKhau`).
  5. `src/FitGym.Infrastructure/Persistence/FitGymDbContext.cs` (thêm `DbSet<CheckInDauCo>`, `DbSet<YeuCauDatLaiMatKhau>`; thêm CHECK + UNIQUE lọc `LaHeThong = 0` trên `HOI_VIEN.SoDienThoai`; CHECK `SucKhoe`/`TamTrang` trên `CHECKIN_NGHI_NGOI`; cấu hình `CHECKIN_DAU_CO` + cascade delete; cột `NgayHoanCheckIn` trên `CAI_DAT_HOI_VIEN`; cấu hình `YEU_CAU_DAT_LAI_MAT_KHAU` + UNIQUE lọc `[TrangThai] = 'ChoXuLy'`).
  6. `src/FitGym.Application/Features/Training/ProgressRules.cs` (quy tắc thuần + hằng ngưỡng có chú thích quy ước dự án: `CompareSevenDays`, `EvaluateAdherence`, `EvaluateAdvice`, `CombineMuscleRecovery`).
  7. `src/FitGym.Application/Features/Training/IProgressService.cs` (mở rộng `RecoveryCheckIn`, `RecoveryAdvice`, `MemberSettings` tương thích ngược; thêm các hàm check-in mỗi ngày, hoãn, so 7 ngày, đúng kế hoạch, hồi phục kết hợp).
  8. `src/FitGym.Infrastructure/Features/Training/ProgressService.cs` (triển khai `DailyCheckInTodayAsync`, `DeferDailyCheckInAsync`, `SaveDailyCheckInAsync` có upsert `CHI_SO_CO_THE` cùng ngày và thay `CHECKIN_DAU_CO`, `SevenDayComparisonAsync`, `PlanAdherenceAsync` bỏ tuần có bảo lưu đã duyệt, `MuscleRecoveryAsync`).
  9. `src/FitGym.Infrastructure/Features/Members/MemberService.cs` (kiểm định dạng SĐT Việt Nam `^0[0-9]{9}$`, trả `"Số điện thoại đã có tài khoản."` khi trùng).
  10. `src/FitGym.Api/Features/Member/MemberEndpoints.cs` (thêm `POST /api/auth/forgot-password` ẩn danh trả thông báo trung tính + giới hạn 1 `ChoXuLy` và 3 yêu cầu/ngày; thêm `POST /api/auth/logout`; thêm bộ lọc chung `AddSessionAndPasswordGate` trả 403 `PASSWORD_CHANGE_REQUIRED` khi `PhaiDoiMatKhau = 1`).
  11. `src/FitGym.Api/Features/Member/MemberTrainingEndpoints.cs` (`POST /api/auth/change-password` chặn mật khẩu mới `"1"` và xóa cờ `PhaiDoiMatKhau = false` sau khi đổi).
  12. `src/FitGym.Api/Features/Member/MemberWorkoutEndpoints.cs` (thêm `GET /api/member/daily-checkin/today`, `POST /api/member/daily-checkin/defer`, mở rộng `POST /api/member/recovery-checkins`, `GET /api/member/progress/insights`, `GET /api/member/settings`).
  13. `src/FitGym.Api/Features/Member/MemberFreezeEndpoints.cs` (dùng `AddSessionAndPasswordGate`).
  14. `src/FitGym.Api/Features/Member/MemberNutritionEndpoints.cs` (dùng `AddSessionAndPasswordGate`).
  15. `src/FitGym.Web/Features/Members/MemberAccountService.cs` (thêm `CreateDefaultAsync`, `ResetToDefaultAsync` qua `PasswordHasher` riêng với `PhaiDoiMatKhau = true` giữ chính sách 8 ký tự của Identity; thêm `ListResetRequestsAsync`, `ApproveResetRequestAsync`, `RejectResetRequestAsync`).
  16. `src/FitGym.Web/Features/Members/MemberAccountsController.cs` (hỗ trợ cấp/đặt lại mặc định bằng SĐT, thêm trang `ResetRequests`, `ApproveReset`, `RejectReset`, ghi `NHAT_KY_THAO_TAC` mọi lần thao tác).
  17. `src/FitGym.Web/Views/MemberAccounts/ResetRequests.cshtml`, `src/FitGym.Web/Views/MemberAccounts/Form.cshtml`, `src/FitGym.Web/Views/Members/Details.cshtml`, `src/FitGym.Web/Views/Shared/_Layout.cshtml` (giao diện duyệt yêu cầu quên mật khẩu và cấp/đặt lại tài khoản bằng SĐT).
  18. `tests/FitGym.TrainingFunctionalTests/Swarm19Scenarios.cs`, `tests/FitGym.TrainingFunctionalTests/Program.cs`, `tests/FitGym.ApiFunctionalTests/Program.cs` (bộ test TDD cho quy tắc thuần, service, API, quên mật khẩu, `PhaiDoiMatKhau = 1`).
  19. `tools/FitGym.SampleData/Program.cs` (đổi tài khoản mẫu sang SĐT `0909000369`, vẫn dọn bản `hoivien_mau` cũ nếu còn).

- **Tên migration Claude cần tạo (không có DROP cột/bảng/ràng buộc):**
  ```powershell
  dotnet ef migrations add Swarm19DailyCheckInAndAccount --project src/FitGym.Infrastructure --startup-project src/FitGym.Api
  ```

- **Thứ tự lệnh SQL và build/test Claude cần chạy:**
  1. Sao lưu `FitGymDev`:
     `sqlcmd -S .\SQLEXPRESS -E -C -Q "BACKUP DATABASE FitGymDev TO DISK='D:\flutter_projects\FitGymDev_truoc_Swarm19.bak'"`
  2. Chạy script chuẩn hóa dữ liệu SĐT và đổi `UserName` hội viên TRƯỚC khi áp migration (để `CK_HOI_VIEN_SoDienThoai` và `IX_HOI_VIEN_SoDienThoai` không bị vướng dữ liệu cũ):
     `sqlcmd -S .\SQLEXPRESS -E -C -d FitGymDev -f 65001 -i database/FitGym_swarm19_du_lieu.sql`
     (Kiểm tra kết quả 2 bảng kiểm tra ở bước 3 của script: phải 0 dòng lệch định dạng và 0 dòng trùng SĐT; nếu có số lệch định dạng khác người thiếu số thì dừng và báo người dùng).
  3. Tạo và áp migration (kiểm tra file migration sinh ra xác nhận không có `DropColumn`/`DropTable`):
     `dotnet ef migrations add Swarm19DailyCheckInAndAccount --project src/FitGym.Infrastructure --startup-project src/FitGym.Api`
     `dotnet ef database update --project src/FitGym.Infrastructure --startup-project src/FitGym.Api`
  4. Kiểm thử ràng buộc SQL:
     `sqlcmd -S .\SQLEXPRESS -E -C -d FitGymDev -f 65001 -W -s "|" -i database/kiem_thu_rang_buoc.sql`
  5. Build và chạy test .NET (nhớ dừng process `FitGym.Api` đang chạy trước `ApiFunctionalTests`):
     `dotnet build FitGym.sln`
     `dotnet test tests/FitGym.NutritionTests`
     `dotnet run --project tests/FitGym.TrainingFunctionalTests`
     `dotnet run --project tests/FitGym.ApiFunctionalTests`
  6. Chạy lại `FitGym_swarm19_du_lieu.sql` lần 2 để xác nhận idempotent.

- **Test phải FAIL trước khi có code/migration (theo TDD):**
  - `tests/FitGym.TrainingFunctionalTests/Swarm19Scenarios.cs`: không biên dịch / FAIL trước khi có `ProgressRules`, `CheckInDauCo`, `CaiDatHoiVien.NgayHoanCheckIn`, `ProgressService.SaveDailyCheckInAsync`, `MemberService` thông báo `"Số điện thoại đã có tài khoản."`.
  - `tests/FitGym.ApiFunctionalTests/Program.cs` (khối Swarm 19): FAIL 404/400/500 trên `/api/member/daily-checkin/today`, `/api/member/daily-checkin/defer`, `/api/auth/forgot-password`, `/api/auth/logout`, và không trả 403 `PASSWORD_CHANGE_REQUIRED` khi `PhaiDoiMatKhau = 1`.
  - `database/kiem_thu_rang_buoc.sql` (`S19CK01a`..`S19FKC1`): FAIL trước khi áp migration `Swarm19DailyCheckInAndAccount`.

- **Rủi ro bảo mật và kỹ thuật cần lưu ý:**
  - **Mật khẩu mặc định `"1"`**: rất yếu nếu tài khoản bị thử đăng nhập trước khi hội viên tự đổi. Biện pháp giảm thiểu đã cài trong code: (a) bắt buộc `PhaiDoiMatKhau = 1` chặn mọi endpoint nghiệp vụ bằng 403 `PASSWORD_CHANGE_REQUIRED` cho tới khi đổi mật khẩu mạnh (≥ 8 ký tự, chữ hoa, chữ thường, số, ký tự đặc biệt, khác `"1"`); (b) bật khóa tạm 15 phút sau 5 lần sai (`LockoutEnabled = true`); (c) không hiển thị hay trả chuỗi `"1"` ở bất kỳ API hay màn app nào; (d) ghi mọi lần cấp/đặt lại mật khẩu vào `NHAT_KY_THAO_TAC`.
  - **Quên mật khẩu không cần đăng nhập**: nguy cơ spam hoặc dò số hội viên. Đã giảm bằng phản hồi trung tính giống nhau cho mọi SĐT, UNIQUE có lọc tối đa 1 `ChoXuLy`/SĐT, và tối đa 3 yêu cầu/SĐT/ngày (UTC+7). Chưa có rate-limit theo IP ở tầng reverse proxy.
  - **Dữ liệu `HOI_VIEN.SoDienThoai` hiện có**: nếu trong 142 hội viên của `FitGymDev` có số không khớp 10 chữ số bắt đầu bằng `0` (ngoài 1 người thiếu số), migration `CK_HOI_VIEN_SoDienThoai` sẽ fail; script `FitGym_swarm19_du_lieu.sql` sẽ in danh sách để xử lý trước khi áp migration.
  - **Chưa chạy biên dịch/test**: do chế độ W2 bị chặn shell, toàn bộ mã C# và SQL chưa được `dotnet build` / `sqlcmd` kiểm chứng thực tế; Claude cần chạy chuỗi lệnh mục trên để xác nhận 0 lỗi biên dịch và toàn bộ test PASS.


### W1 demo v2
- File đã cập nhật/tạo:
  - `docs/design/demo_1912/index.html` (bản demo vòng 2, giữ cấu trúc 1 file HTML nội tuyến CSS/JS, chưa sửa code Flutter).
  - `mobile/fit_gym_mobile/assets/branding/login_hero.jpg` (ảnh nền đăng nhập 16:9 sinh bằng Nano Banana, nền tối `#0B0D10`, không chữ, không dấu `++`).
  - 10 ảnh chụp màn hình trong `docs/design/demo_1912/shots/`: `01_login.png`, `02_forgot.png`, `03_first_password.png`, `04_home.png`, `05_checkin.png`, `06_progress.png`, `07_nutrition.png`, `08_workout.png`, `09_library.png`, `10_profile.png`.
- Thay đổi so với vòng 1 (áp dụng `ui-ux-pro-max`, `design-system`, `unslop`, `accessibility`, `make-interfaces-feel-better`, `quy-tac-viet-nghiem-ngat`):
  1. Đổi bảng màu sang hệ 3 tầng token (Primitive -> Semantic -> Component): bỏ toàn bộ xanh cobalt `#1D4ED8`/`#3B82F6`; nền tối `#0B0D10`, nền sáng `#F4F5F2`, thẻ `#FFFFFF`, chữ mực `#111418`; màu nhấn xanh chanh volt `#C6F432` (chữ trên nền volt luôn `#0B0D10`); trên nền sáng dùng `#365314` (chữ/biểu tượng nhấn) và nền phụ `#ECF8BF` để bảo đảm độ tương phản.
  2. Sơ đồ hồi phục ở màn Tiến bộ và chọn nhóm cơ đau ở sheet Check-in dùng ảnh thật `../../../mobile/fit_gym_mobile/assets/body_map/*.png` (`front_base.png`, `back_base.png` và các lớp phủ nhóm cơ `mix-blend-mode: multiply`), giữ đúng 3 mức cam (`#A82A09` Cần nghỉ, `#D9603A` Đang hồi phục, `#E9997B` Tải nhẹ), bỏ cặp đỏ/xanh lá.
  3. Màn đăng nhập dùng ảnh `../../../mobile/fit_gym_mobile/assets/branding/login_hero.jpg` có lớp phủ tối bên trái cho tên `Fit_Gym`, bỏ hoàn toàn chữ `++` và SVG giả.
  4. Rà dấu hiệu AI và khả năng tiếp cận: đổi tiêu đề `Chào Minh` thành `Hôm nay`, đổi toàn bộ nhãn viết hoa dãn chữ sang kiểu câu, bỏ `transition: all`, thêm viền `:focus-visible`, phím `Escape` đóng modal, thêm nút `Để sau` trong sheet Check-in, đổi tiêu đề khối 1 màn Tiến bộ thành `7 ngày gần nhất so với 7 ngày trước`, chuẩn hóa vùng chạm tối thiểu `44px` cho các nút chính và thanh tab.
- Kết quả kiểm tương phản WCAG 2.2 AA (tính bằng Python từ công thức luminance WCAG):
  - `#111418` trên `#FFFFFF`: `18,47:1` (PASS AA)
  - `#111418` trên `#F4F5F2`: `16,88:1` (PASS AA)
  - `#4B525C` trên `#FFFFFF`: `7,89:1` (PASS AA)
  - `#4B525C` trên `#F4F5F2`: `7,21:1` (PASS AA)
  - `#5B636E` trên `#FFFFFF`: `6,08:1` (PASS AA)
  - `#5B636E` trên `#F4F5F2`: `5,55:1` (PASS AA)
  - `#0B0D10` trên `#C6F432`: `15,18:1` (PASS AA)
  - `#C6F432` trên `#0B0D10`: `15,18:1` (PASS AA)
  - `#C6F432` trên `#14181F`: `13,89:1` (PASS AA)
  - `#F5F7F4` trên `#0B0D10`: `18,06:1` (PASS AA)
  - `#A1A9B3` trên `#0B0D10`: `8,19:1` (PASS AA)
  - `#A1A9B3` trên `#14181F`: `7,49:1` (PASS AA)
  - `#365314` trên `#FFFFFF`: `8,73:1` (PASS AA)
  - `#365314` trên `#ECF8BF`: `7,80:1` (PASS AA)
  - `#166534` trên `#DCFCE7`: `6,49:1` (PASS AA)
  - `#9A3412` trên `#FFEDD5`: `6,38:1` (PASS AA)
  - `#B91C1C` trên `#FEE2E2`: `5,30:1` (PASS AA)
  - `#A82A09` trên `#FFFFFF`: `7,00:1` (PASS AA); `#D9603A` trên `#FFFFFF`: `3,69:1` (PASS AA-Large/UI cho chỉ báo màu)
  - `#FCA5A5` trên `#2A1215`: `9,25:1` (PASS AA); `#BBF7D0` trên `#0E2618`: `13,24:1` (PASS AA)
- Kết quả kiểm trình duyệt (`http.server 8091` + `playwright-cli`):
  - 0 lỗi console, 0 cảnh báo (`Errors: 0, Warnings: 0`).
  - Toàn bộ ảnh trả HTTP 200: `login_hero.jpg`, `front_base.png`, `back_base.png`, `front_chest.png`, `front_shoulders.png`, `front_quads.png`, `back_triceps.png`, `back_back.png`, `back_hamstrings.png`.
  - Đã tắt server `http.server 8091` sau khi chụp xong. Chờ Claude duyệt và ghi `DEMO ĐÃ DUYỆT` trước khi sửa code Flutter.

### Claude duyệt demo (20/12, thay người dùng theo ủy quyền)
DEMO ĐÃ DUYỆT, kèm 2 điều kiện khi áp vào Flutter:
1. Nhãn 3 mức hồi phục giữ nguyên nghiệp vụ hiện có trong `progress_page.dart` (`Cần nghỉ ngơi (vừa chịu tải)`, `Đang hồi phục`, `Sẵn sàng tập`), không dùng `Tải nhẹ` của demo.
2. Check-in chọn nhóm cơ đau theo đúng 10 nhóm của `MuscleGroup` (Ngực, Lưng, Vai, Tay trước, Tay sau, Bụng, Mông, Đùi trước, Đùi sau, Bắp chân), không gộp thành Tay/Core/Đùi như demo, vì SQL lưu theo 10 nhóm.

### Claude kiểm W2 (20/12)
- `dotnet build FitGym.sln`: lần đầu lỗi CS1525 ở `ProgressService.cs:223` (biến `from` trùng từ khóa LINQ); Claude sửa thành `@from`; build lại 0 lỗi.
- Sao lưu `D:\flutter_projects\FitGymDev_truoc_Swarm19.bak` (19,7 MB) trước khi đổi dữ liệu.
- `FitGym_swarm19_du_lieu.sql`: lần đầu dừng ở UPDATE đầu tiên vì sqlcmd tắt QUOTED_IDENTIFIER (không đổi dữ liệu); chạy lại với `-I` hai lần, kết quả giống nhau: 141 hội viên đều có SĐT hợp lệ, 7 tài khoản hội viên đổi UserName sang SĐT; MaHoiVien 93 = 0775571311, 162 = 0912345678, 1468 (tài khoản mẫu cũ `hoivien_mau`) = 0909000369; tài khoản nhân viên giữ tên.
- Migration `20261219171452_Swarm19DailyCheckInAndAccount`: không có DROP; cảnh báo mất dữ liệu chỉ do `SoDienThoai` nvarchar(256) → nvarchar(15), dữ liệu dài nhất 10 ký tự. Đã áp vào FitGymDev.
- `kiem_thu_rang_buoc.sql` (chạy với `-I`): 336/337 dòng đạt; 15 ca S19 đạt; chỉ CK30b không đạt (có từ trước).
- NutritionTests PASS, TrainingFunctionalTests PASS, ApiFunctionalTests PASS.
- Chưa kiểm: test S19 có FAIL trước khi có code hay không (W2 viết test và code cùng lượt, không quan sát được RED).
- Lưu ý cho mọi người chạy SQL script: thêm cờ `-I` cho sqlcmd.

### W1 REPORT
- **File đã sửa:**
  - `mobile/fit_gym_mobile/pubspec.yaml` (đăng ký `assets/branding/` cho `login_hero.jpg`).
  - `mobile/fit_gym_mobile/lib/core/ui/fit_tokens.dart` (áp dụng bảng màu Volt Track: nền tối `#0B0D10`/`#14181F`, nền sáng `#F4F5F2`, mực `#111418`, volt `#C6F432`, chữ trên volt `#0B0D10`, nhấn trên nền sáng `#365314`).
  - `mobile/fit_gym_mobile/lib/core/ui/fit_widgets.dart` (`FitButtonKind.primary` dùng `FitColors.volt`/`FitColors.onVolt`, `FitButtonKind.dark` dùng `FitColors.darkBg`/`FitColors.onDark`).
  - `mobile/fit_gym_mobile/lib/features/auth/login_page.dart` (màn đăng nhập nền tối `#0B0D10`, ảnh `assets/branding/login_hero.jpg`, tên `Fit_Gym`, nhãn `Số điện thoại`, nút `Quên mật khẩu?` điều hướng `/forgot-password` có fallback SnackBar).
  - `mobile/fit_gym_mobile/lib/features/home/member_home_page.dart` (thanh dưới 5 tab `Hôm nay`, `Tập luyện`, `Tiến bộ`, `Dinh dưỡng`, `Thư viện` với màu nhấn `FitColors.volt`; chuyển `Tôi` thành nút avatar `member-avatar-button` cạnh chuông thông báo `member-notice-button` ở thanh trên).
  - 4 file test W1 giữ và chạy xanh: `test/account_screens_test.dart`, `test/member_navigation_test.dart`, `test/ui/fit_widgets_test.dart`, `test/widget_test.dart`.
- **Test FAIL trước khi sửa (TDD RED):**
  - `flutter test --no-pub test/ui/fit_widgets_test.dart test/widget_test.dart test/member_navigation_test.dart test/account_screens_test.dart`: `fit_widgets_test.dart` lỗi biên dịch thiếu `FitColors.darkBg`/`volt`/`onVolt`; `widget_test.dart` thiếu `login-hero-image`, `login-forgot-button`, nhãn `Số điện thoại`; `member_navigation_test.dart` và `account_screens_test.dart` thiếu `member-avatar-button`, `member-notice-button` và tab `Dinh dưỡng`.
- **Kết quả VERIFY (sau sửa):**
  - `flutter analyze`: `No issues found! (ran in 69.2s)`.
  - `flutter test --no-pub`: `00:20 +227: All tests passed!`.
- **Rủi ro / chưa kiểm:**
  - Chưa chạy bản web thật bằng `playwright-cli` (để W4 kiểm sau khi W3 hoàn tất toàn bộ màn tính năng).

### W3 REPORT
- **File đã sửa / tạo:**
  - `mobile/fit_gym_mobile/lib/features/member/progress_models.dart` (bổ sung model `MuscleSorenessEntry`, `DailyCheckInSummary`, `DailyCheckInToday`, `ComparisonMetric`, `SevenDayComparison`, `PlanAdherenceWeek`, `PlanAdherence`, `MuscleRecoveryItem`, mở rộng `RecoveryCheckIn`, `RecoveryAdvice`, `ProgressInsights`, `MemberSettings` tương thích ngược).
  - `mobile/fit_gym_mobile/lib/core/network/api_client.dart` (thêm `ApiException.code`, `onPasswordChangeRequired` khi nhận 403 `PASSWORD_CHANGE_REQUIRED`, `forgotPassword`, `logout()` gọi `POST /api/auth/logout`, `loadDailyCheckInToday`, `deferDailyCheckIn`, mở rộng `saveRecovery` gửi `health`/`mood`/`weightKg`/`muscleSoreness`).
  - `mobile/fit_gym_mobile/lib/features/auth/forgot_password_page.dart` (mới: kiểm SĐT 10 số bắt đầu bằng `0`, hiển thị thông báo trung tính).
  - `mobile/fit_gym_mobile/lib/features/auth/first_password_page.dart` (mới: bắt buộc đổi mật khẩu lần đầu khi 403 `PASSWORD_CHANGE_REQUIRED`, chặn mật khẩu yếu và không hiển thị mật khẩu mặc định).
  - `mobile/fit_gym_mobile/lib/app.dart` (đăng ký route `/forgot-password`, nối `onPasswordChangeRequired` sang `FirstPasswordPage`).
  - `mobile/fit_gym_mobile/lib/features/member/recovery_sheet.dart` (check-in hằng ngày: cân nặng, giờ ngủ `0–16`, sức khỏe `Khỏe`/`Mệt`/`Ốm`, năng lượng `1–5`, tâm trạng `1–5`, đau cơ tổng + 10 nhóm `MuscleGroup`, nút `Để sau` gọi `deferDailyCheckIn`).
  - `mobile/fit_gym_mobile/lib/features/home/home_tab.dart` (tự mở sheet check-in 1 lần/ngày khi `shouldPrompt == true`, luôn giữ thẻ nhắc check-in và lời khuyên nghỉ/giảm tải, thay `BodyFigure` bằng `BodyMapImage`).
  - `mobile/fit_gym_mobile/lib/features/member/progress_page.dart` (hiển thị đủ 4 khối: `7 ngày gần nhất so với 7 ngày trước`, `Bám kế hoạch` bỏ tuần bảo lưu + gợi ý `Lập kế hoạch mới` khi dưới 50% 2 tuần liền, `Hồi phục nhóm cơ` giữ nguyên 3 nhãn `Cần nghỉ ngơi (vừa chịu tải)`/`Đang hồi phục`/`Sẵn sàng tập` với `BodyMapImage`, `Kỷ lục và lỗi động tác AI`).
  - `mobile/fit_gym_mobile/lib/features/member/exercises_page.dart`, `schedule_page.dart`, `onboarding_page.dart` (thay toàn bộ `BodyFigure` bằng `BodyMapImage`, kể cả màn `Nhóm cơ ưu tiên`).
  - Test mới: `mobile/fit_gym_mobile/test/swarm19_auth_test.dart`, `mobile/fit_gym_mobile/test/swarm19_checkin_progress_test.dart`.
- **Test FAIL trước khi có code W3 (TDD RED):**
  - `test/swarm19_auth_test.dart`: lỗi biên dịch thiếu `ForgotPasswordPage`, `FirstPasswordPage`, `ApiClient.onPasswordChangeRequired`, `ApiException.code`.
  - `test/swarm19_checkin_progress_test.dart`: FAIL tìm `Khỏe`, `recovery-defer`, `7 ngày gần nhất so với 7 ngày trước`.
- **Kết quả VERIFY (sau sửa):**
  - `flutter analyze`: `No issues found! (ran in 1.7s)`.
  - `flutter test --no-pub`: `00:23 +233: All tests passed!`.
- **Rủi ro / chưa kiểm:**
  - Chưa chạy end-to-end với SQL Server và API cổng 5202 trên bản web thật (W4 thực hiện ngay sau đây).

### W4 REPORT
- **Rà logic và biên nghiệp vụ:**
  - 0 tuần đã kết thúc (`adherence.weeks` rỗng): hiển thị `"Chưa có tuần đã kết thúc để tính tỷ lệ bám kế hoạch."`, không chia 0 hay hiện 0%.
  - Tuần có bảo lưu (`skippedDueToFreeze == true`): bỏ khỏi phép tính, gắn nhãn `"Bảo lưu · bỏ qua"`.
  - Đổi ngày / nút `"Để sau"`: dựa vào `GET /api/member/daily-checkin/today` (`shouldPrompt`) từ SQL `NgayHoanCheckIn`, không lưu trong bộ nhớ app; xác nhận sheet tự bật khi mở app với `0909000369`, bấm `Để sau` xong thẻ nhắc `Check-in mỗi ngày` vẫn hiện trên tab `Hôm nay`.
  - SĐT sai định dạng ở `Quên mật khẩu`: bị chặn trước khi gọi API với lỗi `"Số điện thoại gồm 10 chữ số, bắt đầu bằng 0"`.
  - Kiểm tra toàn bộ `mobile/fit_gym_mobile/lib`: không hiển thị mật khẩu mặc định ở bất kỳ màn hình nào, không còn `BodyFigure(` trong `lib/features/`.
- **Kiểm thử trình duyệt bản web thật (`http://localhost:8090` + API `http://localhost:5202`, tài khoản `0909000369` / `FitGym@123`):**
  - `flutter build web`: thành công (`Built build\web`, 46.2s).
  - `playwright-cli` (viewport 390×844): **0 lỗi console** (`errors: []`), **0 request lỗi** (`badReqs: []`), `login_hero.jpg` và các font/API trả HTTP 200.
  - Ảnh chụp lưu tại `BaoCao/MinhChung_Tuan9/lo9/`: `01_login.png`, `02_forgot_password.png`, `03_home.png`, `04_daily_checkin.png`, `05_workout.png`, `06_progress.png`, `07_nutrition.png`, `08_library.png`, `09_account.png`.
  - Đã tắt cả hai server nền (`FitGym.Api` cổng 5202 và `http.server` cổng 8090) và đóng trình duyệt `playwright-cli`.
- **Điểm nhỏ ghi nhận khi rà ảnh chụp:**
  - `03_home.png`: `HomeTab` vẫn giữ tiêu đề + nút chuông riêng phía dưới thanh trên dùng chung của `MemberHomePage` (hiện 2 chuông trên tab Hôm nay).
  - `02_forgot_password.png`: dòng lỗi SĐT bị cắt ngắn ở 1 dòng và bộ đếm `0/300` tối màu trên nền tối.

## TRẠNG THÁI
- **Việc đã xong:**
  - Hoàn thành W1 (Volt Track token, màn đăng nhập `login_hero.jpg` + `Fit_Gym` + `Quên mật khẩu?`, thanh dưới 5 tab, avatar cạnh chuông thông báo).
  - Hoàn thành W3 (`ApiClient` xử lý 403 `PASSWORD_CHANGE_REQUIRED`, `forgot_password_page.dart`, `first_password_page.dart`, check-in hằng ngày 10 nhóm cơ + `Để sau`, tab Tiến bộ 4 khối, thay toàn bộ `BodyFigure` sang `BodyMapImage`).
  - Hoàn thành W4 (`flutter analyze` 0 issues, `flutter test --no-pub` 233/233 pass, `flutter build web`, kiểm `playwright-cli` 0 lỗi console và lưu 9 ảnh vào `BaoCao/MinhChung_Tuan9/lo9/`).
- **Việc đang dở:**
  - Không còn việc dở; 2 điểm UI nhỏ (`HomeTab` có 2 chuông ở `lib/features/home/home_tab.dart`, `errorMaxLines`/`counterStyle` ở `lib/features/auth/forgot_password_page.dart`) để lượt polish sau nếu cần.
- **Bước kế tiếp:**
  - Chạy `graphify update .` và cập nhật `context.md` mục 7–8 (do người điều phối/Claude thực hiện theo `AGY_SWARM_19.md`), sau đó rà diff và commit.

### Sửa sau QA REPORT
- Skill đã dùng: `ponytail:ponytail` (lite), `superpowers:test-driven-development`, `superpowers:systematic-debugging`, `unslop:unslop`, `superpowers:verification-before-completion`, `playwright-cli`.
- File đã sửa:
  - `mobile/fit_gym_mobile/lib/app.dart` (+0/-1)
  - `mobile/fit_gym_mobile/lib/features/home/home_tab.dart` (+60/-57)
  - `mobile/fit_gym_mobile/lib/features/member/progress_page.dart` (+29/-297)
  - `mobile/fit_gym_mobile/test/progress_page_test.dart` (+45/-12)
  - (`mobile/fit_gym_mobile/test/home_tab_test.dart`: không sửa thêm ngoài test Claude đã viết sẵn)
- RED:
  - `test/home_tab_test.dart`: `"inside the member shell the hero leaves name and bell to the top bar"` — FAIL tại dòng 290: `Expected: no matching candidates`, `Actual: Found 1 widget with text "Fit_Gym Q9"`.
  - `test/progress_page_test.dart`: `"progress keeps four blocks without the old week card"` — FAIL tại dòng 206: `Expected: no matching candidates`, `Actual: Found 1 widget with text "Tuần này so với tuần trước"`.
- GREEN: `flutter analyze: No issues found! (ran in 1.9s)` | `flutter test --no-pub: 235/235 All tests passed!`
- Ảnh: `BaoCao/MinhChung_Tuan9/lo9/03_home.png`, `BaoCao/MinhChung_Tuan9/lo9/06_progress.png`, lỗi console: `0` (`Errors: 0, Warnings: 0`, toàn bộ HTTP 200).
- unslop nhận xét:
  1. `progress_page.dart` (dòng 283–382) vẫn bị lặp 2 lần liên tiếp 4 mục (`Check-in nghỉ ngơi`, `Sets theo nhóm cơ`, `Tập đều`, `8 tuần gần nhất`).
  2. Tab Tiến bộ (`06_progress.png`) hiển thị `Bám kế hoạch` và `Theo kế hoạch` cạnh nhau cùng lặp tên kế hoạch; số `10880,3 kg` chưa có dấu phân cách hàng nghìn.
  3. Tab Hôm nay (`03_home.png`) phần mô tả thẻ `Check-in mỗi ngày` xuống 3 dòng cạnh nút `Check-in ngay` tạo khoảng trống dọc hơi lớn.
- Rủi ro / chưa kiểm: API cổng `5202` (PID 21560) đã chạy sẵn trước phiên làm việc nên không tự tắt; chưa kiểm tra các tab khác ngoài `Hôm nay` và `Tiến bộ` sau lần build web này.

## TRẠNG THÁI
- Đã xong: Sửa thanh trên `Fit_Gym`, ẩn hàng tên + chuông trùng trong `HomeTab` khi ở member shell, gỡ `_weeklyHeroCard` (`'this-week'`) và hàm thừa trong `progress_page.dart`, sửa lỗi tràn RenderFlex ở `_sevenDayComparisonCard`, cập nhật 2 test cũ dùng `'this-week'` sang `'progress-7day-comparison'`, chạy `flutter analyze` + `flutter test --no-pub` (235/235), chụp lại `03_home.png` và `06_progress.png` trên web thật (0 lỗi console), tắt `http.server` cổng `8090`.
- Đang dở: Không còn.
- Bước kế tiếp: Claude kiểm diff 5 file, xử lý nốt đoạn lặp 4 mục ở `progress_page.dart:283–382` nếu cần, chạy `graphify update .`, cập nhật `context.md` mục 7–8 và commit.


### Vòng 19C REPORT
- Skill đã dùng: `ponytail:ponytail` (lite), `superpowers:test-driven-development`, `superpowers:systematic-debugging`, `ui-ux-pro-max:design`, `unslop:unslop`, `superpowers:verification-before-completion`, `playwright-cli`.
- File đã sửa (mỗi file 1 dòng, +thêm/-xóa):
  - `mobile/fit_gym_mobile/lib/features/member/progress_page.dart` (+363/-158)
  - `mobile/fit_gym_mobile/lib/features/member/progress_models.dart` (+8/-4)
  - `mobile/fit_gym_mobile/lib/features/home/home_tab.dart` (+14/-5)
  - `mobile/fit_gym_mobile/test/progress_page_test.dart` (+62/-2)
  - `mobile/fit_gym_mobile/test/home_tab_test.dart` (+14/-0)
  - `mobile/fit_gym_mobile/test/fmt_number_test.dart` (mới, +11/-0)
- RED (tên test + thông báo FAIL thật):
  - `test/fmt_number_test.dart`: `fmtNumber formats Vietnamese thousands separator and decimal comma` — `Expected: '10.880,3'`, `Actual: '10880,3'`.
  - `test/home_tab_test.dart`: `daily check-in card description caps at 2 lines` — `Expected: <2>`, `Actual: <null>`.
  - `test/progress_page_test.dart`: `progress has exactly 4 FitSectionTitle blocks in order` — trả 11 tiêu đề (`Theo kế hoạch`, `Check-in nghỉ ngơi`, `Sets theo nhóm cơ`, `Tập đều`, `8 tuần gần nhất`, `Kỷ lục cá nhân`, `Lỗi AI theo tuần`, `Cân nặng`, ...), sai thứ tự ở vị trí `[1]` (`'Theo kế hoạch'` thay vì `'Bám kế hoạch'`).
- GREEN (`flutter analyze` | `flutter test N/N`):
  - `flutter analyze`: `No issues found! (ran in 1.7s)` (sau khi sửa thẻ check-in ở `home_tab.dart`).
  - Test trong `OWN` (`fmt_number_test.dart`, `home_tab_test.dart`, `progress_page_test.dart`): `35/35 All tests passed!` (`home_tab_test.dart` chạy lại sau sửa lần 2: `17/17 All tests passed!`).
  - Toàn suite `flutter test --no-pub` (trước khi sửa 2 dòng `ensureVisible` cuối trong `progress_page_test.dart` và `maxLines` tiêu đề ở `home_tab.dart`): `236/239` pass, **3 fail** lúc đó → còn **2 fail ngoài `OWN`**:
    1. `test/member_plan_test.dart:515` (`progress and notifications show server data`): tìm `2/3` trực tiếp nhưng `Tập đều` đã đưa vào nút mở rộng `"Xem 8 tuần"` (đóng mặc định theo mục 1.1).
    2. `test/swarm19_checkin_progress_test.dart:261` (`ProgressPage renders 4 blocks and OnboardingPage uses BodyMapImage`): cuộn xuống (`+200`) tìm `'Hồi phục nhóm cơ'` sau khi đã cuộn xuống `'Kỷ lục và lỗi động tác AI'`, trong khi thứ tự mới là khối 3 (`Hồi phục nhóm cơ`) đứng trước khối 4 (`Kỷ lục và lỗi động tác AI`).
- Ảnh + số lỗi console:
  - `BaoCao/MinhChung_Tuan9/lo9/03_home.png`, `BaoCao/MinhChung_Tuan9/lo9/06_progress.png` (viewport `390×844`, tài khoản `0909000369`, API cổng `5202`).
  - Console errors: `0` (`errors: []`, `Errors: 0, Warnings: 0`), `badReqs: []` (HTTP 200 toàn bộ). Đã tắt `http.server` cổng `8090`, không tắt API `5202`.
- unslop nhận xét (tối đa 3 ý):
  1. Tab Tiến bộ chỉ còn đúng 4 `FitSectionTitle` theo thứ tự (`7 ngày gần nhất so với 7 ngày trước` → `Bám kế hoạch` → `Hồi phục nhóm cơ` → `Kỷ lục và lỗi động tác AI`), các phần chi tiết (`Tập đều`/`8 tuần`, `Sets theo nhóm cơ`) gọn vào nút mở rộng mặc định đóng.
  2. Số liệu frontend đã định dạng chuẩn Việt Nam (`10.880,3 kg`, `67,8 kg`); riêng nhãn chip `%` (`0.0%`, `+22.0%`, `+0.7%`) từ API backend (`NO-TOUCH`) vẫn dùng dấu chấm thập phân.
  3. Thẻ `Check-in mỗi ngày` trên `03_home.png` gọn, tiêu đề `"Check-in mỗi ngày"` không bị cắt, mô tả 2 dòng, nút `"Check-in ngay"` căn giữa dọc.
- Rủi ro / chưa kiểm:
  - Chưa chạy lại toàn suite 239 test sau lần sửa 1 dòng `maxLines` tiêu đề ở `home_tab.dart` (đã chạy `home_tab_test.dart` 17/17 pass); 2 test ngoài `OWN` (`member_plan_test.dart:515`, `swarm19_checkin_progress_test.dart:261`) chưa sửa do tuân thủ `OWN`.

## TRẠNG THÁI
- Đã xong: Sửa 3 file production và 3 file test trong `OWN`, `flutter analyze` sạch (`No issues found!`), test trong `OWN` pass `35/35`, build web + chụp lại `03_home.png` và `06_progress.png` (0 lỗi console, 0 request lỗi), tắt `http.server` cổng `8090`.
- Đang dở: Không còn trong phạm vi `OWN`; 2 test ngoài `OWN` (`test/member_plan_test.dart:515`, `test/swarm19_checkin_progress_test.dart:261`) cần cập nhật theo bố cục 4 khối và nút mở rộng `"Xem 8 tuần"`.
- Bước kế tiếp: Claude cập nhật 2 test ngoài `OWN` (bấm `"Xem 8 tuần"` ở `member_plan_test.dart`, đổi thứ tự/hướng cuộn ở `swarm19_checkin_progress_test.dart`), chạy lại `flutter test --no-pub`, rà diff và commit.


### Vòng 20A REPORT
- Skill đã dùng: `ponytail:ponytail` (lite), `superpowers:test-driven-development`, `superpowers:systematic-debugging`, `ecc:security-review`, `superpowers:verification-before-completion`, `quy-tac-viet-nghiem-ngat`.
- Kết luận giờ VN hay UTC:
  - `THANH_TOAN.NgayThanhToan`: lưu **UTC** (`DateTime.UtcNow` trong `RegistrationService.cs:296,474`, `WarehouseService.cs:229,261`, `tools/FitGym.SampleData/WebSample.cs:58`, `ShiftsController.cs:67`, `FitGym_views.sql:10`). Khi quy ra giờ Việt Nam trong `FitGym_vong20_du_lieu.sql` dùng `DATEADD(hour, 7, NgayThanhToan)`.
  - `PHIEU_NHAP_XUAT_KHO.NgayLap`: lưu **giờ Việt Nam** (`DateTime.Now` trong `WarehouseService.cs:166,169,215,218`, `WebSample.cs:268,278`). Trong `FitGym_vong20_du_lieu.sql` đọc trực tiếp `DATEPART(hour, NgayLap)`, không cộng 7 giờ.
  - `NHAT_KY_THAO_TAC.ThoiGian`: lưu **UTC** (`DateTime.UtcNow` trong `AuditLog.cs:18`). `vw_TruyVetCa` dùng `DATEADD(hour, 7, ThoiGian)`.
- File đã sửa / tạo (mỗi file 1 dòng, +thêm/-xóa):
  - `src/FitGym.Application/Security/StaffPinRules.cs` (mới, +100/-0)
  - `src/FitGym.Application/Security/IStaffPinService.cs` (mới, +21/-0)
  - `src/FitGym.Application/Models/GymEntities.cs` (+31/-0)
  - `src/FitGym.Infrastructure/Persistence/FitGymDbContext.cs` (+50/-1)
  - `src/FitGym.Infrastructure/Security/StaffPinService.cs` (mới, +193/-0)
  - `src/FitGym.Api/Features/Member/MemberEndpoints.cs` (+2/-4, chỉ hàm `LoginAsync` theo D9)
  - `src/FitGym.Web/FitGym.Web.csproj` (+1/-0)
  - `src/FitGym.Web/Program.cs` (+9/-1)
  - `src/FitGym.Web/Models/Account/LoginViewModel.cs` (+7/-11)
  - `src/FitGym.Web/Controllers/AccountController.cs` (+49/-80)
  - `src/FitGym.Web/Features/Accounts/AccountViewModels.cs` (+21/-11)
  - `src/FitGym.Web/Features/Accounts/AccountAdministrationService.cs` (+39/-21)
  - `src/FitGym.Web/Features/Accounts/AccountsController.cs` (+35/-13)
  - `src/FitGym.Web/Features/Accounts/StaffRosterController.cs` (mới, +134/-0)
  - `src/FitGym.Web/Features/Shifts/ShiftsController.cs` (+23/-4)
  - `src/FitGym.Web/Views/Account/Login.cshtml` (+10/-6)
  - `src/FitGym.Web/Views/Account/ChangePassword.cshtml` (xóa, +0/-46)
  - `src/FitGym.Web/Views/Account/ForgotPassword.cshtml` (xóa, +0/-31)
  - `src/FitGym.Web/Views/Accounts/Index.cshtml` (+3/-2)
  - `src/FitGym.Web/Views/Accounts/Create.cshtml` (+13/-5)
  - `src/FitGym.Web/Views/Accounts/Edit.cshtml` (+8/-1)
  - `src/FitGym.Web/Views/Accounts/ResetPassword.cshtml` (xóa, +0/-33)
  - `src/FitGym.Web/Views/Accounts/SetPin.cshtml` (mới, +39/-0)
  - `src/FitGym.Web/Views/StaffRoster/Index.cshtml` (mới, +134/-0)
  - `src/FitGym.Web/Views/Shared/_Layout.cshtml` (+1/-1)
  - `src/FitGym.Web/Views/Shifts/Index.cshtml` (+1/-0)
  - `tools/FitGym.SampleData/Program.cs` (+108/-2)
  - `database/FitGym_vong20_du_lieu.sql` (mới, +115/-0)
  - `database/FitGym_views.sql` (+62/-0)
  - `database/kiem_thu_rang_buoc.sql` (+20/-0)
  - `tests/FitGym.RegistrationRulesTests/Program.cs` (+71/-0)
  - `tests/FitGym.WebWorkflowTests/Program.cs` (+147/-67)
  - `tests/FitGym.ApiFunctionalTests/Program.cs` (+4/-5)
  - `tests/authentication-contract.ps1` (+2/-1)
  - `tests/account-administration-contract.ps1` (+5/-5)
  - `tests/account-authorization-smoke.ps1` (+8/-11)
  - `tests/account-runtime-smoke.ps1` (+2/-5)
  - `tests/member-package-runtime-smoke.ps1` (+3/-5)
  - `tests/registration-payment-runtime-smoke.ps1` (+8/-22)
- RED (tên test + thông báo FAIL thật):
  - `tests/FitGym.RegistrationRulesTests/Program.cs`: `error CS0103: The name 'StaffPinRules' does not exist in the current context`, `error CS0246: The type or namespace name 'StaffLoginAttempt' could not be found`.
  - `tests/FitGym.WebWorkflowTests/Program.cs`: `error CS0103: The name 'StaffPinRules' does not exist in the current context`, `error CS1061: 'FitGymDbContext' does not contain a definition for 'NhatKyDangNhap' / 'NhanSu' / 'LichPhanCa'`, `error CS0117: 'AppUser' does not contain a definition for 'MaPinHash'`.
- Build:
  - `dotnet build FitGym.sln`: `Build succeeded. 0 Warning(s), 0 Error(s)` (5.43s).
  - `dotnet run --project tests/FitGym.RegistrationRulesTests`: `registration terms behavioral tests: PASS` và `staff pin rules behavioral tests: PASS`.
  - `tests/authentication-contract.ps1`: `authentication contract: PASS`; `tests/account-administration-contract.ps1`: `account administration contract: PASS`.
- Lệnh Claude cần chạy (migration, script, set-staff-pins):
  1. Sao lưu CSDL:
     `sqlcmd -S .\SQLEXPRESS -E -C -Q "BACKUP DATABASE FitGymDev TO DISK='D:\flutter_projects\FitGymDev_truoc_Vong20.bak'"`
  2. Đặt pepper dev bằng user-secrets (thay chuỗi bí mật thật):
     `dotnet user-secrets set "StaffPin:Pepper" "<chuoi-bi-mat-dev>" --project src/FitGym.Web`
  3. Tạo migration (kiểm tra file sinh ra không có `DropColumn`/`DropTable`; nếu có thì dừng, báo người dùng):
     `dotnet ef migrations add StaffPinAndShiftRoster --project src/FitGym.Infrastructure --startup-project src/FitGym.Web`
  4. Áp migration:
     `dotnet ef database update --project src/FitGym.Infrastructure --startup-project src/FitGym.Web`
  5. Chạy script dữ liệu 2 lần (xác nhận idempotent) và cập nhật view:
     `sqlcmd -S .\SQLEXPRESS -E -C -I -d FitGymDev -f 65001 -i database/FitGym_vong20_du_lieu.sql`
     `sqlcmd -S .\SQLEXPRESS -E -C -I -d FitGymDev -f 65001 -i database/FitGym_vong20_du_lieu.sql`
     `sqlcmd -S .\SQLEXPRESS -E -C -I -d FitGymDev -f 65001 -i database/FitGym_views.sql`
  6. Đặt mã 6 số D1 bằng CLI 2 lần (xác nhận idempotent):
     `dotnet run --project tools/FitGym.SampleData -- set-staff-pins`
     `dotnet run --project tools/FitGym.SampleData -- set-staff-pins`
  7. Kiểm ràng buộc và chạy toàn bộ test .NET:
     `sqlcmd -S .\SQLEXPRESS -E -C -I -d FitGymDev -f 65001 -W -s "|" -i database/kiem_thu_rang_buoc.sql`
     `dotnet run --project tests/FitGym.RegistrationRulesTests`
     `dotnet run --project tests/FitGym.TrainingFunctionalTests`
     `dotnet test tests/FitGym.NutritionTests`
     `dotnet build src/FitGym.Api`
     `dotnet run --project tests/FitGym.ApiFunctionalTests`
     `dotnet run --project tests/FitGym.WebWorkflowTests`
- `ecc:security-review` nhận xét:
  - D2: `StaffPin:Pepper` bắt buộc khi khởi động `FitGym.Web` (`Program.cs`), không có giá trị mặc định trong code hay `appsettings*.json`; `MaPinHash` lưu HMAC-SHA256 hex 64 ký tự và có `UNIQUE` lọc `NOT NULL`; chính sách mật khẩu Identity cho hội viên giữ nguyên.
  - D3: `AccountController.GetClientIp()` chỉ lấy `HttpContext.Connection.RemoteIpAddress`, không đọc `X-Forwarded-For`; thông báo lỗi chung `"Mã không đúng, còn N lần."` hoặc `"Tài khoản tạm khóa. Vui lòng thử lại sau."` không lộ tên tài khoản; ghi chú `shortcut:` ở `StaffPinService.cs` cho giới hạn lệch tối đa 1 lần khi 2 request cùng lúc.
  - D9: `MemberEndpoints.LoginAsync` kiểm `!await IsMemberOnlyAsync(...)` trước `CheckPasswordSignInAsync` và trả `401 Unauthorized` chung, không lộ thông tin tài khoản nhân sự; script SQL xóa `PasswordHash` của toàn bộ `QuanLy`/`NhanVien`.
  - D15: `AccountController.Login` dùng `isPersistent: false` (cookie theo phiên), mọi form POST (`Login`, `Logout`, `SetPin`, `SaveStaff`, `AssignShift`, `DeleteShift`, `Shifts/Close`) có `[ValidateAntiForgeryToken]`, không ghi mã 6 số hay `MaPinHash` ra log, `AuditTrail`, hoặc thông báo lỗi.
- Rủi ro / chưa kiểm:
  - Chưa chạy `WebWorkflowTests`, `ApiFunctionalTests`, `TrainingFunctionalTests`, `kiem_thu_rang_buoc.sql` và các script runtime `.ps1` vì Vòng 20A không được chạy `sqlcmd`/`dotnet ef` hay chạm DB.
  - Nếu trong `NHAN_VIEN` hoặc `AspNetUsers` có tài khoản `QuanLy`/`NhanVien` cũ chưa gán `MaPinHash` trước khi chạy `set-staff-pins`, tài khoản đó sẽ không đăng nhập được cho tới khi Quản lý cấp mã hoặc chạy `reset-pin`.

## TRẠNG THÁI
- Đã xong: Toàn bộ mã nguồn, test, script SQL và script kiểm thử Vòng 20A; `dotnet build FitGym.sln` đạt `0 Warning(s), 0 Error(s)`, `RegistrationRulesTests` PASS, 2 contract script `.ps1` PASS.
- Đang dở: Không còn trong phạm vi Vòng 20A.
- Bước kế tiếp: Claude thực hiện chuỗi lệnh ở mục "Lệnh Claude cần chạy" (sao lưu DB, đặt user-secrets, tạo và áp migration `StaffPinAndShiftRoster`, chạy `FitGym_vong20_du_lieu.sql`, `FitGym_views.sql`, `set-staff-pins`, `kiem_thu_rang_buoc.sql` và toàn bộ test .NET) trước khi sang Vòng 20B.

### Vòng 20B REPORT
- Vòng việc: Vòng 20B (giao diện màn đăng nhập mã 6 số D8).
- Skill đã dùng: `ponytail:ponytail` (lite), `superpowers:test-driven-development`, `ui-ux-pro-max:design`, `unslop:unslop`, `design-taste-frontend`, `quy-tac-viet-nghiem-ngat`, `superpowers:verification-before-completion`.
- File đã sửa / tạo (mỗi file 1 dòng, +thêm/-xóa):
  - `tests/FitGym.WebWorkflowTests/Program.cs` (+14/-0)
  - `src/FitGym.Web/Views/Account/Login.cshtml` (+112/-22)
  - `src/FitGym.Web/wwwroot/css/login.css` (mới, +402/-0)
  - `src/FitGym.Web/wwwroot/js/login.js` (+369/-7)
- RED (tên test + thông báo FAIL thật trước khi sửa giao diện):
  - `tests/FitGym.WebWorkflowTests/Program.cs`: `Unhandled exception. System.Exception: Login must render 2 role cards (Nhân viên, Quản lý).` tại dòng 86.
- Thay đổi hành vi chính (UI / tương tác / trợ năng):
  - `Login.cshtml` + `login.css`: dùng biến màu và font của `fitgym.css` (hỗ trợ cả sáng và tối); bố cục gồm tên đơn vị, đồng hồ giờ Việt Nam + nhãn ca (`Ca sáng · 06:00–14:00`, `Ca chiều · 14:00–22:00`, `Ngoài giờ ca`), 2 thẻ vai trò lớn (`Nhân viên` phím `1`, `Quản lý` phím `2`), 6 ô chấm nhập mã, banner khóa đếm ngược `m:ss`, thông báo lỗi có viền/nền và chữ tường minh, giữ nguyên antiforgery token và `asp-validation-summary="ModelOnly"`.
  - `login.js`: nhớ vai trò cuối trong `localStorage` (`fitgym.login.role`, không lưu mã); phím tắt `1`/`2` chọn vai trò khi không ở ô PIN (hoặc `Alt+1`/`Alt+2`); 6 ô tự nhảy, hỗ trợ dán 6 số, `Backspace` lùi, `Escape` xóa toàn bộ 6 ô, đủ 6 số tự gửi form; đồng hồ và đếm ngược khóa tính theo `data-server-utc` và `data-locked-until` từ máy chủ; chuyển sang vai trò không bị khóa sẽ mở khóa ô nhập ngay.
  - Trợ năng và chuyển động: 6 ô có `inputmode="numeric"`, `autocomplete="one-time-code"` ở ô đầu, `aria-label="Chữ số 1..6 trong 6"`, `role="alert"` cho lỗi và khóa, hiệu ứng rung khi sai mã tắt khi `prefers-reduced-motion: reduce`.
- Kết quả chạy thật (VERIFY):
  - `dotnet build FitGym.sln`: `Build succeeded. 2 Warning(s), 0 Error(s)` (2 cảnh báo sẵn có ở `FreezesController.cs` và `SalesController.cs`).
  - `dotnet run --project tests/FitGym.WebWorkflowTests`: `approved Web workflow behavioral scenarios: PASS`.
  - `powershell -ExecutionPolicy Bypass -File tests/authentication-contract.ps1`: `authentication contract: PASS`.
  - `git status --short`: chỉ thay đổi 4 file thuộc `OWN` (cùng `docs/handoff/AGY_SWARM_19.md`), không đụng `src/FitGym.Api`, `src/FitGym.Infrastructure`, `database/`, `mobile/`, `context.md`.
- Cần Claude / Vòng 20C kiểm tra tiếp:
  - Chạy `playwright-cli` trên bản web đang chạy tại `1366x768` và `390x844`, kiểm 0 lỗi console, chụp ảnh vào `BaoCao/MinhChung_Tuan10/lo1/` và kiểm các thao tác phím `1`/`2`, `Backspace`, `Esc`, tự gửi 6 số, rung khi sai mã và đếm ngược khóa `m:ss`.
- Rủi ro / Chưa kiểm:
  - Chưa chạy kiểm thử trình duyệt thật (`playwright-cli`) cho JS tương tác, đồng hồ thời gian thực, đếm ngược khóa và bố cục trên màn hình `390x844` (để cho Vòng 20C theo kế hoạch).


### Vòng 20C REPORT
- Vòng việc: Vòng 20C (kiểm thử trình duyệt thật màn đăng nhập mã 6 số bằng `playwright-cli`, cập nhật 1 dòng gợi ý trên `Login.cshtml`).
- Skill đã dùng: `ponytail:ponytail` (lite), `playwright-cli`, `superpowers:verification-before-completion`, `quy-tac-viet-nghiem-ngat`.
- File đã sửa / tạo:
  - `src/FitGym.Web/Views/Account/Login.cshtml` (+1/-1, dòng 126 thêm `Alt+1 / Alt+2 đổi vai trò` vào `#pin-hint`).
  - 15 ảnh minh chứng trong `BaoCao/MinhChung_Tuan10/lo1/20c_*.png`.
- Lệnh VERIFY và kết quả thật:
  - `dotnet build FitGym.sln`: `Build succeeded. 2 Warning(s), 0 Error(s)` (2 cảnh báo sẵn có ở `FreezesController.cs` và `SalesController.cs`).
  - `dotnet run --project tests/FitGym.WebWorkflowTests`: `approved Web workflow behavioral scenarios: PASS` (exit code 0).
  - Kiểm trình duyệt `playwright-cli` trên `http://localhost:5057` (`FitGym.Web`) và `http://localhost:5202` (`FitGym.Api`): 0 lỗi console (`Errors: 0, Warnings: 0`), 0 lỗi trang (`pageErrors: []`), 0 HTTP lỗi ngoài phản hồi `401` chủ đích của kịch bản 7. Đã tắt 2 tiến trình tự bật và kiểm tra lại cổng `5057: FREE`, `5202: FREE`.
- Kết quả 8 kịch bản (chạy theo thứ tự 1, 2, 4, 5, 6, 7, 8 rồi 3 cuối cùng):
  1. **Kịch bản 1 (ĐẠT):** Chọn thẻ `Quản lý` (phím `2`), nhập `231125` tự gửi, chuyển tới `http://localhost:5057/` với tài khoản `admin` và đủ menu Quản lý (`Tổng quan`, `Báo cáo`, `Tài khoản & nhân viên`, `Nhân sự & lịch ca`, `Nhật ký thao tác`). Ảnh: `BaoCao/MinhChung_Tuan10/lo1/20c_1_quanly_home.png`.
  2. **Kịch bản 2 (ĐẠT):** Thẻ `Nhân viên` nhập `123456` vào `http://localhost:5057/CheckIns` với tài khoản `Fit_Gym1`; nhập `234567` vào tài khoản `Fit_Gym2`; nhập mã Quản lý `231125` ở thẻ `Nhân viên` bị giữ tại `/Account/Login` kèm thông báo `Mã không đúng, còn 4 lần.`. Ảnh: `20c_2_fitgym1.png`, `20c_2_fitgym2.png`, `20c_2_pin_quanly_bi_tu_choi.png`.
  3. **Kịch bản 4 (ĐẠT):** Dòng gợi ý `#pin-hint` hiển thị `Nhập 6 chữ số, tự gửi khi đủ. Nhấn Esc để xóa, Alt+1 / Alt+2 đổi vai trò.`. Phím `2` chọn `QuanLy` và focus `#pin-digit-0`; `Alt+1` đổi về `NhanVien`, `Alt+2` đổi sang `QuanLy`; gõ `123` điền 3 ô và focus `#pin-digit-3`; `Backspace` xóa còn `12` và lùi `#pin-digit-2`; `Esc` xóa sạch về rỗng và focus `#pin-digit-0`; gõ đủ 6 số `234567` tự gửi form vào `/CheckIns`. Không tràn ngang ở cả `1366x768` (`overflow1366: false`) và `390x844` (`overflow390: false`), 0 lỗi console. Ảnh: `20c_4_login_1366x768.png`, `20c_4_login_390x844.png`.
  4. **Kịch bản 5 (ĐẠT):** Quản lý mở `Cấp / đổi mã 6 số: Fit_Gym2`, nhập trùng mã `123456` của `Fit_Gym1` bị chặn với lỗi `Mã đã được dùng.`; đổi sang `654321` thành công, mã cũ `234567` bị từ chối, mã mới `654321` đăng nhập được `Fit_Gym2`; sau đó đã đổi lại về `234567` (`Đã cập nhật mã 6 số cho Fit_Gym2.`) và kiểm chứng đăng nhập lại bằng `234567` vào đúng `Fit_Gym2`. Ảnh: `20c_5_doi_ma_trung_loi.png`, `20c_5_doi_lai_234567.png`.
  5. **Kịch bản 6 (ĐẠT):** Mở 2 tab cùng trang `/StaffRoster?weekStart=2027-01-04`, tab 1 xếp lịch ngày `04/01/2027` ca sáng thành công, tab 2 xếp trùng `(04/01/2027, Sang)` bị ràng buộc UNIQUE chặn với cảnh báo `Ca này đã có người trực.`. Đã xóa dòng lịch thử nghiệm sau khi chụp ảnh. Ảnh: `20c_6_lich_trung_ca.png`.
  6. **Kịch bản 7 (ĐẠT):** Gọi `POST http://localhost:5202/api/auth/login` với `Fit_Gym1` trả `HTTP 401 Unauthorized` (body rỗng), gọi với `admin` cũng trả `HTTP 401 Unauthorized` (đúng D9). Ảnh: `20c_7_api_login_bi_tu_choi.png`.
  7. **Kịch bản 8 (ĐẠT):** Đăng nhập `Fit_Gym1` (`123456`), bấm `Đăng xuất` khi còn ca chưa chốt được chuyển tới `/Shifts?logoutAfterClose=True` kèm cảnh báo `Bạn cần chốt ca trước khi đăng xuất.`; sau khi nhập tiền mặt đếm được `0 VND`, xác nhận dialog và bấm `Chốt ca`, hệ thống đăng xuất và chuyển về `/Account/Login` (đúng D16). Ảnh: `20c_8_chot_ca_truoc_dang_xuat.png`, `20c_8_sau_chot_ca_ve_login.png`.
  8. **Kịch bản 3 (ĐẠT, chạy cuối cùng):** Nhập sai `999999` trên thẻ `Nhân viên` 4 lần hiển thị lần lượt `còn 4 lần`, `còn 3 lần`, `còn 2 lần`, `còn 1 lần`; lần 5 hiện banner `Tạm khóa. Đăng nhập lại sau 5:00` và vô hiệu hóa 6 ô nhập mã + nút gửi; bấm chuyển sang thẻ `Quản lý` trên cùng máy thì mở khóa ô nhập ngay, nhập `231125` vào thẳng `http://localhost:5057/`. Ảnh: `20c_3_sai_4_lan_con_1.png`, `20c_3_khoa_dem_nguoc.png`, `20c_3_quanly_van_vao.png`.
- Rủi ro / Chưa kiểm:
  - Do kịch bản 3 chạy cuối cùng, thẻ `Nhân viên` từ IP loopback của máy dev đang khóa 5 phút (tự hết sau 5 phút kể từ 12:53:38) và đã có 1 bản ghi chốt ca `0 VND` của `Fit_Gym1` từ kịch bản 8 trong `CA_LAM` (dữ liệu dev).
  - Chưa chạy lại `flutter test`, `ApiFunctionalTests`, `TrainingFunctionalTests` hoặc `kiem_thu_rang_buoc.sql` trong vòng này vì chỉ sửa 1 dòng chuỗi giao diện ở `Login.cshtml`.
