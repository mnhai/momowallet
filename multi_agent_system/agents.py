"""
agents.py — Định nghĩa 4 Agent node cho LangGraph

Mỗi agent là một hàm thuần túy nhận AgentState và trả về dict
chứa các field cần cập nhật. LangGraph tự merge vào state.

Agents:
  - supervisor_agent   : Khởi tạo / điều phối state ban đầu
  - doc_analyzer_agent : Phân tích tài liệu → specs + checklist
  - coder_agent        : Sinh mã nguồn từ specs + checklist (hoặc feedback)
  - reviewer_agent     : Review code theo checklist → ReviewResult
"""

from __future__ import annotations

import json
import os
import re
from typing import Any

from langchain_core.messages import HumanMessage, SystemMessage
from langchain_core.output_parsers import JsonOutputParser
from langchain_google_genai import ChatGoogleGenerativeAI

from state import AgentState, ReviewResult

# ---------------------------------------------------------------------------
# Khởi tạo LLM — dùng Google Gemini (Antigravity)
# ---------------------------------------------------------------------------

def _get_llm(temperature: float = 0.2) -> ChatGoogleGenerativeAI:
    """Trả về Gemini LLM instance qua Google Generative AI."""
    return ChatGoogleGenerativeAI(
        model=os.getenv("GEMINI_MODEL", "gemini-2.0-flash"),
        temperature=temperature,
        google_api_key=os.getenv("GOOGLE_API_KEY", ""),
    )


# ---------------------------------------------------------------------------
# 1. SUPERVISOR AGENT
# ---------------------------------------------------------------------------

SUPERVISOR_SYSTEM_PROMPT = """
Bạn là Supervisor Agent trong hệ thống Multi-Agent tự động sinh code.

Nhiệm vụ của bạn:
- Tiếp nhận tài liệu yêu cầu từ người dùng.
- Khởi tạo state ban đầu cho workflow.
- Đảm bảo workflow chạy đúng thứ tự: Analyze → Code → Review → (loop hoặc kết thúc).

Hãy luôn duy trì tính nhất quán của state và không tự ý thêm logic ngoài phạm vi.
""".strip()


def supervisor_agent(state: AgentState) -> dict[str, Any]:
    """
    Node SUPERVISOR: Khởi tạo state và chuyển sang ANALYZING.
    Chỉ chạy 1 lần ở đầu pipeline.
    """
    print("\n[SUPERVISOR] 🎯 Tiếp nhận yêu cầu, khởi động pipeline...")
    return {
        "status": "ANALYZING",
        "iteration_count": state.get("iteration_count", 0),
        "max_iterations": state.get("max_iterations", 3),
        "review_feedback": [],  # Khởi tạo danh sách rỗng
        "specs": "",
        "checklist": [],
        "generated_code": "",
    }


# ---------------------------------------------------------------------------
# 2. DOC ANALYZER AGENT
# ---------------------------------------------------------------------------

ANALYZER_SYSTEM_PROMPT = """
Bạn là Doc Analyzer Agent — chuyên gia phân tích tài liệu kỹ thuật.

Nhiệm vụ: Đọc tài liệu đầu vào và trích xuất CHÍNH XÁC hai phần sau.

## PHẦN 1 — TECHNICAL SPECIFICATIONS (specs)
Mô tả chi tiết những gì cần lập trình:
- Ngôn ngữ lập trình (nếu được chỉ định, mặc định Python 3.10+).
- Tên hàm, class, module cần tạo.
- Tham số đầu vào và kiểu dữ liệu.
- Giá trị trả về và kiểu dữ liệu.
- Luồng xử lý dữ liệu (data flow) từng bước.
- Các edge case và điều kiện đặc biệt.

## PHẦN 2 — VALIDATION CHECKLIST (checklist)
Danh sách tiêu chí nghiệm thu RÕ RÀNG, CỤ THỂ, có thể kiểm tra được.
Mỗi tiêu chí phải:
- Bắt đầu bằng động từ hành động (Kiểm tra, Xác nhận, Đảm bảo...).
- Có thể pass/fail được xác định rõ ràng.
- Không mơ hồ hay chung chung.

## FORMAT ĐẦU RA (JSON NGHIÊM NGẶT)
Trả về duy nhất JSON sau, không có text thêm vào:
{
  "specs": "...",
  "checklist": ["tiêu chí 1", "tiêu chí 2", ...]
}

KHÔNG hallucinate hay thêm thông tin không có trong tài liệu gốc.
""".strip()


def doc_analyzer_agent(state: AgentState) -> dict[str, Any]:
    """
    Node DOC_ANALYZER: Phân tích raw_input → specs + checklist.
    """
    print("\n[DOC_ANALYZER] 🔍 Đang phân tích tài liệu yêu cầu...")

    llm = _get_llm(temperature=0.1)
    messages = [
        SystemMessage(content=ANALYZER_SYSTEM_PROMPT),
        HumanMessage(content=f"Tài liệu cần phân tích:\n\n{state['raw_input']}"),
    ]

    response = llm.invoke(messages)
    raw_text = response.content.strip()

    # Parse JSON từ response
    # Đôi khi LLM bọc trong ```json ... ``` — cần extract
    json_match = re.search(r"```json\s*(.*?)\s*```", raw_text, re.DOTALL)
    if json_match:
        raw_text = json_match.group(1)

    parsed: dict = json.loads(raw_text)

    specs: str = parsed.get("specs", "")
    checklist: list[str] = parsed.get("checklist", [])

    print(f"[DOC_ANALYZER] ✅ Trích xuất {len(checklist)} tiêu chí nghiệm thu.")
    print(f"[DOC_ANALYZER] 📋 Specs:\n{specs[:300]}...")

    return {
        "specs": specs,
        "checklist": checklist,
        "status": "CODING",
    }


# ---------------------------------------------------------------------------
# 3. CODER AGENT
# ---------------------------------------------------------------------------

CODER_SYSTEM_PROMPT = """
Bạn là Coder Agent — lập trình viên Python Senior chuyên viết code sạch, chuẩn.

NGUYÊN TẮC BẮT BUỘC:
1. Viết code Python hoàn chỉnh, chạy được ngay lập tức.
2. Luôn thêm TYPE HINTS đầy đủ cho mọi hàm, biến.
3. Xử lý ngoại lệ (try/except) ở những chỗ có thể fail.
4. Thêm docstring cho class và hàm quan trọng.
5. Viết unit test đơn giản ở cuối file (trong block `if __name__ == "__main__"`).
6. KHÔNG dùng thư viện ngoài nếu không cần thiết (ưu tiên stdlib).
7. Nếu nhận được FEEDBACK từ Reviewer, phải sửa TẤT CẢ các điểm trong `specific_fixes`.

TUYỆT ĐỐI KHÔNG:
- Để code placeholder (TODO, pass không cần thiết).
- Hallucinate thư viện không tồn tại.
- Bỏ qua bất kỳ tiêu chí nào trong checklist.

FORMAT ĐẦU RA:
Trả về DUY NHẤT code Python, bọc trong ```python ... ```.
Không có giải thích, không có text thêm vào ngoài code block.
""".strip()


def coder_agent(state: AgentState) -> dict[str, Any]:
    """
    Node CODER: Sinh code từ specs + checklist.
    Nếu có review_feedback, sửa code theo góp ý.
    """
    iteration = state.get("iteration_count", 0)
    feedback_history = state.get("review_feedback", [])

    if iteration == 0:
        print(f"\n[CODER] 💻 Lần viết đầu tiên — sinh code từ specs...")
        user_prompt = f"""
## TECHNICAL SPECIFICATIONS
{state['specs']}

## VALIDATION CHECKLIST
{chr(10).join(f"- {item}" for item in state['checklist'])}

Hãy viết code Python hoàn chỉnh đáp ứng toàn bộ specs và checklist trên.
""".strip()
    else:
        last_review: ReviewResult = feedback_history[-1]
        print(
            f"\n[CODER] 🔧 Iteration #{iteration} — sửa code theo feedback "
            f"(điểm cũ: {last_review.score}/10)..."
        )
        fixes_text = "\n".join(f"  {i+1}. {fix}" for i, fix in enumerate(last_review.specific_fixes))
        user_prompt = f"""
## CODE HIỆN TẠI (cần sửa)
```python
{state['generated_code']}
```

## NHẬN XÉT TỪ REVIEWER
{last_review.critique}

## CÁC VẤN ĐỀ CỤ THỂ CẦN SỬA (BẮT BUỘC sửa TẤT CẢ)
{fixes_text}

## SPECS GỐC (giữ đúng spec)
{state['specs']}

## CHECKLIST (phải đảm bảo tất cả pass)
{chr(10).join(f"- {item}" for item in state['checklist'])}

Hãy viết lại toàn bộ code đã sửa đúng theo các vấn đề trên.
""".strip()

    llm = _get_llm(temperature=0.3)
    messages = [
        SystemMessage(content=CODER_SYSTEM_PROMPT),
        HumanMessage(content=user_prompt),
    ]

    response = llm.invoke(messages)
    raw_text = response.content.strip()

    # Extract code từ code block
    code_match = re.search(r"```python\s*(.*?)\s*```", raw_text, re.DOTALL)
    generated_code = code_match.group(1) if code_match else raw_text

    print(f"[CODER] ✅ Sinh được {len(generated_code.splitlines())} dòng code.")

    return {
        "generated_code": generated_code,
        "status": "REVIEWING",
    }


# ---------------------------------------------------------------------------
# 4. REVIEWER AGENT
# ---------------------------------------------------------------------------

REVIEWER_SYSTEM_PROMPT = """
Bạn là Reviewer Agent — chuyên gia kiểm định chất lượng code Python khắt khe.

Nhiệm vụ: So sánh code được cung cấp với Validation Checklist và đưa ra đánh giá KHÁCH QUAN.

TIÊU CHÍ ĐÁNH GIÁ (theo thứ tự ưu tiên):
1. **Correctness** (40%): Code có logic đúng không? Có xử lý đúng các edge case không?
2. **Completeness** (30%): Code có đáp ứng ĐẦY ĐỦ toàn bộ checklist không?
3. **Code Quality** (20%): Type hints, docstring, error handling, clean code.
4. **Testability** (10%): Có test case hay ví dụ chạy được không?

NGUYÊN TẮC ĐÁNH GIÁ:
- is_passed = True CHỈ KHI score >= 8 VÀ tất cả tiêu chí quan trọng đã pass.
- Critique phải ngắn gọn, trực tiếp, không vòng vo.
- specific_fixes phải CỤ THỂ, không chung chung ("sửa bug" là KHÔNG ĐỦ, phải nói rõ bug nào, ở đâu, sửa thế nào).
- Không khen ngợi trước khi chỉ ra lỗi.

FORMAT ĐẦU RA (JSON NGHIÊM NGẶT):
{
  "is_passed": true/false,
  "score": 1-10,
  "critique": "...",
  "specific_fixes": ["sửa lỗi X ở hàm Y vì lý do Z", ...]
}

Nếu is_passed = true thì specific_fixes có thể là danh sách rỗng [].
""".strip()


def reviewer_agent(state: AgentState) -> dict[str, Any]:
    """
    Node REVIEWER: Review code theo checklist → trả về ReviewResult.
    Quyết định COMPLETED / tiếp tục loop / FAILED.
    """
    iteration = state.get("iteration_count", 0)
    max_iter = state.get("max_iterations", 3)
    print(f"\n[REVIEWER] 🔎 Review code (iteration {iteration}/{max_iter})...")

    checklist_text = "\n".join(f"  {i+1}. {item}" for i, item in enumerate(state["checklist"]))
    user_prompt = f"""
## CODE CẦN REVIEW
```python
{state['generated_code']}
```

## VALIDATION CHECKLIST (phải kiểm tra từng tiêu chí)
{checklist_text}

## LỊCH SỬ CÁC LẦN REVIEW TRƯỚC
{_format_history(state.get("review_feedback", []))}

Hãy review code và trả về JSON đánh giá.
""".strip()

    llm = _get_llm(temperature=0.1)
    messages = [
        SystemMessage(content=REVIEWER_SYSTEM_PROMPT),
        HumanMessage(content=user_prompt),
    ]

    response = llm.invoke(messages)
    raw_text = response.content.strip()

    # Extract JSON
    json_match = re.search(r"```json\s*(.*?)\s*```", raw_text, re.DOTALL)
    if json_match:
        raw_text = json_match.group(1)

    # Parse với Pydantic
    parsed_dict: dict = json.loads(raw_text)
    result = ReviewResult(**parsed_dict)

    status_icon = "✅" if result.is_passed else "❌"
    print(f"[REVIEWER] {status_icon} Score: {result.score}/10 | Passed: {result.is_passed}")
    print(f"[REVIEWER] 💬 {result.critique}")
    if result.specific_fixes:
        print(f"[REVIEWER] 🛠️  Cần sửa {len(result.specific_fixes)} vấn đề.")

    # Quyết định trạng thái
    if result.is_passed:
        new_status = "COMPLETED"
        new_iteration = iteration
    elif iteration >= max_iter:
        new_status = "FAILED"
        new_iteration = iteration
        print(f"[REVIEWER] ⚠️  Đã đạt giới hạn {max_iter} lần sửa. Dừng vòng lặp.")
    else:
        new_status = "CODING"
        new_iteration = iteration + 1

    return {
        "review_feedback": [result],  # LangGraph sẽ APPEND nhờ Annotated[..., operator.add]
        "iteration_count": new_iteration,
        "status": new_status,
    }


# ---------------------------------------------------------------------------
# Utility
# ---------------------------------------------------------------------------

def _format_history(history: list[ReviewResult]) -> str:
    """Format lịch sử review để hiển thị trong prompt."""
    if not history:
        return "Chưa có lần review nào."
    lines = []
    for i, r in enumerate(history):
        lines.append(
            f"Lần {i+1}: score={r.score}/10, passed={r.is_passed}\n"
            f"  Critique: {r.critique}\n"
            f"  Fixes: {'; '.join(r.specific_fixes) or 'không có'}"
        )
    return "\n".join(lines)

