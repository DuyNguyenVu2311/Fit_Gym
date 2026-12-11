# Kế hoạch triển khai Fit_Gym: web lên mạng và app lên iPhone

Lập ngày 09/12/2026, cập nhật cùng ngày theo lộ trình miễn phí 3 bước. Trạng thái: chờ duyệt, chưa làm. Theo yêu cầu của bạn, đây là việc làm sau các sản phẩm đồ án.

Hai mục tiêu:
1. FitGym.Web (trang nhân viên, quản lý) và FitGym.Api (cho app) chạy trên mạng bằng tên miền riêng, có HTTPS, cơ sở dữ liệu truy cập được 24/24.
2. App Flutter cài và chạy trên iPhone của bạn.

## A. Thay đổi so với bản trước (09/12/2026)

| # | Chỗ chưa hợp lý | Đã sửa |
|---|---|---|
| 1 | Bản trước giả định bạn đăng ký Azure for Students bằng email trường, nhưng trường không cấp email sinh viên | Xác minh sinh viên bằng giấy tờ qua GitHub Student Developer Pack, rồi thử Azure for Students bằng tài khoản GitHub đó |
| 2 | Tên miền mua ở Cloudflare (khoảng 10 USD/năm) | Lấy tên miền miễn phí năm đầu từ GitHub Student Pack; Cloudflare chỉ dùng làm DNS (miễn phí) |
| 3 | Chỉ có một đường triển khai, phụ thuộc Azure for Students | Thêm nhánh B (chạy trên máy bạn qua Cloudflare Tunnel) và nhánh C (MonsterASP.NET hoặc Azure thường) khi Azure từ chối |

## Lộ trình miễn phí theo 3 bước

| Bước | Việc | Kết quả nếu được | Nếu không được |
|---|---|---|---|
| 1 | Xin GitHub Student Developer Pack bằng ảnh thẻ sinh viên hoặc giấy xác nhận sinh viên | Có tên miền miễn phí 1 năm (.me qua Namecheap hoặc .tech) | Gửi lại bằng giấy xác nhận sinh viên của phòng công tác sinh viên; vẫn không được thì dùng địa chỉ miễn phí có sẵn của nhà cung cấp (`*.runasp.net`, `*.azurewebsites.net`) |
| 2 | Kích hoạt Azure for Students bằng tài khoản GitHub đã xác minh | Đi nhánh A: Azure App Service B1 và Azure SQL miễn phí (giai đoạn 2–3) | Đi bước 3 |
| 3 | Azure từ chối | Nhánh B để demo ngay: chạy trên máy bạn, mở ra mạng bằng Cloudflare Tunnel. Khi cần chạy 24/24 thật: nhánh C | Không có |

Yêu cầu giấy tờ của GitHub ([hướng dẫn](https://docs.github.com/en/education/about-github-education/github-education-for-students/apply-to-github-education-as-a-student), [xử lý lỗi](https://docs.github.com/en/education/about-github-education/github-education-for-students/troubleshooting-your-github-education-access)):
- Một trong các loại: ảnh thẻ sinh viên có thời hạn còn hiệu lực, thời khóa biểu, bảng điểm, giấy xác nhận sinh viên.
- Có ít nhất một mốc ngày cho thấy đang học. Ảnh rõ nét. Không nhận PDF.

Kích hoạt Azure qua GitHub: Azure tự kiểm lại điều kiện sau khi GitHub đã duyệt. Nhiều người trên diễn đàn Microsoft báo bị từ chối vì không có email trường. Email gắn với GitHub phải được thêm và xác minh trong tài khoản Microsoft ([hỏi đáp 1](https://learn.microsoft.com/en-us/answers/questions/5508935/i-dont-have-school-mail-id-but-i-want-to-redeem-az), [hỏi đáp 2](https://learn.microsoft.com/en-us/answers/questions/5917306/unable-to-activate-azure-for-students-through-gith), [hướng dẫn của Microsoft](https://techcommunity.microsoft.com/t5/educator-developer-blog/redeeming-azure-for-student-from-your-github-student-pack-when/ba-p/3689053)). Đây là thông tin từ diễn đàn, không phải chính sách chính thức.

## B. Phạm vi và thứ tự ưu tiên

Làm (theo thứ tự):
1. Cơ sở dữ liệu trên mạng (SQL Server, giữ nguyên schema, script và ràng buộc đã kiểm ở tuần 9).
2. Web và API trên mạng, tên miền riêng, HTTPS.
3. App trên iPhone, gọi API trên mạng.

Không làm trong kế hoạch này:
- Đưa app lên App Store công khai (cần Apple duyệt, chính sách quyền riêng tư, tài khoản trả phí). Chỉ cài cho máy của bạn.
- Chuyển sang PostgreSQL hoặc MySQL: phải viết lại migration và kiểm lại 30 CHECK, 41 khóa ngoại, 16 UNIQUE.
- Bản Android trên Google Play.
- Dùng dữ liệu hội viên thật khi chưa đáp ứng Luật Bảo vệ dữ liệu cá nhân (mục G).

## C. Hiện trạng đã kiểm tra

| Mục | Hiện trạng | Nguồn |
|---|---|---|
| Nền tảng | .NET 9, EF Core 9 SQL Server, 17 migration | `src/*/*.csproj`, `database/FitGym_schema.sql` |
| Nhận diện khuôn mặt ở API | OpenCvSharp4 với gói `OpenCvSharp4.runtime.win` (chỉ có thư viện cho Windows); mô hình 38 MB ở `src/FitGym.Api/models/`, không có trong git | `FitGym.Infrastructure.csproj`, `du -sh` |
| Chạy ở môi trường Production | Bắt buộc cấu hình `FitGymDeployment:InstallationId`, nếu thiếu thì dừng khi khởi động | `CustomerInstallation.cs:15`, `Program.cs:11` của Web và API |
| HTTPS | Web có `UseHsts` và `UseHttpsRedirection`; API có `UseHttpsRedirection` | `FitGym.Web/Program.cs:63,66`, `FitGym.Api/Program.cs:40` |
| Tự thử lại kết nối CSDL | Chưa bật `EnableRetryOnFailure`; có 19 chỗ mở giao dịch thủ công trong 10 file | `grep` trong `src` |
| Khóa thiết bị cửa | `Gate:ApiKey` tối thiểu 32 ký tự, thiếu thì `/api/gate/*` trả 503 | `GateEndpoints.cs:19-31` |
| App iOS | Thư mục `ios/` có sẵn; bundle id `com.example.fitGymMobile`; iOS tối thiểu 15.0 | `ios/Runner.xcodeproj/project.pbxproj` |
| Quyền camera trên iOS | `Info.plist` chưa có `NSCameraUsageDescription`; iOS sẽ dừng app khi mở camera (AI Squat, đăng ký khuôn mặt) | `ios/Runner/Info.plist` |
| Kết nối mạng trên iOS | `Info.plist` chỉ cho phép HTTP trong mạng nội bộ (`NSAllowsLocalNetworking`), nên API trên mạng phải dùng HTTPS | `ios/Runner/Info.plist:29-33` |
| Địa chỉ API trong app | Đặt bằng `--dart-define=FITGYM_API_URL=...` khi build | `lib/core/network/api_client.dart:30-37` |
| Plugin cần build trên iOS | `mediapipe_vision ^0.5.0` (pub.dev ghi hỗ trợ iOS, cần Flutter 3.47 trở lên), `camera`, `flutter_secure_storage`, `url_launcher` | `pubspec.yaml` |
| Máy của bạn | Windows, không có máy Mac, không có máy ảo Android | môi trường đã dùng ở tuần 9 |
| Phân quyền CSDL | Đã có `database/phan_quyen.sql` (vai trò `fitgym_ungdung`), kiểm 11/11 | `BaoCao/MinhChung_Tuan9/09_bao_mat_csdl.md` |

## Các phương án đã tìm hiểu

### Cơ sở dữ liệu

| Phương án | Ưu | Nhược | Nguồn |
|---|---|---|---|
| **Azure SQL Database, gói miễn phí** (khuyên dùng) | Cùng SQL Server, chạy `FitGym_schema.sql` gần như nguyên văn; miễn phí không thời hạn, mỗi tháng 100.000 vCore-giây, 32 GB dữ liệu; tối đa 10 CSDL miễn phí mỗi subscription | Tự tạm dừng khi rảnh. Lần kết nối đầu sau khi dừng bị lỗi 40613, thường mở lại dưới 1 phút. Hết hạn mức thì CSDL dừng tới đầu tháng sau, trừ khi chọn "tiếp tục và trả phí". Không có Transparent Data Encryption (TDE) để mã hóa dữ liệu, vì Express cũng không có. | [Azure SQL free offer](https://learn.microsoft.com/en-us/azure/azure-sql/database/free-offer), [FAQ](https://learn.microsoft.com/en-us/azure/azure-sql/database/free-offer-faq), [auto-pause](https://docs.azure.cn/en-us/azure-sql/database/serverless-tier-auto-pause-resume?view=azuresql-db) |
| SQL Server trong Docker trên máy ảo Linux | Toàn quyền cấu hình | Cần ít nhất 2 GB RAM chỉ để khởi động SQL Server; phải tự sao lưu, vá lỗi | [SQL Server on Linux setup](https://learn.microsoft.com/en-us/sql/linux/sql-server-linux-setup) |
| Host ASP.NET có MSSQL (ví dụ MonsterASP.NET) | Có gói miễn phí kèm MSSQL, chạy trên Windows | Gói miễn phí chỉ có tên miền con `*.runasp.net`, tên miền riêng cần gói trả phí. Chưa rõ giới hạn dung lượng. Chưa biết có cho chạy thư viện gốc của OpenCV không. | [MonsterASP.NET free](https://www.monsterasp.net/ASP.NET-Freehosting/) |

Ước tính (giả định, chưa đo): nếu CSDL miễn phí chạy ở mức tối thiểu 0,5 vCore thì 100.000 vCore-giây đủ khoảng 55 giờ hoạt động mỗi tháng (100.000 / 0,5 / 3.600). Như vậy "24/24" nghĩa là lúc nào cũng mở lại được khi có người dùng, không phải chạy liên tục. Phải đo mức dùng thật ở giai đoạn 2 rồi mới chốt.

### Web và API

| Phương án | Ưu | Nhược | Nguồn |
|---|---|---|---|
| **Azure App Service, Windows, gói Basic B1** (khuyên dùng) | Chạy Windows nên dùng được `OpenCvSharp4.runtime.win` mà không đổi code. Một gói chạy được cả Web và API (2 ứng dụng). Có tên miền riêng và chứng chỉ HTTPS miễn phí (App Service Managed Certificate). | Tốn tiền theo giờ. Giá B1 vùng Đông Nam Á chưa lấy được: [CHƯA CÓ SỐ LIỆU], phải tra máy tính giá Azure. Chứng chỉ miễn phí không dùng cho tên miền gốc (naked domain) nên dùng tên miền con như `app.` hoặc `www.`. | [App Service pricing](https://azure.microsoft.com/en-us/pricing/details/app-service/windows/), [custom domain](https://learn.microsoft.com/azure/app-service/app-service-web-tutorial-custom-domain) |
| Azure App Service gói Free F1 | Miễn phí | 60 phút CPU mỗi ngày, Microsoft ghi không dùng cho sản phẩm thật; không gắn được tên miền riêng có HTTPS | [App Service plans](https://azure.microsoft.com/en-us/pricing/details/app-service/plans) |
| Máy của bạn + Cloudflare Tunnel (nhánh B) | Miễn phí, không cần thẻ; giữ nguyên SQL Server Express và cách chạy `dotnet run`, không đổi code; có tên miền riêng và HTTPS do Cloudflare cấp | Máy tắt là web ngừng, nên không đạt 24/24 thật. Tên miền phải dùng DNS của Cloudflare. Quick tunnel (không tên miền) chỉ để thử, không có cam kết hoạt động. | [Cloudflare quick tunnels](https://developers.cloudflare.com/cloudflare-one/networks/connectors/cloudflare-tunnel/do-more-with-tunnels/trycloudflare/), [hướng dẫn tunnel](https://flaviocopes.com/cloudflare-tunnel/) |
| MonsterASP.NET gói miễn phí (nhánh C) | Miễn phí, không cần thẻ, có SQL Server, chạy 24/24 | Chỉ có `*.runasp.net`, tên miền riêng phải trả phí; chưa biết giới hạn dung lượng và có chạy được OpenCV không | [MonsterASP.NET free](https://www.monsterasp.net/ASP.NET-Freehosting/) |
| Linux (container, Render, Railway...) | Thường rẻ hơn | Phải đổi gói OpenCV sang bản Linux và kiểm lại nhận diện khuôn mặt; phải viết Dockerfile | không tìm thêm, loại vì cần đổi code |

Nguồn tiền: Azure for Students cho 100 USD dùng trong 12 tháng, không cần thẻ tín dụng. Điều kiện: từ 18 tuổi, là sinh viên chính quy. Trang của Microsoft ghi xác minh bằng email của trường; bạn không có email này nên thử đường qua GitHub (bước 2 ở trên). Hết tiền thì subscription bị tắt. ([Azure for Students](https://azure.microsoft.com/en-us/pricing/offers/students/))

Tài khoản Azure thường (nhánh C): cần số điện thoại và thẻ ngân hàng không trả trước để xác minh, không trừ tiền khi đăng ký. Azure SQL miễn phí dùng được trên tài khoản này. ([Azure free account](https://azure.microsoft.com/en-us/free/))

Tên miền:
- Chọn trước: GitHub Student Developer Pack có tên miền miễn phí năm đầu (.me qua Namecheap, .tech, một số đuôi của Name.com). Giá gia hạn từ năm thứ hai các nguồn ghi lệch nhau (khoảng 5 đến 20 USD/năm), phải xem lại lúc đăng ký. ([GitHub Student Pack](https://education.github.com/pack), [Name.com](https://www.name.com/es-la/support/articles/360036364834-signing-up-for-github-student-developer-pack))
- Sau khi có tên miền, chuyển nameserver sang Cloudflare (gói miễn phí) để dùng DNS và Cloudflare Tunnel.
- Dự phòng có trả phí: Cloudflare Registrar bán đúng giá gốc; một trang so sánh năm 2026 ghi .com giá 10,46 USD/năm (chưa kiểm với trang giá của Cloudflare). ([Cloudflare Registrar](https://www.cloudflare.com/products/registrar/), [so sánh giá](https://allaboutcookies.org/cheap-domain-registration))

### App trên iPhone (máy bạn chỉ có Windows)

| Phương án | Chi phí | Cách làm | Giới hạn | Nguồn |
|---|---|---|---|---|
| **P1. Build trên Codemagic, cài bằng Sideloadly với Apple ID miễn phí** (khuyên dùng để thử trước) | 0 đồng | Codemagic có 500 phút build miễn phí mỗi tháng trên máy macOS. Build bản chưa ký (`flutter build ios --no-codesign`), tải tệp `.ipa` về. Sideloadly trên Windows (cần iTunes bản tải từ Apple, không dùng bản Microsoft Store) ký bằng Apple ID của bạn rồi cài qua cáp. | App hết hạn sau 7 ngày, phải cài lại. Tối đa 3 app tự cài. iOS 16 trở lên phải bật Developer Mode. | [Codemagic pricing](https://docs.codemagic.io/billing/pricing/), [Sideloadly](https://sideloadly.io), [Sideloadly FAQ](https://sideloadly.io/faq) |
| P2. Apple Developer Program và TestFlight | 99 USD/năm | Codemagic tự tạo chứng chỉ và hồ sơ ký bằng App Store Connect API key, không cần máy Mac, rồi đẩy lên TestFlight. Cài bằng ứng dụng TestFlight trên iPhone. | Phải tạo app trong App Store Connect trước. Bundle id phải là của bạn. | [Apple Developer Program](https://developer.apple.com/programs/), [Codemagic iOS signing](https://docs.codemagic.io/flutter-code-signing/ios-code-signing/), [Codemagic publish](https://docs.codemagic.io/yaml-publishing/app-store-connect/) |
| P3. Bản web mở bằng Safari, thêm ra màn hình chính | 0 đồng | Dùng bản Flutter web đã build ở tuần 9, đặt cùng tên miền | `mediapipe_vision` trên pub.dev không liệt kê nền web, nên AI Squat và đăng ký khuôn mặt sẽ không chạy | [mediapipe_vision](https://pub.dev/packages/mediapipe_vision) |

## D. Các giai đoạn

Ngày ghi tương đối (N1 là ngày bắt đầu) vì bạn chưa chốt ngày làm.

### Giai đoạn 0. Chuẩn bị

| Bước | Việc | Người làm | Ngày | Sản phẩm | Skill |
|---|---|---|---|---|---|
| 0.1 | Tạo nhánh `deploy` từ `week9-qa` (hoặc từ `main` sau khi gộp) | Tôi | N1 | nhánh git | Không cần |
| 0.2 | Sao lưu `FitGymDev` bằng `database/sao_luu_phuc_hoi.sql` | Tôi | N1 | tệp `.bak` ngoài repo | Không cần |
| 0.3 | Xin GitHub Student Developer Pack: chụp thẻ sinh viên (hoặc giấy xác nhận sinh viên) rõ ngày, gửi dạng ảnh | Bạn | N1 | GitHub báo đã duyệt (có thể mất vài ngày: [CHƯA CÓ SỐ LIỆU]) | Không cần |
| 0.4 | Thêm và xác minh email của GitHub trong tài khoản Microsoft; thử kích hoạt Azure for Students. Ghi lại kết quả để chọn nhánh A, B hoặc C | Bạn | sau khi 0.3 được duyệt | subscription Azure hoặc thông báo từ chối | Không cần |
| 0.5 | Nhận tên miền miễn phí từ GitHub Pack; tạo tài khoản Cloudflare miễn phí và chuyển nameserver sang Cloudflare | Bạn (tôi hướng dẫn) | sau 0.3 | tên miền dùng DNS Cloudflare | Không cần |
| 0.6 | Tạo Apple ID dùng để ký app (nếu chưa có) | Bạn | N1 | Apple ID | Không cần |

Giai đoạn 1 không phụ thuộc kết quả xét duyệt nên tôi làm song song trong lúc chờ GitHub và Azure.

### Giai đoạn 1. Sửa code để chạy được trên mạng (test viết trước)

| Bước | Việc | Người làm | Ngày | Sản phẩm | Skill |
|---|---|---|---|---|---|
| 1.1 | Bật `EnableRetryOnFailure` cho SQL Server và bọc 19 chỗ mở giao dịch trong `CreateExecutionStrategy().ExecuteAsync`, vì khi đã bật tự thử lại, EF Core không cho mở giao dịch thủ công bên ngoài. Có test giả lập lỗi tạm thời. | Tôi | N2–N3 | các service trong `src/FitGym.Infrastructure`, test trong `tests/` | `superpowers:test-driven-development` |
| 1.2 | Thêm `appsettings.Production.json` không chứa bí mật; tài liệu hóa các biến cần đặt: `ConnectionStrings__FitGym`, `FitGymDeployment__InstallationId`, `Gate__ApiKey`, `FITGYM_BOOTSTRAP_ADMIN_*`, `ASPNETCORE_ENVIRONMENT=Production` | Tôi | N3 | file cấu hình, mục mới trong README | Không cần |
| 1.3 | Kiểm Data Protection key được lưu bền trên App Service; nếu không, cookie đăng nhập và token của app mất mỗi lần khởi động lại | Tôi | N3 | ghi chú kiểm tra | `ecc:security-review` |
| 1.4 | iOS: thêm `NSCameraUsageDescription` vào `Info.plist`; đổi bundle id khỏi `com.example`; build app với `FITGYM_API_URL=https://api.<tên miền>` | Tôi | N3 | `ios/Runner/Info.plist`, `project.pbxproj` | `ecc:flutter-build` |

### Giai đoạn 2. Cơ sở dữ liệu trên Azure (nhánh A)

| Bước | Việc | Người làm | Ngày | Sản phẩm | Skill |
|---|---|---|---|---|---|
| 2.1 | Tạo Azure SQL Database gói miễn phí, vùng Southeast Asia, chọn "tự tạm dừng khi hết hạn mức" để không phát sinh tiền | Bạn (tôi hướng dẫn từng bước) | N4 | CSDL `fitgym` | Không cần |
| 2.2 | Chạy `FitGym_schema.sql`, `FitGym_danh_muc.sql`, `FitGym_views.sql`, `phan_quyen.sql`; tạo user riêng cho ứng dụng thuộc `fitgym_ungdung` (không dùng tài khoản quản trị) | Tôi | N4 | CSDL có 17 migration | Không cần |
| 2.3 | Chạy `kiem_thu_rang_buoc.sql` và `kiem_thu_phan_quyen.sql` trên Azure, so với kết quả máy cục bộ (172/173 và 11/11) | Tôi | N4 | `BaoCao/TrienKhai/kiem_thu_azure.txt` | `superpowers:verification-before-completion` |
| 2.4 | Cấu hình tường lửa Azure SQL: chỉ cho dịch vụ Azure và IP máy bạn | Bạn | N4 | quy tắc tường lửa | Không cần |

Script nào dùng tính năng Azure SQL không hỗ trợ (ví dụ `BACKUP DATABASE` trong `sao_luu_phuc_hoi.sql`) thì thay bằng cách sao lưu có sẵn của Azure (point-in-time restore 7 ngày ở gói miễn phí).

### Giai đoạn 3. Web và API trên App Service (nhánh A)

| Bước | Việc | Người làm | Ngày | Sản phẩm | Skill |
|---|---|---|---|---|---|
| 3.1 | Tạo App Service plan Windows B1 với 2 ứng dụng: Web và API | Bạn (tôi hướng dẫn) | N5 | 2 ứng dụng `*.azurewebsites.net` | Không cần |
| 3.2 | Đặt các biến môi trường ở bước 1.2 trong Configuration của App Service (không ghi vào repo) | Bạn | N5 | cấu hình | Không cần |
| 3.3 | Publish Web và API (`dotnet publish`), kèm thư mục mô hình khuôn mặt 38 MB cho API | Tôi | N5 | 2 ứng dụng chạy | `run` |
| 3.4 | Gắn tên miền: `app.<tên miền>` cho Web, `api.<tên miền>` cho API (CNAME và TXT `asuid` ở Cloudflare), bật chứng chỉ miễn phí | Bạn và tôi | N6 | HTTPS hoạt động | Không cần |
| 3.5 | Kiểm thử đầu-cuối trên tên miền thật: đăng nhập quản lý, tạo nhân viên (bị buộc đổi mật khẩu), đăng ký hội viên, check-in, báo cáo. Đo thời gian lần đầu khi CSDL vừa mở lại. | Tôi | N6 | ảnh `BaoCao/TrienKhai/anh/` | `playwright-cli`, `ecc:browser-qa` |
| 3.6 | Rà bảo mật bản trên mạng: HTTPS, header, cookie, `/api/health` không lộ thông tin, khóa cửa | Tôi | N6 | `BaoCao/TrienKhai/bao_mat.md` | `ecc:security-review` |

### Giai đoạn 2B. Chạy trên máy bạn qua Cloudflare Tunnel (nhánh B, khi Azure từ chối)

| Bước | Việc | Người làm | Ngày | Sản phẩm | Skill |
|---|---|---|---|---|---|
| 2B.1 | Chạy Web và API ở chế độ Production trên máy, CSDL `FitGymDev` (dữ liệu mẫu), kết nối bằng user thuộc `fitgym_ungdung` thay cho tài khoản `sysadmin` | Tôi | N4 | Web, API chạy cục bộ | `run` |
| 2B.2 | Cài `cloudflared`, tạo tunnel có tên, trỏ `app.<tên miền>` tới Web và `api.<tên miền>` tới API | Bạn và tôi | N4 | 2 địa chỉ HTTPS | Không cần |
| 2B.3 | Cho Web, API và tunnel tự chạy khi bật máy (dịch vụ Windows), tắt chế độ ngủ khi cần demo | Tôi | N5 | ghi chú cấu hình trong README | Không cần |
| 2B.4 | Kiểm thử đầu-cuối và rà bảo mật như bước 3.5, 3.6 | Tôi | N5 | ảnh và `BaoCao/TrienKhai/bao_mat.md` | `playwright-cli`, `ecc:security-review` |

### Giai đoạn 2C. Chạy 24/24 không cần Azure for Students (nhánh C, khi cần)

| Bước | Việc | Người làm | Ngày | Sản phẩm | Skill |
|---|---|---|---|---|---|
| 2C.1 | Thử MonsterASP.NET gói miễn phí: tạo site và CSDL, nạp `FitGym_schema.sql`, publish Web; kiểm xem API có nạp được thư viện OpenCV không | Bạn tạo tài khoản, tôi làm phần còn lại | sau khi chọn | `*.runasp.net` chạy, ghi kết quả OpenCV | `run` |
| 2C.2 | Nếu OpenCV không chạy trên MonsterASP: tắt check-in khuôn mặt ở bản trên mạng (các chức năng khác giữ nguyên), hoặc dùng tài khoản Azure thường nếu bạn có thẻ ngân hàng | Bạn quyết | sau 2C.1 | quyết định ghi vào kế hoạch | Không cần |

### Giai đoạn 4. App trên iPhone (P1, miễn phí)

| Bước | Việc | Người làm | Ngày | Sản phẩm | Skill |
|---|---|---|---|---|---|
| 4.1 | Đẩy repo lên GitHub (riêng tư), kết nối Codemagic tài khoản cá nhân | Bạn | N7 | Codemagic thấy repo | Không cần |
| 4.2 | Viết `codemagic.yaml`: Flutter 3.47 trở lên, build iOS không ký, xuất `.ipa` | Tôi | N7 | `codemagic.yaml` | `ecc:flutter-build` |
| 4.3 | Cài iTunes (bản của Apple) và Sideloadly; bật Developer Mode trên iPhone; cài `.ipa` | Bạn | N7 | app trên iPhone | Không cần |
| 4.4 | Thử trên iPhone: đăng nhập, mã QR, nhật ký tập, AI Squat (camera thật), đăng ký khuôn mặt | Bạn | N8 | ghi chú kết quả, ảnh chụp màn hình | Không cần |
| 4.5 | Sửa lỗi riêng của iOS nếu có (ví dụ `mediapipe_vision` không build được thì tạm tắt AI Squat trên iOS) | Tôi | N8–N9 | commit sửa lỗi | `superpowers:systematic-debugging` |

Nếu sau đó bạn muốn app không hết hạn 7 ngày: chuyển sang P2 (99 USD/năm, TestFlight), thêm bước ký tự động bằng App Store Connect API key trong `codemagic.yaml`.

Skill không dùng: `ecc:database-migrations`, `ecc:postgres-patterns` và các công cụ Supabase viết cho PostgreSQL, trong khi dự án dùng SQL Server. `ecc:docker-patterns` không dùng vì phương án chọn không chạy container.

## E. Điểm chưa đạt đã biết

| Vai trò | Điểm chưa đạt | Đề xuất |
|---|---|---|
| Hội viên | App cài theo P1 ngừng mở sau 7 ngày | Ghi là hạn chế; muốn dùng lâu dài thì bạn quyết chuyển sang P2 |
| Hội viên, nhân viên | Lần đầu vào sau khi CSDL tạm dừng có thể chờ tới khoảng 1 phút | Sửa ngay bằng bước 1.1 (tự thử lại); ghi thời gian đo được vào báo cáo |
| Hội viên | Dữ liệu khuôn mặt nằm trên máy chủ ngoài Việt Nam (vùng Southeast Asia đặt ở Singapore) | Bạn quyết: chỉ dùng dữ liệu mẫu và khuôn mặt của chính bạn; không mời hội viên thật đăng ký khuôn mặt khi chưa đủ điều kiện ở mục G |
| Quản lý | Hết 100 USD hoặc hết hạn mức CSDL thì hệ thống dừng | Bạn quyết: đặt cảnh báo ngân sách Azure; chấp nhận dừng hoặc trả phí |

## F. Lịch theo ngày

| Ngày | Bạn | Tôi |
|---|---|---|
| N1 | Gửi giấy tờ cho GitHub Student Pack, tạo Apple ID | Tạo nhánh, sao lưu |
| N2 | Không | Bước 1.1 (tự thử lại, test) |
| N3 | Không | Bước 1.1 xong, 1.2–1.4 |
| N4 | Nhánh A: tạo CSDL Azure, mở tường lửa. Nhánh B: cài `cloudflared` | Nhánh A: nạp schema, kiểm thử trên Azure. Nhánh B: chạy Web, API Production trên máy |
| N5 | Nhánh A: tạo App Service, đặt biến môi trường | Nhánh A: publish Web và API. Nhánh B: tunnel tự chạy, kiểm thử |
| N6 | Thêm bản ghi DNS | Gắn HTTPS, kiểm thử đầu-cuối, rà bảo mật |
| N7 | GitHub, Codemagic, Sideloadly, cài app | `codemagic.yaml`, build `.ipa` |
| N8 | Thử app trên iPhone | Sửa lỗi iOS |
| N9 | Xem lại | Sửa lỗi còn lại, cập nhật README và `context.md` |

## G. Rủi ro

| Rủi ro | Mức | Cách xử lý |
|---|---|---|
| Azure for Students từ chối vì không có email trường | Cao | Đã có nhánh B (demo ngay, miễn phí) và nhánh C (MonsterASP.NET hoặc Azure thường); giai đoạn 1 không phụ thuộc nên không bị chặn |
| GitHub từ chối giấy tờ (có người trên diễn đàn GitHub báo bị từ chối không rõ lý do) | Trung bình | Gửi lại bằng giấy xác nhận sinh viên có dấu trường và ngày; vẫn không được thì dùng địa chỉ miễn phí của nhà cung cấp, chưa có tên miền riêng |
| Nhánh B: máy tắt hoặc ngủ thì web ngừng; máy cá nhân chứa CSDL mở ra mạng | Trung bình | Chỉ dùng để demo; chỉ mở 2 địa chỉ Web và API qua tunnel, không mở cổng SQL Server; dùng user `fitgym_ungdung` |
| Luật Bảo vệ dữ liệu cá nhân số 91/2025/QH15 và Nghị định 356/2025/NĐ-CP có hiệu lực từ 01/01/2026, xếp dữ liệu sinh trắc học vào nhóm nhạy cảm. Một bài phân tích nêu nghĩa vụ báo Bộ Công an trong 72 giờ khi lộ dữ liệu (chưa đối chiếu toàn văn). | Cao | Bản trên mạng chỉ chứa dữ liệu mẫu và khuôn mặt của bạn; trước khi dùng thật phải đọc toàn văn luật ([Luật 91/2025](https://thuvienphapluat.vn/van-ban/Cong-nghe-thong-tin/Luat-Bao-ve-du-lieu-ca-nhan-2025-91-2025-QH15-625628.aspx), [Nghị định 356/2025](https://www.ey.com/vi_vn/technical/tax/tax-and-law-updates/nghi-dinh-so-356-2025-nd-cp-quy-dinh-chi-tiet-mot-so-dieu-va-bien-phap-thi-hanh-luat-bao-ve-du-lieu-ca-nhan), [phân tích](https://thesaigontimes.vn/dung-dua-voi-du-lieu-sinh-trac-hoc-nguoi-dung/)) |
| `mediapipe_vision` chưa từng được build cho iOS trong dự án; gói ghi cần Flutter 3.47 trở lên | Trung bình | Build thử trên Codemagic sớm (bước 4.2); nếu lỗi thì tắt AI Squat riêng trên iOS, các chức năng khác vẫn dùng được |
| Bật tự thử lại kết nối làm đổi hành vi 19 chỗ có giao dịch (khóa kho, thanh toán, check-in) | Trung bình | Bước 1.1 làm theo kiểu viết test trước; chạy lại 10 project test .NET và test tranh chấp bán hàng |
| Chứng chỉ miễn phí của App Service báo lỗi khi kiểm tên miền (có báo cáo trên diễn đàn Microsoft) | Thấp | Chỉ để đúng một bản ghi CNAME cho mỗi tên miền con; nếu vẫn lỗi thì dùng chứng chỉ của Cloudflare |
| Hạn mức 500 phút Codemagic không đủ nếu build lỗi nhiều lần | Thấp | Thời gian một lần build iOS: [CHƯA CÓ SỐ LIỆU], đo ở bước 4.2; chỉ build khi đã chạy `flutter analyze` và `flutter test` trên máy |

## H. Câu hỏi

1. Trường không cấp email sinh viên. Bạn có thẻ sinh viên còn hạn (có in ngày) hoặc xin được giấy xác nhận sinh viên không? Khuyên dùng: chụp thẻ sinh viên gửi GitHub trước, cần thì xin thêm giấy xác nhận.
2. Bạn muốn bản miễn phí phải cài lại mỗi 7 ngày (P1), hay trả 99 USD/năm để dùng TestFlight (P2)? Khuyên dùng: P1 trước để thử, khi app chạy ổn mới quyết P2.
3. Bản trên mạng có bật check-in bằng khuôn mặt không? Khuyên dùng: có, nhưng chỉ đăng ký khuôn mặt của bạn và dùng dữ liệu mẫu cho hội viên.

ĐANG CHỜ XÁC NHẬN: bạn duyệt kế hoạch này chứ?
