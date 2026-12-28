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
| TC12 | Workout logging | Reps exercise sent with seconds | Refused | HTTP 400 on 01/12. All 27 exercises now use reps, so this case no longer applies | Retired |
| TC13 | Workout logging | Two sets of 40 kg × 10, set 2 sent twice, then finish | 2 sets stored, summary 800 kg | 2 sets stored; summary 2 sets, 800 kg, 25 min | Pass |
| TC14 | Face check-in | Enrolled member blinks at the door scanner | "Mời vào", entry recorded as `KhuonMat` | Entry 1483 recorded `KhuonMat` (one attempt) | Pass |
| TC15 | Face check-in | Face of someone not enrolled (public sample photo, automated) | Not recognised | Not recognised (cosine 0.128 < 0.363) | Pass |
| TC16 | Manager reports | Totals for 01–23/12/2026 (sample data) | Report page equals SQL | 9,260,000 VND in 26 package and day-pass payments, 2,336,000 VND in 32 sales, 308 entries on both sides (23/12) | Pass |

The counter no longer asks for biometric consent (02/12/2026); an earlier run on 01/12 that refused registration without consent no longer reflects the system and was removed from this table.

## Critical transactions (automated, 23/12/2026)

"At once" means two requests sent in parallel (`Task.WhenAll`) to one SQL Server database.

| ID | Scenario | Expected | Suite | Status |
|---|---|---|---|---|
| CT01 | Two desks register the same member at once | One registration | `CounterRulesTests` | Pass |
| CT02 | New period overlaps a valid package, including its last day | Refused, points to renewal | `CounterRulesTests` | Pass |
| CT03 | New period starts the day after the package ends | Accepted | `CounterRulesTests` | Pass |
| CT04 | Same renewal request sent twice at once from the app | One registration, one payment | `ApiFunctionalTests` | Pass |
| CT05 | Two staff confirm one QR payment at once | One succeeds | `CounterRulesTests` | Pass |
| CT06 | Two desks sell the last two units at once | One sale, stock 0 | `WarehouseFunctionalTests` | Pass |
| CT07 | Stock runs out while a QR sale waits for payment | Confirmation refused, stock unchanged | `WarehouseFunctionalTests` | Pass |
| CT08 | One check-in code scanned at two desks at once | One entry | `CounterRulesTests` | Pass |
| CT09 | Two different codes of one member scanned at once | One entry | `CounterRulesTests` | Pass |
| CT10 | Re-entry within 5 minutes, without and with a reason | Blocked; with a reason, recorded and stored | `CounterRulesTests` | Pass |
| CT11 | Two tabs close one shift at once | One shift record | `WebWorkflowTests` | Pass |
| CT12 | Shift closed with a cash difference and no reason | Not saved | `WebWorkflowTests` | Pass |
| CT13 | Staff opens the audit log | Access denied | `WebWorkflowTests` | Pass |
| CT14 | SQL reporting role reads face vectors | Denied by SQL Server | `kiem_thu_phan_quyen.sql` | Pass |

## Automated suites (26/12/2026)

| Suite | Result |
|---|---|
| 12 .NET console suites | 12/12 pass |
| `database/kiem_thu_rang_buoc.sql` | 409/409 pass (27/12/2026) |
| `database/kiem_thu_phan_quyen.sql` | 11/11 pass |
| `flutter analyze`, `flutter test --no-pub` | No issues, 284 pass |
| `tools/ai_eval` unittest | 19 pass |

## Not yet measured
- Face recognition accuracy (20 genuine, 5 glasses/low light, 5 phone-photo, 5 other people): protocol in `docs/FACE_CHECK_IN.md` §6.
- AI squat counting accuracy: protocol in `docs/AI_FORM_CHECK.md` §10.
