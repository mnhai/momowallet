# Mở sổ kỳ hạn

**Module:** Tiết kiệm  
**PNG:** `open-term-deposit.png`  
**Use Case / API annotation in source:** `SAV-01 · POST /savings/term-deposits/preview`

![Mở sổ kỳ hạn](open-term-deposit.png)

## Bố cục màn hình
- Khung điện thoại dọc, kích thước thiết kế gốc **206 × 440 px**; ảnh PNG xuất ở độ phân giải **618 × 1320 px** (3×).
- Thanh trạng thái hiển thị thời gian `9:41` và biểu tượng sóng.
- Có thanh tiêu đề phía trên: Mở sổ tiết kiệm.

## Nội dung hiển thị

- Chọn kỳ hạn
- 1 tháng
- 3,5%/năm
- 3 tháng
- 4,5%/năm
- 6 tháng
- 5,5%/năm
- 12 tháng
- 6,0%/năm
- Số tiền gửi
- 10.000.000 đ
- Tối thiểu 100.000đ
- Lãi dự kiến
- 271.232đ
- Đáo hạn
- 09/05/2027
- Lãi suất mẫu, có thể cấu hình. Rút trước hạn hưởng 0,1%/năm.
- Tiếp tục

## Thành phần UI được sử dụng

- Card × 5; Input-like field × 1; Primary button × 1
- Nhãn CTA chính: Tiếp tục
- Nội dung field: 10.000.000 đ
- Icon keys trong HTML gốc (Tabler-style): `antenna-bars-5`, `arrow-left`, `dots`.

## Liên kết nghiệp vụ / API
- Mockup ghi chú: `SAV-01 · POST /savings/term-deposits/preview`.
- Đây là nhãn tham chiếu trên bản mockup, không phải bằng chứng endpoint đã tồn tại hoặc đang hoạt động. Đối chiếu BRD, Use Case và SDD trước khi triển khai.

## Lưu ý triển khai cho AI frontend
- Dùng PNG làm nguồn tham chiếu thị giác; không tự thay đổi thứ bậc nội dung, khoảng cách, kích thước, màu sắc hoặc bố cục nếu chưa có yêu cầu.
- Các nút, field, chip và trạng thái trong hình là thành phần minh họa của mockup tĩnh. HTML gốc không cung cấp đầy đủ logic tương tác, validation, loading, error hay điều hướng cho màn hình này.
- Không tự suy diễn hành vi nghiệp vụ còn thiếu từ hình ảnh. Lấy hành vi từ BRD/Use Case; nếu tài liệu nghiệp vụ chưa quy định thì đánh dấu cần xác nhận.
