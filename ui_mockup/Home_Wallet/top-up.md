# Nạp tiền

**Module:** Trang chủ và ví  
**PNG:** `top-up.png`  
**Use Case / API annotation in source:** `TRX-02 · POST /topups/preview`

![Nạp tiền](top-up.png)

## Bố cục màn hình
- Khung điện thoại dọc, kích thước thiết kế gốc **206 × 440 px**; ảnh PNG xuất ở độ phân giải **618 × 1320 px** (3×).
- Thanh trạng thái hiển thị thời gian `9:41` và biểu tượng sóng.
- Có thanh tiêu đề phía trên: Nạp tiền.

## Nội dung hiển thị

- Từ ngân hàng liên kết
- Vietcombank
- ****6789
- Techcombank
- ****1122
- Số tiền
- 500.000 đ
- 100k
- 500k
- 1tr
- 2tr
- Phí
- 0đ
- Hạn mức còn hôm nay
- 49.500.000đ
- Tiếp tục

## Thành phần UI được sử dụng

- Card × 3; Input-like field × 1; Primary button × 1; Chip / segmented option × 4
- Nhãn CTA chính: Tiếp tục
- Nội dung field: 500.000 đ
- Tùy chọn/chip: 100k · 500k · 1tr · 2tr
- Icon keys trong HTML gốc (Tabler-style): `antenna-bars-5`, `arrow-left`, `dots`, `circle-check`.

## Liên kết nghiệp vụ / API
- Mockup ghi chú: `TRX-02 · POST /topups/preview`.
- Đây là nhãn tham chiếu trên bản mockup, không phải bằng chứng endpoint đã tồn tại hoặc đang hoạt động. Đối chiếu BRD, Use Case và SDD trước khi triển khai.

## Lưu ý triển khai cho AI frontend
- Dùng PNG làm nguồn tham chiếu thị giác; không tự thay đổi thứ bậc nội dung, khoảng cách, kích thước, màu sắc hoặc bố cục nếu chưa có yêu cầu.
- Các nút, field, chip và trạng thái trong hình là thành phần minh họa của mockup tĩnh. HTML gốc không cung cấp đầy đủ logic tương tác, validation, loading, error hay điều hướng cho màn hình này.
- Không tự suy diễn hành vi nghiệp vụ còn thiếu từ hình ảnh. Lấy hành vi từ BRD/Use Case; nếu tài liệu nghiệp vụ chưa quy định thì đánh dấu cần xác nhận.
