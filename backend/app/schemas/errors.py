from typing import Any

from pydantic import BaseModel

from app.core.errors import ErrorCode


class ErrorOut(BaseModel):
    """The body of every error answer. The app maps `code` to a translated text."""

    code: ErrorCode
    message: str
    detail: dict[str, Any] = {}
