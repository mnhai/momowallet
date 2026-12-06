# Ngân hàng liên kết

**Module:** Trang chủ và ví  
**PNG:** `linked-banks.png`  
**Use Case / API annotation in source:** `ACC-07/08 · GET /bank-links`

![Ngân hàng liên kết](linked-banks.png)

## Bố cục màn hình
- Khung điện thoại dọc, kích thước thiết kế gốc **206 × 440 px**; ảnh PNG xuất ở độ phân giải **618 × 1320 px** (3×).
- Thanh trạng thái hiển thị thời gian `9:41` và biểu tượng sóng.
- Có thanh tiêu đề phía trên: Ngân hàng liên kết.

## Nội dung hiển thị

- Vietcombank
- ****6789
- Đang liên kết
- Techcombank
- ****1122
- BIDV
- ****3344
- Đang hủy
- Thêm ngân hàng
- Không thể hủy liên kết khi còn giao dịch đang xử lý.

## Thành phần UI được sử dụng

- Information/list row × 3
- Icon keys trong HTML gốc (Tabler-style): `antenna-bars-5`, `arrow-left`, `dots`, `building-bank`, `plus`.

## Liên kết nghiệp vụ / API
- Mockup ghi chú: `ACC-07/08 · GET /bank-links`.
- Đây là nhãn tham chiếu trên bản mockup, không phải bằng chứng endpoint đã tồn tại hoặc đang hoạt động. Đối chiếu BRD, Use Case và SDD trước khi triển khai.

## Lưu ý triển khai cho AI frontend
- Dùng PNG làm nguồn tham chiếu thị giác; không tự thay đổi thứ bậc nội dung, khoảng cách, kích thước, màu sắc hoặc bố cục nếu chưa có yêu cầu.
- Các nút, field, chip và trạng thái trong hình là thành phần minh họa của mockup tĩnh. HTML gốc không cung cấp đầy đủ logic tương tác, validation, loading, error hay điều hướng cho màn hình này.
- Không tự suy diễn hành vi nghiệp vụ còn thiếu từ hình ảnh. Lấy hành vi từ BRD/Use Case; nếu tài liệu nghiệp vụ chưa quy định thì đánh dấu cần xác nhận.
