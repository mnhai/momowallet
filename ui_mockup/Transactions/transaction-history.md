# Lịch sử giao dịch

**Module:** Lịch sử và chi tiêu  
**PNG:** `transaction-history.png`  
**Use Case / API annotation in source:** `EXP-01 · GET /transactions`

![Lịch sử giao dịch](transaction-history.png)

## Bố cục màn hình
- Khung điện thoại dọc, kích thước thiết kế gốc **206 × 440 px**; ảnh PNG xuất ở độ phân giải **618 × 1320 px** (3×).
- Thanh trạng thái hiển thị thời gian `9:41` và biểu tượng sóng.
- Có thanh tiêu đề phía trên: Lịch sử.
- Có bottom navigation: Ví · Lịch sử · Chi tiêu · Tôi.

## Nội dung hiển thị

- Tất cả
- Chuyển
- Nạp
- Rút
- Hôm nay
- Nguyễn V* A
- Ăn uống · 09:30
- -1.000.000
- Vietcombank
- Đang xử lý
- +500.000
- Hôm qua
- Trần T* B
- Nhận tiền
- +200.000
- Techcombank
- Rút tiền
- -2.000.000

## Thành phần UI được sử dụng

- Information/list row × 4; Chip / segmented option × 4; Bottom navigation × 1
- Tùy chọn/chip: Tất cả · Chuyển · Nạp · Rút
- Icon keys trong HTML gốc (Tabler-style): `antenna-bars-5`, `arrow-left`, `filter`, `arrow-up-right`, `arrow-down-left`, `building-bank`, `wallet`, `receipt`, `chart-pie`, `user`.

## Liên kết nghiệp vụ / API
- Mockup ghi chú: `EXP-01 · GET /transactions`.
- Đây là nhãn tham chiếu trên bản mockup, không phải bằng chứng endpoint đã tồn tại hoặc đang hoạt động. Đối chiếu BRD, Use Case và SDD trước khi triển khai.

## Lưu ý triển khai cho AI frontend
- Dùng PNG làm nguồn tham chiếu thị giác; không tự thay đổi thứ bậc nội dung, khoảng cách, kích thước, màu sắc hoặc bố cục nếu chưa có yêu cầu.
- Các nút, field, chip và trạng thái trong hình là thành phần minh họa của mockup tĩnh. HTML gốc không cung cấp đầy đủ logic tương tác, validation, loading, error hay điều hướng cho màn hình này.
- Không tự suy diễn hành vi nghiệp vụ còn thiếu từ hình ảnh. Lấy hành vi từ BRD/Use Case; nếu tài liệu nghiệp vụ chưa quy định thì đánh dấu cần xác nhận.
