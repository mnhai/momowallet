# Danh sách nhóm

**Module:** Quỹ nhóm  
**PNG:** `group-list.png`  
**Use Case / API annotation in source:** `GRP-02 · GET /groups`

![Danh sách nhóm](group-list.png)

## Bố cục màn hình
- Khung điện thoại dọc, kích thước thiết kế gốc **206 × 440 px**; ảnh PNG xuất ở độ phân giải **618 × 1320 px** (3×).
- Thanh trạng thái hiển thị thời gian `9:41` và biểu tượng sóng.
- Có thanh tiêu đề phía trên: Quỹ nhóm.

## Nội dung hiển thị

- Lời mời tham gia
- Chuyến đi Đà Lạt · từ Trần T* B
- Từ chối
- Đồng ý
- Nhóm của tôi
- Quỹ lớp 12A
- Trưởng nhóm · 8 người
- 4.800.000
- Tiền nhà
- Thành viên · 3 người
- 2.100.000
- Tham gia bằng mã nhóm

## Thành phần UI được sử dụng

- Card × 1; Information/list row × 2; Primary button × 1; Secondary button × 2
- Nhãn CTA chính: Đồng ý
- Nhãn CTA phụ: Từ chối · Tham gia bằng mã nhóm
- Icon keys trong HTML gốc (Tabler-style): `antenna-bars-5`, `arrow-left`, `plus`, `users-group`.

## Liên kết nghiệp vụ / API
- Mockup ghi chú: `GRP-02 · GET /groups`.
- Đây là nhãn tham chiếu trên bản mockup, không phải bằng chứng endpoint đã tồn tại hoặc đang hoạt động. Đối chiếu BRD, Use Case và SDD trước khi triển khai.

## Lưu ý triển khai cho AI frontend
- Dùng PNG làm nguồn tham chiếu thị giác; không tự thay đổi thứ bậc nội dung, khoảng cách, kích thước, màu sắc hoặc bố cục nếu chưa có yêu cầu.
- Các nút, field, chip và trạng thái trong hình là thành phần minh họa của mockup tĩnh. HTML gốc không cung cấp đầy đủ logic tương tác, validation, loading, error hay điều hướng cho màn hình này.
- Không tự suy diễn hành vi nghiệp vụ còn thiếu từ hình ảnh. Lấy hành vi từ BRD/Use Case; nếu tài liệu nghiệp vụ chưa quy định thì đánh dấu cần xác nhận.
