# Nhu cầu năng lượng, macro theo mục tiêu và sinh thực đơn theo ngân sách

Phạm vi: người lớn từ 18 tuổi. Ghi chú: nhiều trang PMC/PubMed chặn bot nên một số số liệu lấy từ tóm tắt hoặc nguồn thứ cấp; chỗ đó có ghi rõ.

## 1. BMR/TDEE: công thức và hệ số vận động

### Takeaway
Mifflin-St Jeor là công thức nên dùng mặc định cho người lớn khỏe mạnh: bản tổng quan hệ thống 2005 thấy nó ước lượng RMR sai trong 10% ở nhiều người nhất, nhưng sai số từng người vẫn đáng kể. Vì vậy app nên dùng nó làm điểm xuất phát rồi hiệu chỉnh theo cân nặng thật (mục 4).

### Cited Findings
- Frankenfield và cộng sự (2005) so sánh Harris-Benedict, Mifflin-St Jeor, Owen và WHO/FAO/UNU. Kết luận: Mifflin-St Jeor có khả năng ước lượng RMR trong phạm vi 10% so với đo thật cao hơn các công thức khác, nhưng "noteworthy errors and limitations exist when it is applied to individuals". Người cao tuổi và nhóm dân tộc thiểu số tại Mỹ có ít dữ liệu xác nhận. — [Frankenfield 2005, tóm tắt PSU](https://pure.psu.edu/en/publications/comparison-of-predictive-equations-for-resting-metabolic-rate-in-/)
- Nghiên cứu xác nhận năm 2003: Mifflin sai quá 10% ở 22% đối tượng, Harris-Benedict sai quá 10% ở 33%. — [PubMed 12963943](https://pubmed.ncbi.nlm.nih.gov/12963943/)
- Nghiên cứu 2013: Mifflin chính xác (trong ±10%) ở khoảng 87% người không béo phì và 75% người béo phì. — [PubMed 23631843](https://pubmed.ncbi.nlm.nih.gov/23631843/)
- Meta-analysis 2023 trên vận động viên: các công thức, gồm cả Mifflin, có độ dị biệt lớn, nên kết luận 2005 không chắc áp dụng được cho người tập nặng. — [Sports Medicine 2023](https://link.springer.com/content/pdf/10.1007/s40279-023-01896-z.pdf)
- Eat This Much dùng Mifflin-St Jeor với hằng số +5 cho nam và −161 cho nữ. — [Eat This Much FAQ](https://www.eatthismuch.com/faq)

### Inferences
- Công thức Mifflin-St Jeor dạng chuẩn: BMR = 10 × cân nặng (kg) + 6,25 × chiều cao (cm) − 5 × tuổi + s, với s = +5 (nam) hoặc −161 (nữ). Hằng số s đã đối chiếu với FAQ của Eat This Much ở trên; các hệ số 10, 6,25, 5 lấy từ bài gốc Mifflin 1990, chưa mở được để kiểm.
- Katch-McArdle (BMR = 370 + 21,6 × khối nạc kg) chỉ nên dùng khi người dùng có số % mỡ đáng tin (InBody tại phòng gym). Công thức này lấy từ kiến thức chung, chưa có nguồn trong đợt khảo sát.
- TDEE = BMR × hệ số vận động. Các mức thường dùng 1,2 / 1,375 / 1,55 / 1,725 / 1,9 là quy ước phổ biến, chưa tìm được nguồn gốc học thuật trong đợt này.
- Thiết kế CSDL: lưu công thức đã dùng, hệ số vận động và kết quả BMR/TDEE vào bảng lịch sử mục tiêu (có ngày hiệu lực), không tính lại ngầm ở app.

### Gaps
- Chưa mở được bài gốc Mifflin 1990 và Katch-McArdle; chưa có nguồn học thuật cho bảng hệ số vận động.
- Chưa có công thức nào được kiểm định riêng trên người Việt Nam.

## 2. Điều chỉnh năng lượng theo mục tiêu

### Takeaway
Giảm cân: thâm hụt để giảm 0,5–1% cân nặng mỗi tuần (người càng gầy càng chậm). Tăng cơ (lean bulk): dư 10–20% so với duy trì, tăng 0,25–0,5% cân nặng/tuần. Recomp: gần mức duy trì, protein cao, tập kháng lực. Duy trì: bằng TDEE.

### Cited Findings
- ISSN (Aragon 2017): giảm mỡ dựa trên thâm hụt năng lượng kéo dài, tăng khối nạc dựa trên dư năng lượng kéo dài; nhiều kiểu chế độ ăn (ít béo đến ít carb/keto) có hiệu quả tương tự; nhịn ăn gián đoạn không hơn cắt calo hằng ngày; người gầy nên giảm chậm hơn để giữ khối nạc. — [ISSN Diets and Body Composition, PubMed 28630601](https://pubmed.ncbi.nlm.nih.gov/28630601/)
- Helms, Aragon, Fitschen (2014): giảm khoảng 0,5–1% cân nặng/tuần có thể tốt hơn cho việc giữ khối nạc. — [JISSN 2014, PMC4033492](https://pmc.ncbi.nlm.nih.gov/articles/PMC4033492)
- Iraki và cộng sự (2019): dư khoảng 10–20% so với mức duy trì; người tập lâu năm nên ở mức thấp hoặc thấp hơn nữa nếu tăng mỡ nhiều; tốc độ tăng khoảng 0,25–0,5% cân nặng/tuần cho người mới và trung cấp. Tác giả lưu ý tài liệu về giai đoạn off-season còn ít. — [Iraki 2019, PMC6680710](https://pmc.ncbi.nlm.nih.gov/articles/PMC6680710); [DOAJ](https://doaj.org/article/0e44dd10f0ac46bbbd4817be206c8ff6)
- Eat This Much mặc định thâm hụt 20% cho giảm cân và dư 15% cho tăng cân, hoặc cho người dùng cộng/trừ 500 kcal. — [Eat This Much FAQ](https://www.eatthismuch.com/faq)
- MacroFactor đặt mục tiêu theo % cân nặng/tuần; ví dụ giảm 1 lb/tuần ứng với thâm hụt khoảng 500 kcal/ngày, tăng 0,5 lb/tuần ứng với dư khoảng 180 kcal/ngày. — [MacroFactor help](https://help.macrofactorapp.com/en/articles/222-how-does-macrofactor-make-adjustments-for-a-weight-gain-or-weight-loss-goal)
- Barakat và cộng sự (2020): người đã tập vẫn có thể vừa tăng cơ vừa giảm mỡ. Con số protein 1,6–2,4 g/kg và "modest energy status" chỉ thấy ở nguồn thứ cấp. — [Barakat 2020, bản ghi](https://lida.sport-iat.de/ta/Record/4066252); [Cleveland Clinic](https://health.clevelandclinic.org/body-recomposition); [getfitcraft, thứ cấp](https://getfitcraft.com/science/body-recomposition-research)

### Inferences
Bảng quy tắc đề xuất (tham số nên nằm trong bảng `QuyTacMucTieuDinhDuong`, không hard-code):

| Mục tiêu | Năng lượng | Tốc độ mục tiêu |
|---|---|---|
| Giảm cân | TDEE − (tốc độ × cân nặng × ~7700 kcal/kg ÷ 7) | 0,5–1%/tuần (mặc định 0,5%) |
| Duy trì | TDEE | ±0 |
| Recomp (tăng cơ giảm mỡ) | TDEE − 0 đến 10% | 0 đến −0,25%/tuần |
| Tăng cơ (lean bulk) | TDEE + 5–10% (người tập lâu) / 10–20% (người mới) | +0,25–0,5%/tuần |
| Tăng cân (người gầy) | TDEE + 10–20% | +0,25–0,5%/tuần |

- Hằng số ~7700 kcal/kg là quy ước chung (3500 kcal/lb), chưa có nguồn trong đợt này và không đúng tuyệt đối khi giảm cân lâu dài; bước hiệu chỉnh ở mục 4 sẽ bù sai số này.
- Mức recomp "TDEE − 0 đến 10%" là suy luận từ Barakat + Murphy & Koehler (thâm hụt > 500 kcal làm giảm tăng khối nạc, nguồn thứ cấp), chưa có nguồn gốc chốt.

### Gaps
- Chưa đọc được toàn văn Iraki 2019 và Barakat 2020 (PMC chặn bot).
- Không tìm được hướng dẫn chính thức của ACSM về tốc độ giảm cân trong đợt này.

## 3. Protein, chất béo, carb, chất xơ; khác biệt với khuyến nghị Việt Nam

### Takeaway
Protein 1,6–2,2 g/kg là vùng an toàn cho người tập; khi thâm hụt nên lên 2,2 g/kg trở lên (ISSN nói 2,3–3,1 g/kg khối nạc cho người đã tập). Chia đều 3–4 bữa, mỗi bữa ~0,25 g/kg. Chất béo đặt sàn, carb là phần còn lại.

### Cited Findings
- ISSN Protein and Exercise (Jäger 2017): 1,4–2,0 g/kg/ngày đủ cho đa số người tập; mỗi bữa 0,25 g/kg hoặc 20–40 g; chia đều mỗi 3–4 giờ; 2,3–3,1 g/kg/ngày có thể cần để giữ khối nạc ở người tập kháng lực khi ăn thâm hụt; 30–40 g casein trước ngủ. — [ISSN 2017, PubMed 28642676](https://pubmed.ncbi.nlm.nih.gov/28642676/); [PMC5477153](https://pmc.ncbi.nlm.nih.gov/articles/PMC5477153)
- ISSN Diets and Body Composition: người gầy, đã tập, ăn thâm hụt có thể cần 2,3–3,1 g/kg khối nạc (FFM). — [PubMed 28630601](https://pubmed.ncbi.nlm.nih.gov/28630601/)
- Morton 2018 (49 nghiên cứu, 1863 người): vượt 1,62 g/kg/ngày không tăng thêm khối nạc; khoảng tin cậy 1,03–2,20 g/kg nên khuyến nghị thực tế là lên đến 2,2 g/kg. — [PubMed 28698222](https://pubmed.ncbi.nlm.nih.gov/28698222/); [McMaster](https://science.mcmaster.ca/protein-supplements-work-to-a-point/)
- MacroFactor có sàn chất béo tối thiểu; khi chất béo chạm sàn, phần cắt tiếp lấy từ carb. — [MacroFactor help](https://help.macrofactorapp.com/en/articles/222-how-does-macrofactor-make-adjustments-for-a-weight-gain-or-weight-loss-goal)
- Việt Nam: bản RDA chính thức tìm được là bản 2007 (Viện Dinh dưỡng), không xác nhận được "bản 2016". Bảng nhu cầu ban hành kèm Thông tư 43/2014/TT-BYT. — [PubMed 18460440](https://pubmed.ncbi.nlm.nih.gov/18460440/); [vnras.com](https://vnras.com/bang-nhu-cau-dinh-duong-khuyen-nghi-cho-nguoi-viet-nam/); [Phụ lục, thuvienphapluat](https://cdn.thuvienphapluat.vn/phap-luat/2022-2/QD/250401/bang-nhu-cau-dinh-duong.docx)
- Nguồn thứ cấp: protein khoảng 70 g/ngày (nam) và 66 g/ngày (nữ) trưởng thành; chất xơ 20–22 g/ngày. — [Long Châu](https://nhathuoclongchau.com.vn/bai-viet/kham-pha-nhu-cau-dinh-duong-khuyen-nghi-cho-nguoi-viet-nam.html)
- Giá trị tham chiếu ghi nhãn (văn bản Bộ Y tế 2026): 2000 kcal, đạm 50 g, chất béo tối đa 25% năng lượng. Đây là chuẩn ghi nhãn, không phải nhu cầu cá nhân. — [chinhphu.vn](https://datafiles.chinhphu.vn/cpp/files/vbpq/2026/7/30-byt-2.pdf)

### Inferences
Quy tắc tính macro đề xuất:
1. Protein (g) = hệ số × cân nặng: duy trì/tăng cân 1,6; lean bulk 1,8; recomp 2,0; giảm cân 2,2 (trần 2,4 nếu không có % mỡ). Người béo phì nên tính theo cân nặng mục tiêu hoặc khối nạc để tránh số quá cao (suy luận, chưa có nguồn).
2. Chất béo: 20–30% năng lượng, sàn 0,5 g/kg (sàn 0,5 g/kg là quy ước phổ biến, chưa có nguồn; mức trần 25% khớp với chuẩn ghi nhãn VN).
3. Carb = (kcal − protein×4 − béo×9) ÷ 4.
4. Chất xơ ≥ 20–22 g/ngày (theo khuyến nghị VN, nguồn thứ cấp) hoặc 14 g/1000 kcal (chuẩn Mỹ, chưa có nguồn trong đợt này).
5. Mức protein của VN (~70 g/ngày) là nhu cầu dân số chung, thấp hơn mức cho người tập; app nên hiển thị cả hai và nói rõ lý do.

### Gaps
- Chưa có toàn văn bảng RDA VN theo tuổi, giới, mức lao động (file docx/doc chưa mở). Cần tải Phụ lục Thông tư 43/2014/TT-BYT để lấy số kcal và % năng lượng từ đạm/béo.
- Không xác nhận được bản "Viện Dinh dưỡng 2016".

## 4. Hiệu chỉnh thích nghi (adaptive TDEE)

### Takeaway
Cách của MacroFactor: TDEE thực = lượng ăn trung bình − (tốc độ đổi cân nặng xu hướng × năng lượng/kg); cân nặng xu hướng là trung bình động có trọng số nghiêng về ngày gần; check-in hằng tuần, thay đổi được làm mượt, ổn định sau 2–4 tuần.

### Cited Findings
- Trend weight là trung bình động nhấn mạnh các lần cân gần nhất, chịu được dữ liệu thiếu; khuyên cân ít nhất 3 lần/tuần. — [MacroFactor weight trend](https://help.macrofactorapp.com/dashboard/weight_trend/)
- Expenditure tính từ xu hướng cân nặng và lượng ăn: ví dụ dư 200 kcal/ngày khi ăn 3000 kcal → TDEE ~2800 kcal. — [MacroFactor expenditure](https://help.macrofactorapp.com/dashboard/expenditure)
- Ước lượng thường ổn định sau khoảng 14–30 ngày. — [MacroFactor algorithms](https://macrofactor.com/macrofactors-algorithms-and-core-philosophy/)
- V3 cân bằng giữa phản ứng nhanh và ổn định; có tùy chọn dùng số bước chân. — [Expenditure V3](https://macrofactor.com/expenditure-v3/); [Expenditure modifiers](https://macrofactor.com/expenditure-modifiers/)
- Check-in hằng tuần; cần ghi ăn ít nhất 4/7 ngày và cân ít nhất 1 lần/7 ngày; thay đổi được làm mượt (ví dụ thay đổi ngụ ý 500 kcal sau 3 tuần chỉ áp 200–300 kcal); tự tin hơn sau 3–4 tuần dữ liệu đều. — [MacroFactor help 222](https://help.macrofactorapp.com/en/articles/222-how-does-macrofactor-make-adjustments-for-a-weight-gain-or-weight-loss-goal)

### Inferences
Thuật toán tối giản cho đồ án (tất cả dữ liệu trong SQL):
- Bảng `CanNang(MaHV, Ngay, KgCan)` và `NhatKyAn(MaHV, Ngay, Kcal...)`.
- Trend: EMA `T_t = T_{t-1} + α (W_t − T_{t-1})`, α ≈ 0,1 (giá trị α là quy ước kiểu Hacker's Diet, chưa có nguồn).
- Mỗi tuần: `TDEE_moi = TB(Kcal 14 ngày) − ΔT/ngày × 7700`; chỉ cập nhật nếu đủ ≥4 ngày ghi ăn/tuần và ≥1 lần cân; giới hạn thay đổi ≤ 150–250 kcal/tuần (con số giới hạn là suy luận từ ví dụ làm mượt của MacroFactor).
- Lưu mỗi lần check-in vào bảng `CheckInDinhDuong` để truy vấn lịch sử.

### Gaps
- MacroFactor không công bố công thức chính xác hay hằng số kcal/kg.

## 5. Sinh thực đơn theo ngân sách

### Takeaway
Bài toán gốc là diet problem (Stigler 1945, giải bằng simplex 1947): tối thiểu chi phí thỏa ràng buộc dinh dưỡng. App thương mại (Eat This Much) không công bố thuật toán; họ dùng khoảng macro lỏng để tăng đa dạng, ưu tiên dùng lại nguyên liệu để giảm chi phí, tránh lặp món hai ngày liên tiếp.

### Cited Findings
- Stigler: 77 thực phẩm × 9 ràng buộc dinh dưỡng; ông đoán nghiệm bằng heuristic, $39,93/năm (giá 1939); năm 1947 giải đúng bằng simplex mất 120 ngày-công. — [Wikipedia Stigler diet](https://en.wikipedia.org/wiki/Stigler_diet); [Cambridge history](https://www.dpmms.cam.ac.uk/~rrw1/opt/diet_history.html)
- Google OR-Tools có bài mẫu giải Stigler bằng LP và lưu ý nghiệm không dùng làm lời khuyên ăn uống thực tế (thực đơn nghiệm tối ưu đơn điệu). — [OR-Tools Stigler](https://developers.google.com/optimization/lp/stigler_diet)
- Garille và Gass (2001) tính lại diet problem với dữ liệu giá và dinh dưỡng mới. — [Operations Research 2001](https://ideas.repec.org/a/inm/oropre/v49y2001i1p1-13.html)
- Eat This Much: "autocomplete" mục tiêu dinh dưỡng; khoảng macro "fairly loose" để thực đơn đa dạng hơn; planner tuần giảm lãng phí, ưu tiên dùng đồ có sẵn trong pantry; nếu ≥10 món, cố không lặp cùng món hai ngày liên tiếp; tự báo dùng hết 80–90% nguyên liệu mua. — [Eat This Much FAQ](https://www.eatthismuch.com/faq)
- Weekly planner có 3 chế độ: giảm lãng phí, nhiều đa dạng, sát macro, hoặc cân bằng. — [ETM devblog](https://devblog.eatthismuch.com/post/49305293165/etm-now-with-automatic-weekly-planning)
- Muốn rẻ hơn: chọn chế độ "groceries" dùng lại cùng thực phẩm nhiều hơn, đổi lại ít đa dạng; dùng leftovers. — [ETM help: lower budget](https://help.eatthismuch.com/help/how-can-i-get-lower-budget-meal-plans)
- Đánh giá độc lập: người dùng vẫn phải sửa tay thực đơn cho hợp lịch và ngân sách. — [Plan to Eat review](https://plantoeat.com/?p=38866)

### Inferences
Cách làm phù hợp đồ án (dễ giải thích, truy vấn được bằng SQL):
1. Dữ liệu: bảng `ThucPham` (dinh dưỡng/100 g, nhóm, mức chế biến NOVA 1–4, nơi mua: chợ/siêu thị/cửa hàng tiện lợi), bảng `GiaThucPham` (giá/đơn vị, ngày cập nhật), bảng `MonAn` + `MonAn_ThanhPhan` (gram), `DonViGiaDinh` (1 quả trứng = 50 g, 1 chén cơm ≈ ... g).
2. Cách 1 – heuristic tham lam (khuyên dùng làm mặc định): chia mục tiêu theo bữa (ví dụ 25/35/30/10%); với mỗi bữa, lọc món theo mục tiêu + ngân sách còn lại; chấm điểm = độ lệch macro có trọng số + λ×giá + phạt lặp món trong 2–3 ngày gần nhất; chọn món tốt nhất rồi co giãn khẩu phần theo bậc đơn vị gia đình (½ chén, 1 chén...). Kiểm dung sai ±10% kcal, protein ≥ 90% mục tiêu.
3. Cách 2 – quy hoạch nguyên (MILP, dùng OR-Tools CP-SAT/CBC trong service Python): biến = số khẩu phần nguyên mỗi món; min Σ giá; ràng buộc kcal trong [0,9; 1,1]×mục tiêu, protein ≥ mục tiêu, béo trong khoảng, xơ ≥ 20 g, mỗi món ≤ 2 khẩu phần, món đã ăn hôm qua bị loại. Nếu vô nghiệm (ngân sách quá thấp) → nới ràng buộc theo thứ tự (kcal → béo → xơ) và báo cho người dùng mức ngân sách tối thiểu khả thi.
4. Đa dạng: lưu `ThucDonNgay` vào SQL, ràng buộc "không lặp món trong N ngày" truy vấn từ lịch sử.

### Gaps
- Không tìm được tài liệu chính thức về thuật toán của Mealime, Lifesum; Eat This Much không công bố thuật toán và FAQ không nói cách làm tròn khẩu phần hay ô nhập ngân sách.
- Chưa có nguồn về các app dinh dưỡng Việt Nam (thuộc phạm vi researcher khác).

## 6. Quy tắc an toàn

### Takeaway
Cần sàn calo, loại trừ người dưới 18, mang thai/cho con bú, bệnh mạn tính (tiểu đường, thận, rối loạn ăn uống) khỏi chế độ thâm hụt tự động, kèm lời miễn trừ "không thay thế tư vấn y tế".

### Cited Findings
- NIH Task Force (1993): VLCD là ≤ 800 kcal/ngày; dưới 800 kcal không giảm cân tốt hơn; VLCD cần giám sát y tế. — [PubMed 8345648](https://pubmed.ncbi.nlm.nih.gov/8345648/)
- Tài liệu NIH WIN: LCD điển hình cho nữ 1000–1200 kcal/ngày. — [NIH WIN brochure](https://www.govinfo.gov/content/pkg/GOVPUB-HE20-PURL-LPS78142/pdf/GOVPUB-HE20-PURL-LPS78142.pdf)
- Mức 1200–1500 kcal (nữ) và 1500–1800 kcal (nam) cho LCD chỉ gặp ở nguồn đại chúng, không phải văn bản NIH. — [Healthline](https://www.healthline.com/nutrition/1200-calorie-diet-review); [WebMD](https://webmd.com/diet/what-is-1200-calories-diet)
- Eat This Much FAQ không nêu sàn calo hay lời miễn trừ y tế. — [Eat This Much FAQ](https://www.eatthismuch.com/faq)
- MacroFactor chỉ nêu sàn chất béo, không nêu sàn tổng calo. — [MacroFactor help 222](https://help.macrofactorapp.com/en/articles/222-how-does-macrofactor-make-adjustments-for-a-weight-gain-or-weight-loss-goal)

### Inferences
Quy tắc đề xuất (CHECK trong SQL + kiểm ở API):
- Tuổi < 18: không tạo mục tiêu thâm hụt; chỉ hiển thị khuyến nghị chung.
- Sàn kcal = max(BMR, 1200 nữ / 1500 nam) – suy luận thận trọng, không có nguồn chính thức cho mốc cụ thể; không bao giờ < 800 (mốc VLCD của NIH).
- Tốc độ giảm > 1%/tuần hoặc BMI < 18,5 mà chọn giảm cân → chặn và gợi ý duy trì/tăng cân.
- Mang thai, cho con bú, tiểu đường dùng insulin, bệnh thận, tiền sử rối loạn ăn uống → cờ `CanTuVanChuyenGia`, không sinh thâm hụt.
- Lời miễn trừ hiển thị ở màn hình mục tiêu.

### Gaps
- Không tìm được văn bản chính thức (Bộ Y tế/Viện Dinh dưỡng) quy định sàn calo cho app tự động.
- Không có nguồn về lời miễn trừ chuẩn của các app (Eat This Much FAQ không có).
