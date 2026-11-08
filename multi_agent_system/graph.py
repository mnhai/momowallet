"""
graph.py — Xây dựng LangGraph StateGraph cho Multi-Agent System

Sơ đồ luồng:
  START
    → supervisor_node
    → doc_analyzer_node
    → coder_node
    → reviewer_node
        ├── [COMPLETED]  → END
        ├── [FAILED]     → END
        └── [CODING]     → coder_node (loop)
"""

from __future__ import annotations

from langgraph.graph import END, START, StateGraph

from agents import (
    coder_agent,
    doc_analyzer_agent,
    reviewer_agent,
    supervisor_agent,
)
from state import AgentState


# ---------------------------------------------------------------------------
# Conditional edge: quyết định sau khi Reviewer chạy xong
# ---------------------------------------------------------------------------

def route_after_review(state: AgentState) -> str:
    """
    Routing function sau node REVIEWER.
    Trả về tên node tiếp theo dựa trên state['status'].
    """
    status = state["status"]
    if status == "COMPLETED":
        print("\n[ROUTER] 🎉 Code đạt yêu cầu → kết thúc pipeline.")
        return "end"
    elif status == "FAILED":
        print("\n[ROUTER] 🚨 Hết số lần sửa → kết thúc với FAILED.")
        return "end"
    else:  # CODING
        print(f"\n[ROUTER] 🔄 Iteration #{state['iteration_count']} → quay lại Coder.")
        return "coder_node"


# ---------------------------------------------------------------------------
# Xây dựng graph
# ---------------------------------------------------------------------------

def build_graph() -> StateGraph:
    """
    Tạo và compile LangGraph StateGraph.
    Returns compiled graph sẵn sàng để invoke.
    """
    builder = StateGraph(AgentState)

    # --- Thêm các node ---
    builder.add_node("supervisor_node", supervisor_agent)
    builder.add_node("doc_analyzer_node", doc_analyzer_agent)
    builder.add_node("coder_node", coder_agent)
    builder.add_node("reviewer_node", reviewer_agent)

    # --- Định nghĩa cạnh tuyến tính ---
    builder.add_edge(START, "supervisor_node")
    builder.add_edge("supervisor_node", "doc_analyzer_node")
    builder.add_edge("doc_analyzer_node", "coder_node")
    builder.add_edge("coder_node", "reviewer_node")

    # --- Conditional edge tại Reviewer (self-correction loop) ---
    builder.add_conditional_edges(
        source="reviewer_node",
        path=route_after_review,
        path_map={
            "coder_node": "coder_node",
            "end": END,
        },
    )

    return builder.compile()


# ---------------------------------------------------------------------------
# Export graph đã compile
# ---------------------------------------------------------------------------

graph = build_graph()

