# Kế hoạch thiết kế lại app hội viên (bắt đầu 17/12/2026)

Căn cứ: `docs/QUYET_DINH_THIET_KE_LAI.md` (thắng khi mâu thuẫn), `context.md` mục 7 và 8, `reports/Khảo sát dinh dưỡng tiến độ.md`.
Đánh dấu: `[ ]` chưa làm, `[~]` đang làm, `[x]` xong và đã qua VERIFY.

## Hiện trạng đã đọc trong mã nguồn
- AI: `squat_analyzer.dart`, `pushup_analyzer.dart` đã lọc khung có điểm khớp mờ (`minVisibility`), làm mượt (`smoothWindow`), đếm rep bằng hai ngưỡng (`standAboveDeg`, `downBelowDeg`). Luật nằm trong `assets/ai/squat_rules.json`, `pushup_rules.json`, chưa vào SQL. Kết quả đã lưu SQL (`KET_QUA_PHAN_TICH_AI`, `CHI_TIET_LOI_AI`), nhưng `CHI_TIET_LOI_AI.MaLoi` chưa có FK tới danh mục.
- Tiến độ: `IWorkoutLogService.SummaryAsync` có volume theo tuần, kỷ lục theo e1RM (1–10 Reps), `MuscleActivityAsync` đếm hiệp theo nhóm cơ. Chưa có PR theo loại, chưa bỏ hiệp khởi động, chưa có hiệp gián tiếp 0,5, chưa có xu hướng cân nặng, chưa có so tuần trước.
- Đăng nhập: đã có hiện/ẩn mật khẩu, báo lỗi 403 (khóa), 423, mất mạng (`api_client.dart:76`, `login_page.dart:52`). Vòng 1 chỉ làm lại giao diện.
- Thông báo cục bộ: chưa có thư viện trong `pubspec.yaml`.

## Giai đoạn 1. Kế hoạch và vòng 1 Antigravity
- [x] Viết file này.
- [x] Vòng 1 Antigravity (`docs/CLAUDE_HANDOFF.md`): bộ màu 2 trầm + 1 nổi, token, hiệu ứng, màn đăng nhập.
- [x] Claude chạy app Windows, chụp đăng nhập và 3 màn có ảnh cơ, gửi người dùng duyệt. Người dùng duyệt ngày 18/12/2026.

## Giai đoạn 2. AI form check Squat và Push-up
SQL (migration EF `AiRulesCatalog`; dữ liệu luật nạp trong migration và cuối `database/FitGym_danh_muc.sql`, chạy lại không nạp đôi). Đã làm [x]:
- `DANH_MUC_LOI_AI`: `MaLoi` (PK, `SQ-*`/`PU-*`), `MaBaiTap` (FK `BAI_TAP`), `TenLoi`, `ChiSo`, `DonVi`, `NguongMin`, `NguongMax` (CHECK có ít nhất một ngưỡng, min ≤ max), `MucDo` (CHECK 1–3), `LoiKhuyen`, `CauDat`, `NguonThamKhao`.
- `CAU_HINH_AI_BAI_TAP`: `MaBaiTap` (PK, FK), `PhienBanLuat`, `HuongDanDatMay`, `NhacThuLai`, `DoRoToiThieu` (CHECK 0–1), `CuaSoLamMuot` (CHECK ≥ 1), `GiayMatKhung`, `GocDung`, `GocXuong` (CHECK `GocXuong < GocDung`), `SoRepLoiToiThieu` (mặc định 2).
- `BAI_SUA_LOI`: PK (`MaLoi`, `MaBaiTapSua`), FK tới `DANH_MUC_LOI_AI` và `BAI_TAP`, `ThuTu`, `SoHiep`, `SoLan` (CHECK > 0), `NguonThamKhao` (NASM, ACE). Bài sửa chỉ lấy từ bài đã có trong `BAI_TAP`.
- `BAI_THEM_BUOI_TAP`: PK (`MaBuoiTap`, `MaBaiTap`), FK, `SoHiep`, `SoLan`, `MaLoiNguon` (FK, null được). Ghi khi hội viên bấm "Thêm vào buổi tập tới".
- FK `CHI_TIET_LOI_AI.MaLoi` → `DANH_MUC_LOI_AI`. Kiểm trước: mọi mã đang có trong `CHI_TIET_LOI_AI` phải có trong danh mục.
API [x]: `GET /api/member/exercises/{id}/ai-rules` (cấu hình + luật + bài sửa, 404 nếu bài không hỗ trợ AI), `POST /api/member/correctives` (thêm bài sửa vào buổi `DaLenLich` gần nhất). Log buổi tập trả thêm bài được thêm.
App [x]:
- Lấy luật từ API. Hai file JSON chuyển sang `tools/ai_eval/luat/` chỉ cho công cụ chấm video Python; test chức năng .NET báo lỗi nếu JSON lệch SQL.
- Chỉ báo lỗi khi lặp ở ≥ `SoRepLoiToiThieu` rep.
- Kết luận ba mức: Đạt, Cần chỉnh, Không đánh giá được (ít rep hoặc độ rõ thấp).
- Màn kết quả có kế hoạch cải thiện và nút thêm bài sửa.
- Giữ `pose_landmarker_lite`: `mediapipe_vision` 0.5.0 chỉ khai báo sẵn bản Lite (`lib/models.dart`), muốn dùng Full phải tự khai báo `DownloadAsset` và đo FPS trên điện thoại. Để sau khi có số đo Lite trên máy thật.
- [x] TDD: test .NET cho luật và thêm bài; test Dart cho ngưỡng ≥ 2 rep, ba mức kết luận, đọc luật từ API.
- [x] `du_lieu_mau_hoi_vien.sql`: thêm bài sửa SQ-TORSO (Romanian Deadlift 3 × 10) vào buổi tới của Duy.
- [x] `kiem_thu_rang_buoc.sql`: 13 phép thử CHECK/UNIQUE cho 4 bảng mới, FK tự sinh.
- [~] Chưa kiểm được trên Windows: camera thật, FPS điện thoại, tỷ lệ đúng `[CHƯA CÓ SỐ LIỆU]`.

## Giai đoạn 3. Tiến độ và check-in nghỉ ngơi
SQL:
- `CHI_TIET_BUOI_TAP.LaKhoiDong` (bit, mặc định 0): hiệp khởi động không tính PR và e1RM.
- `CHECKIN_NGHI_NGOI`: PK `MaCheckIn`, `MaHoiVien` (FK), `Ngay`, `GioNgu` (CHECK 0–16), `NangLuong` (CHECK 1–5), `DauCo` (CHECK 1–5), UNIQUE (`MaHoiVien`, `Ngay`). Nhãn "hội viên tự khai".
- `CAI_DAT_HOI_VIEN`: `MaHoiVien` (PK, FK), `GioNhacNghiNgoi` (time, mặc định 07:00), `BatNhacNghiNgoi`, `BatDinhDuong`.
- Hệ số hiệp gián tiếp 0,5 và ngưỡng gợi ý giảm tải lưu trong bảng tham số (quy ước đồ án, ghi nguồn preprint).
API: `GET /api/member/progress` trả thêm PR theo loại, sets theo nhóm cơ tuần này và tuần trước, lỗi AI theo tuần, cân nặng xu hướng, dòng "bước tiếp theo". `POST /api/member/recovery-checkins`, `GET/PUT /api/member/settings`.
App: màn Tiến độ mới; check-in nhanh trước buổi; thông báo cục bộ hằng ngày (cần thư viện mới, kiểm Android, iOS, Windows trước).
- [x] TDD: .NET cho PR theo loại, bỏ khởi động, hiệp 0,5, xu hướng cân nặng, gợi ý giảm tải; Dart cho màn và lịch nhắc (18/12). API thực tế: `GET /api/member/progress/insights` thay vì mở rộng `/progress`. Thư viện `flutter_local_notifications` 23.2.0 (Android, iOS, Windows, web); Windows không có lặp hằng ngày nên hẹn 7 lần một lần và hẹn lại khi mở app.
- [~] Thông báo 7:00 trên điện thoại thật: chưa thử.
- [~] Sơ đồ hồi phục nhóm cơ theo kiểu ảnh bài tập (tạm dừng theo yêu cầu người dùng 18/12): đã có ảnh gốc + 9 phiên bản Nano Banana trong `tools/visuals/raw/body_map/`, script `tools/visuals/make_body_map.py` (test 3/3), ảnh tách ra `assets/body_map/` (chưa khai báo trong pubspec, chưa dùng). Còn: vẽ `hamstrings` (Gemini hết hạn mức), vẽ lại `back` có lưng dưới, sửa vệt trắng ở chỗ sáng của vùng cơ, viết widget thay `MuscleRecoveryCard`.

## Giai đoạn 4. Dinh dưỡng
SQL (`database/FitGym_dinh_duong.sql` + migration):
- `THUC_PHAM`: dinh dưỡng trên 100 g, `NhomNOVA` (CHECK 1–4), cờ thịt đỏ, thịt chế biến, cá nhiều thủy ngân, `Nguon` (NIN 2007 hoặc USDA, mã dòng).
- `NOI_BAN`: `LoaiNoiBan` (CHECK SieuThi, TienLoi, BachHoa, Cho).
- `GIA_THUC_PHAM`: FK thực phẩm và nơi bán, `GiaVnd` (> 0), `KhoiLuongGram`, `NgayGhiNhan`, `LaKhuyenMai`, `LaDuLieuMau`, `NguonUrl`; UNIQUE (thực phẩm, nơi bán, ngày).
- `GIA_RIENG_HOI_VIEN`: PK (`MaHoiVien`, `MaThucPham`).
- `MON_AN`, `CONG_THUC_MON` (PK món + thực phẩm, `SoGram` > 0), `CachCheBien` (CHECK luộc, hấp, áp chảo, canh, nồi chiên không dầu, sống).
- `HO_SO_DINH_DUONG`: `MaHoiVien` (PK), mục tiêu (CHECK 4 giá trị), hệ số vận động, ngân sách ngày, cờ bệnh thận, mang thai, cho con bú, bệnh nền khác.
- `BUA_AN_GOI_Y`: UNIQUE (`MaHoiVien`, `Ngay`, `LoaiBua`), `TrangThai` (CHECK GoiY, DaAn, AnKhac).
- `NGUONG_AN_TOAN`: chỉ tiêu, giá trị, đơn vị, mức cảnh báo, điều kiện áp dụng, nguồn.
Logic (Application, hàm thuần, test trước; [~] giao Codex vòng 3 ngày 18/12, `docs/CODEX_HANDOFF.md`): Mifflin-St Jeor, kcal theo mục tiêu (chặn ≤ 800), protein theo kg, chọn món theo ngân sách và đạm, xoay vòng không lặp món trong tuần, kiểm ngưỡng an toàn, số tiền tiết kiệm khi mua theo tuần.
API: hồ sơ, thực đơn tuần, đánh dấu bữa, giá riêng, cảnh báo.
App: bước dinh dưỡng trong onboarding (tùy chọn), Cài đặt dinh dưỡng, thực đơn ngày, sửa giá.
- [x] (18/12, `database/FitGym_thuc_pham.sql`: giá thật có URL trang sản phẩm, `LaDuLieuMau = 0`) Dữ liệu giá ghi nơi bán, ngày, nhãn "dữ liệu mẫu" (từ `research_notes/Dinh dưỡng ngân sách an toàn/`).

## Giai đoạn 5. Ráp giao diện và tab Tôi
- [x] Giao Antigravity các màn còn lại theo bộ màu đã duyệt (vòng 2, 18/12, `docs/CLAUDE_HANDOFF.md`; `progress_page.dart` để sau giai đoạn 3).
- [x] (18/12, lô 1 và Phần A) Tab Tôi mới: gói tập, ngày còn lại, gia hạn, bảo lưu, thanh toán, check-in; sửa mục tiêu và chỉ số tại chỗ; gom cài đặt.
- [x] (18/12; sửa EndDate sau bảo lưu, giá thật bị lọc, nhãn tuần lệch ngày) Review `ecc:flutter-dart-code-review`, `ponytail-review`; cập nhật `context.md` mục 7, 8; `graphify update .`.

## Thứ tự và phụ thuộc
- Antigravity làm giao diện song song; Claude làm nghiệp vụ theo thứ tự 2 → 3 → 4.
- Giai đoạn 5 chỉ bắt đầu khi bộ màu và màn đăng nhập đã được duyệt.

## Rủi ro
| Rủi ro | Cách xử lý |
|---|---|
| Hai bên cùng chạy `flutter test` trên một thư mục, khóa file build | Claude chạy VERIFY sau khi Antigravity báo xong |
| Đổi `FitColors` làm đổi màu toàn app trước khi duyệt | Chưa commit token đến khi duyệt; bị từ chối thì trả lại bản cũ từ git |
| Thêm FK cho `CHI_TIET_LOI_AI.MaLoi` lỗi vì mã cũ không có trong danh mục | Truy vấn mã khác biệt trước khi tạo FK |
| Thư viện thông báo cục bộ không hỗ trợ Windows | Kiểm trang pub.dev trước; không hỗ trợ thì chỉ bật trên điện thoại, ghi rõ |
| Camera, FPS, tỷ lệ đúng AI không kiểm được trên Windows | Báo người dùng test trên điện thoại, ghi `[CHƯA CÓ SỐ LIỆU]` |
| Migration cần DROP | Dừng, báo người dùng tự chạy |

## Thiết kế lại giao diện toàn app (duyệt 18/12/2026)
Vai trò: Antigravity thiết kế và code giao diện (`ui-ux-pro-max:design`, `unslop:unslop`, `superpowers`, tìm thêm bằng `find-skills`); Codex hỗ trợ (sửa test theo chuỗi đã đổi, việc cần chạy lệnh); Claude đặt yêu cầu, ràng buộc, kiểm tra và test lại bằng `playwright-cli`.
Ràng buộc: chỉ đổi phần hiển thị; không đổi API, model, SQL, đích điều hướng, kiểm tra dữ liệu nhập, `Key` test dùng; không thêm/bớt chức năng, không thêm thư viện; màu chữ khoảng cách từ `fit_tokens.dart`; 360 px với chữ 1,5× không tràn; vùng bấm 48 px; `Semantics`; tắt hiệu ứng khi `disableAnimations`.
Kiểm mỗi đợt: diff không chạm `api_client.dart`, `*_models.dart`, `src/**`, `database/**`; số lời gọi `api.` và `Navigator.` mỗi file không đổi; `flutter analyze` 0 lỗi; `flutter test` đạt (test chỉ đổi chuỗi); `playwright-cli` trên bản web + API thật, 0 lỗi console; ảnh gửi người dùng duyệt.
- [x] Đợt 1: Tiến bộ, tab Tôi (vòng 8; analyze 0, test 200/200, web 0 lỗi console; chờ người dùng duyệt ảnh `BaoCao/MinhChung_Tuan9/lo1_tien_bo_toi/`)
- [x] Đợt 2: Hôm nay, check-in sheet, recovery sheet (test 194/194, web 0 lỗi console; chờ duyệt ảnh `lo2_hom_nay/`)
- [x] (`82c0db8`) Đợt 3: Tập luyện (schedule, plan_preview, workout_log, workout_summary)
- [x] (`59ec864`) Đợt 4: Thư viện, AI (exercises, ai_history, squat_replay, pose_camera_test)
- [x] (`ff1de91`) Đợt 5: Hội viên (subscriptions, renewal, history, notifications, change_password)
- [x] (`d56c8d7`) Đợt 6: Onboarding, hồ sơ tập, khuôn mặt, rà đăng nhập
- [x] (`4a6ab86`) Đợt 7: Dinh dưỡng (sau backend giai đoạn 4)

## Phần A: đổi nghiệp vụ Tiến bộ và tab Tôi (duyệt 18/12/2026)
Quy tắc: dữ liệu trong SQL, ràng buộc đủ, migration + script `.sql`, test .NET + API + kiểm thử ràng buộc, dữ liệu mẫu cho Duy. Codex làm backend + model Dart, Antigravity làm giao diện, Claude kiểm.

### Tab Tôi
1. Hội viên gửi yêu cầu bảo lưu trong app.
   - CSDL: `BAO_LUU.MaNguoiTao` cho phép NULL; thêm `MaHoiVienYeuCau` (int NULL, FK `HOI_VIEN`); CHECK `CK_BAO_LUU_NguoiTao`: đúng một trong hai cột có giá trị. Migration có DROP index/FK để đổi NULL, người dùng tự chạy `dotnet ef database update` sau khi Claude sao lưu.
   - Nghiệp vụ: dùng lại quy tắc `FreezeService` (số ngày tối đa theo gói: 12 tháng 30, 3 tháng 7, 1 tháng 0; CHECK 1–30), thêm: mỗi gói chỉ 1 yêu cầu `ChoDuyet`; ngày bắt đầu không trước hôm nay và trong thời hạn gói. Quản lý duyệt trên web như cũ.
   - API: `GET /api/member/freezes` → `[{id, registrationId, packageName, start, days, reason, status, createdAt}]`; `POST /api/member/freezes` body `{start: "yyyy-MM-dd", days, reason}` → 201 `{id}` hoặc 400 `{message}` tiếng Việt.
2. Thẻ gói tập: ngày hết hạn cộng ngày bảo lưu đã duyệt; nếu đang bảo lưu thì trả `frozenUntil`. API: `GET /api/member/subscriptions/current` thêm `effectiveEndDate`, `frozenUntil`, `maxFreezeDays`, `pendingFreeze` (bool).
3. Thanh toán và gia hạn gom một chỗ (API có sẵn: payments, renewals/quote, renewals).
4. Mục tiêu và chỉ số cơ thể sửa tại chỗ (API có sẵn: onboarding, body-metrics).

### Tab Tiến bộ
1. Bám kế hoạch: tuần này số buổi `DaHoanThanh` / số buổi đã lên lịch của kế hoạch `DangApDung` (từ `BUOI_TAP`); buổi lỡ (ngày qua, chưa hoàn thành) đếm riêng, hiện trung tính kèm gợi ý dời lịch.
2. Vào phòng và có tập: trong 4 tuần gần nhất, số ngày check-in tại cửa, số ngày có ghi hiệp, số ngày check-in mà không ghi hiệp.
3. Tiến độ kế hoạch: tuần thứ mấy / tổng tuần, số buổi còn lại, ngày kết thúc.
   - API: `GET /api/member/progress/plan` → `{planName, weekIndex, totalWeeks, endDate, thisWeek: {planned, completed, missed}, sessionsLeft, last4Weeks: {checkInDays, trainedDays, checkInWithoutTraining}}`.
4. Giữ các phần giai đoạn 3.

- [x] A-backend (Codex, sau vòng 7)
- [x] A-migration (Claude chạy theo đồng ý của người dùng 18/12, sao lưu `FitGymDev_truoc_BaoLuuHoiVien_1812.bak`)
- [x] A-giao diện (Antigravity)
- [x] A-kiểm (Claude, playwright-cli)

## Phần B: phong cách hiện đại thể thao cho các màn còn lại (duyệt 18/12/2026)
Đợt 2–6 ở trên, chỉ đổi trình bày. Hướng: số liệu chữ đậm hẹp cỡ lớn kiểu bảng điểm; nút ấn lún + rung nhẹ (HapticFeedback); thẻ hiện lần lượt khi vào màn; hiệu ứng mừng khi xong buổi, đạt PR, xong check-in; vòng tiến độ, thanh góc vát; chuyển màn trượt. Tắt khi `disableAnimations`, không thêm thư viện, màu theo bộ v4.
