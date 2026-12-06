# Đăng ký trả sau

**Module:** Ví trả sau  
**PNG:** `bnpl-registration.png`  
**Use Case / API annotation in source:** `BNPL-01 · POST /bnpl/register`

![Đăng ký trả sau](bnpl-registration.png)

## Bố cục màn hình
- Khung điện thoại dọc, kích thước thiết kế gốc **206 × 440 px**; ảnh PNG xuất ở độ phân giải **618 × 1320 px** (3×).
- Thanh trạng thái hiển thị thời gian `9:41` và biểu tượng sóng.
- Có thanh tiêu đề phía trên: Ví trả sau.

## Nội dung hiển thị

- Mua trước, trả sau
- Hạn mức dự kiến 1.000.000 – 20.000.000đ
- Hạn thanh toán
- 30 ngày kể từ ngày mua
- Phí
- 0đ giai đoạn đầu
- Xác thực CCCD
- Bắt buộc
- Chưa xong
- Tôi đồng ý điều khoản v1.0
- Đăng ký

## Thành phần UI được sử dụng

- Hero/balance panel × 1; Information/list row × 3; Primary button × 1
- Nhãn CTA chính: Đăng ký
- Icon keys trong HTML gốc (Tabler-style): `antenna-bars-5`, `arrow-left`, `dots`, `calendar`, `coin`, `id`, `square-check`.

## Liên kết nghiệp vụ / API
- Mockup ghi chú: `BNPL-01 · POST /bnpl/register`.
- Đây là nhãn tham chiếu trên bản mockup, không phải bằng chứng endpoint đã tồn tại hoặc đang hoạt động. Đối chiếu BRD, Use Case và SDD trước khi triển khai.

## Lưu ý triển khai cho AI frontend
- Dùng PNG làm nguồn tham chiếu thị giác; không tự thay đổi thứ bậc nội dung, khoảng cách, kích thước, màu sắc hoặc bố cục nếu chưa có yêu cầu.
- Các nút, field, chip và trạng thái trong hình là thành phần minh họa của mockup tĩnh. HTML gốc không cung cấp đầy đủ logic tương tác, validation, loading, error hay điều hướng cho màn hình này.
- Không tự suy diễn hành vi nghiệp vụ còn thiếu từ hình ảnh. Lấy hành vi từ BRD/Use Case; nếu tài liệu nghiệp vụ chưa quy định thì đánh dấu cần xác nhận.
