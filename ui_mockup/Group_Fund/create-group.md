# Tạo nhóm

**Module:** Quỹ nhóm  
**PNG:** `create-group.png`  
**Use Case / API annotation in source:** `GRP-01 · POST /groups`

![Tạo nhóm](create-group.png)

## Bố cục màn hình
- Khung điện thoại dọc, kích thước thiết kế gốc **206 × 440 px**; ảnh PNG xuất ở độ phân giải **618 × 1320 px** (3×).
- Thanh trạng thái hiển thị thời gian `9:41` và biểu tượng sóng.
- Có thanh tiêu đề phía trên: Tạo nhóm.

## Nội dung hiển thị

- Tên nhóm
- Mục tiêu: 10.000.000 đ
- Đóng góp tối thiểu: 100.000 đ
- Rút tối đa mỗi lần: 1.000.000 đ
- Quy tắc đóng góp, rút quỹ
- Mời thành viên
- 0902 111 222
- 0903 333 444
- + Thêm
- Tối đa 50 thành viên
- Tạo nhóm

## Thành phần UI được sử dụng

- Input-like field × 5; Primary button × 1; Chip / segmented option × 3
- Nhãn CTA chính: Tạo nhóm
- Nội dung field: Tên nhóm · Mục tiêu: 10.000.000 đ · Đóng góp tối thiểu: 100.000 đ · Rút tối đa mỗi lần: 1.000.000 đ · Quy tắc đóng góp, rút quỹ
- Tùy chọn/chip: 0902 111 222 · 0903 333 444 · + Thêm
- Icon keys trong HTML gốc (Tabler-style): `antenna-bars-5`, `arrow-left`, `dots`, `target`.

## Liên kết nghiệp vụ / API
- Mockup ghi chú: `GRP-01 · POST /groups`.
- Đây là nhãn tham chiếu trên bản mockup, không phải bằng chứng endpoint đã tồn tại hoặc đang hoạt động. Đối chiếu BRD, Use Case và SDD trước khi triển khai.

## Lưu ý triển khai cho AI frontend
- Dùng PNG làm nguồn tham chiếu thị giác; không tự thay đổi thứ bậc nội dung, khoảng cách, kích thước, màu sắc hoặc bố cục nếu chưa có yêu cầu.
- Các nút, field, chip và trạng thái trong hình là thành phần minh họa của mockup tĩnh. HTML gốc không cung cấp đầy đủ logic tương tác, validation, loading, error hay điều hướng cho màn hình này.
- Không tự suy diễn hành vi nghiệp vụ còn thiếu từ hình ảnh. Lấy hành vi từ BRD/Use Case; nếu tài liệu nghiệp vụ chưa quy định thì đánh dấu cần xác nhận.
