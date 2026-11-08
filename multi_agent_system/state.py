"""
state.py — Shared State Schema cho Multi-Agent System

Định nghĩa AgentState dùng TypedDict + Pydantic để:
  1. LangGraph có thể merge state qua Annotated reducers.
  2. Reviewer trả về ReviewResult được validate bởi Pydantic.
"""

from __future__ import annotations

import operator
from typing import Annotated, Literal

from pydantic import BaseModel, Field
from typing_extensions import TypedDict


# ---------------------------------------------------------------------------
# Pydantic model: kết quả của Reviewer Agent
# ---------------------------------------------------------------------------

class ReviewResult(BaseModel):
    """Kết quả review code từ Reviewer Agent."""

    is_passed: bool = Field(description="True nếu code đạt yêu cầu.")
    score: int = Field(ge=1, le=10, description="Điểm chất lượng code từ 1 đến 10.")
    critique: str = Field(description="Nhận xét tổng quan về code.")
    specific_fixes: list[str] = Field(
        default_factory=list,
        description="Danh sách các vấn đề cụ thể cần sửa.",
    )


# ---------------------------------------------------------------------------
# TypedDict: Shared State cho LangGraph
# ---------------------------------------------------------------------------

StatusLiteral = Literal["ANALYZING", "CODING", "REVIEWING", "COMPLETED", "FAILED"]


class AgentState(TypedDict):
    """State chia sẻ giữa tất cả các node trong LangGraph."""

    # --- Input ---
    raw_input: str
    """Tài liệu / yêu cầu gốc từ người dùng."""

    # --- Kết quả phân tích ---
    specs: str
    """Bản phân tích kỹ thuật: ngôn ngữ, hàm cần viết, luồng dữ liệu."""

    checklist: list[str]
    """Danh sách tiêu chí nghiệm thu rõ ràng, cụ thể."""

    # --- Code ---
    generated_code: str
    """Đoạn code hiện tại do Coder Agent sinh ra."""

    # --- Lịch sử review ---
    # Annotated[..., operator.add] → LangGraph sẽ APPEND (không ghi đè)
    review_feedback: Annotated[list[ReviewResult], operator.add]
    """Lịch sử toàn bộ nhận xét của Reviewer qua các iteration."""

    # --- Vòng lặp ---
    iteration_count: int
    """Số lần đã sửa code (bắt đầu từ 0)."""

    max_iterations: int
    """Giới hạn số lần sửa tối đa (mặc định = 3)."""

    # --- Trạng thái ---
    status: StatusLiteral
    """Trạng thái hiện tại của workflow."""

