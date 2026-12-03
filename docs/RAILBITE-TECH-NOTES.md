# Railbite — Ghi chú kỹ thuật để học tập

> Tài liệu này giải thích **công nghệ**, **workflow** và **giải thuật** của dự án Railbite — ứng dụng đặt món ăn trên tàu (Flutter + ASP.NET Core + SQL Server).
> Cách đọc: mỗi mục trình bày *khái niệm → dự án dùng ở đâu → điểm cần nắm → file tham chiếu*.

## Mục lục

1. [Tổng quan dự án](#1-tổng-quan-dự-án)
2. [Công nghệ sử dụng](#2-công-nghệ-sử-dụng)
3. [Kiến trúc và luồng dữ liệu](#3-kiến-trúc-và-luồng-dữ-liệu)
4. [Workflows chi tiết](#4-workflows-chi-tiết)
5. [Giải thuật và logic](#5-giải-thuật-và-logic)
6. [Học nhanh — thuật ngữ, câu hỏi, bài tập](#6-học-nhanh--thuật-ngữ-câu-hỏi-bài-tập)
7. [Phụ lục](#7-phụ-lục)
8. [Code walkthrough có chú thích](#8-code-walkthrough-có-chú-thích)
9. [Gợi ý trả lời câu hỏi tự kiểm tra](#9-gợi-ý-trả-lời-câu-hỏi-tự-kiểm-tra)
10. [Lộ trình học & câu hỏi bảo vệ](#10-lộ-trình-học--câu-hỏi-bảo-vệ)
11. [Debug, gotchas & quy trình kiểm thử](#11-debug-gotchas--quy-trình-kiểm-thử)
12. [So sánh & lựa chọn công nghệ (trade-offs)](#12-so-sánh--lựa-chọn-công-nghệ-trade-offs)
13. [Design patterns trong dự án](#13-design-patterns-trong-dự-án)
14. [Bộ test case chi tiết](#14-bộ-test-case-chi-tiết)
15. [Câu hỏi mở rộng & hướng giải](#15-câu-hỏi-mở-rộng--hướng-giải)
16. [Tóm tắt một trang](#16-tóm-tắt-một-trang-dùng-khi-ôn-nhanh)

---

## 1. Tổng quan dự án

### 1.1. Bài toán

Trên tàu đường dài, hành khách muốn đặt đồ ăn tại ga dừng nhưng: không biết món nào còn bán, không rõ ga nào hỗ trợ giao, thanh toán tiền mặt bất tiện. Railbite số hoá toàn bộ quy trình: **xem thực đơn → chọn ga → đặt món → thanh toán ví → quán xác nhận → phân công shipper → giao món → cập nhật trạng thái đồng bộ 3 vai trò**.

### 1.2. Ba tác nhân

| Tác nhân | Quyền hạn chính | Đăng nhập |
|---|---|---|
| **Passenger** | Duyệt món, giỏ hàng, chọn ga, thanh toán ví, nạp ví QR, xem đơn, đặt lại | Google Sign-In |
| **Restaurant** | Quản lý món/ảnh/danh mục, xác nhận đơn, phân công shipper, quản lý tài khoản giao, quản lý tàu/ga | Email + mật khẩu |
| **DeliveryPerson** | Xem đơn được giao, báo giao thành công/thất bại, đăng xuất | Email + mật khẩu |

### 1.3. Phạm vi đã hiện thực

- Passenger: 3 tab (Thực đơn · Giỏ hàng · Setting), lọc danh mục có thu gọn/mở rộng, chọn ga lưu lại, ví QR (chỉ QR, không còn OTP), đơn đã đặt + đặt lại.
- Restaurant: 4 tab (Món ăn · Đơn hàng · Giao hàng · Tàu), xoá món vĩnh viễn có kiểm tra ràng buộc, Pending/Daily/All, xác nhận/phân công/phân công lại, quản lý tài khoản giao, ga dừng có validate thời gian + công tắc giao món.
- DeliveryPerson: 2 tab (Chưa giao · Giao thành công); trong "Chưa giao" có 2 nhóm Đang giao/Giao thất bại; giao thất bại 2 lần → đơn tự huỷ.
- Hệ thống: JWT role-based, transaction khi thanh toán, BackgroundService dọn đơn Delivered/Cancelled quá 10 ngày.

### 1.4. Kiến trúc tổng quan

![Kiến trúc hệ thống](report/images/diagrams/architecture.png)

Luồng lớn: Flutter (Dio + JWT) → REST API → Controller → Application service → EF Core → SQL Server. Ảnh upload lưu ở `src/Railbite.Api/wwwroot/uploads`; dữ liệu runtime khác nằm trong SQL Server.

### 1.5. Thuật ngữ nhanh

| Thuật ngữ | Nghĩa trong dự án |
|---|---|
| **JWT** | JSON Web Token — vé phiên 12 giờ chứa id/role người dùng |
| **TPT** | Table-Per-Type — `Users` là bảng cha, `Passengers/Restaurants/DeliveryPersons` là bảng con chia sẻ PK |
| **Serializable** | Mức cô lập transaction cao nhất (khoá phạm vi) dùng khi trừ ví/ghi đơn |
| **Snapshot giá** | `OrderItems` lưu `FoodName` + `UnitPrice` tại thời điểm đặt, không phụ thuộc giá hiện tại |
| **Challenge QR** | Bản ghi tạm (in-memory) cho một lần nạp ví, hạn 5 phút, dùng 1 lần |
| **FailedAttempts** | Số lần shipper báo giao thất bại của một `Delivery`; đạt 2 → huỷ đơn |
| **Retention 10 ngày** | Đơn Delivered/Cancelled bị xoá sau 10 ngày kể từ `UpdatedAt` |
| **Provider** | Đối tượng `ChangeNotifier` phía Flutter giữ state + gọi API |

---

## 2. Công nghệ sử dụng

### 2.1. ASP.NET Core 10 (backend)

**Khái niệm cần nắm**

- **Request pipeline**: middleware chạy theo thứ tự đăng ký. Dự án đăng ký: `ExceptionHandlingMiddleware` → CORS → StaticFiles → Authentication → Authorization → Controllers (`src/Railbite.Api/Program.cs:77-95`).
- **Dependency Injection (DI)**: service được đăng ký theo vòng đời:
  - `Scoped`: `AuthService`, `TrainService`, `FoodService`, `CartWalletService`, `DeliveryPersonService`, `DeliveryService`, `OrderService` — mỗi request một instance (`Program.cs:33-41`).
  - `Singleton`: `TokenService`, `TopUpChallengeStore` — dùng chung toàn app (`Program.cs:34,41`).
  - `HostedService`: `OrderCleanupService` chạy nền (`Program.cs:42`).
- **IOptions**: `GoogleAuthOptions` đọc cấu hình `Google` từ `appsettings`/user-secrets (`Program.cs:31`), dùng trong `AuthService`.
- **Model binding**: controller nhận DTO từ JSON body; enum được bind từ chuỗi nhờ `JsonStringEnumConverter` (`Program.cs:27-28`).
- **Authorization attribute**: `[Authorize(Roles = "Passenger"|"Restaurant"|"DeliveryPerson")]` trên controller; id người dùng lấy từ claim `NameIdentifier` (ví dụ `WalletController`).
- **async/await + CancellationToken**: mọi truy vấn DB nhận `CancellationToken ct` để huỷ khi client ngắt.
- **LINQ**: truy vấn DB dạng biểu thức (`Where/Include/Select/OrderBy`) được EF dịch sang SQL.

**Ví dụ thực tế**: `TokenService.CreateToken` tạo token với claim id/name/email/role và `jti` (`src/Railbite.Api/Auth/TokenService.cs:19-50`).

**Nên học thêm**: middleware ordering, DI lifetimes (vì sao `DbContext` phải Scoped), IOptions pattern, `[FromBody]` vs `[FromQuery]`, ApiController automatic 400.

### 2.2. Entity Framework Core 10

**Khái niệm cần nắm**

- **DbContext/DbSet**: `AppDbContext` khai báo các bảng; cấu hình chi tiết bằng Fluent API trong `Persistence/Configurations/*` (không dùng attribute annotation).
- **Change tracking**: entity load từ DB được theo dõi; sửa property + `SaveChangesAsync` → EF sinh UPDATE. Với truy vấn chỉ đọc dùng `AsNoTracking()` để giảm chi phí (ví dụ `OrderService.GetRestaurantOrdersAsync`, `src/Railbite.Infrastructure/Orders/OrderService.cs:19-28`).
- **Eager loading**: `Include/ThenInclude` nạp quan hệ (ví dụ `CartWalletService.LoadCart` nạp `Items.Food`, `CartWalletService.cs:14-17`).
- **TPT inheritance**: `User` là abstract, các lớp con map bảng riêng và `HasBaseType<User>()` (`UserConfigurations.cs:26-64`). Ưu điểm: cột riêng theo vai trò; nhược điểm: JOIN khi truy vấn.
- **Migrations**: thay đổi schema được sinh code C# trong `Persistence/Migrations` và áp bằng `dotnet ef database update`.
- **Transaction & isolation**: `BeginTransactionAsync(IsolationLevel.Serializable)` dùng ở checkout, thêm giỏ, nạp ví để tránh race condition (`CartWalletService.cs:37,107`).
- **Value converter**: enum lưu dạng chuỗi (`HasConversion<string>()`) giúp DB đọc được, ví dụ `Order.Status` (`OrderConfigurations.cs:48`), `Transaction.Type` (`CartWalletConfigurations.cs:60`).
- **Ràng buộc**: unique index (`Email`, `GoogleSubject` có filter, `OrderNumber`, `OrderId` của Delivery, `(TrainId,StopOrder)`), `NoAction` cho FK lịch sử (tránh xoá dây chuyền ngoài ý muốn), `Cascade` cho `OrderItems`/`Deliveries`/`CartItems`/`Transactions`.

**Bảng cấu hình đáng đọc**

| File | Điểm chính |
|---|---|
| `UserConfigurations.cs` | `Users` + 3 bảng con; unique Email; GoogleSubject unique khi not null; Role lưu chuỗi |
| `CatalogConfigurations.cs` | Category unique Name; Food decimal(10,2), index Name; Train unique TrainNumber; TrainStop unique (TrainId, StopOrder) |
| `CartWalletConfigurations.cs` | Cart/Wallet unique PassengerId; decimal(18,2); Transaction Type string; CartItems cascade |
| `OrderConfigurations.cs` | Order unique OrderNumber; Status string; Delivery unique OrderId; OrderItems cascade |

**Nên học thêm**: tracking vs no-tracking, N+1 query, projection `Select` để tối ưu, optimistic concurrency (`RowVersion`), migrations rollback.

### 2.3. SQL Server Express

- Kiểu dùng: `uniqueidentifier` (GUID), `nvarchar` (Unicode tiếng Việt), `decimal(18,2)`/`decimal(10,2)` (tiền), `datetime2` (thời gian), `date` (TravelDate).
- **Collation**: tìm kiếm `Contains` phụ thuộc collation DB (thường không phân biệt hoa/thường với `SQL_Latin1_General_CP1_CI_AS`).
- **Index**: xem mục A18; unique index vừa tăng tốc vừa chống trùng.
- Không dùng stored procedure/trigger; toàn bộ logic ở tầng ứng dụng.

### 2.4. Xác thực & bảo mật

**JWT (HS256)** — `src/Railbite.Api/Auth/TokenService.cs:19-50`

- Header/Payload/Signature; payload chứa `nameid` (Guid), `name`, `email`, `role`, `jti`, `nbf`, `exp`, `iss`, `aud`.
- Ký bằng khóa đối xứng `Jwt:Key`; hạn 12 giờ (`Jwt:ExpiryHours` mặc định 12).
- API validate issuer/audience/lifetime/signature (`Program.cs:47-61`). Không có refresh token → hết hạn phải đăng nhập lại.

**BCrypt** — hash mật khẩu có salt:

- Tạo/đổi mật khẩu: `BCrypt.HashPassword(...)` (`AuthService.cs:166`, `DeliveryPersonService.cs:29-51,77-85`).
- Kiểm tra: `BCrypt.Verify(...)` (`AuthService.cs:102-127`).
- Đặc điểm: chậm có chủ đích (cost) để chống brute-force; hash khác nhau mỗi lần dù cùng mật khẩu.

**Google Sign-In** — `AuthService.GoogleLoginAsync` (`AuthService.cs:29-100`)

1. Client gửi `idToken`.
2. Backend `GoogleJsonWebSignature.ValidateAsync` với `Audience = Google:WebClientId`.
3. Kiểm tra `EmailVerified`, `Email`, `Subject`.
4. Tìm user theo `GoogleSubject`; nếu chưa có, tìm theo email:
   - Email thuộc tài khoản staff → 409.
   - Email đã liên kết Google khác → 409.
   - Chưa có → tạo Passenger + Wallet + Cart.
5. Trả JWT.

**Quy tắc bảo mật khác**: không lưu secret trong repo (user-secrets); Google account không đổi mật khẩu (`AuthService.cs:166`); tài khoản bị khoá (`IsActive=false`) bị từ chối đăng nhập.

### 2.5. Thiết kế API

- REST JSON; controller theo tài nguyên: `/auth`, `/trains`, `/categories`, `/foods`, `/restaurant/foods`, `/cart`, `/wallet`, `/restaurant/orders`, `/deliveries`, `/restaurant/delivery-persons`.
- **Mã lỗi**: 400 (validate), 401 (chưa xác thực), 403 (sai role), 404 (không thấy), 409 (xung đột), 503 (thiếu cấu hình).
- **Middleware lỗi** (`ExceptionHandlingMiddleware.cs:16-56`): bắt `AppException` (có `StatusCode`) và exception khác → trả `application/problem+json` dạng `{type,title,status,detail}`; exception không lường trước → 500 và ghi log.
- **Enum dạng chuỗi**: client gửi/nhận `"Delivered"`, `"DeliveryFailed"` thay vì số (`Program.cs:27-28`).
- **CORS**: cho phép mọi origin/header/method (phục vụ dev).

### 2.6. Flutter / Dart

- **Widget & lifecycle**: `StatefulWidget` cho màn có state (giỏ hàng, admin, delivery); `FutureBuilder` cho dữ liệu async; `RefreshIndicator` cho kéo làm mới.
- **Provider + ChangeNotifier**: mỗi feature có provider (`AuthProvider`, `CartProvider`, `WalletProvider`, `OrdersProvider`, `DeliveryProvider`, `AdminProvider`) giữ state và gọi API; UI dùng `context.watch/read`.
- **go_router**: khai báo route tập trung (`app_router.dart`); `StatefulShellRoute.indexedStack` cho 2 shell (passenger 3 tab, restaurant 4 tab) giữ state từng nhánh; `redirect` chặn sai role.
- **Dio**: singleton `ApiClient.dio` (`api_client.dart:8-22`) với `baseUrl = http://10.0.2.2:5000/api/v1`; gắn header `Authorization: Bearer`; timeout 15s.
- **SharedPreferences**: lưu token/hồ sơ (`AuthProvider`), ga đã chọn (`CartProvider.loadStation/setStation`), xoá khi logout.
- **image_picker**: chọn ảnh món, upload multipart.
- **qr_flutter**: vẽ QR từ payload nạp ví (không cần camera).
- **Material 3**: `NavigationBar`, `TabBar`, `ChoiceChip`, `SegmentedButton`, `Card`, `FilledButton`…

**State pattern ví dụ**: sau khi shipper cập nhật trạng thái, provider thay item trong `items` → `notifyListeners()` → tab tự phân nhóm lại (`DeliveryProvider.updateStatus`, `delivery_provider.dart:102-127`).

### 2.7. Kiểm thử & công cụ

| Công cụ | Dùng cho |
|---|---|
| `flutter test` | 3 test mô hình tàu/ga (gồm ISO time label) + 3 test màn đăng nhập |
| PowerShell `Invoke-RestMethod` | Kiểm thử API thủ công (login, checkout, assign, delivery, purge) |
| adb + uiautomator | Điều khiển emulator, đọc cây UI để kiểm thử E2E |
| `dotnet ef` | Tạo/áp migration |
| user-secrets | Lưu JWT key, Seed password, Google client id |
| PlantUML + Kroki | Sinh sơ đồ PNG |
| python-docx/lxml/Pillow | Sinh báo cáo DOCX |

### 2.8. Bảo mật thực hành trong dự án

- Secret tách khỏi mã nguồn (user-secrets); `.gitignore` loại trừ uploads.
- Mật khẩu hash BCrypt; token có hạn; mọi API nghiệp vụ yêu cầu JWT + role.
- Validate đầu vào ở service (giá, số lượng, số tiền, thời gian, trạng thái).
- Transaction Serializable cho thao tác tiền/đơn; unique index chống trùng.
- Hạn chế đã biết: QR chỉ mô phỏng; không refresh token; không rate limiting; upload ảnh không quét nội dung; thông tin nhạy cảm nằm trong log? (không log token).

---

## 3. Kiến trúc và luồng dữ liệu

### 3.1. Kiến trúc 4 lớp

| Lớp | Trách nhiệm | Thư mục |
|---|---|---|
| Domain | Thực thể + enum, không phụ thuộc lớp khác | `src/Railbite.Domain` |
| Application | DTO, interface service, quy tắc nghiệp vụ | `src/Railbite.Application` |
| Infrastructure | EF Core, migration, cài đặt service, seeder | `src/Railbite.Infrastructure` |
| Api | Controller, middleware, DI, cấu hình | `src/Railbite.Api` |

**Quy tắc phụ thuộc**: Api → Application → Domain; Infrastructure → Application/Domain; Api đăng ký Infrastructure (composition root). Controller không truy cập DbContext trực tiếp — luôn qua interface service.

### 3.2. Vòng đời một request

1. Flutter gọi Dio (đã gắn Bearer token).
2. `ExceptionHandlingMiddleware` bọc toàn bộ pipeline (`Program.cs:77`).
3. Authentication đọc/validate JWT; Authorization kiểm tra role theo attribute.
4. Controller lấy `userId` từ claim `NameIdentifier`, gọi service.
5. Service dùng `AppDbContext` (EF) đọc/ghi SQL Server trong transaction nếu cần.
6. Kết quả map sang DTO → JSON (enum dạng chuỗi).
7. Nếu lỗi nghiệp vụ: `AppException.StatusCode` → problem+json 400/401/403/404/409.

### 3.3. Mô hình dữ liệu

![Sơ đồ lớp](report/images/diagrams/class.png)

![ERD](report/images/diagrams/erd.png)

Tóm tắt trách nhiệm bảng:

| Nhóm | Bảng | Ghi chú |
|---|---|---|
| Danh tính (TPT) | Users, Passengers, Restaurants, DeliveryPersons | PK chia sẻ; role lưu chuỗi |
| Danh mục | Categories, Foods | Food thuộc Category/Restaurant; ảnh URL |
| Tàu | Trains, TrainStops, Tickets | TrainStop unique (TrainId, StopOrder); thời gian `datetime2` |
| Giỏ & ví | Carts, CartItems, Wallets, Transactions | 1–1 theo Passenger; Transaction Credit/Debit |
| Đơn & giao | Orders, OrderItems, Deliveries | Order 0..1 Ticket; Delivery unique OrderId, `FailedAttempts` |

Trạng thái đơn:

![State machine](report/images/diagrams/order-state.png)

Tuần tự checkout/giao hàng:

![Checkout](report/images/diagrams/sequence-checkout.png)

![Delivery](report/images/diagrams/sequence-delivery.png)

### 3.4. Bootstrap phiên và đăng xuất

- **Bootstrap** (`auth_provider.dart:37-66`): đọc `auth_token` + `auth_user` từ SharedPreferences → gắn token vào Dio → gọi `/auth/profile` để lấy hồ sơ mới; nếu 401 thì xoá phiên.
- **Đăng nhập** (`login`/`loginWithGoogle`, `auth_provider.dart:68-105`): lưu token/user + `ApiClient.setToken`.
- **Đăng xuất** (`auth_provider.dart:107-111`): sign out Google, xoá prefs, `ApiClient.clearToken`, thông báo router chuyển về `/login`; listener trong `main.dart:55-60` xoá cache `DeliveryProvider`/`OrdersProvider`.
- **RefreshProfile** (`auth_provider.dart:113-123`): gọi lại profile (dùng sau khi nạp ví/thanh toán để cập nhật số dư).

### 3.5. Quy tắc quản lý state phía Flutter

- Provider theo feature; UI không gọi API trực tiếp.
- `context.watch` để rebuild, `context.read` để gọi hành động.
- Kéo làm mới/`loadAll` sau thao tác thay đổi dữ liệu.
- Một số state lưu cục bộ: token/hồ sơ, ga đã chọn.
- Khi logout: xoá cache provider để tránh dữ liệu cũ hiện sau khi đổi tài khoản.

### 3.6. Chi tiết thực thể (cột chính, khóa, ràng buộc)

| Bảng | Cột chính | Khóa / ràng buộc | Ghi chú |
|---|---|---|---|
| **Users** | Id, Name, Email, Phone, PasswordHash?, GoogleSubject?, Role, IsActive, CreatedAt | PK Id; UK Email; UK GoogleSubject (filtered); Role lưu chuỗi | Lớp cha (TPT) |
| **Passengers** | Id, Address? | PK/FK → Users; 1–1 Wallet, 1–1 Cart | |
| **Restaurants** | Id, RestaurantName, Address? | PK/FK → Users | |
| **DeliveryPersons** | Id, VehicleNumber?, IsAvailable | PK/FK → Users | IsActive kế thừa từ User |
| **Categories** | Id, Name, Description?, IsActive | PK; UK Name | |
| **Foods** | Id, CategoryId, RestaurantId?, Name, Description?, Price, ImageUrl?, PreparationTimeMinutes, IsAvailable | FK Category (NoAction), FK Restaurant? (NoAction); Price decimal(10,2) | |
| **Trains** | Id, TrainNumber, TrainName | PK; UK TrainNumber | |
| **TrainStops** | Id, TrainId, StationName, StopOrder, ArrivalTime?, DepartureTime?, IsDeliveryAvailable | FK Train; UK (TrainId, StopOrder) | Thời gian `datetime2` (giờ địa phương) |
| **Tickets** | Id, PassengerId, PnrNumber, TrainId, FromStopId, ToStopId, Coach?, SeatNumber?, TravelDate, IsConfirmed, CreatedAt | FK Passenger/Train/FromStop/ToStop (NoAction); index PnrNumber | Liên kết tùy chọn với Order |
| **Carts** | Id, PassengerId, CreatedAt | FK Passenger; UK PassengerId | 1–1 |
| **CartItems** | Id, CartId, FoodId, Quantity, UnitPrice | FK Cart (Cascade), FK Food (NoAction); UnitPrice decimal(10,2) | |
| **Wallets** | Id, PassengerId, Balance | FK Passenger; UK PassengerId; Balance decimal(18,2) | 1–1 |
| **Transactions** | Id, WalletId, Amount, Type, Description?, CreatedAt | FK Wallet (Cascade); Type lưu chuỗi | Credit/Debit |
| **Orders** | Id, OrderNumber, PassengerId, TicketId?, RestaurantId?, DeliveryPersonId?, Status, TotalAmount, DeliveryAddress?, Notes?, CreatedAt, UpdatedAt | UK OrderNumber; Status chuỗi; TotalAmount decimal(18,2); các FK NoAction | |
| **OrderItems** | Id, OrderId, FoodId, FoodName, UnitPrice, Quantity | FK Order (Cascade); FK Food (NoAction); UnitPrice decimal(10,2) | Snapshot tên/giá |
| **Deliveries** | Id, OrderId, DeliveryPersonId, AssignedAt, PickedUpAt?, DeliveredAt?, FailedAttempts | **UK OrderId**; FK Order (Cascade), FK DeliveryPerson (NoAction) | 1–1 với Order |

**Vì sao chọn NoAction cho nhiều FK?** Tránh xoá dây chuyền ngoài kiểm soát: ví dụ xoá Restaurant không thể tự xoá Foods/Orders; muốn xoá phải chủ động kiểm tra nghiệp vụ. Chỉ các bảng "con thuộc sở hữu" (OrderItems, Deliveries, CartItems, Transactions) mới Cascade.

---

## 4. Workflows chi tiết

### W1. Đăng nhập Google & bootstrap

| Bước | Hành động | API/DB | Ghi chú |
|---|---|---|---|
| 1 | Mở app, chọn **Hành khách** | — | `/login` → `/login/passenger` |
| 2 | Bấm **Đăng nhập với Google** | Google SDK | Lấy `idToken` |
| 3 | Gửi token | `POST /auth/google` | `AuthService.cs:29-100` |
| 4 | Backend validate + tìm/tạo user | `Users`, `Passengers`, `Wallets`, `Carts` | Tạo ví 0đ + giỏ |
| 5 | Trả JWT + profile | — | `TokenService.cs:19-50` |
| 6 | Lưu phiên + vào tab Thực đơn | SharedPreferences | `auth_provider.dart:129-147` |

**Lỗi**: 401 token Google không hợp lệ; 409 email thuộc staff/đã liên kết; 503 thiếu `Google:WebClientId`.

### W2. Duyệt, tìm và lọc món

1. Tab **Thực đơn** tải song song danh mục và món (`food_screen.dart:20-21`).
2. Hàng chip danh mục: mặc định thu gọn 1 dòng (cuộn ngang), nút **Mở rộng/Thu gọn**; chọn chip → gọi lại danh sách với `categoryId` (`food_screen.dart:25-33,42-60`).
3. Tìm kiếm: nhập từ khoá → `GET /foods?search=...` (backend lọc `Contains` trên tên/mô tả).
4. Chỉ món `IsAvailable = true` và category active mới hiển thị cho khách (backend `FoodService.Browse`, `FoodService.cs:15`).
5. Bấm món → chi tiết → thêm vào giỏ (W3).

**Lỗi**: mất mạng → `ErrorState` + nút thử lại; không có món → `EmptyState`.

### W3. Giỏ hàng (thêm / sửa / xoá)

| Thao tác | API | Logic | Ref |
|---|---|---|---|
| Thêm món | `POST /cart/items {foodId, quantity}` | Nếu đã có `FoodId`: cộng dồn, kiểm tra ≤99, cập nhật đơn giá; nếu chưa: tạo dòng mới | `CartWalletService.AddAsync` (`:34-51`) |
| Sửa số lượng | `PUT /cart/items/{id} {quantity}` | 1–99, cập nhật đơn giá hiện tại | `:52-61` |
| Xoá món | `DELETE /cart/items/{id}` | Xoá dòng | `:62-68` |
| Xoá tất cả | `DELETE /cart/items` | RemoveRange | `:69-74` |

- Thêm/sửa dùng transaction **Serializable** để tránh hai request đồng thời ghi đè số lượng.
- Món phải đang bán và danh mục active (`AvailableFood`, `:30-32`), nếu không → 400 "Food is unavailable."
- Client cập nhật thẻ giỏ/tổng tiền ngay từ response; lỗi hiện SnackBar.

### W4. Chọn ga nhận món & lưu lại

1. Giỏ hàng → **Chọn ga** → màn chọn ga (`station_picker_screen.dart`).
2. Tải tàu + ga; chỉ ga `IsDeliveryAvailable = true` chọn được; ga khác bị disable.
3. Bấm **Xác nhận** → trả `TrainStop` về giỏ.
4. `CartProvider.setStation` lưu JSON `{id, stationName, stopOrder, isDeliveryAvailable, arrivalTime, departureTime}` vào SharedPreferences (`cart_provider.dart:100-119`).
5. `loadStation()` chạy lúc khởi động để khôi phục ga (`:87-98`).

**Lưu ý**: ga chỉ là dữ liệu giao hàng phía client; backend nhận `stationName` lúc checkout và lưu vào `Order.DeliveryAddress`.

### W5. Thanh toán & tạo đơn (checkout)

Điều kiện nút **Thanh toán** bật: giỏ có món **và** đã chọn ga (`cart_provider.dart:28`).

1. Bấm Thanh toán → dialog xác nhận số món/tổng tiền/ga (`cart_screen.dart:57-131`).
2. `POST /cart/checkout {stationName}`.
3. Backend mở transaction Serializable (`CartWalletService.cs:103-153`):
   - Ga không rỗng; giỏ không rỗng.
   - Mọi món phải có `RestaurantId`; distinct phải đúng 1 quán.
   - `total = Σ quantity × unitPrice`.
   - Ví đủ tiền; trừ ví; ghi `Transaction` Debit "Thanh toán đơn hàng".
   - Lấy Ticket mới nhất (nếu có) làm `Order.TicketId` (có thể null).
   - Sinh `OrderNumber = ORD-yyyyMMddHHmmss-XXXX`; tạo Order Pending + OrderItems snapshot; xoá CartItems.
4. Trả `PlacedOrderDto`; app refresh profile (số dư), hiện thành công; đơn vào "Đơn đã đặt" và tab Pending của quán.

**Lỗi**: 400 thiếu ga/giỏ trống/nhiều quán/không đủ tiền; nếu không đủ tiền app mở nút **Nạp tiền**.

### W6. Nạp tiền ví bằng QR

1. Setting → **Nạp tiền** (`topup_screen.dart`).
2. Chọn preset/nhập số tiền 10.000–10.000.000; validate inline nếu sai.
3. `POST /wallet/topup/qr/start {amount}` → `TopUpChallengeStore.Create` (GUID, hạn 5 phút) → trả `qrPayload = RAILBITE|TOPUP|<id>|<amount>` (`CartWalletService.cs:82-92`).
4. App vẽ QR (qr_flutter), hiện số tiền/mã GD.
5. Bấm **Tôi đã thanh toán** → `POST /wallet/topup/qr/{id}/confirm`.
6. Backend `Find` challenge (hạn/chưa dùng/đúng chủ), `Consume`, cộng ví + Transaction Credit (`:94-101`, `CreditAsync`).
7. App hiện thành công, cập nhật số dư + lịch sử.

**Lỗi**: 400 challenge hết hạn/đã dùng; 400 số tiền sai; mất mạng.

### W7. Đơn đã đặt & đặt lại đơn

1. Tab Giỏ hàng hiển thị mục **Đơn đã đặt** (`GET /cart/placed-orders`, đọc từ `Orders` của khách).
2. Hiển thị trạng thái VN, ga, giờ, món, tổng, tên shipper (nếu có); nút **Đặt lại** (`cart_screen.dart:132-148`).
3. Đặt lại: gọi tuần tự `POST /cart/items` cho từng món (`CartProvider.reorder`, `cart_provider.dart:69-86`), cộng dồn số lượng; lỗi từng món được ghi nhận, hiện SnackBar tổng số món đã thêm.

### W8. Quản lý món ăn (Restaurant)

| Thao tác | API | Logic/Ref |
|---|---|---|
| Danh sách + lọc danh mục | `GET /restaurant/foods` | Lọc client theo `categoryId`; chip thu gọn/mở rộng (`restaurant_foods_screen.dart`) |
| Thêm/Sửa | `POST/PUT /restaurant/foods` | Validate: tên ≤150, mô tả ≤500, giá >0 ≤ 99.999.999,99 và làm tròn 2 chữ số, thời gian >0, category active (`FoodService.Apply`, `:30-36`) |
| Ảnh | `POST /restaurant/foods/upload-image` | Chỉ jpg/jpeg/png/webp, ≤5MB, đặt tên GUID, lưu `wwwroot/uploads`, trả URL |
| Bật/tắt bán | `POST /restaurant/foods/{id}/activate|deactivate` | Cập nhật `IsAvailable` |
| Xoá | `DELETE /restaurant/foods/{id}` | Nếu món có trong `OrderItems` → 409; xoá các `CartItems` liên quan rồi xoá món (`FoodService.DeleteAsync`, `:54-66`) |

### W9. Xem đơn và xác nhận (Restaurant)

1. Tab **Đơn hàng**: Pending (chưa hoàn thành), Daily (Delivered hôm nay), All.
2. Pending lọc client: `status ∉ {Delivered, Cancelled, Rejected}` (`restaurant_order.dart` `isPending`).
3. Đơn Pending: nút **Xác nhận** → `POST /restaurant/orders/{id}/confirm` → chỉ đơn Pending mới được chuyển Approved, ngược lại 400 (`OrderService.ConfirmAsync`, `:31-46`).
4. Thẻ hiển thị tổng tiền, giờ tạo, món, khách, ga nhận, shipper, số lần giao thất bại (nếu có).

### W10. Phân công / phân công lại giao hàng

1. Đơn Approved: nút **Phân công giao hàng** → tải danh sách shipper active (`GET /restaurant/delivery-persons`).
2. Chọn shipper → `POST /deliveries/assign {orderId, deliveryPersonId}`.
3. `DeliveryService.AssignAsync` (`:20-90`):
   - Chỉ cho phép Order **Approved** hoặc **DeliveryFailed**; shipper phải active.
   - Nếu đã có Delivery và chưa thất bại → 409.
   - Nếu đang DeliveryFailed: **tái dùng** Delivery (đổi shipper, `AssignedAt=now`, reset `PickedUpAt/DeliveredAt=null`, giữ `FailedAttempts`).
   - Cập nhật Order → OutForDelivery, gán `DeliveryPersonId`.
4. `OrdersProvider.loadAll()` làm mới danh sách; shipper thấy đơn trong `GET /deliveries/my`.
5. Tab Giao hàng của quán tự `refreshCurrentDelivery()` khi mở tab (`restaurant_shell.dart`).

### W11. Quản lý tài khoản giao hàng

- `GET/POST /restaurant/delivery-persons`; `PUT /{id}`; `POST /{id}/reset-password|deactivate|activate`.
- Tạo: email unique (409 nếu trùng), hash mật khẩu BCrypt, `IsActive=true`, `IsAvailable=true` (`DeliveryPersonService.cs:29-51`).
- Reset mật khẩu: hash mật khẩu mới (`:77-85`); khoá/mở: `IsActive` (`:87-92`).
- Shipper bị khoá không đăng nhập được (`AuthService.LoginAsync` kiểm tra `IsActive`).

### W12. Shipper giao hàng: thành công / thất bại ×2 → huỷ

1. Đăng nhập shipper → **Đơn giao của tôi**; tab **Chưa giao** chia 2 nhóm: Đang giao (OutForDelivery) và Giao thất bại (DeliveryFailed); tab **Giao thành công**.
2. **Giao thành công**: `PATCH /deliveries/{id}/status {status:"Delivered"}` → `DeliveredAt=now`, Order → Delivered (`DeliveryService.cs:120-...`); thẻ chuyển tab Giao thành công.
3. **Giao thất bại lần 1**: `{status:"DeliveryFailed"}` → `FailedAttempts=1`, Order → DeliveryFailed; thẻ sang nhóm Giao thất bại; quán được phân công lại (W10).
4. **Giao thất bại lần 2**: `FailedAttempts=2` → Order tự chuyển **Cancelled**; đơn rời danh sách shipper, quán thấy "Đã hủy" ở tab All.
5. Mọi trạng thái được đồng bộ khi quán/khách làm mới danh sách.

**Lỗi**: 400 không phải shipper được giao; 400 sai bước chuyển trạng thái.

### W13. Quản lý tàu và ga dừng (Restaurant)

1. Tab **Tàu**: danh sách card (số hiệu, tên, số ga dừng); thêm/sửa/xoá tàu.
2. Tab **Ga dừng**: card ga (badge thứ tự, tên, tàu, chip Giao món/Không giao, giờ xuất phát/dừng).
3. Thêm/sửa ga (`admin_screen.dart:489+`):
   - Ngày/giờ chọn bằng date/time picker; `showDatePicker(firstDate=today)` chặn ngày quá khứ.
   - Tạo mới: giờ phải ≥ hiện tại (`TrainService.EnsureNotPast`, `:245`).
   - Sửa: chỉ chặn khi **thay đổi** sang quá khứ; giữ nguyên giá trị cũ đã qua vẫn hợp lệ (`TrainService.UpdateStopAsync`, `:172-206`).
   - Công tắc **Giao món tại ga này** lưu `IsDeliveryAvailable` (mặc định bật khi tạo); model phải gửi field này trong `toJson` để không bị reset.
4. Lỗi: trùng thứ tự (409), tên trống/thiếu giờ (400 inline), tàu không tồn tại (404).

### W14. Dọn dẹp đơn quá 10 ngày (BackgroundService)

- `OrderCleanupService` (`Services/OrderCleanupService.cs:17-45`): chạy purge ngay khi app start, sau đó `Task.Delay(12h)` lặp lại; có try/catch + log.
- `PurgeCompletedOrdersAsync` (`OrderService.cs:48-58`): `cutoff = UtcNow - 10 ngày`; xoá Order có `Status ∈ {Delivered, Cancelled}` và `UpdatedAt < cutoff`; cascade xoá `OrderItems`, `Deliveries`.
- Hệ quả: đơn biến mất khỏi tab quán/khách/shipper; giao dịch ví vẫn còn; thời gian tồn tại tối đa ~10 ngày 12 giờ.

### W15. Đăng xuất & xoá cache

1. Nút đăng xuất (Setting của khách; AppBar màn Món ăn của quán; AppBar shipper).
2. `AuthProvider.logout()` (`auth_provider.dart:107-111`) → signOut Google, xoá prefs, xoá header Dio.
3. Listener `main.dart:55-60` gọi `DeliveryProvider.clear()` (`:69-75`) và `OrdersProvider.clear()` (`:49-54`).
4. Router `refreshListenable` chuyển về `/login`.

### W16. Ví dụ request/response thực tế

**Đăng nhập Google**

```http
POST /api/v1/auth/google
{ "idToken": "<google-id-token>" }
```

```json
{
  "token": "eyJhbGciOiJIUzI1NiIs...",
  "expiresAtUtc": "2026-12-02T22:30:00Z",
  "user": {
    "id": "90212a22-275a-4b0d-a8fe-991f0d889e84",
    "name": "Khoa Duong",
    "email": "duongdangkhoa010920@gmail.com",
    "role": "Passenger",
    "walletBalance": 60000
  }
}
```

**Checkout**

```http
POST /api/v1/cart/checkout
Authorization: Bearer <jwt>
{ "stationName": "erfc" }
```

```json
{
  "id": "3d72f98d-4ea7-4ed1-b2b8-18f7feedef90",
  "stationName": "erfc",
  "status": "Pending",
  "totalAmount": 25000.00,
  "createdAt": "2026-12-02T08:58:53",
  "items": [
    { "foodId": "c138d59f-...", "foodName": "Masala Chai", "quantity": 1, "unitPrice": 25000.00 }
  ]
}
```

Lỗi thiếu tiền:

```json
{
  "type": "https://httpstatuses.com/400",
  "title": "Bad Request",
  "status": 400,
  "detail": "Số dư ví không đủ để thanh toán."
}
```

**Nạp ví QR**

```http
POST /api/v1/wallet/topup/qr/start
{ "amount": 100000 }
```

```json
{
  "challengeId": "f752d11a-a62c-4311-b5dd-2930a5d1a36f",
  "amount": 100000,
  "qrPayload": "RAILBITE|TOPUP|f752d11a-a62c-4311-b5dd-2930a5d1a36f|100000",
  "expiresAt": "2026-12-02T08:08:49.5573405Z"
}
```

```http
POST /api/v1/wallet/topup/qr/f752d11a-a62c-4311-b5dd-2930a5d1a36f/confirm
```

```json
{ "id": "dd5b531c-...", "balance": 100000.00 }
```

**Xác nhận đơn**

```http
POST /api/v1/restaurant/orders/3d72f98d-4ea7-4ed1-b2b8-18f7feedef90/confirm
Authorization: Bearer <restaurant-jwt>
```

→ 200 với `status: "Approved"`; nếu sai trạng thái → 400 `"Đơn hàng không ở trạng thái chờ xác nhận."`

**Phân công giao hàng**

```http
POST /api/v1/deliveries/assign
{ "orderId": "3d72f98d-...", "deliveryPersonId": "4d25bf51-..." }
```

→ `orderStatus: "OutForDelivery"`. Lỗi nếu đơn chưa Approved:

```json
{ "status": 400, "detail": "Đơn hàng phải được xác nhận trước khi phân công giao hàng." }
```

**Shipper cập nhật kết quả**

```http
PATCH /api/v1/deliveries/41e6e44b-.../status
{ "status": "Delivered" }
```

→ `orderStatus: "Delivered"`, `deliveredAt` có giá trị. Nếu `"DeliveryFailed"` lần 2 → `orderStatus: "Cancelled"`.

**Tạo ga dừng**

```http
POST /api/v1/trains/{trainId}/stops
{
  "stationName": "Ga Test",
  "stopOrder": 2,
  "arrivalTime": "2026-12-05T09:40:00",
  "departureTime": "2026-12-05T09:48:00",
  "isDeliveryAvailable": true
}
```

- Nếu thời gian quá khứ → 400 `"Giờ dừng không được ở quá khứ."`
- Trùng thứ tự → 409 `"Stop order 2 already exists for this train."`

---

## 5. Giải thuật và logic

> Mỗi giải thuật gồm: **mục tiêu → ý tưởng → pseudo-code → độ phức tạp → edge cases → file tham chiếu**.
> Ký hiệu: `n` = số dòng trong giỏ/đơn; `k` = số bản ghi bị ảnh hưởng.

### A1. Gộp món khi thêm vào giỏ (add-to-cart merge)

**Mục tiêu**: mỗi món chỉ có một dòng trong giỏ; thêm lại thì cộng dồn số lượng; luôn dùng giá hiện tại.

```
addItem(passengerId, foodId, qty):
    validate 1 <= qty <= 99
    BEGIN TRANSACTION Serializable
    cart   = load cart (include items + food)  // 404 nếu chưa có
    food   = food WHERE id=foodId AND IsAvailable AND category.IsActive  // 400 nếu không
    item   = cart.items.firstWhere(foodId)
    if item == null:
        item = new CartItem(foodId, qty, unitPrice=food.price)
        cart.items.add(item)
    else:
        validate 1 <= item.qty + qty <= 99
        item.qty += qty
        item.unitPrice = food.price        // cập nhật giá mới
    save; COMMIT
    return CartDto(total = Σ qty×unitPrice)
```

- **Độ phức tạp**: O(n) để tải/tính tổng; ghi DB O(1) dòng (hoặc 1 insert). Tìm item là O(n) trên list đã nạp.
- **Vì sao Serializable**: hai request "thêm" đồng thời có thể cùng đọc `qty=90`, cùng ghi `91` → mất một lần cộng (lost update). Serializable buộc tuần tự hoá.
- **Vì sao cập nhật `UnitPrice`**: giá món có thể đã đổi; giỏ luôn phản ánh giá hiện tại cho tới khi checkout (khi đó snapshot vào `OrderItems`).
- **Edge cases**: món bị ngừng bán giữa chừng → 400; vượt 99 → 400; giỏ/ví chưa tồn tại (dữ liệu cũ) → 404.
- **Ref**: `CartWalletService.AddAsync` (`src/Railbite.Infrastructure/CartWallet/CartWalletService.cs:34-51`), `ValidateQuantity` (`:26-29`), `AvailableFood` (`:30-32`).

### A2. Checkout — trừ ví và tạo đơn trong một transaction

**Mục tiêu**: đơn và ví luôn nhất quán; không trừ tiền mà không có đơn, không tạo đơn mà không trừ tiền.

```
checkout(passengerId, stationName):
    if stationName blank: 400
    BEGIN TRANSACTION Serializable
    cart = load cart with items+food; if empty: 400
    if any item.food.restaurantId == null: 400
    restaurantIds = distinct(item.food.restaurantId)
    if restaurantIds.count != 1: 400 "nhiều quán"
    total = Σ item.qty × item.unitPrice
    wallet = load wallet; if wallet.balance < total: 400 "không đủ"
    wallet.balance -= total
    insert Transaction(Debit, total, "Thanh toán đơn hàng")
    ticketId = latest Ticket of passenger (nullable)
    now = UtcNow
    order = Order(
        number = "ORD-" + now:yyyyMMddHHmmss + "-" + random4Hex,
        passenger, ticketId?, restaurantId, status=Pending,
        total, deliveryAddress=stationName,
        items = snapshot(item.food.name, item.unitPrice, item.qty))
    insert Order(+Items)
    delete all CartItems; cart.items.clear()
    COMMIT
    return PlacedOrderDto
```

- **Thứ tự validate** quan trọng: kiểm tra rẻ/không ghi trước (ga, giỏ, quán), rồi mới đọc ví và ghi.
- **Snapshot**: `OrderItems.FoodName/UnitPrice` giữ giá lúc đặt; sau này đổi giá món không ảnh hưởng đơn cũ.
- **Độ phức tạp**: O(n) tính tổng + O(n) insert items; một transaction.
- **Rollback**: nếu bất kỳ bước nào throw, `await using` transaction dispose → rollback toàn bộ (ví/đơn/giỏ không đổi).
- **Edge cases**: giỏ trộn quán → 400; tổng vượt số dư → 400; món có `RestaurantId` null (dữ liệu lỗi) → 400; ticket không có vẫn tạo đơn (TicketId null).
- **Ref**: `CartWalletService.CheckoutAsync` (`:103-153`).

### A3. Sinh mã đơn `OrderNumber`

```
OrderNumber = "ORD-" + now.ToString("yyyyMMddHHmmss") + "-" + Guid.NewGuid()[..4].ToUpper()
// ví dụ: ORD-20261202160953-16A9
```

- **Ý tưởng**: tiền tố dễ đọc + thời gian + 4 ký tự hex ngẫu nhiên để giảm trùng.
- **Xác suất trùng**: trong cùng 1 giây có 16⁴ = 65.536 khả năng; với lưu lượng nhỏ gần như không trùng, nhưng **unique index `OrderNumber`** là chốt chặn cuối.
- **Hạn chế**: không có vòng retry nếu trùng (hiếm); có thể cải tiến: bắt `DbUpdateException` unique → sinh lại.
- **Độ phức tạp**: O(1).
- **Ref**: `CartWalletService.cs:130`.

### A4. Challenge QR nạp ví (in-memory TTL, one-time)

**Mục tiêu**: mỗi lần nạp tạo một "phiên QR" ngắn hạn, chỉ xác nhận được một lần, đúng chủ ví.

**Cấu trúc**: `TopUpChallengeStore` giữ `ConcurrentDictionary<Guid, Challenge>`; `Challenge(Id, PassengerId, Amount, ExpiresAt, Consumed)`; hạn 5 phút.

```
Create(passengerId, amount):
    Cleanup()                       // xoá item hết hạn/đã dùng
    c = Challenge(newGuid, passengerId, amount, now+5m, consumed=false)
    dict[c.id] = c
    return c

Find(id):
    c = dict.get(id)
    if c == null or c.consumed or c.expires <= now: return null
    return c

Consume(id):
    c = dict.get(id); if c != null: dict[id] = c with consumed=true

Cleanup():
    for each (id,c) in dict:
        if c.consumed or c.expires <= now: dict.remove(id)
```

- **Vì sao GUID**: không cần sinh mã ngẫu nhiên bảo mật riêng; 128-bit đủ tránh đoán.
- **One-time**: `Consume` trước khi cộng tiền; gọi lại lần 2 → `Find` trả null → 400.
- **TTL**: 5 phút chặn dùng lại QR cũ.
- **Độ phức tạp**: Create/Find/Consume trung bình O(1); Cleanup O(n) mỗi lần Create (n nhỏ; có thể tối ưu bằng timer).
- **Hạn chế quan trọng**: lưu **in-memory** → restart API mất challenge đang chờ; không dùng được khi chạy nhiều instance; muốn production phải lưu DB/Redis + khoá idempotent.
- **Ref**: `src/Railbite.Infrastructure/CartWallet/TopUpChallengeStore.cs:5-52`; `CartWalletService.StartQrTopUpAsync` (`:82-92`), `ConfirmQrTopUpAsync` (`:94-101`).

### A5. Máy trạng thái đơn hàng & đếm giao thất bại

**Bảng chuyển trạng thái**:

| Từ | Hành động | Vai trò | Đến |
|---|---|---|---|
| Pending | Xác nhận | Quán | Approved |
| Approved | Phân công | Quán | OutForDelivery |
| OutForDelivery | Giao thành công | Shipper | Delivered |
| OutForDelivery | Giao thất bại (lần 1) | Shipper | DeliveryFailed |
| DeliveryFailed | Phân công lại | Quán | OutForDelivery |
| DeliveryFailed | Giao thất bại (lần 2) | Shipper | **Cancelled** |
| Delivered/Cancelled | Quá 10 ngày | Hệ thống | (xoá) |

**Xác nhận** (`OrderService.ConfirmAsync:31-46`):

```
if order.status != Pending: 400
order.status = Approved; order.updatedAt = now
```

**Phân công / phân công lại** (`DeliveryService.AssignAsync:20-90`):

```
if order.status not in {Approved, DeliveryFailed}: 400
if order.delivery != null and order.status != DeliveryFailed: 409
if shipper inactive: 400
if order.delivery != null:            // phân công lại
    delivery = order.delivery
    delivery.deliveryPersonId = new; delivery.assignedAt = now
    delivery.pickedUpAt = null; delivery.deliveredAt = null
    // GIỮ NGUYÊN FailedAttempts
else:
    delivery = new Delivery(order, shipper, assignedAt=now)
order.deliveryPersonId = shipper; order.status = OutForDelivery
```

- **Vì sao tái dùng Delivery**: DB có **unique index `OrderId`** trên `Deliveries` → mỗi đơn chỉ một dòng giao. Tái dùng tránh phải xoá/tạo (và tránh mất lịch sử đếm lỗi).
- **Cập nhật trạng thái giao** (`DeliveryService.UpdateStatusAsync:120-...`):

```
if request.status == Delivered:
    delivery.pickedUpAt ??= now; delivery.deliveredAt = now
    order.status = Delivered
else if request.status == DeliveryFailed:
    delivery.failedAttempts += 1
    order.status = (failedAttempts >= 2) ? Cancelled : DeliveryFailed
else if request.status == OutForDelivery:
    delivery.pickedUpAt ??= now; order.status = OutForDelivery
else: 400
order.updatedAt = now
```

- **Edge cases**: shipper không được phân công → 400; đơn đã hủy/giao xong → không còn nút; hai request đồng thời cập nhật → **chưa có concurrency token** nên "last write wins" (điểm cần cải tiến nếu chạy thật).
- **Ref**: `src/Railbite.Infrastructure/Deliveries/DeliveryService.cs:20-90,120-160`.

### A6. Dọn dẹp đơn theo thời gian (retention 10 ngày)

```
cutoff = UtcNow - 10 days
rows = Orders WHERE Status IN (Delivered, Cancelled) AND UpdatedAt < cutoff
RemoveRange(rows)   // cascade OrderItems + Delivery
SaveChanges()
```

- **Vì sao dùng `UpdatedAt`**: đây là thời điểm đơn chuyển trạng thái cuối (giao xong hoặc bị huỷ), không phải lúc tạo.
- **Lịch chạy**: `BackgroundService` chạy ngay khi app start, sau đó `Delay(12h)` (`OrderCleanupService.cs:17-45`) → thời gian tồn tại tối đa ~10 ngày 12 giờ.
- **Cascade**: `OrderItems` và `Deliveries` xoá theo; `Transactions` **không** bị xoá (lịch sử tiền vẫn còn).
- **Độ phức tạp**: O(k) bản ghi bị xoá; không cần phân trang do quy mô nhỏ.
- **Rủi ro**: lỗi cấu hình `UpdatedAt` (ví dụ cập nhật nhầm) có thể xoá sớm; nên log số bản ghi (đã có).
- **Ref**: `src/Railbite.Infrastructure/Orders/OrderService.cs:48-58`, `src/Railbite.Api/Services/OrderCleanupService.cs`.

### A7. Validate thời gian ga dừng

**Mục tiêu**: không cho tạo/đổi ga dừng về quá khứ, nhưng vẫn sửa được tên/thứ tự của ga cũ đã qua.

```
Ghép ngày (dd/MM/yyyy) + giờ (HH:mm) → DateTime dt
_Nếu tạo mới_: dt < now → lỗi
_Nếu sửa_: nếu dt == existing dt → hợp lệ (giữ nguyên)
           ngược lại nếu dt < now → lỗi
```

- **Date picker**: `firstDate = today` chặn chọn ngày cũ; `initialDate` bị kẹp vào [today, 2100] để không lỗi khi sửa ga cũ.
- **So sánh**: `DateTime.tryParse(existingIso)` để biết giá trị cũ; `value == existing` là so sánh ticks (bỏ qua Kind).
- **Backend song song**: `EnsureNotPast` (`TrainService.cs:245`) cho create; với update chỉ kiểm tra khi `request.time != stop.time` (`:172-206`).
- **Edge cases**: GUI chọn giờ có giây = 0, dữ liệu lưu không giây; múi giờ client/server khác nhau có thể lệch biên; nếu cần chính xác nên dùng UTC hoặc offset.
- **Ref**: `app/lib/features/admin/screens/admin_screen.dart` — `_stopValidationError` (`:428`), `_combinedDate` (`:461`), `_pastTimeError` (`:468`), `pickDate` (`:...)`; backend `TrainService.cs:134-206,245`.

### A8. Xử lý thời gian UTC ↔ giờ máy

**Hiện trạng**:

- Server lưu `DateTime.UtcNow` cho Order/Transaction/Delivery (`CreatedAt`, `UpdatedAt`, `DeliveredAt`…).
- Khi serialize, `datetime2` (Kind=Unspecified) thường thành chuỗi **không có `Z`**, ví dụ `"2026-12-02T09:01:35"`.
- Flutter coi chuỗi không `Z` là **UTC** rồi đổi sang giờ máy:

```
parseUtc(raw):
    d = DateTime.tryParse(raw)
    if d.isUtc: return d.toLocal()
    return DateTime.utc(d.y,d.m,d.d,d.h,d.min,d.s).toLocal()
```

- **Ngoại lệ có chủ đích**: `TrainStop.ArrivalTime/DepartureTime` là **giờ địa phương tại ga** (không chuyển múi giờ); hiển thị nguyên giá trị.
- **Hệ quả cần biết**: lọc "hôm nay" phía client dùng ngày máy; nếu người dùng khác múi giờ với server, một đơn có thể rơi vào Daily của ngày khác. Muốn chuẩn: server trả kèm `Z`/offset hoặc tính Daily ở server.
- **Ref**: `_parseUtc` trong `app/lib/features/restaurant/models/restaurant_order.dart`, `cart/models/cart.dart`, `wallet/models/wallet.dart`; `TrainStop.timeLabel` (`home/models/train.dart`).

### A9. Định dạng tiền VND

```
formatVnd(value):
    rounded = round(value)                 // VNĐ không dùng phần lẻ
    s = abs(rounded).toString()
    grouped = s.replaceAll(Regex(r'\B(?=(\d{3})+(?!\d))'), '.')
    return (rounded<0 ? '-' : '') + grouped + ' VNĐ'
```

- Regex chèn dấu `.` mỗi 3 chữ số từ phải sang (lookahead nhóm 3).
- **Ví dụ**: `220000` → `220.000 VNĐ`; `0` → `0 VNĐ`; `-1500` → `-1.500 VNĐ`.
- **Độ phức tạp**: O(số chữ số).
- **Ref**: `app/lib/core/utils/currency.dart`.

### A10. Lọc trạng thái phía client

- **Restaurant Pending**: `status ∉ {Delivered, Cancelled, Rejected}` → gồm Pending, Approved, Preparing, OutForDelivery, DeliveryFailed (`restaurant_order.dart` `isPending`).
- **Daily**: `status == Delivered` và `updatedAt` (đã đổi local) cùng ngày với `DateTime.now()` (`isCompletedToday`).
- **Shipper**:
  - Đang giao = `OutForDelivery`
  - Giao thất bại = `DeliveryFailed`
  - Giao thành công = `Delivered`
- **Pitfall**: phụ thuộc chuỗi trạng thái và đồng hồ máy; nếu backend đổi enum phải cập nhật mapping; nên có test cho các hàm lọc.

### A11. Tìm kiếm món phía backend

```
GET /foods?search=term&categoryId=...
query = Foods WHERE IsAvailable AND category active
if categoryId: query = query.Where(categoryId)
if search: query = query.Where(name.Contains(term) || description.Contains(term))
order by name
```

- EF dịch `Contains` thành `LIKE '%term%'` (tham số hoá, chống SQL injection).
- **Không dùng index cho `%term%`** (leading wildcard) → quét bảng; với dữ liệu nhỏ chấp nhận được. Muốn nhanh: full-text search hoặc index chuyên dụng.
- Không phân trang; danh sách nhỏ. Nên bổ sung `skip/take` khi dữ liệu lớn.
- **Phân biệt hoa/thường** phụ thuộc collation SQL Server; tiếng Việt có dấu phụ thuộc collation/Unicode.
- **Ref**: `FoodService.GetFoodsAsync` (`src/Railbite.Infrastructure/Foods/FoodService.cs:16-23`).

### A12. Upload ảnh món

```
uploadImage(file):
    if file null/empty → 400 "Chưa chọn tệp ảnh."
    if file.size > 5MB → 400 "Ảnh tối đa 5MB."
    ext = lowercase(extension)
    if ext not in {jpg,jpeg,png,webp} → 400
    filename = GUID + ext                 // chống trùng & path traversal
    write stream to wwwroot/uploads/filename
    return "/uploads/filename"
```

- Tên file sinh GUID → không tin tên gốc của client; tránh ghi đè/duyệt thư mục.
- Static files phục vụ `/uploads/*` (`Program.cs:91`).
- **Hạn chế**: ảnh cũ không bị xoá khi đổi/xoá món (file mồ côi); không kiểm tra nội dung thật (chỉ đuôi file); giới hạn request 10MB, file 5MB.
- **Ref**: `RestaurantFoodsController.UploadImage` (`src/Railbite.Api/Controllers/RestaurantFoodsController.cs:19-38`).

### A13. Băm & kiểm tra mật khẩu (BCrypt)

```
hash(pwd)   = BCrypt.HashPassword(pwd)      // salt ngẫu nhiên + cost
verify(pwd, hash) = BCrypt.Verify(pwd, hash)
```

- Cùng một mật khẩu → hash khác nhau mỗi lần (salt), nên không thể so sánh chuỗi.
- Cost làm chậm có chủ đích → chống brute-force; đổi cost khi cần cân bằng hiệu năng.
- **Đổi mật khẩu** (`AuthService.ChangePasswordAsync:166-183`): cấm tài khoản Google (không có PasswordHash), kiểm tra mật khẩu hiện tại, không cho trùng mật khẩu cũ.
- **Tài khoản giao hàng**: tạo/reset đều hash (`DeliveryPersonService.cs:29-51,77-85`).
- Gợi ý học: tìm hiểu BCrypt vs Argon2/PBKDF2, pepper, chính sách độ mạnh mật khẩu.

### A14. Cấp & kiểm JWT

**Cấp** (`TokenService.CreateToken:19-50`):

```
claims = { nameid=user.Id, name, email, role=user.Role, jti=guid }
expires = UtcNow + ExpiryHours (default 12)
sign = HMAC-SHA256(header.payload, Jwt:Key)
```

**Kiểm** (`Program.cs:47-61`): validate issuer, audience, lifetime, signing key.

- Role claim được dùng bởi `[Authorize(Roles=...)]`.
- Token lưu ở client (SharedPreferences) và gắn vào header `Authorization`.
- **Hạn chế**: không có refresh token/revocation; token bị lộ dùng được tới khi hết hạn; `jti` hiện chưa dùng để thu hồi/blacklist.
- Khóa `Jwt:Key` phải ≥ 32 ký tự (HS256) và lưu user-secrets.

### A15. Tiền, decimal và giới hạn số dư

- Dùng `decimal` (không dùng `double`) để tránh sai số nhị phân.
- Quy ước: giá món `decimal(10,2)`, tổng đơn/số dư `decimal(18,2)`.
- Validate: giá > 0, ≤ 99.999.999,99 và `decimal.Round(x,2) == x`; tiền nạp 10.000–10.000.000 và tròn 2 chữ số.
- **Chống tràn số dư** trong `CreditAsync`:

```
if wallet.balance > 9_999_999_999_999_999.99 - amount: 400 "Balance limit exceeded."
```

- Tổng giỏ/đơn = `Σ quantity × unitPrice` (cùng decimal).
- **Ref**: `FoodService.Apply` (`:30-36`), `CartWalletService.ValidateTopUpAmount`, `CreditAsync` (`CartWalletService.cs:172-188`).

### A16. Xoá món có kiểm tra ràng buộc

```
deleteFood(restaurantId, foodId):
    food = food WHERE id AND restaurantId        // 404 nếu không thuộc quán
    if exists OrderItems WHERE FoodId == foodId: 409 "món đã có trong đơn hàng"
    cartItems = CartItems WHERE FoodId == foodId
    RemoveRange(cartItems)                       // dọn giỏ mọi khách
    Remove(food)
    SaveChanges()                                // 1 transaction ngầm
```

- Giữ lịch sử đơn: `OrderItems` có FK tới `Food` (NoAction) nên chặn xoá; tên/giá món trong đơn là snapshot.
- Xoá món khỏi giỏ tránh giỏ trỏ tới món không tồn tại.
- **Độ phức tạp**: O(k) với k = số dòng giỏ của món.
- **Ref**: `FoodService.DeleteAsync` (`src/Railbite.Infrastructure/Foods/FoodService.cs:54-66`).

### A17. Nhóm đơn shipper, auto-refresh và xoá cache

- **Nhóm** (client): `OutForDelivery` → Đang giao; `DeliveryFailed` → Giao thất bại; `Delivered` → tab Giao thành công; `Cancelled` không hiển thị.
- **Cập nhật tại chỗ**: sau PATCH, provider thay item tương ứng trong danh sách → `notifyListeners` → thẻ tự đổi nhóm/tab (`DeliveryProvider.updateStatus:102-127`).
- **Tự làm mới khi mở tab**: `RestaurantShell.onDestinationSelected` gọi `refreshCurrentDelivery()` khi chọn tab Giao hàng (tránh thẻ cũ "Đang giao hàng" sau khi shipper đã giao).
- **Xoá cache khi logout**: listener `main.dart:55-60` gọi `DeliveryProvider.clear()`/`OrdersProvider.clear()`.
- **Vì sao cần**: provider là singleton toàn app; nếu không xoá, đổi tài khoản sẽ thấy dữ liệu của phiên trước.
- **Ref**: `delivery_screen.dart:203-310`, `restaurant_shell.dart`, `delivery_provider.dart:52-75`, `orders_provider.dart:49-54`.

### A18. Chiến lược index

| Index | Bảng | Mục đích |
|---|---|---|
| Unique `Email` | Users | Chống trùng đăng nhập/định danh |
| Unique `GoogleSubject` (filtered) | Users | Một tài khoản Google ↔ một user |
| Unique `(TrainId, StopOrder)` | TrainStops | Không trùng thứ tự ga trong tàu |
| Unique `TrainNumber` | Trains | Không trùng số hiệu tàu |
| Unique `OrderNumber` | Orders | Mã đơn duy nhất |
| Unique `OrderId` | Deliveries | Mỗi đơn tối đa một delivery |
| Unique `PassengerId` | Carts, Wallets | 1–1 với hành khách |
| Index `PnrNumber` | Tickets | Tra cứu vé |
| Index `Name` | Foods | Tìm theo tên |
| Index `Category.Name` (unique) | Categories | Danh mục duy nhất |

- Unique index = ràng buộc nghiệp vụ + tăng tốc tra cứu; đánh đổi: ghi chậm hơn, cần xử lý lỗi unique (409).
- Các truy vấn danh sách (`ORDER BY CreatedAt DESC`) hiện chưa có index riêng; thêm khi dữ liệu lớn.

### A19. Phân tích race condition & tính nhất quán

- **Thêm giỏ đồng thời**: giải quyết bằng Serializable + đọc/ghi trong cùng transaction (A1).
- **Thanh toán đồng thời** (double-click): Serializable + kiểm tra số dư trong transaction; request thứ hai thấy giỏ đã trống → 400, không trừ tiền lần 2.
- **Xác nhận đơn đồng thời**: chỉ chuyển khi `Pending`; hai request cùng lúc có thể cùng qua kiểm tra (chưa có concurrency token) → lần ghi sau thắng; không gây hậu quả tiền nhưng nên thêm `RowVersion`.
- **Giao thất bại đồng thời**: `FailedAttempts` tăng tuần tự nếu tuần tự hoá; nếu hai PATCH đồng thời, có thể đếm thiếu → nên dùng transaction + khoá dòng hoặc concurrency token.
- **Chống trùng dữ liệu**: unique index là chốt chặn cuối; service nên map `DbUpdateException` thành 409.
- **Deadlock**: Serializable có thể gây deadlock khi nhiều giao dịch chồng lấn; production nên thêm retry với backoff.

### A20. Middleware xử lý lỗi & Problem Details

```
try: next(context)
catch AppException ex:  status = ex.StatusCode; detail = ex.Message
catch Exception ex:     status = 500; log; detail = "An unexpected error occurred."
write application/problem+json { type, title, status, detail }
```

- `AppException` con: `AppValidationException` (400), `UnauthorizedException` (401), `NotFoundException` (404), `ConflictException` (409), `ServiceUnavailableException` (503).
- Không trả stack trace/chi tiết nội bộ cho client; log đầy đủ ở server.
- **Ref**: `src/Railbite.Api/Middleware/ExceptionHandlingMiddleware.cs:16-56`, các exception trong `Application/Common/Exceptions`.

### Bảng tổng hợp độ phức tạp

| Giải thuật | Thời gian | Ghi chú |
|---|---|---|
| A1 thêm giỏ | O(n) | n dòng giỏ; 1 transaction |
| A2 checkout | O(n) | n dòng giỏ; 1 transaction |
| A3 mã đơn | O(1) | unique index chốt chặn |
| A4 QR challenge | O(1) TB, O(m) cleanup | m challenge đang lưu |
| A5 state machine | O(1) | kiểm tra + cập nhật |
| A6 purge | O(k) | k đơn hết hạn |
| A7 validate giờ | O(1) | parse + so sánh |
| A9 format tiền | O(d) | d chữ số |
| A10 lọc trạng thái | O(n) | n đơn |
| A11 tìm kiếm | O(N) quét bảng | LIKE leading wildcard |
| A12 upload | O(size) | ghi file |
| A13 BCrypt | O(cost) | cố ý chậm |
| A16 xoá món | O(k) | k dòng giỏ |
| A17 nhóm đơn | O(n) | n delivery |

---

## 6. Học nhanh — thuật ngữ, câu hỏi, bài tập

### 6.1. Bảng thuật ngữ mở rộng

| Thuật ngữ | Giải thích ngắn |
|---|---|
| **Middleware** | Thành phần xử lý request theo chuỗi trong ASP.NET Core |
| **DI / IoC** | Tiêm phụ thuộc; container tạo và quản lý vòng đời service |
| **Scoped / Singleton / Transient** | Vòng đời service theo request / toàn app / mỗi lần resolve |
| **DTO** | Đối tượng truyền dữ liệu giữa API và client |
| **Change tracking** | EF theo dõi entity đã nạp để sinh UPDATE khi SaveChanges |
| **AsNoTracking** | Không theo dõi → nhanh hơn cho truy vấn chỉ đọc |
| **TPT** | Mỗi lớp trong cây kế thừa một bảng riêng |
| **Migration** | File C# mô tả thay đổi schema, áp tuần tự vào DB |
| **Isolation Serializable** | Mức cô lập mạnh nhất, tuần tự hoá giao dịch chồng lấn |
| **Idempotent** | Gọi lặp vẫn cho cùng kết quả (ví dụ confirm chỉ khi Pending) |
| **Snapshot** | Bản sao dữ liệu tại thời điểm (tên/giá món trong OrderItems) |
| **TTL** | Thời gian sống của dữ liệu tạm (challenge QR 5 phút) |
| **Bearer token** | Token gửi kèm header `Authorization: Bearer …` |
| **Claim** | Cặp key-value trong JWT (id, role, email…) |
| **Problem Details** | Định dạng lỗi JSON chuẩn (`type/title/status/detail`) |
| **StatefulShellRoute** | Route shell giữ state từng nhánh tab (go_router) |
| **ChangeNotifier/Provider** | Cơ chế state + thông báo rebuild trong Flutter |

### 6.2. Câu hỏi tự kiểm tra (gợi ý trả lời trong code)

1. Vì sao `CartWalletService.AddAsync` dùng `IsolationLevel.Serializable`? Nếu bỏ điều này, chuyện gì xảy ra khi 2 request cùng thêm 1 món?
2. Tại sao `OrderItems` lưu `FoodName` và `UnitPrice` thay vì chỉ `FoodId`? Liên hệ với A16.
3. Vì sao `Deliveries` có unique index trên `OrderId`, và việc phân công lại tái dùng dòng cũ thay vì tạo mới?
4. Khi nào đơn chuyển `Cancelled`? Trạng thái này được tạo ở đâu trong code?
5. Vì sao challenge QR lưu in-memory là hạn chế? Thiết kế lại thế nào nếu chạy nhiều instance API?
6. `Theo em, vì sao `UpdateStopAsync` chỉ validate thời gian khi giá trị thay đổi?
7. Tại sao Flutter phải giả định chuỗi thời gian không có `Z` là UTC? Nếu giả định sai thì Daily tab bị ảnh hưởng thế nào?
8. Tại sao logout phải xoá cache `DeliveryProvider`/`OrdersProvider`?
9. Vì sao `FoodService.DeleteAsync` không xoá `OrderItems` liên quan?
10. Sự khác nhau giữa 401 và 403 trong dự án được thể hiện ở đâu?
11. Vì sao nên dùng `decimal` cho tiền? `double` gây lỗi gì?
12. Vì sao JWT không có refresh token lại là hạn chế khi vận hành thực tế?

### 6.3. Bài tập mở rộng (nâng cấp dự án)

1. **Phân trang** danh sách món/đơn (`skip/take`, index phù hợp).
2. **Refresh token** + thu hồi token (bảng session/blacklist `jti`).
3. **QR thật**: sinh VietQR/URL thanh toán, webhook xác nhận thay vì nút "Tôi đã thanh toán".
4. **Tách đơn nhiều quán**: tạo nhiều Order theo `RestaurantId` và trừ ví một lần.
5. **Idempotency key** cho checkout/nạp tiền để chống double-submit.
6. **Concurrency token (`RowVersion`)** cho `Order`/`Delivery` tránh last-write-wins.
7. **Lưu challenge QR vào DB/Redis** + cleanup job.
8. **Unit/integration test backend** (xUnit + InMemory/SQL container) cho các service.
9. **Thông báo đẩy** (Firebase) + polling → realtime trạng thái đơn.
10. **Upload ảnh an toàn**: kiểm tra magic bytes, resize, xoá file mồ côi.

### 6.4. Bản đồ file quan trọng

| File | Nội dung | Dòng đáng chú ý |
|---|---|---|
| `src/Railbite.Api/Program.cs` | DI, JWT, pipeline, hosted service | 27-42, 47-61, 77-95 |
| `src/Railbite.Api/Auth/TokenService.cs` | Sinh JWT/claims | 19-50 |
| `src/Railbite.Infrastructure/Auth/AuthService.cs` | Google login, login, profile, đổi mật khẩu | 29-100, 102-127, 153-183 |
| `src/Railbite.Infrastructure/CartWallet/CartWalletService.cs` | Giỏ, ví, QR, checkout, lịch sử | 34-74, 82-101, 103-153, 176-195 |
| `src/Railbite.Infrastructure/CartWallet/TopUpChallengeStore.cs` | Challenge TTL in-memory | 5-52 |
| `src/Railbite.Infrastructure/Orders/OrderService.cs` | Danh sách/xác nhận/purge đơn | 17-58 |
| `src/Railbite.Infrastructure/Deliveries/DeliveryService.cs` | Phân công/phân công lại/cập nhật giao | 20-90, 120-160 |
| `src/Railbite.Infrastructure/Foods/FoodService.cs` | CRUD món, validate, xoá có ràng buộc | 16-66 |
| `src/Railbite.Infrastructure/Trains/TrainService.cs` | CRUD tàu/ga, validate thời gian | 134-206, 245 |
| `src/Railbite.Infrastructure/DeliveryAccounts/DeliveryPersonService.cs` | Tài khoản giao hàng | 29-95 |
| `src/Railbite.Api/Middleware/ExceptionHandlingMiddleware.cs` | Map lỗi → problem+json | 16-56 |
| `src/Railbite.Api/Services/OrderCleanupService.cs` | Background purge | 17-45 |
| `src/Railbite.Infrastructure/Persistence/Configurations/*` | Fluent API, index, ràng buộc | — |
| `src/Railbite.Infrastructure/Persistence/Migrations/*` | Lịch sử schema | — |
| `app/lib/core/network/api_client.dart` | Dio + Bearer | 8-22 |
| `app/lib/core/router/app_router.dart` | Route, shell, guard role | 18-160 |
| `app/lib/features/auth/state/auth_provider.dart` | Bootstrap/login/logout/refresh | 37-123, 149-158 |
| `app/lib/features/cart/state/cart_provider.dart` | Giỏ, ga, checkout, reorder | 30-143 |
| `app/lib/features/cart/screens/cart_screen.dart` | UI giỏ, thanh toán, đơn đã đặt | 57-148, 218-264 |
| `app/lib/features/delivery/state/delivery_provider.dart` | Danh sách giao, cập nhật, clear | 22-135 |
| `app/lib/features/delivery/screens/delivery_screen.dart` | Tab shipper, nhóm đơn, nút giao | 35-135, 203-310 |
| `app/lib/features/wallet/state/wallet_provider.dart` | Nạp ví QR, lịch sử | 17-54 |
| `app/lib/features/admin/screens/admin_screen.dart` | UI tàu/ga, validate thời gian | 104-327, 428-475, 489+ |

---

## 7. Phụ lục

### 7.1. Endpoint theo nhóm

| Nhóm | Method + Path | Role |
|---|---|---|
| Auth | `POST /auth/google`, `POST /auth/login`, `GET /auth/profile`, `POST /auth/change-password` | Ẩn danh/đã đăng nhập |
| Trains | `GET/POST /trains`; `GET/PUT/DELETE /trains/{id}`; `GET/POST /trains/{id}/stops`; `PUT/DELETE /trains/{id}/stops/{stopId}`; `GET /availability…` | Hỗn hợp |
| Catalog | `GET /categories`, `GET /foods`, `GET /foods/{id}` | Công khai |
| Quán – món | `GET/POST /restaurant/foods`; `POST /restaurant/foods/upload-image`; `PUT/DELETE /restaurant/foods/{id}`; `POST /restaurant/foods/{id}/activate|deactivate` | Restaurant |
| Cart | `GET /cart`; `POST /cart/items`; `PUT/DELETE /cart/items/{id}`; `DELETE /cart/items`; `POST /cart/checkout`; `GET /cart/placed-orders` | Passenger |
| Wallet | `GET /wallet`; `GET /wallet/transactions`; `POST /wallet/topup/qr/start`; `POST /wallet/topup/qr/{id}/confirm` | Passenger |
| Đơn quán | `GET /restaurant/orders`; `POST /restaurant/orders/{id}/confirm` | Restaurant |
| Deliveries | `POST /deliveries/assign`; `GET /deliveries/by-order/{orderId}`; `GET /deliveries/my`; `PATCH /deliveries/{id}/status` | Restaurant / DeliveryPerson |
| Tài khoản giao | `GET/POST /restaurant/delivery-persons`; `PUT /{id}`; `POST /{id}/reset-password|deactivate|activate` | Restaurant |

### 7.2. Bảng trạng thái đơn

| Trạng thái | Nhãn UI | Vai trò tạo | Ghi chú |
|---|---|---|---|
| Pending | Chờ xác nhận | Checkout | Đơn mới |
| Approved | Đã xác nhận | Quán | Sẵn sàng phân công |
| OutForDelivery | Đang giao hàng | Quán (assign) | Có Delivery active |
| DeliveryFailed | Giao thất bại | Shipper | FailedAttempts = 1 |
| Delivered | Giao hàng thành công | Shipper | Bị purge sau 10 ngày |
| Cancelled | Đã hủy | Hệ thống (fail lần 2) | Bị purge sau 10 ngày |
| Rejected/Preparing | (dự phòng) | — | Chưa dùng trong luồng hiện tại |

### 7.3. Lịch sử migration

| Migration | Nội dung |
|---|---|
| `20261125125418_InitialCreate` | Tạo schema ban đầu (Users/Passengers/…/Orders/Deliveries) |
| `20261127124849_AddGoogleAuth` | Thêm `GoogleSubject` cho Passenger |
| `20261202030153_AddTrainStopDateTime` | `TrainStop` chuyển `TimeSpan` → `DateTime`; cập nhật dữ liệu |
| `20261202074949_AddPlacedOrders` | Bảng trung gian đơn đặt món (đã bỏ ở bước sau) |
| `20261202084306_CheckoutCreatesOrders` | Cho `Order.TicketId` nullable; bỏ bảng PlacedOrders |
| `20261202094230_AddDeliveryFailedAttempts` | Thêm `Deliveries.FailedAttempts` |

### 7.4. Tài khoản seed

| Vai trò | Email | Ghi chú |
|---|---|---|
| Restaurant | `restaurant@railbite.local` | Mật khẩu lấy từ user-secrets `Seed:Password` |
| DeliveryPerson | `delivery@railbite.local` | Mật khẩu lấy từ user-secrets `Seed:Password` |
| Passenger | — | Đăng nhập Google; tự tạo Wallet + Cart |

### 7.5. Lệnh chạy nhanh

```powershell
# Backend
dotnet user-secrets set "Jwt:Key" "<chuoi>=32-ky-tu>" --project src/Railbite.Api
dotnet user-secrets set "Seed:Password" "<mat-khau-seed>" --project src/Railbite.Api
dotnet user-secrets set "Google:WebClientId" "<web-client-id>" --project src/Railbite.Api
dotnet ef database update --project src/Railbite.Infrastructure --startup-project src/Railbite.Api
dotnet run --project src/Railbite.Api

# Flutter
cd app
flutter pub get
flutter run --dart-define=GOOGLE_WEB_CLIENT_ID=<web-client-id>
```

- Emulator: API tại `http://10.0.2.2:5000/api/v1`.
- Kiểm tra: `GET http://localhost:5000/health`.
- Test: `flutter test`; sinh báo cáo: `python docs/report/build_report.py`.

### 7.6. Hạn chế đã biết (nên nêu khi bảo vệ)

- Thanh toán QR mô phỏng, chưa có cổng thanh toán thật.
- OTP đã bỏ; chỉ còn QR.
- Không có refresh token/revocation; JWT sống 12 giờ.
- Không phân trang; chưa có index cho truy vấn sắp xếp danh sách lớn.
- Challenge QR lưu in-memory (mất khi restart, không scale ngang).
- Thiếu concurrency token ở Order/Delivery (last-write-wins).
- Thời gian: TrainStop dùng giờ địa phương, Order/Transaction dùng UTC → cần thống nhất nếu mở rộng.
- Upload ảnh chưa kiểm tra nội dung thật, chưa dọn file mồ côi.
- Chưa có kiểm thử tự động backend; E2E thủ công.

---

## 8. Code walkthrough có chú thích

> Mục này đọc trực tiếp các đoạn code quan trọng, giải thích **từng bước** để bạn tự tin trình bày khi bảo vệ.

### 8.1. Composition root & pipeline — `Program.cs`

```csharp
builder.Services.AddControllers().AddJsonOptions(o =>
    o.JsonSerializerOptions.Converters.Add(new JsonStringEnumConverter())); // (1)

builder.Services.AddScoped<IAuthService, AuthService>();       // (2)
builder.Services.AddSingleton<ITokenService, TokenService>();  // (3)
builder.Services.AddSingleton<TopUpChallengeStore>();          // (4)
builder.Services.AddHostedService<OrderCleanupService>();      // (5)

app.UseMiddleware<ExceptionHandlingMiddleware>();              // (6)
app.UseCors(); app.UseStaticFiles();                           // (7)
app.UseAuthentication(); app.UseAuthorization();               // (8)
app.MapControllers();                                          // (9)
```

1. Enum JSON dạng chuỗi để client gửi `"Delivered"` thay vì số.
2. Scoped: service phụ thuộc `DbContext` — mỗi request một DbContext an toàn.
3. Singleton: token service chỉ đọc cấu hình, không giữ state DB.
4. Singleton: kho challenge QR dùng chung trong process.
5. Hosted service chạy nền purge.
6. Middleware lỗi đặt ngoài cùng để bắt mọi exception phía sau.
7. Static files phục vụ `/uploads` (ảnh món).
8. Thứ tự **Authentication trước Authorization** là bắt buộc.
9. Map controller sau cùng.

### 8.2. Sinh JWT — `TokenService.CreateToken`

```csharp
var claims = new List<Claim> {
  new(ClaimTypes.NameIdentifier, user.Id.ToString()),
  new(ClaimTypes.Name, user.Name),
  new(ClaimTypes.Email, user.Email),
  new(ClaimTypes.Role, user.Role.ToString()),
  new(JwtRegisteredClaimNames.Jti, Guid.NewGuid().ToString())
};
var creds = new SigningCredentials(
  new SymmetricSecurityKey(Encoding.UTF8.GetBytes(key)),
  SecurityAlgorithms.HmacSha256);
var token = new JwtSecurityToken(issuer, audience, claims,
  notBefore: DateTime.UtcNow,
  expires: DateTime.UtcNow.AddHours(expiryHours),
  signingCredentials: creds);
```

- `nameid` là khóa để controller lấy `GetUserId()`.
- `role` là cơ sở của `[Authorize(Roles=...)]`.
- `jti` duy nhất (hiện chưa dùng revoke, nhưng có sẵn).
- `notBefore` chặn dùng sớm; `expires` 12h.

### 8.3. Thêm giỏ — `CartWalletService.AddAsync`

```csharp
ValidateQuantity(request.Quantity);                     // 1..99
await using var tx = await db.Database.BeginTransactionAsync(Serializable);
var cart = await LoadCart(passengerId, ct);             // Include Items.Food
var food = await AvailableFood(request.FoodId, ct);     // đang bán + category active
var item = cart.Items.FirstOrDefault(x => x.FoodId == food.Id);
if (item is null) { item = new CartItem {...}; db.CartItems.Add(item); }
else { ValidateQuantity(item.Quantity + request.Quantity);
       item.Quantity += request.Quantity; item.UnitPrice = food.Price; }
await db.SaveChangesAsync(ct); await tx.CommitAsync(ct);
```

- Kiểm tra tổng số lượng **sau khi cộng** để không vượt 99.
- Transaction bao trọn đọc + ghi → tránh lost update.
- Trả `CartDto` tính `total` bằng `qty × unitPrice` mới nhất.

### 8.4. Checkout — `CartWalletService.CheckoutAsync` (các mốc quan trọng)

```csharp
if (string.IsNullOrWhiteSpace(station)) throw 400;
await using var tx = BeginTransaction(Serializable);
var cart = await LoadCart(...); if (cart.Items.Count == 0) throw 400;
if (items.Any(x => x.Food?.RestaurantId == null)) throw 400;
var restaurantIds = items.Select(x => x.Food!.RestaurantId!.Value).Distinct().ToList();
if (restaurantIds.Count != 1) throw 400;
var total = items.Sum(x => x.Quantity * x.UnitPrice);
var wallet = await LoadWallet(...); if (wallet.Balance < total) throw 400;
wallet.Balance -= total;
db.Transactions.Add(new Transaction { Type = Debit, Amount = total, ... });
var ticketId = await db.Tickets.Where(t => t.PassengerId == passengerId)
    .OrderByDescending(t => t.CreatedAt).Select(t => (Guid?)t.Id).FirstOrDefaultAsync(ct);
var order = new Order { OrderNumber = ..., Status = Pending, DeliveryAddress = station,
    Items = items.Select(snapshot).ToList() };
db.Orders.Add(order);
db.CartItems.RemoveRange(items); cart.Items.Clear();
await db.SaveChangesAsync(ct); await tx.CommitAsync(ct);
```

- `Distinct().Count() != 1` là cách kiểm tra "một quán" gọn.
- TicketId lấy vé mới nhất; **nullable** nên khách chưa có vé vẫn đặt được.
- Snapshot tên/giá bảo vệ lịch sử đơn.
- Một `SaveChanges` cuối + transaction bao trọn.

### 8.5. Phân công & cập nhật giao — `DeliveryService`

```csharp
// Assign
if (order.Status is not (Approved or DeliveryFailed)) throw 400;
if (order.Delivery is not null && order.Status != DeliveryFailed) throw 409;
if (!deliveryPerson.IsActive) throw 400;
if (order.Delivery is not null) {           // phân công lại
    delivery = order.Delivery;
    delivery.DeliveryPersonId = newId; delivery.AssignedAt = now;
    delivery.PickedUpAt = null; delivery.DeliveredAt = null;
} else { delivery = new Delivery { OrderId, DeliveryPersonId, AssignedAt = now }; }
order.Status = OutForDelivery; order.DeliveryPersonId = newId;

// UpdateStatus
if (request.Status == Delivered) { delivery.DeliveredAt = now; order.Status = Delivered; }
else if (request.Status == DeliveryFailed) {
    delivery.FailedAttempts += 1;
    order.Status = delivery.FailedAttempts >= 2 ? Cancelled : DeliveryFailed;
}
else if (request.Status == OutForDelivery) { delivery.PickedUpAt ??= now; }
else throw 400;
order.UpdatedAt = now;
```

- Tái dùng Delivery do **unique OrderId**; reset mốc giao nhưng giữ `FailedAttempts`.
- `??=` giữ mốc thời gian đầu tiên (không ghi đè nếu đã có).

### 8.6. Validate ga dừng — `TrainService`

```csharp
// Add
EnsureNotPast(request.ArrivalTime, "Giờ dừng");
EnsureNotPast(request.DepartureTime, "Giờ xuất phát");
// Update
if (request.ArrivalTime != stop.ArrivalTime)
    EnsureNotPast(request.ArrivalTime, "Giờ dừng");
if (request.DepartureTime != stop.DepartureTime)
    EnsureNotPast(request.DepartureTime, "Giờ xuất phát");
// helper
private static void EnsureNotPast(DateTime? value, string field) {
    if (value.HasValue && value.Value < DateTime.Now)
        throw new AppValidationException($"{field} không được ở quá khứ.");
}
```

- Chỉ kiểm tra khi giá trị thay đổi → sửa tên ga cũ vẫn được dù giờ đã qua.
- Dùng `DateTime.Now` vì giờ ga là giờ địa phương (không UTC).

### 8.7. Purge đơn — `OrderService.PurgeCompletedOrdersAsync`

```csharp
var cutoff = DateTime.UtcNow.AddDays(-retentionDays);
var old = await _db.Orders
    .Where(o => (o.Status == Delivered || o.Status == Cancelled) && o.UpdatedAt < cutoff)
    .ToListAsync(ct);
if (old.Count == 0) return 0;
_db.Orders.RemoveRange(old);      // cascade items + delivery
await _db.SaveChangesAsync(ct);
return old.Count;
```

- Chỉ trạng thái kết thúc; `UpdatedAt` là mốc hoàn thành.
- Trả số lượng để service nền log.

### 8.8. Bootstrap/logout Flutter — `AuthProvider`

```dart
Future<void> bootstrap() async {
  final prefs = await SharedPreferences.getInstance();
  _token = prefs.getString('auth_token');
  // đọc user cache; nếu có token: setToken + gọi /auth/profile; 401 -> clearSession
  _initializing = false; notifyListeners();
}
Future<void> logout() async {
  await _googleAuth.signOut();
  await _clearSession();  // xoá prefs + ApiClient.clearToken
  notifyListeners();      // router listener -> /login
}
```

- Token được khôi phục trước khi UI quyết định route.
- `notifyListeners` kích hoạt `refreshListenable` của GoRouter.

### 8.9. Giỏ & ga Flutter — `CartProvider`

```dart
Future<void> setStation(TrainStop? stop) async {
  selectedStation = stop; notifyListeners();
  final prefs = await SharedPreferences.getInstance();
  if (stop == null) await prefs.remove('cart_station');
  else await prefs.setString('cart_station', jsonEncode({...}));
}
Future<PlacedOrder?> checkout(String stationName) async {
  final placed = await _api.checkout(stationName: stationName);
  cart = await _api.getCart();                 // giỏ rỗng
  placedOrders = await _api.getPlacedOrders(); // đơn mới
  notifyListeners(); return placed;
}
```

- Lưu ga bằng JSON để khôi phục sau khi mở lại app.
- Sau checkout luôn tải lại giỏ + lịch sử để UI đồng bộ.

### 8.10. Cập nhật giao Flutter — `DeliveryProvider`

```dart
Future<bool> updateStatus({required String deliveryId, required Object status}) async {
  final updated = await _deliveriesApi.updateStatus(deliveryId: deliveryId, status: status);
  currentOrderDelivery = updated;
  items = items.map((d) => d.id == deliveryId ? updated : d).toList();
  notifyListeners();
  return true;
}
Future<void> refreshCurrentDelivery() async {
  final current = currentOrderDelivery; if (current == null) return;
  final updated = await _deliveriesApi.getByOrderId(current.orderId);
  currentOrderDelivery = updated; notifyListeners();
}
void clear() { items = const []; currentOrderDelivery = null; notifyListeners(); }
```

- Thay item tại chỗ → danh sách/tab tự phân nhóm lại.
- `refreshCurrentDelivery` giải quyết lỗi tab quán bị "kẹt" trạng thái cũ.
- `clear` gọi khi logout.

### 8.11. Router shell — `app_router.dart`

```dart
StatefulShellRoute.indexedStack(
  builder: (context, state, shell) => PassengerShell(navigationShell: shell),
  branches: [
    StatefulShellBranch(routes: [GoRoute(path: '/home', builder: ..., routes: [...])]),
    StatefulShellBranch(routes: [GoRoute(path: '/home/cart', ...)]),
    StatefulShellBranch(routes: [GoRoute(path: '/home/settings', ...)]),
  ],
)
```

- Mỗi branch giữ Navigator riêng (stack món/chi tiết không mất khi đổi tab).
- `redirect` kiểm tra `role` để chặn truy cập chéo (ví dụ Passenger vào `/restaurant/*`).

---

## 9. Gợi ý trả lời câu hỏi tự kiểm tra

1. **Serializable trong AddAsync**: ngăn hai request cùng đọc số lượng cũ rồi ghi đè (lost update). Serializable khiến giao dịch chồng lấn phải tuần tự; nếu bỏ, có thể mất một lần cộng hoặc vượt 99.
2. **Snapshot tên/giá**: giữ lịch sử đúng tại thời điểm đặt; giá món đổi sau đó không làm sai đơn cũ. Đồng thời `OrderItems` có FK `FoodId` nên món không xoá được nếu đã bán (A16).
3. **Unique OrderId + tái dùng Delivery**: đảm bảo 1 đơn 1 delivery; phân công lại không thể tạo dòng mới nên phải sửa dòng cũ, đồng thời giữ `FailedAttempts` để đếm đủ 2 lần.
4. **Cancelled**: tạo ở `DeliveryService.UpdateStatusAsync` khi `FailedAttempts >= 2`; trước đó DeliveryFailed nếu lần 1.
5. **In-memory challenge**: restart mất, không chia sẻ giữa nhiều instance. Thiết kế lại: bảng `TopUpChallenges` (Id, PassengerId, Amount, ExpiresAt, Consumed) hoặc Redis TTL; xác nhận trong transaction có khoá.
6. **UpdateStop chỉ validate khi thay đổi**: dữ liệu seed/ga cũ có thể đã qua; người dùng vẫn cần sửa tên/thứ tự. Chỉ chặn hành vi "đổi sang quá khứ".
7. **Chuỗi không Z**: .NET serialize `datetime2` (Kind Unspecified) không kèm Z; nếu Flutter hiểu là local sẽ lệch 7 giờ ở VN. Giả định UTC + `toLocal` giúp hiển thị đúng; Daily tab dùng ngày local nên vẫn có thể lệch biên nếu thiết bị khác múi giờ.
8. **Xoá cache khi logout**: provider là singleton; không xoá sẽ thấy đơn/delivery của tài khoản trước, sai quyền và gây nhầm lẫn.
9. **Không xoá OrderItems**: đó là lịch sử bán hàng; FK NoAction chặn; muốn xoá món phải chấp nhận 409. Đúng nghiệp vụ: món đã bán thì giữ lịch sử.
10. **401 vs 403**: 401 = chưa xác thực/ token sai-hết hạn; 403 = đã xác thực nhưng sai role. Dự án dùng `[Authorize(Roles=...)]` → sai role trả 403; token thiếu/hỏng → 401.
11. **decimal vs double**: double nhị phân không biểu diễn chính xác 0.1 → sai số khi cộng tiền. decimal là cơ số 10, phù hợp tiền tệ; cần quy định scale/round.
12. **Không refresh token**: người dùng bị đăng xuất sau 12h; không thu hồi được token bị lộ; thiếu trải nghiệm "im lặng gia hạn". Cần refresh token + lưu hash/rotation.

---

## 10. Lộ trình học & câu hỏi bảo vệ

### 10.1. Lộ trình đọc code (gợi ý)

1. **Domain** (`Entities`, `Enums`) — hiểu dữ liệu trước.
2. **Persistence** (`AppDbContext`, Configurations, Migrations) — hiểu schema & ràng buộc.
3. **Auth** (`TokenService`, `AuthService`) — hiểu phiên & phân quyền.
4. **Cart/Wallet** (`CartWalletService`, `TopUpChallengeStore`) — hiểu tiền & transaction.
5. **Orders/Delivery** (`OrderService`, `DeliveryService`) — hiểu state machine.
6. **Controllers** — hiểu mapping HTTP ↔ service.
7. **Flutter core** (`api_client`, `router`, `auth_provider`).
8. **Flutter features** theo thứ tự: auth → food → cart → orders → restaurant → delivery → admin.
9. **Đọc báo cáo** (`docs/report`) để nắm bức tranh tổng thể.

### 10.2. Câu hỏi bảo vệ thường gặp & hướng trả lời

| Câu hỏi | Hướng trả lời |
|---|---|
| Vì sao chọn kiến trúc 4 lớp? | Tách trách nhiệm, dễ test/thay thế; Api không phụ thuộc EF trực tiếp; Infrastructure cài đặt interface |
| Vì sao dùng TPT? | Mỗi vai trò có cột riêng; dùng chung bảng Users cho đăng nhập; đánh đổi JOIN |
| Vì sao cần transaction khi thanh toán? | Đảm bảo trừ tiền và tạo đơn "cùng thành công hoặc cùng thất bại" |
| Làm sao chống đặt trùng/đặt 2 lần? | Nút bấm disable + transaction + giỏ bị xoá sau lần đầu; có thể thêm idempotency key |
| Trạng thái đơn được quản lý thế nào? | Enum + bảng chuyển trạng thái; validate ở service; client chỉ hiển thị |
| Vì sao có BackgroundService? | Dọn dữ liệu cũ theo chính sách 10 ngày mà không cần thao tác người dùng |
| Xử lý lỗi API thế nào? | Middleware bắt exception → problem+json; validate trả 400; conflict 409 |
| Bảo mật mật khẩu? | BCrypt hash + salt; không lưu plaintext; Google account không dùng mật khẩu |
| Vì sao QR chỉ mô phỏng? | Giới hạn đồ án: không tích hợp cổng thanh toán; minh hoạ luồng challenge + xác nhận |
| Điểm cần cải tiến? | Xem mục 7.6 (refresh token, concurrency, phân trang, QR thật, lưu challenge DB…) |

---

## 11. Debug, gotchas & quy trình kiểm thử

### 11.1. Gotchas khi phát triển

- **Emulator gọi API**: dùng `10.0.2.2` thay `localhost` (`app_config.dart`).
- **JWT hết hạn**: 401 → app xoá phiên; đăng nhập lại.
- **Enum JSON**: nếu thiếu `JsonStringEnumConverter`, client nhận số (5) thay vì `"Delivered"`; đã cấu hình trong `Program.cs:27`.
- **Timezone**: Order/Transaction lưu UTC; TrainStop là giờ địa phương; xem A8.
- **Unique index**: vi phạm (Email/OrderNumber/OrderId) ném `DbUpdateException`; service nên map 409.
- **Transaction Serializable**: có thể deadlock khi tải cao; production thêm retry.
- **Upload ảnh**: file nằm `wwwroot/uploads`; nếu ảnh không hiện kiểm tra static files + đường dẫn `/uploads/...`.
- **Migrations**: DB đang chạy phiên bản cũ → lỗi cột; chạy `dotnet ef database update`.
- **Flutter layout trong AlertDialog**: tránh `width: double.infinity` trong content (IntrinsicWidth) — dùng SizedBox cố định.
- **ADB/uiautomator**: Flutter hiển thị text qua `content-desc` (không phải `text`); luôn dump bounds trước khi tap; toạ độ có thể lệch khi bàn phím mở/đóng.
- **Phím ADB**: `input keyevent 67` = DEL, `123` = MOVE_END; số 0..9 = keycode 7..16; ESC (111) đóng dialog; BACK (4) có thể thoát app nếu bàn phím đã đóng.

### 11.2. Kiểm thử API nhanh (PowerShell)

```powershell
# Đăng nhập staff (ví dụ restaurant)
$body = @{ email='restaurant@railbite.local'; password='<seed-password>' } | ConvertTo-Json
$login = Invoke-RestMethod -Method Post -Uri http://localhost:5000/api/v1/auth/login `
  -ContentType 'application/json' -Body $body
$h = @{ Authorization = "Bearer $($login.token)" }

# Xem đơn quán
Invoke-RestMethod -Uri http://localhost:5000/api/v1/restaurant/orders -Headers $h

# Xác nhận đơn
Invoke-RestMethod -Method Post -Uri "http://localhost:5000/api/v1/restaurant/orders/<orderId>/confirm" -Headers $h
```

### 11.3. Checklist E2E theo vai trò

**Passenger**

- [ ] Đăng nhập Google → vào tab Thực đơn, thấy chips danh mục (thu gọn/mở rộng).
- [ ] Lọc "Đồ uống" → chỉ món đồ uống; tìm kiếm hoạt động.
- [ ] Thêm món → giỏ hiển thị đúng số lượng/tổng; sửa/xoá được.
- [ ] Chọn ga → lưu; mở lại app vẫn còn ga.
- [ ] Thanh toán khi thiếu tiền → báo lỗi + Nạp tiền; nạp QR → thanh toán thành công.
- [ ] "Đơn đã đặt" hiển thị trạng thái; "Đặt lại" thêm món vào giỏ.

**Restaurant**

- [ ] Thêm/sửa món + upload ảnh; bật/tắt bán; xoá món có kiểm tra ràng buộc.
- [ ] Lọc món theo danh mục (thu gọn/mở rộng).
- [ ] Đơn Pending hiện đơn mới; Xác nhận → Đã xác nhận.
- [ ] Phân công shipper → Đang giao hàng; phân công lại sau thất bại.
- [ ] Quản lý tàu/ga: tạo ga với giờ tương lai OK; giờ quá khứ bị chặn; công tắc giao món lưu đúng.

**DeliveryPerson**

- [ ] Chỉ thấy đơn được phân công; tab Chưa giao có 2 nhóm.
- [ ] Giao thành công → đơn sang tab Giao thành công; quán/khách thấy cập nhật.
- [ ] Giao thất bại lần 1 → DeliveryFailed; quán phân công lại → đơn về Đang giao.
- [ ] Giao thất bại lần 2 → Cancelled; đơn rời danh sách; quán thấy "Đã hủy".

### 11.4. Kiểm thử tự động hiện có

```powershell
cd app
flutter analyze       # 0 error (vài info baseline)
flutter test          # 6 test
```

### 11.5. Mẹo đọc lỗi

- Backend log console (dotnet run) hiển thị exception đầy đủ; client chỉ nhận `detail`.
- Với 409 unique: kiểm tra dữ liệu đã tồn tại (Email/OrderNumber...).
- Với 400 validate: đọc `detail` tiếng Việt để biết rule vi phạm.
- Với lỗi hiển thị UI: so sánh response API với model Flutter (tên field, kiểu dữ liệu, null).

---

## 12. So sánh & lựa chọn công nghệ (trade-offs)

> Mục tiêu: hiểu **vì sao chọn** và **khi nào nên chọn khác** — phần này rất hay được hỏi khi bảo vệ.

### 12.1. Backend framework: ASP.NET Core vs Node.js vs Spring Boot

| Tiêu chí | ASP.NET Core (đã chọn) | Node.js (Express/Nest) | Spring Boot |
|---|---|---|---|
| Ngôn ngữ | C# mạnh kiểu, async/await | JS/TS linh hoạt | Java chặt chẽ |
| ORM | EF Core tích hợp, migrations | Prisma/TypeORM/Sequelize | JPA/Hibernate |
| Hiệu năng | Cao, ổn định | Cao với I/O | Cao |
| Hệ sinh thái doanh nghiệp | Tốt (Azure, Identity) | Lớn, khởi động nhanh | Rất lớn |
| Phù hợp đồ án | Có sẵn .NET 10 + SQL Server | Cần chọn ORM | Nặng hơn |

**Vì sao chọn**: C# + EF Core cho phép định nghĩa entity/DTO rõ ràng, migrations tự động, transaction mạnh; môi trường đã có .NET 10 và SQL Server. **Đánh đổi**: khởi động/“ceremony” nhiều hơn Node; EF có thể sinh SQL chưa tối ưu.

### 12.2. ORM: EF Core vs Dapper vs SQL thuần

| Tiêu chí | EF Core (đã chọn) | Dapper | SQL thuần |
|---|---|---|---|
| Năng suất | Cao (LINQ, Include, tracking) | Trung bình (viết SQL + map) | Thấp |
| Kiểm soát SQL | Trung bình | Cao | Tuyệt đối |
| Migrations | Có sẵn | Không | Tự quản lý |
| Hiệu năng | Tốt, cần `AsNoTracking` | Rất tốt | Tốt |
| Phù hợp | CRUD nhiều quan hệ | Truy vấn phức tạp | Báo cáo tối ưu |

**Vì sao chọn**: schema nhiều quan hệ + cần migrations; LINQ giúp code an toàn kiểu. **Đánh đổi**: cần hiểu tracking/N+1; truy vấn phức tạp có thể cần raw SQL.

### 12.3. Cơ sở dữ liệu: SQL Server vs SQLite vs PostgreSQL

- **SQL Server Express**: miễn phí cho dev, hỗ trợ `decimal`, `datetime2`, transaction Serializable, unique filtered index (`GoogleSubject`), tích hợp EF tốt. Phù hợp môi trường Windows sẵn có.
- **SQLite**: nhẹ, nhúng, nhưng hạn chế đồng thời/transaction mạnh, kiểu dữ liệu lỏng.
- **PostgreSQL**: mạnh, mã nguồn mở, JSON tốt; cần cài đặt riêng.

**Đánh đổi**: SQL Server nặng hơn, phụ thuộc Windows/service; đổi sang Postgres cần kiểm tra kiểu/collation.

### 12.4. Xác thực: JWT vs Cookie Session

| Tiêu chí | JWT (đã chọn) | Cookie Session |
|---|---|---|
| Stateless | Có (server không lưu phiên) | Không (lưu session) |
| Mobile/Flutter | Thuận tiện (Bearer header) | Cookie phức tạp hơn |
| Thu hồi token | Khó (cần blacklist) | Dễ (xoá session) |
| Bảo mật XSS | Token nếu lưu localStorage có rủi ro | HttpOnly cookie an toàn hơn |

**Vì sao chọn**: API phục vụ mobile, cần gửi token qua header; đơn giản triển khai. **Đánh đổi**: không revoke/refresh → hạn chế đã nêu.

### 12.5. State management Flutter: Provider vs Bloc vs Riverpod

| Tiêu chí | Provider (đã chọn) | Bloc | Riverpod |
|---|---|---|---|
| Độ phức tạp | Thấp | Cao (event/state) | Trung bình |
| Boilerplate | Ít | Nhiều | Trung bình |
| Testability | Tốt | Rất tốt | Rất tốt |
| Phù hợp đồ án nhỏ | Rất phù hợp | Hơi nặng | Hiện đại |

**Vì sao chọn**: số màn vừa phải, cần nhanh; `ChangeNotifier` dễ hiểu. **Đánh đổi**: khi app lớn, state chéo feature khó quản; Bloc/Riverpod kiểm soát tốt hơn.

### 12.6. Routing: go_router vs Navigator 1.0

- **go_router (đã chọn)**: khai báo tập trung, hỗ trợ `redirect` theo role, `StatefulShellRoute` giữ tab, deep link dễ.
- **Navigator 1.0**: đơn giản cho app nhỏ nhưng khó quản lý route động phức tạp.

**Đánh đổi**: go_router có learning curve; cấu hình sai dễ gây vòng redirect.

### 12.7. HTTP client: dio vs http

- **dio (đã chọn)**: interceptor (gắn token), timeout, cancel token, form-data upload.
- **http**: nhẹ nhưng phải tự viết interceptor/timeout/upload.

### 12.8. Lưu token: SharedPreferences vs secure storage

- **SharedPreferences (đã chọn)**: đơn giản, đủ cho đồ án.
- **flutter_secure_storage**: mã hoá keychain/keystore — nên dùng nếu triển khai thật. Đánh đổi: thêm dependency, xử lý lỗi nền tảng.

### 12.9. QR: hiển thị vs quét camera

- **qr_flutter (đã chọn)**: vẽ QR từ payload; không cần quyền camera; phù hợp mô phỏng thanh toán.
- **mobile_scanner**: quét QR thật; cần camera + xử lý ảnh, khó test emulator.

### 12.10. Background job: IHostedService vs Hangfire/Quartz

- **BackgroundService (đã chọn)**: có sẵn, không thêm dependency; chạy trong process.
- **Hangfire/Quartz**: lịch bền vững, retry, dashboard; phù hợp production nhiều instance.
- **Đánh đổi**: job trong process mất khi app dừng; không đảm bảo chạy đúng giờ tuyệt đối.

---

## 13. Design patterns trong dự án

| Pattern | Biểu hiện | Lợi ích |
|---|---|---|
| **Layered Architecture** | Domain / Application / Infrastructure / Api | Tách trách nhiệm, dễ thay thế |
| **Dependency Injection** | `Program.cs` đăng ký interface → implementation | Giảm coupling, dễ test |
| **Service Layer** | `AuthService`, `CartWalletService`, `DeliveryService`… | Tập trung nghiệp vụ, controller mỏng |
| **DTO** | `AuthResponse`, `CartDto`, `OrderDto`… | Không lộ entity, kiểm soát JSON |
| **Unit of Work / Transaction** | DbContext + `BeginTransaction` | Nhất quán nhiều thao tác |
| **State Machine** | `OrderStatus` + hàm chuyển trạng thái | Rõ luồng, chặn chuyển sai |
| **Observer** | `ChangeNotifier` + `notifyListeners` | UI tự cập nhật |
| **Chain of Responsibility** | Middleware pipeline | Xử lý chéo (lỗi, auth, CORS) |
| **Singleton** | `TokenService`, `TopUpChallengeStore` | Chia sẻ không state/DB |
| **Repository (một phần)** | DbSet + service truy vấn | Chưa tách repository riêng; service đóng vai trò này |
| **Value/Immutable DTO (record)** | `CartItemDto`, `PlacedOrderDto` | Gọn, dễ so sánh |

**Chưa áp dụng (gợi ý học)**: Repository + UnitOfWork tách biệt, CQRS, MediatR, Specification, Outbox pattern.

---

## 14. Bộ test case chi tiết

> Dùng làm checklist khi demo/bảo vệ. Mã: TC-xx.

| Mã | Vai trò | Tiền điều kiện | Bước | Kỳ vọng |
|---|---|---|---|---|
| TC-01 | Passenger | Chưa đăng nhập | Chọn Hành khách → Google → chọn tài khoản | Vào Thực đơn; có JWT |
| TC-02 | Passenger | Đã đăng nhập | Lọc chip "Đồ uống" | Chỉ món đồ uống; chip selected |
| TC-03 | Passenger | Giỏ có 1 món qty 1 | Thêm cùng món | Qty=2, tổng tăng; không tạo dòng mới |
| TC-04 | Passenger | Giỏ qty 99 | Thêm 1 | 400 "Quantity must be between 1 and 99." |
| TC-05 | Passenger | Giỏ có món, chưa chọn ga | Quan sát nút Thanh toán | Nút disabled |
| TC-06 | Passenger | Giỏ có món, đã chọn ga, ví 0 | Bấm Thanh toán → xác nhận | 400 "Số dư ví không đủ"; có nút Nạp tiền |
| TC-07 | Passenger | Ví đủ tiền, giỏ 1 quán | Thanh toán | 200; đơn Pending; ví giảm; giỏ trống |
| TC-08 | Passenger | — | Nạp số tiền 5.000 | Lỗi validate inline, không gọi API |
| TC-09 | Passenger | Challenge QR đã dùng | Confirm lại | 400 "Giao dịch QR không hợp lệ hoặc đã hết hạn." |
| TC-10 | Passenger | Có đơn Delivered | Bấm "Đặt lại" | Các món được thêm lại vào giỏ |
| TC-11 | Restaurant | Đơn Pending | Bấm Xác nhận | Đơn Approved |
| TC-12 | Restaurant | Đơn Approved | Bấm Xác nhận lần 2 | 400 "Đơn hàng không ở trạng thái chờ xác nhận." |
| TC-13 | Restaurant | Đơn Pending | Gọi assign (API) | 400 "Đơn hàng phải được xác nhận trước khi phân công giao hàng." |
| TC-14 | Restaurant | Đơn Approved | Phân công shipper active | Đơn OutForDelivery; delivery tạo |
| TC-15 | Restaurant | Đơn DeliveryFailed | Phân công lại | OutForDelivery; `FailedAttempts` giữ nguyên |
| TC-16 | DeliveryPerson | Đơn OutForDelivery | Bấm Giao thành công | Đơn Delivered; `DeliveredAt` có giá trị |
| TC-17 | DeliveryPerson | Đơn OutForDelivery | Bấm Giao thất bại lần 1 | DeliveryFailed; FailedAttempts=1 |
| TC-18 | DeliveryPerson | Đơn DeliveryFailed, đã phân công lại | Bấm Giao thất bại lần 2 | Cancelled; FailedAttempts=2 |
| TC-19 | Restaurant | Tạo ga với giờ quá khứ | Lưu | 400 "Giờ dừng không được ở quá khứ." |
| TC-20 | Restaurant | Sửa ga cũ (giờ đã qua), chỉ đổi tên | Lưu | 200; giữ nguyên giờ + trạng thái giao món |
| TC-21 | Restaurant | Món đã có trong OrderItems | Xoá món | 409 "Không thể xóa món đã có trong đơn hàng." |
| TC-22 | Restaurant | Tài khoản shipper active | Khoá tài khoản → shipper đăng nhập | 401 "Account is disabled." |
| TC-23 | Hệ thống | Đơn Cancelled/Delivered có UpdatedAt -11 ngày | Restart API | Đơn bị xoá; items/delivery cascade |
| TC-24 | Tất cả | Đang đăng nhập | Đăng xuất | Về `/login`; cache delivery/orders sạch |

---

## 15. Câu hỏi mở rộng & hướng giải

### 15.1. Làm sao phân trang danh sách?

Thêm `page, pageSize` vào API; `Skip((page-1)*size).Take(size)`; trả `total`. Client dùng `ScrollController`/`infinite scroll`. Index cho cột sắp xếp (ví dụ `(RestaurantId, CreatedAt)`).

### 15.2. Làm sao thêm refresh token?

Bảng `RefreshTokens(Id, UserId, TokenHash, ExpiresAt, RevokedAt)`; login trả access (15–30 phút) + refresh (7–30 ngày, rotate mỗi lần); endpoint `/auth/refresh`; lưu hash, thu hồi khi logout.

### 15.3. Làm QR thanh toán thật?

Tạo payment intent (mã tham chiếu) → sinh QR theo chuẩn ngân hàng (VietQR/EMVCo) → webhook/callback xác nhận → cộng ví idempotent. Client poll trạng thái hoặc dùng push.

### 15.4. Tách đơn nhiều quán?

Group cart items theo `RestaurantId`; tạo N Order (mỗi quán) trong cùng transaction; tổng tiền trừ ví một lần; trả danh sách đơn.

### 15.5. Chống double-submit?

Idempotency key (client sinh GUID cho mỗi lần checkout/topup); server lưu key + kết quả, request lặp trả lại kết quả cũ.

### 15.6. Đồng bộ trạng thái an toàn?

Thêm `RowVersion` (concurrency token) cho Order/Delivery; kiểm tra khi update; trả 409 nếu bị sửa đồng thời. Hoặc dùng transaction + `SELECT ... WITH (UPDLOCK)`.

### 15.7. Thông báo trạng thái?

Firebase Cloud Messaging: backend gửi push khi status đổi; client subscribe topic theo passenger/restaurant; kết hợp polling fallback.

### 15.8. Audit log?

Bảng `AuditLogs(ActorId, Action, Entity, EntityId, Before, After, At)`; ghi trong service hoặc interceptor EF; phục vụ truy vết.

### 15.9. Xoá mềm?

Thêm `IsDeleted/DeletedAt` + query filter toàn cục (`HasQueryFilter`); purge thật theo retention. Phù hợp lịch sử cần khôi phục.

### 15.10. Đa ngôn ngữ?

Dùng `intl`/`flutter_localizations`; tách chuỗi; backend trả mã trạng thái thay vì chuỗi tiếng Việt; client map sang ngôn ngữ.

---

## 16. Tóm tắt một trang (dùng khi ôn nhanh)

- **Kiến trúc**: Flutter → REST (JWT) → 4 lớp .NET → EF Core → SQL Server.
- **3 vai trò**: Passenger (Google), Restaurant & DeliveryPerson (email/password).
- **Luồng tiền**: nạp QR (challenge 5') → ví Credit; checkout → Debit + Order Pending.
- **Luồng đơn**: Pending →(quán xác nhận) Approved →(phân công) OutForDelivery →(shipper) Delivered hoặc DeliveryFailed →(phân công lại) → thất bại lần 2 → Cancelled.
- **Tự động**: purge Delivered/Cancelled quá 10 ngày (start + mỗi 12h).
- **Điểm mạnh**: transaction Serializable, snapshot giá, phân quyền JWT, UI 3 role, xử lý lỗi Problem Details.
- **Điểm cần cải tiến**: QR thật, refresh token, concurrency token, phân trang, lưu challenge DB, test backend.

##lệnh chạy sv
PS C:\WINDOWS\System32> cd  C:\Users\User\railbite
PS C:\Users\User\railbite> dotnet run --project src\Railbite.Api



