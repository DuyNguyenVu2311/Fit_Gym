# Nguồn dữ liệu dinh dưỡng Việt Nam và các nền tảng dinh dưỡng đang dùng tại Việt Nam

Ngày khảo sát: 17/12/2026. Mọi số liệu dưới đây đều có URL. Nguồn thứ cấp (nhà thuốc, bệnh viện, blog) được ghi rõ là thứ cấp. Những gì chưa kiểm chứng được nằm ở mục Gaps.

## 1. Bảng thành phần thực phẩm Việt Nam (Viện Dinh dưỡng Quốc gia, NIN)

### Takeaway
Bảng thành phần thực phẩm Việt Nam năm 2007 (NXB Y học, Nguyễn Công Khẩn và Hà Thị Anh Đào chủ biên) là nguồn chuẩn mà nhiều app Việt ghi là dữ liệu gốc. Bảng có 526 thực phẩm thuộc 14 nhóm, giá trị tính trên 100 g phần ăn được. Bảng chỉ có bản in hoặc PDF lưu hành không chính thức. Tôi không tìm thấy bản open data hay giấy phép tái sử dụng công khai nào, nên đồ án chỉ nên trích một tập nhỏ có ghi nguồn, không sao chép toàn bộ bảng.

### Cited Findings
- Bảng năm 2007 có "thành phần 526 thực phẩm thuộc 14 nhóm". Mỗi thực phẩm ghi "hàm lượng trung bình các thành phần dinh dưỡng và phi dinh dưỡng trong 100 g thực phẩm". Nguồn này nêu tên 12 nhóm: ngũ cốc, rau củ quả, thịt, thủy sản, sữa, dầu mỡ, bơ, đồ hộp, bánh mứt kẹo, gia vị, nước chấm, nước giải khát. Đây là nguồn thứ cấp — [trungtamthuoc.com](https://trungtamthuoc.com/bai-viet/thanh-phan-cua-thuc-pham-1-co-so-de-xay-dung-che-do-an-p1)
- Các cột được nguồn này trích lại: năng lượng (kcal), nước, protein, lipid, glucid; khoáng chất (Ca, P, Fe, Na, K, Mg, Zn, Se...); vitamin (A, β-caroten, B1, B2, PP, C...). Tài liệu tham khảo: Nguyễn Công Khẩn, Hà Thị Anh Đào (2007), NXB Y học, Hà Nội — [trungtamthuoc.com](https://trungtamthuoc.com/bai-viet/thanh-phan-cua-thuc-pham-1-co-so-de-xay-dung-che-do-an-p1)
- Bảng 2007 dựa trên bảng năm 2000 và dữ liệu của ASEAN, Mỹ, Đức, Đan Mạch — [trungtamthuoc.com](https://trungtamthuoc.com/bai-viet/thanh-phan-cua-thuc-pham-1-co-so-de-xay-dung-che-do-an-p1)
- Danh mục xuất bản của mạng ASEANFOODS (INMU, Mahidol) có ghi "Nutritive Composition Table of Vietnamese Foods (2000)" kèm chú thích "contact National Centre". Danh mục không có link tải — [INMU ASEANFOODS publications](https://inmu.mahidol.ac.th/aseanfoods/publication.html)
- FAO INFOODS liệt kê Việt Nam là thành viên ASEANFOODS. Điều phối viên quốc gia là Le Hong Dung, Viện Dinh dưỡng, 48B Tăng Bạt Hổ, Hà Nội — [FAO INFOODS ASEANFOODS](https://www.fao.org/infoods/infoods/regional-data-centres/aseanfoods/en/)
- Tháng 12/2025: Bui Dang Quang và cộng sự công bố "Vietnam's first agri-food composition database" trên Asian Journal of Agriculture and Development, tập 22, số 2. Cơ sở dữ liệu gồm 100 sản phẩm thuộc 7 nhóm (ngũ cốc, củ, đậu và hạt, rau, quả, trứng, sữa), mẫu lấy từ 01/2022 đến 06/2024. Các chất được phân tích gồm protein thô, lipid thô và vitamin (ví dụ đậu nành 34,82 g protein/100 g, ổi 153,37 mg vitamin C/100 g). Trang bài báo không nêu giấy phép dữ liệu — [AJAD/SEARCA](https://ajad.searca.org/article?p=5270)
- Cổng viendinhduong.vn có mục "Tra cứu đề tài" và "Số liệu thống kê", tôi không thấy công cụ tra cứu thành phần thực phẩm. Viện có dịch vụ kiểm nghiệm giá trị dinh dưỡng có thu phí — [Tờ rơi dịch vụ kiểm nghiệm VDD](https://www.viendinhduong.vn/FileUpload/Documents/Nam%202024/TR%20gioi%20thieu%20cac%20DV%20cua%20Vien_In%202023/To%20roi%20gioi%20thieu%20(Dich%20Vu%20Kiem%20Nghiem_VDD).pdf); [viendinhduong.vn tra cứu đề tài](https://viendinhduong.vn/vi/lookup/de-tai-nghien-cuu-khoa-hoc/68035cd9359ef722321fcceb)

### Inferences
- Đồ án nên tạo bảng `ThucPham` trong SQL Server, nhập tay khoảng 50 đến 100 thực phẩm rẻ, dễ mua (gạo, trứng, ức gà, cá basa, đậu phụ, rau muống, chuối...). Lấy số liệu từ bảng NIN 2007 cho mỗi 100 g phần ăn được, mỗi dòng có cột nguồn trích dẫn (ví dụ `NguonDuLieu = 'NIN 2007, tr. x'`). Cách này hợp với quy tắc "mọi dữ liệu nghiệp vụ trong SQL" và tránh rủi ro sao chép toàn bộ ấn phẩm có bản quyền.
- Bảng NIN tính theo 100 g phần ăn được và có cột tỷ lệ thải bỏ. App cần cột `TyLeThaiBo` để quy đổi từ khối lượng mua ở chợ (cả vỏ, xương) sang khối lượng ăn được. Đây cũng là chỗ để nối với giá tiền khi gợi ý theo ngân sách.

### Gaps
- Chưa xác minh được bảng 2007 có cột tỷ lệ thải bỏ, cột chất xơ, acid béo hay đường tự do không. Tôi chưa đọc được bản gốc, chỉ có nguồn thứ cấp liệt kê cột.
- Không tìm thấy bản cập nhật chính thức sau 2007 (ví dụ một bảng 2017 hay 2019) trên viendinhduong.vn.
- Không tìm thấy điều khoản giấy phép hay bản quyền dữ liệu của bảng NIN. Nên coi đây là ấn phẩm có bản quyền của NXB Y học: được trích dẫn có ghi nguồn, không được phân phối lại toàn bộ.
- Không có link tải chính thức. Các bản PDF lưu hành trên mạng không rõ nguồn gốc pháp lý.

## 2. Nhu cầu dinh dưỡng khuyến nghị và lời khuyên dinh dưỡng (Viện Dinh dưỡng, Bộ Y tế)

### Takeaway
Tôi kiểm được văn bản pháp lý hiện hành là Phụ lục 01 Thông tư 43/2014/TT-BYT, nhưng bản lấy được chỉ có khoáng chất và vitamin. Bảng năng lượng theo tuổi, giới, mức lao động chỉ có qua nguồn thứ cấp (Tâm Anh), nguồn này ghi "Viện Dinh dưỡng" mà không ghi năm. Không tìm được bản gốc của ấn phẩm "Nhu cầu dinh dưỡng khuyến nghị cho người Việt Nam" năm 2016 để đối chiếu tỷ lệ % protein, lipid, glucid. Vì vậy các tỷ lệ này phải ghi `[CHƯA CÓ SỐ LIỆU]` hoặc lấy từ tài liệu gốc in.

### Cited Findings
- Phụ lục 01 "Bảng nhu cầu dinh dưỡng khuyến nghị cho người Việt Nam" ban hành kèm Thông tư 43/2014/TT-BYT ngày 24/11/2014. Bản docx gồm 3 phần: khoáng chất và vi chất; iốt, sắt, kẽm; vitamin. Ghi chú cuối phụ lục: "Bảng trên sẽ được cập nhật theo quy định hiện hành của Bộ Y tế" — [thuvienphapluat Phụ lục 01](https://cdn.thuvienphapluat.vn/phap-luat/2022-2/QD/250401/bang-nhu-cau-dinh-duong.docx); [vbpl.moj.gov.vn](https://vbpl.moj.gov.vn/TW/Lists/vbpq/Attachments/44370/Phuluc.doc)
- Một số giá trị cho người trưởng thành trong Phụ lục 01. Nam và nữ 19-49 tuổi: Ca 700 mg, Mg 205 mg, P 700 mg/ngày. Selen: nam 34 µg, nữ 26 µg. Iốt 150 µg. Sắt khi khẩu phần có giá trị sinh học 10%: nam 18,3 mg, nữ 39,2 mg. Kẽm khi hấp thu vừa: nam 7,0 mg, nữ 4,9 mg. Vitamin C 70 mg — [Phụ lục 01 TT 43/2014](https://cdn.thuvienphapluat.vn/phap-luat/2022-2/QD/250401/bang-nhu-cau-dinh-duong.docx)
- Bảng năng lượng (kcal/ngày) theo mức hoạt động thể lực (HĐTL) nhẹ, trung bình, nặng, ghi nguồn "Viện Dinh dưỡng, Bộ Y tế", không ghi năm. Nguồn thứ cấp — [Bệnh viện Tâm Anh](https://tamanhhospital.vn/1-ngay-can-bao-nhieu-calo/)
  - Nam 20-29: 2200 / 2570 / 2940; Nữ 20-29: 1760 / 2050 / 2340
  - Nam 30-49: 2010 / 2350 / 2680; Nữ 30-49: 1730 / 2010 / 2300
  - Nam 50-69: 2000 / 2330 / 2660; Nữ 50-69: 1700 / 1980 / 2260
  - Nam ≥70: 1870 / 2190 / 2520; Nữ ≥70: 1550 / 1820 / 2090
- Bảng RDA 2007 của Việt Nam đã công bố trên Asia Pac J Clin Nutr 2008, 17(S2) — [PubMed 18460440](https://pubmed.ncbi.nlm.nih.gov/18460440/). Tôi không đọc được bản PDF ([APJCN](https://apjcn.qdu.edu.cn/17_6_5.pdf)) vì file nén.
- Viện có đề tài "Nhu cầu dinh dưỡng khuyến nghị cho người Việt Nam trong giai đoạn mới" — [viendinhduong.vn](https://viendinhduong.vn/vi/lookup/de-tai-nghien-cuu-khoa-hoc/68035d13359ef722321fce06)
- FAO ghi bộ hướng dẫn chính thức là "10 lời khuyên dinh dưỡng hợp lý giai đoạn 2013-2020", do Viện Dinh dưỡng chủ trì. Bản đầu năm 1995, sửa năm 2001, 2006, 2013. Các lời khuyên chỉ định tính: ăn đa dạng; protein từ cả thực vật và động vật (tăng tôm, cua, cá, đậu); dầu mỡ vừa phải; hạn chế muối, dùng muối iốt; ăn rau quả hằng ngày; uống đủ nước; vận động, giữ cân nặng, hạn chế rượu, nước ngọt, đồ ngọt. Tháp 7 tầng: đáy là ngũ cốc và củ, đỉnh là đường và muối — [FAO Dietary guidelines Viet Nam](https://www.fao.org/nutrition/education/dietary-guidelines/regions/vietnam/en/)
- Nguồn thứ cấp về tháp người trưởng thành ghi các mức: muối dưới 5 g/ngày, thịt tối đa 150-210 g/ngày, nước 8-12 đơn vị 200 ml/ngày, khoảng 12 kg ngũ cốc/tháng. Trang không ghi phiên bản tháp — [Vinmec](https://www.vinmec.com/vie/bai-viet/thap-dinh-duong-cho-nguoi-truong-thanh-tai-viet-nam-vi)
- Đường: tối đa 500 g/tháng, nguồn thứ cấp — [Hello Bác sĩ, tháp dinh dưỡng](https://hellobacsi.com/an-uong-lanh-manh/thong-tin-dinh-duong/thap-dinh-duong/). Có nguồn khác ghi "5 muỗng đường" mà không định nghĩa muỗng. Hai nguồn không khớp nhau — [Long Châu](https://nhathuoclongchau.com.vn/bai-viet/thap-dinh-duong-cho-nguoi-truong-thanh-che-do-an-phu-hop-cho-suc-khoe.html)
- Glucid 330-360 g/ngày cho người 30-49 tuổi, "Viện Dinh dưỡng khuyến nghị", theo báo Đại Đoàn Kết (thứ cấp) — [daidoanket.vn](https://daidoanket.vn/tre-can-bao-nhieu-nang-luong-duong-chat-moi-ngay-10114119.html)
- Dự thảo năm 2026 trên cổng Chính phủ nêu giá trị tham chiếu cho nhãn: 2000 kcal, protein 50 g, chất béo tối đa 25% tổng năng lượng. Đây là dự thảo về ghi nhãn, không phải RDA — [datafiles.chinhphu.vn 30-byt-2.pdf](https://datafiles.chinhphu.vn/cpp/files/vbpq/2026/7/30-byt-2.pdf)

### Inferences
- Bảng năng lượng nêu trên (8 nhóm tuổi-giới × 3 mức HĐTL) vừa với một bảng tham chiếu SQL `NhuCauNangLuong(NhomTuoi, GioiTinh, MucHoatDong, Kcal)`. App dùng giá trị này làm mức duy trì. Mục tiêu giảm, tăng, recomp được tính bằng cách cộng hoặc trừ trên mức đó; tỷ lệ cộng trừ phải lấy từ nguồn thể thao, không lấy từ NIN.
- Các mức "muối < 5 g", "đường ≤ 500 g/tháng" chỉ nên dùng làm cảnh báo định tính cho tới khi có bản gốc.

### Gaps
- Chưa tìm được bản gốc ấn phẩm 2016 "Nhu cầu dinh dưỡng khuyến nghị cho người Việt Nam" (NXB Y học). Chưa kiểm được tỷ lệ % protein, lipid, glucid, chất xơ (g/ngày) hay natri cho người trưởng thành. Các con số hay lan truyền (protein 13-20%, lipid 20-25%, chất xơ 20-22 g) không có nguồn gốc nào xác nhận.
- Bảng năng lượng Tâm Anh không ghi năm và không định nghĩa mức HĐTL. Cần đối chiếu với bản in 2016 trước khi đưa vào báo cáo.
- Không tải được tài liệu "Tháp dinh dưỡng hợp lý cho người trưởng thành giai đoạn 2016-2020" từ viendinhduong.vn. Trang [dinh dưỡng cộng đồng](https://viendinhduong.vn/vi/dinh-duong-cong-dong.html) chỉ có danh mục.

## 3. App và website đếm calo, gợi ý thực đơn món Việt

### Takeaway
Các app Việt đang có (Caloer, Wao, Kalos, "Tính Calo và Hỗ trợ Eat Clean", Nudi) đều làm cùng một việc chính: cơ sở dữ liệu món Việt, mục tiêu calo theo giảm, tăng, giữ cân, tăng cơ, và AI nhận diện món qua ảnh. Không app nào trong số tôi kiểm tra có bộ lọc theo ngân sách hay giá thực phẩm ở chợ. Đây là khoảng trống mà đồ án có thể nhắm vào.

### Cited Findings
- **Caloer** (nhà phát triển Nguyen Hai Anh), iOS. Mô tả "hàng nghìn thực phẩm từ khắp nơi trên Việt Nam"; có kế hoạch ăn và tập theo mục tiêu, thực đơn "do chuyên gia dinh dưỡng thiết kế"; AI nhận diện món từ ảnh và quét nhãn dinh dưỡng. Nguồn dữ liệu ghi "tổng hợp từ các nguồn uy tín", không nêu cụ thể. Giá: gói 12 tháng 459.000 đ, Premium 12 tháng 499.000 đ. Đánh giá 4,7/5 (khoảng 5,1 nghìn lượt). Một số review than lag và số calo không nhất quán. Trang không nhắc tới ngân sách — [App Store Caloer](https://apps.apple.com/vn/app/id6474173293)
- **Wao** (BEWAO CORPORATION), iOS. Ghi "hơn 2 triệu" món và thực phẩm "verified by nutritionists"; dữ liệu lấy từ "national nutrition institute data" và công thức chuẩn; AI chụp ảnh nhận món; AI tạo thực đơn, danh sách đi chợ; mục tiêu giảm, tăng cân, tăng cơ, duy trì; Premium cho đặt mục tiêu macro và vi chất. Giá 0,99 USD/tuần, 2,99 USD/tháng, 19,99 USD/năm. Đánh giá 4,7/5 (29 lượt). Trang không nhắc tới ngân sách — [App Store Wao](https://apps.apple.com/us/app/wao-calo-dinh-d%C6%B0%E1%BB%A1ng/id6737834587)
- **Kalos** ("Thực đơn tăng giảm cân") ghi nguồn dữ liệu là Bảng thành phần thực phẩm Việt Nam của Viện Dinh dưỡng Quốc gia. Thông tin lấy từ snippet tìm kiếm; trang App Store trả 404 khi tôi tải — [App Store Kalos](https://apps.apple.com/us/app/id6456266799)
- **"Tính Calo và Hỗ trợ Eat Clean"** cũng ghi dựa trên "BẢNG THÀNH PHẦN THỰC PHẨM VIỆT NAM" (snippet tìm kiếm) — [App Store](https://apps.apple.com/us/app/%EA%B9%A8%EB%81%97%ED%95%9C-%EB%8B%A4%EC%9D%B4%EC%96%B4%ED%8A%B8-%EC%B6%94%EC%A0%81%EA%B8%B0-%EB%A8%B9%EA%B8%B0/id1533430697?l=vi)
- **Nudi**: từ điển dinh dưỡng các món nhà hàng và thực phẩm thông dụng ở Việt Nam (snippet) — [App Store Nudi](https://apps.apple.com/vn/app/nudi/id1370788591)
- **FatSecret** có bản tiếng Việt — [fatsecret.com/vi](https://www.fatsecret.com/vi/ung-dung). Bài tổng hợp app tính calo cho thị trường Việt — [FPT Shop](https://fptshop.com.vn/tin-tuc/giai-tri/app-tinh-calo-162169)

### Inferences
- Các app ghi nguồn NIN cho thấy bảng NIN 2007 là chuẩn thực tế của thị trường. Đồ án nên dùng cùng chuẩn này và ghi trích dẫn IEEE.
- Không app nào được kiểm có trường giá tiền. Bảng `ThucPham` có thêm cột `GiaThamKhao`, `DonViBan`, `NoiMua` (chợ, cửa hàng tiện lợi, siêu thị) sẽ là điểm khác biệt. Giá phải ghi rõ là dữ liệu mẫu, kèm ngày khảo sát.
- Phần AI chụp ảnh nhận món đã có ở các app thương mại. Đồ án không cần làm phần này vì ngoài phạm vi.

### Gaps
- Chưa xác minh số món trong cơ sở dữ liệu của Kalos, Eat Clean, Nudi, Eatsy. Chưa đọc trang chính thức của các app này.
- Không tìm thấy công cụ dinh dưỡng chính thức của bệnh viện (khoa dinh dưỡng) cho người dùng tự tra.
- Không có số liệu độc lập về độ chính xác dữ liệu của các app. Con số "2 triệu món" của Wao là tự công bố.

## 4. Cơ sở dữ liệu quốc tế làm nguồn dự phòng

### Takeaway
USDA FoodData Central là nguồn dự phòng sạch nhất về pháp lý (CC0, có API miễn phí). Open Food Facts hợp cho sản phẩm đóng gói có mã vạch ở Việt Nam, nhưng giấy phép ODbL buộc chia sẻ lại cơ sở dữ liệu dẫn xuất và phải ghi công. Bảng ASEAN của INFOODS không có link tải công khai.

### Cited Findings
- FoodData Central (USDA) phát hành theo CC0 1.0 Universal, không cần xin phép, USDA đề nghị ghi nguồn. API cần khóa data.gov. Giới hạn 1.000 request/giờ/IP; DEMO_KEY chỉ được 30 request/giờ và 50 request/ngày — [FDC API Guide](http://fdc.nal.usda.gov/api-guide/)
- Open Food Facts: cơ sở dữ liệu theo ODbL 1.0, nội dung theo DbCL 1.0, ảnh theo CC-BY-SA. Dùng công khai phải ghi "Contains data from Open Food Facts, available under the Open Database License". Bản dẫn xuất công khai phải chia sẻ theo ODbL. Định dạng xuất gồm MongoDB dump, JSONL, Parquet, CSV. API chỉ dùng cho từng lượt quét thật của người dùng, không dùng để cào hàng loạt — [Open Food Facts data](https://world-vi.openfoodfacts.org/data)
- Open Food Facts phiên bản Việt Nam ghi 2.622 thành phần, dữ liệu do cộng đồng nhập — [vn.openfoodfacts.org/ingredients](https://vn.openfoodfacts.org/ingredients)
- ASEAN Food Composition Tables (2000) tổng hợp từ 6 bảng quốc gia. Muốn có phải liên hệ trung tâm khu vực (INMU, Mahidol); trang bản điện tử không có link tải — [INMU ASEANFOODS](https://inmu.mahidol.ac.th/aseanfoods/composition_data.html); [FAO INFOODS Asia tables](https://www.fao.org/infoods/infoods/tables-and-databases/asia/en/)

### Inferences
- Thứ tự ưu tiên khi nhập dữ liệu: (1) NIN 2007 cho thực phẩm tươi Việt Nam, nhập tay và trích dẫn; (2) USDA FDC (CC0) cho món chưa có trong NIN, ghi `NguonDuLieu = 'USDA FDC #id'`; (3) Open Food Facts chỉ dùng cho hàng đóng gói ở cửa hàng tiện lợi, nếu dùng phải ghi công ODbL trong app.
- Cột `NguonDuLieu` ở mỗi dòng giúp trả lời câu hỏi bảo vệ đồ án "số liệu lấy từ đâu".

### Gaps
- Chưa kiểm tra USDA FDC có bao nhiêu món Việt (ví dụ phở, bánh mì) trong nhóm Survey (FNDDS).
- Chưa kiểm tra trang tải dữ liệu FDC (định dạng CSV/JSON) vì trang API guide chỉ dẫn link.
