# Tổng quan dư nợ

**Module:** Ví trả sau  
**PNG:** `debt-overview.png`  
**Use Case / API annotation in source:** `BNPL-04 · GET /bnpl/overview`

![Tổng quan dư nợ](debt-overview.png)

## Bố cục màn hình
- Khung điện thoại dọc, kích thước thiết kế gốc **206 × 440 px**; ảnh PNG xuất ở độ phân giải **618 × 1320 px** (3×).
- Thanh trạng thái hiển thị thời gian `9:41` và biểu tượng sóng.
- Có thanh tiêu đề phía trên: Ví trả sau.

## Nội dung hiển thị

- Hạn mức khả dụng
- 3.800.000 / 5.000.000
- Tổng dư nợ
- 1.200.000
- Đến hạn
- 450.000
- Hạn gần nhất 12/11 · còn 2 ngày
- Chọn cách trả
- Trả khoản đến hạn
- 450.000đ
- Tất toán
- 1.200.000đ
- Trả một phần
- Từ 50.000đ · khóa khi quá hạn

## Thành phần UI được sử dụng

- Card × 3; Information/list row × 3; Progress bar × 1
- Icon keys trong HTML gốc (Tabler-style): `antenna-bars-5`, `arrow-left`, `dots`, `calendar-due`, `chevron-right`, `circle-check`, `adjustments`.

## Liên kết nghiệp vụ / API
- Mockup ghi chú: `BNPL-04 · GET /bnpl/overview`.
- Đây là nhãn tham chiếu trên bản mockup, không phải bằng chứng endpoint đã tồn tại hoặc đang hoạt động. Đối chiếu BRD, Use Case và SDD trước khi triển khai.

## Lưu ý triển khai cho AI frontend
- Dùng PNG làm nguồn tham chiếu thị giác; không tự thay đổi thứ bậc nội dung, khoảng cách, kích thước, màu sắc hoặc bố cục nếu chưa có yêu cầu.
- Các nút, field, chip và trạng thái trong hình là thành phần minh họa của mockup tĩnh. HTML gốc không cung cấp đầy đủ logic tương tác, validation, loading, error hay điều hướng cho màn hình này.
- Không tự suy diễn hành vi nghiệp vụ còn thiếu từ hình ảnh. Lấy hành vi từ BRD/Use Case; nếu tài liệu nghiệp vụ chưa quy định thì đánh dấu cần xác nhận.
