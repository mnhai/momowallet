# Rút tiết kiệm

**Module:** Tiết kiệm  
**PNG:** `withdraw-savings.png`  
**Use Case / API annotation in source:** `SAV-04 · POST /savings/.../withdraw/preview`

![Rút tiết kiệm](withdraw-savings.png)

## Bố cục màn hình
- Khung điện thoại dọc, kích thước thiết kế gốc **206 × 440 px**; ảnh PNG xuất ở độ phân giải **618 × 1320 px** (3×).
- Thanh trạng thái hiển thị thời gian `9:41` và biểu tượng sóng.
- Có thanh tiêu đề phía trên: Rút tiết kiệm.

## Nội dung hiển thị

- Khoản gửi
- 10.000.000đ · 6 tháng
- Đã gửi 60 ngày
- Rút trước hạn: phần rút chỉ hưởng lãi 0,1%/năm.
- Rút một phần
- Rút toàn bộ
- 4.000.000 đ
- Lãi nhận
- 657đ
- Tổng nhận
- 4.000.657đ
- Còn gửi
- 6.000.000đ
- Phần còn lại giữ lãi 5,5% và ngày đáo hạn cũ.
- Xác nhận rút

## Thành phần UI được sử dụng

- Card × 2; Input-like field × 1; Primary button × 1; Chip / segmented option × 2
- Nhãn CTA chính: Xác nhận rút
- Nội dung field: 4.000.000 đ
- Tùy chọn/chip: Rút một phần · Rút toàn bộ
- Icon keys trong HTML gốc (Tabler-style): `antenna-bars-5`, `arrow-left`, `dots`, `alert-triangle`.

## Liên kết nghiệp vụ / API
- Mockup ghi chú: `SAV-04 · POST /savings/.../withdraw/preview`.
- Đây là nhãn tham chiếu trên bản mockup, không phải bằng chứng endpoint đã tồn tại hoặc đang hoạt động. Đối chiếu BRD, Use Case và SDD trước khi triển khai.

## Lưu ý triển khai cho AI frontend
- Dùng PNG làm nguồn tham chiếu thị giác; không tự thay đổi thứ bậc nội dung, khoảng cách, kích thước, màu sắc hoặc bố cục nếu chưa có yêu cầu.
- Các nút, field, chip và trạng thái trong hình là thành phần minh họa của mockup tĩnh. HTML gốc không cung cấp đầy đủ logic tương tác, validation, loading, error hay điều hướng cho màn hình này.
- Không tự suy diễn hành vi nghiệp vụ còn thiếu từ hình ảnh. Lấy hành vi từ BRD/Use Case; nếu tài liệu nghiệp vụ chưa quy định thì đánh dấu cần xác nhận.
