# Sơ đồ dự án Fit_Gym (lấy từ Graphify)

Nguồn: đồ thị mã của Graphify cho repo `DuyNguyenVu2311/Fit_Gym`, dựng ngày 06/12/2026 tại commit `bcc9168`. Đồ thị có 3.766 nút, 8.225 cạnh, 254 cụm. Các cạnh dưới đây lấy từ `graphify_file_neighbors` và `graphify_rank_files`.

Giới hạn: HEAD hiện là `053c96f`, cộng nhiều thay đổi chưa commit. Những gì sau `bcc9168` không có trong đồ thị: `figure_real.dart`, `muscle_rig_cells.dart`, `assets/models/`, các migration mới. Sơ đồ người 3D ở mục 6 được dựng bằng cách đọc dòng `import` trong mã hiện tại, không lấy từ Graphify. Khi mã và file này khác nhau, theo mã.

Đọc kèm: `context.md` (bối cảnh, tiến độ), `PROJECT_KNOWLEDGE_BASE.md` (schema, quy tắc nghiệp vụ), `CLAUDE.md` (quy tắc sửa code).

## 1. Các tầng

```mermaid
flowchart LR
  subgraph Clients
    APP[Flutter app<br/>mobile/fit_gym_mobile]
    BROWSER[Trình duyệt nhân viên, quản lý]
  end
  subgraph Server[".NET 9"]
    API[FitGym.Api<br/>Minimal API, JWT]
    WEB[FitGym.Web<br/>ASP.NET Core MVC]
    APPL[FitGym.Application<br/>interface, entity, hằng trạng thái]
    INFRA[FitGym.Infrastructure<br/>service, EF Core, Identity, OpenCV]
  end
  DB[(SQL Server<br/>FitGymDev)]
  APP -->|HTTP JSON| API
  BROWSER --> WEB
  API --> INFRA
  WEB --> INFRA
  INFRA --> APPL
  API --> APPL
  WEB --> APPL
  INFRA --> DB
```

Điểm vào: `src/FitGym.Api/Program.cs` và `src/FitGym.Web/Program.cs`. Cả hai gọi `.AddFitGymInfrastructure()` trong `src/FitGym.Infrastructure/DependencyInjection.cs`.

## 2. Đăng ký service (DependencyInjection.cs)

Mỗi interface ở `src/FitGym.Application/Features/<X>/` có một lớp cài đặt ở `src/FitGym.Infrastructure/Features/<X>/`.

```mermaid
flowchart LR
  DI[AddFitGymInfrastructure]
  DI --> IMemberService --> MemberService
  DI --> IPackageService --> PackageService
  DI --> IRegistrationService --> RegistrationService
  DI --> IPromotionService --> PromotionService
  DI --> IFreezeService --> FreezeService
  DI --> IMembershipPaymentConfirmation --> MembershipPaymentConfirmation
  DI --> ICheckInService --> CheckInService
  DI --> ICheckInCodeService --> CheckInCodeService
  DI --> IFaceService --> FaceService
  DI --> IFaceEmbedder --> OpenCvFaceEmbedder
  DI --> IEquipmentService --> EquipmentService
  DI --> IWarehouseService --> WarehouseService
  DI --> IReportService --> ReportService
  DI --> IOrganizationService --> OrganizationService
  DI --> IOnboardingService --> OnboardingService
  DI --> ITrainingFoundationService --> TrainingFoundationService
  DI --> IPlanSuggestionService --> PlanSuggestionService
  DI --> IWorkoutLogService --> WorkoutLogService
  DI --> FitGymDbContext
```

## 3. Cơ sở dữ liệu

- `src/FitGym.Infrastructure/Persistence/FitGymDbContext.cs`: `FitGymDbContext` (kế thừa Identity), `AppUser : IdentityUser<int>`. Cạnh nặng nhất (76) là tới `src/FitGym.Application/Models/GymEntities.cs`, nơi khai báo entity tên tiếng Việt (`BaiTap`, `BaoLuu`, `BuoiTap`, `CaLam`, `ChiSoCoThe`, `ChiTietBuoiTap`, `ChiTietKeHoach`...). `OrganizationEntities.cs` khai báo `CoSo`, `DonViSuDung`.
- Migration EF: `src/FitGym.Infrastructure/Persistence/Migrations/` (trong đồ thị: từ `InitialSchema` 08/11/2026 đến `ExerciseGuideMore` 06/12/2026).
- Script SQL viết tay: `database/` (`FitGym_schema.sql`, `FitGym_views.sql`, `phan_quyen.sql`, `kiem_thu_rang_buoc.sql`, `kiem_thu_phan_quyen.sql`, `sao_luu_phuc_hoi.sql`, `truy_van_kiem_chung.sql`...).

Các nơi dùng `FitGymDbContext` trực tiếp, ngoài các service:

```mermaid
flowchart RL
  CTX[FitGymDbContext]
  MemberEndpoints --> CTX
  MemberTrainingEndpoints --> CTX
  MemberWorkoutEndpoints --> CTX
  MemberPlanEndpoints --> CTX
  MemberFaceEndpoints --> CTX
  GateEndpoints --> CTX
  HomeController --> CTX
  AuditLog --> CTX
  SampleData[tools/FitGym.SampleData] --> CTX
```

## 4. API cho app (src/FitGym.Api/Features)

| File | Việc chính |
|---|---|
| `Member/MemberEndpoints.cs` | đăng nhập, refresh token, gói tập, gia hạn, mã check-in |
| `Member/MemberTrainingEndpoints.cs` | đổi mật khẩu, chỉ số cơ thể, bài tập, onboarding, hồ sơ tập |
| `Member/MemberWorkoutEndpoints.cs` | ghi buổi tập, xóa set, kết thúc, lịch sử, mức hoạt động cơ |
| `Member/MemberPlanEndpoints.cs` | kế hoạch hiện tại, áp dụng, tiến bộ, thông báo |
| `Member/MemberFaceEndpoints.cs` | đăng ký, xem, rút dữ liệu khuôn mặt |
| `Gate/GateEndpoints.cs` | cổng check-in bằng khuôn mặt (khóa `Gate:ApiKey`) |
| `Organization/OrganizationEndpoints.cs` | thương hiệu, thông tin cơ sở |

## 5. Web quản trị (src/FitGym.Web)

Controller trong `Controllers/`: `AccountController`, `HomeController`. Trong `Features/`: `Accounts`, `AuditLog`, `CheckIns`, `Equipment`, `Freezes`, `Members`, `MemberAccounts`, `Organization`, `Packages`, `Promotions`, `Registrations`, `Reports`, `Sales`, `Shifts`, `Training`, `Goods`, `WarehouseDocuments`. View nằm ở `Views/<Tên>/`.

## 6. App Flutter (mobile/fit_gym_mobile/lib)

```mermaid
flowchart TD
  main[main.dart] --> app[app.dart FitGymApp]
  app --> login[features/auth/login_page]
  app --> onboarding[onboarding/onboarding_page]
  app --> home[features/home/member_home_page]
  home --> homeTab[home_tab]
  home --> checkin[check_in_sheet]
  home --> schedule[member/schedule_page]
  home --> progress[member/progress_page]
  home --> exercises[member/exercises_page]
  home --> subs[member/subscriptions_page]
  subs --> renewal[member/renewal_page]
  home --> workout[workout/workout_log_page]
  home --> face[face/face_enroll_page, face_settings_page]
  home --> ai[ai/squat_check, ai_history_page]
  login --> api[core/network/api_client.dart ApiClient]
  homeTab --> api
  schedule --> api
  progress --> api
  exercises --> api
  renewal --> api
  workout --> api
  face --> api
  ai --> api
  onboarding --> api
  api --> token[token_store.dart]
  api --> models[member_models, plan_models, renewal_models,<br/>training_models, workout_models, onboarding_models]
  api -->|HTTP| API[(FitGym.Api)]
```

Người 3D trong màn chi tiết bài tập (dựng từ `import` hiện tại, chưa có trong Graphify):

```mermaid
flowchart LR
  exercises[exercises_page.dart ExerciseDetailPage] --> f3d[core/ui/figure3d.dart<br/>Motion, poseAt, hình vẽ dự phòng]
  f3d --> real[core/ui/figure_real.dart<br/>three_js, tắt trên web]
  real --> cells[muscle_rig_cells.dart]
  real --> glb[(assets/models/human-muscle-rig.lite.glb)]
  motions[exercise_motions.dart] --> f3d
  training[training_models.dart] --> f3d
```

## 7. Kiểm thử

- .NET: `tests/FitGym.*Tests` (mỗi thư mục là một chương trình console gọi `AddFitGymInfrastructure` và `FitGymDbContext`), thêm script hợp đồng `tests/*.ps1` và `tests/*.test.cjs`.
- Flutter: `mobile/fit_gym_mobile/test/` (gọi `ApiClient` với client giả) và `integration_test/figure_perf_test.dart`.
