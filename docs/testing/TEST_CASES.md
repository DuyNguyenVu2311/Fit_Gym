# Test cases

Manual end-to-end run on 01–02/12/2026, Windows 11, SQL Server Express `FitGymDev` (sample data). Staff web steps were driven with Playwright; member-app steps used the same HTTP API the Flutter app calls; face check-in used the app on a laptop webcam. "Actual" records only what was run. Evidence (screenshots, API logs) is kept with the course report, not in this repository, because it shows a staff account.

## End-to-end and error cases

| ID | Feature | Scenario | Expected | Actual | Status |
|---|---|---|---|---|---|
| TC01 | Member sign-in | Wrong password | HTTP 401, no token | HTTP 401 | Pass |
| TC02 | Member sign-in | Correct password | Access token issued | HTTP 200 with token | Pass |
| TC03 | Counter registration | New customer, 1-month package, cash received | Paid registration, package valid 01/12–31/12/2026 | Registration 1375 "Đã thanh toán", member HV-01053 created | Pass |
| TC04 | Check-in by app QR | Staff enters a fresh code from the app | Entry recorded | "Đã check-in … Gói 1 tháng · Còn 31 ngày" | Pass |
| TC05 | Check-in by app QR | Same code entered twice | Second use refused | "Mã này đã được dùng lúc 20:28. Hội viên cần mở mã mới trong ứng dụng." | Pass |
| TC06 | Check-in by app QR | Code entered after 65 s | Refused as expired | "Mã đã hết hạn. Hội viên cần mở mã mới trong ứng dụng." | Pass |
| TC07 | Online renewal (QR) | Same request key sent twice | One pending payment, same result | Registration 1376 returned both times, one payment | Pass |
| TC08 | Online renewal (QR) | Second renewal while one is pending | Refused | "Hội viên đang có một giao dịch chờ thanh toán." | Pass |
| TC09 | QR payment confirmation | Staff confirms without ticking "money received", then with it | Blocked; then paid and the new period follows the current one | Browser blocks the form; after ticking: "Đã thanh toán", app shows 01/01–31/01/2027 | Pass |
| TC10 | Authorisation | Staff (not manager) opens `/Reports` | Access denied | Redirect to "Không có quyền truy cập" | Pass |
| TC11 | Workout logging | Finish a session with no sets | Refused | HTTP 400 "Chưa ghi hiệp nào." | Pass |
| TC12 | Workout logging | Reps exercise sent with seconds | Refused | HTTP 400 "Bài này ghi theo số lần." | Pass |
| TC13 | Workout logging | Two sets of 40 kg × 10, set 2 sent twice, then finish | 2 sets stored, summary 800 kg | 2 sets stored; summary 2 sets, 800 kg, 25 min | Pass |
| TC14 | Face check-in | Enrolled member blinks at the door scanner | "Mời vào", entry recorded as `KhuonMat` | Entry 1483 recorded `KhuonMat` (one attempt) | Pass |
| TC15 | Face check-in | Face of someone not enrolled (public sample photo, automated) | Not recognised | Not recognised (cosine 0.128 < 0.363) | Pass |
| TC16 | Manager reports | Revenue after TC03 and TC09 | Two payments of 300,000 VND today | Not run yet (needs a manager sign-in) | Not run |

The counter no longer asks for biometric consent (02/12/2026); an earlier run on 01/12 that refused registration without consent no longer reflects the system and was removed from this table.

## Automated suites

| Suite | Command | Result (02/12/2026) |
|---|---|---|
| Member API | `dotnet run --project tests/FitGym.ApiFunctionalTests` | PASS |
| Training, workout log, onboarding, progress | `dotnet run --project tests/FitGym.TrainingFunctionalTests` | PASS |
| Face check-in | `dotnet run --project tests/FitGym.FaceTests` | PASS |
| Staff web workflows | `dotnet run --project tests/FitGym.WebWorkflowTests` | PASS |
| Registration rules | `dotnet run --project tests/FitGym.RegistrationRulesTests` | PASS |
| Reports | `dotnet run --project tests/FitGym.ReportsFunctionalTests` | PASS |
| Warehouse | `dotnet run --project tests/FitGym.WarehouseFunctionalTests` | PASS (01/12) |
| Equipment, Functional, Organization | console projects | Not run: they need a separate test database (`FITGYM_TEST_CONNECTION`) or an unconfigured one |
| Registration wizard (JS) | `node tests/registration-flow.test.cjs` and two more | PASS |
| Flutter | `flutter analyze`, `flutter test` | No issues, 90/90 PASS |

## Not yet measured
- Face recognition accuracy (20 genuine, 5 glasses/low light, 5 phone-photo, 5 other people): protocol in `docs/FACE_CHECK_IN.md` §6.
- AI squat counting accuracy: protocol in `docs/AI_FORM_CHECK.md` §10.
