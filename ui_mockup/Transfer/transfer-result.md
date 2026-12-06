# Kết quả giao dịch

**Module:** Chuyển tiền  
**PNG:** `transfer-result.png`  
**Use Case / API annotation in source:** `QT-GD-01 · GET /transactions/{code}`

![Kết quả giao dịch](transfer-result.png)

## Bố cục màn hình
- Khung điện thoại dọc, kích thước thiết kế gốc **206 × 440 px**; ảnh PNG xuất ở độ phân giải **618 × 1320 px** (3×).
- Thanh trạng thái hiển thị thời gian `9:41` và biểu tượng sóng.
- Không có thanh tiêu đề dạng trang con; nội dung bắt đầu trực tiếp bên dưới status bar.

## Nội dung hiển thị

- Chuyển tiền thành công
- 1.000.000đ
- Người nhận
- Nguyễn V* A
- Thời gian
- 10/11/2026 09:30
- Nội dung
- Tiền ăn trưa
- Mã GD
- TX261110K7Q2M9XA
- Xem chi tiết
- Về trang chủ
- Nếu Đang xử lý: app tự kiểm tra lại, không gửi lại yêu cầu.

## Thành phần UI được sử dụng

- Card × 1; Primary button × 1; Secondary button × 1
- Nhãn CTA chính: Về trang chủ
- Nhãn CTA phụ: Xem chi tiết
- Icon keys trong HTML gốc (Tabler-style): `antenna-bars-5`, `check`.

## Liên kết nghiệp vụ / API
- Mockup ghi chú: `QT-GD-01 · GET /transactions/{code}`.
- Đây là nhãn tham chiếu trên bản mockup, không phải bằng chứng endpoint đã tồn tại hoặc đang hoạt động. Đối chiếu BRD, Use Case và SDD trước khi triển khai.

## Lưu ý triển khai cho AI frontend
- Dùng PNG làm nguồn tham chiếu thị giác; không tự thay đổi thứ bậc nội dung, khoảng cách, kích thước, màu sắc hoặc bố cục nếu chưa có yêu cầu.
- Các nút, field, chip và trạng thái trong hình là thành phần minh họa của mockup tĩnh. HTML gốc không cung cấp đầy đủ logic tương tác, validation, loading, error hay điều hướng cho màn hình này.
- Không tự suy diễn hành vi nghiệp vụ còn thiếu từ hình ảnh. Lấy hành vi từ BRD/Use Case; nếu tài liệu nghiệp vụ chưa quy định thì đánh dấu cần xác nhận.
