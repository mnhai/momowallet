# Multi-Agent Code Generation System

Hệ thống tự động sinh code Python sử dụng **LangGraph + Multi-Agent + Self-Correction Loop**.

## Kiến trúc

```
START → Supervisor → DocAnalyzer → Coder → Reviewer ─┐
                                      ↑               │ PASS → END
                                      └───────────────┘ FAIL (count < max) → Coder
                                                        FAIL (count >= max) → END (FAILED)
```

## Cấu trúc file

```
multi_agent_system/
├── state.py        # AgentState schema (TypedDict + Pydantic ReviewResult)
├── agents.py       # 4 agent nodes: supervisor, doc_analyzer, coder, reviewer
├── graph.py        # LangGraph StateGraph + conditional routing
├── config.py       # Cấu hình từ biến môi trường
├── main.py         # Entry point, giả lập luồng chạy
├── .env.example    # Template cấu hình môi trường
└── output_code.py  # Code được sinh ra (tạo khi chạy)
```

## Cài đặt

```bash
cd multi_agent_system

# Tạo virtual environment
python -m venv .venv
.venv\Scripts\activate      # Windows
# source .venv/bin/activate  # macOS/Linux

# Cài dependencies
pip install langgraph langchain-openai langchain-core pydantic python-dotenv

# Cấu hình API key
copy .env.example .env
# Mở .env và điền OPENAI_API_KEY
```

## Chạy

```bash
# Dùng sample requirement có sẵn
python main.py

# Dùng file yêu cầu riêng
python main.py path/to/requirement.txt

# Tùy chỉnh số lần sửa tối đa (mặc định 3)
python main.py requirement.txt 5
```

## Thay thế Gemini thay vì OpenAI

Trong `agents.py`, sửa hàm `_get_llm()`:

```python
from langchain_google_genai import ChatGoogleGenerativeAI

def _get_llm(temperature: float = 0.2):
    return ChatGoogleGenerativeAI(
        model=os.getenv("LLM_MODEL", "gemini-2.0-flash"),
        temperature=temperature,
        google_api_key=os.getenv("GOOGLE_API_KEY", ""),
    )
```

Và cài thêm:
```bash
pip install langchain-google-genai
```

## Luồng State

| Bước | Status | Mô tả |
|------|--------|-------|
| 1 | `ANALYZING` | Supervisor khởi tạo, DocAnalyzer phân tích tài liệu |
| 2 | `CODING` | Coder viết code từ specs + checklist |
| 3 | `REVIEWING` | Reviewer đánh giá code theo checklist |
| 4a | `COMPLETED` | Code đạt (score ≥ 8), pipeline kết thúc |
| 4b | `CODING` | Code chưa đạt, iteration_count < max → quay lại Coder |
| 4c | `FAILED` | Code chưa đạt, đã hết max_iterations → dừng |

