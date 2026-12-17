# Fit_Gym

Gym management system for a single small or medium gym: a staff web app for the front desk and the manager, a member app built with Flutter, and a door check-in flow that accepts an app QR code or the member's face.

Capstone project (Information Systems), HUTECH, 2026. The interface and the data are in Vietnamese; all data in screenshots and tests is sample data.

## 1. Project overview
- **Staff web** (ASP.NET Core MVC): register members at the counter, sell 1- and 3-month packages and day passes, take cash or QR payments, check members in, run a small shop and stock, track equipment maintenance, close shifts, and see revenue and attendance reports.
- **Member app** (Flutter, Windows desktop and Android): package status and online renewal by QR transfer, a one-minute check-in QR code, a first-run questionnaire that suggests a 4-week training plan, set-by-set workout logging with rest timers, progress charts, an experimental AI squat form check, and face check-in enrolment.
- **Door check-in**: staff scan the app QR code, or a device in "door scanner" mode recognises the member's face and records the entry.

## 2. Problem statement
Small gyms in Vietnam often run on paper cards, spreadsheets and chat messages. Staff cannot see at a glance whether a package is paid and still valid, renewals are typed in by hand, and members get no help planning or tracking their training. Commercial gym software is priced and sized for chains. Fit_Gym covers the daily work of one site (registration, payment, check-in, reporting) and gives members a training companion, without hardware the gym does not already own.

## 3. Key features
| Area | What it does |
|---|---|
| Registration and payment | One-page counter registration with a signed price quote; cash or QR; renewals continue from the current end date; duplicate submissions are ignored |
| Check-in | One-minute signed QR code from the app, single use; desk search by name or phone; face check-in with a server-side recogniser |
| Training | 12-question onboarding (goal, level, equipment, schedule, health notes), rule-based 4-week plan, workout logger with previous-session values, session summary and personal records |
| Progress | Weekly volume, personal records, weight over time, muscle-group recovery map |
| AI squat check | Counts reps from pose landmarks and flags five form rules (depth, torso lean, heel lift, tempo, fatigue); replay as a 3D skeleton, no video stored |
| Operations | Promotions, membership freezes, shop sales, stock, equipment maintenance, shift closing, audit log, manager reports with CSV export |
| Roles | Staff, manager, member; the manager-only pages are enforced on the server |

## 4. Technology stack
| Layer | Technology |
|---|---|
| Web and API | .NET 9, ASP.NET Core MVC, Minimal API, ASP.NET Core Identity |
| Data | SQL Server (Express in development), Entity Framework Core 9 migrations |
| Member app | Flutter 3, `camera`, `mediapipe_vision` (pose and face landmarks), `qr_flutter` |
| Face recognition | OpenCvSharp 4.14 with YuNet (MIT) and SFace (Apache 2.0) from opencv/opencv_zoo |
| Tests | Console test projects against a real database, Flutter widget tests, Node tests for the registration wizard, Playwright for manual end-to-end runs |

## 5. System architecture
```mermaid
flowchart LR
    App[Flutter member app] -- HTTP/JSON --> Api[FitGym.Api]
    Door[Door scanner device] -- HTTP/JSON + device key --> Api
    Web[FitGym.Web MVC] --> Application
    Api --> Application[FitGym.Application<br/>entities and service contracts]
    Infrastructure[FitGym.Infrastructure<br/>EF Core, Identity, services] -- implements --> Application
    Web --> Infrastructure
    Api --> Infrastructure
    Infrastructure -- EF Core --> Db[(SQL Server)]
```
- `src/FitGym.Application`: entities, statuses and service interfaces.
- `src/FitGym.Infrastructure`: EF Core `DbContext`, migrations, Identity and the service implementations.
- `src/FitGym.Web`: staff and manager web app.
- `src/FitGym.Api`: member API (bearer token) and door API (device key).
- `mobile/fit_gym_mobile`: Flutter member app.

The original component diagram is in `BaoCao/sơ đồ kiến trúc hệ thống.png`.

## 6. Database design
SQL Server, 27 business tables plus 7 ASP.NET Core Identity tables, built from 17 EF Core migrations (30 CHECK constraints, 41 foreign keys, 16 unique indexes). Core tables:
| Table | Purpose |
|---|---|
| `HOI_VIEN` | Members |
| `GOI_TAP` | Packages (1 month, 3 months, day pass) |
| `DANG_KY_GOI_TAP` | Registrations and renewals with start and end dates |
| `THANH_TOAN` | Cash and QR payments, one request key per payment |
| `LICH_SU_CHECKIN` | Entries by QR, desk or face, including failed face attempts |
| `HO_SO_TAP_LUYEN`, `KE_HOACH_TAP_LUYEN`, `CHI_TIET_KE_HOACH`, `BUOI_TAP` | Training profile, plan, plan details, sessions |
| `CHI_TIET_BUOI_TAP` | Logged sets (exactly one of reps or seconds) |
| `CHI_SO_CO_THE` | Height and weight by day |
| `DONG_Y_SINH_TRAC_HOC`, `DU_LIEU_KHUON_MAT` | Biometric consent and the 128-number face vector (no photos) |
| `KET_QUA_PHAN_TICH_AI` | AI squat summaries |

**SQL scripts** in `database/` (run with `sqlcmd -S .\SQLEXPRESS -E -C -d <database> -b -f 65001 -i <file>`):

| File | Purpose |
|---|---|
| `FitGym_schema.sql` | Whole schema, generated from the migrations; safe to run again |
| `FitGym_danh_muc.sql` | Minimum catalog: 1- and 3-month packages (sample prices) and 10 basic exercises with guides |
| `du_lieu_mau_hoi_vien.sql` | Sample data for testing the member app (account in `@TenDangNhap`, default `Duy`): weekly body metrics, past sessions with sets, check-ins, AI results for Squat and Push-up; runs once per member |
| `FitGym_views.sql` | Report views `vw_DoanhThuTheoNgay`, `vw_TonKho`, `vw_TinhTrangDangKy` |
| `phan_quyen.sql` | Least-privilege roles: `fitgym_ungdung` (read/write data, no schema changes) and `fitgym_baocao` (the 3 views only, no face data or accounts) |
| `kiem_thu_phan_quyen.sql`, `kiem_thu_rang_buoc.sql` | Tests for the roles and for every CHECK, UNIQUE and foreign key; print PASS/FAIL |
| `truy_van_kiem_chung.sql` | Queries that recompute the `/Reports` figures for cross-checking |
| `tranh_chap_ban_hang.sql` | Two-session demo of the stock lock during a counter sale |
| `sao_luu_phuc_hoi.sql` | Backup, verify and (commented) restore |
| `metadata.sql`, `sinh_tu_dien_du_lieu.py`, `sinh_erd.py` | Generate the data dictionary and a Mermaid ERD from the live schema |

**Backup and restore.** The target folder must exist and be writable by the SQL Server service account:
```powershell
sqlcmd -S .\SQLEXPRESS -E -C -v TenCSDL="FitGymDev" TepBak="D:\SaoLuu\FitGymDev.bak" -i database/sao_luu_phuc_hoi.sql
```
The script makes a `COPY_ONLY` backup with `CHECKSUM` and runs `RESTORE VERIFYONLY`. To restore, uncomment step 3 in the script; it replaces the database of the same name. The backup contains face vectors and password hashes, so keep `.bak` files in a folder only administrators can read.

Full schema, constraints and business rules: `PROJECT_KNOWLEDGE_BASE.md`. Week 9 evidence (constraint tests, data dictionary, ERD draft, security review): `BaoCao/MinhChung_Tuan9/`. Face check-in details: `docs/FACE_CHECK_IN.md`. AI squat check: `docs/AI_FORM_CHECK.md`.

## 7. Installation guide
Requirements: Windows 10/11, .NET 9 SDK, SQL Server Express (instance `.\SQLEXPRESS`), Flutter 3 with Windows desktop support, PowerShell.

1. **Database.** The development connection string is in `appsettings.Development.json` of the Web and API projects (`FitGymDev`, Windows authentication). Other environments set `ConnectionStrings__FitGym`. Create the schema with EF Core:
   ```powershell
   dotnet tool restore
   dotnet tool run dotnet-ef database update --project src/FitGym.Infrastructure/FitGym.Infrastructure.csproj --startup-project src/FitGym.Api/FitGym.Api.csproj --context FitGymDbContext
   ```
   Or, without the .NET tools, create an empty database and run `database/FitGym_schema.sql`, then `database/FitGym_danh_muc.sql` and `database/FitGym_views.sql` (commands in section 6). The apps never migrate the database on start, so the account they connect with only needs the `fitgym_ungdung` role from `database/phan_quyen.sql`.
2. **First manager account.** Set `FITGYM_BOOTSTRAP_ADMIN_USER` and `FITGYM_BOOTSTRAP_ADMIN_PASSWORD` before the first start of the Web app; it creates the manager account once.
3. **Face models** (about 39 MB, not in Git): `powershell -File scripts/get-face-models.ps1`.
4. **Run the staff web** at `http://localhost:5057/Account/Login`:
   ```powershell
   dotnet run --project src/FitGym.Web --launch-profile http
   ```
5. **Run the API** at `http://localhost:5202` (`/api/health` reports the database connection). The door device needs a key of at least 32 characters:
   ```powershell
   $env:Gate__ApiKey = "<random key, 32+ characters>"
   dotnet run --project src/FitGym.Api --launch-profile http
   ```
6. **Run the member app** from `mobile/fit_gym_mobile`:
   ```powershell
   flutter pub get
   flutter run -d windows --dart-define=FITGYM_API_URL=http://localhost:5202 --dart-define=FITGYM_GATE_KEY=<same key>
   ```
7. **Set up the gym.** Sign in as manager, fill in **Thông tin đơn vị** (gym name and site), create packages, then register members at the counter and give each one an app account from the member page (**Cấp tài khoản app**).

**Sample data.** The repository ships no member data. The packages and exercises in `FitGym_danh_muc.sql` are sample values. `tests/FitGym.DataImporter` loads a `sample_data.json` that is not in Git, so a fresh clone starts with an empty gym. Figures and screenshots in the reports come from the author's local `FitGymDev` and are labelled as sample data.

**Demo accounts.** No accounts or passwords are stored in the repository. For a demo:
- Manager: the bootstrap account from step 2.
- Staff: the manager creates it under **Tài khoản & nhân viên** with a temporary password; the employee must change it at the first sign-in.
- Member: register a member at the counter, then **Cấp tài khoản app** on the member page; sign in to the app with that user name.

**Android.** The app has the `INTERNET` permission and allows plain HTTP (`usesCleartextTraffic`) for local testing. Without `FITGYM_API_URL`, an Android build calls `http://10.0.2.2:5202`, the host PC seen from the Android emulator (`lib/core/network/api_client.dart`):
```powershell
flutter emulators --launch <emulator id>
flutter run -d emulator-5554
```
On a physical phone on the same Wi-Fi, start the API on all interfaces (`dotnet run --project src/FitGym.Api --no-launch-profile --urls http://0.0.0.0:5202`), allow port 5202 in Windows Firewall, and run `flutter run -d <device id> --dart-define=FITGYM_API_URL=http://<PC IP>:5202`. The AI squat check needs a real camera, so it does not work on the emulator. These Android steps were not re-run in week 9 (no emulator on the build machine).

## 8. Screenshots & demo
Member app, v3 layout (sample data, captured from the Flutter web build at 393×659 on 03/12/2026):

| Today | Training | Progress |
|---|---|---|
| ![Today](docs/design/v3/01_home.png) | ![Training calendar](docs/design/v3/02_training.png) | ![Progress](docs/design/v3/03_progress.png) |
| **Library** | **Account** | **Notifications** |
| ![Library](docs/design/v3/04_library.png) | ![Account](docs/design/v3/05_account.png) | ![Notifications](docs/design/v3/06_notifications.png) |
| **Packages & contracts** | **History** | **Face check-in** |
| ![Packages and contracts](docs/design/v3/07_subscriptions.png) | ![History](docs/design/v3/08_history.png) | ![Face check-in](docs/design/v3/09_face.png) |

Staff web (dark theme by default, sample data). Design source: `docs/design/web/Web nhân viên và quản lý/FitGym Web.dc.html`.

| Sign-in | Check-in | Members |
|---|---|---|
| ![Sign-in](docs/design/web/screens/01_login.png) | ![Check-in](docs/design/web/screens/02_checkin.png) | ![Members](docs/design/web/screens/03_members.png) |
| **Sales** | **Shift close** | **Reports** |
| ![Sales](docs/design/web/screens/04_sales.png) | ![Shift close](docs/design/web/screens/05_shifts.png) | ![Reports](docs/design/web/screens/06_reports.png) |

A 3–5 minute demo video will be added in week 9 (December 2026). App mockups are in `docs/design/` (v3: `docs/design/v3-mockups.html`).

## 9. Testing
- Test cases with real results (16 end-to-end and error cases, plus the automated suites): `docs/testing/TEST_CASES.md`.
- Backend tests are console projects; run one with `dotnet run --project tests/FitGym.ApiFunctionalTests` (likewise `TrainingFunctionalTests`, `FaceTests`, `WebWorkflowTests`, `RegistrationRulesTests`, `ReportsFunctionalTests`, `WarehouseFunctionalTests`). They use the development database and clean up their own marked rows.
- Flutter: `flutter analyze` and `flutter test` in `mobile/fit_gym_mobile`.
- JavaScript: `node tests/registration-flow.test.cjs`.

## 10. Team members & contributions
| Member | Contribution |
|---|---|
| Nguyễn Vũ Duy | Sole developer: requirements, data model, staff web, API, Flutter app, AI squat check, face check-in, tests and documentation |

Supervisor: ThS. Phan Đức Trí, HUTECH.

## 11. Limitations & future improvements
- One site per installation; multiple branches are not supported yet.
- QR payments are confirmed by staff by hand; there is no payment gateway webhook.
- Face check-in runs on a laptop webcam in "door scanner" mode; liveness is a blink check only, the match threshold has not been tuned on gym data, and no physical door lock is driven. A dedicated scanner with infrared liveness would replace the device.
- AI squat thresholds are starting values that a coach has not confirmed; accuracy has not been measured yet.
- The face recogniser package targets Windows; a Linux deployment needs another OpenCV runtime.
- No refresh token in the mobile app; members sign in again when the token expires.
