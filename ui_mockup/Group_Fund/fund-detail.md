# Chi tiết quỹ

**Module:** Quỹ nhóm  
**PNG:** `fund-detail.png`  
**Use Case / API annotation in source:** `FUND-03/04 · POST /groups/{id}/topups`

![Chi tiết quỹ](fund-detail.png)

## Bố cục màn hình
- Khung điện thoại dọc, kích thước thiết kế gốc **206 × 440 px**; ảnh PNG xuất ở độ phân giải **618 × 1320 px** (3×).
- Thanh trạng thái hiển thị thời gian `9:41` và biểu tượng sóng.
- Có thanh tiêu đề phía trên: Quỹ lớp 12A.

## Nội dung hiển thị

- Số dư quỹ
- 4.800.000đ
- Mục tiêu
- 48% của 10.000.000
- Nạp quỹ
- Rút quỹ
- Rút quỹ chỉ dành cho trưởng nhóm
- Hoạt động gần đây
- Lan nạp quỹ
- Hôm nay
- +200.000
- Hùng nạp quỹ
- Hôm qua
- +500.000
- Trưởng nhóm rút
- 07/11
- -300.000

## Thành phần UI được sử dụng

- Hero/balance panel × 1; Information/list row × 3; Primary button × 1; Secondary button × 1; Progress bar × 1
- Nhãn CTA chính: Nạp quỹ
- Nhãn CTA phụ: Rút quỹ
- Icon keys trong HTML gốc (Tabler-style): `antenna-bars-5`, `arrow-left`, `dots`, `arrow-down-left`, `arrow-up-right`.

## Liên kết nghiệp vụ / API
- Mockup ghi chú: `FUND-03/04 · POST /groups/{id}/topups`.
- Đây là nhãn tham chiếu trên bản mockup, không phải bằng chứng endpoint đã tồn tại hoặc đang hoạt động. Đối chiếu BRD, Use Case và SDD trước khi triển khai.

## Lưu ý triển khai cho AI frontend
- Dùng PNG làm nguồn tham chiếu thị giác; không tự thay đổi thứ bậc nội dung, khoảng cách, kích thước, màu sắc hoặc bố cục nếu chưa có yêu cầu.
- Các nút, field, chip và trạng thái trong hình là thành phần minh họa của mockup tĩnh. HTML gốc không cung cấp đầy đủ logic tương tác, validation, loading, error hay điều hướng cho màn hình này.
- Không tự suy diễn hành vi nghiệp vụ còn thiếu từ hình ảnh. Lấy hành vi từ BRD/Use Case; nếu tài liệu nghiệp vụ chưa quy định thì đánh dấu cần xác nhận.
