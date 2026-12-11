# Ví Điện Tử — Personal E-Wallet System

Dự án cá nhân xây dựng hệ thống **Ví Điện Tử (E-Wallet)** hoàn chỉnh từ khâu phân tích nghiệp vụ, thiết kế kỹ thuật cho đến triển khai Full-stack (**Spring Boot + PostgreSQL + Flutter**).

Điểm trọng tâm của dự án là **quy trình phát triển theo tài liệu kỹ thuật (Documentation-Driven Development)**: mọi module nghiệp vụ tài chính đều được đặc tả rõ ràng qua **BRD → Use Case → SDD → Biểu đồ hệ thống → UI Mockup** trước khi hiện thực hóa thành mã nguồn và bộ kiểm thử tích hợp.

---

## 1. Hệ thống tài liệu kỹ thuật & thiết kế

Toàn bộ tài liệu đặc tả, biểu đồ và thiết kế giao diện được sắp xếp trong [`docs/`](docs/) và [`ui_mockup/`](ui_mockup/):

| Thành phần | Vị trí | Nội dung chính |
| :--- | :--- | :--- |
| **BRD** | [`docs/specs/BRD_Vi_dien_tu_v1.1_tinh_gon.docx`](docs/specs/BRD_Vi_dien_tu_v1.1_tinh_gon.docx) | Phạm vi hệ thống, yêu cầu nghiệp vụ và hệ thống Business Rules (`BR-*`, `ASM-*`, `SYS-*`). |
| **Use Case** | [`docs/specs/usecase.docx`](docs/specs/usecase.docx) | Đặc tả tác nhân, điều kiện tiên quyết, luồng chính và các ngoại lệ cho từng chức năng. |
| **SDD** | [`docs/specs/SDD_Vi_dien_tu_v1.1_toi_gian_cong_nghe_project_ca_nhan.docx`](docs/specs/SDD_Vi_dien_tu_v1.1_toi_gian_cong_nghe_project_ca_nhan.docx) | Kiến trúc Modular Monolith, thiết kế CSDL, sổ cái bút toán kép, API và cơ chế bảo mật. |
| **Biểu đồ hệ thống** | [`docs/diagrams/bieu_do_he_thong.drawio`](docs/diagrams/bieu_do_he_thong.drawio) | **39 trang biểu đồ** (Draw.io): Use Case tổng quát & chi tiết theo phân hệ, BPMN và sơ đồ luồng cho từng nghiệp vụ. |
| **UI Mockup** | [`ui_mockup/`](ui_mockup/) | **21 màn hình thiết kế** chia theo 7 nhóm chức năng (`Authentication`, `Home_Wallet`, `Transfer`, `Transactions`, `Savings`, `Group_Fund`, `BNPL`). |

<details>
<summary><strong>Chi tiết 39 biểu đồ trong docs/diagrams/bieu_do_he_thong.drawio</strong></summary>

- **Use Case (7 biểu đồ):** `UC Tổng quát`, `UC-Quản lý tài khoản`, `UC Giao dịch`, `UC Quản lý tài chính`, `UC Gửi tiết kiệm`, `UC Qũy nhóm`, `UC Ví trả sau`.
- **BPMN (3 biểu đồ):** `BPMN Chuyển tiền`, `BPMN Gửi tk`, `BPMN Ví trả sau`.
- **Chi tiết chức năng (29 biểu đồ):**
  - *Tài khoản & Bảo mật:* `Quản lý tài khoản`, `Đăng ký`, `Đăng nhập`, `Phục hồi mật khẩu`, `Thay đổi thông tin`, `Định danh điện tử eKYC`, `Xác thực bảo mật`, `Liên kết ngân hàng`.
  - *Giao dịch & Chi tiêu:* `Chuyển tiền`, `Nạp tiền`, `Rút tiền`, `Xem lịch sử giao dịch`, `Phân loại giao dịch`, `Thiết lập hạn mức`.
  - *Tiết kiệm & Quỹ nhóm:* `Gửi tiết kiệm kỳ hạn`, `Tạo nhóm`, `Mời thành viên`, `Nạp tiền quỹ`, `Rút tiền quỹ`, `Xem lịch sử quỹ`, `Rời nhóm`, `Giải tán nhóm`.
  - *Ví trả sau (BNPL):* `Đăng ký ví trả sau`, `Sử dụng ví trả sau`, `Thanh toán dư nợ đến hạn`, `Thanh toán nợ ví trả áu`, `Thanh toán 1 phần nợ`, `Thanh toán toàn bộ nợ`, `Lịch sử ví trả sau`.

</details>

### Xem nhanh một số màn hình UI Mockup

| Đăng nhập & Bảo mật | Trang chủ Ví | Chuyển tiền |
| :---: | :---: | :---: |
| <img src="ui_mockup/Authentication/login.png" width="220" alt="Login"/> | <img src="ui_mockup/Home_Wallet/dashboard.png" width="220" alt="Dashboard"/> | <img src="ui_mockup/Transfer/enter-recipient.png" width="220" alt="Transfer"/> |

| Tiết kiệm | Quỹ nhóm | Ví trả sau (BNPL) |
| :---: | :---: | :---: |
| <img src="ui_mockup/Savings/savings-overview.png" width="220" alt="Savings"/> | <img src="ui_mockup/Group_Fund/fund-detail.png" width="220" alt="Group Fund"/> | <img src="ui_mockup/BNPL/debt-overview.png" width="220" alt="BNPL"/> |

---

## 2. Kiến trúc & Công nghệ

Hệ thống theo kiến trúc **Modular Monolith** gồm 1 ứng dụng client đa nền tảng, 1 backend REST API và 1 cơ sở dữ liệu quan hệ:

- **Backend (`backend/`)**:
  - Java 21, Spring Boot `3.2.4`, Spring Security (JWT + Step-up Challenge), Spring Data JPA.
  - **Flyway** quản lý schema nhất quán qua 12 migration (`V1` → `V12`).
  - Thiết kế **sổ cái bút toán kép (Double-entry Ledger)**, **Idempotency** chống ghi nhận trùng lặp, **giữ tiền 3 pha (3-phase hold)** cho giao dịch, và **đối soát zero-sum**.
  - Tổ chức thành **13 module** trong `com.wallet.modules`: `auth`, `user`, `ekyc`, `wallet`, `bank`, `transaction`, `expense`, `savings`, `groupfund`, `bnpl`, `notification`, `automation`, `config`.
- **Database (`docker-compose.yml`)**:
  - PostgreSQL `16-alpine` chạy qua Docker Compose.
- **Mobile / Web Client (`mobile/`)**:
  - Flutter (Dart SDK `>=3.0.0 <4.0.0`), `flutter_riverpod` (state management), `go_router` (routing), `dio` (HTTP client), `flutter_secure_storage` (lưu token an toàn).

---

## 3. Các phân hệ chức năng đã triển khai

1. **Xác thực & Định danh (`auth`, `user`, `ekyc`)**
   - Đăng ký, đăng nhập JWT, thông tin tài khoản, xác thực bước 2 (Step-up PIN/OTP qua `ChallengeController`), mô phỏng định danh điện tử eKYC.
2. **Ví điện tử & Liên kết ngân hàng (`wallet`, `bank`, `transaction`)**
   - Quản lý số dư chính & số dư tạm giữ, liên kết/hủy liên kết ngân hàng qua `MockBankGateway`, nạp tiền, rút tiền, chuyển tiền nội bộ, danh sách người nhận gần đây và lịch sử giao dịch.
3. **Quản lý chi tiêu (`expense`)**
   - Phân loại giao dịch theo danh mục, thống kê thu/chi, thiết lập và cảnh báo hạn mức chi tiêu.
4. **Tiết kiệm & Ví Tài Lộc (`savings`)**
   - Mở sổ tiết kiệm có kỳ hạn, gửi/rút Ví Tài Lộc linh hoạt và tính lãi hàng ngày.
5. **Quỹ nhóm (`groupfund`)**
   - Tạo quỹ nhóm, mời thành viên, nạp/rút quỹ, xem lịch sử hoạt động, rời nhóm hoặc giải tán nhóm.
6. **Ví trả sau BNPL (`bnpl`)**
   - Đăng ký hạn mức (kiểm tra điều kiện eKYC), thanh toán dịch vụ bằng BNPL, tra cứu dư nợ & báo giá tất toán (`debts_hash`), phân bổ trả nợ theo thứ tự ưu tiên (waterfall).
7. **Thông báo & Tự động hóa (`notification`, `automation`)**
   - Trung tâm thông báo in-app, outbox publisher, lịch nhắc nợ & khóa quá hạn tự động, đối soát sổ cái định kỳ.

*(Các tích hợp bên ngoài như cổng ngân hàng và eKYC được mô phỏng nội bộ trong backend phục vụ mục đích học tập & demo.)*

---

## 4. Cấu trúc thư mục

```text
.
├── backend/                    # Spring Boot 3 REST API (Java 21, Flyway V1..V12, 16 test suites)
├── mobile/                     # Ứng dụng Flutter (Mobile, Web, Desktop)
├── docs/
│   ├── specs/                  # Tài liệu BRD, Use Case, SDD (.docx)
│   └── diagrams/               # File Draw.io chứa 39 biểu đồ thiết kế hệ thống
├── ui_mockup/                  # 21 ảnh chụp màn hình thiết kế mẫu theo 7 phân hệ
├── docker-compose.yml          # PostgreSQL 16 service cho môi trường local
└── README.md
```

---

## 5. Hướng dẫn chạy dự án ở Local

### Yêu cầu môi trường
- **Docker** & **Docker Compose**
- **JDK 21** (cần thiết lập biến môi trường `JAVA_HOME`)
- **Flutter SDK** (`>= 3.0.0`)

### Bước 1: Khởi động PostgreSQL
```powershell
docker compose up -d
```
*(Khởi tạo container `ewallet-postgres` tại `localhost:5432`, database `ewallet`.)*

### Bước 2: Khởi động Backend (Spring Boot)
```powershell
cd backend
.\mvnw.cmd spring-boot:run
```
- API chạy tại `http://localhost:8080/api/v1`.
- Flyway tự động khởi tạo schema và nạp dữ liệu mẫu từ `V12__seed_demo_mockup_data.sql`.

> **Tài khoản demo có sẵn:**
> - Tài khoản 1: SĐT `0909000001` | Mật khẩu `Password123@` | PIN `123456`
> - Tài khoản 2: SĐT `0909000002` | Mật khẩu `Password123@` | PIN `123456`

### Bước 3: Chạy ứng dụng Flutter
```powershell
cd mobile
flutter pub get
```
Chọn nền tảng muốn chạy:
- **Trình duyệt Web (`web-server` / `edge` / `chrome`):**
  ```powershell
  flutter run -d web-server --web-port 5555
  # Sau đó mở http://localhost:5555 trên trình duyệt
  ```
- **Windows Desktop:**
  ```powershell
  flutter run -d windows
  ```
- **Android Emulator** *(tự động trỏ API về `http://10.0.2.2:8080/api/v1`)*:
  ```powershell
  flutter run
  ```

---

## 6. Kiểm thử (Testing)

Backend sử dụng H2 ở chế độ tương thích PostgreSQL (`application-test.yml`) để chạy độc lập toàn bộ **16 bộ unit & integration test** (bao gồm `FinancialSafetyAndSecurityIntegrationTest` kiểm tra an toàn giao dịch tài chính):

```powershell
cd backend
.\mvnw.cmd test
```

Kiểm tra phía Flutter:
```powershell
cd mobile
flutter analyze
flutter test
```
