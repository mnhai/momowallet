# Xác nhận và nhập PIN

**Module:** Chuyển tiền  
**PNG:** `confirm-transfer-pin.png`  
**Use Case / API annotation in source:** `TRX-01 · POST /transfers (Idempotency-Key)`

![Xác nhận và nhập PIN](confirm-transfer-pin.png)

## Bố cục màn hình
- Khung điện thoại dọc, kích thước thiết kế gốc **206 × 440 px**; ảnh PNG xuất ở độ phân giải **618 × 1320 px** (3×).
- Thanh trạng thái hiển thị thời gian `9:41` và biểu tượng sóng.
- Có thanh tiêu đề phía trên: Xác nhận.
- Có lớp phủ tối và bottom sheet/modal dùng cho bước xác thực hoặc xác nhận.

## Nội dung hiển thị

- Người nhận
- Nguyễn V* A
- Số tiền
- 1.000.000đ
- Phí
- 0đ
- Tổng trừ
- [Bottom sheet] Nhập mã PIN
- [Bottom sheet] 1
- [Bottom sheet] 2
- [Bottom sheet] 3
- [Bottom sheet] 4
- [Bottom sheet] 5
- [Bottom sheet] 6
- [Bottom sheet] 7
- [Bottom sheet] 8
- [Bottom sheet] 9
- [Bottom sheet] 0

## Thành phần UI được sử dụng

- Card × 1; Bottom sheet × 1
- Icon keys trong HTML gốc (Tabler-style): `antenna-bars-5`, `arrow-left`, `dots`, `backspace`.

## Liên kết nghiệp vụ / API
- Mockup ghi chú: `TRX-01 · POST /transfers (Idempotency-Key)`.
- Đây là nhãn tham chiếu trên bản mockup, không phải bằng chứng endpoint đã tồn tại hoặc đang hoạt động. Đối chiếu BRD, Use Case và SDD trước khi triển khai.

## Lưu ý triển khai cho AI frontend
- Dùng PNG làm nguồn tham chiếu thị giác; không tự thay đổi thứ bậc nội dung, khoảng cách, kích thước, màu sắc hoặc bố cục nếu chưa có yêu cầu.
- Các nút, field, chip và trạng thái trong hình là thành phần minh họa của mockup tĩnh. HTML gốc không cung cấp đầy đủ logic tương tác, validation, loading, error hay điều hướng cho màn hình này.
- Không tự suy diễn hành vi nghiệp vụ còn thiếu từ hình ảnh. Lấy hành vi từ BRD/Use Case; nếu tài liệu nghiệp vụ chưa quy định thì đánh dấu cần xác nhận.
