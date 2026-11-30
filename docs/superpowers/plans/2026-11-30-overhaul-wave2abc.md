# Overhaul Wave 2A–2C Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans (owner chose inline execution) to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Members log weight and reps (or seconds) for every set, get a session summary, and receive realistic plans; staff describe exercises with fixed muscle groups, measure type and equipment.

**Architecture:** One EF Core migration adds the logging tables and columns. A new `IWorkoutLogService` (Application) / `WorkoutLogService` (Infrastructure) owns set logging and summaries; `MemberWorkoutEndpoints` exposes it. `PlanSuggestionRules.Build` is rewritten with the v2 rules. Flutter gets a `WorkoutLogPage` and `WorkoutSummaryPage` that replace `SessionPage` and the "Đánh dấu hoàn thành" button.

**Tech Stack:** .NET 9, EF Core 9 (SQL Server), ASP.NET Core Minimal API, Flutter.

**Spec:** `docs/superpowers/specs/2026-11-30-app-overhaul-v2-design.md` (sections 4–7).

## Global Constraints
- Member id always from the token; another member's session or set returns 404. Errors: 400 `{ message }` in Vietnamese.
- DTO names `MemberXxxDto`; services return `OperationResult` / `OperationResult<T>`.
- Fixed muscle groups: Ngực, Lưng, Vai, Tay trước, Tay sau, Bụng, Mông, Đùi trước, Đùi sau, Bắp chân.
- `LoaiDoLuong` values: `SoLan`, `ThoiGian`. A set row has exactly one of `SoLan`, `ThoiGianGiay`.
- Rule values are starting values not yet confirmed by a coach; they live in `PlanRuleSettings` (one static class) so they can be changed in one place.
- Backend tests are console apps using `Ensure(...)`; Flutter tests are widget tests with `MockClient`.
- Branch `overhaul-wave2`; commits in the owner's name, English messages, no AI trailers.

## Review Focus
1. Logging a set for a session of a plan that is `DaKetThuc` (old plan): allowed only if the session belongs to the member; must not reopen the plan. Test in Task 3.
2. Re-sending the same set (double tap, network retry): updates the row, never creates a duplicate (UNIQUE). Test in Task 3.
3. Finishing a session with zero logged sets: rejected with 400 "Chưa ghi hiệp nào", so empty sessions do not count as done. Test in Task 3.
4. Timed exercise (Plank) logged with reps, or reps exercise logged with seconds: 400. Test in Task 3.
5. Plan for 30 minutes with only bodyweight equipment: 3 exercises, none needing a barbell or dumbbell. Test in Task 4.

---

### Task 1: Migration, entities and fixed muscle groups

**Files:**
- Modify: `src/FitGym.Application/Models/GymEntities.cs` (`BaiTap`: `LoaiDoLuong` string(10) default `SoLan`, `CoTa` bool, `DungCu` string(30)?, `LaBaiChinh` bool; `ChiTietKeHoach`: `ThoiGianGiay` int?; `HoSoTapLuyen`: `NoiTap` string(20)?, `DungCu` string(200)?, `NhomCoUuTien` string(200)?, `CanNangMucTieuKg` decimal(5,1)?; new `ChiTietBuoiTap`, `ChiSoCoThe`)
- Modify: `src/FitGym.Infrastructure/Persistence/FitGymDbContext.cs` (tables `CHI_TIET_BUOI_TAP`, `CHI_SO_CO_THE`; checks `CK_CHI_TIET_BUOI_TAP_DoLuong` "([SoLan] IS NULL AND [ThoiGianGiay] IS NOT NULL) OR ([SoLan] IS NOT NULL AND [ThoiGianGiay] IS NULL)", `CK_CHI_TIET_BUOI_TAP_HiepSo` "[HiepSo] > 0", non-negative checks; `CK_CHI_SO_CO_THE_ChieuCao` 50–250, `CK_CHI_SO_CO_THE_CanNang` 20–300; `CK_BAI_TAP_LoaiDoLuong` in ('SoLan','ThoiGian'); unique indexes as spec §5)
- Create: migration `OverhaulWorkoutLogging` (`dotnet ef migrations add` from `src/FitGym.Infrastructure` with startup `src/FitGym.Web`)
- Create: `src/FitGym.Application/Features/Training/MuscleGroups.cs` (`public static class MuscleGroups { public static readonly string[] All; public static bool IsValid(string) }`)
- Modify: `TrainingFoundationService.CreateExerciseAsync/UpdateExerciseAsync` reject a group outside `MuscleGroups.All` ("Nhóm cơ không hợp lệ.") and accept the new fields; `ExerciseRequest` gains `LoaiDoLuong`, `CoTa`, `DungCu`, `LaBaiChinh`.
- Modify: web `TrainingController` + `Views/Training/ExerciseForm.cshtml` (group select, measure select, equipment select, two checkboxes)
- Test: `tests/FitGym.TrainingFunctionalTests/Program.cs`

- [ ] Step 1: tests — invalid group "Chân" rejected; a `CHI_TIET_BUOI_TAP` row with both `SoLan` and `ThoiGianGiay` set violates the check (`DbUpdateException`); duplicate (`MaBuoiTap`,`MaBaiTap`,`HiepSo`) violates the unique index.
- [ ] Step 2: run `dotnet run --project tests/FitGym.TrainingFunctionalTests` — FAIL (build errors).
- [ ] Step 3: entities, config, migration, `MuscleGroups`, service validation, web form; `dotnet ef database update`.
- [ ] Step 4: tests PASS; `dotnet run --project tests/FitGym.WebWorkflowTests` PASS.
- [ ] Step 5: data step for the dev catalog (scratch script, not committed): set the 10 sample exercises per spec §5 (English names, fixed groups, measure type, equipment, main lifts).
- [ ] Step 6: commit "Add workout logging tables and fixed exercise attributes".

### Task 2: Mobile models for the new exercise fields
**Files:** `mobile/fit_gym_mobile/lib/features/member/training_models.dart`, `plan_models.dart`, API DTOs in `MemberTrainingEndpoints.cs` / `MemberPlanEndpoints.cs` (add `loaiDoLuong`, `coTa`, `thoiGianGiay`); tests `test/member_training_api_test.dart`.
- [ ] Step 1: test parses `loaiDoLuong`/`thoiGianGiay` and defaults to `SoLan` when absent.
- [ ] Step 2–4: implement, run `flutter test`, `dotnet build`.
- [ ] Step 5: commit "Expose measure type and timed sets to the app".

### Task 3: Set logging service and API
**Files:**
- Create: `src/FitGym.Application/Features/Training/IWorkoutLogService.cs` with records `LoggedSet(int ExerciseId, int SetNumber, int? Reps, int? Seconds, decimal? WeightKg)`, `ExerciseLog(int ExerciseId, string Name, string Measure, bool UsesWeight, int PlannedSets, int? PlannedReps, int? PlannedSeconds, int RestSeconds, IReadOnlyList<LoggedSet> Sets, IReadOnlyList<LoggedSet> Previous)`, `SessionLog(int SessionId, DateTime Date, string Status, IReadOnlyList<ExerciseLog> Exercises)`, `SessionSummary(int SessionId, int Sets, decimal VolumeKg, int Minutes, IReadOnlyList<string> NewRecords)`; methods `GetLogAsync(memberId, sessionId)`, `SaveSetAsync(memberId, sessionId, LoggedSet)`, `DeleteSetAsync(memberId, sessionId, exerciseId, setNumber)`, `FinishAsync(memberId, sessionId, DateTime startedUtc)`.
- Create: `src/FitGym.Infrastructure/Features/Training/WorkoutLogService.cs`; register in `DependencyInjection`.
- Create: `src/FitGym.Api/Features/Member/MemberWorkoutEndpoints.cs` (`GET .../log`, `PUT .../sets`, `DELETE .../sets/{exerciseId}/{setNumber}`, `POST .../finish` body `{ startedAtUtc }`).
- Test: `tests/FitGym.TrainingFunctionalTests/Program.cs`, `tests/FitGym.ApiFunctionalTests/Program.cs`.
- Rules: `Previous` = sets of the same exercise in the member's most recent other session that has logged sets; new record = a set whose `WeightKg` (or reps for bodyweight, seconds for timed) beats every earlier logged set of that exercise; volume = Σ kg × reps; minutes = now − startedUtc, clamped 1–300.
- [ ] Step 1: tests for Review Focus 1–4, another member → 404, summary volume for 2 sets (40 kg × 10, 40 kg × 8 = 720), new record detected on a heavier set.
- [ ] Step 2: FAIL → Step 3: implement → Step 4: both console tests PASS.
- [ ] Step 5: commit "Log sets and summarise sessions through the member API".

### Task 4: Realistic plan rules
**Files:** `src/FitGym.Application/Features/Training/IPlanSuggestionService.cs` (`PlanSuggestionRules.Build` rewrite, `PlanRuleSettings`), `PlanSuggestionService.SuggestAsync` (copy `ThoiGianGiay`), tests in `TrainingFunctionalTests`.
- Values from spec §7: exercises per session 30→3, 45→4, 60→5, 90→6 (max 6); main lifts first; at most 2 exercises per muscle group per session; goal → sets × reps / rest (Tăng cơ 3 × 10 / 90 s, Giảm mỡ 3 × 12 / 45 s, Tăng sức bền 2 × 15 / 30 s, Duy trì thể lực 3 × 10 / 60 s; planned reps = lower bound of each range except Tăng cơ uses 10); "Mới bắt đầu" −1 set (min 1); timed exercises 30 s (Mới bắt đầu) else 45 s; filter by `HoSoTapLuyen.DungCu` when set; prefer `NhomCoUuTien`.
- [ ] Step 1: tests — 60 min → 5 per day; main lift precedes accessory; Plank gets `ThoiGianGiay` 30 for a beginner and no reps; Review Focus 5; determinism kept; existing "3 days" and "12 sessions in 4 weeks" tests still pass.
- [ ] Step 2–4: FAIL → implement → PASS (Training + Api console tests).
- [ ] Step 5: commit "Suggest plans with realistic volume, order and timed sets".

### Task 5: Workout logger and summary in the app
**Files:**
- Create: `mobile/fit_gym_mobile/lib/features/workout/workout_log_page.dart`, `workout_summary_page.dart`, `workout_models.dart`; `ApiClient` methods `loadSessionLog`, `saveSet`, `deleteSet`, `finishSession`.
- Modify: `home_tab.dart` (start button → `WorkoutLogPage`), `schedule_page.dart` (remove "Đánh dấu hoàn thành"; "Bắt đầu buổi tập" for any planned day; delete `SessionPage`).
- Test: `test/workout_log_test.dart`; update `member_plan_test.dart`, `home_tab_test.dart`.
- Behaviour: table per exercise `Hiệp | Lần trước | kg | Lần/Giây | ✓`, inputs prefilled from `Previous` (else planned values), ✓ saves and starts the rest timer (`restSeconds`), add/remove set, elapsed timer in header, "Kết thúc buổi tập" → summary page (sets, volume with dot grouping + " kg", minutes, new records) → back to Home reloaded.
- [ ] Step 1: tests — prefilled previous values shown; ✓ sends PUT with the edited kg and reps and shows rest countdown; timed exercise shows only a seconds field; finish shows summary with "720 kg"; schedule no longer shows "Đánh dấu hoàn thành".
- [ ] Step 2–4: FAIL → implement → `flutter analyze` and `flutter test` PASS.
- [ ] Step 5: commit "Log workouts set by set with a session summary".

### Task 6: Verify and document
- [ ] `dotnet build`, all console tests used above, `flutter test`; run API + app on Windows; owner checks the logger.
- [ ] Update `context.md` 7–8 (local), `PROJECT_KNOWLEDGE_BASE.md`, list report changes (ERD, 3NF, RBTV for `CHI_TIET_BUOI_TAP`, `CHI_SO_CO_THE`, new columns; use case "Ghi buổi tập").
- [ ] Commit "Document wave 2A–2C".
