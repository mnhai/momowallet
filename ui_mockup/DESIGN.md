# DESIGN.md — Design system của ứng dụng ví điện tử

> Tài liệu này được tạo từ `vi_dien_tu_mockup_canvas.html`. Các thông số ghi dưới đây là những gì mockup thể hiện hoặc CSS gốc quy định; không phải yêu cầu thiết kế mới.

## 1. Cách sử dụng bộ mockup với AI coding agent

1. Đọc file này trước để nắm hệ thống thiết kế chung.
2. Mở PNG và Markdown tương ứng trong từng thư mục để dựng một màn hình cụ thể.
3. Dùng BRD và Use Case làm căn cứ cho nghiệp vụ/luồng xử lý; dùng SDD làm căn cứ cho kiến trúc và công nghệ.
4. Không suy diễn nghiệp vụ từ hình ảnh. Khi mockup và tài liệu nghiệp vụ mâu thuẫn, ghi rõ điểm mâu thuẫn để người dùng quyết định.

## 2. Cấu trúc màn hình

- Mockup có **7 module × 3 màn hình = 21 màn hình**.
- Mỗi PNG là một màn hình riêng, chỉ chụp phần khung điện thoại (không kèm tab chuyển module và caption của canvas).
- Kích thước khung gốc: **206 × 440 CSS px**; kích thước PNG: **618 × 1320 px** (3×).
- Khung điện thoại có bo góc 24 px, viền mảnh và nền trắng.
- Màn hình thường gồm status bar (9:41), header tùy màn hình, vùng nội dung cuộn/stack, và bottom navigation nếu được khai báo.
- Một số màn hình dùng lớp phủ và bottom sheet cho xác thực/xác nhận.

## 3. Màu sắc

| Token | Giá trị tính từ CSS light theme | Ý nghĩa |
|---|---:|---|
| `--surface-0` | `#f9f9f7` | Canvas nền ngoài |
| `--surface-1` | `#fcfcfb` | Nền vùng trình bày |
| `--surface-2` | `#ffffff` | Nền màn hình/card |
| `--text-primary` | `#0b0b0b` | Văn bản chính |
| `--text-secondary` | `#52514e` | Văn bản phụ |
| `--text-muted` | `#898781` | Gợi ý/nhãn phụ |
| `--fill-accent` | `#2a78d6` | Nền accent / CTA chính |
| `--on-accent` | `#ffffff` | Văn bản trên accent |
| `--text-accent` | `#184f95` | Văn bản accent |
| `--bg-accent` | `#cde2fb` | Nền accent nhạt / trạng thái được nhấn |
| `--border-strong` | `hsl(from #0b0b0b h s l / 20%)` | Viền rõ |
| `--bg-success` | `#caeac7` | Nền trạng thái thành công |
| `--text-success` | `#006300` | Văn bản trạng thái thành công |
| `--bg-warning` | `#f9dca4` | Nền cảnh báo |
| `--text-warning` | `#734500` | Văn bản cảnh báo |
| `--bg-danger` | `#fad6d6` | Nền lỗi |
| `--text-danger` | `#8e2626` | Văn bản lỗi |

Ghi chú: `--border` là màu viền alpha theo CSS, không phải mã HEX cố định. Mockup mặc định render ở light theme. Không có chỉ dẫn dark theme riêng cho từng màn hình.

## 4. Typography

- Font stack: `anthropic-sans, ui-sans-serif, system-ui, -apple-system, "Segoe UI", Roboto, sans-serif`.
- Nội dung trong khung điện thoại: `11.5px`; line-height `15.525px`.
- Status bar khoảng 11 px; header trang khoảng 13 px; một số tiêu đề/số dư được tăng cỡ trực tiếp trong từng màn hình.
- Độ đậm thường dùng 400 và 500; thông tin số dư/tổng tiền hoặc tiêu đề quan trọng thường dùng weight 500.
- Font family thương hiệu không được nhúng trong HTML; sử dụng fallback hệ thống khi render.

## 5. Shape, spacing và component

| Thành phần | Quy cách CSS từ mockup |
|---|---|
| Phone frame | 206 × 440 px; border-radius 24 px; nền surface-2 |
| Status bar | Flex ngang; padding 8 px 14 px 2 px; cỡ chữ 11 px |
| Header | Flex ngang; padding 4 px 12 px 6 px; cỡ chữ 13 px; icon hai bên |
| Content body | Padding 2 px 12 px 8 px; flex-column; gap 7 px; overflow hidden |
| Card `.cd` | Nền surface-1; radius 10 px; padding 8 px 10 px; gap 4 px |
| Hero `.hero` | Nền accent; chữ on-accent; radius 12 px; padding 10 px 12 px |
| Primary button `.bt` | Nền accent; chữ on-accent; radius 8 px; padding 8 px; căn giữa |
| Secondary button `.b2` | Viền strong; radius 8 px; padding 7 px |
| Field `.in` | Viền strong; radius 8 px; padding 7 px 9 px; label và icon/hint |
| Chip `.ch` | Viền strong; radius 999 px; padding 3 px 9 px; selected dùng fill accent |
| List row `.rw` | Icon + vùng tên/mô tả + giá trị/trạng thái bên phải |
| Progress `.bar` | Thanh cao 6 px; nền border; phần tiến độ dùng fill accent (có thể override cảnh báo) |
| Bottom navigation `.nv` | Viền trên; chia đều 4 mục: Ví, Lịch sử, Chi tiêu, Tôi |
| Bottom sheet `.sh` | Bám đáy màn hình; nền surface-2; bo góc trên 16 px; padding 12 px |

## 6. Icon

- HTML gốc dùng class theo tên Tabler Icons (`ti ti-*`) và tham chiếu Tabler Icons Webfont 3.42.0 qua CDN.
- Các PNG được xuất trong môi trường không truy cập CDN, nên vị trí icon được giữ nhưng glyph được thay bằng ký hiệu đơn sắc gần nghĩa để tránh vùng icon trống. Vì vậy, **glyph trong PNG có thể không trùng chính xác icon Tabler gốc**.
- Khi code frontend, ưu tiên dùng bộ Tabler Icons tương ứng với tên class được liệt kê trong Markdown từng màn hình; không lấy ký hiệu fallback trong PNG làm thiết kế icon bắt buộc.

## 7. Điều hướng và tương tác

- Bottom navigation xuất hiện ở một số màn hình trong mockup; 4 mục theo thứ tự: Ví, Lịch sử, Chi tiêu, Tôi.
- Các phần tử `.bt`, `.b2`, `.in`, `.ch` là thành phần trình bày trong HTML. Không có đầy đủ handler, state hoặc validation thực thi cho từng màn hình.
- Endpoint/API được ghi dưới caption là annotation tham chiếu, không chứng minh API đã triển khai hoặc đặc tả request/response đầy đủ.
- Trạng thái hiển thị trong PNG chỉ là trạng thái mẫu; AI không được tự bổ sung trạng thái loading/error/empty nếu chưa xác định trong BRD/Use Case.

## 8. Danh mục màn hình

### Đăng nhập và bảo mật (`Authentication/`)
- [Đăng nhập](Authentication/login.md) — [PNG](Authentication/login.png) — `ACC-02 · POST /auth/login`
- [Xác thực bước hai](Authentication/transaction-step-up-authentication.md) — [PNG](Authentication/transaction-step-up-authentication.png) — `SYS-01 · POST /auth/challenges/{id}/verify`
- [Xác thực CCCD (eKYC)](Authentication/ekyc.md) — [PNG](Authentication/ekyc.png) — `SYS-02 · POST /ekyc/{id}/submit`

### Trang chủ và ví (`Home_Wallet/`)
- [Trang chủ](Home_Wallet/dashboard.md) — [PNG](Home_Wallet/dashboard.png) — `TRX · GET /wallet`
- [Nạp tiền](Home_Wallet/top-up.md) — [PNG](Home_Wallet/top-up.png) — `TRX-02 · POST /topups/preview`
- [Ngân hàng liên kết](Home_Wallet/linked-banks.md) — [PNG](Home_Wallet/linked-banks.png) — `ACC-07/08 · GET /bank-links`

### Chuyển tiền (`Transfer/`)
- [Nhập người nhận](Transfer/enter-recipient.md) — [PNG](Transfer/enter-recipient.png) — `TRX-01 · GET /recipients/lookup`
- [Xác nhận và nhập PIN](Transfer/confirm-transfer-pin.md) — [PNG](Transfer/confirm-transfer-pin.png) — `TRX-01 · POST /transfers (Idempotency-Key)`
- [Kết quả giao dịch](Transfer/transfer-result.md) — [PNG](Transfer/transfer-result.png) — `QT-GD-01 · GET /transactions/{code}`

### Lịch sử và chi tiêu (`Transactions/`)
- [Lịch sử giao dịch](Transactions/transaction-history.md) — [PNG](Transactions/transaction-history.png) — `EXP-01 · GET /transactions`
- [Thống kê chi tiêu](Transactions/expense-statistics.md) — [PNG](Transactions/expense-statistics.png) — `EXP-03 · GET /expense/stats`
- [Hạn mức chi tiêu](Transactions/spending-limit.md) — [PNG](Transactions/spending-limit.png) — `EXP-04 · POST /expense/limits`

### Tiết kiệm (`Savings/`)
- [Tổng quan tiết kiệm](Savings/savings-overview.md) — [PNG](Savings/savings-overview.png) — `SAV-03 · GET /savings`
- [Mở sổ kỳ hạn](Savings/open-term-deposit.md) — [PNG](Savings/open-term-deposit.png) — `SAV-01 · POST /savings/term-deposits/preview`
- [Rút tiết kiệm](Savings/withdraw-savings.md) — [PNG](Savings/withdraw-savings.png) — `SAV-04 · POST /savings/.../withdraw/preview`

### Quỹ nhóm (`Group_Fund/`)
- [Danh sách nhóm](Group_Fund/group-list.md) — [PNG](Group_Fund/group-list.png) — `GRP-02 · GET /groups`
- [Chi tiết quỹ](Group_Fund/fund-detail.md) — [PNG](Group_Fund/fund-detail.png) — `FUND-03/04 · POST /groups/{id}/topups`
- [Tạo nhóm](Group_Fund/create-group.md) — [PNG](Group_Fund/create-group.png) — `GRP-01 · POST /groups`

### Ví trả sau (`BNPL/`)
- [Đăng ký trả sau](BNPL/bnpl-registration.md) — [PNG](BNPL/bnpl-registration.png) — `BNPL-01 · POST /bnpl/register`
- [Tổng quan dư nợ](BNPL/debt-overview.md) — [PNG](BNPL/debt-overview.png) — `BNPL-04 · GET /bnpl/overview`
- [Xác nhận trả nợ](BNPL/confirm-repayment.md) — [PNG](BNPL/confirm-repayment.png) — `BNPL-04.1 · POST /bnpl/repayments`

## 9. Quy tắc ưu tiên nguồn tài liệu

1. **BRD / Use Case:** phạm vi, quy tắc nghiệp vụ, điều kiện và luồng xử lý.
2. **SDD:** kiến trúc, công nghệ, cấu trúc code và tích hợp.
3. **DESIGN.md + từng screen.md:** hệ thống thiết kế và mô tả thành phần UI.
4. **PNG:** tham chiếu trực quan cho bố cục, tỷ lệ, màu sắc và phân cấp hiển thị.

Nếu nguồn tài liệu chưa quy định một hành vi hoặc có mâu thuẫn, AI phải nêu rõ câu hỏi/giả định thay vì tự chọn một phương án.
