# Nhập người nhận

**Module:** Chuyển tiền  
**PNG:** `enter-recipient.png`  
**Use Case / API annotation in source:** `TRX-01 · GET /recipients/lookup`

![Nhập người nhận](enter-recipient.png)

## Bố cục màn hình
- Khung điện thoại dọc, kích thước thiết kế gốc **206 × 440 px**; ảnh PNG xuất ở độ phân giải **618 × 1320 px** (3×).
- Thanh trạng thái hiển thị thời gian `9:41` và biểu tượng sóng.
- Có thanh tiêu đề phía trên: Chuyển tiền.

## Nội dung hiển thị

- 0901 234 567
- NA
- Nguyễn V* A
- Ví +84 90***4567
- Số tiền
- 1.000.000 đ
- Tiền ăn trưa
- Ăn uống
- Di chuyển
- Khác
- Tối đa 20.000.000đ mỗi lần
- Tiếp tục

## Thành phần UI được sử dụng

- Card × 1; Input-like field × 3; Primary button × 1; Chip / segmented option × 3
- Nhãn CTA chính: Tiếp tục
- Nội dung field: 0901 234 567 · 1.000.000 đ · Tiền ăn trưa
- Tùy chọn/chip: Ăn uống · Di chuyển · Khác
- Icon keys trong HTML gốc (Tabler-style): `antenna-bars-5`, `arrow-left`, `dots`, `phone`, `circle-check`, `pencil`.

## Liên kết nghiệp vụ / API
- Mockup ghi chú: `TRX-01 · GET /recipients/lookup`.
- Đây là nhãn tham chiếu trên bản mockup, không phải bằng chứng endpoint đã tồn tại hoặc đang hoạt động. Đối chiếu BRD, Use Case và SDD trước khi triển khai.

## Lưu ý triển khai cho AI frontend
- Dùng PNG làm nguồn tham chiếu thị giác; không tự thay đổi thứ bậc nội dung, khoảng cách, kích thước, màu sắc hoặc bố cục nếu chưa có yêu cầu.
- Các nút, field, chip và trạng thái trong hình là thành phần minh họa của mockup tĩnh. HTML gốc không cung cấp đầy đủ logic tương tác, validation, loading, error hay điều hướng cho màn hình này.
- Không tự suy diễn hành vi nghiệp vụ còn thiếu từ hình ảnh. Lấy hành vi từ BRD/Use Case; nếu tài liệu nghiệp vụ chưa quy định thì đánh dấu cần xác nhận.
