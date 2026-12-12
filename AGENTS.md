# AGENTS.md – Fit_Gym

Mỗi khi bắt đầu làm việc trong dự án này (viết code, sửa lỗi, kiểm thử hay viết báo cáo), **luôn đọc `context.md` và `graphify-out/GRAPH_REPORT.md` trước tiên** để nắm đầy đủ bối cảnh, kiến trúc, các module chính và tiến độ hiện tại mà người dùng không cần nhắc lại.

## Chế độ trả lời mặc định
Luôn bật skill `ponytail` mức `lite` (`C:\Users\Admin\.gemini\config\plugins\ponytail\skills\ponytail\SKILL.md`) ngay từ tin nhắn đầu của mỗi cuộc trò chuyện, không cần người dùng gõ `/ponytail lite`: làm đúng phần được yêu cầu, nêu phương án gọn hơn trong 1 dòng, kết thúc bằng 1–2 dòng về phần chưa kiểm và rủi ro. Chỉ tắt khi người dùng nói "stop ponytail" hoặc "normal mode".

## Quy tắc phối hợp và kiểm chứng trực tiếp
- **Mục "Tiếp theo sẽ làm gì" bắt buộc ở cuối mỗi câu trả lời:** sau mỗi lượt trả lời, luôn ghi rõ 1–3 đầu việc kế tiếp cần làm ngay (ai làm phần nào) để người dùng nắm luồng công việc không cần hỏi lại.
- **Kiểm chứng trực tiếp trên app thật trước khi báo xong:** mọi thay đổi UI, ảnh cơ 2 pha hoặc clip WebP đều phải dựng lại bản chạy và kiểm trực tiếp bằng `playwright-cli` (kiểm HTTP 200 cho asset mới, 0 lỗi console, xem trực tiếp ảnh chụp màn hình).

## Tài liệu & Đồ thị dùng chung với Claude Code
- `context.md`: bối cảnh, yêu cầu giảng viên/khoa, mốc thời gian, hiện trạng mã nguồn.
- `graphify-out/GRAPH_REPORT.md` & `graphify-out/graph.json`: đồ thị tri thức toàn bộ mã nguồn (430 file, 4.714 nút, 9.439 cạnh). Khi cần tra kiến trúc, quan hệ giữa các lớp/file hoặc luồng gọi, ưu tiên đọc `GRAPH_REPORT.md` hoặc truy vấn qua `graphify query` / `graphify explain` / `graphify path` trước khi grep thủ công.
- `CLAUDE.md`: quy tắc bắt buộc khi viết báo cáo và khi sửa code (tuân thủ đồng bộ giữa Antigravity và Claude Code).
- `C:\Users\Admin\.gemini\config\skills\quy-tac-viet-nghiem-ngat\SKILL.md` (skill `quy-tac-viet-nghiem-ngat`): **quy tắc viết bắt buộc** cho mọi văn bản trong dự án Web và App (nhãn giao diện, thông báo lỗi, mô tả bài tập, tài liệu, báo cáo, chú thích code, commit). Thuật ngữ chuyên ngành gym giữ tiếng Anh khi dịch sang tiếng Việt không sát nghĩa (`Compound`, `Isolation`, `Core`, `Sets`, `Reps`, `Hip hinge`, `Bracing`, `Supinate`, `Neutral grip`, `Lockout`, `ROM`).
- `C:\Users\Admin\.gemini\config\skills\gym-motion-clip\SKILL.md` (skill `gym-motion-clip`): **quy trình bắt buộc** đọc trước mỗi khi viết prompt tạo clip chuyển động AI (Gemini Veo), kiểm duyệt file `.mp4` (đủ 8 khung `0%–100%`), hoặc nén WebP vào `assets/exercise_motions/`; luôn đối chiếu `docs/PHAN_TICH_CO_SINH_HOC_27_BAI_TAP.md`, `docs/HUONG_DAN_LAM_CLIP_AI_GEMINI.md` và `docs/exercise-guides/guides.json`.
- `docs/QUY_TAC_VIET.md`: quy tắc văn phong khi viết báo cáo/tài liệu.
- `PROJECT_KNOWLEDGE_BASE.md`: kiến trúc, schema CSDL và quy tắc nghiệp vụ.
- `docs/SO_DO_DU_AN.md`: sơ đồ Mermaid các tầng, service, API, màn app, lấy từ đồ thị Graphify (commit `bcc9168`, có ghi phần chưa cập nhật).

## Sau khi sửa code
- Cập nhật mục 7 và 8 của `context.md` cho khớp với thay đổi thực tế.
- Chạy `graphify update .` (miễn phí, không tốn token LLM) để cập nhật lại `graphify-out/` khi thêm/sửa nhiều file mã nguồn.

## Format chia việc song song với Claude Code (tiết kiệm token)
Mọi lần chia việc với Claude Code đều ghi vào `docs/CLAUDE_HANDOFF.md` và gửi kèm 1 khung lệnh ngắn cố định gồm 5 trường (`OWN`, `NO-TOUCH`, `CHANGES` ghi rõ file:dòng, `VERIFY`, `REPORT`) để Claude Code không phải quét lại toàn repo.
