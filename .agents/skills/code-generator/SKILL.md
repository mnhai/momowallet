---
name: code-generator
description: >-
  Hệ thống Multi-Agent tự động sinh code từ yêu cầu của người dùng.
  Kích hoạt skill này khi người dùng mô tả một yêu cầu lập trình và muốn
  hệ thống tự động phân tích, viết code, review và tự sửa lỗi đến khi đạt
  chất lượng. Các từ khóa kích hoạt: "viết code", "sinh code tự động",
  "dùng agent để code", "chạy pipeline code", "/code-gen".
---

# Multi-Agent Code Generation Skill

Skill này điều phối **4 subagent** để tự động sinh code từ yêu cầu người dùng,
với vòng lặp tự sửa lỗi (Self-Correction Loop) đến khi code đạt chất lượng.

## Pipeline

```
User Prompt → [Doc Analyzer] → [Coder] → [Reviewer] → loop hoặc kết thúc
```

---

## Bước 1 — Doc Analyzer Subagent

Dùng `invoke_subagent` với role **"Doc Analyzer"** và prompt sau:

```
Bạn là Doc Analyzer Agent. Nhiệm vụ: phân tích yêu cầu sau và trích xuất
CHÍNH XÁC hai phần, không được thêm thông tin không có trong yêu cầu gốc:

## YÊU CẦU GỐC:
<nội dung yêu cầu của người dùng>

## ĐẦU RA YÊU CẦU:
Trả về 2 phần rõ ràng:

**SPECS:**
- Ngôn ngữ lập trình (mặc định Python 3.10+ nếu không nói rõ)
- Tên hàm/class cần viết
- Tham số đầu vào và kiểu dữ liệu
- Giá trị trả về và kiểu dữ liệu
- Luồng xử lý từng bước
- Edge cases cần xử lý

**CHECKLIST** (mỗi tiêu chí phải cụ thể, có thể pass/fail):
1. [tiêu chí 1]
2. [tiêu chí 2]
...

Không viết gì khác ngoài SPECS và CHECKLIST.
```

Nhận kết quả: `specs` và `checklist`.

---

## Bước 2 — Coder Subagent (lần đầu)

Dùng `invoke_subagent` với role **"Coder"** và prompt:

```
Bạn là Coder Agent — Python Senior Developer.

## SPECS:
<specs từ bước 1>

## CHECKLIST CẦN ĐẠT:
<checklist từ bước 1>

## YÊU CẦU BẮT BUỘC:
- Type hints đầy đủ cho mọi hàm
- Docstring Google style
- Xử lý ngoại lệ ở chỗ có thể fail
- Unit test trong block `if __name__ == "__main__"` (ít nhất 5 test case)
- Chỉ dùng Python stdlib, không dùng thư viện ngoài trừ khi specs yêu cầu

Trả về DUY NHẤT code Python hoàn chỉnh, bọc trong ```python ... ```.
Không giải thích, không text thêm ngoài code.
```

Nhận kết quả: `generated_code`.

---

## Bước 3 — Reviewer Subagent

Dùng `invoke_subagent` với role **"Code Reviewer"** và prompt:

```
Bạn là Code Reviewer Agent — chuyên gia kiểm định chất lượng code khắt khe.

## CODE CẦN REVIEW:
```python
<generated_code>
```

## CHECKLIST NGHIỆM THU:
<checklist từ bước 1>

## YÊU CẦU:
So sánh code với từng tiêu chí trong checklist. Đánh giá KHÁCH QUAN.
is_passed = true CHỈ KHI score >= 8 VÀ tất cả tiêu chí quan trọng đều pass.

Trả về JSON sau, không có text thêm vào:
{
  "is_passed": true/false,
  "score": <1-10>,
  "critique": "<nhận xét tổng quan ngắn gọn>",
  "specific_fixes": ["<lỗi cụ thể 1: tên hàm, vị trí, cách sửa>", ...]
}
```

Nhận kết quả: parse JSON → `is_passed`, `score`, `critique`, `specific_fixes`.

---

## Bước 4 — Routing (Conditional Loop)

Sau khi nhận kết quả từ Reviewer:

| Điều kiện | Hành động |
|-----------|-----------|
| `is_passed == true` | ✅ **COMPLETED** → in code cuối + summary |
| `is_passed == false` AND `iteration_count < max_iterations` (mặc định 3) | 🔄 Tăng `iteration_count += 1` → chạy lại **Bước 2** với feedback |
| `is_passed == false` AND `iteration_count >= max_iterations` | ⚠️ **FAILED** → in code hiện tại + danh sách cảnh báo |

### Prompt Coder khi có feedback (loop):

```
Bạn là Coder Agent. Hãy sửa code theo feedback từ Reviewer.

## CODE HIỆN TẠI:
```python
<generated_code>
```

## NHẬN XÉT TỪ REVIEWER:
<critique>

## CÁC VẤN ĐỀ CỤ THỂ PHẢI SỬA HẾT (không được bỏ sót):
<specific_fixes dạng danh sách đánh số>

## SPECS GỐC (không được thay đổi):
<specs>

Trả về DUY NHẤT code Python đã sửa, bọc trong ```python ... ```.
```

---

## Bước 5 — Output cuối cùng

Sau khi pipeline kết thúc, tổng hợp và trình bày:

```
## 📊 Kết quả Code Generation

**Trạng thái:** ✅ COMPLETED / ⚠️ FAILED
**Số lần sửa:** X/3
**Điểm cuối:** Y/10
**Nhận xét:** <critique>

### Checklist nghiệm thu:
- [x] tiêu chí 1
- [x] tiêu chí 2
...

### Code được sinh ra:
```python
<generated_code>
```

> Code đã lưu tại: `<path>/output_code.py`
```

Ngoài ra **lưu code** vào file `output_code.py` trong thư mục hiện tại bằng `write_file`.

---

## Lưu ý quan trọng

- **Không gọi API ngoài** — tất cả chạy native trên Antigravity.
- Mỗi subagent dùng `TypeName: "research"` cho Analyzer/Reviewer (read-only),
  `TypeName: "self"` cho Coder (cần write tools để lưu file).
- Theo dõi `iteration_count` và `max_iterations` thủ công trong state.
- Nếu người dùng không chỉ định `max_iterations`, dùng mặc định = **3**.

