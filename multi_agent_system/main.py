"""
main.py — Entry point: Giả lập luồng chạy hoàn chỉnh Multi-Agent System

Luồng:
  1. Nạp tài liệu yêu cầu (sample_requirement).
  2. Khởi tạo state ban đầu.
  3. Invoke LangGraph → chạy pipeline tự động.
  4. In kết quả cuối cùng: code + summary.

Chạy:
  python main.py

Cấu hình môi trường (.env hoặc biến môi trường):
  OPENAI_API_KEY=sk-...
  LLM_MODEL=gpt-4o-mini   (mặc định)
"""

from __future__ import annotations

import os
import sys
import textwrap
from pathlib import Path
from typing import Optional

# Load .env nếu có (pip install python-dotenv)
try:
    from dotenv import load_dotenv
    load_dotenv()
except ImportError:
    pass

from graph import graph
from state import AgentState


# ---------------------------------------------------------------------------
# Tài liệu yêu cầu mẫu — dùng để giả lập
# ---------------------------------------------------------------------------

SAMPLE_REQUIREMENT = """
# Yêu cầu: Hệ thống Xử lý Điểm Học Sinh

## Mô tả chức năng
Xây dựng module Python xử lý điểm học sinh gồm các chức năng sau:

## Chức năng 1: Tính điểm trung bình
- Input: danh sách điểm (list of float), tên học sinh (str)
- Output: điểm trung bình (float, làm tròn 2 chữ số thập phân)
- Edge case: danh sách rỗng → raise ValueError với thông báo rõ ràng
- Edge case: điểm ngoài khoảng [0, 10] → raise ValueError

## Chức năng 2: Xếp loại học sinh
- Input: điểm trung bình (float)
- Output: xếp loại (str): "Xuất sắc" (≥9.0), "Giỏi" (≥8.0), "Khá" (≥6.5), "Trung bình" (≥5.0), "Yếu" (<5.0)
- Phải xử lý điểm âm hoặc điểm > 10 bằng cách raise ValueError

## Chức năng 3: Báo cáo lớp học
- Input: dict mapping tên học sinh → list điểm
- Output: dict với key là tên học sinh, value là dict gồm:
  - "average": điểm trung bình
  - "grade": xếp loại
  - "highest_score": điểm cao nhất
  - "lowest_score": điểm thấp nhất
- Nếu dict đầu vào rỗng → trả về dict rỗng {}
- Nếu một học sinh có danh sách điểm rỗng → bỏ qua học sinh đó (không raise lỗi)

## Yêu cầu kỹ thuật
- Ngôn ngữ: Python 3.10+
- Type hints bắt buộc cho tất cả hàm
- Docstring theo chuẩn Google style
- Không dùng thư viện ngoài (chỉ dùng stdlib)
- Có unit test trong block `if __name__ == "__main__"` với ít nhất 5 test case
""".strip()


# ---------------------------------------------------------------------------
# Hàm in kết quả cuối cùng
# ---------------------------------------------------------------------------

def print_divider(char: str = "─", width: int = 70) -> None:
    print(char * width)


def print_final_result(final_state: AgentState) -> None:
    """In kết quả cuối cùng của pipeline ra console."""

    print("\n")
    print_divider("═")
    print("  📊  KẾT QUẢ CUỐI CÙNG")
    print_divider("═")

    status = final_state["status"]
    iteration_count = final_state.get("iteration_count", 0)
    feedback_history = final_state.get("review_feedback", [])

    # --- Tóm tắt pipeline ---
    status_emoji = "✅" if status == "COMPLETED" else "⚠️"
    print(f"\n{status_emoji} Trạng thái: {status}")
    print(f"🔄 Số lần sửa: {iteration_count}/{final_state.get('max_iterations', 3)}")

    if feedback_history:
        last = feedback_history[-1]
        print(f"⭐ Điểm cuối cùng: {last.score}/10")
        print(f"💬 Nhận xét: {last.critique}")

    # --- Warnings nếu FAILED ---
    if status == "FAILED" and feedback_history:
        last = feedback_history[-1]
        if last.specific_fixes:
            print("\n⚠️  CẢNH BÁO — Các vấn đề CHƯA được sửa hoàn toàn:")
            for i, fix in enumerate(last.specific_fixes, 1):
                print(f"  {i}. {fix}")

    # --- Checklist ---
    print("\n📋 Checklist nghiệm thu:")
    for item in final_state.get("checklist", []):
        print(f"  • {item}")

    # --- Code cuối cùng ---
    print_divider()
    print("💾 CODE CUỐI CÙNG:")
    print_divider()
    generated_code = final_state.get("generated_code", "")
    print(generated_code)
    print_divider("═")

    # --- Lưu code ra file ---
    output_path = Path(__file__).parent / "output_code.py"
    output_path.write_text(generated_code, encoding="utf-8")
    print(f"\n✅ Code đã được lưu vào: {output_path}")

    # --- Lịch sử review ---
    if len(feedback_history) > 1:
        print("\n📜 Lịch sử review qua các iteration:")
        for i, r in enumerate(feedback_history):
            icon = "✅" if r.is_passed else "❌"
            print(f"  Iteration {i}: {icon} score={r.score}/10")


# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------

def main(requirement: Optional[str] = None, max_iterations: int = 3) -> AgentState:
    """
    Hàm main: Khởi chạy toàn bộ Multi-Agent pipeline.

    Args:
        requirement: Tài liệu yêu cầu. Nếu None, dùng SAMPLE_REQUIREMENT.
        max_iterations: Số lần tối đa Coder được phép sửa code.

    Returns:
        final_state: State cuối cùng sau khi pipeline kết thúc.
    """
    if requirement is None:
        requirement = SAMPLE_REQUIREMENT

    print_divider("═")
    print("  🚀  MULTI-AGENT CODE GENERATION SYSTEM")
    print("  Powered by LangGraph + Self-Correction Loop")
    print_divider("═")
    print(f"\n📄 Yêu cầu (đầu vào):\n{textwrap.shorten(requirement, width=200, placeholder='...')}\n")

    # Kiểm tra API key
    api_key = os.getenv("OPENAI_API_KEY", "")
    if not api_key or api_key == "sk-...":
        print("⚠️  CẢNH BÁO: OPENAI_API_KEY chưa được thiết lập.")
        print("   Hãy set biến môi trường hoặc tạo file .env")
        print("   Xem README.md để biết thêm chi tiết.\n")

    # Khởi tạo state đầu vào
    initial_state: AgentState = {
        "raw_input": requirement,
        "specs": "",
        "checklist": [],
        "generated_code": "",
        "review_feedback": [],
        "iteration_count": 0,
        "max_iterations": max_iterations,
        "status": "ANALYZING",
    }

    # Chạy pipeline
    print_divider()
    print("▶️  Bắt đầu pipeline...")
    print_divider()

    final_state: AgentState = graph.invoke(
        initial_state,
        config={"recursion_limit": 50},  # Tránh vòng lặp vô hạn
    )

    # In kết quả
    print_final_result(final_state)

    return final_state


if __name__ == "__main__":
    # Hỗ trợ truyền file yêu cầu từ command line
    # Usage: python main.py [path_to_requirement.txt] [max_iterations]
    custom_req = None
    max_iter = 3

    if len(sys.argv) >= 2:
        req_file = Path(sys.argv[1])
        if req_file.exists():
            custom_req = req_file.read_text(encoding="utf-8")
            print(f"📂 Nạp yêu cầu từ file: {req_file}")
        else:
            print(f"⚠️  Không tìm thấy file: {req_file}. Dùng sample requirement.")

    if len(sys.argv) >= 3:
        try:
            max_iter = int(sys.argv[2])
        except ValueError:
            pass

    main(requirement=custom_req, max_iterations=max_iter)
