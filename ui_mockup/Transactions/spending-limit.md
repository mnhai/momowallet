# Hạn mức chi tiêu

**Module:** Lịch sử và chi tiêu  
**PNG:** `spending-limit.png`  
**Use Case / API annotation in source:** `EXP-04 · POST /expense/limits`

![Hạn mức chi tiêu](spending-limit.png)

## Bố cục màn hình
- Khung điện thoại dọc, kích thước thiết kế gốc **206 × 440 px**; ảnh PNG xuất ở độ phân giải **618 × 1320 px** (3×).
- Thanh trạng thái hiển thị thời gian `9:41` và biểu tượng sóng.
- Có thanh tiêu đề phía trên: Hạn mức chi tiêu.
- Có bottom navigation: Ví · Lịch sử · Chi tiêu · Tôi.

## Nội dung hiển thị

- Tháng 11
- Đã chi
- 5.640.000 / 6.000.000
- Đã dùng hơn 80%
- Tạo hạn mức mới
- Kỳ: Theo tháng
- Số tiền: 6.000.000 đ
- Thấp hơn mức đã chi sẽ cần bạn xác nhận lại.
- Lưu hạn mức

## Thành phần UI được sử dụng

- Card × 1; Input-like field × 2; Primary button × 1; Progress bar × 1; Bottom navigation × 1
- Nhãn CTA chính: Lưu hạn mức
- Nội dung field: Kỳ: Theo tháng · Số tiền: 6.000.000 đ
- Icon keys trong HTML gốc (Tabler-style): `antenna-bars-5`, `arrow-left`, `dots`, `chevron-down`, `wallet`, `receipt`, `chart-pie`, `user`.

## Liên kết nghiệp vụ / API
- Mockup ghi chú: `EXP-04 · POST /expense/limits`.
- Đây là nhãn tham chiếu trên bản mockup, không phải bằng chứng endpoint đã tồn tại hoặc đang hoạt động. Đối chiếu BRD, Use Case và SDD trước khi triển khai.

## Lưu ý triển khai cho AI frontend
- Dùng PNG làm nguồn tham chiếu thị giác; không tự thay đổi thứ bậc nội dung, khoảng cách, kích thước, màu sắc hoặc bố cục nếu chưa có yêu cầu.
- Các nút, field, chip và trạng thái trong hình là thành phần minh họa của mockup tĩnh. HTML gốc không cung cấp đầy đủ logic tương tác, validation, loading, error hay điều hướng cho màn hình này.
- Không tự suy diễn hành vi nghiệp vụ còn thiếu từ hình ảnh. Lấy hành vi từ BRD/Use Case; nếu tài liệu nghiệp vụ chưa quy định thì đánh dấu cần xác nhận.
