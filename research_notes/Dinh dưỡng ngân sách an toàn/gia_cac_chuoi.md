# Giá thực phẩm ở các chuỗi siêu thị và cửa hàng tiện lợi Việt Nam ngoài Bách Hóa Xanh

Cách đọc: trang web của từng chuỗi được mở bằng trình duyệt thật (playwright-cli) ngày 17/12/2026, ở chế độ khách (không đăng nhập, không chọn cửa hàng, không thêm vào giỏ). Giá là giá hiển thị cho cửa hàng hoặc khu vực mặc định của trang. Trang không cho biết đó là cửa hàng nào, nên giá có thể khác theo tỉnh và cửa hàng. Cột VND/kg (hoặc VND/L) là số em tự tính (giá chia khối lượng), làm tròn đến 100 đ. "KM" là giá khuyến mãi tại ngày đọc; số trong ngoặc là giá gốc. URL dẫn tới trang tìm kiếm, nơi đã đọc giá.

URL tìm kiếm theo chuỗi (thay `<từ khóa>`):
- WinMart: `https://winmart.vn/search/<từ khóa>`
- Co.op Online: `https://cooponline.vn/search?router=productListing&query=<từ khóa>`
- Emart: `https://emartmall.com.vn/index.php?route=product/search&search=<từ khóa>`
- Kingfoodmart: `https://kingfoodmart.com/search?keyword=<từ khóa>`

## Giá ở siêu thị (WinMart, Co.op Online, Emart, Kingfoodmart) cho 25 mặt hàng

### Takeaway
Đọc được giá trực tiếp ở 4 chuỗi: WinMart, Co.op Online (Co.opmart/Co.opXtra), Emart và Kingfoodmart. Không đọc được AEON và Lotte Mart (URL tìm kiếm trả trang lỗi hoặc trang trống). GO!/Big C chưa thử. Các món rẻ nhất tính theo kg ở 4 chuỗi: gạo khoảng 18.000 đến 25.000 đ/kg, bắp cải trắng 15.900 đến 17.900 đ/kg, chuối sứ khoảng 20.900 đ/kg, khoai lang mật 29.500 đ/kg, đậu hũ non 32.700 đến 50.000 đ/kg, trứng gà khoảng 2.700 đến 3.900 đ/quả, đùi và má đùi gà 66.500 đến 98.000 đ/kg, ức gà phi lê 78.000 đến 112.900 đ/kg, cá basa nguyên con hoặc cắt khúc 78.000 đến 99.000 đ/kg. Cá ngừ hộp đắt nhất trong nhóm đạm: 162.000 đến 291.000 đ/kg.

### Cited Findings

#### Trứng gà
- WinMart: Trứng gà tươi Dabaco hộp 10 quả 38.700 đ → 3.870 đ/quả; Trứng gà sạch O'LALA hộp 10 quả 39.000 đ — [WinMart](https://winmart.vn/search/trung%20ga)
- Co.op Online: Trứng gà vỉ 10 trứng x 60 g Nông Trại Xanh 27.000 đ (KM, gốc 33.000 đ, -18%) → 2.700 đ/quả, 45.000 đ/kg; Trứng gà không phôi L1 hộp 10 trứng V.Farm 30.000 đ (KM, gốc 32.000 đ) — [Co.op Online](https://cooponline.vn/search?router=productListing&query=tr%E1%BB%A9ng%20g%C3%A0)
- Emart: Hộp 10 trứng gà Vfood size XL 35.900 đ (KM, gốc 39.000 đ); Hộp 10 trứng gà hồng Vfood 36.900 đ (KM, gốc 40.000 đ); Hộp 30 trứng cút Vfood 30.000 đ — [Emart](https://emartmall.com.vn/index.php?route=product/search&search=tr%E1%BB%A9ng)
- Kingfoodmart: Trứng gà tươi QL size 55 g hộp 10 quả, giá đọc được 28.000 đ (26.000 đ/hộp khi mua 2). Trên trang, giá nằm phía trên tên sản phẩm và có chèn dòng quảng cáo, nên có thể giá 26.000 đ (24.000 đ khi mua 2) mới là giá của hộp này. Cần mở trang sản phẩm để xác nhận — [Kingfoodmart](https://kingfoodmart.com/search?keyword=tr%E1%BB%A9ng%20g%C3%A0)

#### Ức gà
- WinMart: MEATDELI phi lê ức gà 0,5 kg 56.450 đ → 112.900 đ/kg — [WinMart](https://winmart.vn/search/uc%20ga)
- Co.op Online: Ức gà không da Ba Huân 500 g 49.000 đ → 98.000 đ/kg (đang "tạm hết hàng"); Ức gà có xương Ba Huân 500 g 34.000 đ → 68.000 đ/kg (tạm hết hàng) — [Co.op Online](https://cooponline.vn/search?router=productListing&query=%E1%BB%A9c%20g%C3%A0)
- Emart: Phi lê ức gà CP 500 g 43.900 đ → 87.800 đ/kg; Phi lê ức gà không da Japfa 500 g 53.900 đ → 107.800 đ/kg; Phi lê ức gà không da Unitek 500 g 58.900 đ (KM, gốc 64.900 đ) — [Emart](https://emartmall.com.vn/index.php?route=product/search&search=%E1%BB%A9c%20g%C3%A0)
- Kingfoodmart: Phi lê ức gà không da Japfa khay 500 g 39.000 đ (KM -25%, gốc 52.500 đ) → 78.000 đ/kg; Phi lê ức gà không da CP khay 500 g 55.000 đ (47.000 đ khi mua 2) → 110.000 đ/kg — [Kingfoodmart](https://kingfoodmart.com/search?keyword=%E1%BB%A9c%20g%C3%A0)

#### Đùi gà
- WinMart: MEATDELI má đùi gà 0,5 kg 47.950 đ → 95.900 đ/kg; CP má đùi gà công nghiệp VietGAP 94.000 đ/kg; OGARI đùi tỏi gà công nghiệp 110.000 đ/kg — [WinMart](https://winmart.vn/search/dui%20ga)
- Co.op Online: Đùi gà góc tư JAPFA 500 g 40.000 đ → 80.000 đ/kg; Má đùi gà công nghiệp Co.op Select 500 g 35.400 đ → 70.800 đ/kg — [Co.op Online](https://cooponline.vn/search?router=productListing&query=%C4%91%C3%B9i%20g%C3%A0)
- Emart: Má đùi gà Japfa 500 g 39.000 đ → 78.000 đ/kg; Má đùi gà Unitek 480 g 31.900 đ (KM -20%, gốc 39.900 đ) → 66.500 đ/kg — [Emart](https://emartmall.com.vn/index.php?route=product/search&search=%C4%91%C3%B9i%20g%C3%A0)
- Kingfoodmart: Đùi gà góc tư CP vỉ 500 g 44.500 đ → 89.000 đ/kg; Phi lê má đùi không da Japfa khay 500 g 49.000 đ (KM -17%, gốc 59.500 đ) → 98.000 đ/kg — [Kingfoodmart](https://kingfoodmart.com/search?keyword=%C4%91%C3%B9i%20g%C3%A0)

#### Thịt heo nạc
- WinMart: MEATDELI thịt nạc đùi heo 0,44 kg 72.996 đ → 165.900 đ/kg; nạc thăn heo 0,44 kg 73.436 đ → 166.900 đ/kg — [WinMart](https://winmart.vn/search/thit%20heo%20nac)
- Co.op Online: Thịt nạc đùi heo Vissan 165.000 đ/kg (tạm hết hàng); Nạc dăm heo Anh Hoàng Thy 182.000 đ/kg — [Co.op Online](https://cooponline.vn/search?router=productListing&query=th%E1%BB%8Bt%20n%E1%BA%A1c)
- Emart: Nạc dăm heo 700 g 136.500 đ → 195.000 đ/kg — [Emart](https://emartmall.com.vn/index.php?route=product/search&search=th%E1%BB%8Bt%20n%E1%BA%A1c)
- Kingfoodmart: Nạc dăm 600 g 85.920 đ (KM -20%, gốc 107.400 đ) → 143.200 đ/kg — [Kingfoodmart](https://kingfoodmart.com/search?keyword=th%E1%BB%8Bt%20n%E1%BA%A1c)

#### Cá basa
- WinMart: Cá basa không đầu 99.000 đ/kg — [WinMart](https://winmart.vn/search/ca%20basa)
- Co.op Online: Cá basa nguyên con bỏ đầu 78.000 đ/kg; Phi lê basa tươi Thoại An 128.000 đ/kg — [Co.op Online](https://cooponline.vn/search?router=productListing&query=c%C3%A1%20basa)
- Emart: Cá basa cắt khoanh đóng vỉ 88.000 đ/kg; Phi lê cá basa đóng vỉ 138.000 đ/kg; Phi lê cá basa An Vĩnh 500 g 61.600 đ (KM -22%, gốc 79.000 đ) → 123.200 đ/kg — [Emart](https://emartmall.com.vn/index.php?route=product/search&search=c%C3%A1%20basa)
- Kingfoodmart: Cá basa cắt khúc VietGAP vỉ 500 g 45.900 đ → 91.800 đ/kg; Cá basa phi lê VietGAP vỉ 300 g 39.900 đ (35.900 đ khi mua 2) → 133.000 đ/kg — [Kingfoodmart](https://kingfoodmart.com/search?keyword=c%C3%A1%20basa)

#### Cá ngừ hộp
- WinMart: Seaspimex cá ngừ ngâm nước muối 185 g 30.000 đ → 162.200 đ/kg; Cá ngừ ngâm dầu Seaspimex 185 g 33.500 đ → 181.100 đ/kg — [WinMart](https://winmart.vn/search/ca%20ngu%20hop)
- Co.op Online: Cá ngừ trắng Co.op Select hộp 170 g 31.600 đ (KM -11%, gốc 35.600 đ) → 185.900 đ/kg; Cá ngừ ngâm dầu Seaspimex 185 g 33.200 đ → 179.500 đ/kg — [Co.op Online](https://cooponline.vn/search?router=productListing&query=c%C3%A1%20ng%E1%BB%AB%20h%E1%BB%99p)
- Emart: Cá ngừ Ayam Brand ngâm nước ít béo 150 g 43.700 đ (KM -10%, gốc 48.500 đ) → 291.300 đ/kg; Cá ngừ Sea Crown xắt khúc ngâm muối 140 g 39.400 đ → 281.400 đ/kg — [Emart](https://emartmall.com.vn/index.php?route=product/search&search=c%C3%A1%20ng%E1%BB%AB)

#### Đậu hũ
- WinMart: ABC đậu hũ non Sora 300 g 14.000 đ → 46.700 đ/kg; ABC đậu hũ túi Kinh Bắc 240 g 11.200 đ → 46.700 đ/kg — [WinMart](https://winmart.vn/search/%C4%91%E1%BA%ADu%20h%C5%A9)
- Co.op Online: Đậu hũ non Co.op Select 300 g 9.800 đ → 32.700 đ/kg; Đậu hủ chiên Co.op Select Ichi 500 g 24.000 đ (KM, gốc 26.700 đ) → 48.000 đ/kg — [Co.op Online](https://cooponline.vn/search?router=productListing&query=%C4%91%E1%BA%ADu%20h%C5%A9)
- Emart: Đậu hũ ta Vị Nguyên 280 g 10.900 đ (KM -27%, gốc 14.900 đ) → 38.900 đ/kg — [Emart](https://emartmall.com.vn/index.php?route=product/search&search=%C4%91%E1%BA%ADu%20h%C5%A9)
- Kingfoodmart: Đậu hũ non Vị Nguyên 280 g 14.000 đ → 50.000 đ/kg; Đậu hũ trắng Ichi-Sakura Ichiban 240 g 11.000 đ (8.900 đ khi mua 2) → 45.800 đ/kg — [Kingfoodmart](https://kingfoodmart.com/search?keyword=%C4%91%E1%BA%ADu%20h%C5%A9)

#### Đậu xanh, đậu đen, đậu phộng
- Co.op Online: Đậu xanh hạt Xuân Hồng 500 g 37.200 đ → 74.400 đ/kg; Đậu đen Xuân Hồng 500 g 38.800 đ → 77.600 đ/kg; Đậu phộng Xuân Hồng 500 g 52.200 đ → 104.400 đ/kg — [Co.op đậu xanh](https://cooponline.vn/search?router=productListing&query=%C4%91%E1%BA%ADu%20xanh); [Co.op đậu đen](https://cooponline.vn/search?router=productListing&query=%C4%91%E1%BA%ADu%20%C4%91en); [Co.op đậu phộng](https://cooponline.vn/search?router=productListing&query=%C4%91%E1%BA%ADu%20ph%E1%BB%99ng)
- Emart: Đậu xanh hạt PMT 450 g 38.000 đ → 84.400 đ/kg — [Emart](https://emartmall.com.vn/index.php?route=product/search&search=%C4%91%E1%BA%ADu%20xanh)
- WinMart: Đậu đen Thu Dung 500 g 51.500 đ → 103.000 đ/kg; Lạc (đậu phộng) đỏ Cooks' 350 g 59.100 đ → 168.900 đ/kg. Tìm "đậu xanh" không ra đậu xanh hạt — [WinMart đậu đen](https://winmart.vn/search/%C4%91%E1%BA%ADu%20%C4%91en); [WinMart đậu phộng](https://winmart.vn/search/%C4%91%E1%BA%ADu%20ph%E1%BB%99ng)

#### Gạo trắng
- WinMart: Ngọc Nương gạo thơm 3 kg 62.900 đ (KM -5%, gốc 66.000 đ) → 21.000 đ/kg; An Đình gạo Japonica 3 kg 65.000 đ → 21.700 đ/kg — [WinMart](https://winmart.vn/search/gao)
- Co.op Online: Gạo Jasmine Xuân Hồng 5 kg 119.200 đ → 23.800 đ/kg; Gạo thơm lài Xuân Hồng 5 kg 125.500 đ → 25.100 đ/kg; Gạo tấm thơm Xuân Hồng 1 kg 27.600 đ — [Co.op Online](https://cooponline.vn/search?router=productListing&query=g%E1%BA%A1o)
- Emart: Gạo Đài Thơm 8 Gạo Ơi túi 5 kg 89.900 đ (KM -28%, gốc 125.000 đ) → 18.000 đ/kg — [Emart](https://emartmall.com.vn/index.php?route=product/search&search=g%E1%BA%A1o)
- Kingfoodmart: Gạo ST25+ Neptune túi 5 kg 122.000 đ (KM -18%, gốc 150.000 đ, ghi "ưu đãi bạn mới") → 24.400 đ/kg — [Kingfoodmart](https://kingfoodmart.com/search?keyword=g%E1%BA%A1o)

#### Gạo lứt
- Co.op Online: Gạo lứt nâu Cỏ May 2 kg 84.000 đ → 42.000 đ/kg; Gạo lứt tím than Co.op Finest 1 kg 45.000 đ (KM -21%, gốc 57.000 đ); Gạo lức đỏ Xuân Hồng 1 kg 43.500 đ — [Co.op Online](https://cooponline.vn/search?router=productListing&query=g%E1%BA%A1o%20l%E1%BB%A9t)
- Emart: Gạo lức 1 kg 45.000 đ; Gạo lức huyết rồng 1 kg 42.000 đ; Gạo lứt thơm ST25 Simply 1 kg 59.000 đ — [Emart](https://emartmall.com.vn/index.php?route=product/search&search=g%E1%BA%A1o%20l%E1%BB%A9t)
- WinMart: tìm "gạo lứt" chỉ ra sản phẩm chế biến (bún, phở khô gạo lứt); có Gạo huyết rồng 1 kg 55.300 đ — [WinMart](https://winmart.vn/search/gao)

#### Khoai lang
- WinMart: Khoai lang giống Nhật 39.900 đ/kg; Khoai lang mật 54.900 đ/kg — [WinMart](https://winmart.vn/search/khoai%20lang)
- Co.op Online: Khoai lang mật Co.op Select 29.500 đ/kg; Khoai lang 34.900 đ/kg — [Co.op Online](https://cooponline.vn/search?router=productListing&query=khoai%20lang)
- Emart: Khoai lang hạt dẻ baby Antfarm 1 kg 45.900 đ (KM -8%); Khoai lang mật Ant Farm 1 kg 62.900 đ (KM -4%) — [Emart](https://emartmall.com.vn/index.php?route=product/search&search=khoai%20lang)
- Kingfoodmart: Khoai lang giống Nhật xuất khẩu túi 500 g 29.900 đ → 59.800 đ/kg; Khoai lang sữa dẻo túi 500 g 31.000 đ → 62.000 đ/kg — [Kingfoodmart](https://kingfoodmart.com/search?keyword=khoai%20lang)

#### Yến mạch
- WinMart: Xuân An hạt yến mạch nguyên cám 500 g 85.200 đ → 170.400 đ/kg; Yến mạch cán mỏng JO 454 g 103.000 đ → 226.900 đ/kg — [WinMart](https://winmart.vn/search/yen%20mach)
- Co.op Online: Yến mạch nguyên hạt Co.op Select 400 g 51.900 đ (KM -17%, gốc 62.900 đ) → 129.800 đ/kg; Yến mạch nguyên chất Co.op Select 400 g 57.500 đ → 143.800 đ/kg — [Co.op Online](https://cooponline.vn/search?router=productListing&query=y%E1%BA%BFn%20m%E1%BA%A1ch)
- Emart: Yến mạch Quaker túi 1 kg 71.500 đ (KM -40%, gốc 118.500 đ); Yến mạch Xuân An nguyên chất 400 g 69.500 đ → 173.800 đ/kg — [Emart](https://emartmall.com.vn/index.php?route=product/search&search=y%E1%BA%BFn%20m%E1%BA%A1ch)

#### Bánh mì sandwich và bún tươi
- WinMart: Bánh mì sandwich Staff 275 g 21.000 đ → 76.400 đ/kg; VIONE bún tươi 500 g 15.500 đ → 31.000 đ/kg; NL_Bún tươi 17.500 đ/kg — [WinMart sandwich](https://winmart.vn/search/banh%20mi%20sandwich); [WinMart bún](https://winmart.vn/search/bun%20tuoi)
- Co.op Online: Bánh mì sandwich Staff 275 g 21.500 đ → 78.200 đ/kg; Otto sandwich tươi lát 420 g 30.500 đ → 72.600 đ/kg; Bún tươi sợi nhỏ Ba Khánh 500 g 10.000 đ → 20.000 đ/kg; Bún tươi Co.op Select 450 g 26.500 đ (KM -19%) → 58.900 đ/kg — [Co.op sandwich](https://cooponline.vn/search?router=productListing&query=b%C3%A1nh%20m%C3%AC%20sandwich); [Co.op bún](https://cooponline.vn/search?router=productListing&query=b%C3%BAn%20t%C6%B0%C6%A1i)

#### Sữa tươi không đường
- WinMart: Vinamilk sữa tươi tiệt trùng không đường gói 220 ml 9.800 đ → 44.500 đ/L; Thùng 48 hộp Dutch Lady không đường 180 ml 405.600 đ → 46.900 đ/L — [WinMart](https://winmart.vn/search/sua%20tuoi%20khong%20duong)
- Co.op Online: Vinamilk 100% sữa tươi không đường 220 ml 8.400 đ (KM -11%) → 38.200 đ/L; thùng 48 x 220 ml 394.000 đ (KM -11%) → 37.300 đ/L; Green Farm thanh trùng không đường 900 ml 45.000 đ — [Co.op Online](https://cooponline.vn/search?router=productListing&query=s%E1%BB%AFa%20t%C6%B0%C6%A1i%20kh%C3%B4ng%20%C4%91%C6%B0%E1%BB%9Dng)
- Emart: Vinamilk tiệt trùng không đường hộp giấy 1 L 36.500 đ; bịch 220 ml 8.100 đ → 36.800 đ/L — [Emart](https://emartmall.com.vn/index.php?route=product/search&search=s%E1%BB%AFa%20t%C6%B0%C6%A1i%20kh%C3%B4ng%20%C4%91%C6%B0%E1%BB%9Dng)
- Kingfoodmart (trang chủ): Sữa thanh trùng không đường Green Farm Vinamilk 900 ml 49.900 đ, 38.000 đ khi nhận tại siêu thị — [Kingfoodmart](https://kingfoodmart.com/)

#### Sữa chua không đường
- Co.op Online: Sữa chua ăn Nutimilk không đường lốc 4 x 100 g 27.400 đ → 68.500 đ/kg; thùng 48 x 100 g 245.000 đ (KM -25%, gốc 328.000 đ) → 51.000 đ/kg — [Co.op Online](https://cooponline.vn/search?router=productListing&query=s%E1%BB%AFa%20chua%20kh%C3%B4ng%20%C4%91%C6%B0%E1%BB%9Dng)
- Emart: Lốc 4 sữa chua ăn Vinamilk không đường 100 g 22.800 đ (KM -13%, gốc 26.200 đ) → 57.000 đ/kg — [Emart](https://emartmall.com.vn/index.php?route=product/search&search=s%E1%BB%AFa%20chua%20kh%C3%B4ng%20%C4%91%C6%B0%E1%BB%9Dng)
- Kingfoodmart: Lốc 4 Vinamilk không đường 100 g 27.900 đ (25.000 đ khi mua 2) → 69.800 đ/kg; Meiji ít béo vị tự nhiên không đường 500 g 79.900 đ → 159.800 đ/kg — [Kingfoodmart](https://kingfoodmart.com/search?keyword=s%E1%BB%AFa%20chua%20kh%C3%B4ng%20%C4%91%C6%B0%E1%BB%9Dng)
- WinMart: trang tìm kiếm không ra sản phẩm ghi "không đường"; gần nhất là Morinaga không béo ít đường 100 g 8.000 đ/hộp (combo 4 hộp 25.600 đ) — [WinMart](https://winmart.vn/search/sua%20chua%20khong%20duong)

#### Sữa đậu nành không đường
- Co.op Online: Sữa đậu nành Vinamilk không đường hộp 1 L 26.600 đ; FAMI Green Soy không đường 6 x 180 ml 36.500 đ → 33.800 đ/L — [Co.op Online](https://cooponline.vn/search?router=productListing&query=s%E1%BB%AFa%20%C4%91%E1%BA%ADu%20n%C3%A0nh%20kh%C3%B4ng%20%C4%91%C6%B0%E1%BB%9Dng)
- Emart: Sữa đậu nành Vinamilk truyền thống không đường 1 L 25.600 đ (KM -8%, gốc 27.700 đ); Sữa đậu nành 5K Price không đường 190 ml 8.900 đ (KM -41%) — [Emart](https://emartmall.com.vn/index.php?route=product/search&search=%C4%91%E1%BA%ADu%20n%C3%A0nh%20kh%C3%B4ng%20%C4%91%C6%B0%E1%BB%9Dng)
- WinMart: không thấy loại "không đường"; có Fami nguyên chất ít đường gói 200 ml 4.200 đ (mua 5 tặng 1) → 21.000 đ/L — [WinMart](https://winmart.vn/search/%C4%91%E1%BA%ADu%20n%C3%A0nh%20kh%C3%B4ng%20%C4%91%C6%B0%E1%BB%9Dng)

#### Chuối
- Co.op Online: Chuối sứ 20.900 đ/kg; Chuối Co.op Select L1 35.900 đ/kg — [Co.op Online](https://cooponline.vn/search?router=productListing&query=chu%E1%BB%91i)
- WinMart: Chuối tây 29.000 đ/kg; Chuối Dole 46.900 đ/kg — [WinMart](https://winmart.vn/search/chuoi)
- Emart: Chuối Fesepia kid giống Philippine 28.000 đ/kg; loại A 34.900 đ/kg — [Emart](https://emartmall.com.vn/index.php?route=product/search&search=chu%E1%BB%91i)
- Kingfoodmart: Chuối già giống Nam Mỹ nhánh 1,1 kg 32.571 đ (KM -10%) → 29.600 đ/kg; Chuối cau nhánh 900 g 27.000 đ (KM -10%) → 30.000 đ/kg — [Kingfoodmart](https://kingfoodmart.com/search?keyword=chu%E1%BB%91i)

#### Bắp cải, cà chua, cà rốt, rau muống
- Bắp cải trắng: WinMart 15.900 đ/kg — [WinMart](https://winmart.vn/search/bap%20cai); Co.op Online 17.900 đ/kg — [Co.op Online](https://cooponline.vn/search?router=productListing&query=b%E1%BA%AFp%20c%E1%BA%A3i); Emart 29.900 đ/kg (KM -14%, gốc 34.900 đ) — [Emart](https://emartmall.com.vn/index.php?route=product/search&search=tr%E1%BB%A9ng); Kingfoodmart bắp cải trắng Đà Lạt VietGAP 800 g đến 1,1 kg 26.500 đ/bắp → 24.100 đến 33.100 đ/kg — [Kingfoodmart](https://kingfoodmart.com/search?keyword=b%E1%BA%AFp%20c%E1%BA%A3i)
- Cà chua: WinMart cà chua đỏ 500 g 18.900 đ → 37.800 đ/kg — [WinMart](https://winmart.vn/search/ca%20chua); Co.op Online cà chua Beef 34.500 đ/kg — [Co.op Online](https://cooponline.vn/search?router=productListing&query=c%C3%A0%20chua); Emart cà chua PT Farm vỉ 500 g 22.900 đ (KM -12%) → 45.800 đ/kg — [Emart](https://emartmall.com.vn/index.php?route=product/search&search=c%C3%A0%20chua); Kingfoodmart cà chua size nhỏ VietGAP 500 g 26.900 đ (22.500 đ khi nhận tại siêu thị) → 53.800 đ/kg — [Kingfoodmart](https://kingfoodmart.com/search?keyword=c%C3%A0%20chua)
- Cà rốt: WinMart 39.000 đ/kg — [WinMart](https://winmart.vn/search/ca%20rot); Co.op Online cà rốt Đà Lạt 37.900 đ/kg — [Co.op Online](https://cooponline.vn/search?router=productListing&query=c%C3%A0%20r%E1%BB%91t); Emart cà rốt Đà Lạt túi 700 g 32.900 đ (KM -18%) → 47.000 đ/kg — [Emart](https://emartmall.com.vn/index.php?route=product/search&search=c%C3%A0%20r%E1%BB%91t)
- Rau muống: WinMart rau muống WinEco 500 g 17.500 đ → 35.000 đ/kg — [WinMart](https://winmart.vn/search/rau%20muong); Emart rau muống nước 500 g 18.000 đ → 36.000 đ/kg — [Emart](https://emartmall.com.vn/index.php?route=product/search&search=rau%20mu%E1%BB%91ng); Kingfoodmart rau muống nước 400 g 14.500 đ → 36.300 đ/kg, rau muống gói 300 g 15.000 đ → 50.000 đ/kg — [Kingfoodmart](https://kingfoodmart.com/search?keyword=rau%20mu%E1%BB%91ng); Co.op Online tìm "rau muống" chỉ ra rau mồng tơi Co.op Select 300 g 13.500 đ — [Co.op Online](https://cooponline.vn/search?router=productListing&query=rau%20mu%E1%BB%91ng)

#### Dầu ăn (dầu đậu nành)
- WinMart: Dầu đậu nành Meizan 1 L 54.900 đ (KM -17%, gốc 65.800 đ); Meizan 5 L 268.800 đ (KM) → 53.800 đ/L; GREEN ACE 2 L 89.900 đ (KM -30%, gốc 129.000 đ) → 45.000 đ/L — [WinMart](https://winmart.vn/search/d%E1%BA%A7u%20%C4%91%E1%BA%ADu%20n%C3%A0nh)
- Co.op Online: Dầu đậu nành Simply 1 L 58.000 đ (KM -17%); Meizan 5 L 259.900 đ (KM -19%, gốc 322.000 đ) → 52.000 đ/L — [Co.op Online](https://cooponline.vn/search?router=productListing&query=d%E1%BA%A7u%20%C4%91%E1%BA%ADu%20n%C3%A0nh)
- Emart: Meizan 5 L 275.000 đ (KM -7%) → 55.000 đ/L; Meizan 1 L 56.000 đ (KM -9%) — [Emart](https://emartmall.com.vn/index.php?route=product/search&search=d%E1%BA%A7u%20%C4%91%E1%BA%ADu%20n%C3%A0nh)

### Inferences
- Gói thực phẩm rẻ nhất có thể mua đủ ở một siêu thị (theo giá ngày 17/12/2026): gạo khoảng 18.000 đến 25.000 đ/kg, trứng khoảng 2.700 đến 3.900 đ/quả, má đùi hoặc đùi gà 66.500 đến 98.000 đ/kg, đậu hũ non 32.700 đến 50.000 đ/kg, bắp cải 15.900 đến 17.900 đ/kg, chuối 20.900 đến 30.000 đ/kg, sữa tươi không đường hộp 1 L hoặc thùng khoảng 36.500 đến 37.300 đ/L. Bảng giá trong app nên có mức thấp, mức cao và cửa hàng cho mỗi món, vì cùng một món chênh nhau 1,5 đến 2 lần giữa các chuỗi (ví dụ bắp cải 15.900 đ/kg ở WinMart so với 29.900 đ/kg ở Emart).
- Giá theo đợt khuyến mãi dao động 5% đến 40% (ví dụ yến mạch Quaker 1 kg -40% ở Emart, ức gà Japfa -25% ở Kingfoodmart). Nếu app lưu giá tham khảo thì nên lưu giá gốc và đánh dấu giá KM riêng, kèm ngày đọc.
- Mua thùng hoặc lốc rẻ hơn mua lẻ (sữa chua Nutimilk không đường: 51.000 đ/kg khi mua thùng 48 hộp so với 68.500 đ/kg khi mua lốc 4; sữa tươi Vinamilk không đường thùng 37.300 đ/L so với 38.200 đ/L hộp lẻ đang KM). Điều này khớp với ý người dùng muốn tính phương án mua theo tuần.
- Cá ngừ hộp đắt hơn ức gà tươi tính theo kg (162.000 đến 291.000 đ/kg so với 78.000 đến 112.900 đ/kg), nên không nên xếp vào nhóm "đạm rẻ".

### Gaps
- AEON (aeoneshop.com): URL `/search?q=` trả trang 404, URL `/products/search?keyword=` trả trang trống; web search cũng không ra trang sản phẩm AEON có giá. Chưa có giá AEON.
- Lotte Mart (lottemart.vn): URL tìm kiếm `/vi-nsg/search?q=` trả "Không tìm thấy trang". Chưa có giá.
- GO!/Big C: chưa thử do giới hạn số lần gọi công cụ.
- Giá WinMart, Co.op Online, Emart, Kingfoodmart là giá khu vực mặc định khi chưa chọn cửa hàng; không rõ tỉnh nào. Emart chỉ có 3 cửa hàng ở TP.HCM (Phan Văn Trị, Sala, Phan Huy Ích theo menu trang).
- Một số giá Co.op Online đang "tạm hết hàng" (ức gà Ba Huân, nạc đùi heo Vissan); giá vẫn hiện nhưng không mua được tại thời điểm đọc.
- Thứ tự giá và tên trên trang tìm kiếm Kingfoodmart có thể lệch một dòng khi có chèn quảng cáo (đã thấy ở mục trứng). Các mục khác em đối chiếu bằng mẫu "giá rồi tên" nhưng chưa mở từng trang sản phẩm.
- Không có số liệu dinh dưỡng trên các trang này; phần đạm/kcal phải lấy từ bảng thành phần thực phẩm ở ghi chú khác.

## Giá món ăn sẵn ở cửa hàng tiện lợi (Circle K, FamilyMart, GS25, Ministop, 7-Eleven) và ứng dụng giao hàng

### Takeaway
Không chuỗi tiện lợi nào công bố giá trên web chính thức tại thời điểm đọc. GS25 và FamilyMart có danh mục sản phẩm nhưng không ghi giá; Circle K chỉ có trang giới thiệu nhóm hàng. Giá tìm được chỉ đến từ trang tổng hợp bên thứ ba, có ngày không rõ hoặc đã cũ. Chưa có giá trứng luộc, khoai lang, chuối, sữa chua, ức gà ăn liền tại cửa hàng tiện lợi từ nguồn đáng tin.

### Cited Findings
- GS25 Việt Nam: trang sản phẩm liệt kê 49 món "Bữa ăn hằng ngày" (cơm hộp, cơm nắm, mì) và 121 món đồ ăn, ví dụ "Cơm gà kho gừng", "Cơm nắm cá ngừ xốt mayo", nhưng không hiển thị giá — [GS25 bữa ăn hằng ngày](https://gs25.com.vn/san-pham/do-an?cat=bua-an-hang-ngay); [GS25 cơm nắm](https://gs25.com.vn/san-pham/do-an?cat=bua-an-hang-ngay&group=com-nam)
- GS25 (trang bên thứ ba thapdien.com, ngày đăng 21/05/2026 nhưng tiêu đề ghi 10/2026 và nội dung ghi cập nhật 22/10/2026, các ngày mâu thuẫn): Cơm gà nướng mật ong mini 27.000 đ; Cơm chiên kim chi trứng mini 27.000 đ; Cơm tấm chả sườn 41.000 đ; Cơm gà sốt Hàn Quốc 38.000 đ; Salad cá ngừ thanh cua 35.000 đ. Trang không có trứng luộc, khoai lang, chuối, sữa chua, ức gà — [Thapdien](https://thapdien.com/menu-gs25-gia-do-an-nuoc-uong-giam-gia-moi-nhat/)
- GS25 có đăng món "Khoai lang mật nướng" chỉ bán ở 3 cửa hàng (Empress Tower, M Plaza, Landmark Plus), bài đăng không ghi giá (theo tóm tắt kết quả tìm kiếm) — [GS25 TikTok](https://www.tiktok.com/@gs25vietnamofficial/video/7312265657008049415)
- GS25 Hà Nội (CafeF, 13/03/2025): bánh mì kem tươi 22.000 đến 29.000 đ; bánh gạo cay 32.000 đ; mì Ý sốt bò bằm 35.000 đ. Không có giá trứng, khoai lang, cơm, salad — [CafeF](https://cafef.vn/nong-nhat-tai-gs25-ha-noi-co-1-mon-cu-bay-len-la-het-veo-mac-du-gia-bi-che-dat-188250313211120557.chn)
- FamilyMart (famima.vn): có các nhóm "Cơm hộp", "Salad", "Sushi", "Sandwich", "Sữa" trên trang chủ, không hiển thị giá — [FamilyMart](https://famima.vn/)
- Circle K (circlek.com.vn): trang "Sản phẩm" chỉ mô tả nhóm hàng (thực phẩm khô, sữa, snack...), không có giá — [Circle K](https://www.circlek.com.vn/vi/san-pham-dich-vu/san-pham/)
- Circle K (The Smart Local, 12/05/2020, đã cũ 6 năm): onigiri 12.000 đ; cơm trứng chiên xúc xích 27.000 đ; cơm thịt kho 28.000 đ; bánh mì trứng 11.000 đ — [The Smart Local](https://thesmartlocal.com/vietnam/circle-k-vietnam-meals/)
- Món ăn liền bán ở siêu thị (không phải cửa hàng tiện lợi) có thể thay thế: WinMart "Trứng gà ăn liền Dabaco Devi thường 1 quả" 8.400 đ, gói 5 quả 38.400 đ (7.680 đ/quả); "Ức gà xông khói CP gói 200 g" 42.200 đ (sản phẩm chế biến) — [WinMart](https://winmart.vn/search/trung%20ga); [WinMart ức gà](https://winmart.vn/search/uc%20ga)

### Inferences
- Trứng ăn liền Dabaco Devi (7.680 đến 8.400 đ/quả) đắt gấp khoảng 2 đến 3 lần trứng sống mua hộp (2.700 đến 3.900 đ/quả), nên app chỉ nên gợi ý món ăn liền cho người không nấu được.
- Với cửa hàng tiện lợi, app không thể lấy giá tự động từ web; nếu cần, người dùng tự nhập giá (khớp với quyết định "tự nhập chỉ ở app").

### Gaps
- Ministop, 7-Eleven: chưa đọc web chính thức, không tìm được trang có giá.
- GrabMart, ShopeeFood: không thử vì cần ứng dụng và vị trí giao hàng; không đăng nhập theo yêu cầu.
- Không có nguồn nào có giá trứng luộc, khoai lang luộc/nướng, chuối, sữa chua, ức gà ăn liền tại Circle K, FamilyMart, GS25, Ministop hoặc 7-Eleven năm 2025 đến 2026.
- Giá GS25 từ thapdien.com là nguồn tổng hợp bên thứ ba, ngày không thống nhất; chỉ dùng làm mức tham khảo.
