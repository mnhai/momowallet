# Thống kê chi tiêu

**Module:** Lịch sử và chi tiêu  
**PNG:** `expense-statistics.png`  
**Use Case / API annotation in source:** `EXP-03 · GET /expense/stats`

![Thống kê chi tiêu](expense-statistics.png)

## Bố cục màn hình
- Khung điện thoại dọc, kích thước thiết kế gốc **206 × 440 px**; ảnh PNG xuất ở độ phân giải **618 × 1320 px** (3×).
- Thanh trạng thái hiển thị thời gian `9:41` và biểu tượng sóng.
- Có thanh tiêu đề phía trên: Chi tiêu.
- Có bottom navigation: Ví · Lịch sử · Chi tiêu · Tôi.

## Nội dung hiển thị

- Tháng 11/2026
- Thu
- 8.200.000
- Chi
- 5.640.000
- Theo danh mục
- Ăn uống
- 38%
- Di chuyển
- 22%
- Mua sắm
- 18%
- Hóa đơn
- 12%
- Khác
- 10%

## Thành phần UI được sử dụng

- Card × 2; Progress bar × 5; Bottom navigation × 1
- Icon keys trong HTML gốc (Tabler-style): `antenna-bars-5`, `chevron-left`, `chevron-right`, `wallet`, `receipt`, `chart-pie`, `user`.

## Liên kết nghiệp vụ / API
- Mockup ghi chú: `EXP-03 · GET /expense/stats`.
- Đây là nhãn tham chiếu trên bản mockup, không phải bằng chứng endpoint đã tồn tại hoặc đang hoạt động. Đối chiếu BRD, Use Case và SDD trước khi triển khai.

## Lưu ý triển khai cho AI frontend
- Dùng PNG làm nguồn tham chiếu thị giác; không tự thay đổi thứ bậc nội dung, khoảng cách, kích thước, màu sắc hoặc bố cục nếu chưa có yêu cầu.
- Các nút, field, chip và trạng thái trong hình là thành phần minh họa của mockup tĩnh. HTML gốc không cung cấp đầy đủ logic tương tác, validation, loading, error hay điều hướng cho màn hình này.
- Không tự suy diễn hành vi nghiệp vụ còn thiếu từ hình ảnh. Lấy hành vi từ BRD/Use Case; nếu tài liệu nghiệp vụ chưa quy định thì đánh dấu cần xác nhận.
