# Bộ màu giao diện Fit_Gym (v4)

Tài liệu ghi nhận hai phương án màu cho ứng dụng hội viên Fit_Gym. Mục tiêu của bảng màu: dùng 2 màu trầm làm nền và 1 màu nổi duy nhất cho hành động chính, tránh đỏ và cam để không lẫn với vùng cơ đỏ/cam trên ảnh bài tập trong `mobile/fit_gym_mobile/assets/exercise_visuals/*.png`.

## Phương án chính: Thép lạnh và Xanh ngọc sâu

Phương án này được áp dụng vào `fit_tokens.dart` và `fit_theme.dart`.

| Token | Mã hex | Vai trò |
|---|---|---|
| `bg` | `#F2F4F7` | Nền trang chính (màu trầm 1) |
| `raised` | `#E5E9F0` | Nền phụ, ô chọn, chip tắt (màu trầm 2) |
| `card` | `#FFFFFF` | Nền thẻ và ô nhập liệu |
| `line` | `#CBD5E1` | Đường kẻ chia phần |
| `fieldLine` | `#64748B` | Viền ô nhập liệu |
| `t1` | `#0F172A` | Chữ tiêu đề và nội dung chính |
| `t2` | `#475569` | Chữ phụ và mô tả |
| `t3` | `#526073` | Chữ chú thích nhỏ |
| `accent` | `#0F766E` | Màu nổi chính: nút bấm, viền focus, ngày đã tập |
| `accentPressed` | `#115E59` | Màu nền nút khi nhấn giữ |
| `onAccent` | `#FFFFFF` | Chữ và biểu tượng trên nền `accent` |
| `accentSoft` | `#D9F3EF` | Nền nhẹ cho ngày có vào phòng và trạng thái nhấn |
| `negative` | `#B91C1C` | Thông báo lỗi |
| `negativeSoft` | `#FEE2E2` | Nền dải thông báo lỗi |
| `positive` | `#166534` | Trạng thái đạt, đang hiệu lực |
| `positiveSoft` | `#E3F3E8` | Nền chip trạng thái đạt |
| `warn` | `#A14A08` | Cảnh báo |
| `warnSoft` | `#FDF0DC` | Nền chip cảnh báo |
| `onDarkMuted` | `#CBD5E1` | Chữ phụ trên nền tối `#0F172A` |
| `onDarkFaint` | `#94A3B8` | Chữ mờ trên nền tối `#0F172A` |

### Lý do chọn
1. Ảnh bài tập có nền xám nhạt, hình người xám và nhóm cơ tô đỏ `#D32F2F` hoặc cam `#F57C00`. Nền `#F2F4F7` và thẻ `#FFFFFF` giữ độ tách bạch cho hình người xám, không làm nhạt màu cơ.
2. Màu nổi xanh ngọc `#0F766E` nằm đối diện dải đỏ/cam trên vòng màu, tách biệt hoàn toàn với màu cơ và màu cảnh báo lỗi.
3. Không dùng gradient tím, không phát sáng nền, không chữ gradient.

### Tỉ lệ tương phản đo được (WCAG 2.1)
Ngưỡng đạt WCAG AA: chữ thường tối thiểu `4,5:1`, chữ lớn và viền ô nhập tối thiểu `3,0:1`.

| Cặp màu | Tỉ lệ tương phản | Mức đạt |
|---|---|---|
| `t1` `#0F172A` trên `card` `#FFFFFF` | `17,83:1` | AAA |
| `t1` `#0F172A` trên `bg` `#F2F4F7` | `16,18:1` | AAA |
| `t2` `#475569` trên `card` `#FFFFFF` | `7,58:1` | AAA |
| `t2` `#475569` trên `bg` `#F2F4F7` | `6,88:1` | AA |
| `t3` `#526073` trên `card` `#FFFFFF` | `6,41:1` | AA |
| `t3` `#526073` trên `bg` `#F2F4F7` | `5,81:1` | AA |
| `t3` `#526073` trên `raised` `#E5E9F0` | `5,26:1` | AA |
| `onAccent` `#FFFFFF` trên `accent` `#0F766E` | `5,47:1` | AA |
| `accent` `#0F766E` trên `bg` `#F2F4F7` | `4,97:1` | AA |
| `accent` `#0F766E` trên `accentSoft` `#D9F3EF` | `4,70:1` | AA |
| `fieldLine` `#64748B` trên `card` `#FFFFFF` | `4,76:1` | AA (viền >= 3:1) |
| `fieldLine` `#64748B` trên `bg` `#F2F4F7` | `4,32:1` | Đạt chuẩn viền >= 3:1 |
| `negative` `#B91C1C` trên `card` `#FFFFFF` | `6,48:1` | AA |
| `negative` `#B91C1C` trên `negativeSoft` `#FEE2E2` | `5,29:1` | AA |

## Phương án dự phòng: Xi măng ấm và Xanh dương Cobalt

Dùng khi cần giữ sắc ấm nhẹ gần với bộ màu v3 nhưng đổi màu nổi sang xanh dương.

| Token | Mã hex | Vai trò |
|---|---|---|
| `bg` | `#EFECE6` | Nền trang chính (màu trầm 1) |
| `raised` | `#E2DDD5` | Nền phụ (màu trầm 2) |
| `card` | `#FFFFFF` | Nền thẻ và ô nhập liệu |
| `fieldLine` | `#6B6862` | Viền ô nhập liệu |
| `t1` | `#18181B` | Chữ chính |
| `t2` | `#52525B` | Chữ phụ |
| `accent` | `#1D4ED8` | Màu nổi chính (Cobalt Blue) |
| `onAccent` | `#FFFFFF` | Chữ trên nền `accent` |
| `accentSoft` | `#DBEAFE` | Nền nhẹ của màu nổi |

### Tỉ lệ tương phản phương án dự phòng
| Cặp màu | Tỉ lệ tương phản | Mức đạt |
|---|---|---|
| `t1` `#18181B` trên `card` `#FFFFFF` | `17,40:1` | AAA |
| `t1` `#18181B` trên `bg` `#EFECE6` | `14,76:1` | AAA |
| `onAccent` `#FFFFFF` trên `accent` `#1D4ED8` | `6,65:1` | AA |
| `accent` `#1D4ED8` trên `bg` `#EFECE6` | `5,63:1` | AA |
| `fieldLine` `#6B6862` trên `card` `#FFFFFF` | `5,53:1` | AA (viền >= 3:1) |

## Màu dữ liệu giữ nguyên
Các màu `plateRed` (`#D63B12`), `plateBlue` (`#2563EB`), `plateYellow` (`#F2B200`), `plateGreen` (`#16A34A`), `plateOff` (`#E4E0D7`) chỉ dùng cho bản đồ cơ và biểu đồ dữ liệu, không dùng cho khung giao diện.
