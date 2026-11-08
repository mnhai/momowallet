# AGENTS.md — Quy tắc cho AI Coding Agent

## 1. Bối cảnh và tài liệu
Dự án là ứng dụng ví điện tử gồm tài khoản/xác thực, chuyển–nạp–rút tiền, theo dõi chi tiêu, tiết kiệm, quỹ nhóm và BNPL.

Trước khi code, đọc tài liệu trong `docs/`:
- **BRD**: phạm vi và Business Rules.
- **Use Case**: tác nhân, điều kiện, luồng chính và ngoại lệ.
- **SDD**: kiến trúc và cách triển khai kỹ thuật.

Khi có mâu thuẫn: ưu tiên yêu cầu mới nhất người dùng xác nhận; BRD quyết định phạm vi/quy tắc, Use Case mô tả luồng, SDD mô tả hiện thực. Không tự suy đoán điểm ảnh hưởng đến tiền, quyền hoặc trạng thái giao dịch; hãy hỏi người dùng.

## 2. Nguyên tắc làm việc
1. Làm từng chức năng nhỏ, hoàn chỉnh từ dữ liệu/API đến giao diện và kiểm thử.
2. Kiểm tra repository và code hiện có trước khi sửa; ưu tiên tái sử dụng convention và thành phần sẵn có.
3. Không tự thêm chức năng ngoài phạm vi, đổi Business Rules, đổi stack hoặc thêm dependency/dịch vụ khi chưa được chấp thuận.
4. Với yêu cầu chưa rõ, nêu giả định. Với quyết định ảnh hưởng đến số dư, phí, lãi, hạn mức, quyền hoặc dữ liệu, phải hỏi trước.
5. Tránh refactor diện rộng. Không coi mock, dữ liệu mẫu hoặc TODO là chức năng production.
6. Báo cáo trung thực những gì đã làm và đã kiểm thử; không nói test pass nếu chưa chạy.
7. Mỗi khi hoàn thành yêu cầu thì thực hiện git lưu trữ phiên bản dự án vừa thay đổi

## 3. Kiến trúc và công nghệ
Giữ kiến trúc **Modular Monolith**: một ứng dụng Flutter, một backend Spring Boot và một PostgreSQL. Không tách microservices cho MVP.

- **Mobile:** Flutter/Dart, Riverpod, go_router, Dio.
- **Backend:** Java 21, Spring Boot 3, Spring Security, Spring Data JPA, Flyway, Maven Wrapper.
- **Database:** PostgreSQL — nguồn dữ liệu chính thức cho số dư và sổ cái.
- **Dev tools:** VS Code, Flutter SDK, JDK 21, Android SDK/Emulator, Git, Docker Compose.
- **Scheduled jobs:** Spring Scheduler; dùng PostgreSQL/outbox theo thiết kế hiện tại.

Không mặc định thêm Redis, Kafka, RabbitMQ, MinIO, API Gateway riêng, Kubernetes, monitoring stack phức tạp hoặc database thứ hai. Chỉ đề xuất khi có nhu cầu thực tế, nêu lợi ích/chi phí và chờ chấp thuận. MockBankGateway chạy trong backend, không phải service riêng.

## 4. Quy tắc nghiệp vụ tiền
- Dùng **ledger bút toán kép**; không cập nhật số dư trực tiếp để thay thế việc ghi nhận giao dịch.
- Giao dịch tài chính phải bảo đảm tính nguyên tử và kiểm soát cập nhật đồng thời.
- Dùng **idempotency** để request gửi lại không ghi nhận/trừ/cộng tiền hai lần.
- Tuân thủ trạng thái giao dịch; xử lý rõ thành công, thất bại, pending/hold, retry và đối soát.
- Không tự thay đổi phí, lãi, hạn mức, ngày đến hạn, phân bổ trả nợ hoặc điều kiện giao dịch.
- Lưu dấu vết thao tác tài chính; không sửa/xóa ledger đã ghi nhận.

## 5. Bảo mật và dữ liệu
- Kiểm tra xác thực và phân quyền ở backend, không chỉ ẩn chức năng trên mobile.
- Không hard-code secret/token/khóa trong source code; không ghi OTP, PIN, token hoặc dữ liệu định danh nhạy cảm vào log.
- Lưu token trên mobile bằng secure storage.
- Dùng dữ liệu giả cho demo; không dùng dữ liệu ngân hàng/eKYC thật khi chưa có tích hợp và lưu trữ an toàn.
- Validate input ở backend; không để lỗi trả về làm lộ thông tin nội bộ.

## 6. Quy trình cho mỗi yêu cầu
1. Xác định BR/UC/SDD liên quan và phạm vi.
2. Kiểm tra code hiện tại, nêu kế hoạch ngắn và điểm chưa rõ.
3. Triển khai thay đổi nhỏ, giữ ranh giới module.
4. Bổ sung test cho luồng thành công và lỗi quan trọng.
5. Chạy formatter, static analysis và test phù hợp; cập nhật tài liệu nếu đổi API, schema hoặc hành vi.

## 7. Ngoài phạm vi mặc định
Không tự triển khai thanh toán merchant/hóa đơn/QR thật, cổng thanh toán bên thứ ba, kết nối ngân hàng thật, chargeback/hoàn tiền, back-office hoàn chỉnh, thẻ, ngoại tệ, loyalty/voucher, public API hoặc nghiệp vụ không có trong BRD/Use Case. Tích hợp ngoài hệ thống chỉ dùng mock trong baseline.

## 8. Khi bàn giao
Tóm tắt:
- **Đã làm:** chức năng và thay đổi chính.
- **Đã kiểm thử:** lệnh đã chạy và kết quả.
- **Còn lại:** lỗi, giới hạn, phần mock hoặc quyết định cần xác nhận.

**Ưu tiên: đúng nghiệp vụ và an toàn dữ liệu trước; đơn giản, dễ bảo trì sau; không phức tạp hóa khi chưa cần.**
