# 07. Giao dịch và tranh chấp đồng thời (bước 1.7)

Ngày chạy: 09/12/2026. CSDL thử `FitGymScriptCheck` (tạo từ `database/FitGym_schema.sql`), không chạy trên `FitGymDev`.

## 1. Các chỗ mã nguồn dùng giao dịch SERIALIZABLE hoặc khóa

| # | File:dòng | Phương thức | Cách chống tranh chấp |
|---|---|---|---|
| 1 | `CheckInService.cs:124` | `RecordGateFailureAsync` | SERIALIZABLE + `LICH_SU_CHECKIN WITH (UPDLOCK, HOLDLOCK)` theo `MaSuKien` |
| 2 | `CheckInService.cs:230` | `RecordGateEntryAsync` | như trên |
| 3 | `CheckInService.cs:264` | `RecordQrAsync` | như trên |
| 4 | `FreezeService.cs:21` | `RequestAsync` | SERIALIZABLE |
| 5 | `FreezeService.cs:55` | `ApproveCoreAsync` | SERIALIZABLE |
| 6 | `OrganizationService.cs:42` | `SetupAsync` | SERIALIZABLE |
| 7 | `RegistrationService.cs:99` | `CreateAsync` | `THANH_TOAN WITH (UPDLOCK, HOLDLOCK)` theo `MaYeuCau` (chống gửi trùng) |
| 8 | `RegistrationService.cs:169` | `RenewAsync` | SERIALIZABLE + khóa `THANH_TOAN` theo `MaYeuCau` |
| 9 | `RegistrationService.cs:240` | `RenewOnlineAsync` | như trên |
| 10 | `RegistrationService.cs:309` | `CancelPendingAsync` | SERIALIZABLE |
| 11 | `RegistrationService.cs:349` | `PurgeStaleDraftsAsync` | SERIALIZABLE |
| 12 | `RegistrationService.cs:416` | `SellDayPassAsync` | SERIALIZABLE + khóa `THANH_TOAN` theo `MaYeuCau` |
| 13 | `WarehouseService.cs:322` | `BeginStockWriteAsync`, gọi từ `RecordStockMoveAsync`, `CreateSaleAsync`, `ConfirmSalePaymentAsync`, `CancelSaleAsync` | SERIALIZABLE + `sp_getapplock 'FitGym.Stock'` (Exclusive, chủ khóa là transaction) |
| 14 | `src/FitGym.Web/Features/Members/MemberAccountService.cs:25` | `CreateAsync` | SERIALIZABLE + `HOI_VIEN WITH (UPDLOCK, HOLDLOCK)` |

Đường dẫn 1–13 nằm trong `src/FitGym.Infrastructure/Features/`.

## 2. Minh họa bằng SQL: hai phiên cùng bán món hàng cuối cùng

Script: `database/tranh_chap_ban_hang.sql`. Mỗi phiên đọc tồn kho từ `vw_TonKho`, chờ 2 giây (mô phỏng lúc thu ngân bấm thanh toán), rồi lập phiếu `Ban` nếu tồn kho ≥ 1. Hai phiên chạy song song bằng hai tiến trình `sqlcmd`. Tồn kho ban đầu là 1.

| Chế độ | Phiên 1 | Phiên 2 | Số phiếu bán | Tồn kho sau cùng |
|---|---|---|---|---|
| Không khóa (READ COMMITTED) | thấy tồn 1, bán được | thấy tồn 1, bán được | 2 | -1 |
| Có khóa (SERIALIZABLE + `sp_getapplock`) | thấy tồn 0, từ chối | thấy tồn 1, bán được | 1 | 0 |

Khi không khóa, cả hai phiên đều đọc được tồn kho 1 trước khi phiên kia ghi, nên bán vượt tồn kho. Khi có khóa, phiên đến sau phải chờ phiên đầu commit, sau đó đọc được tồn kho 0 và từ chối bán.

Lệnh chạy (trong Git Bash):

```
run(){ sqlcmd -S '.\SQLEXPRESS' -E -C -d FitGymScriptCheck -f 65001 -W -i database/tranh_chap_ban_hang.sql -v "$@"; }
run CheDo=ChuanBi CoKhoa=0 Phien=0
run CheDo=Ban CoKhoa=1 Phien=1 & run CheDo=Ban CoKhoa=1 Phien=2 & wait
run CheDo=KetQua CoKhoa=0 Phien=0
```

## 3. Test C# hiện có

`tests/FitGym.WarehouseFunctionalTests/Program.cs:71-79` gọi `CreateSaleAsync` hai lần cùng lúc (`Task.WhenAll`, hai `DbContext`) để bán 2 đơn vị trong khi kho còn 2. Test yêu cầu đúng một lần thành công và tồn kho về 0.

Kết quả chạy với `FITGYM_TEST_CONNECTION` trỏ tới `FitGymScriptCheck`:

```
warehouse and counter sales scenarios: PASS
```

## 4. Giới hạn

- Chỉ phần kho có test đồng thời (mục 3). Các chỗ 1–12 và 14 chưa có test chạy hai phiên song song: `[CHƯA CÓ SỐ LIỆU]`.
- `sp_getapplock 'FitGym.Stock'` khóa toàn bộ kho, không khóa theo từng mặt hàng. Hai quầy bán hai món khác nhau vẫn phải chờ nhau. Với một cơ sở và dữ liệu mẫu, em chưa đo được độ trễ này.
