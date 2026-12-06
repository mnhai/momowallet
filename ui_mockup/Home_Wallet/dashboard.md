# Trang chủ

**Module:** Trang chủ và ví  
**PNG:** `dashboard.png`  
**Use Case / API annotation in source:** `TRX · GET /wallet`

![Trang chủ](dashboard.png)

## Bố cục màn hình
- Khung điện thoại dọc, kích thước thiết kế gốc **206 × 440 px**; ảnh PNG xuất ở độ phân giải **618 × 1320 px** (3×).
- Thanh trạng thái hiển thị thời gian `9:41` và biểu tượng sóng.
- Không có thanh tiêu đề dạng trang con; nội dung bắt đầu trực tiếp bên dưới status bar.
- Có bottom navigation: Ví · Lịch sử · Chi tiêu · Tôi.

## Nội dung hiển thị

- MN
- Xin chào
- Minh Nguyễn
- Số dư ví
- 12.450.000đ
- Hạn mức chuyển còn 49.000.000đ/ngày
- Chuyển
- Nạp
- Rút
- Thanh toán
- Tiết kiệm
- Quỹ nhóm
- Trả sau
- Gần đây
- Nguyễn V* A
- 09:30
- -1.000.000
- Vietcombank
- Đang xử lý
- +500.000

## Thành phần UI được sử dụng

- Hero/balance panel × 1; Card × 3; Information/list row × 2; Bottom navigation × 1
- Icon keys trong HTML gốc (Tabler-style): `antenna-bars-5`, `bell`, `eye`, `send`, `plus`, `building-bank`, `credit-card`, `pig-money`, `users-group`, `clock-dollar`, `arrow-up-right`, `arrow-down-left`, `wallet`, `receipt`, `chart-pie`, `user`.

## Liên kết nghiệp vụ / API
- Mockup ghi chú: `TRX · GET /wallet`.
- Đây là nhãn tham chiếu trên bản mockup, không phải bằng chứng endpoint đã tồn tại hoặc đang hoạt động. Đối chiếu BRD, Use Case và SDD trước khi triển khai.

## Lưu ý triển khai cho AI frontend
- Dùng PNG làm nguồn tham chiếu thị giác; không tự thay đổi thứ bậc nội dung, khoảng cách, kích thước, màu sắc hoặc bố cục nếu chưa có yêu cầu.
- Các nút, field, chip và trạng thái trong hình là thành phần minh họa của mockup tĩnh. HTML gốc không cung cấp đầy đủ logic tương tác, validation, loading, error hay điều hướng cho màn hình này.
- Không tự suy diễn hành vi nghiệp vụ còn thiếu từ hình ảnh. Lấy hành vi từ BRD/Use Case; nếu tài liệu nghiệp vụ chưa quy định thì đánh dấu cần xác nhận.
