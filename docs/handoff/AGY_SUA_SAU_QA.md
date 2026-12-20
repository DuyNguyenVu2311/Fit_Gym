# Sửa sau QA (vòng 19b)

Làm trong mobile/fit_gym_mobile. OWN: lib/app.dart, lib/features/home/home_tab.dart, lib/features/member/progress_page.dart, test/home_tab_test.dart, test/progress_page_test.dart. Không sửa file khác, không sửa backend, không commit.

Claude đã viết sẵn 2 test đang FAIL (RED), đừng sửa ý nghĩa của chúng:
- test/home_tab_test.dart: "inside the member shell the hero leaves name and bell to the top bar"
- test/progress_page_test.dart: "progress keeps four blocks without the old week card"

Việc:
1. Thanh trên cùng luôn hiện "Fit_Gym": trong lib/app.dart bỏ `organizationName: _brand.displayName` (MemberHomePage mặc định là 'Fit_Gym').
2. HomeTab nằm trong màn chính (onOpenNotices != null): ẩn hàng tên phòng + chuông trong _hero (thanh trên đã có). Chạy riêng (onOpenNotices == null) thì giữ nguyên.
3. Tab Tiến bộ: bỏ khối "Tuần này so với tuần trước" (_weeklyHeroCard, key 'this-week') và xóa hàm không còn dùng. Sửa 2 test cũ đang dựa vào key 'this-week' cho khớp (chuyển kiểm số buổi/khối lượng sang khối "7 ngày gần nhất so với 7 ngày trước" nếu có).

Skill: superpowers:test-driven-development, superpowers:verification-before-completion, ponytail:ponytail (diff nhỏ nhất).

VERIFY: flutter analyze → No issues found; flutter test --no-pub → All tests passed.
Kết thúc: ghi "### Sửa sau QA REPORT" (file sửa, kết quả VERIFY thật) và "## TRẠNG THÁI" vào cuối docs/handoff/AGY_SWARM_19.md.
