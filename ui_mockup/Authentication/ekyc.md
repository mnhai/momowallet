# Xác thực CCCD (eKYC)

**Module:** Đăng nhập và bảo mật  
**PNG:** `ekyc.png`  
**Use Case / API annotation in source:** `SYS-02 · POST /ekyc/{id}/submit`

![Xác thực CCCD (eKYC)](ekyc.png)

## Bố cục màn hình
- Khung điện thoại dọc, kích thước thiết kế gốc **206 × 440 px**; ảnh PNG xuất ở độ phân giải **618 × 1320 px** (3×).
- Thanh trạng thái hiển thị thời gian `9:41` và biểu tượng sóng.
- Có thanh tiêu đề phía trên: Xác thực danh tính.

## Nội dung hiển thị

- 1
- Mặt trước
- 2
- Mặt sau
- 3
- Chân dung
- Đặt CCCD vừa khung
- Đủ sáng, không lóa, rõ 4 góc
- Chụp ảnh
- Chọn từ thư viện
- Lần thử 1/3

## Thành phần UI được sử dụng

- Primary button × 1; Secondary button × 1; Chip / segmented option × 2
- Nhãn CTA chính: Chụp ảnh
- Nhãn CTA phụ: Chọn từ thư viện
- Tùy chọn/chip: 2 · 3
- Icon keys trong HTML gốc (Tabler-style): `antenna-bars-5`, `arrow-left`, `dots`, `id`, `camera`.

## Liên kết nghiệp vụ / API
- Mockup ghi chú: `SYS-02 · POST /ekyc/{id}/submit`.
- Đây là nhãn tham chiếu trên bản mockup, không phải bằng chứng endpoint đã tồn tại hoặc đang hoạt động. Đối chiếu BRD, Use Case và SDD trước khi triển khai.

## Lưu ý triển khai cho AI frontend
- Dùng PNG làm nguồn tham chiếu thị giác; không tự thay đổi thứ bậc nội dung, khoảng cách, kích thước, màu sắc hoặc bố cục nếu chưa có yêu cầu.
- Các nút, field, chip và trạng thái trong hình là thành phần minh họa của mockup tĩnh. HTML gốc không cung cấp đầy đủ logic tương tác, validation, loading, error hay điều hướng cho màn hình này.
- Không tự suy diễn hành vi nghiệp vụ còn thiếu từ hình ảnh. Lấy hành vi từ BRD/Use Case; nếu tài liệu nghiệp vụ chưa quy định thì đánh dấu cần xác nhận.
