# Tổng quan tiết kiệm

**Module:** Tiết kiệm  
**PNG:** `savings-overview.png`  
**Use Case / API annotation in source:** `SAV-03 · GET /savings`

![Tổng quan tiết kiệm](savings-overview.png)

## Bố cục màn hình
- Khung điện thoại dọc, kích thước thiết kế gốc **206 × 440 px**; ảnh PNG xuất ở độ phân giải **618 × 1320 px** (3×).
- Thanh trạng thái hiển thị thời gian `9:41` và biểu tượng sóng.
- Có thanh tiêu đề phía trên: Tiết kiệm.

## Nội dung hiển thị

- Ví Tài Lộc
- 1%/năm
- 3.200.000đ
- Lãi tháng này 877đ
- Gửi vào
- Rút ra
- Khoản kỳ hạn
- 10.000.000đ · 6 tháng
- 5,5%/năm · đến 15/03/2027
- Đang gửi
- 5.000.000đ · 3 tháng
- Đến hạn 20/11/2026
- Sắp đến hạn
- Mở sổ tiết kiệm mới

## Thành phần UI được sử dụng

- Hero/balance panel × 1; Information/list row × 2; Primary button × 1; Secondary button × 2
- Nhãn CTA chính: Mở sổ tiết kiệm mới
- Nhãn CTA phụ: Gửi vào · Rút ra
- Icon keys trong HTML gốc (Tabler-style): `antenna-bars-5`, `arrow-left`, `dots`, `lock`.

## Liên kết nghiệp vụ / API
- Mockup ghi chú: `SAV-03 · GET /savings`.
- Đây là nhãn tham chiếu trên bản mockup, không phải bằng chứng endpoint đã tồn tại hoặc đang hoạt động. Đối chiếu BRD, Use Case và SDD trước khi triển khai.

## Lưu ý triển khai cho AI frontend
- Dùng PNG làm nguồn tham chiếu thị giác; không tự thay đổi thứ bậc nội dung, khoảng cách, kích thước, màu sắc hoặc bố cục nếu chưa có yêu cầu.
- Các nút, field, chip và trạng thái trong hình là thành phần minh họa của mockup tĩnh. HTML gốc không cung cấp đầy đủ logic tương tác, validation, loading, error hay điều hướng cho màn hình này.
- Không tự suy diễn hành vi nghiệp vụ còn thiếu từ hình ảnh. Lấy hành vi từ BRD/Use Case; nếu tài liệu nghiệp vụ chưa quy định thì đánh dấu cần xác nhận.
