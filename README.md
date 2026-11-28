# Railbite

Ứng dụng đặt món ăn trên tàu: hành khách quét mã toa/ticket, chọn món, thanh toán bằng ví nội bộ; nhà hàng duyệt đơn và phân công giao; nhân viên giao cập nhật trạng thái; hành khách theo dõi đơn bằng polling.

## Công nghệ

| Thành phần | Công nghệ |
|---|---|
| Backend | ASP.NET Core `net10.0`, EF Core `10.0.15`, SQL Server (`.\SQLEXPRESS`) |
| Auth | JWT access token (12h), BCrypt, Google Sign-In cho Passenger |
| API docs | OpenAPI tại `/openapi/v1.json` (Development) |
| Mobile | Flutter 3.50 (`material_ui`), Dart 3.14, dio, go_router, provider |
| Diagrams | PlantUML trong `docs/diagrams` |

## Cấu trúc

```
Railbite.slnx
src/
  Railbite.Domain/          Entities + Enums
  Railbite.Application/     DTOs, interfaces, services (BCrypt, JWT)
  Railbite.Infrastructure/  EF Core: AppDbContext, Configurations, Migrations, DbSeeder
  Railbite.Api/             Controllers, Program.cs, appsettings
app/                        Flutter app (railbite_app)
docs/diagrams/              5 sơ đồ PlantUML
```

## Yêu cầu môi trường

- .NET SDK 10
- SQL Server Express (instance `.\SQLEXPRESS`)
- Flutter 3.50+ và Android SDK/emulator (khuyến nghị AVD `Pixel_API36`)
- Git + Git Credential Manager (để push GitHub)

## Chạy Backend

1. Khôi phục package và công cụ:

   ```powershell
   dotnet tool restore
   dotnet restore
   ```

2. Cấu hình JWT key bằng **user-secrets** (không commit key):

   ```powershell
   dotnet user-secrets set "Jwt:Key" "<chuoi-bi-mat-toi-thieu-32-ky-tu>" --project src/Railbite.Api
   ```

   > Mỗi thành viên tự đặt key riêng. `Jwt:Key` **không** nằm trong `appsettings.json`.

   Cấu hình mật khẩu seed (dùng khi seeder cần tạo tài khoản seed):

   ```powershell
   dotnet user-secrets set "Seed:Password" "<mat-khau-seed>" --project src/Railbite.Api
   ```

   Cấu hình Google Web Client ID (dùng để backend validate ID token):

   ```powershell
   dotnet user-secrets set "Google:WebClientId" "<web-client-id>" --project src/Railbite.Api
   ```

3. Áp dụng migration (DB `Railbite` được tạo tự động):

   ```powershell
   dotnet ef database update --project src/Railbite.Infrastructure --startup-project src/Railbite.Api
   ```

4. Chạy API (http://0.0.0.0:5000):

   ```powershell
   dotnet run --project src/Railbite.Api
   ```

   Kiểm tra: `GET http://localhost:5000/health` → `200`.

### Tài khoản seed

> Mật khẩu do seeder tạo từ `Seed:Password` (user-secrets). Không ghi mật khẩu vào repo. Nếu DB đã có user, seeder không ghi đè mật khẩu.

| Vai trò | Email | Đăng nhập |
|---|---|---|
| Restaurant | `restaurant@railbite.local` | Email/mật khẩu |
| DeliveryPerson | `delivery@railbite.local` | Email/mật khẩu |

Passenger không có tài khoản seed. Passenger đăng nhập bằng Google; backend tự tạo Passenger + Wallet + Cart ở lần đầu.

## Chạy Flutter

```powershell
cd app
flutter pub get
flutter run --dart-define=GOOGLE_WEB_CLIENT_ID=<web-client-id>
```

- Emulator Android gọi API qua `http://10.0.2.2:5000/api/v1` (đã cấu hình trong `lib/core/config/app_config.dart`).
- Thiết bị thật: đổi base URL sang IP LAN của máy chạy API.
- `GOOGLE_WEB_CLIENT_ID` là Web OAuth Client ID, cùng giá trị với `Google:WebClientId` ở backend.
- Không có màn đăng ký. Trang `/login` cho chọn **Hành khách** hoặc **Quán / Giao hàng**; mỗi lựa chọn mở trang đăng nhập riêng. Passenger bấm **Đăng nhập với Google**; nếu chưa có tài khoản app, backend tự tạo.

### Google Sign-In

1. Tạo Google Cloud project và OAuth consent screen **External**.
2. Thêm Gmail test vào **Test users** (nếu app đang Testing).
3. Tạo **Android OAuth client**:
   - Package: `com.railbite.railbite_app`
   - SHA-1 debug: `98:97:57:41:81:0B:14:85:5E:87:E2:DB:E3:6E:F5:D0:98:0B:75:9F`
4. Tạo **Web OAuth client** và dùng Client ID cho backend + Flutter.
5. Không cần `google-services.json` và không đưa client secret vào app/repo.
6. Nếu gặp `access_denied`, kiểm tra Gmail đã nằm trong test users hoặc publish OAuth consent screen.

### Tài khoản giao hàng

Restaurant quản lý tài khoản DeliveryPerson trong app:
- Tạo tài khoản với họ tên, email, số điện thoại và mật khẩu do Restaurant tự nhập.
- Sửa thông tin, đặt lại mật khẩu, khóa/mở khóa tài khoản.
- Không có trường vehicle trên form; cột `VehicleNumber` vẫn tồn tại nullable trong DB cho dữ liệu cũ.

API (yêu cầu JWT role `Restaurant`):

```http
GET    /api/v1/restaurant/delivery-persons
POST   /api/v1/restaurant/delivery-persons
PUT    /api/v1/restaurant/delivery-persons/{id}
POST   /api/v1/restaurant/delivery-persons/{id}/reset-password
POST   /api/v1/restaurant/delivery-persons/{id}/deactivate
POST   /api/v1/restaurant/delivery-persons/{id}/activate
```

Không có role Admin hay RestaurantStaff.

## Quy ước Git

- `main`: baseline ổn định, chỉ merge khi feature build/test OK.
- Mỗi tính năng tạo nhánh riêng: **`feat/<ten-tinh-nang>`**, ví dụ:
  - `feat/auth-api`
  - `feat/food-api`
  - `feat/ticket-order`
  - `feat/flutter-auth`
- Commit nhỏ, message rõ ràng; merge `--no-ff` về `main` (hoặc mở Pull Request trên GitHub).
- Không commit `bin/`, `obj/`, `.dart_tool/`, `build/`, hay bất kỳ secret nào.

## Sơ đồ

Xem `docs/diagrams`:

- `architecture.puml`
- `class.puml`
- `usecase-passenger.puml`
- `usecase-restaurant.puml`
- `usecase-deliveryperson.puml`
