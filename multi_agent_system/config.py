"""
config.py — Cấu hình tập trung cho Multi-Agent System

Đọc từ biến môi trường hoặc .env file.
"""

from __future__ import annotations

import os
from dataclasses import dataclass, field
from pathlib import Path

try:
    from dotenv import load_dotenv
    load_dotenv(Path(__file__).parent / ".env")
except ImportError:
    pass


@dataclass
class Config:
    """Cấu hình hệ thống."""

    # LLM — Google Gemini
    google_api_key: str = field(default_factory=lambda: os.getenv("GOOGLE_API_KEY", ""))
    gemini_model: str = field(default_factory=lambda: os.getenv("GEMINI_MODEL", "gemini-2.0-flash"))

    # Pipeline
    max_iterations: int = field(default_factory=lambda: int(os.getenv("MAX_ITERATIONS", "3")))
    langgraph_recursion_limit: int = 50

    # Logging
    verbose: bool = field(default_factory=lambda: os.getenv("VERBOSE", "true").lower() == "true")

    def validate(self) -> None:
        """Kiểm tra config hợp lệ trước khi chạy."""
        if not self.google_api_key:
            raise ValueError(
                "GOOGLE_API_KEY chưa được thiết lập. "
                "Thêm vào .env hoặc biến môi trường."
            )
        if self.max_iterations < 1:
            raise ValueError("MAX_ITERATIONS phải >= 1.")


# Singleton instance
config = Config()

