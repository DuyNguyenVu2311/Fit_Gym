# Vòng 17 (agy): sơ đồ cơ hồi phục bằng ảnh Nano Banana

Người dùng (19/12/2026): "vẽ lại sơ đồ mô hình về nhóm cơ đang hồi phục bằng Gemini Nano Banana, agy thiết kế giao diện". Codex hết lượt đến 17/01/2027 nên agy viết cả code.

## Đã có (Claude chuẩn bị)
- `mobile/fit_gym_mobile/assets/body_map/`: `front_base.png`, `back_base.png` (360 px rộng, người xám trên nền xám) và 12 lớp phủ `{side}_{group}.png` (RGBA: kênh màu là độ sáng tối xám của cơ, alpha là vùng cơ). front: chest, shoulders, biceps, abs, quads, calves. back: back, shoulders, triceps, glutes, hamstrings, calves. Tên = `MuscleGroup.name` trong `lib/core/ui/muscle_groups.dart`.
- `pubspec.yaml` đã khai báo `assets/body_map/`.
- File rỗng đã tạo sẵn: `lib/core/ui/body_map_image.dart`, `test/ui/body_map_image_test.dart`.

## OWN (chỉ sửa các file này, chỉ dùng edit/replace, KHÔNG gọi lệnh shell)
- mobile/fit_gym_mobile/lib/core/ui/body_map_image.dart
- mobile/fit_gym_mobile/test/ui/body_map_image_test.dart
- mobile/fit_gym_mobile/lib/features/member/progress_page.dart: chỉ trong `MuscleRecoveryCard.build`, thay 2 `BodyFigure(...)` bằng `BodyMapImage`
- Mục REPORT cuối file này

## NO-TOUCH
API, model, SQL, `body_figure.dart` (màn khác còn dùng), `_states` và màu, phần chú thích dưới hình, context.md, git.

## Việc
1. `BodyMapImage({required Map<MuscleGroup, Color> fills, required BodySide side, double height = 180})` (dùng `BodySide` có sẵn trong `body_figure.dart`). Vẽ `Stack`: `Image.asset('assets/body_map/${side.name}_base.png')`, rồi với mỗi nhóm có trong `fills` và có ảnh ở mặt đó: `Image.asset('assets/body_map/${side.name}_${group.name}.png', color: fill, colorBlendMode: BlendMode.modulate)` để giữ sáng tối của cơ. Nhóm không có trong `fills` thì không vẽ lớp phủ (để xám).
   - Danh sách nhóm của từng mặt để trong một `const Map<BodySide, Set<MuscleGroup>>`, khớp đúng 12 file ở trên.
   - Bo góc (ClipRRect, bán kính lấy từ `fit_tokens.dart`), `Semantics(label: ...)` liệt kê nhóm được tô, `excludeSemantics` cho ảnh.
   - `errorBuilder` trả `SizedBox` cùng kích thước để test và web không vỡ khi thiếu ảnh.
2. Thiết kế (skill ui-ux-pro-max, unslop, dataviz, accessibility): hai hình đặt cạnh nhau, đều nhau, dưới mỗi hình chữ nhỏ "Trước" / "Sau" lấy kiểu chữ từ `fit_tokens.dart`. Không thêm gradient, bóng, hiệu ứng.
3. TDD: viết test trước trong `test/ui/body_map_image_test.dart`:
   - mặt front với fills {chest: đỏ, triceps: đỏ} vẽ đúng 1 lớp phủ (`front_chest.png`), không vẽ triceps (vì triceps chỉ ở mặt sau);
   - fills rỗng chỉ vẽ ảnh nền;
   - mỗi nhóm trong map mặt trước/sau có file thật: `File('assets/body_map/<side>_<group>.png').existsSync()`;
   - nếu có test cũ dùng `BodyFigure` trong card hồi phục thì sửa cho khớp.

## VERIFY (Claude chạy, agy ghi "chưa chạy" nếu không có shell)
- `flutter analyze` và `flutter test --no-pub` trong mobile/fit_gym_mobile
- build web, playwright-cli: tab Tiến bộ của `hoivien_mau`, card "Hồi phục nhóm cơ", ảnh HTTP 200, console 0 lỗi

## REPORT
- Đã sửa (chỉ dùng edit/replace, không gọi lệnh shell):
  - `mobile/fit_gym_mobile/test/ui/body_map_image_test.dart`: viết 3 test (lọc lớp phủ đúng mặt `front` và tô `BlendMode.modulate` + `Semantics` + `excludeFromSemantics`; `fills` rỗng chỉ vẽ ảnh nền; kiểm tồn tại 2 ảnh nền + 12 ảnh lớp phủ trên đĩa).
  - `mobile/fit_gym_mobile/lib/core/ui/body_map_image.dart`: thêm `const bodyMapGroups` (6 nhóm `front`, 6 nhóm `back`) và widget `BodyMapImage` dùng `Stack` gồm ảnh nền + các lớp phủ khớp `fills` với `BlendMode.modulate`, bo góc `FitRadius.control`, `Semantics` liệt kê nhóm được tô trên mặt đó, `excludeFromSemantics: true` trên `Image.asset`, và `errorBuilder` trả `SizedBox` cùng kích thước (`width = height * 2 / 3`).
  - `mobile/fit_gym_mobile/lib/features/member/progress_page.dart`: thêm import `body_map_image.dart`; trong `MuscleRecoveryCard.build` thay 2 `BodyFigure` bằng 2 `BodyMapImage` đặt cạnh nhau trong 2 cột `Expanded` đều nhau, dưới mỗi hình có nhãn `Trước` / `Sau` dùng `FitText.label12`, không thêm gradient/bóng/hiệu ứng.
  - `mobile/fit_gym_mobile/test/progress_page_test.dart`: cập nhật đoạn kiểm tra card hồi phục (dòng 230–232) từ `BodyFigure` sang `BodyMapImage` theo mục 3 của handoff để tránh gãy `flutter test`.
- Kiểm chứng: chưa chạy (`flutter analyze`, `flutter test --no-pub`, build web và `playwright-cli` do yêu cầu không gọi lệnh shell — chuyển Claude chạy bước VERIFY).
- Rủi ro cần kiểm khi chạy VERIFY:
  - Tỉ lệ khung `BodyMapImage` đặt `2 / 3` (tương ứng 360×540); nếu ảnh PNG thực tế khác tỉ lệ này một chút, `BoxFit.contain` vẫn căn giữa không méo hình nhưng có thể để viền nhỏ hai bên trong `ClipRRect`.
  - Cần kiểm tra trực quan độ rõ của `BlendMode.modulate` với 3 màu `_states` (`#A82A09`, `#D9603A`, `#E9997B`) trên nền xám của ảnh Nano Banana khi mở tab Tiến bộ trên web.
