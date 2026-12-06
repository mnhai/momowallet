# Đăng nhập

**Module:** Đăng nhập và bảo mật  
**PNG:** `login.png`  
**Use Case / API annotation in source:** `ACC-02 · POST /auth/login`

![Đăng nhập](login.png)

## Bố cục màn hình
- Khung điện thoại dọc, kích thước thiết kế gốc **206 × 440 px**; ảnh PNG xuất ở độ phân giải **618 × 1320 px** (3×).
- Thanh trạng thái hiển thị thời gian `9:41` và biểu tượng sóng.
- Không có thanh tiêu đề dạng trang con; nội dung bắt đầu trực tiếp bên dưới status bar.

## Nội dung hiển thị

- Chào mừng trở lại
- Đăng nhập để tiếp tục
- Số điện thoại hoặc email
- Mật khẩu
- Quên mật khẩu?
- Đăng nhập
- Dùng FaceID hoặc vân tay
- Chưa có tài khoản? Đăng ký
- Sai 5 lần sẽ bị khóa 15 phút

## Thành phần UI được sử dụng

- Input-like field × 2; Primary button × 1; Secondary button × 1
- Nhãn CTA chính: Đăng nhập
- Nhãn CTA phụ: Dùng FaceID hoặc vân tay
- Nội dung field: Số điện thoại hoặc email · Mật khẩu
- Icon keys trong HTML gốc (Tabler-style): `antenna-bars-5`, `wallet`, `user`, `eye`, `face-id`.

## Liên kết nghiệp vụ / API
- Mockup ghi chú: `ACC-02 · POST /auth/login`.
- Đây là nhãn tham chiếu trên bản mockup, không phải bằng chứng endpoint đã tồn tại hoặc đang hoạt động. Đối chiếu BRD, Use Case và SDD trước khi triển khai.

## Lưu ý triển khai cho AI frontend
- Dùng PNG làm nguồn tham chiếu thị giác; không tự thay đổi thứ bậc nội dung, khoảng cách, kích thước, màu sắc hoặc bố cục nếu chưa có yêu cầu.
- Các nút, field, chip và trạng thái trong hình là thành phần minh họa của mockup tĩnh. HTML gốc không cung cấp đầy đủ logic tương tác, validation, loading, error hay điều hướng cho màn hình này.
- Không tự suy diễn hành vi nghiệp vụ còn thiếu từ hình ảnh. Lấy hành vi từ BRD/Use Case; nếu tài liệu nghiệp vụ chưa quy định thì đánh dấu cần xác nhận.
