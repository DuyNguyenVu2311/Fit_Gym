# Hợp đồng API swarm 19 (W2 viết, W3 dùng)

Cập nhật: 20/12/2026. Mọi đường dẫn dưới đây giữ tương thích ngược với các endpoint hiện có trong `src/FitGym.Api/Features/Member/`. Mọi ngày tính theo múi giờ Việt Nam (UTC+7).

---

## 1. Tài khoản, đăng nhập, buộc đổi mật khẩu và quên mật khẩu (B3)

### 1.1. Đăng nhập: `POST /api/auth/login` (không cần token)
- Request:
  ```json
  {
    "userNameOrEmail": "0909000369",
    "password": "1"
  }
  ```
- Response `200 OK`: chuẩn ASP.NET Core Bearer Token (`tokenType`, `accessToken`, `expiresIn`, `refreshToken`).
- Tài khoản nhân viên/quản lý hoặc chưa gắn `HOI_VIEN`: `403 Forbidden`.
- Tài khoản bị khóa tạm (5 lần sai): `423 Locked`.

### 1.2. Mã lỗi 403 khi bắt buộc đổi mật khẩu (`PhaiDoiMatKhau = 1`)
- Khi tài khoản hội viên có `PhaiDoiMatKhau = 1`, mọi endpoint yêu cầu đăng nhập (trừ `POST /api/auth/change-password` và `POST /api/auth/logout`) trả về **HTTP 403 Forbidden** với JSON cố định:
  ```json
  {
    "code": "PASSWORD_CHANGE_REQUIRED",
    "message": "Bạn cần đổi mật khẩu lần đầu trước khi tiếp tục sử dụng ứng dụng."
  }
  ```
- App Flutter (`api_client.dart`): khi nhận `403` có `code == "PASSWORD_CHANGE_REQUIRED"`, chuyển ngay sang màn `first_password_page.dart`.

### 1.3. Đổi mật khẩu: `POST /api/auth/change-password` (có token, cho phép khi `PhaiDoiMatKhau = 1`)
- Request:
  ```json
  {
    "currentPassword": "1",
    "newPassword": "MatKhauMoi@2026",
    "confirmPassword": "MatKhauMoi@2026"
  }
  ```
- Quy tắc: mật khẩu mới tối thiểu 8 ký tự, gồm chữ hoa, chữ thường, chữ số, ký tự đặc biệt (chính sách Identity hiện có) và khác `"1"`.
- Response `204 No Content`. Thành công sẽ đặt `PhaiDoiMatKhau = 0` và đổi `SecurityStamp`; app gọi lại `POST /api/auth/login` với mật khẩu mới (hoặc dùng token mới nếu đăng nhập lại).

### 1.4. Đăng xuất: `POST /api/auth/logout` (có token, cho phép khi `PhaiDoiMatKhau = 1`)
- Đổi `SecurityStamp` để vô hiệu hóa access token và refresh token hiện tại.
- Response `204 No Content`.

### 1.5. Quên mật khẩu: `POST /api/auth/forgot-password` (không cần token)
- Request:
  ```json
  {
    "phoneNumber": "0909000369",
    "note": "Quên mật khẩu ứng dụng"
  }
  ```
  (`note` tùy chọn, tối đa 300 ký tự).
- Kiểm tra định dạng: `phoneNumber` phải khớp `^0[0-9]{9}$` (10 chữ số, bắt đầu bằng `0`); sai định dạng trả `400 Bad Request`.
- Response `200 OK` (luôn trả cùng một thông báo dù số điện thoại có tồn tại trong hệ thống hay không, để không lộ danh sách hội viên):
  ```json
  {
    "message": "Nếu số điện thoại đã đăng ký tài khoản hội viên, yêu cầu đặt lại mật khẩu đã được gửi tới nhân viên phòng tập."
  }
  ```
- Giới hạn phía máy chủ (lưu bảng `YEU_CAU_DAT_LAI_MAT_KHAU`):
  - Tối đa 1 yêu cầu đang ở trạng thái `ChoXuLy` cho mỗi số điện thoại (ràng buộc UNIQUE có lọc trong SQL).
  - Tối đa 3 yêu cầu mỗi số điện thoại trong 1 ngày (theo giờ UTC+7).

---

## 2. Check-in mỗi ngày và nút "Để sau" (B2)

### 2.1. Trạng thái check-in hôm nay: `GET /api/member/daily-checkin/today`
- Response `200 OK`:
  ```json
  {
    "date": "2026-12-20",
    "checkedIn": true,
    "deferredToday": false,
    "shouldPrompt": false,
    "checkIn": {
      "date": "2026-12-20",
      "sleepHours": 7.5,
      "energy": 4,
      "soreness": 2,
      "health": "Khoe",
      "mood": 4,
      "weightKg": 68.5,
      "muscleSoreness": [
        { "group": "Đùi trước", "level": 3 }
      ]
    },
    "advice": {
      "reduceLoad": false,
      "shouldRest": false,
      "message": "Hồi phục ổn, tập theo kế hoạch.",
      "affectedGroups": []
    }
  }
  ```
- Khi hôm nay chưa check-in: `checkedIn = false`, `checkIn = null`, `advice = null`.
- `shouldPrompt = !checkedIn && !deferredToday`. App tự bật bottom sheet check-in khi `shouldPrompt == true`.

### 2.2. Ghi hoặc sửa check-in hôm nay: `POST /api/member/recovery-checkins`
- Request (các trường mới `health`, `mood`, `weightKg`, `muscleSoreness` là tùy chọn để tương thích ngược):
  ```json
  {
    "sleepHours": 6.5,
    "energy": 3,
    "soreness": 2,
    "health": "Khoe",
    "mood": 4,
    "weightKg": 68.5,
    "muscleSoreness": [
      { "group": "Đùi trước", "level": 4 },
      { "group": "Lưng", "level": 2 }
    ]
  }
  ```
- Giá trị hợp lệ:
  - `sleepHours`: `0` đến `16` (số thập phân 1 chữ số).
  - `energy`: `1` đến `5`.
  - `soreness`: `1` đến `5` (nếu có `muscleSoreness` thì mức đau tổng có thể truyền kèm; server lưu đúng trường `DauCo` 1–5).
  - `health`: `"Khoe"` | `"Met"` | `"Om"` (mặc định `"Khoe"`).
  - `mood`: `1` đến `5` (mặc định `3`).
  - `weightKg`: tùy chọn, `20` đến `300`. Nếu có giá trị, cập nhật hoặc thêm 1 dòng ngày hôm nay trong `CHI_SO_CO_THE` (không tạo dòng trùng ngày).
  - `muscleSoreness`: mảng tùy chọn; `group` thuộc đúng 10 nhóm cơ (`Ngực`, `Lưng`, `Vai`, `Tay trước`, `Tay sau`, `Bụng`, `Mông`, `Đùi trước`, `Đùi sau`, `Bắp chân`), không lặp nhóm cơ, `level` từ `1` đến `5`.
- Gọi lại trong cùng ngày: cập nhật dòng `CHECKIN_NGHI_NGOI` hôm nay và thay danh sách `CHECKIN_DAU_CO`, không tạo dòng mới.
- Response `200 OK`:
  ```json
  {
    "reduceLoad": true,
    "shouldRest": false,
    "message": "Nên giảm tải cho nhóm Đùi trước: bớt hiệp hoặc giảm mức tạ.",
    "affectedGroups": ["Đùi trước"]
  }
  ```

### 2.3. Hoãn check-in hôm nay ("Để sau"): `POST /api/member/daily-checkin/defer`
- Lưu `CAI_DAT_HOI_VIEN.NgayHoanCheckIn = hôm nay` trong SQL Server (không lưu trong bộ nhớ app).
- Response `204 No Content`.

---

## 3. Tiến bộ, đúng kế hoạch và hồi phục nhóm cơ (B3)

### 3.1. Tổng hợp Tiến bộ: `GET /api/member/progress/insights`
Giữ nguyên các trường cũ (`muscleSets`, `aiFaults`, `weight`, `recovery`) và bổ sung 4 khối mới (`comparison`, `adherence`, `advice`, `muscleRecovery`, `dailyCheckIn`):
```json
{
  "muscleSets": [
    { "group": "Ngực", "thisWeek": 9, "lastWeek": 6 }
  ],
  "aiFaults": [
    { "weekStart": "2026-12-14T00:00:00", "code": "SQ-DEPTH", "name": "Chưa đủ độ sâu", "reps": 2 }
  ],
  "weight": [
    { "date": "2026-12-14T00:00:00", "kg": 68.0, "trendKg": 68.12 }
  ],
  "recovery": {
    "date": "2026-12-20T00:00:00",
    "sleepHours": 7.5,
    "energy": 4,
    "soreness": 2,
    "health": "Khoe",
    "mood": 4,
    "weightKg": 68.5,
    "muscleSoreness": []
  },
  "dailyCheckIn": {
    "checkedIn": true,
    "deferredToday": false,
    "shouldPrompt": false
  },
  "comparison": {
    "currentFrom": "2026-12-14",
    "currentTo": "2026-12-20",
    "previousFrom": "2026-12-07",
    "previousTo": "2026-12-13",
    "sessions": {
      "current": 4,
      "previous": 3,
      "delta": 1,
      "percentChange": 33.3,
      "hasEnoughData": true,
      "label": "+33.3%"
    },
    "volumeKg": {
      "current": 8400,
      "previous": 7000,
      "delta": 1400,
      "percentChange": 20.0,
      "hasEnoughData": true,
      "label": "+20.0%"
    },
    "weightKg": {
      "current": 68.5,
      "previous": null,
      "delta": null,
      "percentChange": null,
      "hasEnoughData": false,
      "label": "Chưa đủ dữ liệu"
    }
  },
  "adherence": {
    "hasActivePlan": true,
    "planName": "Kế hoạch Tăng cơ · Upper/Lower 4 buổi",
    "overallPercent": 75.0,
    "completedSessions": 6,
    "plannedSessions": 8,
    "canLapKeHoachMoi": false,
    "weeks": [
      {
        "weekStart": "2026-12-07",
        "planned": 4,
        "completed": 3,
        "percent": 75.0,
        "skippedDueToFreeze": false
      },
      {
        "weekStart": "2026-12-14",
        "planned": 4,
        "completed": 3,
        "percent": 75.0,
        "skippedDueToFreeze": false
      }
    ]
  },
  "advice": {
    "reduceLoad": false,
    "shouldRest": false,
    "message": "Hồi phục ổn, tập theo kế hoạch.",
    "affectedGroups": []
  },
  "muscleRecovery": [
    {
      "group": "Đùi trước",
      "sets": 6,
      "lastTrainedUtc": "2026-12-19T11:30:00Z",
      "state": "VuaTap",
      "secondaryOnly": false,
      "sorenessLevel": 4,
      "shouldRest": true
    }
  ]
}
```
- Quy tắc `comparison`: so 7 ngày gần nhất (`today - 6` đến `today`) với 7 ngày trước đó (`today - 13` đến `today - 7`). Khi một trong hai bên thiếu dữ liệu (hoặc bên trước bằng 0 đối với tỷ lệ %), `hasEnoughData = false`, `percentChange = null`, `label = "Chưa đủ dữ liệu"` (không hiện `0 %`).
- Quy tắc `adherence`: chỉ tính khi có kế hoạch `DangApDung`; tuần từ thứ Hai đến Chủ nhật và chỉ xét các tuần ĐÃ KẾT THÚC (`weekEnd < today`); tuần có ngày thuộc bảo lưu `DaDuyet` thì `skippedDueToFreeze = true` và bỏ khỏi phép tính. `canLapKeHoachMoi = true` khi 2 tuần đã kết thúc liên tiếp (không tính tuần bị bỏ do bảo lưu) đều có `completed < 50% * planned`.
- Quy tắc `advice` (ngưỡng là quy ước dự án trong `ProgressRules` và `THAM_SO_HE_THONG`):
  - `health == "Om"` → `shouldRest = true`, `reduceLoad = true`, khuyên nghỉ ngơi.
  - `sleepHours < 6` → `reduceLoad = true`, khuyên tập nhẹ hơn.
  - Có nhóm cơ `sorenessLevel >= 4` (hoặc `soreness >= 4`) → `reduceLoad = true`, liệt kê nhóm cơ trong `affectedGroups` để giảm tải hoặc nghỉ nhóm đó.
- Quy tắc `muscleRecovery`: kết hợp `MuscleActivity` (lịch sử hiệp tập: `VuaTap` < 48h, `DangHoiPhuc` 48–96h, `SanSang` > 96h, `ChuaTap`) với mức đau tự khai hôm nay trong `CHECKIN_DAU_CO`:
  - `sorenessLevel >= 4`: `state = "VuaTap"`, `shouldRest = true`.
  - `sorenessLevel == 3` và `state` đang là `"SanSang"` hoặc `"ChuaTap"`: nâng lên `"DangHoiPhuc"`.

### 3.2. Cài đặt hội viên: `GET /api/member/settings` và `PUT /api/member/settings`
- `GET` giữ các trường `reminderTime`, `reminderOn`, `nutritionOn` và bổ sung `deferredCheckInDate` (`"yyyy-MM-dd"` hoặc `null`).
- `PUT` giữ nguyên `{ "reminderTime": "07:00", "reminderOn": true, "nutritionOn": false }`.

