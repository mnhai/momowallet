"""
main.py — Entry point: Multi-Agent Code Generation System

Người dùng nhập yêu cầu trực tiếp trên terminal (chat-style).
Hệ thống tự động chạy pipeline: Analyze → Code → Review → (loop).

Chạy:
  python main.py
  python main.py --max-iter 5
"""

from __future__ import annotations

import argparse
import sys
import textwrap
from pathlib import Path

try:
    from dotenv import load_dotenv
    load_dotenv()
except ImportError:
    pass

from graph import graph
from state import AgentState


# ---------------------------------------------------------------------------
# Nhận yêu cầu từ người dùng (chat-style, multiline)
# ---------------------------------------------------------------------------

def get_user_requirement() -> str:
    """
    Hiển thị giao diện nhập yêu cầu tương tác.
    Hỗ trợ nhập nhiều dòng — gõ END trên dòng riêng để kết thúc.
    """
    print("┌─────────────────────────────────────────────────────────────┐")
    print("│  💬  Nhập yêu cầu của bạn (multiline được hỗ trợ)          │")
    print("│  Gõ xong → nhấn Enter → gõ END → Enter để bắt đầu          │")
    print("└─────────────────────────────────────────────────────────────┘")
    print()

    lines: list[str] = []
    while True:
        try:
            line = input()
        except EOFError:
            break

        if line.strip().upper() == "END":
            break
        lines.append(line)

    requirement = "\n".join(lines).strip()

    if not requirement:
        print("\n⚠️  Bạn chưa nhập gì. Thoát.")
        sys.exit(0)

    return requirement


# ---------------------------------------------------------------------------
# In kết quả cuối cùng
# ---------------------------------------------------------------------------

def print_divider(char: str = "─", width: int = 65) -> None:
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

    status_emoji = "✅" if status == "COMPLETED" else "⚠️"
    print(f"\n{status_emoji} Trạng thái  : {status}")
    print(f"🔄 Số lần sửa : {iteration_count}/{final_state.get('max_iterations', 3)}")

    if feedback_history:
        last = feedback_history[-1]
        print(f"⭐ Điểm cuối  : {last.score}/10")
        print(f"💬 Nhận xét   : {last.critique}")

    # Warnings nếu FAILED
    if status == "FAILED" and feedback_history:
        last = feedback_history[-1]
        if last.specific_fixes:
            print("\n⚠️  Các vấn đề CHƯA sửa được:")
            for i, fix in enumerate(last.specific_fixes, 1):
                print(f"  {i}. {fix}")

    # Checklist
    print("\n📋 Checklist nghiệm thu:")
    for item in final_state.get("checklist", []):
        print(f"  • {item}")

    # Code output
    print_divider()
    print("💾 CODE ĐƯỢC SINH RA:")
    print_divider()
    generated_code = final_state.get("generated_code", "")
    print(generated_code)
    print_divider("═")

    # Lưu ra file
    output_path = Path(__file__).parent / "output_code.py"
    output_path.write_text(generated_code, encoding="utf-8")
    print(f"\n📁 Code đã lưu vào: {output_path}")

    # Lịch sử review
    if len(feedback_history) > 1:
        print("\n📜 Lịch sử review:")
        for i, r in enumerate(feedback_history):
            icon = "✅" if r.is_passed else "❌"
            print(f"  Lần {i + 1}: {icon} score={r.score}/10")


# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------

def main() -> None:
    parser = argparse.ArgumentParser(
        description="Multi-Agent Code Generation System (Gemini + LangGraph)"
    )
    parser.add_argument(
        "--max-iter",
        type=int,
        default=3,
        help="Số lần sửa code tối đa (mặc định: 3)",
    )
    args = parser.parse_args()

    print()
    print_divider("═")
    print("  🚀  MULTI-AGENT CODE GENERATION  (Gemini + LangGraph)")
    print_divider("═")

    # Nhận yêu cầu từ user qua terminal
    requirement = get_user_requirement()

    print(f"\n📄 Yêu cầu đã nhận ({len(requirement)} ký tự):")
    print(textwrap.indent(textwrap.shorten(requirement, 300, placeholder="..."), "  "))
    print()

    # Khởi tạo state
    initial_state: AgentState = {
        "raw_input": requirement,
        "specs": "",
        "checklist": [],
        "generated_code": "",
        "review_feedback": [],
        "iteration_count": 0,
        "max_iterations": args.max_iter,
        "status": "ANALYZING",
    }

    # Chạy pipeline
    print_divider()
    print("▶️  Bắt đầu pipeline...")
    print_divider()

    final_state: AgentState = graph.invoke(
        initial_state,
        config={"recursion_limit": 50},
    )

    print_final_result(final_state)


if __name__ == "__main__":
    main()
