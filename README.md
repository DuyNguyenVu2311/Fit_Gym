# Fit_Gym

Gym management system for a single small or medium gym: a staff web app for the front desk and manager, a Flutter member app, and a door check-in flow supporting a one-minute app QR code or face recognition.

Capstone project (Information Systems), HUTECH, HK1 2026–2027. The interface and data are in Vietnamese; all figures in screenshots, scripts, and tests are sample data.

## 1. Project overview
- **Staff web** (`src/FitGym.Web`, ASP.NET Core MVC): role-based 6-digit PIN sign-in, shift roster, counter registration and renewals (1- and 3-month packages and day passes), cash and manual-confirmation QR payments, desk and QR check-in, counter sales and stock control, equipment maintenance, shift closing with cash-difference tracing, membership freezes, promotions, audit log, and manager reports with CSV export.
- **Member app** (`mobile/fit_gym_mobile`, Flutter for Android, Windows desktop, and Web): phone-number sign-in, package status, online renewal by QR transfer, freeze requests, one-minute signed check-in QR code, face check-in enrolment, 12-question onboarding and rule-based 4-week training plan, set-by-set workout logger with rest timers, daily recovery check-in, progress and muscle recovery map, 27-exercise library with 2-phase muscle visuals, budget-aware weekly nutrition planner, and experimental AI form check (Squat only).
- **Door check-in** (`src/FitGym.Api`, `/api/gate/*`): staff scan the app QR code, or a device in "door scanner" mode recognises the member's face and records entry.

## 2. Problem statement
Small and medium gyms in Vietnam often manage memberships, payments, stock, and equipment with paper cards, spreadsheets, and chat messages. Staff cannot verify package validity or reconcile shifts quickly, and new members without a personal trainer lack structured workout plans, nutrition guidance, and form feedback. Fit_Gym covers single-site gym operations and member training in one SQL Server database without requiring proprietary door hardware.

### Who the member app is for
The member app helps people train on their own without hiring a personal trainer: it suggests a plan, explains each exercise, logs every session, and gives reference feedback on Squat form.

A personal trainer is still the right choice when a member needs more than the app covers, for example:
- training for competition or at a professional level;
- advanced technique or a programme tailored by a person;
- a deadline shorter than the app's estimate. If the app estimates 6 months to reach a target weight and the member wants it in 4, they should talk to a personal trainer. The app does not speed up the plan to meet the deadline.

The app shows an estimated number of weeks to the target weight. It does not yet ask for the member's own deadline or compare the two. It does not replace a doctor, and members with a medical condition should ask one first.

## 3. Key features
| Area | What it does |
|---|---|
| Staff auth & roster | Role selection (Manager / Staff) with 6-digit HMAC-SHA256 PINs, 5-attempt lockout, login audit (`NHAT_KY_DANG_NHAP`), shift roster (`/StaffRoster`), and shift-close enforcement before logout |
| Registration & payment | One-page counter registration with signed price quote; 1- and 3-month packages and day passes; cash or manual QR confirmation; renewals extend from current end date; idempotency via `MaYeuCau` |
| Check-in | One-minute single-use signed QR code from app; desk search by name or phone; face check-in with server-side YuNet + SFace matching |
| Training & recovery | 12-question onboarding, 3 goals (Muscle gain, Fat loss, Health maintenance), 6 schedule templates in SQL, set-by-set workout logging (reps and kg), 7-day backfill window, daily recovery check-in, 27 exercises with 2-phase muscle visuals |
| Nutrition | BMR/TDEE targets, daily and weekly budget tiers, 61-food catalog (NIN 2007 and USDA FDC SR Legacy), 36 dishes, 124 recipe lines, real retail prices (Bach Hoa Xanh, Co.op Online, WinMart), weekly menu generator (`MenuPlanner`), and medical safety flags (blocks auto-generation when kidney disease, pregnancy, breastfeeding, or other conditions are marked) |
| AI form check (experimental) | On-device MediaPipe Pose Landmarker (33 keypoints) for Squat only, tested with a webcam on the Windows build (Android camera code is written but not yet tried on a device or emulator): rep counting, 8 form rules, summary and fault details stored in SQL (`KET_QUA_PHAN_TICH_AI`, `CHI_TIET_LAN_TAP_AI`, `CHI_TIET_LOI_AI`), no video uploaded |
| Operations & reports | Promotions, membership freezes (desk or member-requested, manager-approved), counter sales with `sp_getapplock` stock protection, equipment maintenance, shift closing, audit log, and manager reports (`/Reports`) with CSV export |

## 4. Technology stack
| Layer | Technology |
|---|---|
| Web & API | .NET 9, ASP.NET Core MVC (Razor, Bootstrap 5), Minimal API, ASP.NET Core Identity |
| Database | SQL Server Express (`.\SQLEXPRESS`), Entity Framework Core 9 migrations |
| Member app | Flutter 3 (Dart), `http`, `flutter_secure_storage`, `camera`, `mediapipe_vision` (0.5.0), `qr_flutter` |
| Face recognition | OpenCvSharp 4.14 with YuNet (MIT) and SFace (Apache 2.0) from `opencv/opencv_zoo` |
| Tests & QA | 12 .NET console test suites, Flutter widget/unit tests (`284` tests), Node tests (`.cjs`), SQL constraint test suite (`407` checks), Python `unittest` (`tools/ai_eval`, `tools/visuals`), and `playwright-cli` browser checks |

## 5. System architecture
```mermaid
flowchart LR
    App[Flutter member app] -- HTTP/JSON + Bearer --> Api[FitGym.Api]
    Door[Door scanner device] -- HTTP/JSON + Device Key --> Api
    Web[FitGym.Web MVC] --> Application
    Api --> Application[FitGym.Application<br/>entities, rules, interfaces]
    Infrastructure[FitGym.Infrastructure<br/>EF Core, Identity, services] -- implements --> Application
    Web --> Infrastructure
    Api --> Infrastructure
    Infrastructure -- EF Core --> Db[(SQL Server)]
```
- `src/FitGym.Application`: domain entities, business rules (`RegistrationTerms`, `PlanSuggestionRules`, `NutritionRules`), and service contracts.
- `src/FitGym.Infrastructure`: `FitGymDbContext`, EF Core migrations, Identity, and service implementations.
- `src/FitGym.Web`: staff and manager web portal (default `http://localhost:5057`).
- `src/FitGym.Api`: member API and door gate API (default `http://localhost:5202`).
- `mobile/fit_gym_mobile`: Flutter member app.
- `database/`: SQL schema, catalog, nutrition, views, least-privilege roles, backup, and constraint test scripts.

## 6. Database design
SQL Server (`FitGymDev` in development), 64 tables including 7 ASP.NET Core Identity tables, built from EF Core migrations and verified by `database/kiem_thu_rang_buoc.sql` (409/409 checks). Core table groups:
- **Membership & billing**: `HOI_VIEN`, `GOI_TAP`, `DANG_KY_GOI_TAP`, `THANH_TOAN`, `KHUYEN_MAI`, `BAO_LUU`.
- **Access & biometrics**: `LICH_SU_CHECKIN`, `DONG_Y_SINH_TRAC_HOC`, `DU_LIEU_KHUON_MAT`.
- **Staff & operations**: `NHAN_VIEN`, `NHAN_SU`, `LICH_PHAN_CA`, `CA_LAM`, `NHAT_KY_DANG_NHAP`, `NHAT_KY_THAO_TAC`, `HANG_HOA`, `PHIEU_NHAP_XUAT_KHO`, `CHI_TIET_PHIEU_KHO`, `THIET_BI`, `LICH_SU_BAO_TRI`.
- **Training & AI**: `HO_SO_TAP_LUYEN`, `MUC_TIEU_TAP`, `MAU_LICH_TAP`, `MAU_BUOI_TAP`, `MAU_BAI_TAP`, `BAI_TAP`, `KE_HOACH_TAP_LUYEN`, `CHI_TIET_KE_HOACH`, `BUOI_TAP`, `CHI_TIET_BUOI_TAP`, `CHI_SO_CO_THE`, `CHECKIN_NGHI_NGOI`, `CHECKIN_DAU_CO`, `KET_QUA_PHAN_TICH_AI`, `CHI_TIET_LAN_TAP_AI`, `CHI_TIET_LOI_AI`, `THONG_BAO_DA_DOC`.
- **Nutrition**: `HO_SO_DINH_DUONG`, `THUC_PHAM`, `NOI_BAN`, `GIA_THUC_PHAM`, `GIA_RIENG_HOI_VIEN`, `MON_AN`, `CONG_THUC_MON`, `BUA_AN_GOI_Y`, `NGUYEN_LIEU_DA_MUA`, `NGUONG_AN_TOAN`.

**SQL scripts** in `database/` (always pass `-I` for `QUOTED_IDENTIFIER ON` and `-f 65001` for UTF-8 Vietnamese):
```powershell
sqlcmd -S .\SQLEXPRESS -E -C -I -d FitGymDev -b -f 65001 -i database\<script>.sql
```

| File | Purpose |
|---|---|
| `FitGym_schema.sql` | Full schema for an empty database (generated from migrations) |
| `FitGym_danh_muc.sql` | Minimum catalog: sample packages, 27 exercises with guides, and 6 schedule templates |
| `FitGym_dinh_duong.sql` | Safety thresholds (`NGUONG_AN_TOAN`) and stores (`NOI_BAN`) |
| `FitGym_thuc_pham.sql` | Base 30 foods, 16 dishes, 52 recipe rows, and retail prices |
| `FitGym_thuc_pham_bo_sung.sql` | Additional 20 foods (meat, fish, dairy, fruit), 12 dishes, 43 recipe rows, and retail prices (brings total to 50 foods, 36 dishes, 124 recipe lines; idempotent) |
| `FitGym_thuc_pham_vi_chat_va_dam.sql` | Populates Carb, Fiber, and Potassium per 100g for all 50 foods and adds 8 affordable Vietnamese high-protein foods + 8 dishes (brings total to 58 foods, 36 dishes, 124 recipe rows; idempotent) |
| `FitGym_thuc_pham_nhom_va_chat_beo.sql` | Assigns 6 food categories (`NhomThucPham`) across all foods and adds 3 healthy fat sources (`Quả bơ`, `Dầu đậu nành`, `Hạt điều rang`) with retail prices (brings total to 61 foods; idempotent) |
| `FitGym_views.sql` | Views `vw_DoanhThuTheoNgay`, `vw_TonKho`, `vw_TinhTrangDangKy`, `vw_LichMau`, `vw_DanhGiaAI`, `vw_TruyVetCa`, `vw_ChenhLechCa` |
| `FitGym_vong20_du_lieu.sql`, `FitGym_sdt_hoi_vien.sql` | Sample staff roster (`NHAN_SU`, `LICH_PHAN_CA`) and sample member phone numbers |
| `du_lieu_mau_hoi_vien.sql` | Sample workout, body-metric, check-in, and AI history for testing the member app |
| `phan_quyen.sql` | Least-privilege roles: `fitgym_ungdung` and `fitgym_baocao` |
| `kiem_thu_rang_buoc.sql`, `kiem_thu_phan_quyen.sql`, `kiem_tra_truy_vet_ca.sql` | Automated SQL verification suites (constraints 409/409, roles 11/11, shift tracing) |
| `sao_luu_phuc_hoi.sql` | `COPY_ONLY` backup with `CHECKSUM` and `RESTORE VERIFYONLY` |

## 7. Installation guide (from scratch on a new Windows machine)

### 7.1. Prerequisites
- Windows 10/11 (64-bit) with PowerShell 5.1+
- [.NET 9 SDK](https://dotnet.microsoft.com/download/dotnet/9.0)
- [SQL Server Express](https://www.microsoft.com/en-us/sql-server/sql-server-downloads) (named instance `.\SQLEXPRESS`, Windows Authentication enabled) and `sqlcmd`
- [Flutter 3 SDK](https://docs.flutter.dev/get-started/install/windows) (with Windows desktop and/or Android toolchain)
- Optional: Node.js 18+ (for `.cjs` tests) and Python 3.11+ (for `tools/ai_eval` and `tools/visuals`)

Verify tools before starting:
```powershell
dotnet --version
sqlcmd -S .\SQLEXPRESS -E -C -I -Q "SELECT @@VERSION"
flutter --version
```

### 7.2. Clone and restore
```powershell
git clone https://github.com/DuyNguyenVu2311/Fit_Gym.git
cd Fit_Gym
dotnet restore FitGym.sln
dotnet tool restore
```

### 7.3. Create and seed the database (`FitGymDev`)
The development connection string in `src/FitGym.Web/appsettings.Development.json` and `src/FitGym.Api/appsettings.Development.json` points to `Server=.\SQLEXPRESS;Database=FitGymDev;Trusted_Connection=True;TrustServerCertificate=True`. For another SQL Server instance, set the environment variable `ConnectionStrings__FitGym`.

1. Create the database and apply all EF Core migrations:
   ```powershell
   dotnet tool run dotnet-ef database update `
     --project src/FitGym.Infrastructure/FitGym.Infrastructure.csproj `
     --startup-project src/FitGym.Api/FitGym.Api.csproj `
     --context FitGymDbContext
   ```
   *(Alternative without EF CLI: create an empty database `FitGymDev` in SSMS/sqlcmd and run `database/FitGym_schema.sql`.)*
2. Seed the minimum catalog, nutrition data, and views (run in this exact order):
   ```powershell
   foreach ($file in @(
     "database\FitGym_danh_muc.sql",
     "database\FitGym_dinh_duong.sql",
     "database\FitGym_thuc_pham.sql",
     "database\FitGym_thuc_pham_bo_sung.sql",
     "database\FitGym_thuc_pham_vi_chat_va_dam.sql",
     "database\FitGym_thuc_pham_nhom_va_chat_beo.sql",
     "database\FitGym_views.sql"
   )) {
     sqlcmd -S .\SQLEXPRESS -E -C -I -d FitGymDev -b -f 65001 -i $file
     if ($LASTEXITCODE -ne 0) { throw "Failed on $file" }
   }
   ```
3. Verify all database constraints (expected: 409/409 PASS, 0 failed):
   ```powershell
   sqlcmd -S .\SQLEXPRESS -E -C -I -d FitGymDev -f 65001 -i database\kiem_thu_rang_buoc.sql
   ```

### 7.4. Configure local secrets (not stored in Git)
Staff PINs, the HMAC pepper, and any demo member password are stored in .NET User Secrets for `src/FitGym.Web` (never committed to Git). Replace the placeholders below with your own values:
```powershell
dotnet user-secrets --project src/FitGym.Web set "StaffPin:Pepper" "<random-32+-char-secret>"
dotnet user-secrets --project src/FitGym.Web set "StaffPin:Seed:admin" "<6-digit-manager-pin>"
dotnet user-secrets --project src/FitGym.Web set "StaffPin:Seed:Fit_Gym1" "<6-digit-morning-staff-pin>"
dotnet user-secrets --project src/FitGym.Web set "StaffPin:Seed:Fit_Gym2" "<6-digit-afternoon-staff-pin>"
dotnet user-secrets --project src/FitGym.Web set "SampleData:MemberPassword" "<demo-member-password>"
```
A brand-new database has no staff account yet, so create the manager first: start the web app once with the two bootstrap variables, wait until it listens, then stop it with `Ctrl+C`.
```powershell
$env:FITGYM_BOOTSTRAP_ADMIN_USER="admin"
$env:FITGYM_BOOTSTRAP_ADMIN_PASSWORD="<temp-password>"
dotnet run --project src/FitGym.Web --launch-profile http
```
Then store the PIN hashes (accounts that do not exist yet are skipped):
```powershell
dotnet run --project tools/FitGym.SampleData -- set-staff-pins
```
Sign in as the manager and create the counter accounts `Fit_Gym1` and `Fit_Gym2` with their PINs on the staff accounts page.

### 7.5. Download face recognition models (optional, ~39 MB, not in Git)
```powershell
powershell -ExecutionPolicy Bypass -File scripts/get-face-models.ps1
```

### 7.6. Run Web, API, and Member App
Open three PowerShell terminals from the repository root:

**Terminal 1 — Staff Web (`http://localhost:5057/Account/Login`):**
```powershell
dotnet run --project src/FitGym.Web --launch-profile http
```

**Terminal 2 — Member & Door API (`http://localhost:5202`):**
```powershell
$env:Gate__ApiKey = "<random-key-32-chars-or-more>"
dotnet run --project src/FitGym.Api --launch-profile http
```
Confirm the API and database connection:
```powershell
Invoke-RestMethod http://localhost:5202/api/health
```

**Terminal 3 — Flutter Member App:**
```powershell
cd mobile/fit_gym_mobile
flutter pub get

# Windows desktop
flutter run -d windows --dart-define=FITGYM_API_URL=http://localhost:5202 --dart-define=FITGYM_GATE_KEY=<same-gate-key>

# Or Web (Chrome)
flutter run -d chrome --dart-define=FITGYM_API_URL=http://localhost:5202
```

**Android (emulator or physical phone):**
- The app includes the `INTERNET` permission and `usesCleartextTraffic` for local development. Without `FITGYM_API_URL`, Android builds default to `http://10.0.2.2:5202` (the host PC from an Android emulator).
- Emulator:
  ```powershell
  flutter emulators --launch <emulator-id>
  flutter run -d emulator-5554
  ```
- Physical phone on the same Wi-Fi: start `FitGym.Api` on all interfaces (`dotnet run --project src/FitGym.Api --no-launch-profile --urls http://0.0.0.0:5202`), allow TCP port `5202` in Windows Firewall, and run:
  ```powershell
  flutter run -d <device-id> --dart-define=FITGYM_API_URL=http://<PC-LAN-IP>:5202
  ```
  Face enrolment only runs on the Windows build with a webcam; on Android it shows a message instead of opening the camera. The AI Squat check has Android camera code that has not been tried yet.

### 7.7. First-time gym setup
1. Sign in to the staff web (`http://localhost:5057/Account/Login`) as **Quản lý** using the 6-digit manager PIN from step 7.4.
2. Fill in **Thông tin đơn vị** (gym name and address).
3. Review or create packages under **Gói tập** (1 month, 3 months, day pass).
4. Register a member at **Đăng ký gói** and issue an app account (**Cấp tài khoản app**) on the member detail page.
5. Sign in to the Flutter app using the member's phone number and temporary password.

**Backup and restore:**
```powershell
sqlcmd -S .\SQLEXPRESS -E -C -I -v TenCSDL="FitGymDev" TepBak="C:\Users\Public\FitGymDev.bak" -i database/sao_luu_phuc_hoi.sql
```
Keep `.bak` files in a restricted folder because they contain password hashes, PIN hashes, and face vectors.

## 8. Screenshots & demo
Member app (sample data, captured from Flutter web at 393 px):

| Today | Training | Progress |
|---|---|---|
| ![Today](docs/design/v3/01_home.png) | ![Training calendar](docs/design/v3/02_training.png) | ![Progress](docs/design/v3/03_progress.png) |
| **Library** | **Account** | **Notifications** |
| ![Library](docs/design/v3/04_library.png) | ![Account](docs/design/v3/05_account.png) | ![Notifications](docs/design/v3/06_notifications.png) |
| **Packages & contracts** | **History** | **Face check-in** |
| ![Packages and contracts](docs/design/v3/07_subscriptions.png) | ![History](docs/design/v3/08_history.png) | ![Face check-in](docs/design/v3/09_face.png) |

Staff web (dark theme by default, sample data):

| Sign-in | Check-in | Members |
|---|---|---|
| ![Sign-in](docs/design/web/screens/01_login.png) | ![Check-in](docs/design/web/screens/02_checkin.png) | ![Members](docs/design/web/screens/03_members.png) |
| **Sales** | **Shift close** | **Reports** |
| ![Sales](docs/design/web/screens/04_sales.png) | ![Shift close](docs/design/web/screens/05_shifts.png) | ![Reports](docs/design/web/screens/06_reports.png) |

A 3–5 minute demo video link will be added after final recording.

## 9. Testing
- **Build & backend suites** (stop any running `FitGym.Api`/`FitGym.Web` first):
  ```powershell
  dotnet build FitGym.sln
  dotnet run --project tests/FitGym.NutritionTests
  dotnet run --project tests/FitGym.RegistrationRulesTests
  dotnet run --project tests/FitGym.TrainingFunctionalTests
  dotnet run --project tests/FitGym.ApiFunctionalTests
  dotnet run --project tests/FitGym.WebWorkflowTests
  dotnet run --project tests/FitGym.ReportsFunctionalTests
  dotnet run --project tests/FitGym.WarehouseFunctionalTests
  dotnet run --project tests/FitGym.FaceTests
  dotnet run --project tests/FitGym.CounterRulesTests
  dotnet run --project tests/FitGym.FunctionalTests
  dotnet run --project tests/FitGym.EquipmentFunctionalTests
  dotnet run --project tests/FitGym.OrganizationTests
  ```
  `CounterRulesTests`, `FunctionalTests`, `EquipmentFunctionalTests` and `OrganizationTests` write data, so point them at a restored copy of the database with `FITGYM_TEST_CONNECTION`.
- **Database constraints**: `sqlcmd -S .\SQLEXPRESS -E -C -I -d FitGymDev -f 65001 -i database\kiem_thu_rang_buoc.sql` (409/409 PASS).
- **Flutter**:
  ```powershell
  cd mobile/fit_gym_mobile
  flutter analyze
  flutter test --no-pub
  ```
- **JavaScript**: `node tests/registration-flow.test.cjs`.
- **Python tools**:
  ```powershell
  .venv-ai-eval\Scripts\python.exe -m unittest discover -s tools/ai_eval
  .venv-ai-eval\Scripts\python.exe -m unittest discover -s tools/visuals
  ```

## 10. Team members & contributions
| Member | Contribution |
|---|---|
| Nguyễn Vũ Duy (MSSV 2380600369, 23DTHC6) | Sole developer: requirements, data model, staff web, API, Flutter app, nutrition module, AI form check, face check-in, tests, and documentation |

Supervisor: ThS. Phan Đức Trí, HUTECH.

## 11. Limitations & future improvements
- Single gym site per installation; multi-branch management is out of scope.
- QR payments are confirmed manually by staff; automatic payment gateway webhooks (VietQR/PayOS) are not integrated.
- Face check-in uses a laptop/phone camera in "door scanner" mode with blink liveness only and does not trigger a physical turnstile or door lock.
- The AI Squat form check is experimental (Push-up is switched off and left as future work); real-video evaluation metrics are pending (`tools/ai_eval/KICH_BAN.md`).
- In the nutrition catalog, 3 foods (`Đậu nành (hạt)`, `Giá đậu tương`, `Rau đay`) currently lack retail price entries (members can enter custom prices), and `DuongTuDoGMoi100G`/`MuoiGMoi100G` remain `0` because the source tables do not separate free sugars or salt.
- The Android app was run on an Android 15 emulator (API 35) on 23/12/2026; a physical-device run and iOS support are pending; OpenCvSharp face recognition targets Windows.
