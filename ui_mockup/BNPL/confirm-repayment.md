# Xác nhận trả nợ

**Module:** Ví trả sau  
**PNG:** `confirm-repayment.png`  
**Use Case / API annotation in source:** `BNPL-04.1 · POST /bnpl/repayments`

![Xác nhận trả nợ](confirm-repayment.png)

## Bố cục màn hình
- Khung điện thoại dọc, kích thước thiết kế gốc **206 × 440 px**; ảnh PNG xuất ở độ phân giải **618 × 1320 px** (3×).
- Thanh trạng thái hiển thị thời gian `9:41` và biểu tượng sóng.
- Có thanh tiêu đề phía trên: Xác nhận trả nợ.

## Nội dung hiển thị

- Trả khoản đến hạn
- Điện (mô phỏng) · hạn 12/11
- 450.000đ
- Dư nợ còn lại
- 750.000đ
- Nguồn tiền
- Ví chính
- Khả dụng 12.450.000đ
- Vietcombank
- ****6789
- Báo giá hết hạn sau 04:52
- Xác nhận trả nợ
- Cần xác thực PIN hoặc OTP

## Thành phần UI được sử dụng

- Card × 3; Primary button × 1
- Nhãn CTA chính: Xác nhận trả nợ
- Icon keys trong HTML gốc (Tabler-style): `antenna-bars-5`, `arrow-left`, `dots`, `circle-check`.

## Liên kết nghiệp vụ / API
- Mockup ghi chú: `BNPL-04.1 · POST /bnpl/repayments`.
- Đây là nhãn tham chiếu trên bản mockup, không phải bằng chứng endpoint đã tồn tại hoặc đang hoạt động. Đối chiếu BRD, Use Case và SDD trước khi triển khai.

## Lưu ý triển khai cho AI frontend
- Dùng PNG làm nguồn tham chiếu thị giác; không tự thay đổi thứ bậc nội dung, khoảng cách, kích thước, màu sắc hoặc bố cục nếu chưa có yêu cầu.
- Các nút, field, chip và trạng thái trong hình là thành phần minh họa của mockup tĩnh. HTML gốc không cung cấp đầy đủ logic tương tác, validation, loading, error hay điều hướng cho màn hình này.
- Không tự suy diễn hành vi nghiệp vụ còn thiếu từ hình ảnh. Lấy hành vi từ BRD/Use Case; nếu tài liệu nghiệp vụ chưa quy định thì đánh dấu cần xác nhận.
