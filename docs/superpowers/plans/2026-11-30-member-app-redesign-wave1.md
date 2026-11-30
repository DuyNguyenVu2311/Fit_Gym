# Member App Redesign, Wave 1 Implementation Plan (v2)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Rebuild the look of the 11 existing member app screens on a new light design system, and add the "Mã vào cửa" check-in QR on Home, without changing the database or the server.

**Architecture:** Design tokens and shared widgets live in `lib/core/ui/`; every screen is rebuilt on them. A self-drawn `BodyFigure` (CustomPainter) highlights muscle groups and is reused by Home, Schedule, Exercises and later Analysis. Data still comes from the existing `ApiClient`; the only new client call is `loadCheckInCode()`.

**Tech Stack:** Flutter (Dart ^3.13), `http`, `qr_flutter` 4.1.0 (BSD-3), `lucide_icons_flutter` (ISC, pin the version `flutter pub add` resolves), bundled fonts Be Vietnam Pro and Barlow Condensed (OFL).

**Spec:** `docs/superpowers/specs/2026-11-30-app-redesign-design.md` (sections 5 and 6). Approved mockups: `docs/design/redesign-mockups.html`.

**Branch:** work on `redesign-wave1` from `main`; merge and push only after Task 9 and the owner's review.

## Global Constraints
- Light theme only. Colors: bg `#F7F5F0`, card `#FFFFFF`, raised `#EFECE5`, text `#1A1A17` / `#55524B` / `#78746B`, hairline = text primary at 8%, negative `#DC2626`, positive `#16A34A`. Accent `#D63B12` with white text. Plate colors for data only: red `#D63B12`, blue `#2563EB`, yellow `#F2B200`, green `#16A34A`, empty `#E4E0D7`.
- Fonts: Be Vietnam Pro 400/500/600 for UI; Barlow Condensed 600 only for large numbers; numbers use `FontFeature.tabularFigures()`.
- Icons: lucide outline icons at 18 px, colored by text role. No emoji, no gradients, no glow, no all-caps labels, no exclamation marks, short labels without trailing period.
- Every tappable element is at least 44×44; icon-only buttons have a `Semantics`/`tooltip` label in Vietnamese.
- Radius: card 16, button 12, chip/row 8–10. Button height 52. Page padding 20. Spacing on a 4 px grid.
- Motion: one curve `Cubic(0.22, 1, 0.36, 1)`; press 150 ms with scale 0.98; screen enter 300 ms.
- Tabs: Trang chủ, Lịch tập, Phân tích, Bài tập, Tài khoản. Sub-screens have no tab bar and a back button.
- Fixed muscle groups: Ngực, Lưng, Vai, Tay trước, Tay sau, Bụng, Mông, Đùi trước, Đùi sau, Bắp chân.
- No database, API or web change in this wave. The onboarding invitation card on Home waits for Wave 2.

## Review Focus
1. No usable package (expired, pending payment, frozen, inactive member): the Home membership card offers `Gia hạn gói` instead of `Mã vào cửa`; if the sheet is opened anyway and `check-in-code` returns 404, it shows the server message, never a blank QR. Tests in Task 4.
2. Device clock ahead of the server, so `expiresAtUtc` already looks past on arrival: the sheet must not refetch in a loop; it counts down from 55 s instead. Test in Task 4.
3. Today is a rest day, today's session is already completed, or there is no plan: Home shows `Hôm nay nghỉ`, `Đã tập xong hôm nay`, or `Đề xuất kế hoạch`; never an empty dark card. Tests in Task 4.
4. A workout of back-side muscles only (Lưng, Tay sau) or a legacy group name ("Chân"): the figure picks the side that shows the highlighted groups, and unknown names highlight nothing without errors. Tests in Task 1.
5. Narrow window (360 px wide on Windows) with long Vietnamese names: no RenderFlex overflow on Home and Exercises. Tests in Tasks 4 and 6 at `Size(360, 780)`.

---

### Task 1: Design system, shared widgets and body figure

**Files:**
- Create: `assets/fonts/BeVietnamPro-Regular.ttf`, `BeVietnamPro-Medium.ttf`, `BeVietnamPro-SemiBold.ttf`, `BarlowCondensed-SemiBold.ttf`, `OFL-BeVietnamPro.txt`, `OFL-BarlowCondensed.txt` (from github.com/google/fonts `ofl/bevietnampro`, `ofl/barlowcondensed`)
- Modify: `pubspec.yaml` (fonts, `qr_flutter: 4.1.0`, `lucide_icons_flutter`)
- Create: `lib/core/ui/fit_tokens.dart`, `fit_theme.dart`, `fit_widgets.dart`, `muscle_groups.dart`, `body_figure.dart`
- Test: `test/ui/muscle_groups_test.dart`, `test/ui/fit_widgets_test.dart`

**Interfaces:**
- Produces:
  - `class FitColors` (static const `bg, card, raised, line, t1, t2, t3, accent, onAccent, negative, positive, plateRed, plateBlue, plateYellow, plateGreen, plateOff`)
  - `class FitText` (static `TextStyle` getters `title28, title22, section15, body15, body14, caption13, label12`; `static TextStyle number(double size, {Color? color})`)
  - `ThemeData buildFitTheme()`
  - `fit_widgets.dart`: `FitButton({required String label, VoidCallback? onPressed, FitButtonKind kind = FitButtonKind.primary, IconData? icon, bool busy = false})`, `enum FitButtonKind { primary, dark, ghost }`; `FitCard({required Widget child, EdgeInsets padding = const EdgeInsets.all(16), Color? color})`; `PlateRow({required int total, int done = 0, Set<int> flagged = const {}, PlateSize size = PlateSize.small, Color? doneColor})`, `enum PlateSize { small, large }`; `FitSectionTitle(String title, {Widget? trailing})`; `FitEmptyState({required IconData icon, required String message, String? actionLabel, VoidCallback? onAction})`; `FitValueRow({required String label, required String value, Color? valueColor, VoidCallback? onTap})`; `FitBackHeader(String title)`; `fitDate(DateTime)` → `dd/MM/yyyy`; `fitShortDate(DateTime)` → `dd/MM`; `fitWeekdayShort(int)` → `T2`…`CN`; `fitWeekdayLong(int)` → `Thứ Hai`…`Chủ nhật`
  - `muscle_groups.dart`: `enum MuscleGroup { chest, back, shoulders, biceps, triceps, abs, glutes, quads, hamstrings, calves }` with `String get label`; `Set<MuscleGroup> muscleGroupsFor(String nhomCoChinh)`
  - `body_figure.dart`: `enum BodySide { front, back }`; `BodyFigure({required Map<MuscleGroup, Color> fills, BodySide side = BodySide.front, double height = 184, Color base = const Color(0xFFD9D4C9), Color empty = FitColors.plateOff})`; `Map<MuscleGroup, Color> highlight(Set<MuscleGroup> groups, Color color)`; `BodySide preferredSide(Set<MuscleGroup> groups)`

Regions per side: front shows chest, shoulders, biceps, abs, quads, calves; back shows back, shoulders, triceps, glutes, hamstrings, calves. `preferredSide` returns the side that shows more of the given groups, front on a tie.

- [ ] **Step 1: Write failing tests**

```dart
// test/ui/muscle_groups_test.dart
test('fixed names map to one group', () {
  expect(muscleGroupsFor('Đùi trước'), {MuscleGroup.quads});
  expect(muscleGroupsFor('Tay sau'), {MuscleGroup.triceps});
});
test('legacy names map to their groups', () {
  expect(muscleGroupsFor('Chân'), {MuscleGroup.quads, MuscleGroup.hamstrings, MuscleGroup.glutes, MuscleGroup.calves});
  expect(muscleGroupsFor(' chân '), muscleGroupsFor('Chân'));
});
test('unknown names give an empty set', () {
  expect(muscleGroupsFor('Toàn thân'), isEmpty);
  expect(muscleGroupsFor(''), isEmpty);
});
test('back-only groups prefer the back view', () {
  expect(preferredSide({MuscleGroup.back, MuscleGroup.triceps}), BodySide.back);
  expect(preferredSide({MuscleGroup.quads}), BodySide.front);
  expect(preferredSide({}), BodySide.front);
});
```

`test/ui/fit_widgets_test.dart`: `PlateRow(total: 4, done: 3, flagged: {2})` renders 4 `Key('plate')` boxes; plate 2 is `plateRed`, plates 1 and 3 are `t1`, plate 4 is `plateOff`. `BodyFigure` front and back with `highlight({MuscleGroup.quads}, FitColors.plateRed)` paint with `tester.takeException()` null. `FitButton(busy: true)` does not call `onPressed` on tap.

- [ ] **Step 2: Run `flutter test test/ui` — FAIL (files missing)**
- [ ] **Step 3: Add fonts and packages (`flutter pub get`), implement the five files.** `muscleGroupsFor` is case- and space-insensitive: each fixed label maps to its group; legacy `Chân` → quads, hamstrings, glutes, calves; `Tay` → biceps, triceps; anything else → empty. `BodyFigure` draws a schematic figure (head, torso, arms, legs as rounded shapes) as in the mockup; regions not in `fills` use `empty`. Each plate in `PlateRow` has `Key('plate')`.
- [ ] **Step 4: Run `flutter test test/ui` — PASS; `flutter analyze` — no issues**
- [ ] **Step 5: Commit** `git commit -m "Add the light design system, shared widgets and body figure"`

---

### Task 2: App shell, tabs and login

**Files:**
- Modify: `lib/app.dart` (theme `buildFitTheme()`), `lib/features/home/member_home_page.dart` (shell: tab bar and tab bodies), `lib/features/auth/login_page.dart`
- Test: `test/member_navigation_test.dart`, `test/widget_test.dart`

**Interfaces:**
- Consumes: Task 1.
- Produces: `MemberHomePage` with tabs in order Trang chủ, Lịch tập, Phân tích, Bài tập, Tài khoản; tab bar 84 high; selected icon `accent`, selected label `t1` weight 500. Phân tích hosts the existing `ProgressPage` until Task 8; Trang chủ hosts the old home body until Task 4.

- [ ] **Step 1: Update tests.** `member_navigation_test.dart`: tab order and labels as above (old `Tiến độ` becomes `Phân tích`); tapping `Lịch tập`, `Phân tích`, `Bài tập`, `Tài khoản` shows each tab's title; the existing paths to exercises, goals and password still work. `widget_test.dart`: login shows the organization name, labelled fields `Tên đăng nhập hoặc email` and `Mật khẩu`, button `Đăng nhập`.
- [ ] **Step 2: Run — FAIL**
- [ ] **Step 3: Implement** shell and login (light background, logo or name, fields with visible labels, primary `FitButton`, error text under the button in `negative`).
- [ ] **Step 4: Run `flutter test` — PASS**
- [ ] **Step 5: Commit** `git commit -m "Move the app shell and login to the new design"`

---

### Task 3: Check-in code client

**Files:**
- Modify: `lib/core/network/api_client.dart`, `lib/features/member/member_models.dart`
- Test: `test/check_in_code_api_test.dart`

**Interfaces:**
- Produces: `class CheckInCode { final String code; final DateTime expiresAtUtc; final int registrationId; factory CheckInCode.fromJson(Map<String, dynamic>) }`; `Future<CheckInCode> ApiClient.loadCheckInCode()` → `GET /api/member/check-in-code`. Server JSON: `{ "code": "...", "expiresAtUtc": "2026-11-30T03:00:00Z", "registrationId": 1246 }`. A 404 throws `ApiException` carrying the server `message`.

- [ ] **Step 1: Write tests:** parses the JSON above with `expiresAtUtc.isUtc == true`; a 404 with `{"message":"Bạn chưa có gói tập dùng được hôm nay."}` throws `ApiException` whose `message` equals that text.
- [ ] **Step 2: Run — FAIL**
- [ ] **Step 3: Implement** with the existing `_get`.
- [ ] **Step 4: Run — PASS**
- [ ] **Step 5: Commit** `git commit -m "Load the member check-in code in the app"`

---

### Task 4: Home tab

**Files:**
- Create: `lib/features/home/home_tab.dart`, `lib/features/home/check_in_sheet.dart`
- Modify: `lib/features/home/member_home_page.dart` (remove old `_HomeTab`)
- Test: `test/home_tab_test.dart` (fixtures must answer every path `loadDashboard()` calls: `me`, `subscriptions/current`, `payments`, `check-ins`, `subscriptions`, plus `training-plans/current` and `training-sessions`)

**Interfaces:**
- Consumes: `ApiClient.loadDashboard()`, `loadCurrentPlan()`, `loadSessions()`, `loadCheckInCode()`; `BodyFigure`, `preferredSide`, `muscleGroupsFor`, `PlateRow`; existing `SessionPage`, `PlanPreviewPage`, `RenewalPage`.
- Produces: `HomeTab({required ApiClient apiClient, required VoidCallback onOpenSchedule})`; `Future<void> showCheckInSheet(BuildContext context, ApiClient apiClient, {DateTime Function()? now})`.

Layout top to bottom: date title `Thứ Hai, 30/11`; membership card: usable package → name, `còn N ngày`, dark `FitButton` `Mã vào cửa` with a QR icon; no usable package → status text (`Hết hạn`, `Chờ xác nhận thanh toán` or `Chưa có gói tập`) and primary `Gia hạn gói` opening `RenewalPage`. 7-day strip (today dark tile, plate marker on planned days, tap opens Schedule). "Buổi hôm nay" dark card: `BodyFigure` 96×184 on `preferredSide` of today's groups, facts `N bài · N hiệp · N phút`, first exercise, primary `Bắt đầu buổi tập` opening `SessionPage`; completed today → `Đã tập xong hôm nay` and no start button; rest day → `Hôm nay nghỉ` plus the next session day; no plan → `FitEmptyState` with `Đề xuất kế hoạch` opening `PlanPreviewPage`. Week card: `PlateRow(total: planned this week, done: completed)` and `N trên M buổi`. "Sắp tới": next two planned days.

Check-in sheet: white bottom sheet, `QrImageView` 240 px with data = `code`, text `Mã đổi sau N giây`. Remaining time = `expiresAtUtc − now()`, clamped to at most 60 s; if it is ≤ 0 on arrival, count from 55 s. At 0 it fetches a new code. On error it shows the server message and `Thử lại`. Timer cancelled on dispose.

- [ ] **Step 1: Write tests** (MockClient):
  - `today session shows exercise count, set count and start button`: 3 exercises of 2 sets today → `3 bài`, `6 hiệp`, `Bắt đầu buổi tập`.
  - `completed today shows done state` → `Đã tập xong hôm nay`, no `Bắt đầu buổi tập`.
  - `rest day shows next session` → `Hôm nay nghỉ`.
  - `no plan shows suggestion action` → `Đề xuất kế hoạch`.
  - `no usable package offers renewal` (subscriptions/current returns 204) → `Gia hạn gói`, no `Mã vào cửa`.
  - `check-in sheet shows QR and countdown`: expiry `now + 45 s` → one `QrImageView`, text `Mã đổi sau 45 giây`.
  - `check-in sheet refreshes after expiry`: expiry `now + 1 s`, `pump(const Duration(seconds: 2))` → 2 requests to `/api/member/check-in-code`.
  - `clock ahead does not loop`: `now` returns server time + 5 min → after `pump(const Duration(seconds: 10))`, exactly 1 request.
  - `check-in 404 shows server message` → `Bạn chưa có gói tập dùng được hôm nay.`, no `QrImageView`.
  - `home fits a 360 px window`: `Size(360, 780)` → `tester.takeException()` is null.
- [ ] **Step 2: Run — FAIL**
- [ ] **Step 3: Implement**
- [ ] **Step 4: Run `flutter test` — PASS**
- [ ] **Step 5: Commit** `git commit -m "Rebuild Home with today's session, week plates and the check-in code"`

---

### Task 5: Schedule, plan preview and workout session

**Files:**
- Modify: `lib/features/member/schedule_page.dart` (includes `SessionPage`), `lib/features/member/plan_preview_page.dart`
- Test: `test/member_plan_test.dart`

Schedule: title `Lịch tập`, line `Tuần dd/MM – dd/MM · Đã tập x/y buổi`, week strip as on Home plus previous and next chevron buttons (44×44, tooltips `Tuần trước`, `Tuần sau`) besides swipe; each exercise row has a 40×40 `BodyFigure` thumbnail on `preferredSide` and a `PlateRow` for sets; `Đề xuất kế hoạch mới` as a ghost button. Plan preview: stats grid (`buổi/tuần`, `phút/buổi`, `hiệp × lần`), one row per weekday with groups and exercise names, the condition reminder card, primary `Áp dụng kế hoạch`. Session: exercise name large, rest timer in Barlow Condensed 72 in `accent`, `PlateRow(size: PlateSize.large)`, `Hoàn thành hiệp`, `Kết thúc buổi tập`.

- [ ] **Step 1: Keep the existing tests in the file (change label finders only where a label changes); add** `week chevrons move one week`: tap `Tuần sau`, the header range advances 7 days.
- [ ] **Step 2: Run — new test FAILS**
- [ ] **Step 3: Implement**
- [ ] **Step 4: Run `flutter test` — PASS**
- [ ] **Step 5: Commit** `git commit -m "Rebuild the schedule, plan preview and workout screens"`

---

### Task 6: Exercises and exercise detail

**Files:**
- Modify: `lib/features/member/exercises_page.dart`
- Test: `test/exercises_page_test.dart` (also drop its import of the old theme)

Search field; filter chips `Tất cả` plus the fixed groups that at least one loaded exercise maps to; a chip keeps the exercises whose `muscleGroupsFor(nhomCoChinh)` contains that group, so a legacy `Chân` exercise appears under Đùi trước, Đùi sau, Mông and Bắp chân. Rows: 48×48 `BodyFigure` thumbnail on `preferredSide`, name, group label. Detail: front and back figures side by side with the exercise's groups in `plateRed`, description, `Xem video` link when `linkVideo` is set, tag `Hỗ trợ kiểm tra tư thế` when `hoTroAI`.

- [ ] **Step 1: Keep the existing test; add** `group chip filters the list` (exercises in `Chân` and `Ngực`; tap `Ngực` → only the chest one; tap `Đùi trước` → only the `Chân` one) and `exercise list fits 360 px`.
- [ ] **Step 2: Run — FAIL**
- [ ] **Step 3: Implement**
- [ ] **Step 4: Run — PASS**
- [ ] **Step 5: Commit** `git commit -m "Rebuild the exercise library with muscle thumbnails and group filters"`

---

### Task 7: Account, renewal, payment QR, history, notifications, password, goals

**Files:**
- Create: `lib/features/account/account_tab.dart` (moved from `_AccountTab` in `member_home_page.dart`)
- Modify: `lib/features/member/renewal_page.dart`, `history_page.dart`, `notifications_page.dart`, `change_password_page.dart`, `training_goals_page.dart`
- Test: `test/renewal_api_test.dart`, `test/member_plan_test.dart` (notifications case), `test/member_navigation_test.dart`

Same flows and API calls, new layout. Account: name and phone header, `FitValueRow` list (Gói tập, Mục tiêu tập luyện, Lịch sử, Thông báo, Đổi mật khẩu), `Đăng xuất` in `negative`. Renewal: current package card with a green dot and `Còn hiệu lực`, package options as selectable cards (selected = 1.5 px `t1` border), summary card, primary `Gia hạn bằng mã QR`, caption `Gói được kích hoạt sau khi nhân viên xác nhận đã nhận tiền`. Payment QR: white card, QR image, amount in Barlow Condensed, status `Chờ xác nhận`. History: segmented `Thanh toán | Check-in`. Notifications: accent unread dot, groups `Mới` and `Trước đó`. Goals: restyle only (Wave 2 replaces it with onboarding).

- [ ] **Step 1: Keep existing tests; change only finders whose label the new layout changes**
- [ ] **Step 2: Run — list failing finders**
- [ ] **Step 3: Implement**
- [ ] **Step 4: Run `flutter test` — PASS**
- [ ] **Step 5: Commit** `git commit -m "Rebuild account, renewal, history, notifications and password screens"`

---

### Task 8: Analysis tab (interim) and old theme removal

**Files:**
- Modify: `lib/features/member/progress_page.dart` (title `Phân tích`, completed-sessions card and six-week bars; bars `t1`, current week `accent`)
- Delete: `lib/core/theme/app_theme.dart`, `lib/core/theme/member_ui.dart`
- Test: `test/member_plan_test.dart` (progress case)

Before deleting, these 13 files import the old theme and must already be moved to `lib/core/ui/` by Tasks 2–7: `lib/app.dart`, `features/auth/login_page.dart`, `features/home/member_home_page.dart`, `features/member/change_password_page.dart`, `exercises_page.dart`, `history_page.dart`, `notifications_page.dart`, `plan_preview_page.dart`, `progress_page.dart`, `renewal_page.dart`, `schedule_page.dart`, `training_goals_page.dart`, `test/exercises_page_test.dart`.

- [ ] **Step 1: Update the progress test to the new title; run — FAIL**
- [ ] **Step 2: Implement; delete the old theme files; `grep -rn "app_theme\|member_ui\|AppTheme" lib test` returns nothing**
- [ ] **Step 3: `flutter analyze` — no issues; `flutter test` — all pass**
- [ ] **Step 4: Commit** `git commit -m "Restyle the progress tab as Analysis and remove the old theme"`

---

### Task 9: Run on Windows, screenshots, docs

**Files:**
- Modify: `context.md` (sections 7.3 and 8), `PROJECT_KNOWLEDGE_BASE.md` (mobile UI section), `mobile/fit_gym_mobile/README.md` (fonts, packages, licenses)
- Create: `docs/design/wave1/*.png`

- [ ] **Step 1:** Start `src/FitGym.Api`, `flutter run -d windows`, log in as `hoivien_demo_t7`; resize the window to about phone width; open the 11 screens, the check-in sheet and a 404 case (a member without a usable package).
- [ ] **Step 2:** Save one screenshot per screen to `docs/design/wave1/`.
- [ ] **Step 3:** `flutter analyze`, `flutter test`, `dotnet build FitGym.sln` all clean.
- [ ] **Step 4:** Update the three docs with code facts only.
- [ ] **Step 5: Commit** `git commit -m "Document wave 1 of the member app redesign"`
